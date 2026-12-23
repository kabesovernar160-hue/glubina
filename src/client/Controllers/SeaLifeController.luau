--!strict
-- Fish and jellyfish around the boat. They live in world coordinates and are drawn with
-- WorldController.transform(), like the creature. Fish flee from the creature, so the crew
-- can see that it is close before the sonar tells. Numbers: Config/SeaLife.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("Creature") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SeaConfig = require(Config:WaitForChild("SeaLife") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local WorldController = require(script.Parent:WaitForChild("WorldController") :: ModuleScript)

type Fish = { part: BasePart, slot: Vector3, position: Vector3, look: Vector3, pace: number, phase: number }
type Shoal = {
	fish: { Fish },
	center: Vector3,
	direction: Vector3,
	panic: number, -- seconds left
	shown: boolean,
	retryAt: number,
	lookAt: number, -- time of the next check for rocks
	seed: number,
}
type Jelly = {
	parts: { BasePart },
	offsets: { CFrame },
	bell: BasePart,
	bellSize: Vector3,
	position: Vector3,
	phase: number,
	shown: boolean,
	retryAt: number,
}

local SeaLifeController = {}

local HULL_CENTER = Vector3.new(0, DriverConfig.HullCenterHeight, DriverConfig.HullCenterBack)
local HULL_HALF = DriverConfig.HullSize / 2
local CEILING = DriverConfig.Camera.SurfaceY - SeaConfig.SurfaceGap

local random = Random.new()
local shoals: { Shoal } = {}
local jellies: { Jelly } = {}

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.MaxParts = 1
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
	overlap.FilterDescendantsInstances = solids
	castParams.FilterDescendantsInstances = solids
end

-- Moves a point (cabin coordinates) out of the hull box, to the nearest side.
local function outsideHull(cabin: Vector3, gap: number): Vector3
	local offset = cabin - HULL_CENTER
	local room = HULL_HALF + Vector3.one * gap - offset:Abs()
	if room.X <= 0 or room.Y <= 0 or room.Z <= 0 then
		return cabin
	end
	return cabin + Vector3.new(if offset.X < 0 then -room.X else room.X, 0, 0)
end

-- True if a point (cabin coordinates) is so far that its fish are needed ahead again.
local function isLeftBehind(cabin: Vector3): boolean
	local offset = cabin - HULL_CENTER
	local limit = if offset.Z > 0 then SeaConfig.LeaveBehind else SeaConfig.LeaveDistance
	return offset.Magnitude > limit or math.abs(offset.Y) > SeaConfig.LeaveVertical
end

-- A free place ahead of the boat in cabin coordinates, or nil: the caller tries again later.
local function findPlace(): Vector3?
	local bow = HULL_CENTER.Z - HULL_HALF.Z
	local place = Vector3.new(
		random:NextNumber(-SeaConfig.Side, SeaConfig.Side),
		HULL_CENTER.Y + random:NextNumber(-SeaConfig.Below, SeaConfig.Above),
		bow - random:NextNumber(SeaConfig.AheadMin, SeaConfig.AheadMax)
	)
	if #Workspace:GetPartBoundsInRadius(place, SeaConfig.FreeRadius, overlap) > 0 then
		return nil
	end
	-- Not behind a cliff and not inside one: the way from the bow must be open.
	local origin = Vector3.new(0, HULL_CENTER.Y, bow)
	if Workspace:Raycast(origin, place - origin, castParams) then
		return nil
	end
	return place
end

local function setShown(parts: { BasePart }, shown: boolean)
	for _, part in parts do
		part.LocalTransparencyModifier = if shown then 0 else 1
	end
end

local function showShoal(shoal: Shoal, shown: boolean)
	if shoal.shown ~= shown then
		shoal.shown = shown
		for _, fish in shoal.fish do
			fish.part.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end

local function placeShoal(shoal: Shoal, now: number, transform: CFrame)
	if now < shoal.retryAt then
		return
	end
	shoal.retryAt = now + SeaConfig.RetryTime
	local place = findPlace()
	if place == nil then
		return
	end
	local center = transform:PointToObjectSpace(place)
	if center.Y > CEILING then
		return
	end
	shoal.center = center
	-- Mostly across the bow, so the driver sees them from the side.
	local side = if random:NextNumber() < 0.5 then 1 else -1
	shoal.direction = transform:VectorToObjectSpace(Vector3.new(side, 0, random:NextNumber(-0.6, 0.6)).Unit)
	shoal.panic = 0
	for _, fish in shoal.fish do
		fish.position = center + fish.slot * SeaConfig.Spread
		fish.look = shoal.direction
	end
	showShoal(shoal, true)
end

local function steerShoal(shoal: Shoal, dt: number, now: number, transform: CFrame, creature: Vector3?)
	if creature then
		local away = shoal.center - creature
		if away.Magnitude < SeaConfig.ScareDistance then
			shoal.panic = SeaConfig.PanicTime
			local flat = Vector3.new(away.X, away.Y * 0.3, away.Z)
			shoal.direction = if flat.Magnitude > 1 then flat.Unit else shoal.direction
		end
	end
	shoal.panic = math.max(shoal.panic - dt, 0)

	-- Wander, stay level.
	local turn = math.noise(now * 0.15, shoal.seed) * SeaConfig.TurnSpeed * dt * 2
	local direction = CFrame.Angles(0, turn, 0) * shoal.direction
	direction = Vector3.new(direction.X, direction.Y * (1 - math.min(dt, 1)), direction.Z)
	if now >= shoal.lookAt then
		shoal.lookAt = now + SeaConfig.LookInterval
		local hit = Workspace:Raycast(
			transform * shoal.center,
			transform:VectorToWorldSpace(direction) * SeaConfig.LookAhead,
			castParams
		)
		if hit then
			local normal = transform:VectorToObjectSpace(hit.Normal)
			direction = direction - normal * (2 * direction:Dot(normal))
			direction = Vector3.new(direction.X, math.clamp(direction.Y, -0.3, 0.3), direction.Z)
		end
	end
	shoal.direction = if direction.Magnitude > 0.05 then direction.Unit else Vector3.xAxis

	local speed = if shoal.panic > 0 then SeaConfig.PanicSpeed else SeaConfig.Speed
	local center = shoal.center + shoal.direction * speed * dt
	center = Vector3.new(center.X, math.min(center.Y, CEILING), center.Z)
	local cabin = transform * center
	local free = outsideHull(cabin, SeaConfig.HullGap + SeaConfig.Spread.X / 2)
	shoal.center = if free == cabin then center else transform:PointToObjectSpace(free)
end

local function updateShoals(
	dt: number,
	now: number,
	transform: CFrame,
	creature: Vector3?,
	empty: boolean,
	parts: { BasePart },
	targets: { CFrame }
)
	for _, shoal in shoals do
		if shoal.shown and isLeftBehind(transform * shoal.center) then
			showShoal(shoal, false)
		end
		if not shoal.shown then
			if not empty then
				placeShoal(shoal, now, transform)
			end
			if not shoal.shown then
				continue
			end
		end
		steerShoal(shoal, dt, now, transform, creature)

		local spread = SeaConfig.Spread * (if shoal.panic > 0 then SeaConfig.PanicSpread else 1)
		local frame = CFrame.lookAlong(shoal.center, Vector3.new(shoal.direction.X, 0, shoal.direction.Z))
		for _, fish in shoal.fish do
			local drift = Vector3.new(
				math.noise(now * 0.35, fish.phase),
				math.noise(fish.phase, now * 0.3),
				math.noise(now * 0.3, 0, fish.phase)
			)
			local wanted = frame * ((fish.slot + drift * 0.7) * spread)
			local before = fish.position
			local position = before:Lerp(wanted, 1 - math.exp(-fish.pace * dt))
			position = Vector3.new(position.X, math.min(position.Y, CEILING), position.Z)
			local cabin = transform * position
			local free = outsideHull(cabin, 1.5)
			if free ~= cabin then
				position = transform:PointToObjectSpace(free)
				cabin = free
			end
			fish.position = position
			local moved = position - before
			if moved.Magnitude > 0.002 then
				fish.look = fish.look:Lerp(moved.Unit, 1 - math.exp(-6 * dt))
			end
			local look = transform:VectorToWorldSpace(fish.look)
			if look.Magnitude < 0.05 or math.abs(look.Unit.Y) > 0.97 then
				look = transform:VectorToWorldSpace(shoal.direction)
			end
			local beat = SeaConfig.TailSpeed * (if shoal.panic > 0 then 2 else 1)
			table.insert(parts, fish.part)
			table.insert(
				targets,
				CFrame.lookAlong(cabin, look)
					* CFrame.Angles(0, math.sin(now * beat + fish.phase) * SeaConfig.TailAngle, 0)
			)
		end
	end
end

local function updateJellies(
	dt: number,
	now: number,
	transform: CFrame,
	depth: number,
	parts: { BasePart },
	targets: { CFrame }
)
	for _, jelly in jellies do
		local cabin = transform * jelly.position
		if jelly.shown and isLeftBehind(cabin) then
			jelly.shown = false
			setShown(jelly.parts, false)
		end
		if not jelly.shown then
			if now < jelly.retryAt or depth < SeaConfig.JellyMinDepth then
				continue
			end
			jelly.retryAt = now + SeaConfig.RetryTime
			local place = findPlace()
			if place == nil then
				continue
			end
			local position = transform:PointToObjectSpace(place)
			if position.Y > CEILING - SeaConfig.JellyMinDepth then
				continue
			end
			jelly.position = position
			jelly.shown = true
			setShown(jelly.parts, true)
		end

		-- The bell closes and pushes it up, then it sinks a little.
		local pulse = math.sin(now * SeaConfig.JellyPulse + jelly.phase)
		local drift = Vector3.new(math.noise(now * 0.1, jelly.phase), 0, math.noise(jelly.phase, now * 0.1))
		local position = jelly.position + (drift + Vector3.yAxis * pulse) * SeaConfig.JellyRise * dt
		cabin = transform * position
		local free = outsideHull(cabin, 3)
		if free ~= cabin then
			position = transform:PointToObjectSpace(free)
			cabin = free
		end
		jelly.position = position
		local squeeze = 1 - 0.13 * math.cos(now * SeaConfig.JellyPulse + jelly.phase)
		jelly.bell.Size = jelly.bellSize * Vector3.new(squeeze, 2 - squeeze, squeeze)
		local frame = CFrame.new(cabin) * CFrame.Angles(drift.Z * 0.5, jelly.phase, drift.X * 0.5)
		for index, part in jelly.parts do
			table.insert(parts, part)
			table.insert(targets, frame * jelly.offsets[index])
		end
	end
end

local function build(models: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LocalSeaLife"
	local source = models:WaitForChild(SeaConfig.Fish, 10)
	if source and source:IsA("BasePart") then
		for index, kind in SeaConfig.Shoals do
			local shoal: Shoal = {
				fish = {},
				center = Vector3.zero,
				direction = Vector3.xAxis,
				panic = 0,
				shown = false,
				retryAt = 0,
				lookAt = 0,
				seed = index * 31.7,
			}
			for number = 1, SeaConfig.FishPerShoal do
				local part = source:Clone()
				part.Size = source.Size * kind.size * random:NextNumber(0.8, 1.2)
				part.Color = kind.color
				part.LocalTransparencyModifier = 1
				part.Parent = folder
				table.insert(shoal.fish, {
					part = part,
					slot = random:NextUnitVector() * random:NextNumber(0.25, 1),
					position = Vector3.zero,
					look = Vector3.xAxis,
					pace = random:NextNumber(1.6, 3),
					phase = number * 2.4 + index,
				})
			end
			table.insert(shoals, shoal)
		end
	end
	for index = 1, SeaConfig.Jellies do
		local scale = random:NextNumber(SeaConfig.JellySizeMin, SeaConfig.JellySizeMax)
		local parts: { BasePart } = {}
		local offsets: { CFrame } = {}
		local bell: BasePart? = nil
		for _, name in SeaConfig.JellyParts do
			local original = models:FindFirstChild(name)
			if original and original:IsA("BasePart") then
				local part = original:Clone()
				part.Size = original.Size * scale
				if name == SeaConfig.JellyBell then
					part.Color = SeaConfig.JellyColors[(index - 1) % #SeaConfig.JellyColors + 1]
					bell = part
				end
				part.LocalTransparencyModifier = 1
				part.Parent = folder
				table.insert(parts, part)
				table.insert(offsets, CFrame.new(-original.PivotOffset.Position * scale))
			end
		end
		if bell then
			table.insert(jellies, {
				parts = parts,
				offsets = offsets,
				bell = bell,
				bellSize = bell.Size,
				position = Vector3.zero,
				phase = index * 1.9,
				shown = false,
				retryAt = 0,
			})
		end
	end
	folder.Parent = Workspace
end

-- World position of the creature, or nil while it is not in the water.
local function creaturePosition(): Vector3?
	local records = ReplicatedStorage:FindFirstChild(CreatureConfig.FolderName)
	local record = if records then records:FindFirstChild(CreatureConfig.Id) else nil
	if record == nil or record:GetAttribute(CreatureConfig.StateAttribute) == "Hidden" then
		return nil
	end
	local position = record:GetAttribute(CreatureConfig.PositionAttribute)
	return if typeof(position) == "Vector3" then position else nil
end

function SeaLifeController.start()
	local sub = SubState.waitForModel()
	local models = ReplicatedStorage:WaitForChild(SeaConfig.ModelsName, 10)
	if sub == nil or models == nil then
		warn(`[SeaLifeController] {SeaConfig.ModelsName} not found in ReplicatedStorage, the sea stays empty`)
		return
	end
	build(models)
	refreshSolids()
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == DriverConfig.WorldName then
			refreshSolids()
		end
	end)
	Net.get(Net.Names.Cue).OnClientEvent:Connect(function(name: string)
		if name == "Ping" then
			for _, shoal in shoals do
				shoal.panic = math.max(shoal.panic, SeaConfig.PingScare)
			end
		end
	end)

	local parts: { BasePart } = {}
	local targets: { CFrame } = {}
	RunService.RenderStepped:Connect(function(frameTime: number)
		local dt = math.min(frameTime, 0.1)
		local now = os.clock()
		local transform = WorldController.transform()
		local creature = creaturePosition()
		local empty = creature ~= nil
			and (transform * creature - HULL_CENTER).Magnitude < SeaConfig.EmptyDistance + HULL_HALF.Z
		table.clear(parts)
		table.clear(targets)
		updateShoals(dt, now, transform, creature, empty, parts, targets)
		updateJellies(dt, now, transform, SubState.read(sub).depth, parts, targets)
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return SeaLifeController
