--!strict
-- One dive from start to end: leave the pier, record the signals of a zone, find the way down
-- to the next one (Config/Descent) or, if the first zone is the only one, come back alive.
-- Then everything resets and the next dive begins; a crew lost in a deeper zone starts again
-- from the last way down. Numbers and texts: Config/Mission.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DescentConfig = require(Shared:WaitForChild("Config"):WaitForChild("Descent") :: ModuleScript)
local MissionConfig = require(Shared:WaitForChild("Config"):WaitForChild("Mission") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubConfig = require(Shared:WaitForChild("Config"):WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades") :: ModuleScript)
local Services = script.Parent
local CreatureService = require(Services:WaitForChild("CreatureService") :: ModuleScript)
local DiverService = require(Services:WaitForChild("DiverService") :: ModuleScript)
local DriverService = require(Services:WaitForChild("DriverService") :: ModuleScript)
local FindService = require(Services:WaitForChild("FindService") :: ModuleScript)
local MechanicService = require(Services:WaitForChild("MechanicService") :: ModuleScript)
local RadioService = require(Services:WaitForChild("RadioService") :: ModuleScript)
local SonarService = require(Services:WaitForChild("SonarService") :: ModuleScript)
local SubStateService = require(Services:WaitForChild("SubStateService") :: ModuleScript)
local ZoneService = require(Services:WaitForChild("ZoneService") :: ModuleScript)

local MissionService = {}

local signalsDone = 0
local recording = 0
local diveTime = 0

-- The last way down: what the crew had there, to start from it again.
type Checkpoint = { parts: number, upgrades: { [UpgradeConfig.Id]: number }, diveTime: number }
local checkpoint: Checkpoint? = nil

-- The shaft
local fromMeters = 0
local shaftTime = 0
local nextDiverHint = 0

local function message(key: string, value: string?)
	Net.get(Net.Names.Message):FireAllClients(key, value)
end

local function signalsHere(): { MissionConfig.Signal }
	return MissionConfig.Signals[ZoneService.zone().id] or {}
end

local function signalPosition(): Vector3?
	local signal = signalsHere()[signalsDone + 1]
	if signal == nil then
		return nil
	end
	return signal.position or (if signal.marker then ZoneService.marker(signal.marker) else nil)
end

-- What the crew does next in this zone: the next record or, when there is none, the way down.
local function setGoal(phase: SubState.Phase)
	local position = signalPosition()
	if position == nil then
		if signalsDone < #signalsHere() then
			warn(
				`[MissionService] No place for signal {signalsDone + 1} of {ZoneService.zone().id}: check World.Markers`
			)
		end
		phase = "Passage"
		position = ZoneService.exitPosition()
		if position == nil then
			warn(`[MissionService] No way down in {ZoneService.zone().id}: World.Markers.Exit is missing`)
		end
	end
	SubStateService.setSignal(position)
	SubStateService.setPhase(phase)
end

-- The boat at the start of the zone, bow to -Z.
local function placeBoat()
	local start = ZoneService.startPosition()
	SubStateService.setDepth(-start.Y / SubConfig.StudsPerMeter)
	SubStateService.setMotion(0, start.X, start.Z, 0)
end

local function reset()
	local saved = checkpoint
	signalsDone, recording, diveTime = 0, 0, if saved then saved.diveTime else 0
	SubStateService.reset()
	if saved == nil then
		ZoneService.load(1)
	else
		SubStateService.addParts(saved.parts)
		for id, level in saved.upgrades do
			SubStateService.setUpgrade(id, level)
		end
	end
	placeBoat()
	DriverService.reset()
	MechanicService.reset()
	SonarService.reset()
	CreatureService.reset()
	DiverService.reset()
	FindService.reset()
	RadioService.reset()
	setGoal(if saved then "Search" else "Ready")
end

local function finish(phase: SubState.Phase, reason: string?)
	SubStateService.setPhase(phase, reason)
	if phase == "Won" then
		checkpoint = nil
	end
	task.wait(MissionConfig.ResultTime)
	reset()
end

local function updateSignal(dt: number, snapshot: SubState.Snapshot)
	local signal = signalPosition()
	if signal == nil then
		return
	end
	local near = (signal - SubState.worldPosition(snapshot)).Magnitude <= MissionConfig.RecordRange
	local still = math.abs(snapshot.speed) <= MissionConfig.RecordMaxSpeed
	if near and still and snapshot.battery > 0 and SonarService.isManned() then
		recording += dt / MissionConfig.RecordTime
	else
		recording = math.max(recording - MissionConfig.RecordDecay * dt, 0)
	end
	if recording < 1 then
		SubStateService.setRecording(recording)
		return
	end

	recording = 0
	signalsDone += 1
	SubStateService.setRecording(0)
	SubStateService.setSignalsDone(signalsDone)
	SubStateService.setCourse(nil)
	if signalsDone < #signalsHere() then
		SubStateService.setSignal(signalPosition())
	elseif ZoneService.index() > 1 or ZoneService.hasNext() then
		setGoal("Passage")
		message("Passage")
	else
		SubStateService.setSignal(nil)
		SubStateService.setPhase("Return")
		message("Voice")
		Net.get(Net.Names.Cue):FireAllClients("Voice")
		CreatureService.provoke()
	end
end

-- The boat sinks into the shaft. The map changes behind the curtain that the clients close.
local function beginDescent()
	local model = SubStateService.getModel()
	fromMeters = SubStateService.getSnapshot().meters
	DriverService.hold()
	SubStateService.setSignal(nil)
	SubStateService.setCourse(nil)
	SubStateService.setPhase("Descent")
	CreatureService.reset()
	message("Descent")
	Net.get(Net.Names.Cue):FireAllClients("Creak")
	task.wait(DescentConfig.CurtainHold)

	local upgrades: { [UpgradeConfig.Id]: number } = {}
	for _, id in UpgradeConfig.Order do
		upgrades[id] = SubState.upgrade(model, id)
	end
	checkpoint = { parts = SubState.parts(model), upgrades = upgrades, diveTime = diveTime }

	signalsDone, recording, shaftTime = 0, 0, 0
	ZoneService.load(ZoneService.index() + 1)
	SubStateService.setSignalsDone(0)
	placeBoat()
	SubStateService.setMeters(fromMeters)
	SubStateService.setDescent(Workspace:GetServerTimeNow())
	FindService.reset()
end

local function updateDescent(dt: number)
	local model = SubStateService.getModel()
	local before = shaftTime
	shaftTime += dt
	for _, at in DescentConfig.CreakAt do
		if before < at and shaftTime >= at then
			Net.get(Net.Names.Cue):FireAllClients("Creak")
		end
	end
	if before < DescentConfig.RestAfter and shaftTime >= DescentConfig.RestAfter then
		message("DescentRest")
	end

	local zone = ZoneService.zone()
	local left = SubState.heightAboveMap(model)
	if left > 0 then
		local part = left / SubState.descentHeight(DescentConfig.Time)
		SubStateService.setMeters(zone.mapDepth + (fromMeters - zone.mapDepth) * part)
		return
	end
	-- What the crew built or used up on the way counts if they have to start from here.
	local saved = checkpoint
	if saved then
		saved.parts = SubState.parts(model)
		for _, id in UpgradeConfig.Order do
			saved.upgrades[id] = SubState.upgrade(model, id)
		end
		saved.diveTime = diveTime
	end
	SubStateService.setDescent(nil)
	placeBoat()
	DriverService.reset()
	setGoal("Search")
	message("Arrived", zone.name)
end

-- All records of the zone are found: wait until the boat stands over the way down.
local function updatePassage(position: Vector3)
	local exit = ZoneService.exitPosition()
	if exit == nil then
		return
	end
	local away = Vector3.new(position.X - exit.X, 0, position.Z - exit.Z).Magnitude
	if away > DescentConfig.ExitRange or position.Y > exit.Y + DescentConfig.ExitAbove then
		return
	end
	if DiverService.isAnyoneOutside() then
		if os.clock() >= nextDiverHint then
			nextDiverHint = os.clock() + DescentConfig.DiverRepeat
			message("DescentDiver")
		end
	elseif ZoneService.hasNext() then
		beginDescent()
	else
		finish("Won")
	end
end

local function step(dt: number)
	local model = SubStateService.getModel()
	local snapshot = SubStateService.getSnapshot()
	local position = SubState.worldPosition(snapshot)
	if SubState.phase(model) == "Ready" then
		if (position - MissionConfig.HomePosition).Magnitude >= MissionConfig.StartDistance then
			SubStateService.setPhase("Search")
			message("Start")
		end
		return
	end

	diveTime += dt
	SubStateService.setDiveTime(math.floor(diveTime))
	local phase = SubState.phase(model)
	if phase == "Search" then
		updateSignal(dt, snapshot)
	end

	if snapshot.hull <= 0 then
		finish("Lost", "Hull")
	elseif snapshot.air <= 0 then
		finish("Lost", "Air")
	elseif phase == "Descent" then
		updateDescent(dt)
	elseif phase == "Passage" then
		updatePassage(position)
	elseif phase == "Return" then
		local home = MissionConfig.HomePosition
		local away = Vector3.new(position.X - home.X, 0, position.Z - home.Z).Magnitude
		if away <= MissionConfig.HomeRange and snapshot.depth <= MissionConfig.HomeDepth then
			finish("Won")
		end
	end
end

function MissionService.init() end

function MissionService.start()
	SubStateService.setSignal(signalPosition())
	while true do
		step(task.wait(MissionConfig.UpdateInterval))
	end
end

return MissionService
