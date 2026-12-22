--!strict
-- Mechanic's power board. Pure view: four consumers with plus and minus, battery and air.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local MechanicConfig = require(Config:WaitForChild("Mechanic") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Sizes = MechanicConfig.Panel
local Texts = MechanicConfig.Texts

local ICONS: { [string]: Icons.IconName } = {
	engine = "Wheel",
	lights = "LightsOn",
	sonar = "Sonar",
	oxygen = "Oxygen",
}

export type Panel = {
	gui: ScreenGui,
	closeButton: ImageButton,
	plus: { [string]: ImageButton },
	minus: { [string]: ImageButton },
	setUnits: (units: { [string]: number }) -> (),
	setReadouts: (battery: number, air: number) -> (),
}

local PowerPanel = {}

local function text(
	parent: Instance,
	value: string,
	size: number,
	color: Color3,
	position: UDim2,
	box: UDim2
): TextLabel
	local label = Kit.label(parent, value, Kit.LabelFont, size, color)
	label.Position = position
	label.Size = box
	return label
end

function PowerPanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "PowerBoard"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local count = #MechanicConfig.Order
	local width = count * Sizes.Column + (count - 1) * Sizes.ColumnGap + 36
	local segments = MechanicConfig.MaxUnits * (Sizes.SegmentHeight + 5)
	local top = 58
	local height = top + 58 + segments + 10 + Sizes.Cap + 18

	local board = Kit.group(gui, "Board", UDim2.new(0.5, 0, 1, -Sizes.Margin), UDim2.fromOffset(width, height))
	board.AnchorPoint = Vector2.new(0.5, 1)
	Kit.plate(board, UDim2.new(), UDim2.fromScale(1, 1))

	local battery = text(board, "", 18, Colors.Amber, UDim2.fromOffset(26, 16), UDim2.fromOffset(150, 26))
	battery.TextXAlignment = Enum.TextXAlignment.Left
	local air = text(board, "", 18, Colors.Amber, UDim2.fromOffset(176, 16), UDim2.fromOffset(130, 26))
	air.TextXAlignment = Enum.TextXAlignment.Left
	local free = text(board, "", 18, Colors.Cream, UDim2.new(1, -224, 0, 16), UDim2.fromOffset(140, 26))
	free.TextXAlignment = Enum.TextXAlignment.Right
	local close = Kit.cap(board, "Close", "Close", UDim2.new(1, -72, 0, 4), 54)

	local plus: { [string]: ImageButton } = {}
	local minus: { [string]: ImageButton } = {}
	local cells: { [string]: { Frame } } = {}
	for index, name in MechanicConfig.Order do
		local x = 18 + (index - 1) * (Sizes.Column + Sizes.ColumnGap)
		local column = Kit.group(board, name, UDim2.fromOffset(x, top), UDim2.fromOffset(Sizes.Column, height - top))
		local icon = Kit.icon(column, ICONS[name], 28, Colors.Cream)
		icon.Position = UDim2.new(0.5, 0, 0, 16)
		text(
			column,
			(Texts.Consumers :: { [string]: string })[name],
			15,
			Colors.Cream,
			UDim2.fromOffset(0, 32),
			UDim2.new(1, 0, 0, 20)
		)
		cells[name] = {}
		for unit = 1, MechanicConfig.MaxUnits do
			local cell = Instance.new("Frame")
			cell.Name = "Unit" .. unit
			cell.BorderSizePixel = 0
			cell.AnchorPoint = Vector2.new(0.5, 0)
			cell.Position = UDim2.new(0.5, 0, 0, 58 + (MechanicConfig.MaxUnits - unit) * (Sizes.SegmentHeight + 5))
			cell.Size = UDim2.new(1, -30, 0, Sizes.SegmentHeight)
			local stroke = Instance.new("UIStroke")
			stroke.Color = Colors.Brass
			stroke.Thickness = 2
			stroke.Parent = cell
			cell.Parent = column
			cells[name][unit] = cell
		end
		local capY = 58 + segments + 8
		minus[name] = Kit.cap(column, "Minus", "Minus", UDim2.fromOffset(3, capY), Sizes.Cap)
		plus[name] = Kit.cap(column, "Plus", "Plus", UDim2.new(1, -Sizes.Cap - 3, 0, capY), Sizes.Cap)
	end

	Kit.autoScale({ board })
	if parent then
		gui.Parent = parent
	end

	local self = {} :: Panel
	self.gui = gui
	self.closeButton = close
	self.plus = plus
	self.minus = minus

	function self.setUnits(units: { [string]: number })
		local used = 0
		for name, column in cells do
			local value = units[name] or 0
			used += value
			for unit, cell in column do
				cell.BackgroundColor3 = if unit <= value then Colors.Amber else Colors.Dark
			end
		end
		free.Text = string.format(Texts.Free, MechanicConfig.TotalUnits - used)
	end

	function self.setReadouts(batteryValue: number, airValue: number)
		battery.Text = string.format(Texts.Battery, math.ceil(batteryValue))
		battery.TextColor3 = if batteryValue <= MechanicConfig.LowBattery then Colors.Red else Colors.Amber
		air.Text = string.format(Texts.Air, math.ceil(airValue))
		air.TextColor3 = if airValue <= MechanicConfig.LowAir then Colors.Red else Colors.Amber
	end

	return self
end

return PowerPanel
