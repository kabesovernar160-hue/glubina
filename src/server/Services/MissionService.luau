--!strict
-- One dive from start to end: leave the pier, record the signals, come back alive.
-- Then everything resets and the next dive begins. Numbers and texts: Config/Mission.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MissionConfig = require(Shared:WaitForChild("Config"):WaitForChild("Mission") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local Services = script.Parent
local CreatureService = require(Services:WaitForChild("CreatureService") :: ModuleScript)
local DiverService = require(Services:WaitForChild("DiverService") :: ModuleScript)
local DriverService = require(Services:WaitForChild("DriverService") :: ModuleScript)
local FindService = require(Services:WaitForChild("FindService") :: ModuleScript)
local MechanicService = require(Services:WaitForChild("MechanicService") :: ModuleScript)
local RadioService = require(Services:WaitForChild("RadioService") :: ModuleScript)
local SonarService = require(Services:WaitForChild("SonarService") :: ModuleScript)
local SubStateService = require(Services:WaitForChild("SubStateService") :: ModuleScript)

local MissionService = {}

local signalsDone = 0
local recording = 0
local diveTime = 0

local function message(key: string)
	Net.get(Net.Names.Message):FireAllClients(key)
end

local function reset()
	signalsDone, recording, diveTime = 0, 0, 0
	SubStateService.reset()
	DriverService.reset()
	MechanicService.reset()
	SonarService.reset()
	CreatureService.reset()
	DiverService.reset()
	FindService.reset()
	RadioService.reset()
end

local function finish(phase: SubState.Phase, reason: string?)
	SubStateService.setPhase(phase, reason)
	task.wait(MissionConfig.ResultTime)
	reset()
end

local function updateSignal(dt: number, snapshot: SubState.Snapshot)
	local signal = MissionConfig.Signals[signalsDone + 1]
	if signal == nil then
		return
	end
	local near = (signal.position - SubState.worldPosition(snapshot)).Magnitude <= MissionConfig.RecordRange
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
	if signalsDone >= #MissionConfig.Signals then
		SubStateService.setPhase("Return")
		message("Voice")
		Net.get(Net.Names.Cue):FireAllClients("Voice")
		CreatureService.provoke()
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
	updateSignal(dt, snapshot)

	if snapshot.hull <= 0 then
		finish("Lost", "Hull")
	elseif snapshot.air <= 0 then
		finish("Lost", "Air")
	elseif SubState.phase(model) == "Return" then
		local home = MissionConfig.HomePosition
		local away = Vector3.new(position.X - home.X, 0, position.Z - home.Z).Magnitude
		if away <= MissionConfig.HomeRange and snapshot.depth <= MissionConfig.HomeDepth then
			finish("Won")
		end
	end
end

function MissionService.init() end

function MissionService.start()
	while true do
		step(task.wait(MissionConfig.UpdateInterval))
	end
end

return MissionService
