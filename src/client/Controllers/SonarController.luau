--!strict
-- Sonar role, client side: the operator's screen. Without a ping it shows only rough bearings
-- (what can be heard); a ping draws rocks, contacts and the signal, but everyone hears it.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("Creature") :: ModuleScript)
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local MissionConfig = require(Config:WaitForChild("Mission") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SonarConfig = require(Config:WaitForChild("Sonar") :: ModuleScript)
local SubConfig = require(Config:WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local SonarPanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("SonarPanel") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)

local Colors = UiStyle.Colors
local Texts = SonarConfig.Texts
local Attr = SubState.Attributes
local localPlayer = Players.LocalPlayer

type Echo = {
	origin: Vector3,
	range: number,
	walls: { number },
	contacts: { Vector3 },
	signal: Vector3?,
	floor: number?,
}

local SonarController = {}

local panel: SonarPanel.Panel? = nil
local context: InputContext? = nil
local model: Model? = nil
local seat: Seat? = nil
local working = false

local echo: Echo? = nil
local echoAt = 0
local pingAt = 0
-- Errors of the heard bearings, renewed every HearInterval.
local heardAt = 0
local signalError = 0
local creatureError = 0
local random = Random.new()

local function currentSignal(sub: Model): Vector3?
	local done = sub:GetAttribute(Attr.SignalsDone)
	local signal = MissionConfig.Signals[(if type(done) == "number" then done else 0) + 1]
	return if signal then signal.position else nil
end

-- Cabin coordinates to the tube: bow up, starboard right.
local function onScope(cabin: Vector3, range: number): (number, number)
	return cabin.X / range, cabin.Z / range
end

local function depthText(rise: number): string
	local meters = math.floor(math.abs(rise) / SubConfig.StudsPerMeter + 0.5)
	if meters <= DriverConfig.Panel.CourseSameDepth then
		return Texts.SameDepth
	end
	return string.format(if rise < 0 then Texts.Deeper else Texts.Higher, meters)
end

-- A smear at the rim: where a sound comes from, without distance.
local function addBearing(dots: { SonarPanel.Dot }, cabin: Vector3, errorDegrees: number, color: Color3, alpha: number)
	local angle = math.atan2(cabin.X, -cabin.Z) + math.rad(errorDegrees)
	for step = -2, 2 do
		local a = angle + math.rad(step * 4)
		table.insert(dots, {
			x = math.sin(a),
			y = -math.cos(a),
			size = 13 - math.abs(step) * 2,
			color = color,
			alpha = alpha * (1 - math.abs(step) * 0.28),
		})
	end
end

local function creatures(): { Instance }
	local folder = ReplicatedStorage:FindFirstChild(CreatureConfig.FolderName)
	return if folder then folder:GetChildren() else {}
end

local function addEcho(dots: { SonarPanel.Dot }, sub: Model, transform: CFrame, now: number)
	local found = echo
	if found == nil then
		return
	end
	local age = now - echoAt
	local fade = 1 - age / SonarConfig.EchoLife
	if fade <= 0 then
		return
	end
	local reached = age / SonarConfig.SweepTime
	for index, distance in found.walls do
		if distance > 0 and distance / found.range <= reached then
			local point = found.origin + SubState.forward((index - 1) * 360 / SonarConfig.Rays) * distance
			local x, y = onScope(transform * point, found.range)
			if x * x + y * y <= 1 then
				table.insert(dots, { x = x, y = y, size = 8, color = Colors.Phosphor, alpha = fade * 0.85 })
			end
		end
	end
	local known = sub:GetAttribute(Attr.CreatureKnown) == true
	for _, contact in found.contacts do
		local cabin = transform * contact
		local x, y = onScope(cabin, found.range)
		if math.sqrt(x * x + y * y) <= math.min(reached, 1) then
			table.insert(dots, {
				x = x,
				y = y,
				size = 18,
				color = Colors.Orange,
				alpha = fade,
				text = (if known then Texts.Creature else Texts.Unknown) .. "\n" .. depthText(cabin.Y),
			})
		end
	end
	if found.signal and found.signal == currentSignal(sub) then
		local cabin = transform * found.signal
		local x, y = onScope(cabin, found.range)
		if reached >= 1 then
			table.insert(dots, {
				x = x,
				y = y,
				size = 10,
				color = Colors.Amber,
				alpha = fade,
				icon = "Record",
				text = depthText(cabin.Y),
			})
		end
	end
end

local function addHeard(dots: { SonarPanel.Dot }, sub: Model, transform: CFrame, noise: number, now: number)
	if now - heardAt >= SonarConfig.HearInterval then
		heardAt = now
		signalError = random:NextNumber(-1, 1) * SonarConfig.HearSignalError
		creatureError = random:NextNumber(-1, 1) * SonarConfig.HearCreatureError
	end
	-- The boat's own noise drowns everything else.
	local clear = math.clamp(1 - noise / SubConfig.NoiseMax * 1.2, 0, 1)
	local signal = currentSignal(sub)
	if signal then
		addBearing(dots, transform * signal, signalError, Colors.Amber, 0.35 + 0.65 * clear)
	end
	for _, creature in creatures() do
		local position = creature:GetAttribute(CreatureConfig.PositionAttribute)
		if typeof(position) == "Vector3" and creature:GetAttribute(CreatureConfig.StateAttribute) ~= "Hidden" then
			local cabin = transform * position
			local near = 1 - cabin.Magnitude / SonarConfig.HearCreatureRange
			if near > 0 then
				addBearing(dots, cabin, creatureError, Colors.Orange, near * clear)
			end
		end
	end
end

local function pingFactor(snapshot: SubState.Snapshot): number
	return snapshot.power.sonar / SonarConfig.NominalPowerShare
end

local function updatePanel(view: SonarPanel.Panel, sub: Model)
	local now = os.clock()
	local snapshot = SubState.read(sub)
	local transform = WorldController.transform()
	local flooded = SubState.isFlooded(sub, SonarConfig.Room)
	local powered = snapshot.battery > 0 and pingFactor(snapshot) > 0
	view.setNotice(if flooded then Texts.Flooded elseif not powered then Texts.NoPower else nil)

	local dots: { SonarPanel.Dot } = {}
	if not flooded then
		addEcho(dots, sub, transform, now)
		addHeard(dots, sub, transform, snapshot.noise, now)
		local range = if echo then echo.range else SonarConfig.PingRange
		local course = SubState.course(sub)
		if course then
			local x, y = onScope(transform * course, range)
			table.insert(dots, { x = x, y = y, size = 10, color = Colors.Cream, alpha = 1, icon = "Mark" })
		end
	end
	-- A diver on the line is close and answers at once, no ping needed.
	for _, player in Players:GetPlayers() do
		local root = Crew.root(player)
		if root and Crew.isOutside(player) and not flooded then
			local x, y = onScope(root.Position, if echo then echo.range else SonarConfig.PingRange)
			table.insert(dots, { x = x, y = y, size = 9, color = Colors.Cream, alpha = 1, text = Texts.Diver })
		end
	end
	view.draw(dots)

	local sweep = (now - echoAt) / SonarConfig.SweepTime
	view.setSweep(if echo and sweep < 1 then sweep else nil)
	local cooldown = SonarConfig.PingCooldown / math.clamp(pingFactor(snapshot), 0.5, 2)
	view.setCharge(if powered and not flooded then (now - pingAt) / cooldown else 0)
	view.setNoise(snapshot.noise / SubConfig.NoiseMax)

	local signal = currentSignal(sub)
	if signal == nil then
		view.setSignal("—")
	elseif echo and echo.signal == signal and now - echoAt < SonarConfig.EchoLife then
		local distance = (signal - SubState.worldPosition(snapshot)).Magnitude
		view.setSignal(string.format(Texts.Meters, math.floor(distance + 0.5)))
	else
		view.setSignal(Texts.SignalFar)
	end
end

local function ping()
	local sub = model
	if not working or sub == nil then
		return
	end
	local snapshot = SubState.read(sub)
	local cooldown = SonarConfig.PingCooldown / math.clamp(pingFactor(snapshot), 0.5, 2)
	if os.clock() - pingAt >= cooldown then
		Net.get(Net.Names.RequestPing):FireServer()
	end
end

-- Tap on the tube: marks that place for the driver, or the contact under the finger.
local function markAt(view: SonarPanel.Panel, position: Vector3)
	local sub = model
	if sub == nil then
		return
	end
	local scope = view.scope
	local center = scope.AbsolutePosition + scope.AbsoluteSize / 2
	local offset = (Vector2.new(position.X, position.Y) - center) / (scope.AbsoluteSize.X / 2)
	if offset.Magnitude > 1 then
		return
	end
	local found = echo
	local range = if found then found.range else SonarConfig.PingRange
	local transform = WorldController.transform()
	-- A mark in empty water has no depth of its own: only its direction and distance count.
	local point = transform:Inverse() * Vector3.new(offset.X * range, 0, offset.Y * range)
	local exact = false

	if found and os.clock() - echoAt < SonarConfig.EchoLife then
		local best = SonarConfig.SnapPixels / (scope.AbsoluteSize.X / 2)
		local targets = table.clone(found.contacts)
		if found.signal then
			table.insert(targets, found.signal)
		end
		for _, target in targets do
			local x, y = onScope(transform * target, range)
			local distance = (Vector2.new(x, y) - offset).Magnitude
			if distance < best then
				best, point, exact = distance, target, true
			end
		end
	end
	Net.get(Net.Names.RequestCourse):FireServer(point, exact)
end

local function refreshPost()
	local now = Crew.isSeatedAt(localPlayer, seat, SonarConfig.RoleId)
	if now == working then
		return
	end
	working = now
	if panel then
		panel.gui.Enabled = working
	end
	if context then
		context.Enabled = working
	end
	GuiService.TouchControlsEnabled = not working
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
	localPlayer:GetAttributeChangedSignal(Crew.RoleAttribute):Connect(refreshPost)
end

local function buildInput(view: SonarPanel.Panel)
	local newContext = Instance.new("InputContext")
	newContext.Name = "SonarContext"
	newContext.Priority = SonarConfig.InputPriority
	newContext.Sink = true
	newContext.Enabled = false

	local function add(name: string, button: GuiButton, key: Enum.KeyCode, pad: Enum.KeyCode, run: () -> ())
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		for _, code in { key, pad } do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = code
			binding.Parent = action
		end
		local touch = Instance.new("InputBinding")
		touch.UIButton = button
		touch.Parent = action
		action.Pressed:Connect(run)
		action.Parent = newContext
	end
	add("Ping", view.pingButton, SonarConfig.Keys.Ping, SonarConfig.Gamepad.Ping, ping)
	add("Clear", view.clearButton, SonarConfig.Keys.Clear, SonarConfig.Gamepad.Clear, function()
		Net.get(Net.Names.RequestCourse):FireServer(nil)
	end)
	newContext.Parent = ReplicatedStorage
	context = newContext

	view.exitButton.Activated:Connect(function()
		local current = Crew.humanoid(localPlayer)
		if current then
			current.Sit = false
			current.Jump = true
		end
	end)
	view.scope.Activated:Connect(function(input: InputObject)
		markAt(view, input.Position)
	end)
end

function SonarController.init()
	local view = SonarPanel.build(localPlayer:FindFirstChildOfClass("PlayerGui"))
	panel = view
	buildInput(view)
end

function SonarController.start()
	local view = panel
	if view == nil then
		return
	end
	if view.gui.Parent == nil then
		view.gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end
	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end
	model = sub
	local found = sub:WaitForChild("SonarPost"):WaitForChild(SonarConfig.SeatName, 10)
	seat = if found and found:IsA("Seat") then found else nil

	Net.get(Net.Names.SonarEcho).OnClientEvent:Connect(function(received: Echo)
		echo = received
		echoAt = os.clock()
		pingAt = echoAt
	end)
	watchSeat()
	refreshPost()
	RunService.RenderStepped:Connect(function()
		if working then
			updatePanel(view, sub)
		end
	end)
end

return SonarController
