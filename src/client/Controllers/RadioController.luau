--!strict
-- The radio on the bridge as the crew sees and hears it: while it calls, its dial blinks
-- and static comes from where it stands. The server decides when (RadioService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local RadioConfig = require(Config:WaitForChild("Radio") :: ModuleScript)
local Sounds = require(Config:WaitForChild("Sounds") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

local RadioController = {}

local function buildSound(part: BasePart): AudioPlayer
	-- 3D sound is heard from the camera: SoundService.DefaultListenerLocation of the place.
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [10] = 0.6, [30] = 0.2, [RadioConfig.SoundRange] = 0 })
	emitter.Parent = part
	local player = Instance.new("AudioPlayer")
	player.Asset = Sounds.RadioLoop.asset
	player.Volume = Sounds.RadioLoop.volume
	player.PlaybackSpeed = Sounds.RadioLoop.speed
	player.Looping = true
	player.Parent = part
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = emitter
	wire.Parent = player
	return player
end

function RadioController.start()
	local sub = SubState.waitForModel()
	local common = if sub then sub:WaitForChild("Common", 10) else nil
	local part = if common then common:WaitForChild(RadioConfig.PartName, 10) else nil
	if part == nil or not part:IsA("BasePart") then
		return
	end
	local calm = part.Color
	local sound = buildSound(part)
	local light = Instance.new("PointLight")
	light.Color = RadioConfig.LightColor
	light.Range = RadioConfig.LightRange
	light.Brightness = 0
	light.Parent = part

	local calling = false
	local function refresh()
		calling = part:GetAttribute(RadioConfig.CallingAttribute) == true
		if calling then
			sound:Play()
		else
			sound:Stop()
			part.Color = calm
			light.Brightness = 0
		end
	end
	part:GetAttributeChangedSignal(RadioConfig.CallingAttribute):Connect(refresh)
	refresh()

	RunService.RenderStepped:Connect(function()
		if calling then
			-- Uneven, like someone speaking.
			local pulse = math.clamp(0.5 + math.noise(os.clock() * 6) * 1.4, 0, 1)
			part.Color = calm:Lerp(RadioConfig.LightColor, pulse)
			light.Brightness = 2.2 * pulse
		end
	end)
end

return RadioController
