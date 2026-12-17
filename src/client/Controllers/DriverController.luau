--!strict
-- Driver zone, client side: the driver's post. Shown only while the local player
-- sits in the driver's seat. Builds the controls with the Input Action System
-- (keyboard, gamepad and on-screen buttons for phones), sends held controls to
-- DriverService and drives the headlights, propeller and wake of the boat.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

local Attr = SubState.Attributes
local Colors = DriverConfig.Colors
local localPlayer = Players.LocalPlayer

local ACTION_NAMES = { "Forward", "Back", "Left", "Right", "Rise", "Dive", "Lights" }
local AXIS_ACTIONS = { "Forward", "Back", "Left", "Right", "Rise", "Dive" }

local DriverController = {}

local context: InputContext? = nil
local screen: ScreenGui? = nil
local statusLabel: TextLabel? = nil
local actions: { [string]: InputAction } = {}
local buttons: { [string]: TextButton } = {}
local lastSent = { 0, 0, 0 }
local seat: Seat? = nil
local lightsOn = false

local function anyoneHasRole(): boolean
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Role") ~= nil then
			return true
		end
	end
	return false
end

-- Mirrors DriverService.canDrive: seated in the driver's seat with the right role.
local function isDriving(): boolean
	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if seat == nil or humanoid == nil or humanoid.SeatPart ~= seat then
		return false
	end
	if localPlayer:GetAttribute("Role") == DriverConfig.RoleId then
		return true
	end
	return DriverConfig.AllowAnyoneWithoutRoles and not anyoneHasRole()
end

local function held(name: string): number
	local action = actions[name]
	return if action and action:GetState() == true then 1 else 0
end

local function sendControls()
	local throttle = held("Forward") - held("Back")
	local turn = held("Right") - held("Left")
	local vertical = held("Rise") - held("Dive")
	if throttle == lastSent[1] and turn == lastSent[2] and vertical == lastSent[3] then
		return
	end
	lastSent = { throttle, turn, vertical }
	Net.get(Net.Names.RequestDriveInput):FireServer(throttle, turn, vertical)
end

local function baseColor(name: string): Color3
	if name == "Lights" then
		return if lightsOn then Colors.LightsOn else Colors.Button
	end
	if name == "Rise" or name == "Dive" then
		return Colors.Depth
	end
	return Colors.Button
end

local function paint(name: string)
	local button = buttons[name]
	if button then
		local pressed = actions[name] and actions[name]:GetState() == true
		button.BackgroundColor3 = if pressed then Colors.ButtonPressed else baseColor(name)
	end
end

local function corner(parent: Instance, radius: number)
	local instance = Instance.new("UICorner")
	instance.CornerRadius = UDim.new(0, radius)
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

local function gradient(parent: Instance)
	local instance = Instance.new("UIGradient")
	instance.Rotation = 90
	instance.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 160, 170))
	instance.Parent = parent
end

local function makeButton(name: string, parent: Instance, position: UDim2): TextButton
	local info = DriverConfig.Buttons[name]
	local size = DriverConfig.ButtonSize

	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.Size = UDim2.fromOffset(size, size)
	button.Position = position
	button.BackgroundColor3 = baseColor(name)
	corner(button, 14)
	stroke(button, Colors.ButtonStroke, 0.45, 1.5)
	gradient(button)

	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, if info.caption == "" then 1 else 0.68)
	icon.Text = info.icon
	icon.TextScaled = true
	icon.Font = Enum.Font.GothamBlack
	icon.TextColor3 = Colors.Icon
	local iconPadding = Instance.new("UIPadding")
	iconPadding.PaddingTop = UDim.new(0, 8)
	iconPadding.PaddingBottom = UDim.new(0, if info.caption == "" then 8 else 2)
	iconPadding.Parent = icon
	icon.Parent = button

	if info.caption ~= "" then
		local caption = Instance.new("TextLabel")
		caption.Name = "Caption"
		caption.BackgroundTransparency = 1
		caption.Position = UDim2.fromScale(0, 0.68)
		caption.Size = UDim2.fromScale(1, 0.24)
		caption.Text = info.caption
		caption.TextScaled = true
		caption.Font = Enum.Font.GothamBold
		caption.TextColor3 = Colors.Caption
		caption.Parent = button
	end

	button.Parent = parent
	buttons[name] = button
	return button
end

local function buildScreen(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "DriverPost"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Enabled = false

	local size, gap = DriverConfig.ButtonSize, DriverConfig.ButtonGap
	local step = size + gap
	local width = step * 4 + gap * 4 + 6
	local height = step * 3 + 54

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = UDim2.new(1, -14, 1, -14)
	panel.Size = UDim2.fromOffset(width, height)
	panel.BackgroundColor3 = Colors.Panel
	panel.BackgroundTransparency = 0.15
	corner(panel, 20)
	stroke(panel, Colors.PanelStroke, 0.35, 2)
	panel.Parent = gui

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(14, 8)
	title.Size = UDim2.new(1, -28, 0, 16)
	title.Text = DriverConfig.Texts.Title
	title.TextScaled = true
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = Colors.Caption
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.BackgroundTransparency = 1
	status.AnchorPoint = Vector2.new(0, 1)
	status.Position = UDim2.new(0, 14, 1, -8)
	status.Size = UDim2.new(1, -28, 0, 16)
	status.Text = ""
	status.TextScaled = true
	status.Font = Enum.Font.GothamMedium
	status.TextColor3 = Colors.Icon
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.Parent = panel
	statusLabel = status

	-- Left: depth column. Middle: steering cross. Right: lights.
	local top = 30
	local function at(column: number, row: number): UDim2
		return UDim2.fromOffset(gap + 3 + column * step + (if column >= 1 then gap * 2 else 0), top + row * step)
	end
	makeButton("Rise", panel, at(0, 0.5))
	makeButton("Dive", panel, at(0, 1.5))
	makeButton("Forward", panel, at(2, 0))
	makeButton("Left", panel, at(1, 1))
	makeButton("Right", panel, at(3, 1))
	makeButton("Back", panel, at(2, 2))
	makeButton("Lights", panel, at(3, 0))

	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function rescale()
		local camera = Workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		scale.Scale = math.clamp(viewport.Y / 620, 0.7, 1.15)
	end
	rescale()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	return gui
end

local function addBinding(action: InputAction, name: string, keyCode: Enum.KeyCode?, button: GuiButton?)
	local binding = Instance.new("InputBinding")
	binding.Name = name
	if keyCode then
		binding.KeyCode = keyCode
	end
	if button then
		binding.UIButton = button
	end
	binding.Parent = action
end

local function buildInput(): InputContext
	local newContext = Instance.new("InputContext")
	newContext.Name = "DriverContext"
	newContext.Priority = DriverConfig.InputPriority
	newContext.Sink = true
	newContext.Enabled = false

	for _, name in ACTION_NAMES do
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		addBinding(action, "Keyboard", DriverConfig.Keys[name], nil)
		addBinding(action, "Gamepad", DriverConfig.Gamepad[name], nil)
		addBinding(action, "Touch", nil, buttons[name])
		action.Parent = newContext
		actions[name] = action
	end

	newContext.Parent = ReplicatedStorage
	return newContext
end

local function refreshPost()
	local driving = isDriving()
	if screen then
		screen.Enabled = driving
	end
	if context then
		context.Enabled = driving
	end
	if not driving and (lastSent[1] ~= 0 or lastSent[2] ~= 0 or lastSent[3] ~= 0) then
		lastSent = { 0, 0, 0 }
	end
end

local function watchSeat()
	local function onCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid:GetPropertyChangedSignal("SeatPart"):Connect(refreshPost)
		end
		refreshPost()
	end
	if localPlayer.Character then
		task.spawn(onCharacter, localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(onCharacter)

	local function watch(player: Player)
		player:GetAttributeChangedSignal("Role"):Connect(refreshPost)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(function(player)
		watch(player)
		refreshPost()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshPost)
	end)
end

-- Headlights: every Light tagged with HeadlightTag follows LightsOn and the lights power share;
-- tagged Beams (the visible cone) just switch on and off.
local function updateHeadlights(model: Model)
	local snapshot = SubState.read(model)
	lightsOn = snapshot.lightsOn
	paint("Lights")
	local factor = if snapshot.battery > 0
		then math.clamp(snapshot.power.lights / DriverConfig.NominalPowerShare, 0, DriverConfig.MaxPowerFactor)
		else 0
	local on = snapshot.lightsOn and factor > 0
	for _, instance in CollectionService:GetTagged(DriverConfig.HeadlightTag) do
		if instance:IsA("Light") then
			local base = instance:GetAttribute("BaseBrightness")
			if type(base) ~= "number" then
				base = instance.Brightness
				instance:SetAttribute("BaseBrightness", base)
			end
			instance.Enabled = on
			instance.Brightness = (base :: number) * factor
		elseif instance:IsA("Beam") then
			instance.Enabled = on
		end
	end
end

local function watchHeadlights(model: Model)
	local function update()
		updateHeadlights(model)
	end
	for _, name in { Attr.LightsOn, Attr.PowerLights, Attr.Battery } do
		model:GetAttributeChangedSignal(name):Connect(update)
	end
	CollectionService:GetInstanceAddedSignal(DriverConfig.HeadlightTag):Connect(update)
	update()
end

-- Propeller spin, wake bubbles and the status line on the pult.
local function animate(model: Model)
	local propeller = model:FindFirstChild(DriverConfig.PropellerName, true)
	local basePivot = if propeller and propeller:IsA("Model") then propeller:GetPivot() else nil
	local angle = 0
	RunService.RenderStepped:Connect(function(dt: number)
		local snapshot = SubState.read(model)
		if propeller and propeller:IsA("Model") and basePivot then
			angle = (angle + snapshot.speed * DriverConfig.PropellerSpin * dt) % (math.pi * 2)
			propeller:PivotTo(basePivot * CFrame.Angles(0, 0, angle))
		end
		local rate = math.abs(snapshot.speed) / DriverConfig.MaxSpeed * DriverConfig.WakeRate
		for _, emitter in CollectionService:GetTagged(DriverConfig.WakeTag) do
			if emitter:IsA("ParticleEmitter") then
				emitter.Rate = rate
			end
		end
		local label = statusLabel
		if label and screen and screen.Enabled then
			local heading = math.floor((360 - snapshot.heading) % 360 + 0.5) % 360
			label.Text = string.format(
				DriverConfig.Texts.Status,
				math.floor(snapshot.depth + 0.5),
				math.floor(math.abs(snapshot.speed) + 0.5),
				heading
			)
		end
	end)
end

function DriverController.init()
	local gui = buildScreen()
	screen = gui
	context = buildInput()
	gui.Parent = localPlayer:FindFirstChildOfClass("PlayerGui")
end

function DriverController.start()
	local gui = screen
	if gui and gui.Parent == nil then
		gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end

	for _, name in ACTION_NAMES do
		actions[name].StateChanged:Connect(function()
			paint(name)
		end)
	end
	for _, name in AXIS_ACTIONS do
		actions[name].StateChanged:Connect(sendControls)
	end

	local model = SubState.waitForModel()
	if model == nil then
		warn("[DriverController] Submarine model not found")
		return
	end
	local found = model:FindFirstChild(DriverConfig.DriverSeatName, true)
	seat = if found and found:IsA("Seat") then found else nil

	actions.Lights.Pressed:Connect(function()
		Net.get(Net.Names.RequestLights):FireServer(not SubState.read(model).lightsOn)
	end)

	watchSeat()
	refreshPost()
	watchHeadlights(model)
	animate(model)
end

return DriverController
