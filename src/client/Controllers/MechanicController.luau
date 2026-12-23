--!strict
-- Mechanic role, client side: the power board, and what everybody sees of the boat's health:
-- water in the rooms, jets from leaks, alarm lamps, dim light, battery bars, power levers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local MechanicConfig = require(Config:WaitForChild("Mechanic") :: ModuleScript)
local MoodConfig = require(Config:WaitForChild("Mood") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local SubConfig = require(Config:WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local PowerPanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("PowerPanel") :: ModuleScript)

local Attr = SubState.Attributes
local localPlayer = Players.LocalPlayer

local MechanicController = {}

local panel: PowerPanel.Panel? = nil
local post: BasePart? = nil

local function readUnits(sub: Model): { [string]: number }
	local power = SubState.read(sub).power :: { [string]: number }
	local units: { [string]: number } = {}
	for _, name in MechanicConfig.Order do
		units[name] = math.floor(power[name] * MechanicConfig.TotalUnits + 0.5)
	end
	return units
end

-- Power board ------------------------------------------------------------------

local function setOpen(open: boolean)
	if panel then
		panel.gui.Enabled = open
	end
end

local function change(sub: Model, name: string, delta: number)
	local units = readUnits(sub)
	local total = 0
	for _, value in units do
		total += value
	end
	local value = units[name] + delta
	if value < 0 or value > MechanicConfig.MaxUnits or total + delta > MechanicConfig.TotalUnits then
		return
	end
	units[name] = value
	Net.get(Net.Names.RequestPowerSplit):FireServer(units)
end

local function watchBoard(view: PowerPanel.Panel, sub: Model)
	local function refresh()
		local snapshot = SubState.read(sub)
		view.setUnits(readUnits(sub))
		view.setReadouts(snapshot.battery, snapshot.air)
	end
	for _, name in { Attr.PowerEngine, Attr.PowerLights, Attr.PowerSonar, Attr.PowerOxygen, Attr.Battery, Attr.Air } do
		sub:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()

	for _, name in MechanicConfig.Order do
		view.plus[name].Activated:Connect(function()
			change(sub, name, 1)
		end)
		view.minus[name].Activated:Connect(function()
			change(sub, name, -1)
		end)
	end
	view.closeButton.Activated:Connect(function()
		setOpen(false)
	end)

	local points = sub:WaitForChild("Points")
	local found = points:WaitForChild(MechanicConfig.PostName, 10)
	if found and found:IsA("BasePart") then
		post = found
		local prompt = found:WaitForChild("Board", 10)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function()
				if Crew.canUse(localPlayer, MechanicConfig.RoleId) then
					setOpen(true)
				end
			end)
			view.gui:GetPropertyChangedSignal("Enabled"):Connect(function()
				prompt.Enabled = not view.gui.Enabled
			end)
		end
	end
end

-- Leaks ------------------------------------------------------------------------

local function buildJet(point: BasePart): (ParticleEmitter, ParticleEmitter)
	-- The point is in the wall; the jet shoots toward the middle of the cabin.
	local attachment = Instance.new("Attachment")
	attachment.Name = "Jet"
	local inward = Vector3.new(-math.sign(point.Position.X), 0.15, 0).Unit
	attachment.Parent = point -- first: WorldCFrame counts from the parent
	attachment.WorldCFrame = CFrame.lookAlong(point.Position + inward * 0.6, inward)

	local jet = Instance.new("ParticleEmitter")
	jet.Name = "Water"
	jet.Texture = "rbxasset://textures/particles/smoke_main.dds"
	jet.EmissionDirection = Enum.NormalId.Front
	jet.Color = ColorSequence.new(Color3.fromRGB(190, 226, 232))
	jet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1.3) })
	jet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	jet.Lifetime = NumberRange.new(0.45, 0.7)
	jet.Speed = NumberRange.new(13, 17)
	jet.SpreadAngle = Vector2.new(7, 7)
	jet.Acceleration = Vector3.new(0, -26, 0)
	jet.Rate = 70
	jet.Enabled = false
	jet.Parent = attachment

	local mist = jet:Clone()
	mist.Name = "Mist"
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 3.4) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 1) })
	mist.Speed = NumberRange.new(3, 6)
	mist.SpreadAngle = Vector2.new(35, 35)
	mist.Acceleration = Vector3.zero
	mist.Lifetime = NumberRange.new(1, 1.6)
	mist.Rate = 12
	mist.Parent = attachment
	return jet, mist
end

local function watchLeaks(sub: Model)
	for _, point in SubState.leakPoints(sub) do
		local jet, mist = buildJet(point)
		local function refresh()
			local open = point:GetAttribute(SubState.LeakAttribute) == true
			jet.Enabled = open
			mist.Enabled = open
		end
		point:GetAttributeChangedSignal(SubState.LeakAttribute):Connect(refresh)
		refresh()

		-- The mechanic closes leaks faster.
		task.spawn(function()
			local prompt = point:WaitForChild("Repair", 10)
			if prompt and prompt:IsA("ProximityPrompt") then
				local function refreshTime()
					local fast = localPlayer:GetAttribute(Crew.RoleAttribute) == MechanicConfig.RoleId
					prompt.HoldDuration = if fast then MechanicConfig.RepairTimeMechanic else MechanicConfig.RepairTime
				end
				localPlayer:GetAttributeChangedSignal(Crew.RoleAttribute):Connect(refreshTime)
				refreshTime()
			end
		end)
	end
end

-- Water ------------------------------------------------------------------------

local function buildWater(sub: Model): { [string]: BasePart }
	local folder = Instance.new("Folder")
	folder.Name = "CabinWater"
	local rooms = sub:WaitForChild("Compartments")
	local parts: { [string]: BasePart } = {}
	for _, room in SubConfig.Rooms do
		local box = rooms:FindFirstChild(room)
		if box and box:IsA("BasePart") then
			local part = Instance.new("Part")
			part.Name = room
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			part.Color = MechanicConfig.WaterColor
			part.Transparency = 1
			part.Reflectance = 0.12
			part.Size = Vector3.new(box.Size.X - 0.4, 0.1, box.Size.Z - 0.1)
			part.CFrame = CFrame.new(box.Position.X, MechanicConfig.WaterFloor, box.Position.Z)
			part.Parent = folder
			parts[room] = part
		end
	end
	folder.Parent = Workspace
	return parts
end

local function updateWater(sub: Model, parts: { [string]: BasePart }, shown: { [string]: number }, dt: number)
	for room, part in parts do
		local level = shown[room] or 0
		level += (SubState.water(sub, room) - level) * math.min(dt * 2, 1)
		shown[room] = level
		if level < 0.01 then
			part.Transparency = 1
		else
			part.Transparency = 0.28
			local wave = math.sin(os.clock() * 1.7 + part.Position.Z) * 0.04
			part.CFrame = CFrame.new(
				part.Position.X,
				MechanicConfig.WaterFloor + level * MechanicConfig.WaterHeight + wave,
				part.Position.Z
			) * CFrame.Angles(0, 0, math.sin(os.clock() * 0.9) * 0.006)
		end
	end
end

-- Lamps ------------------------------------------------------------------------

type Lamp = { part: BasePart, light: Light?, room: string, brightness: number, color: Color3, alarm: boolean }

local function collectLamps(sub: Model): { Lamp }
	local lamps: { Lamp } = {}
	local folder = sub:WaitForChild("Lights")
	for _, part in folder:GetChildren() do
		local room = part:GetAttribute("Room")
		if part:IsA("BasePart") and type(room) == "string" then
			local light = part:FindFirstChildWhichIsA("Light")
			table.insert(lamps, {
				part = part,
				light = light,
				room = room,
				brightness = if light then light.Brightness else 0,
				color = part.Color,
				alarm = part.Name == "AlarmLamp",
			})
		end
	end
	return lamps
end

local blinkUntil = 0 -- lamps blink after a hit

local function updateLamps(sub: Model, lamps: { Lamp }, battery: number)
	local alarms: { [string]: boolean } = {}
	for _, point in SubState.leakPoints(sub) do
		local room = point:GetAttribute("Room")
		if type(room) == "string" and point:GetAttribute(SubState.LeakAttribute) == true then
			alarms[room] = true
		end
	end
	local now = os.clock()
	-- The light sags and flickers as the battery runs out.
	local supply = math.clamp(battery / MechanicConfig.LowBattery, 0.12, 1)
	if supply < 1 and math.noise(now * 7) > 0.25 then
		supply *= 0.45
	end
	if now < blinkUntil and math.noise(now * 16) > -0.1 then
		supply *= 0.12
	end
	for _, lamp in lamps do
		local light = lamp.light
		if lamp.alarm then
			local on = alarms[lamp.room] == true
			local pulse = if on then 0.5 + 0.5 * math.sin(now * 7) else 0
			lamp.part.Color = lamp.color:Lerp(MechanicConfig.AlarmColor, pulse)
			if light then
				light.Enabled = on
				light.Color = MechanicConfig.AlarmColor
				light.Brightness = math.max(lamp.brightness, 2.5) * pulse
			end
		else
			lamp.part.Color = Color3.new():Lerp(lamp.color, 0.25 + 0.75 * supply)
			if light then
				light.Brightness = lamp.brightness * supply
			end
		end
	end
end

-- Battery bars and levers --------------------------------------------------------

local function watchBattery(sub: Model)
	local mechanic = sub:WaitForChild("MechanicPost")
	local cells: { { part: BasePart, color: Color3 } } = {}
	for battery = 1, MechanicConfig.Batteries do
		for cell = 1, MechanicConfig.BatteryCells do
			local part = mechanic:FindFirstChild(`ChargeBar{battery}_{cell}`)
			if part and part:IsA("BasePart") then
				table.insert(cells, { part = part, color = part.Color })
			end
		end
	end
	local function refresh()
		local charge = SubState.read(sub).battery / SubConfig.BatteryMax * #cells
		for index, cell in cells do
			local on = index - 1 < charge
			cell.part.Color = if on then cell.color else Color3.fromRGB(18, 22, 20)
			cell.part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	sub:GetAttributeChangedSignal(Attr.Battery):Connect(refresh)
	refresh()
end

local function watchLevers(sub: Model)
	local rests: { [PVInstance]: CFrame } = {}
	local levers: { [string]: PVInstance } = {}
	for index, name in MechanicConfig.Order do
		local lever = sub:FindFirstChild("PowerLever" .. index, true)
		if lever and lever:IsA("PVInstance") then
			levers[name] = lever
			rests[lever] = lever:GetPivot()
		end
	end
	local function refresh()
		local units = readUnits(sub)
		for name, lever in levers do
			-- As built, the levers stand at the normal supply (half way).
			local t = units[name] / MechanicConfig.MaxUnits - 0.5
			lever:PivotTo(rests[lever] * CFrame.new(0, t * 1.6, 0))
		end
	end
	for _, name in { Attr.PowerEngine, Attr.PowerLights, Attr.PowerSonar, Attr.PowerOxygen } do
		sub:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

function MechanicController.init()
	panel = PowerPanel.build(localPlayer:FindFirstChildOfClass("PlayerGui"))
end

function MechanicController.start()
	local view = panel
	if view and view.gui.Parent == nil then
		view.gui.Parent = localPlayer:WaitForChild("PlayerGui")
	end
	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end
	watchLeaks(sub)
	watchBattery(sub)
	watchLevers(sub)
	local water = buildWater(sub)
	local levels: { [string]: number } = {}
	local lamps = collectLamps(sub)
	Net.get(Net.Names.Cue).OnClientEvent:Connect(function(name: string)
		local seconds = (MoodConfig.BlinkTime :: { [string]: number })[name]
		if seconds then
			blinkUntil = os.clock() + seconds
		end
	end)
	RunService.RenderStepped:Connect(function(dt: number)
		updateWater(sub, water, levels, dt)
		updateLamps(sub, lamps, SubState.read(sub).battery)
		if view and view.gui.Enabled and post then
			if not Crew.isNear(localPlayer, post.Position, MechanicConfig.PostRange) then
				setOpen(false)
			end
		end
	end)
	if view then
		watchBoard(view, sub)
	end
end

return MechanicController
