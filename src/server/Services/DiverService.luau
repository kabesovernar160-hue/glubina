--!strict
-- Diver role, server side. Going outside is stage 2; for now the explorer scans the
-- creature from the airlock. A finished scan names it on the sonar and tells how to scare it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local CreatureService = require(script.Parent:WaitForChild("CreatureService") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local STEP = 0.2

local DiverService = {}

local post: BasePart? = nil
local scanner: Player? = nil
local progress = 0

local function isKnown(): boolean
	return SubStateService.getModel():GetAttribute(SubState.Attributes.CreatureKnown) == true
end

local function creatureInRange(): boolean
	local distance = CreatureService.distance()
	return distance ~= nil and distance <= DiverConfig.ScanRange
end

local function setProgress(value: number)
	progress = value
	if post then
		post:SetAttribute(DiverConfig.ScanAttribute, value)
	end
end

local function onScan(player: Player)
	if scanner ~= nil or isKnown() or not Crew.canUse(player, DiverConfig.RoleId) then
		return
	end
	if not SubState.isDiving(SubStateService.getModel()) or not creatureInRange() then
		Net.get(Net.Names.Message):FireClient(player, "ScanFail")
		return
	end
	scanner = player
	Net.get(Net.Names.Message):FireAllClients("ScanStart")
end

local function buildPrompt(target: BasePart)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Scan"
	prompt.ActionText = DiverConfig.Texts.Prompt
	prompt.ObjectText = DiverConfig.Texts.Post
	prompt.MaxActivationDistance = DiverConfig.PostRange - 1
	prompt.RequiresLineOfSight = false
	prompt.Parent = target
	prompt.Triggered:Connect(onScan)
	SubStateService.getModel():GetAttributeChangedSignal(SubState.Attributes.CreatureKnown):Connect(function()
		prompt.Enabled = not isKnown()
	end)
end

function DiverService.reset()
	scanner = nil
	setProgress(0)
end

function DiverService.init() end

function DiverService.start()
	local points = SubStateService.getModel():FindFirstChild("Points")
	local found = if points then points:FindFirstChild(DiverConfig.PostName) else nil
	if found == nil or not found:IsA("BasePart") then
		warn(`[DiverService] Point "{DiverConfig.PostName}" not found in Submarine.Points`)
		return
	end
	post = found
	setProgress(0)
	buildPrompt(found)

	while true do
		local dt = task.wait(STEP)
		local current = scanner
		if current then
			if
				current.Parent == nil
				or not creatureInRange()
				or not Crew.isNear(current, found.Position, DiverConfig.PostRange)
			then
				scanner = nil
			else
				setProgress(math.min(progress + dt / DiverConfig.ScanTime, 1))
				if progress >= 1 then
					scanner = nil
					SubStateService.setCreatureKnown(true)
					Net.get(Net.Names.Message):FireAllClients("ScanDone")
				end
			end
		end
	end
end

return DiverService
