--!strict
-- Interface zone, client UI: the HUD. Pure view: builds the screen and shows values;
-- HudController reads the submarine state and the player's role.
--
-- Layout (see Config/Interface): instruments top left, role button top right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local Interface = require(Config:WaitForChild("Interface") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Sizes = Interface.Hud
local Texts = Interface.Texts

export type Panel = {
	gui: ScreenGui,
	roleButton: TextButton,
	setDepth: (meters: number) -> (),
	setZone: (name: string) -> (),
	setBattery: (value: number, maxValue: number, low: number) -> (),
	setHull: (value: number, maxValue: number, low: number) -> (),
	setRole: (name: string, icon: Icons.IconName) -> (),
}

type Gauge = { value: TextLabel, fill: Frame }

local HudPanel = {}

-- Icon, caption, number and a bar in a brass rim.
local function gauge(parent: Instance, name: string, text: string, iconName: Icons.IconName, y: number): Gauge
	local row = Kit.group(parent, name, UDim2.fromOffset(18, y), UDim2.new(1, -36, 0, 28))
	local icon = Kit.icon(row, iconName, 20, Colors.Cream)
	icon.Position = UDim2.fromOffset(10, 14)
	local caption = Kit.label(row, text, Kit.LabelFont, 15, Colors.CreamDim)
	caption.Position = UDim2.fromOffset(30, 0)
	caption.Size = UDim2.new(1, -30, 0, 15)
	caption.TextXAlignment = Enum.TextXAlignment.Left
	local value = Kit.label(row, "", Kit.NumberFont, 15, Colors.Amber)
	value.Name = "Value"
	value.Position = UDim2.fromOffset(30, 0)
	value.Size = UDim2.new(1, -30, 0, 15)
	value.TextXAlignment = Enum.TextXAlignment.Right

	local track = Instance.new("Frame")
	track.Name = "Bar"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Colors.Dark
	track.Position = UDim2.fromOffset(31, 18)
	track.Size = UDim2.new(1, -32, 0, 7)
	local rim = Instance.new("UIStroke")
	rim.Color = Colors.Brass
	rim.Thickness = 1.5
	rim.Parent = track
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Colors.Amber
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	track.Parent = row
	return { value = value, fill = fill }
end

local function setGauge(target: Gauge, value: number, maxValue: number, low: number)
	local color = if value <= low then Colors.Orange else Colors.Amber
	local share = math.clamp(value / maxValue, 0, 1)
	-- Rounded up, so 0 on the screen means it is really empty.
	target.value.Text = string.format(Texts.GaugeValue, math.ceil(share * 100))
	target.value.TextColor3 = color
	target.fill.BackgroundColor3 = color
	target.fill.Size = UDim2.fromScale(share, 1)
end

function HudPanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.DisplayOrder = Sizes.DisplayOrder
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local board = Kit.group(
		gui,
		"Board",
		UDim2.fromOffset(Sizes.Margin, Sizes.Margin),
		UDim2.fromOffset(Sizes.Width, Sizes.Height)
	)
	Kit.plate(board, UDim2.new(), UDim2.fromScale(1, 1))
	local depthIcon = Kit.icon(board, "Depth", 22, Colors.Cream)
	depthIcon.Position = UDim2.fromOffset(28, 27)
	local depth = Kit.label(board, "", Kit.NumberFont, 20, Colors.Amber)
	depth.Name = "Depth"
	depth.Position = UDim2.new(1, -118, 0, 15)
	depth.Size = UDim2.fromOffset(100, 24)
	depth.TextXAlignment = Enum.TextXAlignment.Right
	local zone = Kit.label(board, "", Kit.LabelFont, 17, Colors.Cream)
	zone.Name = "Zone"
	zone.Position = UDim2.fromOffset(48, 15)
	zone.Size = UDim2.new(1, -138, 0, 24)
	zone.TextXAlignment = Enum.TextXAlignment.Left
	local battery = gauge(board, "Battery", Texts.Battery, "Battery", 44)
	local hull = gauge(board, "Hull", Texts.Hull, "Hull", 76)

	local role = Instance.new("TextButton")
	role.Name = "Role"
	role.AnchorPoint = Vector2.new(1, 0)
	role.AutoButtonColor = false
	role.BackgroundTransparency = 1
	role.Text = ""
	role.Size = UDim2.fromOffset(Sizes.RoleWidth, Sizes.RoleHeight)
	role.Parent = gui
	Kit.plate(role, UDim2.new(), UDim2.fromScale(1, 1))
	local roleIcon = Kit.icon(role, "Seat", 26, Colors.Amber)
	roleIcon.Position = UDim2.new(0, 32, 0.5, 0)
	local roleName = Kit.label(role, "", Kit.LabelFont, 18, Colors.Cream)
	roleName.Name = "RoleName"
	roleName.Position = UDim2.fromOffset(56, 9)
	roleName.Size = UDim2.new(1, -66, 0, 22)
	roleName.TextXAlignment = Enum.TextXAlignment.Left
	local change = Kit.label(role, Texts.ChangeRole, Kit.LabelFont, 14, Colors.CreamDim)
	change.Position = UDim2.fromOffset(56, 31)
	change.Size = UDim2.new(1, -66, 0, 16)
	change.TextXAlignment = Enum.TextXAlignment.Left
	Kit.keyHint(role, Interface.RoleKey)

	Kit.autoScale({ board :: GuiObject, role })
	-- The view button shrinks towards the corner, so the gap for it shrinks too.
	local scale = role:FindFirstChildOfClass("UIScale")
	local function place()
		local value = if scale then scale.Scale else 1
		role.Position = UDim2.new(1, -Sizes.RoleRight * value, 0, Sizes.Margin)
	end
	place()
	if scale then
		scale:GetPropertyChangedSignal("Scale"):Connect(place)
	end
	if parent then
		gui.Parent = parent
	end

	local self = {} :: Panel
	self.gui = gui
	self.roleButton = role

	function self.setDepth(meters: number)
		depth.Text = string.format(Texts.DepthValue, math.floor(meters + 0.5))
	end

	function self.setZone(name: string)
		zone.Text = name
	end

	function self.setBattery(value: number, maxValue: number, low: number)
		setGauge(battery, value, maxValue, low)
	end

	function self.setHull(value: number, maxValue: number, low: number)
		setGauge(hull, value, maxValue, low)
	end

	function self.setRole(name: string, icon: Icons.IconName)
		roleName.Text = name
		Icons.apply(roleIcon, icon)
	end

	return self
end

return HudPanel
