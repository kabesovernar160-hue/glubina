--!strict
-- Interface parts in the boat's style: plates, enamel buttons, lamps, labels, key hints.
-- Pure view, no game logic. Look: Config/UiStyle, sprites: Config/Instruments.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local Instruments = require(Config:WaitForChild("Instruments") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)

local Colors = UiStyle.Colors
local PRESS_TWEEN = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local Kit = {}

Kit.LabelFont = Font.new(UiStyle.LabelFont, Enum.FontWeight.SemiBold)
Kit.NumberFont = Font.new(UiStyle.NumberFont, Enum.FontWeight.Bold)

-- Invisible box to place things in.
function Kit.group(parent: Instance, name: string, position: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Position = position
	frame.Size = size
	frame.Parent = parent
	return frame
end

function Kit.sprite(parent: Instance, name: Instruments.SpriteName, position: UDim2, size: UDim2): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Position = position
	image.Size = size
	Instruments.apply(image, name)
	image.Parent = parent
	return image
end

-- Painted steel plate with screws in the corners.
function Kit.plate(parent: Instance, position: UDim2, size: UDim2): ImageLabel
	local image = Kit.sprite(parent, "Plate", position, size)
	image.ScaleType = Enum.ScaleType.Slice
	image.SliceCenter = Instruments.PlateSlice
	image.SliceScale = 0.5
	return image
end

-- Brass frame with an open middle.
function Kit.frame(parent: Instance, position: UDim2, size: UDim2): ImageLabel
	local image = Kit.sprite(parent, "Frame", position, size)
	image.ScaleType = Enum.ScaleType.Slice
	image.SliceCenter = Instruments.FrameSlice
	image.SliceScale = 0.5
	return image
end

function Kit.label(parent: Instance, text: string, font: Font, size: number, color: Color3): TextLabel
	local instance = Instance.new("TextLabel")
	instance.BackgroundTransparency = 1
	instance.Text = text
	instance.FontFace = font
	instance.TextSize = size
	instance.TextColor3 = color
	instance.Parent = parent
	return instance
end

function Kit.icon(parent: Instance, name: Icons.IconName, size: number, color: Color3): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Icon"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromOffset(size, size)
	image.ImageColor3 = color
	Icons.apply(image, name)
	image.Parent = parent
	return image
end

-- Small key letter at the lower edge of a control. Shown only with keyboard and mouse.
function Kit.keyHint(parent: GuiObject, keyCode: Enum.KeyCode)
	local badge = Kit.label(parent, "", Kit.LabelFont, 12, Colors.Cream)
	badge.Name = "KeyHint"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.86, 0.86)
	badge.Size = UDim2.fromOffset(19, 19)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = Colors.Dark
	badge.ZIndex = 5
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = badge
	local function refresh()
		badge.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		-- Space gives " ", keys without a letter give "": show their name.
		local text = UserInputService:GetStringForKeyCode(keyCode)
		badge.Text = if text:match("%S") then text else keyCode.Name
		badge.Size = UDim2.fromOffset(if #badge.Text > 2 then 12 + #badge.Text * 6 else 19, 19)
	end
	refresh()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
end

-- Round enamel push button in a brass collar.
function Kit.cap(parent: Instance, name: string, iconName: Icons.IconName, position: UDim2, size: number): ImageButton
	local button = Instance.new("ImageButton")
	button.Name = name
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Position = position
	button.Size = UDim2.fromOffset(size, size)
	Instruments.apply(button, "Cap")
	Kit.icon(button, iconName, math.floor(size * 0.4), Colors.Ink)
	button.Parent = parent
	return button
end

-- Pushed in and lit, or released.
function Kit.setCap(button: GuiButton, pressed: boolean)
	if button:IsA("ImageButton") then
		Instruments.apply(button, if pressed then "CapDown" else "Cap")
	end
	local image = button:FindFirstChild("Icon")
	if image and image:IsA("ImageLabel") then
		TweenService:Create(image, PRESS_TWEEN, {
			Position = UDim2.new(0.5, 0, 0.5, if pressed then 1 else 0),
		}):Play()
	end
end

-- A signal lamp (sprite LampOn / LampOff).
function Kit.setLamp(lamp: ImageLabel, on: boolean)
	Instruments.apply(lamp, if on then "LampOn" else "LampOff")
end

-- Keeps the clusters readable on any screen: one scale for all of them.
function Kit.autoScale(clusters: { GuiObject })
	local scales: { UIScale } = {}
	for _, cluster in clusters do
		local scale = Instance.new("UIScale")
		scale.Parent = cluster
		table.insert(scales, scale)
	end
	local function refresh()
		local camera = Workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local byHeight = math.clamp(viewport.Y / UiStyle.DesignHeight, UiStyle.MinScale, UiStyle.MaxScale)
		local value = math.min(byHeight, viewport.X / UiStyle.DesignWidth)
		for _, scale in scales do
			scale.Scale = value
		end
	end
	refresh()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
end

return table.freeze(Kit)
