--!strict
-- Driver zone, server side: takes held controls from the driver and moves the
-- submarine through the world (heading, position, depth). The cabin never moves;
-- clients shift Workspace.World instead (Controllers/WorldController).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local MechanicConfig = require(Shared:WaitForChild("Config"):WaitForChild("Mechanic") :: ModuleScript)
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
local impactCallbacks: { (speed: number) -> () } = {}

local driverSeat: Seat? = nil

local function findSeat(): Seat?
	local model = SubState.findModel()
	local found = if model then model:FindFirstChild(DriverConfig.DriverSeatName, true) else nil
	return if found and found:IsA("Seat") then found else nil
end

-- Drives only the player in the driver's seat who may use this post, and only until the dive ends.
local function canDrive(player: Player): boolean
	local model = SubState.findModel()
	if model then
		local phase = SubState.phase(model)
		if phase == "Won" or phase == "Lost" then
			return false
		end
	end
	return Crew.isSeatedAt(player, driverSeat, DriverConfig.RoleId)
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
	local factor = math.clamp(snapshot.power.engine / DriverConfig.NominalPowerShare, 0, DriverConfig.MaxPowerFactor)
	if SubState.isFlooded(SubStateService.getModel(), MechanicConfig.EngineRoom) then
		factor *= MechanicConfig.FloodedEngineFactor
	end
	return factor
end

-- Solid parts of Workspace.World the hull cannot pass through.
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Include
local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Include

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
	overlapParams.FilterDescendantsInstances = solids
end

-- The hull box in the world at the current position, facing the given heading, raised by lift studs.
local function hullFrame(facing: number, lift: number): CFrame
	return CFrame.new(posX, -depth * SubConfig.StudsPerMeter + lift, posZ)
		* CFrame.Angles(0, math.rad(facing), 0)
		* CFrame.new(0, DriverConfig.HullCenterHeight, DriverConfig.HullCenterBack)
end

-- How many studs the hull must rise to turn to this heading without swinging the bow or the
-- tail into something it does not touch yet, or nil if the way is blocked. Parts the hull
-- already touches do not count, so the boat can always turn away.
local function liftForTurn(newHeading: number): number?
	local size = DriverConfig.HullSize - Vector3.one * DriverConfig.TurnMargin * 2
	local touching: { [BasePart]: boolean }? = nil
	for lift = 0, DriverConfig.MaxClimb, DriverConfig.ClimbStep do
		local after = Workspace:GetPartBoundsInBox(hullFrame(newHeading, lift), size, overlapParams)
		if #after == 0 then
			return lift
		end
		local known = touching
		if known == nil then
			known = {}
			for _, part in Workspace:GetPartBoundsInBox(hullFrame(heading, 0), size, overlapParams) do
				known[part] = true
			end
			touching = known
		end
		local free = true
		for _, part in after do
			if not known[part] then
				free = false
				break
			end
		end
		if free then
			return lift
		end
	end
	return nil
end

-- True if moving the hull box by offset (studs, world space) hits something solid.
local function blocked(offset: Vector3): boolean
	return Workspace:Blockcast(hullFrame(heading, 0), DriverConfig.HullSize, offset, castParams) ~= nil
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

	local newHeading = (heading - turn * DriverConfig.TurnRate * control * dt) % 360
	if newHeading ~= heading then
		local lift = liftForTurn(newHeading)
		if lift then
			-- Rise no faster than the boat normally does; the turn waits until there is room.
			local rise = math.min(lift, DriverConfig.VerticalSpeed * SubConfig.StudsPerMeter * dt)
			depth = math.max(depth - rise / SubConfig.StudsPerMeter, 0)
			if rise == lift then
				heading = newHeading
			end
		end
	end

	local forward = SubState.forward(heading)
	local move = forward * speed * dt
	if move.Magnitude > 1e-4 then
		local lift = climbFor(move)
		if lift == nil then
			local impact = math.abs(speed)
			speed = 0
			for _, callback in impactCallbacks do
				task.spawn(callback, impact)
			end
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

-- Calls back with the speed (studs per second) every time the hull runs into something solid.
function DriverService.onImpact(callback: (speed: number) -> ())
	table.insert(impactCallbacks, callback)
end

-- Puts the boat back to the start (after SubStateService.reset).
function DriverService.reset()
	resetControls()
	local snapshot = SubStateService.getSnapshot()
	heading, posX, posZ, speed, depth = snapshot.heading, snapshot.posX, snapshot.posZ, snapshot.speed, snapshot.depth
end

function DriverService.init() end

function DriverService.start()
	DriverService.reset()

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
