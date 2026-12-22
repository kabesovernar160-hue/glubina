--!strict
-- Sonar operator's screen. Pure view: a round tube with dots, the ping button, side readouts.
-- SonarController decides what to draw; positions on the tube are -1..1 from its center.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local SonarConfig = require(Config:WaitForChild("Sonar") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Sizes = SonarConfig.Panel
local Texts = SonarConfig.Texts

-- Dots may not touch the brass rim.
local EDGE = 0.95

export type Dot = {
	x: number,
	y: number,
	size: number,
	color: Color3,
	alpha: number, -- 1 = bright, 0 = gone
	icon: Icons.IconName?,
	text: string?,
}

export type Panel = {
	gui: ScreenGui,
	scope: TextButton,
	pingButton: ImageButton,
	clearButton: ImageButton,
	exitButton: ImageButton,
	draw: (dots: { Dot }) -> (),
	setSweep: (radius: number?) -> (), -- 0..1 while the wave travels, nil when it is gone
	setCharge: (value: number) -> (), -- 0..1, 1 = ready to ping
	setNoise: (value: number) -> (), -- 0..1
	setSignal: (text: string) -> (),
	setNotice: (text: string?) -> (),
}

local SonarPanel = {}

local function circle(parent: Instance, diameter: number, color: Color3, thickness: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(diameter, diameter)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = frame
	frame.Parent = parent
	return frame
end

local function line(parent: Instance, size: UDim2)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Colors.PhosphorDim
	frame.BackgroundTransparency = 0.4
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = size
	frame.Parent = parent
end

local function buildScope(gui: ScreenGui): TextButton
	local scope = Instance.new("TextButton")
	scope.Name = "Scope"
	scope.Text = ""
	scope.AutoButtonColor = false
	scope.BackgroundColor3 = Colors.PhosphorBack
	scope.BorderSizePixel = 0
	scope.AnchorPoint = Vector2.new(0.5, 1)
	scope.Position = UDim2.new(0.5, 0, 1, -Sizes.Margin - 8)
	scope.Size = UDim2.fromOffset(Sizes.Scope, Sizes.Scope)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = scope
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Color3.new(1, 1, 1)
	rim.Thickness = 9
	local shine = Instance.new("UIGradient")
	shine.Rotation = 50
	shine.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Colors.Cream),
		ColorSequenceKeypoint.new(0.35, Colors.Brass),
		ColorSequenceKeypoint.new(1, Colors.InkSoft),
	})
	shine.Parent = rim
	rim.Parent = scope

	for index = 1, 3 do
		circle(scope, index / 4, Colors.PhosphorDim, 1)
	end
	line(scope, UDim2.new(1, 0, 0, 1))
	line(scope, UDim2.new(0, 1, 1, 0))

	-- The boat: a small capsule, bow up.
	local boat = Instance.new("Frame")
	boat.Name = "Boat"
	boat.BorderSizePixel = 0
	boat.BackgroundColor3 = Colors.Phosphor
	boat.AnchorPoint = Vector2.new(0.5, 0.5)
	boat.Position = UDim2.fromScale(0.5, 0.5)
	boat.Size = UDim2.fromOffset(9, 26)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = boat
	boat.Parent = scope
	scope.Parent = gui
	return scope
end

type Slot = { frame: Frame, icon: ImageLabel, text: TextLabel }

local function newSlot(parent: Instance): Slot
	local frame = Instance.new("Frame")
	frame.Name = "Dot"
	frame.BorderSizePixel = 0
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.ZIndex = 2
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local icon = Kit.icon(frame, "Mark", 28, Colors.Amber)
	icon.ZIndex = 3
	local text = Kit.label(frame, "", Kit.LabelFont, 15, Colors.Cream)
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.new(0.5, 0, 0.5, 14)
	text.Size = UDim2.fromOffset(150, 34)
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.LineHeight = 0.95
	text.TextStrokeColor3 = Colors.Dark
	text.TextStrokeTransparency = 0.3
	text.ZIndex = 4
	frame.Parent = parent
	return { frame = frame, icon = icon, text = text }
end

local function caption(parent: Instance, text: string, y: number, width: number): TextLabel
	local found = Kit.label(parent, text, Kit.LabelFont, 14, Colors.Cream)
	found.AnchorPoint = Vector2.new(0.5, 0)
	found.Position = UDim2.new(0.5, 0, 0, y)
	found.Size = UDim2.fromOffset(width, 18)
	return found
end

-- Horizontal bar behind glass: returns the part to stretch.
local function bar(parent: Instance, y: number, color: Color3): Frame
	local back = Instance.new("Frame")
	back.BorderSizePixel = 0
	back.BackgroundColor3 = Colors.Dark
	back.AnchorPoint = Vector2.new(0.5, 0)
	back.Position = UDim2.new(0.5, 0, 0, y)
	back.Size = UDim2.new(1, -40, 0, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Colors.Brass
	stroke.Thickness = 2
	stroke.Parent = back
	back.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = color
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = back
	return fill
end

function SonarPanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "SonarPost"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local scope = buildScope(gui)
	local wave = circle(scope, 0, Colors.Phosphor, 2)
	wave.Name = "Wave"
	wave.Visible = false
	local notice = Kit.label(scope, "", Kit.LabelFont, 26, Colors.Orange)
	notice.Name = "Notice"
	notice.AnchorPoint = Vector2.new(0.5, 0.5)
	notice.Position = UDim2.fromScale(0.5, 0.38)
	notice.Size = UDim2.fromScale(0.8, 0.12)
	notice.ZIndex = 6

	-- Left: what the operator hears
	local left =
		Kit.group(gui, "Listen", UDim2.new(0, Sizes.Margin, 1, -Sizes.Margin), UDim2.fromOffset(Sizes.SideWidth, 190))
	left.AnchorPoint = Vector2.new(0, 1)
	Kit.plate(left, UDim2.new(), UDim2.fromScale(1, 1))
	caption(left, Texts.Noise, 18, Sizes.SideWidth)
	local noise = bar(left, 42, Colors.Amber)
	caption(left, Texts.Signal, 70, Sizes.SideWidth)
	local signal = caption(left, "", 88, Sizes.SideWidth - 20)
	signal.Name = "Signal"
	signal.TextColor3 = Colors.Amber
	signal.TextSize = 16
	local hint = caption(left, Texts.Hint, 118, Sizes.SideWidth - 36)
	hint.Size = UDim2.fromOffset(Sizes.SideWidth - 36, 56)
	hint.TextWrapped = true
	hint.TextColor3 = Colors.CreamDim
	hint.TextYAlignment = Enum.TextYAlignment.Top

	-- Right: ping, clear the mark, stand up
	local right = Kit.group(
		gui,
		"Controls",
		UDim2.new(1, -Sizes.Margin, 1, -Sizes.Margin),
		UDim2.fromOffset(Sizes.SideWidth, 270)
	)
	right.AnchorPoint = Vector2.new(1, 1)
	Kit.plate(right, UDim2.new(), UDim2.fromScale(1, 1))
	local ping = Kit.cap(right, "Ping", "Sonar", UDim2.new(0.5, 0, 0, 18), Sizes.CapPing)
	ping.AnchorPoint = Vector2.new(0.5, 0)
	Kit.keyHint(ping, SonarConfig.Keys.Ping)
	caption(right, Texts.Ping, 124, Sizes.SideWidth)
	local charge = bar(right, 146, Colors.Phosphor)
	local small = Sizes.CapSmall
	local clear = Kit.cap(right, "Clear", "MarkOff", UDim2.new(0.27, 0, 0, 172), small)
	clear.AnchorPoint = Vector2.new(0.5, 0)
	Kit.keyHint(clear, SonarConfig.Keys.Clear)
	local clearText = caption(right, Texts.Clear, 236, 92)
	clearText.Position = UDim2.new(0.27, 0, 0, 236)
	clearText.TextSize = 13
	local exit = Kit.cap(right, "Exit", "Exit", UDim2.new(0.75, 0, 0, 172), small)
	exit.AnchorPoint = Vector2.new(0.5, 0)
	local exitText = caption(right, Texts.Exit, 236, 80)
	exitText.Position = UDim2.new(0.75, 0, 0, 236)
	exitText.TextSize = 13

	Kit.autoScale({ scope :: GuiObject, left, right })
	if parent then
		gui.Parent = parent
	end

	local slots: { Slot } = {}
	local self = {} :: Panel
	self.gui = gui
	self.scope = scope
	self.pingButton = ping
	self.clearButton = clear
	self.exitButton = exit

	function self.draw(dots: { Dot })
		for index, dot in dots do
			local slot = slots[index]
			if slot == nil then
				slot = newSlot(scope)
				slots[index] = slot
			end
			local radius = math.sqrt(dot.x * dot.x + dot.y * dot.y)
			local pull = if radius > EDGE then EDGE / radius else 1
			slot.frame.Visible = dot.alpha > 0.02
			slot.frame.Position = UDim2.fromScale(0.5 + dot.x * pull / 2, 0.5 + dot.y * pull / 2)
			slot.frame.Size = UDim2.fromOffset(dot.size, dot.size)
			slot.frame.BackgroundColor3 = dot.color
			slot.frame.BackgroundTransparency = if dot.icon then 1 else 1 - dot.alpha
			slot.icon.Visible = dot.icon ~= nil
			if dot.icon then
				Icons.apply(slot.icon, dot.icon)
				slot.icon.ImageColor3 = dot.color
				slot.icon.ImageTransparency = 1 - dot.alpha
			end
			slot.text.Visible = dot.text ~= nil
			slot.text.Text = dot.text or ""
			slot.text.TextColor3 = dot.color
			slot.text.TextTransparency = 1 - dot.alpha
			slot.text.TextStrokeTransparency = 1 - dot.alpha * 0.7
		end
		for index = #dots + 1, #slots do
			slots[index].frame.Visible = false
		end
	end

	function self.setSweep(radius: number?)
		wave.Visible = radius ~= nil
		if radius then
			wave.Size = UDim2.fromScale(radius, radius)
		end
	end

	function self.setCharge(value: number)
		charge.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
	end

	function self.setNoise(value: number)
		noise.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
		noise.BackgroundColor3 = if value > 0.6 then Colors.Red elseif value > 0.3 then Colors.Orange else Colors.Amber
	end

	function self.setSignal(text: string)
		signal.Text = text
	end

	function self.setNotice(text: string?)
		notice.Visible = text ~= nil
		notice.Text = text or ""
	end

	self.setNotice(nil)
	return self
end

return SonarPanel
