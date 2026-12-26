--!strict
-- Roblox lets players in through this place, but the way to a dive starts in the lobby.
-- A crew comes back here on its own reserved server; everyone else is sent to the lobby.
-- If the teleport fails, the player stays and can play right here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local LobbyConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Lobby") :: ModuleScript)

local LobbyService = {}

local function send(player: Player)
	for attempt = 1, LobbyConfig.Tries do
		if player.Parent ~= Players then
			return
		end
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(LobbyConfig.PlaceId, { player })
		end)
		if ok then
			return
		end
		warn(`[Lobby] teleport to the lobby failed, try {attempt}: {err}`)
		task.wait(LobbyConfig.RetryDelay)
	end
end

function LobbyService.start()
	-- In Studio PrivateServerId says nothing about the crew: test the dive as it is.
	if LobbyConfig.PlaceId == 0 or RunService:IsStudio() or game.PrivateServerId ~= "" then
		return
	end
	Players.PlayerAdded:Connect(send)
	for _, player in Players:GetPlayers() do
		task.spawn(send, player)
	end
end

return LobbyService
