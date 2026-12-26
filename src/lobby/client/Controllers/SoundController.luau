--!strict
-- Sound of the dock: water, drops, the old radio that whispers, hatch and hull when a boat leaves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("Config") :: ModuleScript)
local Sounds =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Sounds") :: ModuleScript)
local Attributes = Config.Attributes
local RADIO = Config.Radio

local SoundController = {}

local random = Random.new()

local function newPlayer(asset: string, volume: number, speed: number, looping: boolean, target: Instance): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Volume = volume
	player.PlaybackSpeed = speed
	player.Looping = looping
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = target
	wire.Parent = player
	player.Parent = target.Parent
	return player
end

local function newEmitter(part: BasePart, range: number): AudioEmitter
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [12] = 0.7, [range * 0.5] = 0.25, [range] = 0 })
	emitter.Parent = part
	return emitter
end

local function playOnce(cue: { assets: { string }, volume: number, speed: number }, emitter: AudioEmitter)
	local player = newPlayer(cue.assets[random:NextInteger(1, #cue.assets)], cue.volume, cue.speed, false, emitter)
	player.Ended:Connect(function()
		player:Destroy()
	end)
	player:Play()
	-- If the asset never loads, Ended never fires.
	task.delay(30, function()
		player:Destroy()
	end)
end

local function radio(part: BasePart)
	local player =
		newPlayer(Sounds.RadioLoop.asset, RADIO.Volume, Sounds.RadioLoop.speed, true, newEmitter(part, RADIO.Range))
	while true do
		task.wait(random:NextNumber(RADIO.QuietMin, RADIO.QuietMax))
		player:Play()
		task.wait(random:NextNumber(RADIO.TalkMin, RADIO.TalkMax))
		player:Stop()
	end
end

function SoundController.start()
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = SoundService
	newPlayer(Sounds.Loops.Sea.asset, Config.SeaVolume, 0.8, true, output):Play()
	newPlayer(Sounds.Loops.Drip.asset, Config.DripVolume, 0.8, true, output):Play()

	local dock = Workspace:WaitForChild("Dock")
	for index = 1, 4 do
		local berth = dock:WaitForChild("Berths"):WaitForChild(`Berth{index}`)
		local emitter = newEmitter(berth:WaitForChild("Hatch") :: BasePart, 160)
		berth:GetAttributeChangedSignal(Attributes.State):Connect(function()
			if berth:GetAttribute(Attributes.State) == "Leaving" then
				playOnce(Sounds.Cues.Airlock :: any, emitter)
				task.delay(Config.DiveTime * 0.4, playOnce, Sounds.Cues.Creak :: any, emitter)
			end
		end)
	end
	radio(dock:WaitForChild("Life"):WaitForChild("Radio") :: BasePart)
end

return SoundController
