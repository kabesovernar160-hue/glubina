--!strict
-- Diver role, server side: the scan of the creature and going outside in a suit.
-- The diver's own client moves the character (Controllers/DiverController); the server decides
-- who may go out, counts air, checks the line and brings the diver back. Numbers: Config/Diver.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local FindsConfig = require(Config:WaitForChild("Finds") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UpgradeConfig = require(Config:WaitForChild("Upgrades") :: ModuleScript)
local CreatureService = require(script.Parent:WaitForChild("CreatureService") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local STEP = 0.2

type Suit = {
	air: number,
	carried: number,
	outside: boolean,
	side: number,
	gear: { Instance }, -- everything put on the character for the trip
	lowTold: boolean,
	dangerTold: boolean,
	nextSignal: number, -- os.clock() when the next quick signal is allowed
}

local DiverService = {}

local suits: { [Player]: Suit } = {}
local anchors: { Attachment } = {} -- one for each hatch: the line starts here
local models: Instance? = nil
local nextTow = 0

local post: BasePart? = nil
local scanner: Player? = nil
local progress = 0

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Include

local function tell(player: Player, key: string)
	Net.get(Net.Names.Message):FireClient(player, key)
end

local function tellAll(key: string, name: string?)
	Net.get(Net.Names.Message):FireAllClients(key, name)
end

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
	overlapParams.FilterDescendantsInstances = solids
end

-- Suits ------------------------------------------------------------------------

local function suitOf(player: Player): Suit
	local found = suits[player]
	if found then
		return found
	end
	local created: Suit = {
		air = DiverConfig.AirMax,
		carried = 0,
		outside = false,
		side = 1,
		gear = {},
		lowTold = false,
		dangerTold = false,
		nextSignal = 0,
	}
	suits[player] = created
	return created
end

local function setAir(player: Player, suit: Suit, value: number)
	suit.air = math.clamp(value, 0, DiverConfig.AirMax)
	player:SetAttribute(DiverConfig.AirAttribute, suit.air)
end

local function setCarried(player: Player, suit: Suit, value: number)
	suit.carried = value
	player:SetAttribute(DiverConfig.CarriedAttribute, value)
end

local function countOutside(): number
	local count = 0
	for _, suit in suits do
		if suit.outside then
			count += 1
		end
	end
	return count
end

-- Gear on the character ----------------------------------------------------------

local function wear(suit: Suit, name: string, limb: Instance?, scale: number): BasePart?
	local source = if models then models:FindFirstChild(name) else nil
	if source == nil or not source:IsA("BasePart") or limb == nil or not limb:IsA("BasePart") then
		return nil
	end
	local part = source:Clone()
	local pivot = source.PivotOffset.Position * scale
	part.Size = source.Size * scale
	part.PivotOffset = CFrame.new(pivot)
	part.Anchored = false
	part.Massless = true
	part.CFrame = limb.CFrame * CFrame.new(-pivot)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = part
	weld.Parent = part
	part.Parent = limb.Parent
	table.insert(suit.gear, part)
	return part
end

local function dress(suit: Suit, character: Model, root: BasePart)
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local helmet = wear(suit, "Helmet", head, head.Size.Y / DiverConfig.HelmetHead)
		if helmet then
			local glow = Instance.new("PointLight")
			glow.Range = 16
			glow.Brightness = 1.2
			glow.Color = Color3.fromRGB(255, 226, 176)
			glow.Parent = helmet
		end
	end
	local chest = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local tanks = wear(suit, "Tanks", chest, 1)

	-- The client steers these two; here they only hold the diver still until it does.
	local center = Instance.new("Attachment")
	center.Name = "DiverCenter"
	center.Parent = root
	local drive = Instance.new("LinearVelocity")
	drive.Name = "DiverDrive"
	drive.Attachment0 = center
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.MaxForce = math.huge
	drive.VectorVelocity = Vector3.zero
	drive.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Name = "DiverTurn"
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = center
	turn.MaxTorque = math.huge
	turn.Responsiveness = DiverConfig.TurnResponse
	turn.CFrame = root.CFrame.Rotation
	turn.Parent = root

	local ring = Instance.new("Attachment")
	ring.Name = "LineRing"
	ring.Position = Vector3.new(0, -0.4, 1.2)
	ring.Parent = tanks or root
	local line = Instance.new("Beam")
	line.Name = "DiverLine"
	line.Attachment0 = anchors[suit.side]
	line.Attachment1 = ring
	line.Width0 = DiverConfig.LineWidth
	line.Width1 = DiverConfig.LineWidth
	line.CurveSize0 = 5
	line.CurveSize1 = 0
	line.Segments = 14
	line.FaceCamera = true
	line.Color = ColorSequence.new(DiverConfig.LineColor)
	line.LightInfluence = 1
	line.Transparency = NumberSequence.new(0)
	line.Parent = root
	for _, item in { center, drive, turn, ring, line } :: { Instance } do
		table.insert(suit.gear, item)
	end
end

local function undress(suit: Suit)
	for _, item in suit.gear do
		item:Destroy()
	end
	table.clear(suit.gear)
end

-- Out and in ----------------------------------------------------------------------

-- The first hatch with open water in front of it, or nil.
local function freeHatch(): number?
	local snapshot = SubStateService.getSnapshot()
	for index, hatch in DiverConfig.Hatches do
		local place = SubState.cabinToWorld(snapshot, hatch.position + hatch.out * DiverConfig.Clear)
		if #Workspace:GetPartBoundsInRadius(place, DiverConfig.ClearRadius, overlapParams) == 0 then
			return index
		end
	end
	return nil
end

-- Why this player cannot go out now: a key of Config/Mission.Texts.Messages, or nil.
local function refusal(suit: Suit): string?
	local model = SubStateService.getModel()
	if not SubState.isDiving(model) then
		return "ExitEarly"
	elseif SubState.phase(model) == "Descent" then
		return "ExitDescent"
	elseif math.abs(SubStateService.getSnapshot().speed) > DiverConfig.MaxExitSpeed then
		return "ExitSpeed"
	elseif SubState.isFlooded(model, DiverConfig.AirlockRoom) then
		return "ExitFlooded"
	elseif countOutside() >= DiverConfig.MaxDivers then
		return "ExitBusy"
	elseif suit.air < DiverConfig.AirLow then
		return "ExitAir"
	end
	return nil
end

local function goOut(player: Player)
	local suit = suitOf(player)
	local humanoid = Crew.humanoid(player)
	if suit.outside or humanoid == nil or humanoid.Health <= 0 then
		return
	end
	local reason = refusal(suit)
	local side = freeHatch()
	if reason or side == nil then
		tell(player, reason or "ExitBlocked")
		return
	end
	suit.outside = true
	suit.side = side
	suit.lowTold, suit.dangerTold = false, false
	setCarried(player, suit, 0)
	player:SetAttribute(DiverConfig.SideAttribute, side)
	player:SetAttribute(DiverConfig.OutsideAttribute, true)
	tellAll("DiverOut", player.DisplayName)
	Net.get(Net.Names.Cue):FireAllClients("Airlock")

	-- The client goes dark meanwhile.
	task.wait(DiverConfig.Fade)
	local character = player.Character
	local root = Crew.root(player)
	if not suit.outside or suits[player] ~= suit or character == nil or root == nil then
		return
	end
	humanoid.Sit = false
	humanoid.JumpHeight = 0 -- also hides the jump button on phones
	humanoid.PlatformStand = true
	local hatch = DiverConfig.Hatches[side]
	character:PivotTo(CFrame.lookAlong(hatch.position + hatch.out * DiverConfig.Clear, hatch.out))
	dress(suit, character, root)
end

-- Puts the diver back into the airlock. Parts in the hands go to the workbench unless lost.
local function bringIn(player: Player, suit: Suit, keepParts: boolean)
	if not suit.outside then
		return
	end
	suit.outside = false
	local parts = suit.carried
	setCarried(player, suit, 0)
	player:SetAttribute(DiverConfig.OutsideAttribute, false)
	undress(suit)
	local character = player.Character
	local humanoid = Crew.humanoid(player)
	if character and humanoid then
		humanoid.PlatformStand = false
		humanoid.JumpHeight = StarterPlayer.CharacterJumpHeight
		character:PivotTo(CFrame.new(DiverConfig.InsidePosition))
	end
	if keepParts and parts > 0 then
		SubStateService.addParts(parts)
		tellAll("DiverParts", tostring(parts))
	end
end

local function hatchDistance(player: Player, suit: Suit): number
	local root = Crew.root(player)
	return if root then (root.Position - DiverConfig.Hatches[suit.side].position).Magnitude else 0
end

local function onEnter(player: Player)
	local suit = suitOf(player)
	if suit.outside and hatchDistance(player, suit) <= DiverConfig.HatchRange + 6 then
		Net.get(Net.Names.Cue):FireAllClients("Airlock")
		if suit.carried == 0 then
			tellAll("DiverIn", player.DisplayName)
		end
		bringIn(player, suit, true)
	end
end

local function onSignal(player: Player, name: unknown)
	local suit = suitOf(player)
	if not suit.outside or os.clock() < suit.nextSignal then
		return
	end
	for _, known in DiverConfig.Signals do
		if known == name then
			suit.nextSignal = os.clock() + DiverConfig.SignalPause
			tellAll("DiverSignal" .. known, player.DisplayName)
		end
	end
end

local function blackout(player: Player, suit: Suit)
	SubStateService.addAir(-DiverConfig.BlackoutBoatAir)
	tellAll("DiverBlackout", player.DisplayName)
	bringIn(player, suit, false)
end

-- True while someone swims outside.
function DiverService.isAnyoneOutside(): boolean
	return countOutside() > 0
end

-- For FindService ------------------------------------------------------------------

-- World position of a diver outside, or nil.
function DiverService.worldPosition(player: Player): Vector3?
	local suit = suits[player]
	local root = Crew.root(player)
	if suit and suit.outside and root then
		return SubState.cabinToWorld(SubStateService.getSnapshot(), root.Position)
	end
	return nil
end

function DiverService.giveAir(player: Player, amount: number)
	local suit = suitOf(player)
	setAir(player, suit, suit.air + amount)
	suit.lowTold = suit.air <= DiverConfig.AirLow
	suit.dangerTold = suit.air <= DiverConfig.AirDanger
end

-- Puts parts into the diver's hands. False if they are full.
function DiverService.carry(player: Player, amount: number): boolean
	local suit = suitOf(player)
	if suit.carried >= FindsConfig.CarryMax then
		return false
	end
	setCarried(player, suit, math.min(suit.carried + amount, FindsConfig.CarryMax))
	return true
end

-- Every step -----------------------------------------------------------------------

local function updateOutside(player: Player, suit: Suit, dt: number)
	local model = SubStateService.getModel()
	if not SubState.isDiving(model) then
		return
	end
	local level = SubState.upgrade(model, "Oxygen") + 1
	local use = DiverConfig.AirMax / DiverConfig.AirTime / UpgradeConfig.SuitAir[level]
	if player:GetAttribute(Crew.RoleAttribute) == DiverConfig.RoleId then
		use *= DiverConfig.RoleAirFactor
	end
	setAir(player, suit, suit.air - use * dt)
	if suit.air <= 0 then
		blackout(player, suit)
		return
	elseif suit.air <= DiverConfig.AirDanger and not suit.dangerTold then
		suit.dangerTold = true
		tellAll("DiverDanger")
	elseif suit.air <= DiverConfig.AirLow and not suit.lowTold then
		suit.lowTold = true
		tellAll("DiverLowAir")
	end

	local line = DiverConfig.Line * UpgradeConfig.LineLength[level]
	if hatchDistance(player, suit) > line + DiverConfig.LineSlack then
		-- The line cannot be this long: lag or a cheat.
		bringIn(player, suit, true)
		return
	end
	local speed = math.abs(SubStateService.getSnapshot().speed)
	if speed > DiverConfig.TowSpeed and os.clock() >= nextTow then
		nextTow = os.clock() + DiverConfig.WarnRepeat
		tellAll("DiverTow")
	end
end

local function updateInside(player: Player, suit: Suit, dt: number)
	if suit.air >= DiverConfig.AirMax then
		return
	end
	local before = suit.air
	setAir(player, suit, suit.air + DiverConfig.AirRefill * dt)
	if SubState.isDiving(SubStateService.getModel()) then
		SubStateService.addAir(-(suit.air - before) * DiverConfig.RefillBoatAir)
	end
end

-- Scan ------------------------------------------------------------------------------

local function isKnown(): boolean
	return SubStateService.getModel():GetAttribute(SubState.Attributes.CreatureKnown) == true
end

local function creatureInRange(): boolean
	local distance = CreatureService.distance()
	return distance ~= nil and distance <= DiverConfig.ScanRange
end

-- A diver close to the creature scans it without the post.
local function scansOutside(): boolean
	local creature = CreatureService.position()
	if creature == nil then
		return false
	end
	for player in suits do
		local position = DiverService.worldPosition(player)
		if position and (position - creature).Magnitude <= DiverConfig.OutsideScanRange then
			return true
		end
	end
	return false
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
		tell(player, "ScanFail")
		return
	end
	scanner = player
	tellAll("ScanStart")
end

local function updateScan(dt: number)
	local current = scanner
	if
		current
		and (
			current.Parent == nil
			or post == nil
			or not creatureInRange()
			or not Crew.isNear(current, post.Position, DiverConfig.PostRange)
		)
	then
		scanner = nil
	end
	if isKnown() or not SubState.isDiving(SubStateService.getModel()) then
		return
	end
	if scanner or scansOutside() then
		setProgress(math.min(progress + dt / DiverConfig.ScanTime, 1))
		if progress >= 1 then
			scanner = nil
			SubStateService.setCreatureKnown(true)
			tellAll("ScanDone")
		end
	end
end

-- Setup -----------------------------------------------------------------------------

local function buildPrompts(points: Instance)
	local target = post
	if target then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Scan"
		prompt.ActionText = DiverConfig.Texts.Prompt
		prompt.ObjectText = DiverConfig.Texts.Post
		prompt.MaxActivationDistance = DiverConfig.PostRange - 3
		prompt.RequiresLineOfSight = false
		prompt.Parent = target
		prompt.Triggered:Connect(onScan)
		SubStateService.getModel():GetAttributeChangedSignal(SubState.Attributes.CreatureKnown):Connect(function()
			prompt.Enabled = not isKnown()
		end)
	end

	local airlock = points:FindFirstChild(DiverConfig.AirlockName)
	if airlock and airlock:IsA("BasePart") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Exit"
		prompt.ActionText = DiverConfig.Texts.ExitPrompt
		prompt.ObjectText = DiverConfig.Texts.Airlock
		prompt.HoldDuration = DiverConfig.ExitTime
		prompt.MaxActivationDistance = DiverConfig.AirlockRange
		prompt.RequiresLineOfSight = false
		prompt.Parent = airlock
		prompt.Triggered:Connect(function(player: Player)
			if Crew.isNear(player, airlock.Position, DiverConfig.AirlockRange + 3) then
				goOut(player)
			end
		end)
	else
		warn(`[DiverService] Point "{DiverConfig.AirlockName}" not found in Submarine.Points, nobody can go outside`)
	end
end

local function buildAnchors()
	local part = Instance.new("Part")
	part.Name = "DiverAnchors"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	for index, hatch in DiverConfig.Hatches do
		local anchor = Instance.new("Attachment")
		anchor.Name = "Hatch" .. index
		-- A beam leaves the attachment along its X axis.
		anchor.CFrame = CFrame.fromMatrix(hatch.position + Vector3.yAxis * -2.2, hatch.out, Vector3.yAxis)
		anchor.Parent = part
		anchors[index] = anchor
	end
	part.Parent = Workspace
end

local function watchPlayer(player: Player)
	setAir(player, suitOf(player), DiverConfig.AirMax)
	player.CharacterRemoving:Connect(function()
		local suit = suits[player]
		if suit and suit.outside then
			suit.outside = false
			table.clear(suit.gear)
			setCarried(player, suit, 0)
			player:SetAttribute(DiverConfig.OutsideAttribute, false)
		end
	end)
end

function DiverService.reset()
	scanner = nil
	setProgress(0)
	for player, suit in suits do
		bringIn(player, suit, false)
		setAir(player, suit, DiverConfig.AirMax)
	end
end

function DiverService.init() end

function DiverService.start()
	local points = SubStateService.getModel():FindFirstChild("Points")
	if points == nil then
		warn("[DiverService] Submarine.Points not found")
		return
	end
	local found = points:FindFirstChild(DiverConfig.PostName)
	if found and found:IsA("BasePart") then
		post = found
	else
		warn(`[DiverService] Point "{DiverConfig.PostName}" not found in Submarine.Points`)
	end
	models = ReplicatedStorage:FindFirstChild(DiverConfig.ModelsName)
	if models == nil then
		warn(`[DiverService] {DiverConfig.ModelsName} not found in ReplicatedStorage, divers go out without a suit`)
	end
	setProgress(0)
	buildAnchors()
	buildPrompts(points)
	refreshSolids()
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == DriverConfig.WorldName then
			refreshSolids()
		end
	end)

	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		suits[player] = nil
	end)
	Net.get(Net.Names.RequestEnter).OnServerEvent:Connect(onEnter)
	Net.get(Net.Names.RequestSignal).OnServerEvent:Connect(onSignal)
	CreatureService.onDiverHit(function(player: Player)
		local suit = suits[player]
		if suit and suit.outside then
			setCarried(player, suit, math.max(suit.carried - 1, 0))
			setAir(player, suit, suit.air - DiverConfig.HitAir)
			tellAll("DiverHit")
			Net.get(Net.Names.Cue):FireClient(player, "Hit")
		end
	end)

	while true do
		local dt = task.wait(STEP)
		for player, suit in suits do
			if suit.outside then
				updateOutside(player, suit, dt)
			else
				updateInside(player, suit, dt)
			end
		end
		updateScan(dt)
	end
end

return DiverService
