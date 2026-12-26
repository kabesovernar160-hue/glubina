--!strict
-- Driver zone, client side: the driver's post. Active only while the local player
-- sits in the driver's seat. Wires the Input Action System (keyboard, gamepad and the
-- console buttons) to DriverService, and animates headlights, propeller and wake.
-- The console itself is built by Ui/DriverPanel.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades") :: ModuleScript)
local DriverPanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("DriverPanel") :: ModuleScript)

local Attr = SubState.Attributes
local localPlayer = Players.LocalPlayer

-- Held while pressed: steer and change depth.
local HOLD_ACTIONS = { "TurnLeft", "TurnRight", "Rise", "Dive" }
-- Fire once per press.
local PRESS_ACTIONS = { "ThrottleUp", "ThrottleDown", "Lights", "Exit" }

local DriverController = {}

local panel: DriverPanel.Panel? = nil
local context: InputContext? = nil
local actions: { [string]: InputAction } = {}
local seat: Seat? = nil
local model: Model? = nil
local telegraph = DriverConfig.TelegraphStop
local lastSent = { 0, 0, 0 }
local driving = false

-- Mirrors DriverService.canDrive: seated in the driver's seat with the right role.
local function isDriving(): boolean
	return Crew.isSeatedAt(localPlayer, seat, DriverConfig.RoleId)
end

local function held(name: string): number
	local action = actions[name]
	return if action and action:GetState() == true then 1 else 0
end

local function sendControls()
	local throttle = if driving then DriverConfig.Telegraph[telegraph].value else 0
	local turn = if driving then held("TurnRight") - held("TurnLeft") else 0
	local vertical = if driving then held("Rise") - held("Dive") else 0
	if throttle == lastSent[1] and turn == lastSent[2] and vertical == lastSent[3] then
		return
	end
	lastSent = { throttle, turn, vertical }
	Net.get(Net.Names.RequestDriveInput):FireServer(throttle, turn, vertical)
end

local function setTelegraph(index: number)
	local sub = model
	if sub and SubState.phase(sub) == "Descent" then
		index = DriverConfig.TelegraphStop
	end
	telegraph = math.clamp(index, 1, #DriverConfig.Telegraph)
	if panel then
		panel.setTelegraph(telegraph)
	end
	sendControls()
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

local function buildInput(view: DriverPanel.Panel): InputContext
	local newContext = Instance.new("InputContext")
	newContext.Name = "DriverContext"
	newContext.Priority = DriverConfig.InputPriority
	newContext.Sink = true
	newContext.Enabled = false

	local touchButtons: { [string]: GuiButton } = {
		TurnLeft = view.holdButtons.TurnLeft,
		TurnRight = view.holdButtons.TurnRight,
		Rise = view.holdButtons.Rise,
		Dive = view.holdButtons.Dive,
		Lights = view.lightsButton,
		Exit = view.exitButton,
	}
	local function makeAction(name: string)
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		addBinding(action, "Keyboard", DriverConfig.Keys[name], nil)
		addBinding(action, "Gamepad", DriverConfig.Gamepad[name], nil)
		local button = touchButtons[name]
		if button then
			addBinding(action, "Touch", nil, button)
		end
		action.Parent = newContext
		actions[name] = action
	end
	for _, name in HOLD_ACTIONS do
		makeAction(name)
	end
	for _, name in PRESS_ACTIONS do
		makeAction(name)
	end

	newContext.Parent = ReplicatedStorage
	return newContext
end

local function refreshPost()
	local now = isDriving()
	if now == driving then
		return
	end
	driving = now
	if panel then
		panel.gui.Enabled = driving
	end
	if context then
		context.Enabled = driving
	end
	-- Roblox's own thumbstick and jump button would cover the console.
	GuiService.TouchControlsEnabled = not driving
	if not driving then
		telegraph = DriverConfig.TelegraphStop
		if panel then
			panel.setTelegraph(telegraph)
		end
	end
	sendControls()
end

local function watchSeat()
	local function onCharacter(character: Model)
		local found = character:WaitForChild("Humanoid", 10)
		if found and found:IsA("Humanoid") then
			found:GetPropertyChangedSignal("SeatPart"):Connect(refreshPost)
		end
		refreshPost()
	end
	if localPlayer.Character then
		task.spawn(onCharacter, localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(onCharacter)
	localPlayer.CharacterRemoving:Connect(function()
		task.defer(refreshPost)
	end)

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
local function updateHeadlights(sub: Model)
	local snapshot = SubState.read(sub)
	if panel then
		panel.setLights(snapshot.lightsOn)
	end
	local factor = if snapshot.battery > 0
		then math.clamp(snapshot.power.lights / DriverConfig.NominalPowerShare, 0, DriverConfig.MaxPowerFactor)
		else 0
	local on = snapshot.lightsOn and factor > 0
	local reach = UpgradeConfig.LightReach[SubState.upgrade(sub, "Lights") + 1]
	for _, instance in CollectionService:GetTagged(DriverConfig.HeadlightTag) do
		if instance:IsA("Light") then
			local base = instance:GetAttribute("BaseBrightness")
			if type(base) ~= "number" then
				base = instance.Brightness
				instance:SetAttribute("BaseBrightness", base)
			end
			instance.Enabled = on
			local baseRange = instance:GetAttribute("BaseRange")
			if type(baseRange) ~= "number" then
				baseRange = (instance :: any).Range
				instance:SetAttribute("BaseRange", baseRange)
			end
			instance.Brightness = (base :: number) * factor * reach;
			(instance :: any).Range = (baseRange :: number) * reach
		elseif instance:IsA("Beam") then
			instance.Enabled = on
		end
	end
end

local function watchHeadlights(sub: Model)
	local function update()
		updateHeadlights(sub)
	end
	for _, name in { Attr.LightsOn, Attr.PowerLights, Attr.Battery, UpgradeConfig.Prefix .. "Lights" } do
		sub:GetAttributeChangedSignal(name):Connect(update)
	end
	CollectionService:GetInstanceAddedSignal(DriverConfig.HeadlightTag):Connect(update)
	update()
end

-- Propeller spin, wake bubbles and the console readouts.
local function animate(sub: Model)
	local propeller = sub:FindFirstChild(DriverConfig.PropellerName, true)
	local basePivot = if propeller and propeller:IsA("Model") then propeller:GetPivot() else nil
	local angle = 0
	RunService.RenderStepped:Connect(function(dt: number)
		local snapshot = SubState.read(sub)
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
		if panel and driving then
			panel.update(dt, snapshot)
			panel.setCourse(SubState.course(sub), sub:GetAttribute(Attr.CourseExact) == true, snapshot)
		end
	end)
end

local function connectActions()
	for _, name in HOLD_ACTIONS do
		actions[name].StateChanged:Connect(function(state)
			if panel then
				panel.setPressed(name, state == true)
			end
			sendControls()
		end)
	end
	actions.ThrottleUp.Pressed:Connect(function()
		setTelegraph(telegraph - 1)
	end)
	actions.ThrottleDown.Pressed:Connect(function()
		setTelegraph(telegraph + 1)
	end)
	actions.Lights.Pressed:Connect(function()
		local sub = model
		if sub then
			Net.get(Net.Names.RequestLights):FireServer(not SubState.read(sub).lightsOn)
		end
	end)
	actions.Exit.Pressed:Connect(function()
		local current = Crew.humanoid(localPlayer)
		if current then
			current.Sit = false
			current.Jump = true
		end
	end)
	if panel then
		for index, button in panel.steps do
			button.Activated:Connect(function()
				setTelegraph(index)
			end)
		end
	end
end

function DriverController.init()
	local view = DriverPanel.build(localPlayer:FindFirstChildOfClass("PlayerGui"))
	panel = view
	context = buildInput(view)
end

function DriverController.start()
	local view = panel
	if view and view.gui.Parent == nil then
		view.gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end

	connectActions()

	local sub = SubState.waitForModel()
	if sub == nil then
		warn("[DriverController] Submarine model not found")
		return
	end
	model = sub
	local found = sub:FindFirstChild(DriverConfig.DriverSeatName, true)
	seat = if found and found:IsA("Seat") then found else nil

	watchSeat()
	refreshPost()
	-- A new dive starts with the telegraph at stop; in the shaft the helm does nothing.
	sub:GetAttributeChangedSignal(Attr.Phase):Connect(function()
		local phase = SubState.phase(sub)
		if phase == "Ready" or phase == "Descent" or phase == "Lost" then
			setTelegraph(DriverConfig.TelegraphStop)
		end
	end)
	watchHeadlights(sub)
	animate(sub)
end

return DriverController
