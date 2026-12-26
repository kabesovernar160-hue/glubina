-- DIVER GEAR: helmet, tanks, hull hatch, crate with spare parts, air plant.
-- Needs shared.SubKit (assets/boat/A_K) and shared.Int (assets/boat/B_I). Run in Edit.
-- Builds a preview in Workspace.DiverPreview; Gear_2 uploads it into ReplicatedStorage.DiverModels.
local K = shared.SubKit
local I = shared.Int
local C = I.C
local V = Vector3.new
local C3 = Color3.fromRGB
local F = CFrame.lookAlong
K.T = nil
local old = workspace:FindFirstChild("DiverPreview")
if old then
	old:Destroy()
end
local P = Instance.new("Model")
P.Name = "DiverPreview"
P.Parent = workspace
local out = {}
shared.Gear = {}
local UP = CFrame.Angles(-math.pi / 2, 0, 0) -- lathe axis up
local function part(m, name, material, props, flat)
	out[#out + 1] = name .. " " .. I.part(m, name, material, { parent = P, props = props, flat = flat })
	table.insert(shared.Gear, name)
end

-- helmet: the middle of the head at the origin, looks along -Z, made for a head 1.2 high
local m = I.new()
m.col = C.brass
local prof = {}
for i = 0, 14 do
	local a = -0.95 + i / 14 * (math.pi / 2 + 0.95)
	table.insert(prof, { math.cos(a) * 1.02, 0.1 + math.sin(a) * 1.04 })
end
K.lathe(m, UP, prof, 32)
m.col = C.brassD
K.torus(m, CFrame.new(0, -0.76, 0) * UP, 0.62, 0.09, 28, 8)
m.col = C.brass
K.lathe(m, CFrame.new(0, -1.12, 0) * UP, { { 0.98, 0 }, { 1.0, 0.1 }, { 0.8, 0.26 }, { 0.62, 0.36 } }, 28)
for j = 0, 11 do
	local a = j / 12 * 2 * math.pi
	K.bolt(m, V(math.cos(a) * 0.89, -0.95, math.sin(a) * 0.89), V(0, 1, 0), 0.055)
end
for _, w in
	{ { V(0, 0.02, -1), 0.5 }, { V(0.93, 0.04, -0.24), 0.31 }, { V(-0.93, 0.04, -0.24), 0.31 }, { V(0, 0.8, -0.62), 0.22 } }
do
	local n = w[1].Unit
	local r = w[2]
	local cf = F(V(0, 0.1, 0) + n * 0.86, -n)
	m.col = C.brass
	K.lathe(m, cf, { { r + 0.12, -0.16 }, { r + 0.12, 0.14 }, { r + 0.03, 0.2 }, { r - 0.02, 0.12 } }, 24)
	m.col = C3(110, 196, 206)
	K.lathe(m, cf, { { 0, 0 }, { r, 0 }, { r, 0.1 }, { r * 0.6, 0.15 }, { 0, 0.17 } }, 24)
	if r > 0.25 then
		m.col = C.brassD
		for q = -1, 1 do
			local h = math.sqrt(1 - (q * 0.5) ^ 2) * r
			K.tube(m, { cf * V(q * r * 0.5, -h, 0.2), cf * V(q * r * 0.5, h, 0.2) }, 0.026, 5)
		end
	end
	for j = 0, 5 do
		local a = (j + 0.5) / 6 * 2 * math.pi
		K.bolt(m, cf * V(math.cos(a) * (r + 0.075), math.sin(a) * (r + 0.075), 0.16), n, 0.035)
	end
end
m.col = C.brass
K.lathe(m, CFrame.new(0, 1.1, 0.15) * UP, { { 0.16, 0 }, { 0.16, 0.16 }, { 0.08, 0.2 }, { 0, 0.2 } }, 12)
m.col = C.steelD
K.lathe(m, F(V(0, 1.12, -0.32), V(0, -0.1, -1)), { { 0, -0.2 }, { 0.15, -0.2 }, { 0.2, 0.12 }, { 0.16, 0.14 } }, 14)
part(m, "Helmet", Enum.Material.Metal)

-- tanks: the middle of the chest at the origin, back is +Z
m = I.new()
for _, s in { -1, 1 } do
	m.col = C.orange
	K.lathe(
		m,
		CFrame.new(s * 0.42, -1.05, 0.98) * UP,
		{ { 0, 0 }, { 0.3, 0.03 }, { 0.38, 0.14 }, { 0.38, 1.7 }, { 0.3, 1.95 }, { 0.12, 2.06 }, { 0.12, 2.16 }, {
			0,
			2.16,
		} },
		18
	)
	m.col = C.brass
	K.lathe(m, CFrame.new(s * 0.42, 1.08, 0.98) * UP, { { 0, 0 }, { 0.1, 0 }, { 0.1, 0.2 }, { 0, 0.22 } }, 10)
	K.torus(m, CFrame.new(s * 0.66, 1.2, 0.98) * CFrame.Angles(0, math.pi / 2, 0), 0.11, 0.03, 12, 5)
end
m.col = C.brass
K.tube(m, { V(-0.6, 1.2, 0.98), V(0.6, 1.2, 0.98) }, 0.05, 8)
m.col = C.steelD
for _, y in { -0.55, 0.35 } do
	K.box(m, CFrame.new(0, y, 0.98), V(1.62, 0.18, 0.82), 0.05)
end
K.box(m, CFrame.new(0, -0.1, 0.56), V(1.1, 1.5, 0.12), 0.04)
m.col = C.leather
for _, s in { -1, 1 } do
	K.tube(
		m,
		{ V(s * 0.5, 0.55, 0.55), V(s * 0.56, 0.92, 0.2), V(s * 0.56, 0.9, -0.25), V(s * 0.5, 0.4, -0.6), V(
			s * 0.5,
			-0.2,
			-0.6
		) },
		0.07,
		6
	)
end
m.col = C.brass
K.box(m, CFrame.new(0, 0.1, -0.62), V(1.2, 0.14, 0.08), 0.03)
K.box(m, CFrame.new(0, 0.1, -0.67), V(0.26, 0.26, 0.06), 0.02)
m.col = C.rubber
local hose = {}
for i = 0, 12 do
	local t = i / 12
	table.insert(hose, V(0.6 + math.sin(t * math.pi) * 0.42, 1.2 + t * 0.55, 0.98 - t * 0.9))
end
K.tube(m, hose, 0.07, 8)
m.col = C.brass
K.torus(m, CFrame.new(0, -0.9, 1.42), 0.12, 0.035, 12, 6) -- ring of the line
part(m, "Tanks", Enum.Material.Metal)

-- hatch in the hull: looks along -Z, the hull is behind it
m = I.new()
m.col = C.steel
K.lathe(
	m,
	F(Vector3.zero, V(0, 0, 1)),
	{ { 2.5, -0.7 }, { 2.5, 0.12 }, { 2.34, 0.24 }, { 2.05, 0.24 }, { 2.0, 0.06 } },
	36
)
m.col = C.brass
K.torus(m, CFrame.new(0, 0, -0.2), 2.2, 0.09, 40, 8)
m.col = C.orange
K.lathe(m, F(Vector3.zero, V(0, 0, 1)), { { 2.0, -0.1 }, { 1.96, 0.08 }, { 1.5, 0.26 }, { 0.7, 0.38 }, { 0, 0.4 } }, 36)
m.col = C.brass
for j = 0, 15 do
	local a = j / 16 * 2 * math.pi
	K.bolt(m, V(math.cos(a) * 2.38, math.sin(a) * 2.38, -0.2), V(0, 0, -1), 0.09)
end
for j = 0, 5 do
	local a = j / 6 * 2 * math.pi
	local d = V(math.cos(a), math.sin(a), 0)
	m.col = C.steelD
	K.tube(m, { d * 0.5 + V(0, 0, -0.42), d * 1.7 + V(0, 0, -0.24) }, 0.09, 6)
	m.col = C.brass
	K.box(m, CFrame.new(d * 1.78 + V(0, 0, -0.2)) * CFrame.Angles(0, 0, a), V(0.34, 0.3, 0.22), 0.05)
end
m.col = C.red
K.torus(m, CFrame.new(0, 0, -0.95), 0.72, 0.085, 28, 8)
for j = 0, 3 do
	local a = j / 4 * 2 * math.pi
	local d = V(math.cos(a), math.sin(a), 0)
	K.tube(m, { V(0, 0, -0.95), d * 0.72 + V(0, 0, -0.95) }, 0.055, 6)
end
m.col = C.brass
K.lathe(m, F(V(0, 0, -0.35), V(0, 0, 1)), { { 0.24, 0 }, { 0.16, 0.2 }, { 0.14, 0.62 }, { 0, 0.68 } }, 14)
m.col = C.steelD
for _, s in { -1, 1 } do
	K.box(m, CFrame.new(2.35, s * 0.8, -0.12), V(0.7, 0.5, 0.34), 0.08)
end
m.col = C.steel
for _, s in { -1, 1 } do
	K.tube(m, { V(s * 2.9, -1.2, 0.2), V(s * 2.9, -1.2, -0.45), V(s * 2.9, 1.2, -0.45), V(s * 2.9, 1.2, 0.2) }, 0.08, 6)
end
part(m, "Hatch", Enum.Material.Metal)

-- crate with spare parts, stands on y = 0
m = I.new()
m.col = C.tealD
K.box(m, CFrame.new(0, 0.85, 0), V(2.7, 1.5, 1.7), 0.08)
m.col = C.orange
K.box(m, CFrame.new(0, 1.72, 0), V(2.84, 0.3, 1.84), 0.08)
m.col = C.steelD
for _, x in { -1.05, 1.05 } do
	K.box(m, CFrame.new(x, 0.95, 0), V(0.22, 1.86, 1.94), 0.04)
end
m.col = C.brass
for _, x in { -1.05, 1.05 } do
	for _, z in { -1, 1 } do
		for _, y in { 0.3, 1.0, 1.6 } do
			K.bolt(m, V(x, y, z * 0.97), V(0, 0, z), 0.05)
		end
	end
end
for _, s in { -1, 1 } do
	m.col = C.leather
	K.tube(
		m,
		{ V(s * 1.36, 1.15, -0.35), V(s * 1.6, 0.95, -0.3), V(s * 1.6, 0.95, 0.3), V(s * 1.36, 1.15, 0.35) },
		0.07,
		6
	)
	m.col = C.steelD
	K.box(m, CFrame.new(s * 0.95, 0.06, 0), V(0.4, 0.16, 1.9), 0.04)
end
m.col = C.brass
K.box(m, CFrame.new(0, 1.38, -0.92), V(0.42, 0.5, 0.1), 0.04)
K.lathe(m, CFrame.new(0.9, 1.86, 0.4) * UP, { { 0.26, 0 }, { 0.26, 0.08 }, { 0.18, 0.14 }, { 0.18, 0.2 } }, 14)
part(m, "Crate", Enum.Material.Metal)
m = I.new()
m.col = C3(255, 186, 84)
K.lathe(m, CFrame.new(0.9, 2.0, 0.4) * UP, { { 0.17, 0 }, { 0.17, 0.18 }, { 0.1, 0.32 }, { 0, 0.35 } }, 12)
part(m, "Beacon", Enum.Material.Neon, nil, true)

-- air plant: a tuft of curved stalks with bubbles, grows from y = 0
local rnd = Random.new(7)
local stem, bulb = I.new(), I.new()
local tips = {}
for i = 0, 8 do
	local a = i / 9 * 2 * math.pi + rnd:NextNumber(-0.2, 0.2)
	local h = (i % 3 == 0) and 5.4 or rnd:NextNumber(2.6, 4.4)
	local lean = rnd:NextNumber(0.9, 1.7)
	local d = V(math.cos(a), 0, math.sin(a))
	local pts = {}
	for k = 0, 7 do
		local t = k / 7
		table.insert(
			pts,
			d * (0.25 + lean * t ^ 1.6) + V(math.sin(t * 4 + i) * 0.14, h * t, math.cos(t * 4 + i) * 0.14)
		)
	end
	stem.col = (i % 2 == 0) and C3(44, 104, 92) or C3(58, 124, 98)
	K.tube(stem, pts, { 0.2, 0.17, 0.15, 0.13, 0.11, 0.1, 0.09, 0.12 }, 7)
	table.insert(tips, { pts[8], h })
	for k = 3, 6, 2 do
		local w = d:Cross(Vector3.yAxis) * ((k % 4 == 1) and 1 or -1)
		local b = pts[k]
		stem.col = C3(70, 146, 110)
		K.loft(
			stem,
			{
				{ b, b + V(0, 0.12, 0), b + V(0, 0.02, 0) },
				{ b + w * 0.5 + V(0, 0.42, 0), b + w * 0.5 + V(0, 0.62, 0), b + w * 0.46 + V(0, 0.5, 0) },
				{ b + w * 0.95 + V(0, 0.5, 0), b + w * 0.96 + V(0, 0.53, 0), b + w * 0.95 + V(0, 0.515, 0) },
			},
			true,
			"se"
		)
	end
end
stem.col = C3(38, 74, 66)
K.lathe(stem, UP, { { 1.1, -0.3 }, { 1.0, 0.05 }, { 0.7, 0.28 }, { 0.3, 0.4 }, { 0, 0.42 } }, 14)
for i, t in tips do
	local r = 0.34 + (i % 3) * 0.13
	local prof2 = {}
	for q = 0, 8 do
		local a = -math.pi / 2 + q / 8 * math.pi
		table.insert(prof2, { math.cos(a) * r + 0.001, math.sin(a) * r * 1.18 })
	end
	bulb.col = C3(64, 168, 158)
	K.lathe(bulb, CFrame.new(t[1] + V(0, r * 1.05, 0)) * UP, prof2, 14)
end
part(stem, "PlantStem", Enum.Material.SmoothPlastic)
part(bulb, "PlantBulbs", Enum.Material.Neon, { Transparency = 0.25 }, true)
return table.concat(out, "\n")
