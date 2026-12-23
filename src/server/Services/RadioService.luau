--!strict
-- The radio calls the crew in a dive. It is loud: the creature hears it until someone comes
-- and switches it off. Answering marks the goal for the driver, but the creature comes at once.
-- Numbers: Config/Radio, texts: Config/Mission.Texts.Messages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local MissionConfig = require(Config:WaitForChild("Mission") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local RadioConfig = require(Config:WaitForChild("Radio") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local CreatureService = require(script.Parent:WaitForChild("CreatureService") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local STEP = 0.25

local RadioService = {}

local random = Random.new()
local radio: BasePart? = nil
local prompts: { ProximityPrompt } = {}
local waitFor = 0 -- seconds of the dive until the next call
local ringing = 0 -- seconds left, 0 = silent
local spoken = false
local calls = 0

local function message(key: string, name: string?)
	Net.get(Net.Names.Message):FireAllClients(key, name)
end

local function cue(name: string)
	Net.get(Net.Names.Cue):FireAllClients(name)
end

local function setCalling(calling: boolean)
	if radio then
		radio:SetAttribute(RadioConfig.CallingAttribute, calling)
	end
	for _, prompt in prompts do
		prompt.Enabled = calling
	end
end

local function silence()
	ringing = 0
	waitFor = random:NextNumber(RadioConfig.NextMin, RadioConfig.NextMax)
	setCalling(false)
end

local function ring()
	calls += 1
	ringing = RadioConfig.RingTime
	spoken = false
	setCalling(true)
	message("RadioOn")
end

local function speak()
	spoken = true
	local crew = Players:GetPlayers()
	local name = if #crew > 0 then crew[random:NextInteger(1, #crew)].DisplayName else nil
	message(RadioConfig.Calls[math.min(calls, #RadioConfig.Calls)], name)
	cue("Radio")
end

-- Where the crew has to go now, in the world.
local function goal(): Vector3
	local done = SubStateService.getModel():GetAttribute(SubState.Attributes.SignalsDone)
	local signal = MissionConfig.Signals[(if type(done) == "number" then done else 0) + 1]
	return if signal then signal.position else MissionConfig.HomePosition
end

local function buildPrompt(
	target: BasePart,
	text: string,
	hold: number,
	key: Enum.KeyCode,
	gamepadKey: Enum.KeyCode,
	offset: number,
	action: () -> ()
)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = text
	prompt.ObjectText = RadioConfig.Texts.Name
	prompt.ActionText = text
	prompt.HoldDuration = hold
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = gamepadKey
	prompt.UIOffset = Vector2.new(0, offset)
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.MaxActivationDistance = RadioConfig.Range
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = target
	prompt.Triggered:Connect(function(player: Player)
		if ringing > 0 and Crew.isNear(player, target.Position, RadioConfig.Range + 2) then
			cue("RadioSwitch")
			silence()
			action()
		end
	end)
	table.insert(prompts, prompt)
end

-- Extra noise of the boat while the radio talks (SonarService adds it).
function RadioService.noise(): number
	return if ringing > 0 then RadioConfig.Noise else 0
end

function RadioService.reset()
	calls = 0
	silence()
	waitFor = random:NextNumber(RadioConfig.FirstMin, RadioConfig.FirstMax)
end

function RadioService.init() end

function RadioService.start()
	local found = SubStateService.getModel():FindFirstChild(RadioConfig.PartName, true)
	if found == nil or not found:IsA("BasePart") then
		warn(`[RadioService] Part "{RadioConfig.PartName}" not found in the submarine, the radio stays silent`)
		return
	end
	if not RadioConfig.Enabled then
		return
	end
	radio = found
	local texts = RadioConfig.Texts
	buildPrompt(found, texts.Off, RadioConfig.OffTime, RadioConfig.OffKey, RadioConfig.OffGamepadKey, 0, function()
		message("RadioOff")
	end)
	buildPrompt(
		found,
		texts.Answer,
		RadioConfig.AnswerTime,
		RadioConfig.AnswerKey,
		RadioConfig.AnswerGamepadKey,
		76,
		function()
			message("RadioAnswered")
			SubStateService.setCourse(goal(), true)
			CreatureService.provoke()
		end
	)
	RadioService.reset()

	while true do
		local dt = task.wait(STEP)
		local diving = SubState.isDiving(SubStateService.getModel())
		local powered = SubStateService.getSnapshot().battery > 0
		if ringing > 0 then
			ringing -= dt
			if ringing <= 0 or not diving or not powered then
				silence()
			elseif not spoken and ringing <= RadioConfig.RingTime - RadioConfig.SpeechDelay then
				speak()
			end
		elseif diving and powered then
			waitFor -= dt
			if waitFor <= 0 then
				ring()
			end
		end
	end
end

return RadioService
