--!strict
-- Sound of the boat: the sea, the engine, leaks, creaks of the hull and one-shot cues.
-- Also shakes the view when something hits the boat. Assets: Config/Sounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local MoodConfig = require(Config:WaitForChild("Mood") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local Sounds = require(Config:WaitForChild("Sounds") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

type Cue = { assets: { string }, volume: number, speed: number }

local SHAKE = { Hit = 1.4, Scrape = 0.6 }
local SHAKE_TIME = 0.8

local SoundController = {}

local output: AudioDeviceOutput? = nil
local random = Random.new()
local shakeLeft = 0
local shakeSize = 0

local function newPlayer(asset: string, volume: number, speed: number, looping: boolean): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Volume = volume
	player.PlaybackSpeed = speed
	player.Looping = looping
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	player.Parent = SoundService
	return player
end

local function playCue(name: string, gain: number)
	local cue = (Sounds.Cues :: { [string]: Cue })[name]
	if cue == nil or gain <= 0 then
		return
	end
	local asset = cue.assets[random:NextInteger(1, #cue.assets)]
	local player = newPlayer(asset, cue.volume * gain, cue.speed * random:NextNumber(0.94, 1.06), false)
	player.Ended:Connect(function()
		player:Destroy()
	end)
	player:Play()
	-- If the asset never loads, Ended never fires.
	task.delay(30, function()
		player:Destroy()
	end)
end

local function onCue(name: string, value: number?)
	local gain = 1
	if name == "Growl" and value then
		gain = math.clamp(1 - value / Sounds.GrowlRange, 0, 1)
	end
	playCue(name, gain)
	local size = (SHAKE :: { [string]: number })[name]
	if size then
		shakeSize = size
		shakeLeft = SHAKE_TIME
	end
end

local function updateShake(dt: number)
	if shakeLeft <= 0 then
		return
	end
	shakeLeft = math.max(shakeLeft - dt, 0)
	local humanoid = Crew.humanoid(Players.LocalPlayer)
	if humanoid then
		local power = shakeSize * (shakeLeft / SHAKE_TIME) ^ 2
		local t = os.clock() * 28
		humanoid.CameraOffset = Vector3.new(math.noise(t, 0), math.noise(0, t), math.noise(t, t)) * power * 2
	end
end

function SoundController.init()
	local created = Instance.new("AudioDeviceOutput")
	created.Name = "BoatOutput"
	created.Parent = SoundService
	output = created
end

function SoundController.start()
	Net.get(Net.Names.Cue).OnClientEvent:Connect(onCue)

	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end
	local loops: { [string]: AudioPlayer } = {}
	for name, loop in Sounds.Loops do
		loops[name] = newPlayer(loop.asset, 0, loop.speed, true)
		loops[name]:Play()
	end

	local nextCreak = os.clock() + Sounds.CreakMin
	RunService.Heartbeat:Connect(function(dt: number)
		updateShake(dt)
		local snapshot = SubState.read(sub)
		local leaks = 0
		for _, point in SubState.leakPoints(sub) do
			if point:GetAttribute(SubState.LeakAttribute) == true then
				leaks += 1
			end
		end
		local speed = math.clamp(math.abs(snapshot.speed) / DriverConfig.MaxSpeed, 0, 1.5)
		local alive = if snapshot.battery > 0 then 1 else 0
		local levels: { [string]: number } = {
			Sea = 1,
			Engine = (0.18 + 0.82 * speed) * alive,
			Leak = math.min(leaks, 3) / 2,
			Breath = if Crew.isOutside(Players.LocalPlayer) then 1 else 0,
			Drip = math.clamp((snapshot.meters - MoodConfig.DripStart) / MoodConfig.DripFull, 0, 1),
		}
		for name, player in loops do
			local base = (Sounds.Loops :: { [string]: { volume: number } })[name].volume
			player.Volume += (base * levels[name] - player.Volume) * math.min(dt * Sounds.Fade, 1)
		end

		if os.clock() >= nextCreak then
			nextCreak = os.clock() + random:NextNumber(Sounds.CreakMin, Sounds.CreakMax)
			if snapshot.meters >= Sounds.CreakDepth then
				playCue("Creak", 1)
			end
		end
	end)
end

return SoundController
