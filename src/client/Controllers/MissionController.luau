--!strict
-- Shows the dive to the crew: the current goal, messages, found records, the result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local MissionConfig = require(Config:WaitForChild("Mission") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local Zones = require(Config:WaitForChild("Zones") :: ModuleScript)
local MissionPanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("MissionPanel") :: ModuleScript)

local Attr = SubState.Attributes
local Texts = MissionConfig.Texts
local localPlayer = Players.LocalPlayer

local MESSAGE_TIME = 5
local RECORD_TIME = 11
local GOAL_INTERVAL = 0.2
-- Messages that must stand out.
local URGENT = {
	Leak = true,
	Hit = true,
	CreatureHunt = true,
	NoBattery = true,
	LowAir = true,
	LowBattery = true,
	RadioOn = true,
	DiverTow = true,
	DiverLowAir = true,
	DiverDanger = true,
	DiverBlackout = true,
	DiverHit = true,
	DiverSignalPull = true,
	DiverSignalDanger = true,
	CreatureDiver = true,
}

local MissionController = {}

local panel: MissionPanel.Panel? = nil

local function numberOf(sub: Model, name: string): number
	local value = sub:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function signalsOf(sub: Model): { MissionConfig.Signal }
	local zone = SubState.zone(sub)
	return MissionConfig.Signals[zone.id] or {}
end

local function goalText(sub: Model): string
	local phase = SubState.phase(sub)
	if phase == "Ready" then
		return Texts.Ready
	elseif phase == "Return" then
		return Texts.Return
	elseif phase == "Passage" then
		return Texts.Passage
	elseif phase == "Descent" then
		return Texts.Descent
	elseif phase ~= "Search" then
		return ""
	end
	local done = numberOf(sub, Attr.SignalsDone)
	local signal = SubState.signal(sub)
	if signal then
		if numberOf(sub, Attr.Recording) > 0.01 then
			return Texts.Recording
		end
		local position = SubState.worldPosition(SubState.read(sub))
		if (signal - position).Magnitude <= MissionConfig.RecordRange then
			return Texts.Near
		end
	end
	return string.format(Texts.Search, done + 1, #signalsOf(sub))
end

local function showResult(view: MissionPanel.Panel, sub: Model, phase: SubState.Phase)
	local seconds = numberOf(sub, Attr.DiveTime)
	local reason = sub:GetAttribute(Attr.LostReason)
	local _, index = SubState.zone(sub)
	-- Records of the zones above count too.
	local found, total = numberOf(sub, Attr.SignalsDone), #signalsOf(sub)
	for above = 1, index - 1 do
		local count = #(MissionConfig.Signals[Zones[above].id] or {})
		found += count
		total += count
	end
	local text = if phase == "Won"
		then (if index > 1 then Texts.WonDeep else Texts.WonText)
		else (Texts.Lost :: { [string]: string })[if type(reason) == "string" then reason else "Hull"]
	local heading = if phase == "Lost" then Texts.LostTitle elseif index > 1 then Texts.WonDeepTitle else Texts.Won
	view.showResult(phase == "Won", heading, text, {
		{ icon = "Clock", name = Texts.ResultTime, value = string.format("%d:%02d", seconds // 60, seconds % 60) },
		{
			icon = "Record",
			name = Texts.ResultSignals,
			value = `{found} / {total}`,
		},
		{ icon = "Hull", name = Texts.ResultHull, value = `{math.ceil(numberOf(sub, Attr.Hull))}%` },
		{ icon = "Sonar", name = Texts.ResultPings, value = tostring(numberOf(sub, Attr.Pings)) },
	})
	local again = phase == "Lost" and index > 1
	task.spawn(function()
		for left = MissionConfig.ResultTime, 1, -1 do
			view.setCountdown(left, again)
			task.wait(1)
		end
	end)
end

function MissionController.init()
	panel = MissionPanel.build(localPlayer:FindFirstChildOfClass("PlayerGui"))
end

function MissionController.start()
	local view = panel
	if view == nil then
		return
	end
	if view.gui.Parent == nil then
		view.gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end
	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end

	Net.get(Net.Names.Message).OnClientEvent:Connect(function(key: string, name: string?)
		local text = (Texts.Messages :: { [string]: string })[key]
		if text then
			view.showMessage(if name then string.format(text, name) else text, MESSAGE_TIME, URGENT[key] == true)
		end
	end)

	sub:GetAttributeChangedSignal(Attr.SignalsDone):Connect(function()
		local signal = signalsOf(sub)[numberOf(sub, Attr.SignalsDone)]
		if signal then
			view.showRecord(signal.title, signal.record, RECORD_TIME)
		end
	end)

	local function onPhase()
		local phase = SubState.phase(sub)
		if phase == "Won" or phase == "Lost" then
			showResult(view, sub, phase)
		else
			view.hideResult()
		end
	end
	sub:GetAttributeChangedSignal(Attr.Phase):Connect(onPhase)
	onPhase()

	local points = sub:FindFirstChild("Points")
	local scanner = if points then points:FindFirstChild(DiverConfig.PostName) else nil
	local shownScan = 0
	local scanUntil = 0
	local since = GOAL_INTERVAL
	RunService.RenderStepped:Connect(function(dt: number)
		since += dt
		if since < GOAL_INTERVAL then
			return
		end
		since = 0
		local humanoid = Crew.humanoid(localPlayer)
		local seat = if humanoid then humanoid.SeatPart else nil
		view.setCompass(seat ~= nil and seat.Name == DriverConfig.DriverSeatName)
		local recording = numberOf(sub, Attr.Recording)
		local scan = if scanner then scanner:GetAttribute(DiverConfig.ScanAttribute) else nil
		local scanValue = if type(scan) == "number" then scan else 0
		if scanValue > shownScan then
			scanUntil = os.clock() + 1.5
		end
		shownScan = scanValue
		if os.clock() < scanUntil then
			view.setGoal(string.format(DiverConfig.Texts.Scanning, math.floor(scanValue * 100)))
			view.setProgress(scanValue)
		else
			view.setGoal(goalText(sub))
			view.setProgress(if recording > 0.01 then recording else nil)
		end
	end)
end

return MissionController
