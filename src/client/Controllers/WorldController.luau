--!strict
-- Driver zone, client side: the cabin stands still, the world moves.
-- Every frame shifts Workspace.World by SubState.worldToCabin, smoothing the
-- server values (heading, position, depth) so the motion looks continuous.
-- The parts are welded to one local anchored part, so a shift is one CFrame write:
-- moving 1500 parts one by one costs several times more, phones cannot afford it.
-- Only this client sees the shift; the server keeps World in world coordinates.
-- Also darkens the underwater light with depth (Config/Driver.DepthLight).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

type DepthLight = typeof(DriverConfig.DepthLight[1])

local WorldController = {}

local heading = 0
local posX = 0
local posZ = 0
local depth = 0

local world: Instance? = nil
local root: Part? = nil
local welded: { [BasePart]: boolean } = {}
-- Only the parts that may have to hide inside the cabin, so the check skips the rocks.
type Hideable = { part: BasePart, origin: Vector3, reach: number, hidden: boolean }
local hideable: { Hideable } = {}
local dirty = true
-- The place the world was last drawn at
local drawnHeading = 0
local drawnX = 0
local drawnZ = 0
local drawnDepth = 0
local lastLightDepth = -1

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
	found.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") and world == found then
			addPart(descendant, to)
			dirty = true
		end
	end)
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
	if still and not dirty then
		return
	end
	drawnHeading, drawnX, drawnZ, drawnDepth = heading, posX, posZ, depth
	dirty = false
	local transform = SubState.worldToCabin(heading, posX, posZ, depth)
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

local function updateLight()
	if math.abs(depth - lastLightDepth) < 0.1 then
		return
	end
	lastLightDepth = depth
	local light = blendLight(depth)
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
	return SubState.worldToCabin(heading, posX, posZ, depth)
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

	local found = Workspace:FindFirstChild(DriverConfig.WorldName)
	if found then
		attachWorld(found)
	end
	Workspace.ChildAdded:Connect(function(child)
		if world == nil and child.Name == DriverConfig.WorldName then
			attachWorld(child)
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local target = SubState.read(model)
		local alpha = 1 - math.exp(-DriverConfig.Smoothing * dt)
		heading = (heading + angleDelta(heading, target.heading) * alpha) % 360
		posX += (target.posX - posX) * alpha
		posZ += (target.posZ - posZ) * alpha
		depth += (target.depth - depth) * alpha

		if world and world.Parent then
			moveWorld()
		end
		updateLight()
	end)
end

return WorldController
