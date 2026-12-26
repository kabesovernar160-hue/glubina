--!strict
-- The way down between two zones, as this client sees it: a dark curtain while the map
-- changes, then the walls of the shaft going up past the boat. They are only drawn here.
-- The boat's motion: SubState.heightAboveMap, WorldController. Numbers: Config/Descent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DescentConfig = require(Shared:WaitForChild("Config"):WaitForChild("Descent") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)

local DescentController = {}

local curtain: Frame? = nil
local walls: Folder? = nil
local rings: { BasePart } = {} -- invisible anchored parts, the rocks of a ring are welded to them
local center = Vector3.zero -- the middle of the shaft in the world

local function newPart(class: "Part" | "WedgePart", size: Vector3, color: Color3, material: Enum.Material): BasePart
	local part = Instance.new(class)
	part.Size = size
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function attach(part: BasePart, ring: BasePart, offset: CFrame)
	part.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0 = ring
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = ring
end

local function buildRing(random: Random): BasePart
	local ring = newPart("Part", Vector3.one, Color3.new(), Enum.Material.Plastic)
	ring.Name = "Ring"
	ring.Transparency = 1
	ring.Anchored = true
	for index = 1, DescentConfig.Slabs do
		local turn = CFrame.Angles(0, math.rad(index * 360 / DescentConfig.Slabs + random:NextNumber(-9, 9)), 0)
		local size = DescentConfig.SlabSize
			* Vector3.new(random:NextNumber(0.8, 1.2), random:NextNumber(0.8, 1.3), random:NextNumber(0.7, 1.4))
		local shade = random:NextNumber(0.75, 1.15)
		local color = DescentConfig.Color
		local slab = newPart(
			if index % 3 == 0 then "WedgePart" else "Part",
			size,
			Color3.new(color.R * shade, color.G * shade, color.B * shade),
			Enum.Material.Slate
		)
		local tilt = CFrame.Angles(
			math.rad(random:NextNumber(-16, 16)),
			math.rad(random:NextNumber(-22, 22)),
			math.rad(random:NextNumber(-20, 20))
		)
		local place = Vector3.new(0, random:NextNumber(-12, 12), -DescentConfig.Radius - random:NextNumber(0, 14))
		attach(slab, ring, turn * CFrame.new(place) * tilt)
	end
	for _ = 1, DescentConfig.GlowsPerRing do
		local colors = DescentConfig.GlowColors
		local color = colors[random:NextInteger(1, #colors)]
		local turn = CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
		local place = Vector3.new(0, random:NextNumber(-18, 18), -DescentConfig.Radius + random:NextNumber(12, 20))
		-- A little colony: one big and a few small ones around it.
		for count = 1, random:NextInteger(2, 5) do
			local size = if count == 1 then random:NextNumber(1.4, 2.6) else random:NextNumber(0.4, 1.1)
			local bulb = newPart("Part", Vector3.one * size, color, Enum.Material.Neon) :: Part
			bulb.Shape = Enum.PartType.Ball
			attach(bulb, ring, turn * CFrame.new(place + random:NextUnitVector() * (count - 1) * 1.6))
		end
	end
	return ring
end

local function buildWalls(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "LocalShaft"
	local random = Random.new(7) -- the same shaft for the whole crew
	for _ = 1, DescentConfig.Rings do
		local ring = buildRing(random)
		ring.Parent = folder
		table.insert(rings, ring)
	end
	return folder
end

-- The rings nearest to the boat, from the lowest one that is near enough.
local function updateWalls()
	local folder = walls
	if folder == nil then
		return
	end
	local transform = WorldController.transform()
	local boat = transform:Inverse().Position
	local step = DescentConfig.RingStep
	local away = Vector3.new(boat.X - center.X, 0, boat.Z - center.Z).Magnitude
	local near = away < DescentConfig.DrawDistance and boat.Y > DescentConfig.Bottom - DescentConfig.DrawDistance
	folder.Parent = if near then Workspace else nil
	if not near then
		return
	end
	local first = math.max(math.floor((boat.Y - DescentConfig.DrawDistance - DescentConfig.Bottom) / step), 0)
	local targets = table.create(#rings, CFrame.identity)
	for number = first, first + #rings - 1 do
		local height = DescentConfig.Bottom + number * step
		targets[number % #rings + 1] = transform
			* CFrame.new(center.X, height, center.Z)
			* CFrame.Angles(0, number * 2.4, 0)
	end
	Workspace:BulkMoveTo(rings, targets, Enum.BulkMoveMode.FireCFrameChanged)
end

local function buildCurtain(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "DescentCurtain"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -1 -- under the panels: the instruments keep glowing
	local dark = Instance.new("Frame")
	dark.BackgroundColor3 = Color3.new()
	dark.BackgroundTransparency = 1
	dark.BorderSizePixel = 0
	dark.Size = UDim2.fromScale(1, 1)
	dark.Parent = gui
	curtain = dark
	return gui
end

local function fadeTo(transparency: number, seconds: number)
	local dark = curtain
	if dark then
		TweenService:Create(dark, TweenInfo.new(seconds, Enum.EasingStyle.Sine), {
			BackgroundTransparency = transparency,
		}):Play()
	end
end

local function onDescent(sub: Model)
	fadeTo(0, DescentConfig.CurtainClose)
	local limit = os.clock() + DescentConfig.CurtainMax
	-- The server sets the time after it has changed the map.
	while sub:GetAttribute(SubState.Attributes.DescentStart) == nil and os.clock() < limit do
		if SubState.phase(sub) ~= "Descent" then
			break
		end
		task.wait()
	end
	local snapshot = SubState.read(sub)
	center = Vector3.new(snapshot.posX, 0, snapshot.posZ)
	walls = walls or buildWalls()
	task.wait(0.2)
	while not WorldController.isMapReady() and os.clock() < limit do
		task.wait()
	end
	fadeTo(1, DescentConfig.CurtainOpen)
end

function DescentController.init() end

function DescentController.start()
	buildCurtain().Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end
	local function onPhase()
		local phase = SubState.phase(sub)
		if phase == "Descent" then
			onDescent(sub)
		elseif phase == "Ready" and walls then
			walls:Destroy()
			walls = nil
			table.clear(rings)
		end
	end
	sub:GetAttributeChangedSignal(SubState.Attributes.Phase):Connect(onPhase)
	RunService.RenderStepped:Connect(updateWalls)
	onPhase()
end

return DescentController
