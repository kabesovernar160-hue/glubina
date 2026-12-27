--!strict
-- Crew roles. Owner of the "Role" attribute on players: only this service sets or clears it.
-- The value is a key of Config/Texts.Roles. Everyone else only reads the attribute.
-- No reset(): the crew keeps its roles when a dive starts again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local Texts = require(Shared:WaitForChild("Config"):WaitForChild("Texts") :: ModuleScript)

local roleNames: { [string]: string } = Texts.Roles :: any

local CrewService = {}

local holders: { [string]: Player } = {}

local function release(player: Player)
	for role, holder in holders do
		if holder == player then
			holders[role] = nil
			break
		end
	end
end

-- The argument comes from the client, so it can be anything.
local function onRequestRole(player: Player, role: unknown)
	if type(role) ~= "string" or roleNames[role] == nil then
		return
	end
	-- Taken by someone else, or already held by this player.
	if holders[role] ~= nil then
		return
	end
	-- A request can arrive while the player is leaving: do not lock the role forever.
	if player.Parent ~= Players then
		return
	end

	release(player)
	holders[role] = player
	player:SetAttribute(Crew.RoleAttribute, role)
end

function CrewService.init()
	Players.PlayerRemoving:Connect(release)
	Net.get(Net.Names.RequestRole).OnServerEvent:Connect(onRequestRole)
end

return CrewService
