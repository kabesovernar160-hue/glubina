--!strict
-- Shared contract for the submarine state.
-- The server owns the values (SubStateService) and stores them as attributes
-- on the submarine model. Clients only read them with the helpers below.

local Workspace = game:GetService("Workspace")

local DescentConfig = require(script.Parent.Config.Descent)
local SubConfig = require(script.Parent.Config.Sub)
local UpgradeConfig = require(script.Parent.Config.Upgrades)
local Zones = require(script.Parent.Config.Zones)

export type PowerSplit = {
	engine: number,
	lights: number,
	sonar: number,
	oxygen: number,
}

export type Snapshot = {
	depth: number, -- studs below the top of the map: where the boat is in Workspace.World
	meters: number, -- the same as the crew sees it on the depth gauge (Config/Zones)
	zone: Zones.Zone,
	battery: number,
	hull: number,
	noise: number,
	power: PowerSplit,
	heading: number,
	posX: number,
	posZ: number,
	speed: number,
	lightsOn: boolean,
	air: number,
}

-- Phases of one dive (MissionService). Passage: find the way down. Descent: sink to the next zone.
export type Phase = "Ready" | "Search" | "Return" | "Passage" | "Descent" | "Won" | "Lost"

local SubState = {}

SubState.Attributes = table.freeze({
	Depth = "Depth", -- studs, see Snapshot
	Meters = "Meters",
	Zone = "Zone", -- string, id from Config/Zones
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
	Air = "Air", -- 0..AirMax, air in the cabin
	-- Mission
	Phase = "Phase", -- string, see Phase
	SignalsDone = "SignalsDone", -- how many signals are recorded
	Signal = "Signal", -- Vector3, the world point the crew looks for now: a signal or the way down
	DescentStart = "DescentStart", -- server time when the boat entered the shaft, or nil
	Recording = "Recording", -- 0..1, progress of the current record
	Course = "Course", -- Vector3, the world point the sonar operator marked, or nil
	CourseExact = "CourseExact", -- boolean, the mark is on a contact, so its depth is known
	CreatureKnown = "CreatureKnown", -- boolean, the creature is scanned
	DiveTime = "DiveTime", -- seconds since the start of the dive
	Pings = "Pings", -- sonar pings sent in this dive
	LostReason = "LostReason", -- string, key of Config/Mission.Texts.Lost
})

local Attr = SubState.Attributes

local function readNumber(model: Model, name: string): number
	local value = model:GetAttribute(name)
	if type(value) == "number" then
		return value
	end
	return 0
end

-- The zone the boat is in and its number in Config/Zones.
function SubState.zone(model: Model): (Zones.Zone, number)
	local id = model:GetAttribute(Attr.Zone)
	for index, zone in Zones do
		if zone.id == id then
			return zone, index
		end
	end
	return Zones[1], 1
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
		meters = readNumber(model, Attr.Meters),
		zone = SubState.zone(model),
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
		air = readNumber(model, Attr.Air),
	}
end

-- Water in a room, 0..1. Rooms: Config/Sub.Rooms.
function SubState.waterAttribute(room: string): string
	return "Water" .. room
end

function SubState.water(model: Model, room: string): number
	return readNumber(model, SubState.waterAttribute(room))
end

function SubState.isFlooded(model: Model, room: string): boolean
	return SubState.water(model, room) >= SubConfig.FloodedAt
end

function SubState.phase(model: Model): Phase
	local value = model:GetAttribute(Attr.Phase)
	return if type(value) == "string" then value :: Phase else "Ready"
end

-- True while the crew is under way: hazards and the creature act only then.
function SubState.isDiving(model: Model): boolean
	local phase = SubState.phase(model)
	return phase == "Search" or phase == "Return" or phase == "Passage" or phase == "Descent"
end

function SubState.signal(model: Model): Vector3?
	local value = model:GetAttribute(Attr.Signal)
	return if typeof(value) == "Vector3" then value else nil
end

-- How far above the map the boat still is, in studs, with this many seconds of the shaft left.
function SubState.descentHeight(left: number): number
	local slow = DescentConfig.SlowTime
	if left <= 0 then
		return 0
	elseif left < slow then
		return DescentConfig.Speed * left * left / (2 * slow)
	end
	return DescentConfig.Speed * (left - slow / 2)
end

-- The same right now; 0 when the boat is not in the shaft. Server and clients count alike.
function SubState.heightAboveMap(model: Model): number
	local start = model:GetAttribute(Attr.DescentStart)
	if type(start) ~= "number" then
		return 0
	end
	return SubState.descentHeight(DescentConfig.Time - (Workspace:GetServerTimeNow() - start))
end

function SubState.course(model: Model): Vector3?
	local value = model:GetAttribute(Attr.Course)
	return if typeof(value) == "Vector3" then value else nil
end

-- World position of the middle of the hull.
function SubState.worldPosition(snapshot: Snapshot): Vector3
	return Vector3.new(snapshot.posX, -snapshot.depth * SubConfig.StudsPerMeter, snapshot.posZ)
end

-- Open leaks: attribute on the LeakPoint parts in Submarine.Points.
SubState.LeakAttribute = "Open"
SubState.LeakPrefix = "LeakPoint"

function SubState.leakPoints(model: Model): { BasePart }
	local points: { BasePart } = {}
	local folder = model:FindFirstChild("Points")
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("BasePart") and string.sub(child.Name, 1, #SubState.LeakPrefix) == SubState.LeakPrefix then
				table.insert(points, child)
			end
		end
	end
	return points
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

-- World position of a point given in cabin coordinates (a diver outside).
function SubState.cabinToWorld(snapshot: Snapshot, point: Vector3): Vector3
	return SubState.worldToCabin(snapshot.heading, snapshot.posX, snapshot.posZ, snapshot.depth):Inverse() * point
end

-- Spare parts on board and the level of an upgrade, 0..MaxLevel.
function SubState.parts(model: Model): number
	return readNumber(model, UpgradeConfig.PartsAttribute)
end

function SubState.upgrade(model: Model, id: UpgradeConfig.Id): number
	return math.clamp(readNumber(model, UpgradeConfig.Prefix .. id), 0, UpgradeConfig.MaxLevel)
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
