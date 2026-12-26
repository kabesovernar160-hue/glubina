--!strict
-- The workbench: three upgrades, their levels and prices. Pure view; UpgradeController runs it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local UpgradeConfig = require(Config:WaitForChild("Upgrades") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Sizes = UpgradeConfig.Panel
local Texts = UpgradeConfig.Texts

local ICONS: { [string]: Icons.IconName } = { Hull = "Hull", Lights = "LightsOn", Oxygen = "Oxygen" }
local TOP = 58
local HEIGHT = 268

export type Panel = {
	gui: ScreenGui,
	closeButton: ImageButton,
	build: { [string]: ImageButton },
	setParts: (count: number) -> (),
	setLevel: (id: UpgradeConfig.Id, level: number, parts: number) -> (),
}

local UpgradePanel = {}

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

function UpgradePanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "Workbench"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local count = #UpgradeConfig.Order
	local width = count * Sizes.Column + (count - 1) * Sizes.ColumnGap + 36
	local board = Kit.group(gui, "Board", UDim2.new(0.5, 0, 1, -Sizes.Margin), UDim2.fromOffset(width, HEIGHT))
	board.AnchorPoint = Vector2.new(0.5, 1)
	Kit.plate(board, UDim2.new(), UDim2.fromScale(1, 1))
	local title = text(board, Texts.Title, 20, Colors.Cream, UDim2.fromOffset(28, 15), UDim2.fromOffset(150, 28))
	title.TextXAlignment = Enum.TextXAlignment.Left
	local parts = text(board, "", 19, Colors.Amber, UDim2.new(1, -240, 0, 15), UDim2.fromOffset(156, 28))
	parts.TextXAlignment = Enum.TextXAlignment.Right
	local close = Kit.cap(board, "Close", "Close", UDim2.new(1, -72, 0, 4), 54)

	local buttons: { [string]: ImageButton } = {}
	local lamps: { [string]: { ImageLabel } } = {}
	local prices: { [string]: TextLabel } = {}
	local lampOn: { [ImageLabel]: boolean } = {}
	for index, id in UpgradeConfig.Order do
		local x = 18 + (index - 1) * (Sizes.Column + Sizes.ColumnGap)
		local column = Kit.group(board, id, UDim2.fromOffset(x, TOP), UDim2.fromOffset(Sizes.Column, HEIGHT - TOP))
		local icon = Kit.icon(column, ICONS[id], 30, Colors.Cream)
		icon.Position = UDim2.new(0.5, 0, 0, 16)
		text(column, Texts.Names[id], 17, Colors.Cream, UDim2.fromOffset(0, 34), UDim2.new(1, 0, 0, 22))
		text(column, Texts.About[id], 14, Colors.CreamDim, UDim2.fromOffset(0, 58), UDim2.new(1, 0, 0, 38))
		lamps[id] = {}
		for level = 1, UpgradeConfig.MaxLevel do
			local place = UDim2.new(0.5, (level - 2) * 32 - 13, 0, 100)
			local lamp = Kit.sprite(column, "LampOff", place, UDim2.fromOffset(26, 26))
			lamps[id][level] = lamp
			lampOn[lamp] = false
		end
		buttons[id] = Kit.cap(column, "Build", "Plus", UDim2.new(0.5, -Sizes.Cap - 2, 0, 132), Sizes.Cap)
		local price = text(column, "", 17, Colors.Amber, UDim2.new(0.5, 6, 0, 148), UDim2.fromOffset(80, 26))
		price.TextXAlignment = Enum.TextXAlignment.Left
		prices[id] = price
	end

	Kit.autoScale({ board })
	if parent then
		gui.Parent = parent
	end

	local self = {} :: Panel
	self.gui = gui
	self.closeButton = close
	self.build = buttons

	function self.setParts(value: number)
		parts.Text = string.format(Texts.Parts, value)
	end

	function self.setLevel(id: UpgradeConfig.Id, level: number, have: number)
		for index, lamp in lamps[id] do
			local on = index <= level
			if lampOn[lamp] ~= on then
				lampOn[lamp] = on
				Kit.setLamp(lamp, on)
			end
		end
		local cost = UpgradeConfig.Cost[level + 1]
		local full = level >= UpgradeConfig.MaxLevel or cost == nil
		local price = prices[id]
		price.Text = if full then Texts.Max else string.format(Texts.Cost, cost)
		local able = not full and have >= cost
		price.TextColor3 = if full then Colors.Cream elseif able then Colors.Amber else Colors.CreamDim
		buttons[id].ImageTransparency = if able then 0 else 0.45
	end

	return self
end

return UpgradePanel
