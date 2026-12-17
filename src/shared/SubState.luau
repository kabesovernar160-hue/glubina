--!strict
-- Shared contract for the submarine state.
-- The server owns the values (SubStateService) and stores them as attributes
-- on the submarine model. Clients only read them with the helpers below.

local Workspace = game:GetService("Workspace")

local SubConfig = require(script.Parent.Config.Sub)
local Zones = require(script.Parent.Config.Zones)

export type PowerSplit = {
	engine: number,
	lights: number,
	sonar: number,
	oxygen: number,
}

export type Snapshot = {
	depth: number,
	battery: number,
	hull: number,
	noise: number,
	power: PowerSplit,
	heading: number,
	posX: number,
	posZ: number,
	speed: number,
	lightsOn: boolean,
}

local SubState = {}

SubState.Attributes = table.freeze({
	Depth = "Depth",
	Battery = "Battery",
	Hull = "Hull",
	Noise = "Noise",
	PowerEngine = "PowerEngine",
	PowerLights = "PowerLights",
	PowerSonar = "PowerSonar",
	PowerOxygen = "PowerOxygen",
	-- Motion (Driver zone). The cabin stands still; these say where it is in the world.
	Heading = "Heading", -- degrees, 0 = facing -Z, positive turns left
	PosX = "PosX", -- studs, world X
	PosZ = "PosZ", -- studs, world Z
	Speed = "Speed", -- studs per second, negative = reverse
	LightsOn = "LightsOn", -- boolean, headlights switch
})

local Attr = SubState.Attributes

local function readNumber(model: Model, name: string): number
	local value = model:GetAttribute(name)
	if type(value) == "number" then
		return value
	end
	return 0
end

local function readBool(model: Model, name: string): boolean
	return model:GetAttribute(name) == true
end

function SubState.findModel(): Model?
	local found = Workspace:FindFirstChild(SubConfig.ModelName)
	if found and found:IsA("Model") then
		return found
	end
	return nil
end

-- Client side: waits until the server has the model in Workspace.
function SubState.waitForModel(timeout: number?): Model?
	local found = Workspace:WaitForChild(SubConfig.ModelName, timeout or 30)
	if found and found:IsA("Model") then
		return found
	end
	return nil
end

function SubState.read(model: Model): Snapshot
	return {
		depth = readNumber(model, Attr.Depth),
		battery = readNumber(model, Attr.Battery),
		hull = readNumber(model, Attr.Hull),
		noise = readNumber(model, Attr.Noise),
		power = {
			engine = readNumber(model, Attr.PowerEngine),
			lights = readNumber(model, Attr.PowerLights),
			sonar = readNumber(model, Attr.PowerSonar),
			oxygen = readNumber(model, Attr.PowerOxygen),
		},
		heading = readNumber(model, Attr.Heading),
		posX = readNumber(model, Attr.PosX),
		posZ = readNumber(model, Attr.PosZ),
		speed = readNumber(model, Attr.Speed),
		lightsOn = readBool(model, Attr.LightsOn),
	}
end

-- Forward direction in the world for a heading in degrees (0 = -Z, positive turns left).
function SubState.forward(heading: number): Vector3
	local angle = math.rad(heading)
	return Vector3.new(-math.sin(angle), 0, -math.cos(angle))
end

-- Transform from world coordinates to cabin coordinates.
-- The cabin stands at the origin facing -Z; everything outside (Workspace.World,
-- creatures) is shown at worldToCabin(...) * worldCFrame.
function SubState.worldToCabin(heading: number, posX: number, posZ: number, depth: number): CFrame
	local position = Vector3.new(posX, -depth * SubConfig.StudsPerMeter, posZ)
	return CFrame.Angles(0, -math.rad(heading), 0) * CFrame.new(-position)
end

-- Fires callback(value) whenever the given attribute changes.
function SubState.observe(model: Model, attribute: string, callback: (number) -> ()): RBXScriptConnection
	return model:GetAttributeChangedSignal(attribute):Connect(function()
		callback(readNumber(model, attribute))
	end)
end

function SubState.zoneForDepth(depth: number): Zones.Zone?
	for _, zone in Zones do
		if depth >= zone.minDepth and depth <= zone.maxDepth then
			return zone
		end
	end
	return nil
end

return SubState
