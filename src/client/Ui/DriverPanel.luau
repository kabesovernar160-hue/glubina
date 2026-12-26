--!strict
-- Driver zone, client UI: the driver's console. Pure view: builds the instruments and
-- shows state; DriverController wires input and talks to the server.
--
-- Layout (thumb zones on phones):
--   top center   compass card behind a brass frame
--   bottom left  steering wheel between the turn buttons, headlight switch, "stand up"
--   bottom right engine telegraph, depth gauge, rise and dive buttons

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local Instruments = require(Config:WaitForChild("Instruments") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Sizes = DriverConfig.Panel
local Colors = UiStyle.Colors
local Texts = DriverConfig.Texts

local WHEEL_TWEEN = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HANDLE_TWEEN = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local LABEL_TWEEN = TweenInfo.new(0.15)

export type Panel = {
	gui: ScreenGui,
	holdButtons: { [string]: GuiButton },
	lightsButton: GuiButton,
	exitButton: GuiButton,
	steps: { GuiButton },
	setPressed: (name: string, pressed: boolean) -> (),
	setTelegraph: (index: number) -> (),
	setLights: (on: boolean) -> (),
	setCourse: (point: Vector3?, exact: boolean, snapshot: SubState.Snapshot) -> (), -- exact: its depth is known
	update: (dt: number, snapshot: SubState.Snapshot) -> (),
}

local DriverPanel = {}

-- Point on a dial: angle 0 is up, clockwise; radius and result are fractions of the dial.
local function onDial(angle: number, radius: number): UDim2
	local a = math.rad(angle)
	return UDim2.fromScale(0.5 + math.sin(a) * radius, 0.5 - math.cos(a) * radius)
end

-- Places a sprite drawn for a dial of `dial` pixels so that the sprite's pivot is in the center.
local function onPivot(
	parent: Instance,
	name: Instruments.SpriteName,
	dial: number,
	size: Vector2,
	pivot: Vector2
): ImageLabel
	return Kit.sprite(
		parent,
		name,
		UDim2.fromScale(0.5 - pivot.X / dial, 0.5 - pivot.Y / dial),
		UDim2.fromScale(size.X / dial, size.Y / dial)
	)
end

-- Compass -------------------------------------------------------------------

local function buildCompass(gui: ScreenGui): (Frame, Frame, { ImageLabel }, TextLabel)
	local width, height = Sizes.CompassWidth, Sizes.CompassHeight
	local cluster = Kit.group(gui, "Compass", UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(width, height))
	cluster.AnchorPoint = Vector2.new(0.5, 0)

	-- Enamel card; the gradient makes it look like a drum.
	local window = Instance.new("Frame")
	window.Name = "Card"
	window.BorderSizePixel = 0
	window.BackgroundColor3 = Colors.Cream
	window.ClipsDescendants = true
	window.Position = UDim2.fromOffset(9, 9)
	window.Size = UDim2.new(1, -18, 1, -18)
	window.Parent = cluster

	local px = Sizes.CompassPixelsPerDegree
	-- The strip covers -180..540 degrees so it can scroll without gaps.
	local strip = Kit.group(window, "Strip", UDim2.new(), UDim2.new(0, 720 * px, 1, 0))
	for degree = -180, 540, 5 do
		local bearing = degree % 360
		local x = (degree + 180) * px
		local major = bearing % 30 == 0
		local tick = Instance.new("Frame")
		tick.BorderSizePixel = 0
		tick.BackgroundColor3 = Colors.Ink
		tick.AnchorPoint = Vector2.new(0.5, 1)
		tick.Position = UDim2.new(0, x, 1, 0)
		tick.Size = UDim2.fromOffset(if major then 2 else 1, if major then 8 else 5)
		tick.Parent = strip
		if major then
			local cardinal = Texts.Cardinals[bearing]
			local color = if bearing == 0 then Colors.Red elseif cardinal then Colors.Ink else Colors.InkSoft
			local text =
				Kit.label(strip, cardinal or tostring(bearing), Kit.LabelFont, if cardinal then 18 else 13, color)
			text.AnchorPoint = Vector2.new(0.5, 0)
			text.Position = UDim2.fromOffset(x, 1)
			text.Size = UDim2.fromOffset(40, 18)
		end
	end

	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = Colors.Dark
	shade.Size = UDim2.fromScale(1, 1)
	shade.ZIndex = 2
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.2, 0.8),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(0.8, 0.8),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	gradient.Parent = shade
	shade.Parent = window

	local marker = Instance.new("Frame")
	marker.Name = "Marker"
	marker.BorderSizePixel = 0
	marker.BackgroundColor3 = Colors.Orange
	marker.AnchorPoint = Vector2.new(0.5, 1)
	marker.Position = UDim2.fromScale(0.5, 1)
	marker.Size = UDim2.fromOffset(4, 10)
	marker.ZIndex = 3
	marker.Parent = window

	-- The sonar operator's mark. Two copies, because the strip shows every bearing twice.
	local marks: { ImageLabel } = {}
	for index = 1, 2 do
		local mark = Kit.icon(strip, "Mark", 26, Colors.Orange)
		mark.Name = "Course" .. index
		mark.Visible = false
		mark.ZIndex = 2
		marks[index] = mark
	end
	local course = Kit.label(cluster, "", Kit.LabelFont, 14, Colors.Amber)
	course.Name = "CourseText"
	course.AnchorPoint = Vector2.new(0.5, 0)
	course.Position = UDim2.new(0.5, 0, 1, 1)
	course.Size = UDim2.new(1, 80, 0, 18)
	course.TextStrokeTransparency = 0.4
	course.TextStrokeColor3 = Colors.Dark

	Kit.frame(cluster, UDim2.new(), UDim2.fromScale(1, 1)).ZIndex = 4
	return cluster, strip, marks, course
end

-- Wheel, headlights, stand up -------------------------------------------------

type HelmParts = {
	cluster: Frame,
	wheel: ImageLabel,
	turnLeft: ImageButton,
	turnRight: ImageButton,
	lights: ImageButton,
	lamp: ImageLabel,
	exit: ImageButton,
}

local function plateCaption(parent: Instance, text: string, x: number, y: number): TextLabel
	local caption = Kit.label(parent, text, Kit.LabelFont, 13, Colors.Cream)
	caption.AnchorPoint = Vector2.new(0.5, 0)
	caption.Position = UDim2.fromOffset(x, y)
	caption.Size = UDim2.fromOffset(70, 14)
	return caption
end

local function buildHelm(gui: ScreenGui): HelmParts
	local wheelSize, cap, small = Sizes.Wheel, Sizes.CapTurn, Sizes.CapSmall
	local pad, gap = 16, 6
	local steerWidth = pad + cap + gap + wheelSize + gap + cap
	local width = steerWidth + 14 + 56 + 10 + small + pad
	local height = wheelSize + 6
	local plateTop = height - Sizes.PlateHeight

	local cluster =
		Kit.group(gui, "Helm", UDim2.new(0, Sizes.Margin, 1, -Sizes.Margin), UDim2.fromOffset(width, height))
	cluster.AnchorPoint = Vector2.new(0, 1)
	Kit.plate(cluster, UDim2.fromOffset(0, plateTop), UDim2.fromOffset(width, Sizes.PlateHeight))

	local capY = plateTop + (Sizes.PlateHeight - cap) / 2
	local turnLeft = Kit.cap(cluster, "TurnLeft", "TurnLeft", UDim2.fromOffset(pad, capY), cap)
	local turnRight = Kit.cap(cluster, "TurnRight", "TurnRight", UDim2.fromOffset(steerWidth - cap, capY), cap)
	local wheel =
		Kit.sprite(cluster, "Wheel", UDim2.fromOffset(pad + cap + gap, 0), UDim2.fromOffset(wheelSize, wheelSize))

	local lightsX = steerWidth + 14
	local lights = Instance.new("ImageButton")
	lights.Name = "Lights"
	lights.BackgroundTransparency = 1
	lights.AutoButtonColor = false
	lights.Position = UDim2.fromOffset(lightsX, plateTop + 12)
	lights.Size = UDim2.fromOffset(56, 96)
	Instruments.apply(lights, "ToggleOff")
	lights.Parent = cluster
	local lamp = Kit.sprite(cluster, "LampOff", UDim2.fromOffset(lightsX + 12, plateTop - 18), UDim2.fromOffset(32, 32))
	plateCaption(cluster, Texts.Lights, lightsX + 28, plateTop + 110)

	local exitX = lightsX + 56 + 10
	local exit = Kit.cap(cluster, "Exit", "Exit", UDim2.fromOffset(exitX, plateTop + 34), small)
	plateCaption(cluster, Texts.Exit, exitX + small / 2, plateTop + 110)

	Kit.keyHint(turnLeft, DriverConfig.Keys.TurnLeft)
	Kit.keyHint(turnRight, DriverConfig.Keys.TurnRight)
	Kit.keyHint(lights, DriverConfig.Keys.Lights)

	return {
		cluster = cluster,
		wheel = wheel,
		turnLeft = turnLeft,
		turnRight = turnRight,
		lights = lights,
		lamp = lamp,
		exit = exit,
	}
end

-- Telegraph and depth ---------------------------------------------------------

type EngineParts = {
	cluster: Frame,
	steps: { GuiButton },
	handle: Frame,
	speed: TextLabel,
	needle: Frame,
	depth: TextLabel,
	zone: TextLabel,
	rise: ImageButton,
	dive: ImageButton,
}

local function buildEngine(gui: ScreenGui): EngineParts
	local dial, gauge, cap = Sizes.TelegraphDial, Sizes.DepthDial, Sizes.CapDepth
	local pad = 14
	local width = pad + dial + 8 + gauge + 8 + cap + pad
	local height = dial
	local plateTop = height - Sizes.PlateHeight

	local cluster =
		Kit.group(gui, "Engine", UDim2.new(1, -Sizes.Margin, 1, -Sizes.Margin), UDim2.fromOffset(width, height))
	cluster.AnchorPoint = Vector2.new(1, 1)
	Kit.plate(cluster, UDim2.fromOffset(0, plateTop), UDim2.fromOffset(width, Sizes.PlateHeight))

	-- Engine telegraph (drawn 420 px wide)
	local face = Kit.sprite(cluster, "Telegraph", UDim2.fromOffset(pad, 0), UDim2.fromOffset(dial, dial))
	local handle = Kit.group(face, "HandlePivot", UDim2.new(), UDim2.fromScale(1, 1))
	onPivot(handle, "SectorGlow", 420, Vector2.new(144, 120), Vector2.new(72, 170))
	onPivot(handle, "Handle", 420, Vector2.new(120, 160), Vector2.new(60, 100))
	onPivot(handle, "Grip", 420, Vector2.new(64, 64), Vector2.new(32, 215))
	local steps: { GuiButton } = {}
	for index, step in DriverConfig.Telegraph do
		local button = Instance.new("TextButton")
		button.Name = "Step" .. index
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = onDial((DriverConfig.TelegraphStop - index) * Sizes.TelegraphStepAngle, 0.274)
		button.Size = UDim2.fromScale(0.25, 0.25)
		button.Text = step.label
		button.FontFace = Kit.LabelFont
		button.TextSize = 15
		button.LineHeight = 0.9
		button.TextColor3 = if index == DriverConfig.TelegraphStop then Colors.Cream else Colors.Ink
		button.ZIndex = 3
		button.Parent = face
		steps[index] = button
	end
	local speed = Kit.label(face, "", Kit.NumberFont, 13, Colors.Amber)
	speed.Name = "Speed"
	speed.AnchorPoint = Vector2.new(0.5, 0.5)
	speed.Position = UDim2.fromScale(0.5, 0.762)
	speed.Size = UDim2.fromScale(0.27, 0.11)

	-- Depth gauge (drawn 320 px wide)
	local gaugeX = pad + dial + 8
	local depthFace =
		Kit.sprite(cluster, "Gauge", UDim2.fromOffset(gaugeX, height - gauge - 24), UDim2.fromOffset(gauge, gauge))
	for index = 0, 9 do
		local text = tostring(index * Sizes.DepthPerTurn / 10)
		local number = Kit.label(depthFace, text, Kit.LabelFont, 14, Colors.Ink)
		number.AnchorPoint = Vector2.new(0.5, 0.5)
		number.Position = onDial(index * 36, 0.272)
		number.Size = UDim2.fromOffset(26, 16)
	end
	local depth = Kit.label(depthFace, "0", Kit.NumberFont, 16, Colors.Amber)
	depth.Name = "Depth"
	depth.AnchorPoint = Vector2.new(0.5, 0.5)
	depth.Position = UDim2.fromScale(0.5, 0.634)
	depth.Size = UDim2.fromScale(0.29, 0.13)
	-- Above the needle: the number must stay readable at any depth.
	depth.ZIndex = 3
	depth.BackgroundTransparency = 0
	depth.BackgroundColor3 = Colors.Dark
	local needle = Kit.group(depthFace, "NeedlePivot", UDim2.new(), UDim2.fromScale(1, 1))
	onPivot(needle, "Needle", 320, Vector2.new(48, 146), Vector2.new(24, 130))
	local glass = Kit.sprite(depthFace, "Glass", UDim2.fromScale(0.08, 0.08), UDim2.fromScale(0.84, 0.84))
	glass.ZIndex = 4
	local zone = Kit.label(cluster, "", Kit.LabelFont, 13, Colors.Cream)
	zone.Name = "Zone"
	zone.AnchorPoint = Vector2.new(0.5, 1)
	zone.Position = UDim2.fromOffset(gaugeX + gauge / 2, height - 9)
	zone.Size = UDim2.fromOffset(gauge, 16)

	local capX = gaugeX + gauge + 8
	local rise = Kit.cap(cluster, "Rise", "Rise", UDim2.fromOffset(capX, plateTop + 1), cap)
	local dive = Kit.cap(cluster, "Dive", "Dive", UDim2.fromOffset(capX, plateTop + 1 + cap), cap)
	Kit.keyHint(rise, DriverConfig.Keys.Rise)
	Kit.keyHint(dive, DriverConfig.Keys.Dive)

	return {
		cluster = cluster,
		steps = steps,
		handle = handle,
		speed = speed,
		needle = needle,
		depth = depth,
		zone = zone,
		rise = rise,
		dive = dive,
	}
end

-- Build ----------------------------------------------------------------------

function DriverPanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "DriverPost"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local compass, strip, marks, courseText = buildCompass(gui)
	local helm = buildHelm(gui)
	local engine = buildEngine(gui)
	Kit.autoScale({ compass, helm.cluster, engine.cluster })
	if parent then
		gui.Parent = parent
	end

	local holdButtons: { [string]: GuiButton } = {
		TurnLeft = helm.turnLeft,
		TurnRight = helm.turnRight,
		Rise = engine.rise,
		Dive = engine.dive,
	}
	local turnInput = 0
	local shownHeading: number? = nil
	local shownDepth: number? = nil

	local self = {} :: Panel
	self.gui = gui
	self.holdButtons = holdButtons
	self.lightsButton = helm.lights
	self.exitButton = helm.exit
	self.steps = engine.steps

	function self.setPressed(name: string, pressed: boolean)
		local button = holdButtons[name]
		if button then
			Kit.setCap(button, pressed)
		end
		if name == "TurnLeft" or name == "TurnRight" then
			local direction = if name == "TurnLeft" then -1 else 1
			turnInput = if pressed then direction else (if turnInput == direction then 0 else turnInput)
			TweenService:Create(helm.wheel, WHEEL_TWEEN, { Rotation = turnInput * Sizes.WheelTurnAngle }):Play()
		end
	end

	function self.setTelegraph(selected: number)
		local angle = (DriverConfig.TelegraphStop - selected) * Sizes.TelegraphStepAngle
		TweenService:Create(engine.handle, HANDLE_TWEEN, { Rotation = angle }):Play()
		for index, button in engine.steps do
			if button:IsA("TextButton") then
				local dim = if index == selected then 0 else 0.25
				TweenService:Create(button, LABEL_TWEEN, { TextTransparency = dim }):Play()
			end
		end
	end

	function self.setLights(on: boolean)
		if helm.lights:IsA("ImageButton") then
			Instruments.apply(helm.lights, if on then "ToggleOn" else "ToggleOff")
		end
		Instruments.apply(helm.lamp, if on then "LampOn" else "LampOff")
	end

	function self.setCourse(point: Vector3?, exact: boolean, snapshot: SubState.Snapshot)
		for _, mark in marks do
			mark.Visible = point ~= nil
		end
		courseText.Visible = point ~= nil
		if point == nil then
			return
		end
		local offset = point - SubState.worldPosition(snapshot)
		local bearing = math.deg(math.atan2(offset.X, -offset.Z)) % 360
		-- The strip covers -180..540 degrees.
		local copies = { bearing, if bearing < 180 then bearing + 360 else bearing - 360 }
		for index, mark in marks do
			mark.Position = UDim2.new(0, (copies[index] + 180) * Sizes.CompassPixelsPerDegree, 0.5, 0)
		end
		local distance = math.floor(Vector3.new(offset.X, 0, offset.Z).Magnitude + 0.5)
		local rise = math.floor(offset.Y * snapshot.zone.depthScale + 0.5)
		if not exact or math.abs(rise) <= Sizes.CourseSameDepth then
			courseText.Text = string.format(Texts.Course, distance)
		elseif rise < 0 then
			courseText.Text = string.format(Texts.CourseDeeper, distance, -rise)
		else
			courseText.Text = string.format(Texts.CourseHigher, distance, rise)
		end
	end

	function self.update(dt: number, snapshot: SubState.Snapshot)
		local follow = 1 - math.exp(-DriverConfig.Smoothing * dt)

		-- Compass: bearing grows clockwise; Heading attribute grows to the left.
		local bearing = (360 - snapshot.heading) % 360
		local heading = shownHeading or bearing
		heading = (heading + ((bearing - heading + 180) % 360 - 180) * follow) % 360
		shownHeading = heading
		local center = (Sizes.CompassWidth - 18) / 2
		strip.Position = UDim2.fromOffset(center - (heading + 180) * Sizes.CompassPixelsPerDegree, 0)

		local meters = shownDepth or snapshot.meters
		meters += (snapshot.meters - meters) * follow
		shownDepth = meters
		engine.needle.Rotation = meters / Sizes.DepthPerTurn * 360 % 360
		engine.depth.Text = tostring(math.floor(snapshot.meters + 0.5))
		local zone = SubState.zoneForDepth(snapshot.meters)
		if zone then
			engine.zone.Text = zone.name
		end
		engine.speed.Text = string.format(Texts.Speed, math.floor(math.abs(snapshot.speed) + 0.5))
	end

	self.setTelegraph(DriverConfig.TelegraphStop)
	self.setLights(false)
	return self
end

return DriverPanel
