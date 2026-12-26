--!strict
-- The workbench: turns spare parts into upgrades of the boat. What each level does is in
-- Config/Upgrades; the services that use it read the level with SubState.upgrade().
-- The levels and the parts go back to zero in SubStateService.reset().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local UpgradeService = {}

local function onUpgrade(player: Player, requested: unknown)
	if not Crew.isNear(player, UpgradeConfig.BenchPosition, UpgradeConfig.BenchRange + 3) then
		return
	end
	local model = SubStateService.getModel()
	for _, id in UpgradeConfig.Order do
		if id == requested then
			local level = SubState.upgrade(model, id)
			local cost = UpgradeConfig.Cost[level + 1]
			if level < UpgradeConfig.MaxLevel and cost and SubState.parts(model) >= cost then
				SubStateService.addParts(-cost)
				SubStateService.setUpgrade(id, level + 1)
				Net.get(Net.Names.Message):FireAllClients("Upgrade" .. id)
				Net.get(Net.Names.Cue):FireAllClients("Upgrade")
			end
			return
		end
	end
end

function UpgradeService.init() end

function UpgradeService.start()
	-- The board itself opens on the client (UpgradeController).
	local bench = Instance.new("Part")
	bench.Name = "Workbench"
	bench.Anchored = true
	bench.CanCollide = false
	bench.CanQuery = false
	bench.CanTouch = false
	bench.Transparency = 1
	bench.Size = Vector3.one
	bench.Position = UpgradeConfig.BenchPosition
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Bench"
	prompt.ActionText = UpgradeConfig.Texts.Prompt
	prompt.ObjectText = UpgradeConfig.Texts.Bench
	prompt.MaxActivationDistance = UpgradeConfig.BenchRange - 2
	prompt.RequiresLineOfSight = false
	prompt.Parent = bench
	bench.Parent = Workspace

	Net.get(Net.Names.RequestUpgrade).OnServerEvent:Connect(onUpgrade)
end

return UpgradeService
