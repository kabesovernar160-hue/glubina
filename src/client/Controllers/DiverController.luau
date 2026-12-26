--!strict
-- Diver role, client side: swimming outside. The cabin stands still, so outside the diver
-- drifts together with the world: every step the speed of the water around (the shift of
-- Workspace.World) is added to the diver's own speed. The server gives the suit, counts the air
-- and brings the diver back (Services/DiverService).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Config:WaitForChild("Upgrades") :: ModuleScript)
local DiverPanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("DiverPanel") :: ModuleScript)
local CameraController = require(script.Parent:WaitForChild("CameraController") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)

local localPlayer = Players.LocalPlayer

local DiverController = {}

local panel: DiverPanel.Panel? = nil
local context: InputContext? = nil
local riseAction: InputAction? = nil
local sinkAction: InputAction? = nil
local model: Model? = nil

local swimming = false
local velocity = Vector3.zero -- own speed of the diver, without the drift
local lastTransform: CFrame? = nil
local lastYaw = 0
local hull: Folder? = nil
local solids: { BasePart } = {}
local muted: { [ProximityPrompt]: number } = {}
local lamp: BasePart? = nil
local hatchPart: BasePart? = nil
local enterPrompt: ProximityPrompt? = nil
local swimTrack: AnimationTrack? = nil
local idleTrack: AnimationTrack? = nil
local normalZoom = 128

-- What the diver bumps into ----------------------------------------------------------

local function newPart(name: string, size: Vector3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.CFrame = cframe
	return part
end

local function buildHull(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "DiverHull"
	for _, item in DiverConfig.HullShapes do
		local part = newPart("Hull", item.size, CFrame.new(item.position))
		if item.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
			part.CFrame *= CFrame.Angles(0, math.rad(90), 0)
		end
		part.CanCollide = true
		part.Parent = folder
	end
	return folder
end

-- Rocks have no collisions in the place: only a swimming diver needs them, on this client.
local function setSolids(solid: boolean)
	if solid then
		local world = Workspace:FindFirstChild(DriverConfig.WorldName)
		for _, name in DriverConfig.SolidGroups do
			local group = if world then world:FindFirstChild(name) else nil
			if group then
				for _, part in group:GetDescendants() do
					if part:IsA("BasePart") and not part.CanCollide then
						part.CanCollide = true
						table.insert(solids, part)
					end
				end
			end
		end
	else
		for _, part in solids do
			part.CanCollide = false
		end
		table.clear(solids)
	end
end

-- Prompts of the cabin reach through the hull; outside they must stay silent.
local function muteCabin(mute: boolean)
	local sub = model
	if not mute then
		for prompt, distance in muted do
			prompt.MaxActivationDistance = distance
		end
		table.clear(muted)
	elseif sub then
		local bench = Workspace:FindFirstChild("Workbench")
		for _, root in { sub :: Instance, bench } do
			for _, item in root:GetDescendants() do
				if item:IsA("ProximityPrompt") and muted[item] == nil then
					muted[item] = item.MaxActivationDistance
					item.MaxActivationDistance = 0
				end
			end
		end
	end
end

-- Animations -------------------------------------------------------------------------

-- The swim animations come with every avatar (script Animate).
local function loadTrack(character: Model, humanoid: Humanoid, name: string): AnimationTrack?
	local animate = character:FindFirstChild("Animate")
	local value = if animate then animate:FindFirstChild(name) else nil
	local animation = if value then value:FindFirstChildOfClass("Animation") else nil
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animation == nil or animator == nil then
		return nil
	end
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Movement
	track.Looped = true
	return track
end

local function playTracks(humanoid: Humanoid, character: Model)
	swimTrack = loadTrack(character, humanoid, "swim")
	idleTrack = loadTrack(character, humanoid, "swimidle")
	if swimTrack then
		swimTrack:Play(0.3, 0.01)
	end
	if idleTrack then
		idleTrack:Play(0.3, 1)
	end
end

local function stopTracks()
	for _, track in { swimTrack, idleTrack } do
		track:Stop(0.2)
		track:Destroy()
	end
	swimTrack, idleTrack = nil, nil
end

-- Swimming ----------------------------------------------------------------------------

local function held(action: InputAction?): number
	return if action and action:GetState() == true then 1 else 0
end

-- Where the diver wants to go, in cabin space, length up to 1. The stick works along the look:
-- looking down and pushing forward dives.
local function wanted(humanoid: Humanoid, camera: Camera): Vector3
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local right = flat:Cross(Vector3.yAxis)
	local stick = humanoid.MoveDirection
	return look * stick:Dot(flat) + right * stick:Dot(right)
end

-- The body lies along the way the stick pushes it; rising, sinking and resting it hangs upright.
local function posture(own: Vector3, camera: Camera): CFrame
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	if own.Magnitude < 0.2 then
		return CFrame.lookAlong(Vector3.zero, flat)
	end
	local up = (own.Unit + Vector3.yAxis * 0.25).Unit
	-- The face looks down, or forward when the way itself goes up or down.
	local face = flat * 0.4 - Vector3.yAxis
	face -= up * face:Dot(up)
	face = if face.Magnitude > 0.05 then face.Unit else flat
	return CFrame.fromMatrix(Vector3.zero, face:Cross(up), up, -face)
end

local function hatchOf(): typeof(DiverConfig.Hatches[1])
	local index = localPlayer:GetAttribute(DiverConfig.SideAttribute)
	return DiverConfig.Hatches[if type(index) == "number" then index else 1]
end

local function lineLength(): number
	local sub = model
	local level = if sub then SubState.upgrade(sub, "Oxygen") else 0
	return DiverConfig.Line * UpgradeConfig.LineLength[level + 1]
end

local function step(dt: number)
	local root = Crew.root(localPlayer)
	local humanoid = Crew.humanoid(localPlayer)
	local camera = Workspace.CurrentCamera
	local drive = if root then root:FindFirstChild("DiverDrive") else nil
	local turn = if root then root:FindFirstChild("DiverTurn") else nil
	local transform = WorldController.transform()
	local before = lastTransform or transform
	lastTransform = transform
	if
		root == nil
		or humanoid == nil
		or camera == nil
		or drive == nil
		or turn == nil
		or not drive:IsA("LinearVelocity")
		or not turn:IsA("AlignOrientation")
	then
		velocity = Vector3.zero
		return
	end

	local way = wanted(humanoid, camera)
	local goal = way * DiverConfig.SwimSpeed
		+ Vector3.yAxis * (held(riseAction) - held(sinkAction)) * DiverConfig.SwimVertical
	velocity = velocity:Lerp(goal, 1 - math.exp(-DiverConfig.SwimAcceleration * dt))

	-- The world moved under the diver since the last step: move along with it.
	local position = root.Position
	local shift = transform * before:Inverse() * position - position
	local drift = if shift.Magnitude < 12 then shift / math.max(dt, 1 / 240) else Vector3.zero
	local total = velocity + drift

	-- The line does not stretch.
	local offset = position - hatchOf().position
	local over = offset.Magnitude - lineLength()
	if over > 0 then
		local out = offset.Unit
		total -= out * math.max(total:Dot(out), 0)
		total -= out * over * DiverConfig.LinePull
	end
	-- And water has a surface.
	if (transform:Inverse() * position).Y > DiverConfig.SurfaceY then
		total = Vector3.new(total.X, math.min(total.Y, -1), total.Z)
	end
	drive.VectorVelocity = total
	turn.CFrame = posture(way, camera)

	local effort = math.clamp(velocity.Magnitude / DiverConfig.SwimSpeed, 0, 1)
	if swimTrack then
		swimTrack:AdjustWeight(math.max(effort, 0.01), 0.15)
		swimTrack:AdjustSpeed(0.5 + effort * 0.7)
	end
	if idleTrack then
		idleTrack:AdjustWeight(math.max(1 - effort, 0.01), 0.15)
	end
end

-- Before the camera scripts: when the boat turns, the world turns around the diver, and the
-- view has to turn with it.
local function turnView()
	local camera = Workspace.CurrentCamera
	local look = WorldController.transform().LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local delta = (yaw - lastYaw + math.pi) % (math.pi * 2) - math.pi
	lastYaw = yaw
	if swimming and camera and camera.CameraType == Enum.CameraType.Custom and math.abs(delta) < 0.5 then
		local focus = camera.Focus.Position
		camera.CFrame = CFrame.new(focus) * CFrame.Angles(0, delta, 0) * CFrame.new(-focus) * camera.CFrame
	end
end

-- Where the hatch is on the screen; outside of it, the nearest place on the edge.
local function markPlace(camera: Camera): Vector2
	local hatch = hatchOf()
	local point = camera:WorldToScreenPoint(hatch.position + hatch.out)
	local inset = GuiService:GetGuiInset()
	local size = camera.ViewportSize - inset
	local center = size / 2
	local offset = Vector2.new(point.X, point.Y) - center
	if point.Z < 0 then
		-- Behind the camera the projection is mirrored: push it out to the edge.
		offset = -offset
		offset *= size.Magnitude / math.max(offset.Magnitude, 1)
	end
	local half = center - Vector2.one * DiverConfig.MarkMargin
	local over = math.max(math.abs(offset.X) / half.X, math.abs(offset.Y) / half.Y, 1)
	return center + offset / over
end

local function draw()
	local view = panel
	local root = Crew.root(localPlayer)
	local camera = Workspace.CurrentCamera
	if view == nil or root == nil or camera == nil then
		return
	end
	local air = localPlayer:GetAttribute(DiverConfig.AirAttribute)
	view.setAir((if type(air) == "number" then air else 0) / DiverConfig.AirMax)
	local carried = localPlayer:GetAttribute(DiverConfig.CarriedAttribute)
	view.setCarried(if type(carried) == "number" then carried else 0)
	local distance = (root.Position - hatchOf().position).Magnitude
	view.setLine(distance, lineLength())
	view.setHatch(distance, markPlace(camera))
	local light = lamp
	if light then
		light.CFrame = CFrame.lookAlong(root.Position + Vector3.yAxis * 1.5, camera.CFrame.LookVector)
	end
end

-- Out and in ---------------------------------------------------------------------------

local function begin()
	local view = panel
	if view == nil then
		return
	end
	view.fade(DiverConfig.Fade)
	task.wait(DiverConfig.Fade * 0.7)
	if not Crew.isOutside(localPlayer) or swimming then
		return
	end
	swimming = true
	velocity = Vector3.zero
	lastTransform = nil
	local shapes = hull
	if shapes then
		shapes.Parent = Workspace
	end
	CameraController.setDiving(true)
	setSolids(true)
	muteCabin(true)
	normalZoom = localPlayer.CameraMaxZoomDistance
	localPlayer.CameraMaxZoomDistance = DiverConfig.CameraZoom
	if lamp then
		lamp.Parent = Workspace
	end
	if context then
		context.Enabled = true
	end
	if hatchPart then
		hatchPart.Position = hatchOf().position + hatchOf().out * 1.5
	end
	if enterPrompt then
		enterPrompt.Enabled = true
	end
	view.gui.Enabled = true
	local character = localPlayer.Character
	local humanoid = Crew.humanoid(localPlayer)
	if character and humanoid then
		playTracks(humanoid, character)
	end
end

local function finish()
	if not swimming then
		return
	end
	swimming = false
	if panel then
		panel.fade(DiverConfig.Fade * 0.5)
		panel.gui.Enabled = false
	end
	if context then
		context.Enabled = false
	end
	if enterPrompt then
		enterPrompt.Enabled = false
	end
	if hull then
		hull.Parent = nil
	end
	if lamp then
		lamp.Parent = nil
	end
	CameraController.setDiving(false)
	setSolids(false)
	muteCabin(false)
	localPlayer.CameraMaxZoomDistance = normalZoom
	stopTracks()
	local humanoid = Crew.humanoid(localPlayer)
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local function onOutside()
	if Crew.isOutside(localPlayer) then
		begin()
	else
		finish()
	end
end

-- Setup --------------------------------------------------------------------------------

local function buildInput(view: DiverPanel.Panel)
	local newContext = Instance.new("InputContext")
	newContext.Name = "DiverContext"
	newContext.Priority = DiverConfig.InputPriority
	newContext.Enabled = false
	local function add(name: string, button: GuiButton): InputAction
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		for _, keys in { DiverConfig.Keys :: { [string]: Enum.KeyCode }, DiverConfig.Gamepad } do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = keys[name]
			binding.Parent = action
		end
		local touch = Instance.new("InputBinding")
		touch.UIButton = button
		touch.Parent = action
		action.Parent = newContext
		return action
	end
	riseAction = add("Rise", view.riseButton)
	sinkAction = add("Sink", view.sinkButton)
	for _, name in DiverConfig.Signals do
		add(name, view.signals[name]).Pressed:Connect(function()
			Net.get(Net.Names.RequestSignal):FireServer(name)
		end)
	end
	newContext.Parent = ReplicatedStorage
	context = newContext
end

local function buildLamp(): BasePart
	local part = newPart("DiverLamp", Vector3.one * 0.2, CFrame.identity)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Range = DiverConfig.LampRange
	light.Angle = DiverConfig.LampAngle
	light.Brightness = DiverConfig.LampBrightness
	light.Color = Color3.fromRGB(255, 236, 200)
	light.Parent = part
	return part
end

local function buildHatch()
	local part = newPart("DiverHatchPoint", Vector3.one, CFrame.identity)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Enter"
	prompt.ActionText = DiverConfig.Texts.EnterPrompt
	prompt.ObjectText = DiverConfig.Texts.Airlock
	prompt.MaxActivationDistance = DiverConfig.HatchRange
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = part
	prompt.Triggered:Connect(function()
		Net.get(Net.Names.RequestEnter):FireServer()
	end)
	part.Parent = Workspace
	hatchPart = part
	enterPrompt = prompt
end

-- True while this player swims outside.
function DiverController.isSwimming(): boolean
	return swimming
end

function DiverController.init()
	local view = DiverPanel.build(localPlayer:FindFirstChildOfClass("PlayerGui"))
	panel = view
	buildInput(view)
	hull = buildHull()
	lamp = buildLamp()
end

function DiverController.start()
	local view = panel
	if view == nil then
		return
	end
	if view.gui.Parent == nil then
		local gui = localPlayer:WaitForChild("PlayerGui")
		view.gui.Parent = gui
	end
	model = SubState.waitForModel()
	buildHatch()
	localPlayer:GetAttributeChangedSignal(DiverConfig.OutsideAttribute):Connect(onOutside)

	RunService.PreSimulation:Connect(function(dt: number)
		if swimming then
			step(dt)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if swimming then
			draw()
		end
	end)
	RunService:BindToRenderStep("GlubinaDiverView", Enum.RenderPriority.Camera.Value - 1, turnView)
end

return DiverController
