--!strict
-- Driver zone, server side: takes held controls from the driver and moves the
-- submarine through the world (heading, position, depth). The cabin never moves;
-- clients shift Workspace.World instead (Controllers/WorldController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local SubConfig = require(Shared:WaitForChild("Config"):WaitForChild("Sub") :: ModuleScript)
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

local driverSeat: Seat? = nil

local function findSeat(): Seat?
	local model = SubState.findModel()
	local found = if model then model:FindFirstChild(DriverConfig.DriverSeatName, true) else nil
	return if found and found:IsA("Seat") then found else nil
end

-- Drives only the player in the driver's seat, and only with the Driver role
-- (or anyone while nobody has a role yet).
local function canDrive(player: Player): boolean
	local seat = driverSeat
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if seat == nil or humanoid == nil or humanoid.SeatPart ~= seat then
		return false
	end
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

-- Solid parts of Workspace.World the hull cannot pass through.
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Include

local function refreshSolids()
	local solids = {}
	local world = Workspace:FindFirstChild(DriverConfig.WorldName)
	if world then
		for _, name in DriverConfig.SolidGroups do
			local group = world:FindFirstChild(name)
			if group then
				table.insert(solids, group)
			end
		end
	end
	castParams.FilterDescendantsInstances = solids
end

-- True if moving the hull box by offset (studs, world space) hits something solid.
local function blocked(offset: Vector3): boolean
	local position = Vector3.new(posX, -depth * SubConfig.StudsPerMeter, posZ)
	local hull = CFrame.new(position)
		* CFrame.Angles(0, math.rad(heading), 0)
		* CFrame.new(0, DriverConfig.HullCenterHeight, DriverConfig.HullCenterBack)
	return Workspace:Blockcast(hull, DriverConfig.HullSize, offset, castParams) ~= nil
end

-- How many studs the hull must rise to make this horizontal move (low bumps on the
-- seabed are climbed over), or nil if the way is blocked.
local function climbFor(move: Vector3): number?
	if not blocked(move) then
		return 0
	end
	for lift = DriverConfig.ClimbStep, DriverConfig.MaxClimb, DriverConfig.ClimbStep do
		local up = Vector3.new(0, lift, 0)
		if not blocked(up) and not blocked(move + up) then
			return lift
		end
	end
	return nil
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
	local move = forward * speed * dt
	if move.Magnitude > 1e-4 then
		local lift = climbFor(move)
		if lift == nil then
			speed = 0
		else
			posX += move.X
			posZ += move.Z
			depth = math.max(depth - lift / SubConfig.StudsPerMeter, 0)
		end
	end

	local newDepth = math.clamp(depth - vertical * DriverConfig.VerticalSpeed * control * dt, 0, SubConfig.MaxDepth)
	local rise = (depth - newDepth) * SubConfig.StudsPerMeter
	if math.abs(rise) > 1e-4 and not blocked(Vector3.new(0, rise, 0)) then
		depth = newDepth
	end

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

	driverSeat = findSeat()
	if driverSeat == nil then
		warn(`[DriverService] Seat "{DriverConfig.DriverSeatName}" not found in the submarine, nobody can drive`)
	end
	refreshSolids()
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == DriverConfig.WorldName then
			refreshSolids()
		end
	end)

	RunService.Heartbeat:Connect(step)
end

return DriverService
