--!strict
-- Owner of the submarine state contract (depth, battery, hull, noise, power split).
-- Values are stored as attributes on the submarine model so clients can read them
-- without remotes (see Shared/SubState). Change them ONLY through this service.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SubConfig = require(Shared:WaitForChild("Config"):WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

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

	write(Attr.Depth, SubConfig.StartDepth, SubConfig.MaxDepth)
	write(Attr.Battery, SubConfig.BatteryMax, SubConfig.BatteryMax)
	write(Attr.Hull, SubConfig.HullMax, SubConfig.HullMax)
	write(Attr.Noise, 0, SubConfig.NoiseMax)
	SubStateService.setPowerSplit(SubConfig.DefaultPower)
	SubStateService.setMotion(0, 0, 0, 0)
	SubStateService.setLights(false)
end

function SubStateService.getModel(): Model
	return getModel()
end

function SubStateService.getSnapshot(): Snapshot
	return SubState.read(getModel())
end

function SubStateService.setDepth(depth: number): number
	assertFinite(depth, "depth")
	return write(Attr.Depth, depth, SubConfig.MaxDepth)
end

-- Positive delta charges, negative drains. Returns the new value.
function SubStateService.addBattery(delta: number): number
	assertFinite(delta, "battery delta")
	return write(Attr.Battery, read(Attr.Battery) + delta, SubConfig.BatteryMax)
end

-- Positive delta repairs, negative damages. Returns the new value.
function SubStateService.addHull(delta: number): number
	assertFinite(delta, "hull delta")
	return write(Attr.Hull, read(Attr.Hull) + delta, SubConfig.HullMax)
end

-- Positive delta makes noise, negative calms down. Returns the new value.
function SubStateService.addNoise(delta: number): number
	assertFinite(delta, "noise delta")
	return write(Attr.Noise, read(Attr.Noise) + delta, SubConfig.NoiseMax)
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

-- Shares are normalized so they sum to 1. All zeros turns every consumer off.
function SubStateService.setPowerSplit(split: PowerSplit)
	local parts = { split.engine, split.lights, split.sonar, split.oxygen }
	local total = 0
	for index, value in parts do
		assertFinite(value, `power share #{index}`)
		assert(value >= 0, "power shares must not be negative")
		total += value
	end

	local function share(value: number): number
		return if total > 0 then value / total else 0
	end

	local current = getModel()
	current:SetAttribute(Attr.PowerEngine, share(split.engine))
	current:SetAttribute(Attr.PowerLights, share(split.lights))
	current:SetAttribute(Attr.PowerSonar, share(split.sonar))
	current:SetAttribute(Attr.PowerOxygen, share(split.oxygen))
end

return SubStateService
