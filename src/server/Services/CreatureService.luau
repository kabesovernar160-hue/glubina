--!strict
-- The creature, server side: hears the boat, comes to look, hunts, and flees from light.
-- It lives in world coordinates (attributes on ReplicatedStorage.Creatures.<Id>);
-- clients draw it with SubState.worldToCabin. Numbers: Config/Creature.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("Creature") :: ModuleScript)
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local MissionConfig = require(Config:WaitForChild("Mission") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Config:WaitForChild("Upgrades") :: ModuleScript)
local MechanicService = require(script.Parent:WaitForChild("MechanicService") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

type State = "Hidden" | "Roam" | "Search" | "Hunt" | "Flee"

local CreatureService = {}

local random = Random.new()
local record: Configuration? = nil

local state: State = "Hidden"
local position = CreatureConfig.Waypoints[1]
local direction = Vector3.zAxis
local target = position
local alert = 0
local lit = 0 -- seconds in the headlights
local awayFor = 0 -- seconds left to stay away
local announced = false
local pingsHeard = 0
local stalkFor = 0 -- seconds left to circle before it attacks
local prey: Player? = nil -- the diver it goes for instead of the boat
local preySilent = 0 -- seconds since it last heard that diver
local diverHitCallbacks: { (player: Player) -> () } = {}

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

local function message(key: string)
	Net.get(Net.Names.Message):FireAllClients(key)
end

local function cue(name: string, value: number?)
	Net.get(Net.Names.Cue):FireAllClients(name, value)
end

local function hullCenter(snapshot: SubState.Snapshot): CFrame
	return CFrame.new(SubState.worldPosition(snapshot))
		* CFrame.Angles(0, math.rad(snapshot.heading), 0)
		* CFrame.new(0, DriverConfig.HullCenterHeight, DriverConfig.HullCenterBack)
end

-- Point of the hull box nearest to the creature.
local function nearestHull(snapshot: SubState.Snapshot): Vector3
	local center = hullCenter(snapshot)
	local half = DriverConfig.HullSize / 2
	local offset = center:PointToObjectSpace(position)
	return center * offset:Max(-half):Min(half)
end

local function danger(): number
	local done = SubStateService.getModel():GetAttribute(SubState.Attributes.SignalsDone)
	local steps = MissionConfig.Danger
	local ease = MissionConfig.CrewEase
	local step = math.clamp((if type(done) == "number" then done else 0) + 1, 1, #steps)
	return steps[step] * ease[math.clamp(#Players:GetPlayers(), 1, #ease)]
end

-- 0 outside the headlights, up to 1 in the beam.
local function inLight(snapshot: SubState.Snapshot): boolean
	if not snapshot.lightsOn or snapshot.battery <= 0 then
		return false
	end
	local factor = math.clamp(snapshot.power.lights / DriverConfig.NominalPowerShare, 0, DriverConfig.MaxPowerFactor)
	if factor <= 0 then
		return false
	end
	local center = hullCenter(snapshot)
	local bow = center * Vector3.new(0, 0, -DriverConfig.HullSize.Z / 2)
	local offset = position - bow
	local reach = UpgradeConfig.LightReach[SubState.upgrade(SubStateService.getModel(), "Lights") + 1]
	if offset.Magnitude > CreatureConfig.LightRange * reach * math.sqrt(factor) then
		return false
	end
	if offset.Magnitude < CreatureConfig.HitDistance then
		return true
	end
	return offset.Unit:Dot(center.LookVector) >= math.cos(math.rad(CreatureConfig.LightAngle))
end

local function randomWaypoint(): Vector3
	return CreatureConfig.Waypoints[random:NextInteger(1, #CreatureConfig.Waypoints)]
end

-- Among a few waypoints, the one farthest from the boat.
local function escapePoint(snapshot: SubState.Snapshot): Vector3
	local boat = SubState.worldPosition(snapshot)
	local best = position + (position - boat).Unit * 150
	local bestDistance = 0
	for _, point in CreatureConfig.Waypoints do
		local fromBoat = (point - boat).Magnitude
		-- Do not run past the boat to get away from it.
		local ahead = (point - position):Dot(position - boat) > 0
		if ahead and fromBoat > bestDistance and fromBoat < 400 then
			best, bestDistance = point, fromBoat
		end
	end
	return best
end

local function setState(new: State)
	if state == new then
		return
	end
	state = new
	local current = record
	if current then
		current:SetAttribute(CreatureConfig.StateAttribute, new)
	end
end

local TURNS = { 35, -35, 70, -70, 115, -115 }

-- Direction toward the target that does not run into rocks.
local function steer(wanted: Vector3): Vector3
	local function free(way: Vector3): boolean
		return Workspace:Spherecast(position, CreatureConfig.Radius, way * CreatureConfig.LookAhead, castParams) == nil
	end
	if free(wanted) then
		return wanted
	end
	local side = wanted:Cross(Vector3.yAxis)
	side = if side.Magnitude > 0.01 then side.Unit else Vector3.xAxis
	local up = side:Cross(wanted).Unit
	for _, angle in TURNS do
		local a = math.rad(angle)
		for _, axis in { up, side } do
			local way = wanted * math.cos(a) + axis * math.sin(a)
			if free(way) then
				return way
			end
		end
	end
	return up
end

local function move(dt: number, speed: number, snapshot: SubState.Snapshot)
	local offset = target - position
	if offset.Magnitude < 1 then
		return
	end
	local way = steer(offset.Unit)
	local turned = direction:Lerp(way, math.min(CreatureConfig.TurnRate * dt * (speed / 10), 1))
	direction = if turned.Magnitude > 0.05 then turned.Unit else way
	position += direction * speed * dt
	-- Never through the boat.
	local hull = nearestHull(snapshot)
	local away = position - hull
	if away.Magnitude < CreatureConfig.HullGap then
		local out = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
		position = hull + out * CreatureConfig.HullGap
	end
	-- Never above the water.
	position = Vector3.new(position.X, math.min(position.Y, -14), position.Z)
end

-- Next point of a circle around the hull at StalkDistance.
local function circlePoint(hull: Vector3, distance: number): Vector3
	local away = position - hull
	away = if away.Magnitude > 1 then away.Unit else Vector3.xAxis
	local along = away:Cross(Vector3.yAxis)
	along = if along.Magnitude > 0.1 then along.Unit else Vector3.zAxis
	-- Keep the side it is already swimming to.
	if along:Dot(direction) < 0 then
		along = -along
	end
	local pull = math.clamp((CreatureConfig.StalkDistance - distance) / 25, -1.5, 1.5)
	return position + (along + away * pull) * 30
end

local function hear(dt: number, snapshot: SubState.Snapshot, distance: number): number
	-- A ping gives the boat away: it is heard far off and points straight at the hull.
	local pings = SubStateService.getModel():GetAttribute(SubState.Attributes.Pings)
	local count = if type(pings) == "number" then pings else 0
	if count > pingsHeard and distance <= CreatureConfig.PingRange then
		alert += CreatureConfig.PingAlert * danger()
		if state == "Roam" or state == "Search" then
			target = nearestHull(snapshot)
		end
	end
	pingsHeard = count

	local loudness = snapshot.noise - distance * CreatureConfig.HearFalloff
	if loudness > CreatureConfig.HearMin then
		alert += loudness * CreatureConfig.AlertGain * danger() * dt
	else
		alert -= CreatureConfig.AlertFade * dt
	end
	alert = math.clamp(alert, 0, CreatureConfig.HuntAt * 1.2)
	return loudness
end

-- World position of a diver it can reach, or nil: not outside, or pressed to the hull.
local function diverPosition(player: Player, snapshot: SubState.Snapshot): Vector3?
	local root = Crew.root(player)
	if root == nil or not Crew.isOutside(player) then
		return nil
	end
	local half = DriverConfig.HullSize / 2
	local offset = root.Position - Vector3.new(0, DriverConfig.HullCenterHeight, DriverConfig.HullCenterBack)
	if (offset - offset:Max(-half):Min(half)).Magnitude < CreatureConfig.DiverHullSafe then
		return nil
	end
	return SubState.cabinToWorld(snapshot, root.Position)
end

-- Listens for divers: a loud one near it becomes the prey.
local function hearDivers(dt: number, snapshot: SubState.Snapshot)
	local nearest = CreatureConfig.DiverHearRange
	local heard: Player? = nil
	for _, player in Players:GetPlayers() do
		local place = diverPosition(player, snapshot)
		local root = Crew.root(player)
		if place and root then
			-- Being towed is not swimming, but it is loud all the same.
			local loud = root.AssemblyLinearVelocity.Magnitude >= CreatureConfig.DiverLoudSpeed
			local distance = (place - position).Magnitude
			if loud and distance < nearest then
				nearest, heard = distance, player
			end
		end
	end
	if heard then
		local closeness = 1 - nearest / CreatureConfig.DiverHearRange
		alert =
			math.min(alert + CreatureConfig.DiverAlert * (0.4 + closeness) * danger() * dt, CreatureConfig.HuntAt * 1.2)
		if prey ~= heard then
			prey = heard
			message("CreatureDiver")
		end
		preySilent = 0
	elseif prey then
		preySilent += dt
		if preySilent >= CreatureConfig.DiverForget or diverPosition(prey, snapshot) == nil then
			prey = nil
		end
	end
end

local function flee(snapshot: SubState.Snapshot, seconds: number)
	awayFor = seconds
	alert = 0
	lit = 0
	prey = nil
	target = escapePoint(snapshot)
	setState("Flee")
end

local function hit(snapshot: SubState.Snapshot)
	SubStateService.addHull(-CreatureConfig.HitHull)
	local toCabin = SubState.worldToCabin(snapshot.heading, snapshot.posX, snapshot.posZ, snapshot.depth)
	for _ = 1, CreatureConfig.HitLeaks do
		MechanicService.openLeak(toCabin * position)
	end
	message("Hit")
	cue("Hit")
	flee(snapshot, CreatureConfig.RetreatTime)
end

local function hitDiver(player: Player, snapshot: SubState.Snapshot)
	for _, callback in diverHitCallbacks do
		task.spawn(callback, player)
	end
	cue("Growl", 0)
	flee(snapshot, CreatureConfig.RetreatTime)
end

local function think(dt: number)
	local model = SubStateService.getModel()
	local snapshot = SubStateService.getSnapshot()
	local hull = nearestHull(snapshot)
	local distance = (hull - position).Magnitude
	local speed: number? = nil -- instead of the usual speed of the state

	if not announced and distance < CreatureConfig.NearDistance then
		announced = true
		message("CreatureNear")
		cue("Growl", distance)
	end

	if inLight(snapshot) then
		lit += dt
	else
		lit = math.max(lit - dt, 0)
	end
	local known = model:GetAttribute(SubState.Attributes.CreatureKnown) == true
	if state ~= "Flee" and lit >= (if known then CreatureConfig.LightTimeKnown else CreatureConfig.LightTime) then
		if state == "Hunt" then
			message("CreatureScared")
		end
		cue("Growl", distance)
		flee(snapshot, CreatureConfig.ScareTime)
	end

	if state == "Flee" then
		awayFor -= dt
		if awayFor <= 0 then
			setState("Roam")
			target = randomWaypoint()
		elseif (target - position).Magnitude < 25 then
			target = escapePoint(snapshot)
		end
	else
		local loudness = hear(dt, snapshot, distance)
		hearDivers(dt, snapshot)
		local victim = prey
		local victimPlace = if victim then diverPosition(victim, snapshot) else nil
		if state == "Hunt" and victim and victimPlace then
			stalkFor = math.min(stalkFor, CreatureConfig.DiverStalk) - dt
			local gap = (victimPlace - position).Magnitude
			target = if stalkFor > 0 then circlePoint(victimPlace, gap) else victimPlace
			if stalkFor > 0 then
				speed = CreatureConfig.StalkSpeed
			elseif gap <= CreatureConfig.DiverHitDistance then
				hitDiver(victim, snapshot)
			end
		elseif state == "Hunt" then
			stalkFor -= dt
			target = if stalkFor > 0 then circlePoint(hull, distance) else hull
			if stalkFor > 0 and alert >= CreatureConfig.LoseAt then
				speed = math.max(CreatureConfig.StalkSpeed, math.abs(snapshot.speed))
			elseif distance <= CreatureConfig.HitDistance then
				hit(snapshot)
			elseif alert < CreatureConfig.LoseAt then
				message("CreatureLost")
				setState("Search")
			end
		elseif alert >= CreatureConfig.HuntAt then
			setState("Hunt")
			stalkFor = math.clamp(CreatureConfig.StalkTime / danger(), CreatureConfig.StalkMin, CreatureConfig.StalkMax)
			message("CreatureHunt")
			cue("Growl", distance)
		elseif alert >= CreatureConfig.SearchAt then
			if victimPlace then
				target = victimPlace
			elseif state ~= "Search" or (target - position).Magnitude < 25 then
				-- The quieter the sound, the worse the guess where it came from.
				local blur = CreatureConfig.SearchError * math.clamp(1 - loudness / 40, 0.2, 1)
				target = hull + random:NextUnitVector() * blur
			end
			setState("Search")
		else
			if state == "Search" and alert <= 0 or (target - position).Magnitude < 25 then
				setState("Roam")
				target = randomWaypoint()
			end
		end
	end

	move(dt, speed or (CreatureConfig.Speed :: { [string]: number })[state] or 0, snapshot)
end

-- Wakes it up: it comes for the boat wherever it is.
function CreatureService.provoke()
	if state ~= "Hidden" then
		awayFor = 0
		alert = CreatureConfig.HuntAt * 0.8
		target = nearestHull(SubStateService.getSnapshot())
		setState("Search")
	end
end

-- Distance from the boat's hull, or nil while the creature is not in the water.
function CreatureService.distance(): number?
	if state == "Hidden" then
		return nil
	end
	return (nearestHull(SubStateService.getSnapshot()) - position).Magnitude
end

-- Where it is in the world, or nil while it is not in the water.
function CreatureService.position(): Vector3?
	return if state == "Hidden" then nil else position
end

-- Calls back when it hits a diver.
function CreatureService.onDiverHit(callback: (player: Player) -> ())
	table.insert(diverHitCallbacks, callback)
end

function CreatureService.reset()
	-- Starts in the deeper half of the canyon, so the first minute is calm.
	position = CreatureConfig.Waypoints[random:NextInteger(4, 9)]
	target = randomWaypoint()
	alert, lit, awayFor, pingsHeard = 0, 0, 0, 0
	announced = false
	prey, preySilent = nil, 0
	setState("Hidden")
	local current = record
	if current then
		current:SetAttribute(CreatureConfig.PositionAttribute, position)
	end
end

function CreatureService.init()
	local folder = Instance.new("Folder")
	folder.Name = CreatureConfig.FolderName
	local created = Instance.new("Configuration")
	created.Name = CreatureConfig.Id
	created:SetAttribute(CreatureConfig.StateAttribute, "Hidden")
	created.Parent = folder
	folder.Parent = ReplicatedStorage
	record = created
	CreatureService.reset()
end

-- It lives only in some zones, and never in the shaft between them.
local function isHere(): boolean
	local model = SubStateService.getModel()
	local zone = SubState.zone(model)
	return zone.listener and SubState.isDiving(model) and SubState.phase(model) ~= "Descent"
end

function CreatureService.start()
	refreshSolids()
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == DriverConfig.WorldName then
			refreshSolids()
		end
	end)
	while true do
		local dt = math.min(task.wait(CreatureConfig.UpdateInterval), 0.5)
		if isHere() then
			if state == "Hidden" then
				setState("Roam")
			end
			think(dt)
			local current = record
			if current then
				current:SetAttribute(CreatureConfig.PositionAttribute, position)
			end
		end
	end
end

return CreatureService
