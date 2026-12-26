-- Quay, piers, balcony with stairs, steel overhead, lamps.
local L = shared.Lob
local C, V, M = L.C, Vector3.new, Enum.Material
local D = L.Decoration
local rng = Random.new(7)
local g = L.group("Quay")
local BERTHS = { -66, -22, 22, 66 }
local LOST = { -114, -146, -178 }
local TOP = 6

-- Slabs of the floor with thin seams
for i = 0, 14 do
	local x = -188 + i * 22
	local c = C.Concrete:Lerp(C.ConcreteDark, rng:NextNumber(0, 0.35) + (x < -90 and 0.3 or 0))
	L.box(g, "Slab", V(21.8, 32, 72), V(x, TOP - 16, 35.6), c, M.Concrete)
end
L.box(g, "Under", V(330, 31.6, 70), V(-34, TOP - 16.2, 35.4), C.SteelDark, M.Concrete)
L.box(g, "EdgeBeam", V(330, 1.5, 1.6), V(-34, TOP - 0.55, -0.6), C.Steel, M.Metal)
-- worn yellow line, broken where the piers start
for i = 0, 26 do
	local x = -92 + i * 7.6
	if rng:NextNumber() < 0.86 then
		L.box(g, "Line", V(rng:NextNumber(4.6, 7.2), 0.06, 0.9), V(x, TOP + 0.03, 2.4), C.Yellow, M.SmoothPlastic, D)
	end
end
-- Drain along the wall and wet patches that catch the lamps
L.box(g, "Drain", V(320, 0.08, 1.8), V(-34, TOP + 0.05, 14.5), C.SteelDark, M.DiamondPlate, D)
for _ = 1, 9 do
	local r = rng:NextNumber(5, 12)
	local p = L.box(g, "Puddle", V(0.06, r, r * rng:NextNumber(0.5, 0.9)), CFrame.new(rng:NextNumber(-90, 90), TOP + 0.03, rng:NextNumber(6, 30)) * CFrame.Angles(0, rng:NextNumber(0, 3), math.pi / 2), Color3.fromHex("4d5350"), M.SmoothPlastic, D)
	p.Transparency = 0.55
	p.Shape = Enum.PartType.Cylinder
	p.Reflectance = 0.12
end

-- One pier: steel frame, planks, posts, a lamp at the end
local function pier(x, lost)
	local p = Instance.new("Model")
	p.Name = lost and "LostPier" or "Pier"
	p.Parent = g
	local len = lost and 46 or 76
	for _, s in { -1, 1 } do
		L.box(p, "Beam", V(0.9, 1.4, len), V(x + s * 3.6, TOP - 1.1, -len / 2 - 1.2), C.Steel, M.Metal)
		for i = 0, math.floor(len / 19) do
			local z = -6 - i * 18
			if -z < len then
				L.rod(p, "Post", V(x + s * 3.7, -24, z), V(x + s * 3.7, TOP + (lost and 0.4 or 1.6), z), 1.3, C.WoodDark, M.Wood)
			end
		end
	end
	if not lost then
		L.box(p, "Planks", V(8, 0.5, len), V(x, TOP - 0.25, -len / 2 - 1.2), C.Wood, M.WoodPlanks)
		for i = 0, 3 do
			local z = -10 - i * 20
			for _, s in { -1, 1 } do
				L.rod(p, "Bollard", V(x + s * 3, TOP, z), V(x + s * 3, TOP + 1.3, z), 0.9, C.Orange, M.Metal)
				L.rod(p, "BollardCap", V(x + s * 3, TOP + 1.3, z), V(x + s * 3, TOP + 1.7, z), 1.3, C.SteelDark, M.Metal, D)
			end
		end
		-- low lamps along the boards lead to the gangway
		for _, z in { -4, -20, -46, -72 } do
			L.box(p, "PierLampBase", V(0.7, 2.6, 0.7), V(x + 3.6, TOP + 1.3, z), C.SteelDark, M.Metal, D)
			L.box(p, "PierLamp", V(0.8, 0.7, 0.8), V(x + 3.6, TOP + 2.8, z), C.Warm, M.Neon, D)
		end
	else
		-- half of the boards are gone
		local z = -2
		while z > -len do
			local w = rng:NextNumber(1.4, 2.2)
			if rng:NextNumber() < (0.94 + z / len * 0.75) then
				L.box(p, "Plank", V(8, 0.45, w), CFrame.new(x + rng:NextNumber(-0.3, 0.3), TOP - 0.25, z - w / 2) * CFrame.Angles(rng:NextNumber(-0.05, 0.05), rng:NextNumber(-0.06, 0.06), rng:NextNumber(-0.05, 0.05)), C.WoodDark, M.WoodPlanks)
			end
			z -= w + 0.15
		end
	end
end
for _, x in BERTHS do
	pier(x + 22)
end
for _, x in LOST do
	pier(x, true)
end
-- Steps out of the water by every pier: a swimmer walks up, a ladder does not catch them
for _, x in { -84, -51, -7, 37, 81, 104 } do
	local a, b = V(x, TOP, -0.6), V(x, -4, -17)
	L.bar(g, "Ramp", a - V(0, 0.25, 0), b - V(0, 0.25, 0), 5, 0.5, C.Steel, nil, { Transparency = 1, CastShadow = false })
	for i = 0, 10 do
		L.box(g, "WaterStep", V(5, 0.4, 1.7), a:Lerp(b, i / 10) - V(0, 0.45, 0), C.Steel, M.DiamondPlate, D)
	end
	for _, s in { -1, 1 } do
		local o = V(s * 2.6, 0, 0)
		L.bar(g, "WaterStringer", a + o - V(0, 0.8, 0), b + o - V(0, 0.8, 0), 0.4, 1.1, C.SteelDark, M.Metal, D)
	end
	L.rod(g, "Handrail", a + V(2.6, 3, 0), b + V(2.6, 3, 0), 0.3, C.Yellow, M.Metal, D)
	for i = 0, 3 do
		local p = a:Lerp(b, i / 3) + V(2.6, 0, 0)
		L.rod(g, "RailPost", p, p + V(0, 3, 0), 0.26, C.Yellow, M.Metal, D)
	end
end

-- Balcony: the elevator from the surface stops here
local BY = 20
L.box(g, "Balcony", V(40, 1.4, 18), V(0, BY - 0.7, 47), C.Steel, M.DiamondPlate)
for _, x in { -18, 18 } do
	L.box(g, "BalconyLeg", V(1.6, BY - TOP - 1.4, 1.6), V(x, (BY + TOP - 1.4) / 2, 39.4), C.Steel, M.Metal)
	L.bar(g, "Brace", V(x, BY - 1.6, 47), V(x, BY - 8, 39.8), 0.8, 0.8, C.Steel, M.Metal, D)
end
local STEPS = 14
for i = 1, STEPS do
	L.box(g, "Step", V(13, 0.5, 1.7), V(0, BY - i * (BY - TOP) / STEPS + 0.25 - 0.5 + 0.25, 38 - i * 1.5 + 0.7), C.Steel, M.DiamondPlate)
end
for _, s in { -1, 1 } do
	local a, b = V(s * 6.7, BY, 38), V(s * 6.7, TOP, 38 - STEPS * 1.5)
	L.bar(g, "Stringer", a - V(0, 0.8, 0), b - V(0, 0.4, 0), 0.5, 1.4, C.SteelDark, M.Metal)
	L.rod(g, "Handrail", a + V(0, 3.4, 0), b + V(0, 3.4, 0), 0.35, C.Yellow, M.Metal, D)
	for i = 0, 3 do
		local p = a:Lerp(b, i / 3)
		L.rod(g, "RailPost", p, p + V(0, 3.4, 0), 0.3, C.Yellow, M.Metal, D)
	end
	-- invisible fence along the stairs and the balcony
	L.bar(g, "Fence", a + V(0, 2, 0), b + V(0, 2, 0), 0.4, 4.5, C.Steel, nil, { Transparency = 1, CastShadow = false })
	L.box(g, "Fence", V(13.2, 4.5, 0.4), V(s * 13.4, BY + 2.2, 38.2), C.Steel, nil, { Transparency = 1, CastShadow = false })
	L.rod(g, "Handrail", V(s * 6.8, BY + 3.4, 38.2), V(s * 20, BY + 3.4, 38.2), 0.35, C.Yellow, M.Metal, D)
	L.rod(g, "Handrail", V(s * 6.8, BY + 1.8, 38.2), V(s * 20, BY + 1.8, 38.2), 0.25, C.Yellow, M.Metal, D)
	for i = 0, 3 do
		L.rod(g, "RailPost", V(s * (6.8 + i * 4.4), BY, 38.2), V(s * (6.8 + i * 4.4), BY + 3.4, 38.2), 0.3, C.Yellow, M.Metal, D)
	end
	L.box(g, "Fence", V(0.4, 4.5, 18), V(s * 20, BY + 2.2, 47), C.Steel, nil, { Transparency = 1, CastShadow = false })
	L.rod(g, "Handrail", V(s * 20, BY + 3.4, 38.2), V(s * 20, BY + 3.4, 55), 0.35, C.Yellow, M.Metal, D)
end
-- Elevator
local ez = 54.4
L.box(g, "LiftFrame", V(17, 17, 3), V(0, BY + 8, ez + 1.2), C.SteelDark, M.Metal)
for _, s in { -1, 1 } do
	L.box(g, "LiftDoor", V(5.4, 12, 0.5), V(s * 2.8, BY + 6, ez - 0.5), C.Green, M.Metal)
	L.box(g, "LiftRib", V(0.35, 12, 0.3), V(s * 2.8, BY + 6, ez - 0.85), C.Brass, M.Metal, D)
	L.box(g, "LiftSide", V(1.4, 14, 1.4), V(s * 6.4, BY + 7, ez - 0.7), C.Orange, M.Metal)
end
L.box(g, "LiftTop", V(14.2, 1.6, 1.4), V(0, BY + 13, ez - 0.7), C.Orange, M.Metal)
local lift = L.box(g, "LiftSign", V(9, 1.9, 0.3), V(0, BY + 15.1, ez - 0.5), C.SteelDark, M.Metal, D)
L.text(lift, { { "ПОДЪЁМНИК НА ПОВЕРХНОСТЬ", 1, C.Warm } }, { brightness = 2, influence = 0.2 })
L.box(g, "LiftLamp", V(5, 0.35, 0.5), V(0, BY + 12, ez - 1.4), C.Warm, M.Neon, D)

-- Steel frames under the roof, a crane beam over the bows
local ribs = { -88, -44, 44, 88 }
for _, x in ribs do
	L.box(g, "Column", V(1.8, 38, 1.8), V(x, TOP + 19, 53), C.Steel, M.Metal)
	L.box(g, "ColumnFoot", V(3, 1.2, 3), V(x, TOP + 0.6, 52.6), C.SteelDark, M.Metal, D)
	L.box(g, "Truss", V(1.2, 0.7, 84), V(x, 46, 11), C.Steel, M.Metal, D)
	L.box(g, "Truss", V(1.2, 0.7, 84), V(x, 42, 11), C.Steel, M.Metal, D)
	for i = 0, 6 do
		local z = 53 - i * 12
		L.bar(g, "Lace", V(x, 42, z), V(x, 46, z - 6), 0.5, 0.5, C.Steel, M.Metal, D)
		L.bar(g, "Lace", V(x, 46, z - 6), V(x, 42, z - 12), 0.5, 0.5, C.Steel, M.Metal, D)
	end
	L.rod(g, "Hanger", V(x, 46, -28), V(x, 78, -28), 0.5, C.SteelDark, M.Metal, D)
end
L.box(g, "CraneBeam", V(190, 2.4, 1.6), V(0, 40.4, -24), C.Orange, M.Metal, D)
L.box(g, "CraneTrolley", V(5, 2.6, 4), V(-37, 38.4, -24), C.SteelDark, M.Metal, D)
L.rod(g, "CraneCable", V(-37, 37, -24), V(-37, 25, -24), 0.35, C.SteelDark, nil, D)
L.box(g, "CraneBlock", V(1.6, 2.2, 1.2), V(-37, 24, -24), C.Orange, M.Metal, D)

-- Lamps: light only where people walk
for _, x in BERTHS do
	L.lamp(g, V(x, 30, 3), 12, 46, 2.6)
end
for _, x in { -44, 44 } do
	L.lamp(g, V(x, 30, 30), 12, 44, 2.2)
end
for _, x in { -44, 44 } do
	L.lamp(g, V(x, 33, -20), 9)
end
-- Pipes along the back wall
for i, q in { { 27, 1.6, C.Steel }, { 29.6, 1.1, C.Red }, { 31.4, 0.8, C.Brass } } do
	L.rod(g, "Pipe", V(-150, q[1], 51.4 - i * 0.1), V(-9, q[1], 51.4 - i * 0.1), q[2], q[3], M.Metal, D)
	L.rod(g, "Pipe", V(9, q[1], 51.4 - i * 0.1), V(128, q[1], 51.4 - i * 0.1), q[2], q[3], M.Metal, D)
end

-- Name of the dock on the crane beam, read from the balcony
local sign = L.box(g, "DockSign", V(34, 5.4, 0.5), CFrame.new(0, 36.2, -22.6) * CFrame.Angles(0, math.pi, 0), C.Green, M.Metal, D)
L.text(sign, { { "ПРИЧАЛ 4", 0.62 }, { "ОТРАДА-СВЯЗЬ", 0.32, C.Yellow } }, { far = 400, influence = 0.35, brightness = 1.6 })
for _, s in { -1, 1 } do
	L.rod(g, "SignRod", V(s * 14, 38.8, -22.8), V(s * 14, 40, -23.6), 0.3, C.SteelDark, nil, D)
end

-- Boards over the berths: name and crew. DockController writes the counts.
for i, x in BERTHS do
	local name = ({ "А", "Б", "В", "Г" })[i]
	local post = Instance.new("Model")
	post.Name = "Board" .. i
	post.Parent = g
	for _, s in { -1, 1 } do
		L.box(post, "Leg", V(0.6, 12, 0.6), V(x + s * 5, TOP + 6, 2.4), C.SteelDark, M.Metal)
	end
	local b = L.box(post, "Screen", V(11.4, 4.6, 0.6), CFrame.new(x, TOP + 12.6, 2.4) * CFrame.Angles(0, math.pi, 0), C.SteelDark, M.Metal, D)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		L.text(b, { { "ЛОДКА " .. name, 0.42, C.Cream, name = "Title" }, { "0 / 4", 0.52, C.Warm, name = "Crew" } }, { face = face, far = 260, influence = 0, brightness = 1.7, top = 0.03 })
	end
	L.box(post, "Trim", V(11.8, 0.3, 0.9), V(x, TOP + 15, 2.4), C.Brass, M.Metal, D)
	L.box(post, "Trim", V(11.8, 0.3, 0.9), V(x, TOP + 10.2, 2.4), C.Brass, M.Metal, D)
end

-- The closed part: a fence, three berths of the boats that never came back
L.box(g, "FenceWall", V(0.4, 12, 54), V(-94, TOP + 6, 27), C.Steel, nil, { Transparency = 1, CastShadow = false })
for i = 0, 6 do
	local z = 52 - i * 8.6
	L.box(g, "FencePost", V(0.6, 8, 0.6), V(-94, TOP + 4, z), C.Steel, M.Metal, D)
	if i < 6 then
		for _, y in { 1.2, 4.2, 7.4 } do
			L.box(g, "FenceBar", V(0.3, 0.35, 8.6), V(-94, TOP + y, z - 4.3), C.Steel, M.Metal, D)
		end
		for k = 1, 4 do
			L.box(g, "FenceRod", V(0.18, 7.2, 0.18), V(-94, TOP + 3.8, z - k * 1.72), C.Steel, M.Metal, D)
		end
	end
end
local warn = L.box(g, "ClosedSign", V(8, 3.4, 0.25), CFrame.new(-93.5, TOP + 5.4, 12) * CFrame.Angles(0, -math.pi / 2, 0), C.Yellow, M.Metal, D)
L.text(warn, { { "ПРИЧАЛЫ 1–3", 0.5, C.SteelDark }, { "ЗАКРЫТЫ", 0.42, C.SteelDark } })
for i, x in LOST do
	local n = 4 - i
	local helm = game.ServerStorage.Models.Gear.Helmet:Clone()
	L.box(g, "Stand", V(2.4, 3.4, 2.4), V(x, TOP + 1.7, 5), C.ConcreteDark, M.Concrete)
	helm.CFrame = CFrame.new(x, TOP + 5, 5) * CFrame.Angles(0, math.rad(180 + rng:NextNumber(-25, 25)), 0)
	helm.Color = Color3.fromHex("8c7350")
	helm.Anchored = true
	helm.Parent = g
	local plate = L.box(g, "Plaque", V(9.5, 4.2, 0.3), CFrame.new(x, TOP + 11, 1) * CFrame.Angles(0, math.pi, 0), C.SteelDark, M.CorrodedMetal, D)
	L.text(plate, { { "ГЛУБИНА-" .. n, 0.5 }, { "НЕ ВЕРНУЛАСЬ", 0.4, Color3.fromHex("d8583c") } }, { far = 260, influence = 0, brightness = 1.1 })
	for _, s in { -1, 1 } do
		L.box(g, "PlaqueLeg", V(0.5, 11, 0.5), V(x + s * 4.4, TOP + 5.5, 0.6), C.SteelDark, M.Metal, D)
	end
	local red = L.box(g, "RedLamp", V(0.7, 0.7, 0.7), V(x, TOP + 13.6, 1), Color3.fromHex("ff3c28"), M.Neon, D)
	if i == 2 then
		local l = Instance.new("PointLight")
		l.Color = red.Color
		l.Range = 38
		l.Brightness = 1.6
		l.Parent = red
	end
end
local n = 0
for _, d in g:GetDescendants() do
	n += d:IsA("BasePart") and 1 or 0
end
return "quay parts " .. n
