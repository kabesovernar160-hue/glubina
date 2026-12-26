--!strict
-- Driver zone, client side: the cabin stands still, the world moves.
-- Every frame shifts Workspace.World by SubState.worldToCabin, smoothing the
-- server values (heading, position, depth) so the motion looks continuous.
-- The parts are welded to one local anchored part, so a shift is one CFrame write:
-- moving 1500 parts one by one costs several times more, phones cannot afford it.
-- Only this client sees the shift; the server keeps World in world coordinates.
-- Also darkens the underwater light with depth (Config/Driver.DepthLight).
-- When the zone changes, the server puts another map into Workspace under the same name.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DescentConfig = require(Shared:WaitForChild("Config"):WaitForChild("Descent") :: ModuleScript)
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

type DepthLight = typeof(DriverConfig.DepthLight[1])

local WorldController = {}

local heading = 0
local posX = 0
local posZ = 0
local depth = 0
local meters = 0 -- what the depth gauge shows
local above = 0 -- studs left to sink before the boat reaches the map

local world: Instance? = nil
local root: Part? = nil
local welded: { [BasePart]: boolean } = {}
-- Only the parts that may have to hide inside the cabin, so the check skips the rocks.
-- Parts that arrived later wait here, to be welded all at once.
local waiting: { BasePart } = {}
local arrivedAt = 0
local watcher: RBXScriptConnection? = nil
local mapCallbacks: { () -> () } = {}

type Hideable = { part: BasePart, origin: Vector3, reach: number, hidden: boolean }
local hideable: { Hideable } = {}
local dirty = true
-- The place the world was last drawn at
local drawnHeading = 0
local drawnX = 0
local drawnZ = 0
local drawnDepth = 0
local drawnAbove = 0
local lastLightDepth = -1
local lastShade = 0
local dayTime = Lighting.ClockTime
local SETTLE = 0.25 -- seconds without new parts: the map is here

-- Shortest signed difference between two angles in degrees.
local function angleDelta(from: number, to: number): number
	return (to - from + 180) % 360 - 180
end

local function isPassable(part: BasePart): boolean
	local current = world
	if current == nil then
		return true
	end
	for _, name in DriverConfig.SolidGroups do
		local group = current:FindFirstChild(name)
		if group and part:IsDescendantOf(group) then
			return false
		end
	end
	return true
end

local function newRoot(): Part
	local part = Instance.new("Part")
	part.Name = "WorldRoot"
	part.Size = Vector3.one
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	return part
end

-- The part comes from the server at its world CFrame; the weld keeps that as the offset.
local function addPart(part: BasePart, to: Part)
	if welded[part] then
		return
	end
	welded[part] = true
	local origin = part.CFrame
	local size = part.Size.Magnitude
	if size < DriverConfig.HideInsideMaxSize and isPassable(part) then
		table.insert(hideable, { part = part, origin = origin.Position, reach = size / 2, hidden = false })
	end
	local weld = Instance.new("Weld")
	weld.Name = "WorldWeld"
	weld.Part0 = to
	weld.Part1 = part
	weld.C0 = origin
	weld.Parent = part
	part.Massless = true
	part.Anchored = false
end

local function attachWorld(found: Instance)
	world = found
	table.clear(welded)
	table.clear(hideable)
	local to = newRoot()
	root = to
	for _, descendant in found:GetDescendants() do
		if descendant:IsA("BasePart") then
			addPart(descendant, to)
		end
	end
	-- Last: with the root already in Workspace every weld would rebuild the whole assembly.
	to.Parent = Workspace
	dirty = true
	arrivedAt = os.clock()
	watcher = found.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			table.insert(waiting, descendant)
			arrivedAt = os.clock()
		end
	end)
	for _, callback in mapCallbacks do
		task.spawn(callback)
	end
end

local function detachWorld()
	world = nil
	if watcher then
		watcher:Disconnect()
		watcher = nil
	end
	if root then
		root:Destroy()
		root = nil
	end
	table.clear(welded)
	table.clear(hideable)
	table.clear(waiting)
end

-- A map can come in pieces. The root leaves Workspace meanwhile, see attachWorld.
local function weldWaiting()
	local to = root
	if #waiting == 0 or to == nil or os.clock() - arrivedAt < SETTLE then
		return
	end
	to.Parent = nil
	for _, part in waiting do
		if part.Parent then
			addPart(part, to)
		end
	end
	table.clear(waiting)
	to.Parent = Workspace
	dirty = true
	for _, callback in mapCallbacks do
		task.spawn(callback)
	end
end

local function currentTransform(): CFrame
	return CFrame.new(0, -above, 0) * SubState.worldToCabin(heading, posX, posZ, depth)
end

-- Passable things (kelp, light shafts) can drift into the cabin; hide them there.
-- Solid things never get in: DriverService stops the hull before them.
local function hideInsideCabin(transform: CFrame)
	local half = DriverConfig.HullSize / 2
	local centerY = DriverConfig.HullCenterHeight
	local centerZ = DriverConfig.HullCenterBack
	for _, item in hideable do
		local position = transform * item.origin
		local reach = item.reach
		local inside = math.abs(position.X) < half.X + reach
			and math.abs(position.Y - centerY) < half.Y + reach
			and math.abs(position.Z - centerZ) < half.Z + reach
		if inside ~= item.hidden then
			item.hidden = inside
			item.part.LocalTransparencyModifier = if inside then 1 else 0
		end
	end
end

local function moveWorld()
	local still = math.abs(heading - drawnHeading) < DriverConfig.MinShift
		and math.abs(posX - drawnX) < DriverConfig.MinShift
		and math.abs(posZ - drawnZ) < DriverConfig.MinShift
		and math.abs(depth - drawnDepth) < DriverConfig.MinShift
		and math.abs(above - drawnAbove) < DriverConfig.MinShift
	if still and not dirty then
		return
	end
	drawnHeading, drawnX, drawnZ, drawnDepth, drawnAbove = heading, posX, posZ, depth, above
	dirty = false
	local transform = currentTransform()
	if root then
		root.CFrame = transform
	end
	hideInsideCabin(transform)
end

local function blendLight(current: number): DepthLight
	local stops = DriverConfig.DepthLight
	if current <= stops[1].depth then
		return stops[1]
	end
	for index = 2, #stops do
		local upper = stops[index]
		if current <= upper.depth then
			local lower = stops[index - 1]
			local t = (current - lower.depth) / (upper.depth - lower.depth)
			return {
				depth = current,
				brightness = lower.brightness + (upper.brightness - lower.brightness) * t,
				ambient = lower.ambient:Lerp(upper.ambient, t),
				outdoor = lower.outdoor:Lerp(upper.outdoor, t),
				density = lower.density + (upper.density - lower.density) * t,
				color = lower.color:Lerp(upper.color, t),
				decay = lower.decay:Lerp(upper.decay, t),
			}
		end
	end
	return stops[#stops]
end

-- The hour of the sky: shade 1 is the dark shaft, 0 is the light of the zone.
local function hourFor(shade: number): number
	local share = DescentConfig.DawnShare
	if shade > share then
		return DescentConfig.Dawn + (DescentConfig.Night - DescentConfig.Dawn) * (shade - share) / (1 - share)
	end
	return dayTime + (DescentConfig.Dawn - dayTime) * shade / share
end

local function updateLight()
	local shade = math.clamp(above / DescentConfig.LightFrom, 0, 1)
	local at = meters + (math.max(DescentConfig.LightDepth, meters) - meters) * shade
	if math.abs(at - lastLightDepth) < 0.1 and shade == lastShade then
		return
	end
	lastLightDepth, lastShade = at, shade
	Lighting.ClockTime = hourFor(shade)
	local light = blendLight(at)
	Lighting.Brightness = light.brightness
	Lighting.Ambient = light.ambient
	Lighting.OutdoorAmbient = light.outdoor
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		atmosphere.Density = light.density
		atmosphere.Color = light.color
		atmosphere.Decay = light.decay
	end
end

-- World to cabin for this frame, smoothed like the world itself. Things drawn by other
-- controllers (creatures, sonar) use it so they do not slide against the rocks.
function WorldController.transform(): CFrame
	return currentTransform()
end

-- What the depth gauge shows, smoothed.
function WorldController.meters(): number
	return meters
end

-- True when the map is in Workspace with all its parts and moves with the boat.
function WorldController.isMapReady(): boolean
	return world ~= nil and #waiting == 0 and os.clock() - arrivedAt >= SETTLE
end

-- Calls back every time the map appears or gets more parts: raycast filters need it.
function WorldController.onMap(callback: () -> ())
	table.insert(mapCallbacks, callback)
end

function WorldController.init() end

function WorldController.start()
	local model = SubState.waitForModel()
	if model == nil then
		warn("[WorldController] Submarine model not found")
		return
	end

	local snapshot = SubState.read(model)
	heading, posX, posZ, depth = snapshot.heading, snapshot.posX, snapshot.posZ, snapshot.depth
	meters = snapshot.meters

	local found = Workspace:FindFirstChild(DriverConfig.WorldName)
	if found then
		attachWorld(found)
	end
	Workspace.ChildAdded:Connect(function(child)
		if world == nil and child.Name == DriverConfig.WorldName then
			attachWorld(child)
		end
	end)

	Workspace.ChildRemoved:Connect(function(child)
		if child == world then
			detachWorld()
		end
	end)

	local zone = snapshot.zone
	RunService.RenderStepped:Connect(function(dt: number)
		local target = SubState.read(model)
		local alpha = 1 - math.exp(-DriverConfig.Smoothing * dt)
		meters += (target.meters - meters) * alpha
		above = SubState.heightAboveMap(model)
		if target.zone ~= zone then
			-- Another map: the old place means nothing in it.
			zone = target.zone
			alpha = 1
		end
		heading = (heading + angleDelta(heading, target.heading) * alpha) % 360
		posX += (target.posX - posX) * alpha
		posZ += (target.posZ - posZ) * alpha
		depth += (target.depth - depth) * alpha

		weldWaiting()
		if world and world.Parent then
			moveWorld()
		end
		updateLight()
	end)
end

return WorldController
