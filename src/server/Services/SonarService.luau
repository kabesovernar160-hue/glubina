--!strict
-- Sonar role, server side: the noise of the boat, the active ping and the driver's course mark.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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
local MechanicService = require(script.Parent:WaitForChild("MechanicService") :: ModuleScript)
local RadioService = require(script.Parent:WaitForChild("RadioService") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local NOISE_INTERVAL = 0.2

local SonarService = {}

local seat: Seat? = nil
local nextPing = 0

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

-- The player at the sonar, or nil. MissionService needs someone listening to record a signal.
function SonarService.isManned(): boolean
	local current = seat
	local occupant = if current then current.Occupant else nil
	return occupant ~= nil and not SubState.isFlooded(SubStateService.getModel(), SonarConfig.Room)
end

local function canUse(player: Player): boolean
	return Crew.isSeatedAt(player, seat, SonarConfig.RoleId)
		and not SubState.isFlooded(SubStateService.getModel(), SonarConfig.Room)
end

local function onPing(player: Player)
	local now = os.clock()
	if now < nextPing or not canUse(player) then
		return
	end
	local model = SubStateService.getModel()
	local snapshot = SubStateService.getSnapshot()
	local factor = snapshot.power.sonar / SonarConfig.NominalPowerShare
	if snapshot.battery <= 0 or factor <= 0 then
		return
	end
	nextPing = now + SonarConfig.PingCooldown / math.clamp(factor, 0.5, 2)
	SubStateService.addNoise(SonarConfig.NoisePing)
	if SubState.isDiving(model) then
		SubStateService.addBattery(-SonarConfig.PingBattery)
		SubStateService.countPing()
	end

	local range = math.clamp(SonarConfig.PingRange * factor, SonarConfig.PingMinRange, SonarConfig.PingMaxRange)
	local origin = SubState.worldPosition(snapshot) + Vector3.yAxis * DriverConfig.HullCenterHeight
	local walls = table.create(SonarConfig.Rays, range)
	for index = 1, SonarConfig.Rays do
		local direction = SubState.forward((index - 1) * 360 / SonarConfig.Rays)
		local hit = Workspace:Raycast(origin, direction * range, castParams)
		walls[index] = if hit then hit.Distance else -1
	end
	local below = Workspace:Raycast(origin, Vector3.yAxis * -SubConfig.MaxDepth, castParams)

	local contacts: { Vector3 } = {}
	local folder = ReplicatedStorage:FindFirstChild(CreatureConfig.FolderName)
	if folder then
		for _, creature in folder:GetChildren() do
			local position = creature:GetAttribute(CreatureConfig.PositionAttribute)
			local state = creature:GetAttribute(CreatureConfig.StateAttribute)
			if typeof(position) == "Vector3" and state ~= "Hidden" and (position - origin).Magnitude <= range then
				table.insert(contacts, position)
			end
		end
	end

	local done = model:GetAttribute(SubState.Attributes.SignalsDone)
	local signal = MissionConfig.Signals[(if type(done) == "number" then done else 0) + 1]
	local seen = signal ~= nil and (signal.position - origin).Magnitude <= range

	Net.get(Net.Names.SonarEcho):FireAllClients({
		origin = origin,
		range = range,
		walls = walls,
		contacts = contacts,
		signal = if seen then signal.position else nil,
		floor = if below then math.max(below.Distance - DriverConfig.HullSize.Y / 2, 0) else nil,
	})
	Net.get(Net.Names.Cue):FireAllClients("Ping")
end

local function onCourse(player: Player, point: unknown, exact: unknown)
	if not canUse(player) then
		return
	end
	if point == nil then
		SubStateService.setCourse(nil)
		return
	end
	if typeof(point) ~= "Vector3" or point ~= point then
		return
	end
	local offset = point - SubState.worldPosition(SubStateService.getSnapshot())
	if offset.Magnitude <= SonarConfig.CourseMaxDistance then
		SubStateService.setCourse(point, exact == true)
	end
end

local function updateNoise(dt: number)
	local snapshot = SubStateService.getSnapshot()
	local target = math.abs(snapshot.speed) / DriverConfig.MaxSpeed * SonarConfig.NoiseEngine
		+ MechanicService.openLeakCount() * SonarConfig.NoiseLeak
		+ RadioService.noise()
	target = math.min(target, SubConfig.NoiseMax)
	local change = math.clamp(target - snapshot.noise, -SonarConfig.NoiseFall * dt, SonarConfig.NoiseRise * dt)
	if change ~= 0 then
		SubStateService.addNoise(change)
	end
end

local function buildPrompt(target: Seat)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Sit"
	prompt.ActionText = SonarConfig.Texts.Prompt
	prompt.ObjectText = SonarConfig.Texts.Post
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = target
	target:GetPropertyChangedSignal("Occupant"):Connect(function()
		prompt.Enabled = target.Occupant == nil
	end)
	prompt.Triggered:Connect(function(player: Player)
		local humanoid = Crew.humanoid(player)
		if humanoid and target.Occupant == nil and Crew.canUse(player, SonarConfig.RoleId) then
			target:Sit(humanoid)
		end
	end)
end

function SonarService.reset()
	nextPing = 0
end

function SonarService.init() end

function SonarService.start()
	local found = SubStateService.getModel():FindFirstChild(SonarConfig.SeatName, true)
	if found and found:IsA("Seat") then
		seat = found
		buildPrompt(found)
	else
		warn(`[SonarService] Seat "{SonarConfig.SeatName}" not found in the submarine, nobody can use the sonar`)
	end
	refreshSolids()
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == DriverConfig.WorldName then
			refreshSolids()
		end
	end)
	Net.get(Net.Names.RequestPing).OnServerEvent:Connect(onPing)
	Net.get(Net.Names.RequestCourse).OnServerEvent:Connect(onCourse)

	while true do
		updateNoise(task.wait(NOISE_INTERVAL))
	end
end

return SonarService
