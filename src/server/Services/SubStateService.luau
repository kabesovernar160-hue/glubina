--!strict
-- Owner of the submarine state contract (depth, battery, hull, noise, air, water, leaks,
-- power split, mission phase).
-- Values are stored as attributes on the submarine model so clients can read them
-- without remotes (see Shared/SubState). Change them ONLY through this service.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SubConfig = require(Shared:WaitForChild("Config"):WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades") :: ModuleScript)

local Zones = require(Shared:WaitForChild("Config"):WaitForChild("Zones") :: ModuleScript)

type PowerSplit = SubState.PowerSplit
type Snapshot = SubState.Snapshot

local Attr = SubState.Attributes

local SubStateService = {}

local model: Model? = nil

local function getModel(): Model
	local current = model
	assert(current, "SubStateService used before init()")
	return current
end

local function assertFinite(value: number, label: string)
	assert(type(value) == "number", `{label} must be a number`)
	assert(value == value and value ~= math.huge and value ~= -math.huge, `{label} must be finite`)
end

local function read(name: string): number
	local value = getModel():GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function write(name: string, value: number, maxValue: number): number
	local clamped = math.clamp(value, 0, maxValue)
	getModel():SetAttribute(name, clamped)
	return clamped
end

function SubStateService.init()
	local found = SubState.findModel()
	if found == nil then
		warn(`[SubStateService] Model "{SubConfig.ModelName}" not found in Workspace, creating an empty placeholder`)
		local placeholder = Instance.new("Model")
		placeholder.Name = SubConfig.ModelName
		placeholder.Parent = Workspace
		found = placeholder
	end
	model = found
	SubStateService.setZone(Zones[1])
	SubStateService.reset()
end

-- Puts everything back to the start of a dive. The zone stays: ZoneService changes it.
function SubStateService.reset()
	SubStateService.setDescent(nil)
	SubStateService.setSignal(nil)
	SubStateService.setDepth(SubConfig.StartDepth)
	write(Attr.Battery, SubConfig.BatteryMax, SubConfig.BatteryMax)
	write(Attr.Hull, SubConfig.HullMax, SubConfig.HullMax)
	write(Attr.Noise, 0, SubConfig.NoiseMax)
	write(Attr.Air, SubConfig.AirMax, SubConfig.AirMax)
	SubStateService.setPowerSplit(SubConfig.DefaultPower)
	SubStateService.setMotion(0, 0, 0, 0)
	SubStateService.setLights(false)
	for _, room in SubConfig.Rooms do
		write(SubState.waterAttribute(room), 0, 1)
	end
	for _, point in SubState.leakPoints(getModel()) do
		SubStateService.setLeak(point, false)
	end
	SubStateService.setPhase("Ready")
	SubStateService.setSignalsDone(0)
	SubStateService.setRecording(0)
	SubStateService.setDiveTime(0)
	getModel():SetAttribute(Attr.Pings, 0)
	SubStateService.setCourse(nil)
	SubStateService.setCreatureKnown(false)
	getModel():SetAttribute(UpgradeConfig.PartsAttribute, 0)
	for _, id in UpgradeConfig.Order do
		getModel():SetAttribute(UpgradeConfig.Prefix .. id, 0)
	end
end

function SubStateService.getModel(): Model
	return getModel()
end

function SubStateService.getSnapshot(): Snapshot
	return SubState.read(getModel())
end

function SubStateService.setDepth(depth: number): number
	assertFinite(depth, "depth")
	local written = write(Attr.Depth, depth, SubConfig.MaxDepth)
	local zone = SubState.zone(getModel())
	SubStateService.setMeters(zone.mapDepth + written * zone.depthScale)
	return written
end

-- What the depth gauge shows. Outside the shaft setDepth does it.
function SubStateService.setMeters(meters: number)
	assertFinite(meters, "meters")
	write(Attr.Meters, meters, SubConfig.MaxDepth)
end

function SubStateService.setZone(zone: Zones.Zone)
	getModel():SetAttribute(Attr.Zone, zone.id)
end

-- Server time when the boat entered the shaft, or nil when it is out of it.
function SubStateService.setDescent(startedAt: number?)
	getModel():SetAttribute(Attr.DescentStart, startedAt)
end

-- Positive delta charges, negative drains. Returns the new value.
function SubStateService.addBattery(delta: number): number
	assertFinite(delta, "battery delta")
	return write(Attr.Battery, read(Attr.Battery) + delta, SubConfig.BatteryMax)
end

-- Positive delta repairs, negative damages (a stronger hull takes less). Returns the new value.
function SubStateService.addHull(delta: number): number
	assertFinite(delta, "hull delta")
	if delta < 0 then
		delta *= UpgradeConfig.Damage[SubState.upgrade(getModel(), "Hull") + 1]
	end
	return write(Attr.Hull, read(Attr.Hull) + delta, SubConfig.HullMax)
end

-- Positive delta makes noise, negative calms down. Returns the new value.
function SubStateService.addNoise(delta: number): number
	assertFinite(delta, "noise delta")
	return write(Attr.Noise, read(Attr.Noise) + delta, SubConfig.NoiseMax)
end

-- Positive delta freshens the air, negative uses it up. Returns the new value.
function SubStateService.addAir(delta: number): number
	assertFinite(delta, "air delta")
	return write(Attr.Air, read(Attr.Air) + delta, SubConfig.AirMax)
end

-- Positive delta floods a room, negative pumps it out. Returns the new level, 0..1.
function SubStateService.addWater(room: string, delta: number): number
	assertFinite(delta, "water delta")
	assert(table.find(SubConfig.Rooms, room), `unknown room "{room}"`)
	local name = SubState.waterAttribute(room)
	return write(name, read(name) + delta, 1)
end

-- Opens or closes a leak at one of Submarine.Points.LeakPoint*.
function SubStateService.setLeak(point: BasePart, open: boolean)
	point:SetAttribute(SubState.LeakAttribute, open)
end

-- Mission zone ---------------------------------------------------------------

function SubStateService.setPhase(phase: SubState.Phase, lostReason: string?)
	getModel():SetAttribute(Attr.LostReason, lostReason)
	getModel():SetAttribute(Attr.Phase, phase)
end

function SubStateService.setSignalsDone(count: number)
	assertFinite(count, "signals done")
	getModel():SetAttribute(Attr.SignalsDone, count)
end

-- The point the crew looks for now (world), or nil.
function SubStateService.setSignal(point: Vector3?)
	getModel():SetAttribute(Attr.Signal, point)
end

function SubStateService.setRecording(progress: number)
	assertFinite(progress, "recording")
	write(Attr.Recording, progress, 1)
end

function SubStateService.setDiveTime(seconds: number)
	assertFinite(seconds, "dive time")
	getModel():SetAttribute(Attr.DiveTime, seconds)
end

function SubStateService.countPing()
	getModel():SetAttribute(Attr.Pings, read(Attr.Pings) + 1)
end

function SubStateService.setCourse(point: Vector3?, exact: boolean?)
	getModel():SetAttribute(Attr.CourseExact, exact == true)
	getModel():SetAttribute(Attr.Course, point)
end

function SubStateService.setCreatureKnown(known: boolean)
	getModel():SetAttribute(Attr.CreatureKnown, known)
end

-- Spare parts on board: positive when a diver brings them, negative when they are used.
function SubStateService.addParts(delta: number): number
	assertFinite(delta, "parts delta")
	local value = math.max(SubState.parts(getModel()) + delta, 0)
	getModel():SetAttribute(UpgradeConfig.PartsAttribute, value)
	return value
end

function SubStateService.setUpgrade(id: UpgradeConfig.Id, level: number)
	assertFinite(level, "upgrade level")
	getModel():SetAttribute(UpgradeConfig.Prefix .. id, math.clamp(level, 0, UpgradeConfig.MaxLevel))
end

-- Driver zone: where the submarine is in the world. Heading in degrees
-- (0 = facing -Z, positive turns left), position and speed in studs.
function SubStateService.setMotion(heading: number, posX: number, posZ: number, speed: number)
	assertFinite(heading, "heading")
	assertFinite(posX, "posX")
	assertFinite(posZ, "posZ")
	assertFinite(speed, "speed")
	local current = getModel()
	current:SetAttribute(Attr.Heading, heading % 360)
	current:SetAttribute(Attr.PosX, posX)
	current:SetAttribute(Attr.PosZ, posZ)
	current:SetAttribute(Attr.Speed, speed)
end

function SubStateService.setLights(on: boolean)
	assert(type(on) == "boolean", "lights must be a boolean")
	getModel():SetAttribute(Attr.LightsOn, on)
end

-- A sum above 1 is scaled down to 1. A smaller sum stays: unused energy saves the battery.
function SubStateService.setPowerSplit(split: PowerSplit)
	local parts = { split.engine, split.lights, split.sonar, split.oxygen }
	local total = 0
	for index, value in parts do
		assertFinite(value, `power share #{index}`)
		assert(value >= 0, "power shares must not be negative")
		total += value
	end

	local function share(value: number): number
		return if total > 1 then value / total else value
	end

	local current = getModel()
	current:SetAttribute(Attr.PowerEngine, share(split.engine))
	current:SetAttribute(Attr.PowerLights, share(split.lights))
	current:SetAttribute(Attr.PowerSonar, share(split.sonar))
	current:SetAttribute(Attr.PowerOxygen, share(split.oxygen))
end

return SubStateService
