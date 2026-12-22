--!strict
-- Driver zone, client side: the cabin stands still, the world moves.
-- Every frame shifts Workspace.World by SubState.worldToCabin, smoothing the
-- server values (heading, position, depth) so the motion looks continuous.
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
local parts: { BasePart } = {}
local origins: { CFrame } = {}
local targets: { CFrame } = {}
local passable: { boolean } = {}
local dirty = true
local lastKey = ""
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

local function addPart(part: BasePart)
	table.insert(parts, part)
	table.insert(origins, part.CFrame)
	table.insert(targets, part.CFrame)
	table.insert(passable, isPassable(part))
end

-- Remembers every part's unshifted (world) CFrame so moving is one BulkMoveTo.
local function collect()
	table.clear(parts)
	table.clear(origins)
	table.clear(targets)
	table.clear(passable)
	local current = world
	if current == nil then
		return
	end
	for _, descendant in current:GetDescendants() do
		if descendant:IsA("BasePart") then
			addPart(descendant)
		end
	end
	dirty = true
end

local function attachWorld(found: Instance?)
	world = found
	collect()
	if found then
		found.DescendantAdded:Connect(function(descendant)
			if descendant:IsA("BasePart") then
				addPart(descendant)
				dirty = true
			end
		end)
	end
end

-- Passable things (kelp, light shafts) can drift into the cabin; hide them there.
-- Solid things never get in: DriverService stops the hull before them.
local function hideInsideCabin()
	local half = DriverConfig.HullSize / 2
	local centerY = DriverConfig.HullCenterHeight
	local centerZ = DriverConfig.HullCenterBack
	for index, part in parts do
		local size = part.Size
		if passable[index] and size.Magnitude < DriverConfig.HideInsideMaxSize then
			local position = targets[index].Position
			local reach = size.Magnitude / 2
			local inside = math.abs(position.X) < half.X + reach
				and math.abs(position.Y - centerY) < half.Y + reach
				and math.abs(position.Z - centerZ) < half.Z + reach
			part.LocalTransparencyModifier = if inside then 1 else 0
		end
	end
end

local function moveWorld()
	local key = string.format("%.3f|%.3f|%.3f|%.3f", heading, posX, posZ, depth)
	if not dirty and key == lastKey then
		return
	end
	lastKey = key
	dirty = false
	local transform = SubState.worldToCabin(heading, posX, posZ, depth)
	for index, origin in origins do
		targets[index] = transform * origin
	end
	Workspace:BulkMoveTo(parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
	hideInsideCabin()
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

	attachWorld(Workspace:FindFirstChild(DriverConfig.WorldName))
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
