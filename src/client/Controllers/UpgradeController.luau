--!strict
-- The workbench in the airlock: opens the board, asks the server for upgrades.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Shared:WaitForChild("Config"):WaitForChild("Upgrades") :: ModuleScript)
local UpgradePanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("UpgradePanel") :: ModuleScript)

local localPlayer = Players.LocalPlayer
local UpgradeController = {}
local panel: UpgradePanel.Panel? = nil

function UpgradeController.init()
	panel = UpgradePanel.build(localPlayer:FindFirstChildOfClass("PlayerGui"))
end

function UpgradeController.start()
	local view = panel
	if view == nil then
		return
	end
	if view.gui.Parent == nil then
		view.gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end
	local sub = SubState.waitForModel()
	local bench = Workspace:WaitForChild("Workbench", 20)
	local prompt = if bench then bench:WaitForChild("Bench", 10) else nil
	if sub == nil or prompt == nil or not prompt:IsA("ProximityPrompt") then
		warn("[UpgradeController] Workbench not found")
		return
	end

	local function refresh()
		local parts = SubState.parts(sub)
		view.setParts(parts)
		for _, id in UpgradeConfig.Order do
			view.setLevel(id, SubState.upgrade(sub, id), parts)
		end
	end
	sub:GetAttributeChangedSignal(UpgradeConfig.PartsAttribute):Connect(refresh)
	for _, id in UpgradeConfig.Order do
		sub:GetAttributeChangedSignal(UpgradeConfig.Prefix .. id):Connect(refresh)
		view.build[id].Activated:Connect(function()
			Net.get(Net.Names.RequestUpgrade):FireServer(id)
		end)
	end
	refresh()

	local function setOpen(open: boolean)
		view.gui.Enabled = open
		prompt.Enabled = not open
	end
	prompt.Triggered:Connect(function()
		setOpen(true)
	end)
	view.closeButton.Activated:Connect(function()
		setOpen(false)
	end)
	RunService.Heartbeat:Connect(function()
		if view.gui.Enabled and not Crew.isNear(localPlayer, UpgradeConfig.BenchPosition, UpgradeConfig.BenchRange) then
			setOpen(false)
		end
	end)
end

return UpgradeController
