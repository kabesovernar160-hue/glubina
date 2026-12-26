--!strict
-- What everyone on the quay sees: crew boards, gangways, boats that go down and come back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("Config") :: ModuleScript)
local Attributes = Config.Attributes
local Texts = Config.Texts

type View = {
	model: Model,
	boat: Model,
	home: CFrame,
	gangway: Model,
	gangwayHome: CFrame,
	labels: { TextLabel },
	edges: { BasePart },
	bubbles: ParticleEmitter,
	at: number, -- 0: at the berth, 1: under the water
	slide: number, -- 0: the gangway is on the deck, 1: pulled back to the pier
}

local DockController = {}

local views: { View } = {}

local function newBubbles(home: CFrame): ParticleEmitter
	local part = Instance.new("Part")
	part.Name = "Bubbles"
	part.Size = Vector3.new(16, 0.4, 84)
	part.CFrame = CFrame.new(home.X, 0.2, home.Z - 8)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = Workspace
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(150, 205, 205))
	emitter.LightInfluence = 0.6
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(1.2, 2.4)
	emitter.Speed = NumberRange.new(1, 5)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Rate = 70
	emitter.Enabled = false
	emitter.Parent = part
	return emitter
end

local function boatCFrame(home: CFrame, at: number): CFrame
	-- First it backs away from the quay, then it sinks.
	local back = TweenService:GetValue(at, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut) * Config.DiveBack
	local down = TweenService:GetValue(at, Enum.EasingStyle.Quad, Enum.EasingDirection.In) * Config.DiveDepth
	local pitch = math.sin(at * math.pi) * math.rad(Config.DivePitch)
	return home * CFrame.new(0, -down, back) * CFrame.Angles(-pitch, 0, 0)
end

local function boardText(model: Model): string
	local state = model:GetAttribute(Attributes.State)
	if state == "Leaving" then
		return Texts.Leaving
	elseif state == "Away" then
		return Texts.Away
	end
	local text = string.format(Texts.Crew, tonumber(model:GetAttribute(Attributes.Crew)) or 0, Config.CrewSize)
	local endsAt = tonumber(model:GetAttribute(Attributes.EndsAt)) or 0
	if endsAt > 0 then
		text ..= ` · {math.max(0, math.ceil(endsAt - Workspace:GetServerTimeNow()))}`
	end
	return text
end

-- Sea light: come in. Red: the crew is full or the boat is gone.
local function paintSquare(view: View)
	local crew = tonumber(view.model:GetAttribute(Attributes.Crew)) or 0
	local open = view.model:GetAttribute(Attributes.State) == "Open" and crew < Config.CrewSize
	local color = if open then Config.SquareOpen else Config.SquareClosed
	for _, edge in view.edges do
		if edge.Color ~= color then
			edge.Color = color
			local beam = edge:FindFirstChildOfClass("Beam")
			if beam then
				beam.Color = ColorSequence.new(color)
			end
		end
	end
end

local function step(view: View, dt: number)
	local state = view.model:GetAttribute(Attributes.State)
	local goal = if state == "Leaving" or state == "Away" then 1 else 0
	local slide = math.clamp(view.slide + (if goal == 1 then dt else -dt) / Config.GangwayTime, 0, 1)
	if goal == 0 and view.at > 0 then
		slide = 1 -- the gangway waits for the boat
	end
	if slide ~= view.slide then
		view.slide = slide
		local shift = TweenService:GetValue(slide, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		view.gangway:PivotTo(CFrame.new(shift * Config.GangwaySlide, shift * 0.6, 0) * view.gangwayHome)
	end

	local at = view.at
	if goal == 1 then
		at = math.min(1, at + dt / Config.DiveTime)
	else
		at = math.max(0, at - dt / Config.RiseTime)
	end
	view.bubbles.Enabled = at > 0.12 and at < 1
	if at ~= view.at then
		view.at = at
		view.boat:PivotTo(boatCFrame(view.home, at))
	end
end

function DockController.start()
	local dock = Workspace:WaitForChild("Dock")
	local folder = dock:WaitForChild("Berths")
	local quay = dock:WaitForChild("Quay")
	for index = 1, 4 do
		local model = folder:WaitForChild(`Berth{index}`) :: Model
		local boat = model:WaitForChild("Boat") :: Model
		local gangway = model:WaitForChild("Gangway") :: Model
		local labels = {}
		for _, item in quay:WaitForChild(`Board{index}`):GetDescendants() do
			if item:IsA("TextLabel") and item.Name == "Crew" then
				table.insert(labels, item)
			end
		end
		local edges = {}
		for _, item in model:WaitForChild("Square"):GetDescendants() do
			if item:IsA("TextLabel") and item.Name == "Crew" then
				table.insert(labels, item)
			elseif item:IsA("BasePart") and item.Name == "Edge" then
				table.insert(edges, item)
			end
		end
		local home = boat:GetPivot()
		table.insert(views, {
			model = model,
			boat = boat,
			home = home,
			gangway = gangway,
			gangwayHome = gangway:GetPivot(),
			labels = labels,
			edges = edges,
			bubbles = newBubbles(home),
			at = 0,
			slide = 0,
		})
	end
	RunService.RenderStepped:Connect(function(dt)
		for _, view in views do
			step(view, dt)
		end
	end)
	while true do
		for _, view in views do
			local text = boardText(view.model)
			for _, label in view.labels do
				label.Text = text
			end
			paintSquare(view)
		end
		task.wait(0.2)
	end
end

return DockController
