--!strict
-- Driver zone, client side: the cabin stands still, the world moves.
-- Every frame shifts Workspace.World by SubState.worldToCabin, smoothing the
-- server values (heading, position, depth) so the motion looks continuous.
-- Only this client sees the shift; the server keeps World in world coordinates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

local WorldController = {}

local heading = 0
local posX = 0
local posZ = 0
local depth = 0

local world: PVInstance? = nil
local basePivot = CFrame.identity

-- Shortest signed difference between two angles in degrees.
local function angleDelta(from: number, to: number): number
	return (to - from + 180) % 360 - 180
end

local function findWorld(): PVInstance?
	local found = Workspace:FindFirstChild(DriverConfig.WorldName)
	if found and found:IsA("PVInstance") then
		return found
	end
	return nil
end

local function attachWorld(found: PVInstance?)
	world = found
	if found then
		basePivot = found:GetPivot()
	end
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

	attachWorld(findWorld())
	Workspace.ChildAdded:Connect(function(child)
		if world == nil and child.Name == DriverConfig.WorldName then
			attachWorld(findWorld())
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local target = SubState.read(model)
		local alpha = 1 - math.exp(-DriverConfig.Smoothing * dt)
		heading = (heading + angleDelta(heading, target.heading) * alpha) % 360
		posX += (target.posX - posX) * alpha
		posZ += (target.posZ - posZ) * alpha
		depth += (target.depth - depth) * alpha

		local current = world
		if current and current.Parent then
			current:PivotTo(SubState.worldToCabin(heading, posX, posZ, depth) * basePivot)
		end
	end)
end

return WorldController
