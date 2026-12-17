--!strict
-- Driver zone, server side: takes held controls from the driver and moves the
-- submarine through the world (heading, position, depth). The cabin never moves;
-- clients shift Workspace.World instead (Controllers/WorldController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local DriverService = {}

local throttle = 0
local turn = 0
local vertical = 0
local driver: Player? = nil

local heading = 0
local posX = 0
local posZ = 0
local speed = 0
local depth = 0
local sinceWrite = 0

local function anyoneHasRole(): boolean
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Role") ~= nil then
			return true
		end
	end
	return false
end

local function canDrive(player: Player): boolean
	if player:GetAttribute("Role") == DriverConfig.RoleId then
		return true
	end
	return DriverConfig.AllowAnyoneWithoutRoles and not anyoneHasRole()
end

local function axis(value: unknown): number
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(value, -1, 1)
end

local function resetControls()
	throttle, turn, vertical = 0, 0, 0
	driver = nil
end

-- 0 when the battery is empty, 1 at nominal engine power, up to MaxPowerFactor.
local function powerFactor(): number
	local snapshot = SubStateService.getSnapshot()
	if snapshot.battery <= 0 then
		return 0
	end
	return math.clamp(snapshot.power.engine / DriverConfig.NominalPowerShare, 0, DriverConfig.MaxPowerFactor)
end

local function step(dt: number)
	local current = driver
	if current and (current.Parent == nil or not canDrive(current)) then
		resetControls()
	end

	local factor = powerFactor()
	local control = math.min(factor, 1)

	local maxSpeed = DriverConfig.MaxSpeed * factor
	local target = if throttle >= 0 then throttle * maxSpeed else throttle * maxSpeed * DriverConfig.ReverseFactor
	local change = DriverConfig.Acceleration * dt
	speed += math.clamp(target - speed, -change, change)

	heading = (heading - turn * DriverConfig.TurnRate * control * dt) % 360
	local forward = SubState.forward(heading)
	posX += forward.X * speed * dt
	posZ += forward.Z * speed * dt
	depth -= vertical * DriverConfig.VerticalSpeed * control * dt

	sinceWrite += dt
	if sinceWrite >= DriverConfig.UpdateInterval then
		sinceWrite = 0
		depth = SubStateService.setDepth(depth)
		SubStateService.setMotion(heading, posX, posZ, speed)
	end
end

local function onDriveInput(player: Player, newThrottle: unknown, newTurn: unknown, newVertical: unknown)
	if not canDrive(player) then
		return
	end
	driver = player
	throttle, turn, vertical = axis(newThrottle), axis(newTurn), axis(newVertical)
end

function DriverService.init() end

function DriverService.start()
	local snapshot = SubStateService.getSnapshot()
	heading, posX, posZ, speed, depth = snapshot.heading, snapshot.posX, snapshot.posZ, snapshot.speed, snapshot.depth

	Net.get(Net.Names.RequestDriveInput).OnServerEvent:Connect(onDriveInput)

	Net.get(Net.Names.RequestLights).OnServerEvent:Connect(function(player: Player, on: unknown)
		if canDrive(player) and type(on) == "boolean" then
			SubStateService.setLights(on)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		if player == driver then
			resetControls()
		end
	end)

	RunService.Heartbeat:Connect(step)
end

return DriverService
