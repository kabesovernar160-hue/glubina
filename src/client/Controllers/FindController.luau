--!strict
-- Draws crates and air plants and lets a diver take them. The server says where they are and
-- whether they can be taken (ReplicatedStorage.Finds, see Services/FindService); they move with
-- the world like the rocks do.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local FindsConfig = require(Config:WaitForChild("Finds") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)

type Find = {
	record: Instance,
	kind: string,
	frame: CFrame, -- in the world
	parts: { BasePart },
	offsets: { CFrame }, -- pivot to part
	glow: BasePart?, -- blinks on a crate, goes out on an empty plant
	color: Color3,
	light: PointLight?,
	bubbles: ParticleEmitter?,
	point: BasePart, -- holds the prompt
	prompt: ProximityPrompt,
	shown: boolean,
}

local PARTS: { [string]: { string } } = {
	Crate = { "Crate", "Beacon" },
	AirPlant = { "PlantStem", "PlantBulbs" },
}
local GLOW: { [string]: string } = { Crate = "Beacon", AirPlant = "PlantBulbs" }

local localPlayer = Players.LocalPlayer
local FindController = {}
local finds: { Find } = {}

local function buildBubbles(parent: BasePart): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(190, 240, 236))
	emitter.Size = NumberSequence.new(0.35, 0.7)
	emitter.Transparency = NumberSequence.new(0.35, 1)
	emitter.Lifetime = NumberRange.new(2, 3.4)
	emitter.Speed = NumberRange.new(2, 3.5)
	emitter.SpreadAngle = Vector2.new(14, 14)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 7
	emitter.LockedToPart = true
	emitter.Parent = parent
	return emitter
end

local function buildPrompt(kind: string, record: Instance): (BasePart, ProximityPrompt)
	local point = Instance.new("Part")
	point.Name = "FindPoint"
	point.Anchored = true
	point.CanCollide = false
	point.CanQuery = false
	point.CanTouch = false
	point.Transparency = 1
	point.Size = Vector3.one
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if kind == "Crate" then FindsConfig.Texts.CrateAction else FindsConfig.Texts.PlantAction
	prompt.ObjectText = if kind == "Crate" then FindsConfig.Texts.Crate else FindsConfig.Texts.AirPlant
	prompt.HoldDuration = FindsConfig.CollectTime
	prompt.MaxActivationDistance = FindsConfig.Range
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = point
	prompt.Triggered:Connect(function()
		Net.get(Net.Names.RequestCollect):FireServer(record.Name)
	end)
	return point, prompt
end

local function build(record: Instance, models: Instance, folder: Instance)
	local kind = record:GetAttribute(FindsConfig.KindAttribute)
	local position = record:GetAttribute(FindsConfig.PositionAttribute)
	if type(kind) ~= "string" or typeof(position) ~= "Vector3" or PARTS[kind] == nil then
		return
	end
	-- The same turn on every client: it comes from the place itself.
	local turn = (position.X * 37 + position.Z * 53) % 360
	local point, prompt = buildPrompt(kind, record)
	local find: Find = {
		record = record,
		kind = kind,
		frame = CFrame.new(position) * CFrame.Angles(0, math.rad(turn), 0),
		parts = {},
		offsets = {},
		glow = nil,
		color = Color3.new(),
		light = nil,
		bubbles = nil,
		point = point,
		prompt = prompt,
		shown = true,
	}
	for _, name in PARTS[kind] do
		local source = models:FindFirstChild(name)
		if source and source:IsA("BasePart") then
			local part = source:Clone()
			part.Parent = folder
			table.insert(find.parts, part)
			table.insert(find.offsets, part.PivotOffset:Inverse())
			if name == GLOW[kind] then
				local light = Instance.new("PointLight")
				light.Range = if kind == "Crate" then 12 else 18
				light.Brightness = 1.4
				light.Color = if kind == "Crate" then Color3.fromRGB(255, 186, 84) else Color3.fromRGB(120, 230, 214)
				light.Parent = part
				find.glow, find.color, find.light = part, part.Color, light
				if kind == "AirPlant" then
					find.bubbles = buildBubbles(part)
				end
			end
		end
	end
	point.Parent = folder
	table.insert(find.parts, point)
	table.insert(find.offsets, CFrame.new(0, 2, 0))
	table.insert(finds, find)
end

local function show(find: Find, shown: boolean)
	if find.shown == shown then
		return
	end
	find.shown = shown
	for _, part in find.parts do
		part.LocalTransparencyModifier = if shown then 0 else 1
	end
	if find.light then
		find.light.Enabled = shown
	end
end

local function update()
	local transform = WorldController.transform()
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local outside = Crew.isOutside(localPlayer)
	local carried = localPlayer:GetAttribute(DiverConfig.CarriedAttribute)
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * FindsConfig.BeaconBlink)
	local parts: { BasePart } = {}
	local targets: { CFrame } = {}
	for _, find in finds do
		local ready = find.record:GetAttribute(FindsConfig.ReadyAttribute) == true
		local frame = transform * find.frame
		local near = (frame.Position - eye).Magnitude <= FindsConfig.DrawDistance
		-- A taken crate is gone, an empty plant stays and goes dark.
		show(find, near and (ready or find.kind == "AirPlant"))
		find.prompt.Enabled = outside
			and ready
			and find.shown
			and not (find.kind == "Crate" and type(carried) == "number" and carried >= FindsConfig.CarryMax)
		if find.bubbles then
			find.bubbles.Enabled = find.shown and ready
		end
		if find.shown then
			for index, part in find.parts do
				table.insert(parts, part)
				table.insert(targets, frame * find.offsets[index])
			end
			local glow = find.glow
			local light = find.light
			if glow and light then
				if find.kind == "Crate" then
					glow.Color = find.color:Lerp(Color3.new(0.1, 0.07, 0.03), 1 - pulse)
					light.Brightness = 1.6 * pulse
				else
					glow.Color = if ready then find.color else FindsConfig.EmptyColor
					light.Enabled = ready
				end
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function FindController.init() end

function FindController.start()
	local records = ReplicatedStorage:WaitForChild(FindsConfig.FolderName, 20)
	local models = ReplicatedStorage:WaitForChild(DiverConfig.ModelsName, 10)
	if records == nil or models == nil then
		warn("[FindController] Finds or their models not found in ReplicatedStorage")
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "LocalFinds"
	folder.Parent = Workspace
	for _, record in records:GetChildren() do
		build(record, models, folder)
	end
	-- Another zone, other finds.
	records.ChildRemoved:Connect(function(record)
		for index, find in finds do
			if find.record == record then
				for _, part in find.parts do
					part:Destroy()
				end
				table.remove(finds, index)
				break
			end
		end
	end)
	records.ChildAdded:Connect(function(record)
		build(record, models, folder)
	end)
	RunService.RenderStepped:Connect(update)
end

return FindController
