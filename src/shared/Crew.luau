--!strict
-- Who may work at a post. A post belongs to its role; while nobody on board has that role,
-- anyone may use it. So a crew of fewer than four players can run the whole boat.
-- Attribute Role is set only by CrewService.

local Players = game:GetService("Players")

local DiverConfig = require(script.Parent.Config.Diver)

local ROLE_ATTRIBUTE = "Role"

local Crew = {}

Crew.RoleAttribute = ROLE_ATTRIBUTE

function Crew.canUse(player: Player, roleId: string): boolean
	if player:GetAttribute(ROLE_ATTRIBUTE) == roleId then
		return true
	end
	for _, other in Players:GetPlayers() do
		if other:GetAttribute(ROLE_ATTRIBUTE) == roleId then
			return false
		end
	end
	return true
end

function Crew.humanoid(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- True if the player sits in this seat and may use the post.
function Crew.isSeatedAt(player: Player, seat: Seat?, roleId: string): boolean
	local humanoid = Crew.humanoid(player)
	return seat ~= nil and humanoid ~= nil and humanoid.SeatPart == seat and Crew.canUse(player, roleId)
end

-- True while the player swims outside in the suit (DiverService).
function Crew.isOutside(player: Player): boolean
	return player:GetAttribute(DiverConfig.OutsideAttribute) == true
end

function Crew.root(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

-- True if the player stands within range (studs) of a point in the cabin. A diver outside is
-- never near: the hull is between them.
function Crew.isNear(player: Player, position: Vector3, range: number): boolean
	if Crew.isOutside(player) then
		return false
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return root ~= nil and root:IsA("BasePart") and (root.Position - position).Magnitude <= range
end

return Crew
