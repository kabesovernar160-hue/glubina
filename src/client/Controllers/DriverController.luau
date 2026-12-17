--!strict
-- Driver zone, client side: the driver's post. Builds the controls with the
-- Input Action System (keyboard, gamepad and on-screen buttons for phones),
-- sends held controls to DriverService and drives the headlights in the cabin.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

local Attr = SubState.Attributes
local localPlayer = Players.LocalPlayer

-- Order of buttons in the on-screen grid (3 columns).
local BUTTON_ORDER = { "Rise", "Forward", "Lights", "Left", "Back", "Right", "Dive" }
local AXIS_ACTIONS = { "Forward", "Back", "Left", "Right", "Rise", "Dive" }

local DriverController = {}

local context: InputContext? = nil
local screen: ScreenGui? = nil
local actions: { [string]: InputAction } = {}
local lastSent = { 0, 0, 0 }

local function anyoneHasRole(): boolean
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Role") ~= nil then
			return true
		end
	end
	return false
end

-- Mirrors DriverService.canDrive so the post shows only for the driver.
local function isDriver(): boolean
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

local function makeButton(name: string, parent: Instance, order: number): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.LayoutOrder = order
	button.Text = DriverConfig.Texts[name]
	button.TextScaled = true
	button.Font = Enum.Font.GothamBold
	button.TextColor3 = Color3.fromRGB(220, 240, 255)
	button.BackgroundColor3 = Color3.fromRGB(15, 40, 60)
	button.BackgroundTransparency = 0.25
	button.AutoButtonColor = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = button
	button.Parent = parent
	return button
end

local function buildScreen(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "DriverPost"
	gui.ResetOnSpawn = false
	gui.Enabled = false

	local size = DriverConfig.ButtonSize
	local frame = Instance.new("Frame")
	frame.Name = "Controls"
	frame.AnchorPoint = Vector2.new(1, 1)
	frame.Position = UDim2.new(1, -16, 1, -16)
	frame.Size = UDim2.fromOffset(size.X * 3 + 16, size.Y * 3 + 16)
	frame.BackgroundTransparency = 1
	frame.Parent = gui

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(size.X, size.Y)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = frame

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

local function buildInput(gui: ScreenGui): InputContext
	local newContext = Instance.new("InputContext")
	newContext.Name = "DriverContext"
	newContext.Priority = DriverConfig.InputPriority
	newContext.Sink = true
	newContext.Enabled = false

	local frame = gui:FindFirstChild("Controls") :: Frame
	for order, name in BUTTON_ORDER do
		local button = makeButton(name, frame, order)
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		addBinding(action, "Keyboard", DriverConfig.Keys[name], nil)
		addBinding(action, "Gamepad", DriverConfig.Gamepad[name], nil)
		addBinding(action, "Touch", nil, button)
		action.Parent = newContext
		actions[name] = action
	end

	newContext.Parent = ReplicatedStorage
	return newContext
end

local function refreshPost()
	local driving = isDriver()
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

local function watchRoles()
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

function DriverController.init()
	local gui = buildScreen()
	screen = gui
	context = buildInput(gui)
	gui.Parent = localPlayer:FindFirstChildOfClass("PlayerGui")
end

function DriverController.start()
	local gui = screen
	if gui and gui.Parent == nil then
		gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end

	for _, name in AXIS_ACTIONS do
		actions[name].StateChanged:Connect(sendControls)
	end

	local model = SubState.waitForModel()
	if model == nil then
		warn("[DriverController] Submarine model not found")
		return
	end

	actions.Lights.Pressed:Connect(function()
		Net.get(Net.Names.RequestLights):FireServer(not SubState.read(model).lightsOn)
	end)

	watchRoles()
	refreshPost()
	watchHeadlights(model)
end

return DriverController
