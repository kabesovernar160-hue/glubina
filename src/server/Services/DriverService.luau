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
local held = false -- the boat sinks by itself, the helm does nothing

local heading = 0
local posX = 0
local posZ = 0
local speed = 0
local depth = 0
local sinceWrite = 0
local stuckFor = 0 -- seconds the wheel is held without room to turn
local nextNoRoom = 0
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

-- True if a solid part is inside the hull box shrunk by margin studs on every side.
local function overlaps(frame: CFrame, margin: number): boolean
	local size = DriverConfig.HullSize - Vector3.one * margin * 2
	for _, part in Workspace:GetPartBoundsInBox(frame, size, overlapParams) do
		if part:IsA("Part") and part.Shape == Enum.PartType.Ball then
			-- The bounds of a ball are a box; the corners of that box are open water.
			local center = frame:PointToObjectSpace(part.Position)
			local nearest = center:Max(-size / 2):Min(size / 2)
			local radius = math.min(part.Size.X, part.Size.Y, part.Size.Z) / 2
			if (center - nearest).Magnitude < radius then
				return true
			end
		else
			return true
		end
	end
	return false
end

-- How deep something solid is in the hull box, in whole studs. TurnMargin or less is only a graze.
local function penetration(frame: CFrame): number
	for margin = DriverConfig.TurnMargin, DriverConfig.MaxPenetration do
		if not overlaps(frame, margin) then
			return margin
		end
	end
	return DriverConfig.MaxPenetration + 1
end

-- How high the hull can climb over a bump: at the surface there is no room above.
local function maxClimb(): number
	return math.min(DriverConfig.MaxClimb, depth * SubConfig.StudsPerMeter)
end

-- How many studs the hull must rise to turn to this heading without swinging the bow or the
-- tail into something, or nil if the way is blocked. If the hull already touches something,
-- it may turn as long as it does not get deeper, so the boat can always turn away.
local function liftForTurn(newHeading: number): number?
	local now: number? = nil
	for lift = 0, maxClimb(), DriverConfig.ClimbStep do
		local frame = hullFrame(newHeading, lift)
		if not overlaps(frame, DriverConfig.TurnMargin) then
			return lift
		end
		local current = now or penetration(hullFrame(heading, 0))
		now = current
		if current > DriverConfig.TurnMargin and penetration(frame) <= current then
			return lift
		end
	end
	return nil
end

-- When the bow or the tail rubs against a wall, the hull slides aside and keeps turning.
-- Returns the slide (studs, world space), or nil if there is no room.
local function slideForTurn(newHeading: number): Vector3?
	local frame = hullFrame(newHeading, 0)
	local current = penetration(hullFrame(heading, 0))
	local slide = DriverConfig.TurnSlide
	for _, offset in { frame.RightVector, -frame.RightVector, frame.LookVector, -frame.LookVector } do
		if penetration(frame + offset * slide) <= current then
			return offset * slide
		end
	end
	return nil
end

-- Tells the driver why the wheel does nothing.
local function reportNoRoom(dt: number)
	stuckFor += dt
	local player = driver
	if player and stuckFor >= DriverConfig.NoRoomAfter and os.clock() >= nextNoRoom then
		nextNoRoom = os.clock() + DriverConfig.NoRoomRepeat
		local key = if depth > DriverConfig.NoRoomDepth then "NoRoomRise" else "NoRoomBack"
		Net.get(Net.Names.Message):FireClient(player, key)
	end
end

-- True if moving the hull box by offset (studs, world space) hits something solid.
local function blocked(offset: Vector3): boolean
	local frame = hullFrame(heading, 0)
	if Workspace:Blockcast(frame, DriverConfig.HullSize, offset, castParams) then
		return true
	end
	-- The cast does not see what the hull already touches: do not go deeper into it.
	local after = frame + offset
	return overlaps(after, DriverConfig.TurnMargin) and penetration(after) > penetration(frame)
end

-- How many studs the hull must rise to make this horizontal move (low bumps on the
-- seabed are climbed over), or nil if the way is blocked.
local function climbFor(move: Vector3): number?
	if not blocked(move) then
		return 0
	end
	for lift = DriverConfig.ClimbStep, maxClimb(), DriverConfig.ClimbStep do
		local up = Vector3.new(0, lift, 0)
		if not blocked(up) and not blocked(move + up) then
			return lift
		end
	end
	return nil
end

local function step(dt: number)
	if held then
		return
	end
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
			if rise == lift then
				depth = math.max(depth - rise / SubConfig.StudsPerMeter, 0)
				heading = newHeading
			elseif not blocked(Vector3.new(0, rise, 0)) then
				depth = math.max(depth - rise / SubConfig.StudsPerMeter, 0)
			end
			stuckFor = 0
		else
			local slide = slideForTurn(newHeading)
			if slide then
				heading = newHeading
				posX += slide.X
				posZ += slide.Z
				stuckFor = 0
			else
				reportNoRoom(dt)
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
	if held or not canDrive(player) then
		return
	end
	driver = player
	throttle, turn, vertical = axis(newThrottle), axis(newTurn), axis(newVertical)
end

-- Calls back with the speed (studs per second) every time the hull runs into something solid.
function DriverService.onImpact(callback: (speed: number) -> ())
	table.insert(impactCallbacks, callback)
end

-- Takes the helm away while the boat sinks between two zones: only the driver's place in the
-- world is frozen, MissionService shows the depth.
function DriverService.hold()
	held = true
	resetControls()
	speed = 0
	SubStateService.setDepth(depth)
	SubStateService.setMotion(heading, posX, posZ, 0)
end

-- Puts the boat where the attributes say (after SubStateService.reset or a change of the zone).
function DriverService.reset()
	held = false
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
