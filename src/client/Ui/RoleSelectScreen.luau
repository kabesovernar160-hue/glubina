--!strict
-- Interface zone, client UI: the role select screen. Pure view: builds the screen and
-- shows card states; RoleSelectController decides what is free and talks to the server.
-- A steel sheet over the darkened game with four large cards, 2x2.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local Instruments = require(Config:WaitForChild("Instruments") :: ModuleScript)
local Interface = require(Config:WaitForChild("Interface") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Sizes = Interface.RoleSelect
local Texts = Interface.Texts

-- Waiting: free, but locked while the server answers a request for another card.
export type CardState = "Free" | "Waiting" | "Taken" | "Mine" | "Pending"

export type RoleCard = { id: string, name: string, about: string, icon: Icons.IconName }

export type Screen = {
	gui: ScreenGui,
	cards: { [string]: TextButton },
	closeButton: ImageButton,
	setCard: (id: string, state: CardState, holderName: string?) -> (),
	setHint: (text: string) -> (),
	setCloseVisible: (visible: boolean) -> (),
}

type CardParts = {
	button: TextButton,
	rim: UIStroke,
	cap: ImageLabel,
	name: TextLabel,
	lamp: ImageLabel,
	status: TextLabel,
}

local RoleSelectScreen = {}

local function leftLabel(parent: Instance, text: string, size: number, color: Color3, y: number, height: number)
	local left = Sizes.Cap + 26
	local label = Kit.label(parent, text, Kit.LabelFont, size, color)
	label.Position = UDim2.fromOffset(left, y)
	label.Size = UDim2.new(1, -left - 12, 0, height)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

local function card(parent: Instance, role: RoleCard, position: UDim2, size: UDim2): CardParts
	local button = Instance.new("TextButton")
	button.Name = role.id
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.BackgroundColor3 = Colors.Dark
	button.BackgroundTransparency = 0.25
	button.Position = position
	button.Size = size
	button.Text = ""
	-- Frees the mouse if the camera holds it.
	button.Modal = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Colors.Brass
	rim.Thickness = 2
	rim.Parent = button

	local capSize = UDim2.fromOffset(Sizes.Cap, Sizes.Cap)
	local cap = Kit.sprite(button, "Cap", UDim2.new(0, 12, 0.5, -Sizes.Cap / 2), capSize)
	Kit.icon(cap, role.icon, math.floor(Sizes.Cap * 0.42), Colors.Ink)

	local name = leftLabel(button, role.name, 24, Colors.Cream, 12, 28)
	name.Name = "RoleName"
	local about = leftLabel(button, role.about, 18, Colors.CreamDim, 42, 46)
	about.TextWrapped = true
	about.TextYAlignment = Enum.TextYAlignment.Top

	local lampPlace = UDim2.new(0, Sizes.Cap + 22, 1, -Sizes.Lamp - 12)
	local lamp = Kit.sprite(button, "LampOff", lampPlace, UDim2.fromOffset(Sizes.Lamp, Sizes.Lamp))
	local status = Kit.label(button, "", Kit.LabelFont, 18, Colors.Amber)
	status.Name = "Status"
	status.Position = UDim2.new(0, Sizes.Cap + 22 + Sizes.Lamp + 6, 1, -Sizes.Lamp - 12)
	status.Size = UDim2.new(1, -Sizes.Cap - Sizes.Lamp - 40, 0, Sizes.Lamp)
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.TextTruncate = Enum.TextTruncate.AtEnd

	button.Parent = parent
	return { button = button, rim = rim, cap = cap, name = name, lamp = lamp, status = status }
end

function RoleSelectScreen.build(roles: { RoleCard }, parent: Instance?): Screen
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoleSelect"
	gui.DisplayOrder = Sizes.DisplayOrder
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	-- Active: touches must not reach the game controls under the screen.
	backdrop.Active = true
	backdrop.BackgroundColor3 = Colors.Dark
	backdrop.BackgroundTransparency = Sizes.BackdropTransparency
	backdrop.BorderSizePixel = 0
	backdrop.Position = UDim2.fromOffset(-Sizes.BackdropOverflow, -Sizes.BackdropOverflow)
	backdrop.Size = UDim2.new(1, Sizes.BackdropOverflow * 2, 1, Sizes.BackdropOverflow * 2)
	backdrop.Parent = gui

	local sheet = Kit.group(gui, "Sheet", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(Sizes.Width, Sizes.Height))
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	Kit.plate(sheet, UDim2.new(), UDim2.fromScale(1, 1))

	local pad, gap = Sizes.Padding, Sizes.Gap
	local title = Kit.label(sheet, Texts.RoleSelectTitle, Kit.LabelFont, 28, Colors.Amber)
	title.Position = UDim2.fromOffset(pad + 6, 14)
	title.Size = UDim2.fromOffset(220, 40)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local hint = Kit.label(sheet, "", Kit.LabelFont, 18, Colors.Cream)
	hint.Name = "Hint"
	hint.Position = UDim2.fromOffset(pad + 226, 16)
	hint.Size = UDim2.new(1, -(pad * 2 + 226 + Sizes.Close + 8), 0, 40)
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.TextWrapped = true
	local close = Kit.cap(sheet, "Close", "Close", UDim2.new(1, -pad - Sizes.Close, 0, 12), Sizes.Close)
	close.Visible = false

	local width = (Sizes.Width - pad * 2 - gap) / 2
	local top = Sizes.HeaderHeight + 8
	local height = (Sizes.Height - top - pad - gap) / 2
	local parts: { [string]: CardParts } = {}
	local cards: { [string]: TextButton } = {}
	for index, role in roles do
		local column, row = (index - 1) % 2, (index - 1) // 2
		local position = UDim2.fromOffset(pad + column * (width + gap), top + row * (height + gap))
		local made = card(sheet, role, position, UDim2.fromOffset(width, height))
		parts[role.id] = made
		cards[role.id] = made.button
	end

	Kit.autoScale({ sheet })
	if parent then
		gui.Parent = parent
	end

	local self = {} :: Screen
	self.gui = gui
	self.cards = cards
	self.closeButton = close

	function self.setCard(id: string, state: CardState, holderName: string?)
		local made = parts[id]
		if made == nil then
			return
		end
		local text, color = Texts.RoleFree, Colors.Cream
		if state == "Mine" then
			text, color = Texts.RoleMine, Colors.Amber
		elseif state == "Taken" then
			text, color = string.format(Texts.RoleTaken, holderName or ""), Colors.CreamDim
		elseif state == "Pending" then
			text, color = Texts.RolePending, Colors.Amber
		end
		local taken, mine = state == "Taken", state == "Mine"
		made.status.Text = text
		made.status.TextColor3 = color
		made.name.TextColor3 = if taken then Colors.CreamDim else Colors.Cream
		made.rim.Color = if mine then Colors.Amber else Colors.Brass
		made.rim.Thickness = if mine then 3 else 2
		made.rim.Transparency = if taken then 0.7 else 0
		made.cap.ImageTransparency = if taken then 0.55 else 0
		Instruments.apply(made.cap, if mine or state == "Pending" then "CapDown" else "Cap")
		Kit.setLamp(made.lamp, not taken)
		made.button.Active = state == "Free"
		made.button.Selectable = state == "Free"
	end

	function self.setHint(text: string)
		hint.Text = text
	end

	function self.setCloseVisible(visible: boolean)
		close.Visible = visible
	end

	return self
end

return RoleSelectScreen
