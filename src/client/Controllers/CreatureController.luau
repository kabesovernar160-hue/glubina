--!strict
-- Draws the creatures. The server gives only a point in the world and a state; the client
-- builds the long body from the model in ReplicatedStorage, lets it follow the head like a
-- chain, and moves everything into cabin coordinates together with the world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared:WaitForChild("Config"):WaitForChild("Creature") :: ModuleScript)
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local UiStyle = require(Shared:WaitForChild("Config"):WaitForChild("UiStyle") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)

-- Parts of the model that move with the head; the jaw opens on its own.
local HEAD_PARTS = { "Head", "Mouth", "Teeth", "EarWeb" }
local JAW_PARTS = { "Jaw", "JawTeeth" }
local JAW_CLOSED = math.rad(-3)
local JAW_OPEN = math.rad(-24)

type Body = {
	parts: { BasePart },
	offsets: { CFrame }, -- pivot to part
	groups: { number }, -- 0 head, -1 jaw, 1.. body segments, last + 1 the tail
	glow: { BasePart },
	calm: Color3,
	nodes: { Vector3 }, -- chain in world coordinates, head first
	position: Vector3,
	look: Vector3,
	jaw: number,
	shown: boolean,
}

local CreatureController = {}

local function build(template: Model): Body
	local folder = Workspace:FindFirstChild("LocalCreatures")
	if folder == nil then
		local created = Instance.new("Folder")
		created.Name = "LocalCreatures"
		created.Parent = Workspace
		folder = created
	end
	local count = CreatureConfig.BodyParts
	local body: Body = {
		parts = {},
		offsets = {},
		groups = {},
		glow = {},
		calm = Color3.new(1, 1, 1),
		nodes = table.create(count + 1, Vector3.zero),
		position = Vector3.zero,
		look = Vector3.zAxis,
		jaw = JAW_CLOSED,
		shown = true,
	}
	local function add(name: string, group: number, scale: number)
		local source = template:FindFirstChild(name)
		if source == nil or not source:IsA("BasePart") then
			return
		end
		local part = source:Clone()
		local pivot = source.PivotOffset.Position
		part.Size = Vector3.new(source.Size.X * scale, source.Size.Y * scale, source.Size.Z)
		part.PivotOffset = CFrame.new(pivot.X * scale, pivot.Y * scale, pivot.Z)
		part.Parent = folder
		table.insert(body.parts, part)
		table.insert(body.offsets, part.PivotOffset:Inverse())
		table.insert(body.groups, group)
		if name == "Glow" then
			body.calm = source.Color
			table.insert(body.glow, part)
		end
	end
	for _, name in HEAD_PARTS do
		add(name, 0, 1)
	end
	for _, name in JAW_PARTS do
		add(name, -1, 1)
	end
	for index = 1, count do
		local scale = 1 - (index / count) ^ 1.6 * 0.62
		add("Body", index, scale)
		add("Glow", index, scale)
	end
	add("Tail", count + 1, 1)
	return body
end

local function show(body: Body, shown: boolean)
	if body.shown == shown then
		return
	end
	body.shown = shown
	for _, part in body.parts do
		part.LocalTransparencyModifier = if shown then 0 else 1
	end
end

local function placeChain(body: Body, position: Vector3, look: Vector3)
	body.position = position
	body.look = look
	for index in body.nodes do
		body.nodes[index] = position - look * (index - 1) * CreatureConfig.SegmentGap
	end
end

-- Moves a point out of the hull box. The box is fixed in cabin coordinates.
local function outsideHull(cabin: Vector3): Vector3
	local center = Vector3.new(0, DriverConfig.HullCenterHeight, DriverConfig.HullCenterBack)
	local half = DriverConfig.HullSize / 2 + Vector3.one * CreatureConfig.BodyGap
	local offset = cabin - center
	local room = half - offset:Abs()
	if room.X <= 0 or room.Y <= 0 or room.Z <= 0 then
		return cabin
	end
	-- The nearest side or the top or bottom; never the ends, the boat is too long for that.
	if room.X < room.Y then
		return cabin + Vector3.new(if offset.X < 0 then -room.X else room.X, 0, 0)
	end
	return cabin + Vector3.new(0, if offset.Y < 0 then -room.Y else room.Y, 0)
end

local function facing(from: Vector3, direction: Vector3): CFrame
	local up = if math.abs(direction.Unit.Y) > 0.97 then Vector3.zAxis else Vector3.yAxis
	return CFrame.lookAlong(from, direction, up)
end

local function update(body: Body, record: Instance, dt: number)
	local target = record:GetAttribute(CreatureConfig.PositionAttribute)
	local state = record:GetAttribute(CreatureConfig.StateAttribute)
	if typeof(target) ~= "Vector3" or state == "Hidden" then
		show(body, false)
		return
	end
	local transform = WorldController.transform()
	if (transform * target).Magnitude > CreatureConfig.DrawDistance then
		show(body, false)
		return
	end
	if not body.shown or (target - body.position).Magnitude > 80 then
		placeChain(body, target, body.look)
	end
	show(body, true)

	local before = body.position
	body.position = before:Lerp(target, 1 - math.exp(-CreatureConfig.Smoothing * dt))
	local moved = body.position - before
	if moved.Magnitude > 0.01 then
		body.look = body.look:Lerp(moved.Unit, 1 - math.exp(-3 * dt))
		body.look = if body.look.Magnitude > 0.05 then body.look.Unit else moved.Unit
	end

	-- Each node is pulled by the one before it.
	local nodes = body.nodes
	nodes[1] = body.position
	for index = 2, #nodes do
		local link = nodes[index] - nodes[index - 1]
		local way = if link.Magnitude > 0.01 then link.Unit else -body.look
		local node = nodes[index - 1] + way * CreatureConfig.SegmentGap
		local cabin = transform * node
		local outside = outsideHull(cabin)
		nodes[index] = if outside == cabin then node else transform:PointToObjectSpace(outside)
	end

	local hunting = state == "Hunt"
	local time = os.clock() * CreatureConfig.SwaySpeed * (if hunting then 1.8 else 1)
	local frames: { CFrame } = {}
	for index in nodes do
		local ahead = if index == 1 then body.look else nodes[index - 1] - nodes[index]
		local sway = math.sin(time - index * 0.55) * CreatureConfig.SwayAngle * math.min(index / 5, 1)
		local frame = facing(nodes[index], ahead)
		frames[index] = frame
			* CFrame.new(math.sin(time - index * 0.55) * index * 0.22, 0, 0)
			* CFrame.Angles(0, sway, 0)
	end
	local head = frames[1]
	local open = if hunting then JAW_OPEN + math.sin(time * 3) * 0.12 else JAW_CLOSED
	body.jaw += (open - body.jaw) * math.min(dt * 5, 1)
	local jaw = head * CFrame.new(0, -1, 0) * CFrame.Angles(body.jaw, 0, 0)
	local last = frames[#frames]
	local tail = last * CFrame.new(0, 0, 6) * CFrame.Angles(0, math.sin(time - #frames * 0.55 - 0.6) * 0.35, 0)

	local targets = table.create(#body.parts, CFrame.identity)
	for index, group in body.groups do
		local frame = if group == 0
			then head
			elseif group == -1 then jaw
			elseif group > CreatureConfig.BodyParts then tail
			else frames[group + 1] * CFrame.new(0, 0, -1)
		targets[index] = transform * frame * body.offsets[index]
	end
	Workspace:BulkMoveTo(body.parts, targets, Enum.BulkMoveMode.FireCFrameChanged)

	-- Its lights tell the mood: calm sea green, red while hunting.
	local color = if hunting then UiStyle.Colors.Red else body.calm
	for index, part in body.glow do
		local pulse = 0.65 + 0.35 * math.sin(time * 1.6 - index * 0.5)
		part.Color = Color3.new():Lerp(color, pulse)
	end
end

function CreatureController.init() end

function CreatureController.start()
	local models = ReplicatedStorage:WaitForChild(CreatureConfig.ModelsName, 10)
	local records = ReplicatedStorage:WaitForChild(CreatureConfig.FolderName, 10)
	if models == nil or records == nil then
		warn(
			`[CreatureController] {CreatureConfig.ModelsName} not found in ReplicatedStorage, creatures stay invisible`
		)
		return
	end
	local record = records:WaitForChild(CreatureConfig.Id, 10)
	local template = models:WaitForChild(CreatureConfig.Id, 10)
	if record == nil or template == nil or not template:IsA("Model") then
		warn(`[CreatureController] Model "{CreatureConfig.Id}" not found, the creature stays invisible`)
		return
	end
	local body = build(template)
	RunService.RenderStepped:Connect(function(dt: number)
		update(body, record, dt)
	end)
end

return CreatureController
