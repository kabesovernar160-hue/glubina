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
})

local Attr = SubState.Attributes

local function readNumber(model: Model, name: string): number
	local value = model:GetAttribute(name)
	if type(value) == "number" then
		return value
	end
	return 0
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
	}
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
