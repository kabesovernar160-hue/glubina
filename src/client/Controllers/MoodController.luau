--!strict
-- The boat feels alive: the view leans in turns, hanging things swing, the ceiling drips
-- at depth. Only looks, no gameplay. Numbers: Config/Mood.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local MoodConfig = require(Config:WaitForChild("Mood") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubConfig = require(Config:WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)

type Swinging = { rest: CFrame, roll: number, pitch: number, rollSpeed: number, pitchSpeed: number }

local MoodController = {}

local swinging: { [PVInstance]: Swinging } = {}
local drips: { ParticleEmitter } = {}

-- Smoothed motion of the boat
local lastHeading = 0
local lastDepth = 0
local smoothSpeed = 0
local turning = 0 -- degrees per second, positive = left
local sinking = 0 -- meters per second
local braking = 0 -- studs per second squared, positive = faster
local roll = 0
local pitch = 0

local function track(item: Instance)
	if item:IsA("PVInstance") then
		swinging[item] = { rest = item:GetPivot(), roll = 0, pitch = 0, rollSpeed = 0, pitchSpeed = 0 }
	end
end

local function buildDrips()
	local folder = Instance.new("Folder")
	folder.Name = "CabinDrips"
	for _, place in MoodConfig.Drips do
		local part = Instance.new("Part")
		part.Name = "Drip"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(0.5, 0.1, 0.5)
		part.Position = place
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(Color3.fromRGB(196, 228, 236))
		emitter.Size = NumberSequence.new(0.13)
		emitter.Squash = NumberSequence.new(1.2)
		emitter.Transparency = NumberSequence.new(0.2)
		emitter.Lifetime = NumberRange.new(0.72)
		emitter.Speed = NumberRange.new(0)
		emitter.Acceleration = Vector3.new(0, -34, 0)
		emitter.LightInfluence = 0.6
		emitter.Rate = 0
		emitter.Parent = part
		table.insert(drips, emitter)
		part.Parent = folder
	end
	folder.Parent = Workspace
end

-- Heading (degrees) and how low the boat is in the world, as this client draws them:
-- smoother than the server values.
local function readPlace(): (number, number)
	local boat = WorldController.transform():Inverse()
	local look = boat.LookVector
	return math.deg(math.atan2(-look.X, -look.Z)), -boat.Position.Y / SubConfig.StudsPerMeter
end

local function readMotion(sub: Model, dt: number)
	local snapshot = SubState.read(sub)
	local heading, depth = readPlace()
	local follow = math.min(dt * 5, 1)
	turning += (((heading - lastHeading + 180) % 360 - 180) / dt - turning) * follow
	sinking += ((depth - lastDepth) / dt - sinking) * follow
	-- The server writes the speed in steps, so it needs a slower filter.
	local before = smoothSpeed
	smoothSpeed += (snapshot.speed - smoothSpeed) * math.min(dt * 4, 1)
	braking += ((smoothSpeed - before) / dt - braking) * follow
	-- A new dive moves the boat home at once: that is not a turn.
	if math.abs(turning) > 90 or math.abs(sinking) > 30 then
		turning, sinking, braking = 0, 0, 0
	end
	lastHeading, lastDepth = heading, depth

	local deep = math.clamp(
		(WorldController.meters() - MoodConfig.DripStart) / (MoodConfig.DripFull - MoodConfig.DripStart),
		0,
		1
	)
	local worn = 1 + (1 - snapshot.hull / SubConfig.HullMax) * MoodConfig.DripHullBonus
	for _, emitter in drips do
		emitter.Rate = deep * worn * MoodConfig.DripRate
	end
end

local function updateSwing(dt: number)
	local limit = math.rad(MoodConfig.SwingMax)
	for item, state in swinging do
		local rollPush = turning * MoodConfig.SwingPerTurn - state.roll * MoodConfig.SwingStiffness
		local pitchPush = braking * MoodConfig.SwingPerSpeed - state.pitch * MoodConfig.SwingStiffness
		state.rollSpeed += (rollPush - state.rollSpeed * MoodConfig.SwingDamping) * dt
		state.pitchSpeed += (pitchPush - state.pitchSpeed * MoodConfig.SwingDamping) * dt
		state.roll = math.clamp(state.roll + state.rollSpeed * dt, -limit, limit)
		state.pitch = math.clamp(state.pitch + state.pitchSpeed * dt, -limit, limit)
		if math.abs(state.rollSpeed) + math.abs(state.pitchSpeed) > 0.002 then
			item:PivotTo(
				CFrame.new(state.rest.Position) * CFrame.Angles(state.pitch, 0, state.roll) * state.rest.Rotation
			)
		end
	end
end

local function updateLean(dt: number)
	local max = MoodConfig.MaxLean
	local calm = math.clamp(1 - WorldController.meters() / MoodConfig.SwellDepth, 0, 1) * MoodConfig.Swell
	local now = os.clock()
	local wantedRoll = math.clamp(turning * MoodConfig.RollPerTurn, -max, max) + math.sin(now * 0.8) * calm
	local wantedPitch = math.clamp(-sinking * MoodConfig.PitchPerDive, -max, max) + math.sin(now * 0.55) * calm
	local follow = 1 - math.exp(-MoodConfig.LeanFollow * dt)
	roll += (wantedRoll - roll) * follow
	pitch += (wantedPitch - pitch) * follow
	local camera = Workspace.CurrentCamera
	-- Scriptable means the outside view: there the boat is seen, not felt.
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		-- The boat leans around its own axes, wherever the player looks.
		local cframe = camera.CFrame
		local lean = CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
		local up = lean:VectorToWorldSpace(Vector3.yAxis)
		camera.CFrame = CFrame.lookAlong(cframe.Position, cframe.LookVector, up)
	end
end

function MoodController.start()
	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end
	lastHeading, lastDepth = readPlace()

	for _, item in CollectionService:GetTagged(MoodConfig.SwingTag) do
		track(item)
	end
	CollectionService:GetInstanceAddedSignal(MoodConfig.SwingTag):Connect(track)
	CollectionService:GetInstanceRemovedSignal(MoodConfig.SwingTag):Connect(function(item)
		swinging[item :: any] = nil
	end)
	buildDrips()

	Net.get(Net.Names.Cue).OnClientEvent:Connect(function(name: string)
		if name == "Hit" or name == "Scrape" then
			local side = if math.random() < 0.5 then 1 else -1
			local power = MoodConfig.SwingHit * (if name == "Hit" then 1 else 0.4)
			for _, state in swinging do
				state.rollSpeed += side * power
				state.pitchSpeed += power * 0.5
			end
		end
	end)

	-- After the camera scripts, before drawing.
	RunService:BindToRenderStep("GlubinaMood", Enum.RenderPriority.Camera.Value + 2, function(frameTime: number)
		local dt = math.clamp(frameTime, 0.001, 0.1)
		readMotion(sub, dt)
		updateSwing(dt)
		updateLean(dt)
	end)
end

return MoodController
