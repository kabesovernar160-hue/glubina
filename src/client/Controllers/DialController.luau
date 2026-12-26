--!strict
-- Driver zone, client side: gauges and clocks on the walls show the real state of the boat.
-- Faces and sources: Config/Dials.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local DialsConfig = require(Config:WaitForChild("Dials") :: ModuleScript)
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local Instruments = require(Config:WaitForChild("Instruments") :: ModuleScript)
local SubConfig = require(Config:WaitForChild("Sub") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)

type Hand = { frame: Frame, angle: number, drawn: number }
type Gauge = {
	part: BasePart,
	config: DialsConfig.Dial,
	hands: { Hand }, -- one needle, or hour, minute and second hands
	seed: number,
}

local DialController = {}

local gauges: { Gauge } = {}
local heat = 0

local function newHand(parent: Instance): (Hand, Frame)
	local frame = Instance.new("Frame")
	frame.Name = "Hand"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Parent = parent
	return { frame = frame, angle = DialsConfig.StartAngle, drawn = 1000 }, frame
end

local function clockHand(parent: Instance, width: number, length: number, color: Color3): Hand
	local hand, frame = newHand(parent)
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 0.5, 8)
	bar.Size = UDim2.fromOffset(width, length + 8)
	bar.BackgroundColor3 = color
	bar.BorderSizePixel = 0
	bar.Parent = frame
	hand.angle = 0
	return hand
end

local function needle(parent: Instance): Hand
	local hand, frame = newHand(parent)
	-- The sprite is drawn for a gauge twice as big; its axis is at 24, 130.
	local scale = 0.44
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromOffset(48 * scale, 146 * scale)
	image.Position = UDim2.new(0.5, -24 * scale, 0.5, -130 * scale)
	Instruments.apply(image, "Needle")
	image.Parent = frame
	return hand
end

local function dress(part: BasePart, config: DialsConfig.Dial)
	local gui = part:FindFirstChild(DialsConfig.PictureName)
	local face = if gui then gui:FindFirstChildOfClass("ImageLabel") else nil
	if face == nil then
		return
	end
	face.ImageRectOffset = DialsConfig.Faces[config.face]
	face.ImageRectSize = DialsConfig.FaceSize

	local hands: { Hand }
	if config.face == "Clock" then
		hands = {
			clockHand(face, 6, 34, UiStyle.Colors.Ink),
			clockHand(face, 4, 52, UiStyle.Colors.Ink),
			clockHand(face, 2, 58, UiStyle.Colors.Red),
		}
	else
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.AnchorPoint = Vector2.new(0.5, 0.5)
		name.Position = UDim2.fromScale(0.5, 0.76)
		name.Size = UDim2.fromScale(0.6, 0.16)
		name.FontFace = Font.new(UiStyle.LabelFont, Enum.FontWeight.SemiBold)
		name.TextSize = 21
		name.TextColor3 = UiStyle.Colors.Ink
		name.Text = config.name
		name.Parent = face
		hands = { needle(face) }
	end
	table.insert(gauges, { part = part, config = config, hands = hands, seed = #gauges * 7.3 })
end

local function readSources(sub: Model, dt: number): { [string]: number }
	local snapshot = SubState.read(sub)
	local speed = math.abs(snapshot.speed)
	local alive = snapshot.battery > 0
	local wantedHeat = if alive
		then DialsConfig.HeatIdle + (1 - DialsConfig.HeatIdle) * speed / DriverConfig.MaxSpeed
		else 0
	heat += (wantedHeat - heat) * math.min(DialsConfig.HeatRate * dt, 1)
	local water = 0
	for _, room in SubConfig.Rooms do
		water = math.max(water, SubState.water(sub, room))
	end
	return {
		Zero = 0,
		Depth = snapshot.meters,
		Temperature = math.max(
			DialsConfig.SurfaceTemperature - snapshot.meters * DialsConfig.TemperatureDrop,
			DialsConfig.MinTemperature
		),
		Battery = snapshot.battery,
		Air = snapshot.air,
		Noise = snapshot.noise,
		PowerEngine = if alive then snapshot.power.engine else 0,
		PowerLights = if alive then snapshot.power.lights else 0,
		PowerSonar = if alive then snapshot.power.sonar else 0,
		PowerOxygen = if alive then snapshot.power.oxygen else 0,
		Speed = speed,
		Heat = heat,
		Water = water,
	}
end

local function draw(hand: Hand, angle: number)
	if math.abs(angle - hand.drawn) >= DialsConfig.MinStep then
		hand.drawn = angle
		hand.frame.Rotation = angle
	end
end

local function update(sub: Model, dt: number)
	local values = readSources(sub, dt)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	local diveTime = sub:GetAttribute(SubState.Attributes.DiveTime)
	local seconds = if type(diveTime) == "number" then diveTime else 0
	local now = os.clock()
	for _, gauge in gauges do
		if (gauge.part.Position - eye).Magnitude > DialsConfig.Range then
			continue
		end
		if gauge.config.face == "Clock" then
			draw(gauge.hands[1], seconds / 120)
			draw(gauge.hands[2], seconds / 10)
			draw(gauge.hands[3], seconds % 60 * 6)
			continue
		end
		local hand = gauge.hands[1]
		local share = math.clamp(values[gauge.config.source] / gauge.config.max, 0, 1)
		local target = DialsConfig.StartAngle + (DialsConfig.EndAngle - DialsConfig.StartAngle) * share
		hand.angle += (target - hand.angle) * math.min(DialsConfig.Follow * dt, 1)
		-- Needles at zero lie still.
		local tremble = if share > 0.02 then math.noise(now * 3, gauge.seed) * DialsConfig.Tremble * 2 else 0
		draw(hand, hand.angle + tremble)
	end
end

function DialController.start()
	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end
	local dials = DialsConfig.Dials :: { [string]: DialsConfig.Dial }
	for _, descendant in sub:GetDescendants() do
		local config = dials[descendant.Name]
		if config and descendant:IsA("BasePart") then
			dress(descendant, config)
		end
	end
	if #gauges == 0 then
		warn("[DialController] No gauges found in the submarine")
		return
	end
	local since = 0
	RunService.RenderStepped:Connect(function(dt: number)
		since += dt
		if since >= DialsConfig.Interval then
			update(sub, since)
			since = 0
		end
	end)
end

return DialController
