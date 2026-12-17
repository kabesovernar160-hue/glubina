--!strict
-- Driver zone, client side: the outside view. A button (and key C) switches the
-- camera from the cabin to an orbit around the whole boat, so the crew can watch
-- the submarine move through the world. Works for every player, seated or not.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local SubConfig = require(Shared:WaitForChild("Config"):WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local Icons = require(Shared:WaitForChild("Config"):WaitForChild("Icons") :: ModuleScript)

local Cam = DriverConfig.Camera
local Colors = DriverConfig.Panel.Colors
local localPlayer = Players.LocalPlayer

local CameraController = {}

local outside = false
local yaw = Cam.StartYaw
local pitch = Cam.StartPitch
local idleFor = 0
local toggleAction: InputAction? = nil
local orbitAction: InputAction? = nil
local button: TextButton? = nil
local icon: ImageLabel? = nil
local caption: TextLabel? = nil

local function refreshButton()
	if icon and caption and button then
		caption.Text = if outside then DriverConfig.Texts.ViewBack else DriverConfig.Texts.View
		button.BackgroundColor3 = if outside then Colors.Accent else Colors.Button
		icon.ImageColor3 = if outside then Colors.IconPressed else Colors.Icon
	end
end

local exteriorParts: { BasePart } = {}
local model: Model? = nil
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Include

local function refreshSolids()
	local solids = {}
	local world = Workspace:FindFirstChild(DriverConfig.WorldName)
	if world then
		for _, name in DriverConfig.SolidGroups do
			local group = world:FindFirstChild(name)
			if group then
				table.insert(solids, group)
			end
		end
	end
	castParams.FilterDescendantsInstances = solids
end

-- The outer hull overlaps the cabin, so it is drawn only in the outside view.
local function showExterior(visible: boolean)
	for _, part in exteriorParts do
		part.LocalTransparencyModifier = if visible then 0 else 1
	end
end

local function collectExterior()
	local sub = Workspace:FindFirstChild(SubConfig.ModelName)
	local exterior = if sub then sub:FindFirstChild(DriverConfig.ExteriorName) else nil
	if exterior == nil then
		return
	end
	for _, descendant in exterior:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(exteriorParts, descendant)
		end
	end
end

local function setOutside(value: boolean)
	outside = value
	showExterior(outside)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	if outside then
		camera.CameraType = Enum.CameraType.Scriptable
		idleFor = 0
	else
		camera.CameraType = Enum.CameraType.Custom
		local character = localPlayer.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
	refreshButton()
end

local function buildButton(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "ViewButton"
	gui.ResetOnSpawn = false

	local style = DriverConfig.Panel
	local size = style.ButtonSmall
	local newButton = Instance.new("TextButton")
	newButton.Name = "View"
	newButton.Text = ""
	newButton.AutoButtonColor = false
	newButton.AnchorPoint = Vector2.new(1, 0)
	newButton.Position = UDim2.new(1, -style.Margin, 0, 10)
	newButton.Size = UDim2.fromOffset(size, size)
	newButton.BackgroundColor3 = Colors.Button
	newButton.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = newButton
	local stroke = Instance.new("UIStroke")
	stroke.Color = Colors.Stroke
	stroke.Transparency = 0.45
	stroke.Thickness = 1.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = newButton

	local newIcon = Instance.new("ImageLabel")
	newIcon.Name = "Icon"
	newIcon.BackgroundTransparency = 1
	newIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	newIcon.Position = UDim2.fromScale(0.5, 0.5)
	newIcon.Size = UDim2.fromOffset(math.floor(size * 0.5), math.floor(size * 0.5))
	newIcon.ImageColor3 = Colors.Icon
	Icons.apply(newIcon, "View")
	newIcon.Parent = newButton

	local newCaption = Instance.new("TextLabel")
	newCaption.Name = "Caption"
	newCaption.BackgroundTransparency = 1
	newCaption.AnchorPoint = Vector2.new(0.5, 0)
	newCaption.Position = UDim2.new(0.5, 0, 1, 4)
	newCaption.Size = UDim2.fromOffset(size + 20, 14)
	newCaption.Text = DriverConfig.Texts.View
	newCaption.FontFace = Font.new(style.LabelFont, Enum.FontWeight.Bold)
	newCaption.TextSize = 10
	newCaption.TextColor3 = Colors.Dim
	newCaption.Parent = newButton

	local scale = Instance.new("UIScale")
	scale.Parent = newButton
	local function rescale()
		local camera = Workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		scale.Scale = math.clamp(viewport.Y / style.DesignHeight, style.MinScale, 1)
	end
	rescale()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	newButton.Parent = gui
	button, icon, caption = newButton, newIcon, newCaption
	return gui
end

local function buildInput(viewButton: TextButton)
	local context = Instance.new("InputContext")
	context.Name = "ViewContext"
	context.Priority = DriverConfig.InputPriority - 1

	local toggle = Instance.new("InputAction")
	toggle.Name = "ToggleView"
	toggle.Type = Enum.InputActionType.Bool
	for name, value in { Keyboard = Cam.Key, Gamepad = Cam.GamepadKey } do
		local binding = Instance.new("InputBinding")
		binding.Name = name
		binding.KeyCode = value
		binding.Parent = toggle
	end
	local touch = Instance.new("InputBinding")
	touch.Name = "Touch"
	touch.UIButton = viewButton
	touch.Parent = toggle
	toggle.Parent = context

	local orbit = Instance.new("InputAction")
	orbit.Name = "Orbit"
	orbit.Type = Enum.InputActionType.Direction2D
	local arrows = Instance.new("InputBinding")
	arrows.Name = "Arrows"
	arrows.Left = Enum.KeyCode.Left
	arrows.Right = Enum.KeyCode.Right
	arrows.Up = Enum.KeyCode.Up
	arrows.Down = Enum.KeyCode.Down
	arrows.Parent = orbit
	local stick = Instance.new("InputBinding")
	stick.Name = "Gamepad"
	stick.KeyCode = Enum.KeyCode.Thumbstick2
	stick.Parent = orbit
	orbit.Parent = context

	context.Parent = ReplicatedStorage
	toggleAction, orbitAction = toggle, orbit
end

local function update(dt: number)
	if not outside then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end

	local moved = false
	local orbit = orbitAction
	if orbit then
		local state = orbit:GetState()
		if typeof(state) == "Vector2" and state.Magnitude > 0.05 then
			yaw -= state.X * Cam.KeySpeed * dt
			pitch += state.Y * Cam.KeySpeed * dt
			moved = true
		end
	end
	-- Mouse: hold the right button and drag. Touch: drag with one finger.
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local delta = UserInputService:GetMouseDelta()
		if delta.Magnitude > 0 then
			yaw -= delta.X * Cam.DragSpeed
			pitch += delta.Y * Cam.DragSpeed
			moved = true
		end
	end

	idleFor = if moved then 0 else idleFor + dt
	if idleFor > 2 then
		yaw += Cam.IdleSpin * dt
	end
	pitch = math.clamp(pitch, Cam.MinPitch, Cam.MaxPitch)

	local rotation = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(-pitch), 0, 0)
	local offset = rotation:VectorToWorldSpace(Vector3.new(0, 0, Cam.Distance))
	-- Do not go through rocks and the seabed: stop in front of the first solid part.
	local hit = Workspace:Raycast(Cam.Target, offset, castParams)
	if hit then
		offset = offset.Unit * math.max(hit.Distance - Cam.WallGap, Cam.MinDistance)
	end
	local position = Cam.Target + offset
	-- Stay under the sea surface (world Y = Cam.SurfaceY, shifted up by the depth in the cabin frame).
	local sub = model
	if sub then
		local surface = Cam.SurfaceY + SubState.read(sub).depth * SubConfig.StudsPerMeter - Cam.WallGap
		position = Vector3.new(position.X, math.min(position.Y, surface), position.Z)
	end
	camera.CFrame = CFrame.lookAt(position, Cam.Target)
end

local function watchTouchDrag()
	UserInputService.TouchMoved:Connect(function(touch: InputObject, processed: boolean)
		if outside and not processed then
			yaw -= touch.Delta.X * Cam.DragSpeed
			pitch += touch.Delta.Y * Cam.DragSpeed
			idleFor = 0
		end
	end)
end

function CameraController.init()
	local gui = buildButton()
	gui.Parent = localPlayer:FindFirstChildOfClass("PlayerGui")
	if button then
		buildInput(button)
	end
end

function CameraController.start()
	local gui = button and button:FindFirstAncestorOfClass("ScreenGui")
	if gui and gui.Parent == nil then
		gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end

	if toggleAction then
		toggleAction.Pressed:Connect(function()
			setOutside(not outside)
		end)
	end
	watchTouchDrag()
	localPlayer.CharacterAdded:Connect(function()
		if outside then
			setOutside(false)
		end
	end)
	RunService:BindToRenderStep("GlubinaOutsideView", Enum.RenderPriority.Camera.Value + 1, update)
	refreshButton()

	model = SubState.waitForModel()
	refreshSolids()
	collectExterior()
	showExterior(outside)
end

return CameraController
