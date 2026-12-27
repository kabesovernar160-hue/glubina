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
local UiStyle = require(Shared:WaitForChild("Config"):WaitForChild("UiStyle") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)
local Kit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Kit") :: ModuleScript)

local Cam = DriverConfig.Camera
local localPlayer = Players.LocalPlayer

local CameraController = {}

local outside = false
local diving = false -- this player swims outside: the hull is drawn, the orbit is off
local yaw = Cam.StartYaw
local pitch = Cam.StartPitch
local idleFor = 0
local distance = Cam.Distance
local toggleAction: InputAction? = nil
local orbitAction: InputAction? = nil
local button: ImageButton? = nil
local caption: TextLabel? = nil

local function refreshButton()
	if caption and button then
		caption.Text = if outside then DriverConfig.Texts.ViewBack else DriverConfig.Texts.View
		Kit.setCap(button, outside)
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
	showExterior(outside or diving)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	if outside then
		refreshSolids()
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

-- Roblox takes the first camera angle from the saved place, where it is random:
-- a player could start by looking through a bunk. Always start towards the bow.
local function faceBow(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	task.wait() -- the default camera scripts attach to the new character first
	local camera = Workspace.CurrentCamera
	if root and camera and not outside and not diving then
		camera.CFrame = CFrame.lookAt(root.Position + Cam.SpawnOffset, root.Position + Vector3.yAxis)
	end
end

local function buildButton(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "ViewButton"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local sizes = DriverConfig.Panel
	local size = sizes.CapSmall
	local position = UDim2.new(1, -sizes.Margin, 0, sizes.Margin)
	local newButton = Kit.cap(gui, "View", "View", position, size)
	newButton.AnchorPoint = Vector2.new(1, 0)
	Kit.keyHint(newButton, Cam.Key)

	-- No plate behind this one: a dark outline keeps the caption readable over the water.
	local newCaption = Kit.label(newButton, DriverConfig.Texts.View, Kit.LabelFont, 12, UiStyle.Colors.Cream)
	newCaption.Name = "Caption"
	newCaption.AnchorPoint = Vector2.new(0.5, 0)
	newCaption.Position = UDim2.new(0.5, 0, 1, 2)
	newCaption.Size = UDim2.fromOffset(size, 14)
	local outline = Instance.new("UIStroke")
	outline.Color = UiStyle.Colors.Dark
	outline.Transparency = 0.3
	outline.Thickness = 1.5
	outline.Parent = newCaption

	Kit.autoScale({ newButton })
	button, caption = newButton, newCaption
	return gui
end

local function buildInput(viewButton: GuiButton)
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
	local free = if hit then math.max(hit.Distance - Cam.WallGap, Cam.MinDistance) else Cam.Distance
	-- Come closer at once, move back smoothly: otherwise every post on the way makes it jump.
	distance = if free < distance then free else distance + (free - distance) * (1 - math.exp(-Cam.ReturnSpeed * dt))
	local position = Cam.Target + offset.Unit * distance
	-- Stay under the sea surface (world Y = Cam.SurfaceY, shifted up by the depth in the cabin frame).
	local sub = model
	if sub then
		local surface = Cam.SurfaceY + SubState.read(sub).meters - Cam.WallGap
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

-- DiverController: the player went out to swim or came back.
function CameraController.setDiving(value: boolean)
	diving = value
	if outside then
		setOutside(false)
	else
		showExterior(diving)
	end
	if button then
		button.Visible = not diving
	end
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
			if not diving then
				setOutside(not outside)
			end
		end)
	end
	watchTouchDrag()
	localPlayer.CharacterAdded:Connect(function(character)
		if outside then
			setOutside(false)
		end
		faceBow(character)
	end)
	if localPlayer.Character then
		task.spawn(faceBow, localPlayer.Character)
	end
	RunService:BindToRenderStep("GlubinaOutsideView", Enum.RenderPriority.Camera.Value + 1, update)
	refreshButton()

	model = SubState.waitForModel()
	refreshSolids()
	WorldController.onMap(refreshSolids)
	collectExterior()
	showExterior(outside or diving)
end

return CameraController
