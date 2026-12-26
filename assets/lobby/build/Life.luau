-- Things people left on the quay: chart table, radio, notice board, lockers, cargo, the sea gate.
local L = shared.Lob
local C, V, M = L.C, Vector3.new, Enum.Material
local D = L.Decoration
local g = L.group("Life")
local TOP = 6
local rng = Random.new(12)
local gear = game.ServerStorage.Models.Gear

local function crate(x, y, z, s, turn, color)
	local cf = CFrame.new(x, y + s.Y / 2, z) * CFrame.Angles(0, turn, 0)
	L.box(g, "Crate", s, cf, color or C.Wood, M.WoodPlanks)
	for _, k in { -1, 1 } do
		for _, q in { -1, 1 } do
			L.box(g, "CrateEdge", V(0.35, s.Y + 0.1, 0.35), cf * CFrame.new(k * (s.X / 2 - 0.08), 0, q * (s.Z / 2 - 0.08)), C.WoodDark, M.Wood, D)
		end
		L.box(g, "CrateBand", V(s.X + 0.12, 0.35, s.Z + 0.12), cf * CFrame.new(0, k * (s.Y / 2 - 0.25), 0), C.WoodDark, M.Wood, D)
	end
end
local function barrel(x, y, z, color)
	L.rod(g, "Barrel", V(x, y, z), V(x, y + 4, z), 2.8, color, M.Metal)
	for _, h in { 0.15, 1.35, 2.65, 3.85 } do
		L.rod(g, "BarrelRing", V(x, y + h - 0.1, z), V(x, y + h + 0.1, z), 2.95, C.SteelDark, M.Metal, D)
	end
end

-- cargo by the closed fence and between the berths
crate(-84, TOP, 40, V(7, 5, 6), 0.1)
crate(-85, TOP + 5, 40.4, V(5, 4, 5), -0.25)
crate(-76.5, TOP, 43, V(5, 5, 5), 0.3, C.Green)
barrel(-88, TOP, 33, C.Red)
barrel(-85, TOP, 32, C.Orange)
barrel(-72, TOP, 46, C.Steel)
crate(52, TOP, 45, V(6, 5, 5), -0.15)
crate(58.8, TOP, 45.6, V(5, 6, 5), 0.1, C.Green)
crate(53, TOP + 5, 45, V(4, 3, 4), 0.35)
barrel(64, TOP, 47, C.Orange)
barrel(67.2, TOP, 47.4, C.Red)
barrel(65.6, TOP, 44.4, C.Steel)

-- chart table with a lamp: the crew plans the way down
local tx, tz = -34, 36
L.box(g, "Table", V(11, 0.5, 7.5), V(tx, TOP + 3.4, tz), C.Wood, M.WoodPlanks)
for _, a in { -1, 1 } do
	for _, b in { -1, 1 } do
		L.box(g, "TableLeg", V(0.6, 3.2, 0.6), V(tx + a * 4.9, TOP + 1.6, tz + b * 3.2), C.WoodDark, M.Wood, D)
	end
	L.box(g, "Bench", V(9, 0.45, 1.6), V(tx, TOP + 2, tz + a * 6), C.WoodDark, M.Wood)
	for _, b in { -1, 1 } do
		L.box(g, "BenchLeg", V(0.5, 1.8, 1.4), V(tx + b * 3.8, TOP + 0.9, tz + a * 6), C.WoodDark, M.Wood, D)
	end
end
-- the chart lies face up, its top away from the stairs
L.picture(g, "Chart", V(9.4, 6.6, 0.08), CFrame.new(tx, TOP + 3.72, tz) * CFrame.Angles(math.pi / 2, 0, 0), 0, 0, 680, 480)
L.rod(g, "Mug", V(tx + 4.7, TOP + 3.65, tz + 2.8), V(tx + 4.7, TOP + 4.35, tz + 2.8), 0.6, C.Cream, M.SmoothPlastic, D)
L.lamp(g, V(tx, TOP + 11, tz), 26, 22, 3)

-- old radio: LobbySoundController makes it whisper
local rx, rz = -14.5, 27
L.box(g, "RadioTable", V(5, 3, 3.4), V(rx, TOP + 1.5, rz), C.WoodDark, M.WoodPlanks)
local radio = L.box(g, "Radio", V(3.6, 2.2, 1.7), CFrame.new(rx, TOP + 4.1, rz) * CFrame.Angles(0, 0.2, 0), C.Red, M.Metal)
L.box(g, "RadioGrille", V(1.9, 1.5, 0.1), radio.CFrame * CFrame.new(0.7, 0, -0.9), C.Cream, M.Fabric, D)
L.rod(g, "RadioDial", radio.CFrame * V(-1, 0.35, -0.8), radio.CFrame * V(-1, 0.35, -0.98), 0.85, C.Warm, M.Neon, D)
L.rod(g, "RadioKnob", radio.CFrame * V(-1, -0.6, -0.8), radio.CFrame * V(-1, -0.6, -1.05), 0.45, C.Brass, M.Metal, D)
L.rod(g, "RadioAntenna", radio.CFrame * V(1.5, 1.1, 0.4), radio.CFrame * V(2.6, 4.6, 0.7), 0.1, C.Steel, M.Metal, D)

-- notice board
local bx = 32
L.box(g, "Board", V(17, 9, 0.4), V(bx, TOP + 7, 51.6), C.WoodDark, M.Wood, D)
L.box(g, "BoardCork", V(16, 8, 0.2), V(bx, TOP + 7, 51.35), Color3.fromHex("8d6b45"), M.Fabric, D)
L.picture(g, "PosterQuiet", V(4.6, 6.4, 0.08), CFrame.new(bx + 5, TOP + 7, 51.2) * CFrame.Angles(0, 0, 0.03), 0, 484, 300, 420)
L.picture(g, "PosterLeak", V(4.6, 6.4, 0.08), CFrame.new(bx, TOP + 7.1, 51.2) * CFrame.Angles(0, 0, -0.02), 684, 0, 300, 420)
local note = L.box(g, "Note", V(4.4, 5.6, 0.08), CFrame.new(bx - 5, TOP + 7.2, 51.2) * CFrame.Angles(0, 0, 0.04), C.Cream, M.SmoothPlastic, D)
L.text(note, { { "ПОСЛЕДНЕЕ", 0.13, C.SteelDark }, { "СООБЩЕНИЕ", 0.13, C.SteelDark }, { "«Не отвечайте", 0.2, C.Red }, { "ему»", 0.2, C.Red }, { "40 лет тишины", 0.13, C.SteelDark } }, { top = 0.08, far = 90 })
L.box(g, "BoardLamp", V(12, 0.4, 0.6), V(bx, TOP + 12.2, 50.6), C.Warm, M.Neon, D)
local bl = Instance.new("SpotLight")
bl.Face = Enum.NormalId.Bottom
bl.Angle = 110
bl.Range = 16
bl.Brightness = 2
bl.Color = C.Warm
bl.Parent = g.BoardLamp

-- lockers with helmets
for i = 0, 5 do
	local x = -66 + i * 3.3
	local c = i % 2 == 0 and C.Green or C.Green:Lerp(C.SteelDark, 0.25)
	L.box(g, "Locker", V(3.1, 8.5, 2.6), V(x, TOP + 4.25, 50.6), c, M.Metal)
	L.box(g, "LockerDoor", V(2.7, 8, 0.15), V(x, TOP + 4.25, 49.25), c:Lerp(C.Cream, 0.1), M.Metal, D)
	L.box(g, "LockerHandle", V(0.2, 0.9, 0.25), V(x + 0.9, TOP + 4.4, 49.1), C.Brass, M.Metal, D)
	if i % 2 == 1 then
		local h = gear.Helmet:Clone()
		h.CFrame = CFrame.new(x, TOP + 9.7, 50.6) * CFrame.Angles(0, math.rad(180 + rng:NextNumber(-20, 20)), 0)
		h.Anchored = true
		h.CanCollide = false
		h.Parent = g
	end
end

-- cable drum
local dx = 12.5
for _, s in { -1, 1 } do
	L.rod(g, "Drum", V(dx + 4 + s * 1.7, TOP + 3, 47), V(dx + 4 + s * 2.1, TOP + 3, 47), 6, C.WoodDark, M.WoodPlanks)
end
L.rod(g, "DrumCable", V(dx + 2.4, TOP + 3, 47), V(dx + 5.6, TOP + 3, 47), 4.4, C.SteelDark, M.Fabric)

-- the gate to the sea in the far wall, half open, cold light behind
local gx, gz, gr = -20, -196, 34
for i = 0, 15 do
	local a, b = i / 16 * math.pi * 2, (i + 1) / 16 * math.pi * 2
	local p, q = V(gx + math.cos(a) * gr, 8 + math.sin(a) * gr, gz), V(gx + math.cos(b) * gr, 8 + math.sin(b) * gr, gz)
	if math.max(p.Y, q.Y) > -14 then
		L.bar(g, "GateRing", p, q, 6, 5, C.Steel, M.Metal, D)
	end
end
for _, s in { -1, 1 } do
	L.box(g, "GateLeaf", V(15, 66, 2.4), CFrame.new(gx + s * 26, 6, gz - 3), C.SteelDark, M.DiamondPlate, D)
	for k = 0, 4 do
		L.box(g, "GateRib", V(14, 1.2, 1), V(gx + s * 26, 2 + k * 8, gz - 1.4), C.Steel, M.Metal, D)
	end
	L.box(g, "GateLamp", V(1.6, 1.6, 1), V(gx + s * 26, 47, gz + 2), Color3.fromHex("ff5a32"), M.Neon, D)
end
local back = L.box(g, "GateDark", V(90, 90, 2), V(gx, 8, -232), Color3.fromHex("0a2a30"), M.SmoothPlastic, D)
back.CanCollide = false
local n = 0
for _, d in g:GetDescendants() do
	n += d:IsA("BasePart") and 1 or 0
end
return "life parts " .. n
