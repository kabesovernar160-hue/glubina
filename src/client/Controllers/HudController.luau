--!strict
-- Interface zone, client side: the HUD (depth and zone, battery, hull, role).
-- Reads the submarine attributes through SubState and updates only when they change.
-- The screen is Ui/HudPanel; the role button opens the role select screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local Interface = require(Config:WaitForChild("Interface") :: ModuleScript)
local MechanicConfig = require(Config:WaitForChild("Mechanic") :: ModuleScript)
local SubConfig = require(Config:WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local Texts = require(Config:WaitForChild("Texts") :: ModuleScript)
local HudPanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("HudPanel") :: ModuleScript)
local RoleSelectController = require(script.Parent:WaitForChild("RoleSelectController") :: ModuleScript)

local Attr = SubState.Attributes
local roleNames: { [string]: string } = Texts.Roles :: any
local localPlayer = Players.LocalPlayer

local HudController = {}

function HudController.start()
	-- The Roblox player list lies over the buttons in the top right corner.
	-- Who has which role is on the role select screen.
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

	local model = SubState.waitForModel()
	if model == nil then
		warn(`[HudController] Model "{SubConfig.ModelName}" not found, HUD is hidden`)
		return
	end
	local panel = HudPanel.build(localPlayer:WaitForChild("PlayerGui"))
	panel.roleButton.Activated:Connect(RoleSelectController.toggle)

	local function showRole()
		local role = localPlayer:GetAttribute(Crew.RoleAttribute)
		local info = if type(role) == "string" then Interface.Roles[role] else nil
		if info then
			panel.setRole(roleNames[role], info.icon)
		else
			panel.setRole(Interface.Texts.NoRole, "Seat")
		end
	end
	localPlayer:GetAttributeChangedSignal(Crew.RoleAttribute):Connect(showRole)
	showRole()

	-- Outside the corner belongs to the diver's buttons.
	local function showButton()
		panel.roleButton.Visible = not Crew.isOutside(localPlayer)
	end
	localPlayer:GetAttributeChangedSignal(DiverConfig.OutsideAttribute):Connect(showButton)
	showButton()

	local function showBattery(value: number)
		panel.setBattery(value, SubConfig.BatteryMax, MechanicConfig.LowBattery)
	end
	local function showHull(value: number)
		panel.setHull(value, SubConfig.HullMax, Interface.LowHull)
	end
	local function showZone()
		panel.setZone(SubState.zone(model).name)
	end
	SubState.observe(model, Attr.Meters, panel.setDepth)
	SubState.observe(model, Attr.Battery, showBattery)
	SubState.observe(model, Attr.Hull, showHull)
	model:GetAttributeChangedSignal(Attr.Zone):Connect(showZone)

	local snapshot = SubState.read(model)
	panel.setDepth(snapshot.meters)
	showBattery(snapshot.battery)
	showHull(snapshot.hull)
	showZone()
end

return HudController
