-- Night in the grotto: cold dim air, warm lamps. Players appear on the balcony.
local Lighting = game:GetService("Lighting")
for _, c in Lighting:GetChildren() do
	c:Destroy()
end
Lighting.ClockTime = 0
Lighting.GeographicLatitude = 0
Lighting.Brightness = 0.6
Lighting.Ambient = Color3.fromRGB(96, 116, 124)
Lighting.OutdoorAmbient = Color3.fromRGB(96, 116, 124)
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0.35
Lighting.ExposureCompensation = 0.55
Lighting.GlobalShadows = false
local function add(class, props)
	local i = Instance.new(class)
	for k, v in props do
		i[k] = v
	end
	i.Parent = Lighting
	return i
end
add("Sky", { StarCount = 0, CelestialBodiesShown = false })
add("Atmosphere", { Density = 0.3, Offset = 0, Color = Color3.fromHex("2b5560"), Decay = Color3.fromHex("0c1c22"), Glare = 0, Haze = 1.4 })
add("BloomEffect", { Intensity = 0.55, Size = 22, Threshold = 1.15 })
add("ColorCorrectionEffect", { Contrast = 0.02, Saturation = -0.16, TintColor = Color3.fromRGB(255, 252, 246) })

local L = shared.Lob
local g = L.group("Glow")
local V = Vector3.new
local function light(name, pos, color, range, brightness)
	local p = L.box(g, name, V(0.2, 0.2, 0.2), pos, color, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = p
end
-- cold light that comes through the gate and along the water
light("Sea", V(-20, 26, -176), Color3.fromHex("4fc0c8"), 60, 2.6)
light("Sea", V(-20, 6, -206), Color3.fromHex("5fd8da"), 60, 3.4)
light("Sea", V(-105, 34, -120), Color3.fromHex("3c8f9c"), 60, 1.3)
light("Sea", V(70, 36, -120), Color3.fromHex("3c8f9c"), 60, 1.2)
-- soft light over the backs of the boats, from the crane beam
for _, x in { -66, -22, 22, 66 } do
	light("Deck", V(x + 6, 32, -46), Color3.fromHex("ffd9a0"), 48, 1.5)
end
light("Lost", V(-146, 30, 10), Color3.fromHex("5c97a6"), 50, 1.2)
light("Lift", V(0, 30, 48), Color3.fromHex("ffb35c"), 26, 1.8)

local old = workspace:FindFirstChildWhichIsA("SpawnLocation")
if old then
	old:Destroy()
end
local s = Instance.new("SpawnLocation")
s.Size = V(26, 0.2, 7)
s.CFrame = CFrame.new(0, 20.1, 46) -- faces the water (-Z)
s.Transparency = 1
s.CanCollide = false
s.Anchored = true
s.Neutral = true
s.Duration = 0
s.Name = "Spawn"
s.Parent = workspace
workspace.FallenPartsDestroyHeight = -120
workspace.Dock.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
game:GetService("SoundService").DefaultListenerLocation = Enum.ListenerLocation.Camera
return "light ok"
