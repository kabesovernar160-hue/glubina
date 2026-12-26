--!strict
-- What a diver sees outside: suit air, parts in the hands, how much line is left, the way to
-- the hatch and two buttons to rise and sink. Pure view; DiverController runs it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local FindsConfig = require(Config:WaitForChild("Finds") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Sizes = DiverConfig.Panel
local Texts = DiverConfig.Texts

export type Panel = {
	gui: ScreenGui,
	riseButton: ImageButton,
	sinkButton: ImageButton,
	signals: { [string]: ImageButton },
	setAir: (value: number) -> (), -- 0..1
	setCarried: (count: number) -> (),
	setLine: (used: number, length: number) -> (),
	setHatch: (distance: number, place: Vector2) -> (), -- place on the screen, pixels
	fade: (seconds: number) -> (), -- dark at once, then clears
}

local DiverPanel = {}

type Glyph = "Rise" | "Dive" | "Exit" | "Alert" | "Mark"

local SIGNAL_ICONS: { [string]: Glyph } = { Pull = "Exit", Danger = "Alert", Found = "Mark" }

-- A button with its name on the left; the place is its right upper corner.
local function side(
	parent: Instance,
	name: string,
	text: string,
	icon: Glyph,
	place: Vector2,
	size: number
): ImageButton
	local button = Kit.cap(parent, name, icon, UDim2.new(1, place.X - size, 0, place.Y), size)
	local label = Kit.label(button, text, Kit.LabelFont, 12, Colors.Cream)
	label.AnchorPoint = Vector2.new(1, 0.5)
	label.Position = UDim2.new(0, -8, 0.5, 0)
	label.Size = UDim2.fromOffset(60, 16)
	label.TextXAlignment = Enum.TextXAlignment.Right
	label.TextStrokeColor3 = Colors.Dark
	label.TextStrokeTransparency = 0.3
	return button
end

function DiverPanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "Diver"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local board =
		Kit.group(gui, "Board", UDim2.new(0.5, 0, 1, -Sizes.Margin), UDim2.fromOffset(Sizes.Width, Sizes.Height))
	board.AnchorPoint = Vector2.new(0.5, 1)
	Kit.plate(board, UDim2.new(), UDim2.fromScale(1, 1))
	local icon = Kit.icon(board, "Oxygen", 30, Colors.Cream)
	icon.Position = UDim2.fromOffset(38, 32)
	local title = Kit.label(board, Texts.Air, Kit.LabelFont, 14, Colors.CreamDim)
	title.Position = UDim2.fromOffset(64, 12)
	title.Size = UDim2.fromOffset(120, 16)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local percent = Kit.label(board, "", Kit.NumberFont, 17, Colors.Amber)
	percent.Position = UDim2.new(1, -90, 0, 10)
	percent.Size = UDim2.fromOffset(66, 20)
	percent.TextXAlignment = Enum.TextXAlignment.Right

	local track = Instance.new("Frame")
	track.Name = "Air"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Colors.Dark
	track.Position = UDim2.fromOffset(64, 32)
	track.Size = UDim2.new(1, -88, 0, 14)
	local rim = Instance.new("UIStroke")
	rim.Color = Colors.Brass
	rim.Thickness = 2
	rim.Parent = track
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Colors.Amber
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = track
	track.Parent = board

	local carried = Kit.label(board, "", Kit.LabelFont, 15, Colors.Cream)
	carried.Position = UDim2.fromOffset(24, 56)
	carried.Size = UDim2.fromOffset(120, 18)
	carried.TextXAlignment = Enum.TextXAlignment.Left
	local line = Kit.label(board, "", Kit.LabelFont, 15, Colors.Cream)
	line.Position = UDim2.new(1, -164, 0, 56)
	line.Size = UDim2.fromOffset(140, 18)
	line.TextXAlignment = Enum.TextXAlignment.Right

	local buttons = Kit.group(
		gui,
		"Buttons",
		UDim2.new(1, -Sizes.Margin - 8, 1, -Sizes.Margin - 24),
		UDim2.fromOffset(Sizes.Cap + Sizes.SignalGap + Sizes.SignalCap, Sizes.SignalCap * 3 + 20)
	)
	buttons.AnchorPoint = Vector2.new(1, 1)
	local rise = side(buttons, "Rise", Texts.Rise, "Rise", Vector2.new(0, 14), Sizes.Cap)
	local sink = side(buttons, "Sink", Texts.Sink, "Dive", Vector2.new(0, Sizes.Cap + 28), Sizes.Cap)
	Kit.keyHint(rise, DiverConfig.Keys.Rise)
	Kit.keyHint(sink, DiverConfig.Keys.Sink)
	local signals: { [string]: ImageButton } = {}
	for index, name in DiverConfig.Signals do
		local place = Vector2.new(-Sizes.Cap - Sizes.SignalGap, (index - 1) * (Sizes.SignalCap + 10))
		local text = (Texts :: { [string]: string })[name]
		signals[name] = side(buttons, name, text, SIGNAL_ICONS[name], place, Sizes.SignalCap)
		Kit.keyHint(signals[name], (DiverConfig.Keys :: { [string]: Enum.KeyCode })[name])
	end

	-- The way home, seen through rocks and the hull. Sticks to the edge when it is out of view.
	local hatch = Kit.group(gui, "HatchMark", UDim2.new(), UDim2.fromOffset(70, 54))
	hatch.AnchorPoint = Vector2.new(0.5, 0.5)
	local mark = Kit.icon(hatch, "Exit", 26, Colors.Amber)
	mark.Position = UDim2.new(0.5, 0, 0, 14)
	local distance = Kit.label(hatch, "", Kit.LabelFont, 16, Colors.Amber)
	distance.Position = UDim2.fromOffset(0, 30)
	distance.Size = UDim2.new(1, 0, 0, 20)
	distance.TextStrokeColor3 = Colors.Dark
	distance.TextStrokeTransparency = 0.3

	-- Its own screen, so it covers everything while the panel is still off.
	local curtain = Instance.new("ScreenGui")
	curtain.Name = "AirlockFade"
	curtain.ResetOnSpawn = false
	curtain.DisplayOrder = 20
	curtain.IgnoreGuiInset = true
	local dark = Instance.new("Frame")
	dark.BorderSizePixel = 0
	dark.BackgroundColor3 = Color3.new()
	dark.BackgroundTransparency = 1
	dark.Size = UDim2.fromScale(1, 1)
	dark.Parent = curtain

	Kit.autoScale({ board, buttons, hatch })
	if parent then
		gui.Parent = parent
		curtain.Parent = parent
	end

	local self = {} :: Panel
	self.gui = gui
	self.riseButton = rise
	self.sinkButton = sink
	self.signals = signals

	function self.setAir(value: number)
		local share = math.clamp(value, 0, 1)
		local low = share * DiverConfig.AirMax <= DiverConfig.AirLow
		local danger = share * DiverConfig.AirMax <= DiverConfig.AirDanger
		local color = if danger then Colors.Red elseif low then Colors.Orange else Colors.Amber
		-- The last breaths blink.
		if danger and os.clock() % 0.6 < 0.3 then
			color = Colors.Cream
		end
		fill.Size = UDim2.fromScale(share, 1)
		fill.BackgroundColor3 = color
		percent.TextColor3 = color
		percent.Text = `{math.ceil(share * 100)}%`
	end

	function self.setCarried(count: number)
		carried.Text = string.format(Texts.Carried, count, FindsConfig.CarryMax)
		carried.TextColor3 = if count > 0 then Colors.Amber else Colors.Cream
	end

	function self.setLine(used: number, length: number)
		line.Text = string.format(Texts.Line, math.floor(used + 0.5), length)
		line.TextColor3 = if used > length * 0.9 then Colors.Orange else Colors.Cream
	end

	function self.setHatch(value: number, place: Vector2)
		hatch.Position = UDim2.fromOffset(place.X, place.Y)
		distance.Text = string.format(Texts.Hatch, math.floor(value + 0.5))
	end

	function self.fade(seconds: number)
		if curtain.Parent == nil then
			curtain.Parent = gui.Parent
		end
		local shut = TweenService:Create(dark, TweenInfo.new(seconds * 0.6), { BackgroundTransparency = 0 })
		shut:Play()
		task.delay(seconds * 1.5, function()
			TweenService:Create(dark, TweenInfo.new(seconds * 1.6), { BackgroundTransparency = 1 }):Play()
		end)
	end

	return self
end

return DiverPanel
