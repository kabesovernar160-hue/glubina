--!strict
-- Driver zone, client UI: the driver's console. Pure view: builds the screen and
-- shows state; DriverController wires input and talks to the server.
--
-- Layout (thumb zones on phones):
--   top center   compass tape with the heading
--   bottom left  rudder (turn left / right), lights and "stand up" above it
--   bottom right depth (rise, readout, dive) and the engine order telegraph

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

local Style = DriverConfig.Panel
local Colors = Style.Colors
local Texts = DriverConfig.Texts

local LABEL_FONT = Font.new(Style.LabelFont, Enum.FontWeight.Bold)
local NUMBER_FONT = Font.new(Style.NumberFont, Enum.FontWeight.Bold)
local PRESS_TWEEN = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local STEP_TWEEN = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

export type Panel = {
	gui: ScreenGui,
	holdButtons: { [string]: GuiButton },
	lightsButton: GuiButton,
	exitButton: GuiButton,
	steps: { GuiButton },
	setPressed: (name: string, pressed: boolean) -> (),
	setTelegraph: (index: number) -> (),
	setLights: (on: boolean) -> (),
	update: (dt: number, snapshot: SubState.Snapshot) -> (),
}

local DriverPanel = {}

-- Small helpers -------------------------------------------------------------

local function corner(parent: Instance, radius: UDim)
	local instance = Instance.new("UICorner")
	instance.CornerRadius = radius
	instance.Parent = parent
end

local function stroke(parent: Instance, color: Color3, transparency: number, thickness: number)
	local instance = Instance.new("UIStroke")
	instance.Color = color
	instance.Transparency = transparency
	instance.Thickness = thickness
	instance.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	instance.Parent = parent
end

-- Glassy dark panel with a thin cyan rim and a lighter top edge.
local function panel(name: string, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = Colors.Panel
	frame.BackgroundTransparency = 0.18
	frame.BorderSizePixel = 0
	corner(frame, UDim.new(0, 14))
	stroke(frame, Colors.Stroke, 0.6, 1)
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 0.25),
	})
	shade.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 180, 190))
	shade.Parent = frame
	frame.Parent = parent
	return frame
end

local function label(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local instance = Instance.new("TextLabel")
	instance.BackgroundTransparency = 1
	instance.Text = text
	instance.FontFace = font
	instance.TextSize = size
	instance.TextColor3 = color
	instance.Parent = parent
	return instance
end

local function icon(parent: Instance, name: Icons.IconName, size: number, color: Color3): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Icon"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromOffset(size, size)
	image.ImageColor3 = color
	image.ScaleType = Enum.ScaleType.Fit
	Icons.apply(image, name)
	image.Parent = parent
	return image
end

-- Section header: small icon + caps label.
local function header(parent: Instance, iconName: Icons.IconName, text: string, width: number)
	local holder = Instance.new("Frame")
	holder.Name = "Header"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(width, 18)
	local image = icon(holder, iconName, 14, Colors.Dim)
	image.AnchorPoint = Vector2.new(0, 0.5)
	image.Position = UDim2.fromScale(0, 0.5)
	local text_ = label(holder, text, LABEL_FONT, 11, Colors.Dim)
	text_.Position = UDim2.fromOffset(19, 0)
	text_.Size = UDim2.new(1, -19, 1, 0)
	text_.TextXAlignment = Enum.TextXAlignment.Left
	holder.Parent = parent
	return holder
end

-- Round icon button with a press animation.
local function iconButton(parent: Instance, name: string, iconName: Icons.IconName, size: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.Size = UDim2.fromOffset(size, size)
	button.BackgroundColor3 = Colors.Button
	button.BorderSizePixel = 0
	corner(button, UDim.new(1, 0))
	stroke(button, Colors.Stroke, 0.45, 1.5)
	local gloss = Instance.new("UIGradient")
	gloss.Rotation = 90
	gloss.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 165, 175))
	gloss.Parent = button
	local scale = Instance.new("UIScale")
	scale.Parent = button
	icon(button, iconName, math.floor(size * 0.5), Colors.Icon)
	button.Parent = parent
	return button
end

local function setButtonState(button: GuiButton, active: boolean, color: Color3)
	local image = button:FindFirstChild("Icon") :: ImageLabel?
	local scale = button:FindFirstChildOfClass("UIScale")
	TweenService:Create(button, PRESS_TWEEN, { BackgroundColor3 = if active then color else Colors.Button }):Play()
	if image then
		TweenService:Create(image, PRESS_TWEEN, { ImageColor3 = if active then Colors.IconPressed else Colors.Icon })
			:Play()
	end
	if scale then
		TweenService:Create(scale, PRESS_TWEEN, { Scale = if active then 0.93 else 1 }):Play()
	end
end

local function caption(parent: Instance, text: string, below: GuiObject): TextLabel
	local instance = label(parent, text, LABEL_FONT, 10, Colors.Dim)
	instance.Name = "Caption"
	instance.AnchorPoint = Vector2.new(0.5, 0)
	instance.Size = UDim2.fromOffset(below.Size.X.Offset + 20, 14)
	instance.Position = UDim2.new(
		below.Position.X.Scale,
		below.Position.X.Offset + below.Size.X.Offset / 2,
		below.Position.Y.Scale,
		below.Position.Y.Offset + below.Size.Y.Offset + 4
	)
	return instance
end

-- Compass tape ----------------------------------------------------------------

local function buildCompass(gui: ScreenGui): (Frame, Frame, TextLabel)
	local width = Style.CompassWidth
	local frame = panel("Compass", gui)
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.new(0.5, 0, 0, 10)
	frame.Size = UDim2.fromOffset(width, 58)

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.BackgroundTransparency = 1
	window.ClipsDescendants = true
	window.Position = UDim2.fromOffset(12, 6)
	window.Size = UDim2.new(1, -24, 0, 30)
	window.Parent = frame
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.18, 0),
		NumberSequenceKeypoint.new(0.82, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = window

	-- The strip covers -180..540 degrees so it can scroll without gaps.
	local px = Style.CompassPixelsPerDegree
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.new(0, 720 * px, 1, 0)
	strip.Parent = window
	for degree = -180, 540, 5 do
		local bearing = degree % 360
		local x = (degree + 180) * px
		local major = bearing % 30 == 0
		local tick = Instance.new("Frame")
		tick.BorderSizePixel = 0
		tick.BackgroundColor3 = if bearing % 90 == 0 then Colors.Accent else Colors.Dim
		tick.BackgroundTransparency = if major then 0 else 0.4
		tick.AnchorPoint = Vector2.new(0.5, 1)
		tick.Position = UDim2.new(0, x, 1, 0)
		tick.Size = UDim2.fromOffset(if major then 2 else 1, if major then 10 else 5)
		tick.Parent = strip
		if major then
			local cardinal = Texts.Cardinals[bearing]
			local text = label(
				strip,
				cardinal or tostring(bearing),
				if cardinal then LABEL_FONT else NUMBER_FONT,
				if cardinal then 16 else 12,
				if cardinal then Colors.Accent else Colors.Icon
			)
			text.AnchorPoint = Vector2.new(0.5, 0)
			text.Position = UDim2.fromOffset(x, 0)
			text.Size = UDim2.fromOffset(40, 16)
		end
	end

	local marker = Instance.new("Frame")
	marker.Name = "Marker"
	marker.BorderSizePixel = 0
	marker.BackgroundColor3 = Colors.Amber
	marker.AnchorPoint = Vector2.new(0.5, 0)
	marker.Position = UDim2.new(0.5, 0, 0, 2)
	marker.Size = UDim2.fromOffset(2, 34)
	marker.Parent = frame

	local readout = label(frame, "000°", NUMBER_FONT, 14, Colors.Amber)
	readout.Name = "Heading"
	readout.AnchorPoint = Vector2.new(0.5, 1)
	readout.Position = UDim2.new(0.5, 0, 1, -3)
	readout.Size = UDim2.fromOffset(80, 16)

	return frame, strip, readout
end

-- Build ----------------------------------------------------------------------

function DriverPanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "DriverPost"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui

	local margin = Style.Margin
	local big, small = Style.ButtonBig, Style.ButtonSmall

	-- Rudder (bottom left)
	local rudder = panel("Rudder", root)
	rudder.AnchorPoint = Vector2.new(0, 1)
	rudder.Position = UDim2.new(0, margin, 1, -margin)
	rudder.Size = UDim2.fromOffset(big * 2 + 52, big + 64)
	header(rudder, "Wheel", Texts.Rudder, 120).Position = UDim2.fromOffset(14, 8)
	local turnLeft = iconButton(rudder, "TurnLeft", "TurnLeft", big)
	turnLeft.Position = UDim2.fromOffset(16, 32)
	local turnRight = iconButton(rudder, "TurnRight", "TurnRight", big)
	turnRight.Position = UDim2.fromOffset(big + 36, 32)
	local rudderTrack = Instance.new("Frame")
	rudderTrack.Name = "RudderTrack"
	rudderTrack.BorderSizePixel = 0
	rudderTrack.BackgroundColor3 = Colors.Track
	rudderTrack.AnchorPoint = Vector2.new(0.5, 1)
	rudderTrack.Position = UDim2.new(0.5, 0, 1, -12)
	rudderTrack.Size = UDim2.new(1, -40, 0, 4)
	corner(rudderTrack, UDim.new(1, 0))
	rudderTrack.Parent = rudder
	local rudderDot = Instance.new("Frame")
	rudderDot.Name = "Dot"
	rudderDot.BorderSizePixel = 0
	rudderDot.BackgroundColor3 = Colors.Accent
	rudderDot.AnchorPoint = Vector2.new(0.5, 0.5)
	rudderDot.Position = UDim2.fromScale(0.5, 0.5)
	rudderDot.Size = UDim2.fromOffset(10, 10)
	corner(rudderDot, UDim.new(1, 0))
	rudderDot.Parent = rudderTrack

	-- Lights and stand up (above the rudder)
	local tools = Instance.new("Frame")
	tools.Name = "Tools"
	tools.BackgroundTransparency = 1
	tools.AnchorPoint = Vector2.new(0, 1)
	tools.Position = UDim2.new(0, margin + 8, 1, -(margin + big + 64 + 14))
	tools.Size = UDim2.fromOffset(small * 2 + 30, small + 20)
	tools.Parent = root
	local lights = iconButton(tools, "Lights", "LightsOff", small)
	lights.Position = UDim2.fromOffset(0, 0)
	caption(tools, Texts.Lights, lights)
	local exit = iconButton(tools, "Exit", "Exit", small)
	exit.Position = UDim2.fromOffset(small + 24, 0)
	caption(tools, Texts.Exit, exit)

	-- Helm (bottom right): depth column + telegraph
	local stepHeight = Style.StepHeight
	local steps = DriverConfig.Telegraph
	local helmHeight = 30 + #steps * (stepHeight + 4) + 30
	local depthWidth, telegraphWidth = 96, 128
	local helm = panel("Helm", root)
	helm.AnchorPoint = Vector2.new(1, 1)
	helm.Position = UDim2.new(1, -margin, 1, -margin)
	helm.Size = UDim2.fromOffset(depthWidth + telegraphWidth + 36, helmHeight)

	local depthColumn = Instance.new("Frame")
	depthColumn.Name = "DepthColumn"
	depthColumn.BackgroundTransparency = 1
	depthColumn.Position = UDim2.fromOffset(12, 8)
	depthColumn.Size = UDim2.fromOffset(depthWidth, helmHeight - 16)
	depthColumn.Parent = helm
	header(depthColumn, "Depth", Texts.Depth, depthWidth)
	local rise = iconButton(depthColumn, "Rise", "Rise", small)
	rise.Position = UDim2.fromOffset((depthWidth - small) / 2, 24)
	local dive = iconButton(depthColumn, "Dive", "Dive", small)
	dive.AnchorPoint = Vector2.new(0, 1)
	dive.Position = UDim2.new(0, (depthWidth - small) / 2, 1, 0)
	local depthValue = label(depthColumn, "0", NUMBER_FONT, 26, Colors.Icon)
	depthValue.Name = "DepthValue"
	depthValue.AnchorPoint = Vector2.new(1, 0.5)
	depthValue.Position = UDim2.new(1, -24, 0.5, -6)
	depthValue.Size = UDim2.fromOffset(depthWidth - 28, 28)
	depthValue.TextXAlignment = Enum.TextXAlignment.Right
	local meters = label(depthColumn, Texts.Meters, LABEL_FONT, 12, Colors.Dim)
	meters.AnchorPoint = Vector2.new(0, 0.5)
	meters.Position = UDim2.new(1, -20, 0.5, -2)
	meters.Size = UDim2.fromOffset(16, 14)
	meters.TextXAlignment = Enum.TextXAlignment.Left
	local zoneName = label(depthColumn, "", LABEL_FONT, 9, Colors.Accent)
	zoneName.Name = "Zone"
	zoneName.AnchorPoint = Vector2.new(0.5, 0.5)
	zoneName.Position = UDim2.new(0.5, 0, 0.5, 16)
	zoneName.Size = UDim2.fromOffset(depthWidth, 12)
	zoneName.TextScaled = true
	local zoneTrack = Instance.new("Frame")
	zoneTrack.Name = "ZoneTrack"
	zoneTrack.BorderSizePixel = 0
	zoneTrack.BackgroundColor3 = Colors.Track
	zoneTrack.AnchorPoint = Vector2.new(0.5, 0.5)
	zoneTrack.Position = UDim2.new(0.5, 0, 0.5, 30)
	zoneTrack.Size = UDim2.fromOffset(depthWidth - 16, 4)
	corner(zoneTrack, UDim.new(1, 0))
	zoneTrack.Parent = depthColumn
	local zoneFill = Instance.new("Frame")
	zoneFill.Name = "Fill"
	zoneFill.BorderSizePixel = 0
	zoneFill.BackgroundColor3 = Colors.Accent
	zoneFill.Size = UDim2.fromScale(0, 1)
	corner(zoneFill, UDim.new(1, 0))
	zoneFill.Parent = zoneTrack

	local divider = Instance.new("Frame")
	divider.BorderSizePixel = 0
	divider.BackgroundColor3 = Colors.Stroke
	divider.BackgroundTransparency = 0.75
	divider.Position = UDim2.fromOffset(depthWidth + 18, 12)
	divider.Size = UDim2.new(0, 1, 1, -24)
	divider.Parent = helm

	local telegraph = Instance.new("Frame")
	telegraph.Name = "Telegraph"
	telegraph.BackgroundTransparency = 1
	telegraph.Position = UDim2.fromOffset(depthWidth + 26, 8)
	telegraph.Size = UDim2.fromOffset(telegraphWidth, helmHeight - 16)
	telegraph.Parent = helm
	header(telegraph, "Gauge", Texts.Engine, telegraphWidth)
	local stepButtons: { GuiButton } = {}
	for index, step in steps do
		local button = Instance.new("TextButton")
		button.Name = "Step" .. index
		button.AutoButtonColor = false
		button.Text = step.label
		button.FontFace = LABEL_FONT
		button.TextSize = 12
		button.TextColor3 = Colors.Dim
		button.BackgroundColor3 = Colors.Button
		button.BackgroundTransparency = 0.2
		button.BorderSizePixel = 0
		button.Position = UDim2.fromOffset(0, 22 + (index - 1) * (stepHeight + 4))
		button.Size = UDim2.fromOffset(telegraphWidth, stepHeight)
		corner(button, UDim.new(0, 8))
		stroke(button, Colors.Stroke, 0.75, 1)
		button.Parent = telegraph
		stepButtons[index] = button
	end
	local speed = label(telegraph, "", NUMBER_FONT, 12, Colors.Dim)
	speed.Name = "Speed"
	speed.AnchorPoint = Vector2.new(0, 1)
	speed.Position = UDim2.fromScale(0, 1)
	speed.Size = UDim2.new(1, 0, 0, 16)

	local compass, strip, headingLabel = buildCompass(gui)

	-- Scale the clusters (not the full-screen root) to the screen height.
	local uiScales: { UIScale } = {}
	for _, cluster in { compass, rudder, tools, helm } do
		local uiScale = Instance.new("UIScale")
		uiScale.Parent = cluster
		table.insert(uiScales, uiScale)
	end
	local function rescale()
		local camera = Workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local value = math.clamp(viewport.Y / Style.DesignHeight, Style.MinScale, 1)
		for _, uiScale in uiScales do
			uiScale.Scale = value
		end
		-- Keep the lights/exit row right above the scaled rudder.
		tools.Position = UDim2.new(0, margin + 8 * value, 1, -(margin + (big + 64 + 14) * value))
	end
	rescale()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	if parent then
		gui.Parent = parent
	end

	-- State ------------------------------------------------------------------

	local holdButtons: { [string]: GuiButton } = {
		TurnLeft = turnLeft,
		TurnRight = turnRight,
		Rise = rise,
		Dive = dive,
	}
	local lightsOn = false
	local turnInput = 0
	local shownHeading: number? = nil

	local self = {} :: Panel
	self.gui = gui
	self.holdButtons = holdButtons
	self.lightsButton = lights
	self.exitButton = exit
	self.steps = stepButtons

	function self.setPressed(name: string, pressed: boolean)
		local button = holdButtons[name]
		if button then
			setButtonState(button, pressed, Colors.Accent)
		end
		if name == "TurnLeft" or name == "TurnRight" then
			local direction = if name == "TurnLeft" then -1 else 1
			turnInput = if pressed then direction else (if turnInput == direction then 0 else turnInput)
			TweenService:Create(rudderDot, STEP_TWEEN, { Position = UDim2.fromScale(0.5 + turnInput * 0.45, 0.5) })
				:Play()
		elseif name == "Exit" then
			setButtonState(exit, pressed, Colors.Accent)
		end
	end

	function self.setTelegraph(selected: number)
		for index, button in stepButtons do
			local active = index == selected
			local value = steps[index].value
			local color = if value < 0 then Colors.Amber elseif value > 0 then Colors.Accent else Colors.Icon
			TweenService:Create(button, STEP_TWEEN, {
				BackgroundColor3 = if active then color else Colors.Button,
				BackgroundTransparency = if active then 0 else 0.2,
				TextColor3 = if active then Colors.IconPressed else Colors.Dim,
			}):Play()
		end
	end

	function self.setLights(on: boolean)
		lightsOn = on
		local image = lights:FindFirstChild("Icon") :: ImageLabel?
		if image then
			Icons.apply(image, if on then "LightsOn" else "LightsOff")
		end
		setButtonState(lights, lightsOn, Colors.Amber)
	end

	function self.update(dt: number, snapshot: SubState.Snapshot)
		-- Compass: bearing grows clockwise; Heading attribute grows to the left.
		local bearing = (360 - snapshot.heading) % 360
		local current = shownHeading
		if current == nil then
			current = bearing
		else
			local delta = (bearing - current + 180) % 360 - 180
			current = (current + delta * (1 - math.exp(-10 * dt))) % 360
		end
		shownHeading = current
		local px = Style.CompassPixelsPerDegree
		local windowWidth = Style.CompassWidth - 24
		strip.Position = UDim2.fromOffset(windowWidth / 2 - ((current :: number) + 180) * px, 0)
		headingLabel.Text = string.format(Texts.Degrees, math.floor((current :: number) + 0.5) % 360)

		depthValue.Text = tostring(math.floor(snapshot.depth + 0.5))
		local zone = SubState.zoneForDepth(snapshot.depth)
		if zone then
			zoneName.Text = zone.name
			local span = math.max(zone.maxDepth - zone.minDepth, 1)
			zoneFill.Size = UDim2.fromScale(math.clamp((snapshot.depth - zone.minDepth) / span, 0, 1), 1)
		end
		speed.Text = string.format(Texts.Speed, math.floor(math.abs(snapshot.speed) + 0.5))
	end

	self.setTelegraph(DriverConfig.TelegraphStop)
	self.setLights(false)
	return self
end

return DriverPanel
