--!strict
-- Mechanic zone, server side: the battery and the energy split, air, leaks and water.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local MechanicConfig = require(Config:WaitForChild("Mechanic") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubConfig = require(Config:WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Config:WaitForChild("Upgrades") :: ModuleScript)
local DriverService = require(script.Parent:WaitForChild("DriverService") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local Texts = MechanicConfig.Texts
local NOMINAL = DriverConfig.NominalPowerShare

local MechanicService = {}

local random = Random.new()
local nextLeak = 0 -- seconds of the dive until pressure opens the next leak
local lastScrape = 0
local warned: { [string]: boolean } = {}

local function message(key: string)
	Net.get(Net.Names.Message):FireAllClients(key)
end

local function cue(name: string, value: number?)
	Net.get(Net.Names.Cue):FireAllClients(name, value)
end

-- Sends a warning once until the value is healthy again.
local function warnOnce(key: string, bad: boolean)
	if bad and not warned[key] then
		message(key)
	end
	warned[key] = bad
end

local function isOpen(point: BasePart): boolean
	return point:GetAttribute(SubState.LeakAttribute) == true
end

local function openLeaks(): { BasePart }
	local found = {}
	for _, point in SubState.leakPoints(SubStateService.getModel()) do
		if isOpen(point) then
			table.insert(found, point)
		end
	end
	return found
end

-- Opens a leak: the closed point nearest to a place in the cabin, or a random one.
function MechanicService.openLeak(near: Vector3?): boolean
	if #openLeaks() >= MechanicConfig.MaxLeaks then
		return false
	end
	local closed = {}
	for _, point in SubState.leakPoints(SubStateService.getModel()) do
		if not isOpen(point) then
			table.insert(closed, point)
		end
	end
	if #closed == 0 then
		return false
	end
	local chosen = closed[random:NextInteger(1, #closed)]
	if near then
		for _, point in closed do
			if (point.Position - near).Magnitude < (chosen.Position - near).Magnitude then
				chosen = point
			end
		end
	end
	SubStateService.setLeak(chosen, true)
	message("Leak")
	cue("Leak")
	return true
end

function MechanicService.openLeakCount(): number
	return #openLeaks()
end

local function onRepair(player: Player, point: BasePart)
	if not isOpen(point) or not Crew.isNear(player, point.Position, MechanicConfig.RepairRange + 2) then
		return
	end
	SubStateService.setLeak(point, false)
	SubStateService.addHull(MechanicConfig.RepairHull)
end

local function buildPrompts()
	local model = SubStateService.getModel()
	for _, point in SubState.leakPoints(model) do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Repair"
		prompt.ActionText = Texts.PromptLeak
		prompt.ObjectText = Texts.LeakPlace
		prompt.HoldDuration = MechanicConfig.RepairTime
		prompt.KeyboardKeyCode = MechanicConfig.RepairKey
		prompt.GamepadKeyCode = MechanicConfig.RepairGamepadKey
		prompt.MaxActivationDistance = MechanicConfig.RepairRange
		prompt.RequiresLineOfSight = false
		prompt.Enabled = isOpen(point)
		prompt.Parent = point
		point:GetAttributeChangedSignal(SubState.LeakAttribute):Connect(function()
			prompt.Enabled = isOpen(point)
		end)
		prompt.Triggered:Connect(function(player: Player)
			onRepair(player, point)
		end)
	end

	local points = model:FindFirstChild("Points")
	local post = if points then points:FindFirstChild(MechanicConfig.PostName) else nil
	if post then
		-- The board itself opens on the client (MechanicController).
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Board"
		prompt.ActionText = Texts.PromptBoard
		prompt.ObjectText = Texts.Post
		prompt.MaxActivationDistance = MechanicConfig.PostRange - 2
		prompt.RequiresLineOfSight = false
		prompt.Parent = post
	else
		warn(`[MechanicService] Point "{MechanicConfig.PostName}" not found in Submarine.Points`)
	end
end

local function postPosition(): Vector3?
	local points = SubStateService.getModel():FindFirstChild("Points")
	local post = if points then points:FindFirstChild(MechanicConfig.PostName) else nil
	return if post and post:IsA("BasePart") then post.Position else nil
end

local function onPowerSplit(player: Player, request: unknown)
	local position = postPosition()
	if
		type(request) ~= "table"
		or position == nil
		or not Crew.canUse(player, MechanicConfig.RoleId)
		or not Crew.isNear(player, position, MechanicConfig.PostRange + 3)
	then
		return
	end
	local shares: { [string]: number } = {}
	local total = 0
	for _, name in MechanicConfig.Order do
		local units = (request :: { [string]: unknown })[name]
		if
			type(units) ~= "number"
			or units ~= units
			or units % 1 ~= 0
			or units < 0
			or units > MechanicConfig.MaxUnits
		then
			return
		end
		total += units
		shares[name] = units / MechanicConfig.TotalUnits
	end
	if total > MechanicConfig.TotalUnits then
		return
	end
	SubStateService.setPowerSplit({
		engine = shares.engine,
		lights = shares.lights,
		sonar = shares.sonar,
		oxygen = shares.oxygen,
	})
end

local function updateBattery(dt: number)
	local snapshot = SubStateService.getSnapshot()
	local speed = math.min(math.abs(snapshot.speed) / DriverConfig.MaxSpeed, DriverConfig.MaxPowerFactor)
	local power = snapshot.power
	local drain = MechanicConfig.DrainBase
		+ MechanicConfig.DrainEngine * speed
		+ (if snapshot.lightsOn then MechanicConfig.DrainLights * power.lights / NOMINAL else 0)
		+ MechanicConfig.DrainSonar * power.sonar / NOMINAL
		+ MechanicConfig.DrainOxygen * power.oxygen / NOMINAL
	local battery = SubStateService.addBattery(-drain * dt)
	warnOnce("LowBattery", battery <= MechanicConfig.LowBattery)
	warnOnce("NoBattery", battery <= 0)

	local supply = if battery > 0 then MechanicConfig.AirSupply * power.oxygen / NOMINAL else 0
	local air = SubStateService.addAir((supply - MechanicConfig.AirUse) * dt)
	warnOnce("LowAir", air <= MechanicConfig.LowAir)
end

local function updateWater(dt: number)
	local leaks = openLeaks()
	local perRoom: { [string]: number } = {}
	for _, point in leaks do
		local room = point:GetAttribute("Room")
		if type(room) == "string" then
			perRoom[room] = (perRoom[room] or 0) + 1
		end
	end
	for _, room in SubConfig.Rooms do
		local count = perRoom[room] or 0
		local change = if count > 0 then MechanicConfig.LeakWater * count else -MechanicConfig.PumpWater
		SubStateService.addWater(room, change * dt)
	end
	if #leaks > 0 then
		SubStateService.addHull(-MechanicConfig.LeakHull * #leaks * dt)
	end
end

local function updatePressure(dt: number)
	local snapshot = SubStateService.getSnapshot()
	if snapshot.meters < MechanicConfig.LeakMinDepth then
		return
	end
	nextLeak -= dt
	if nextLeak <= 0 then
		local t = math.clamp(snapshot.meters / MechanicConfig.LeakDeepDepth, 0, 1)
		local interval = MechanicConfig.LeakIntervalShallow
			+ (MechanicConfig.LeakIntervalDeep - MechanicConfig.LeakIntervalShallow) * t
		local pause = UpgradeConfig.LeakPause[SubState.upgrade(SubStateService.getModel(), "Hull") + 1]
		nextLeak = interval * pause * random:NextNumber(0.75, 1.25)
		MechanicService.openLeak()
	end
end

-- Water slows people down in flooded rooms.
local function updateWading()
	local model = SubStateService.getModel()
	local rooms = model:FindFirstChild("Compartments")
	if rooms == nil then
		return
	end
	for _, player in Players:GetPlayers() do
		local humanoid = Crew.humanoid(player)
		local root = if humanoid then humanoid.RootPart else nil
		if humanoid and root then
			local wading = false
			for _, box in rooms:GetChildren() do
				if box:IsA("BasePart") and math.abs(root.Position.Z - box.Position.Z) <= box.Size.Z / 2 then
					wading = SubState.isFlooded(model, box.Name)
				end
			end
			humanoid.WalkSpeed = if wading then MechanicConfig.WadeSpeed else MechanicConfig.WalkSpeed
		end
	end
end

local function onImpact(speed: number)
	local now = os.clock()
	if speed < MechanicConfig.ScrapeMinSpeed or now - lastScrape < MechanicConfig.ScrapeCooldown then
		return
	end
	if not SubState.isDiving(SubStateService.getModel()) then
		return
	end
	lastScrape = now
	SubStateService.addHull(-(speed - MechanicConfig.ScrapeMinSpeed + 1) * MechanicConfig.ScrapeHull)
	message("Scrape")
	cue("Scrape", speed)
	if speed >= MechanicConfig.ScrapeLeakSpeed then
		MechanicService.openLeak()
	end
end

function MechanicService.reset()
	nextLeak = MechanicConfig.FirstLeakDelay
	table.clear(warned)
end

function MechanicService.init()
	MechanicService.reset()
end

function MechanicService.start()
	buildPrompts()
	DriverService.onImpact(onImpact)
	Net.get(Net.Names.RequestPowerSplit).OnServerEvent:Connect(onPowerSplit)

	local last = os.clock()
	while true do
		task.wait(MechanicConfig.UpdateInterval)
		local now = os.clock()
		local dt = now - last
		last = now
		if SubState.isDiving(SubStateService.getModel()) then
			updateBattery(dt)
			updateWater(dt)
			updatePressure(dt)
		end
		updateWading()
	end
end

return MechanicService
