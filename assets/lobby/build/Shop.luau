-- The supply shop at the right end of the quay. Only the place: goods and prices come later.
local L = shared.Lob
local C, V, M = L.C, Vector3.new, Enum.Material
local D = L.Decoration
local g = L.group("Shop")
local TOP = 6
local X0, X1, Z0, Z1 = 95, 129, 37, 52
local XC, W = (X0 + X1) / 2, X1 - X0
local gear = game.ServerStorage.Models.Gear

local function put(name, cf, scale, color)
	local p = gear[name]:Clone()
	p.Size *= scale
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	if color then
		p.Color = color
	end
	p.Parent = g
	return p
end

-- box of the shop: posts, plank walls, a floor one step up
L.box(g, "Floor", V(W, 0.5, Z1 - Z0 + 3), V(XC, TOP + 0.25, (Z0 + Z1) / 2 - 1.5), C.WoodDark, M.WoodPlanks)
L.box(g, "BackWall", V(W, 13, 0.6), V(XC, TOP + 6.5, Z1), C.Green, M.WoodPlanks)
for _, x in { X0, X1 } do
	L.box(g, "SideWall", V(0.6, 13, Z1 - Z0), V(x, TOP + 6.5, (Z0 + Z1) / 2), C.Green, M.WoodPlanks)
	L.box(g, "Post", V(1.2, 14, 1.2), V(x, TOP + 7, Z0), C.WoodDark, M.Wood)
end
for _, x in { X0 + 10.5, X1 - 10.5 } do
	L.box(g, "Post", V(0.9, 13, 0.9), V(x, TOP + 6.5, Z0), C.WoodDark, M.Wood)
end
L.box(g, "Roof", V(W + 2, 0.7, Z1 - Z0 + 2), CFrame.new(XC, TOP + 14, (Z0 + Z1) / 2) * CFrame.Angles(math.rad(-5), 0, 0), C.SteelDark, M.Metal)
-- canvas awning in wide stripes
local stripes = 9
for i = 1, stripes do
	local w = (W + 1) / stripes
	local x = X0 - 0.5 + (i - 0.5) * w
	local color = i % 2 == 0 and C.Cream or C.Red
	L.box(g, "Awning", V(w, 0.25, 7.4), CFrame.new(x, TOP + 11.6, Z0 - 3.3) * CFrame.Angles(math.rad(-22), 0, 0), color, M.Fabric, D)
	L.box(g, "AwningEdge", V(w, 1.3, 0.2), V(x, TOP + 9.7, Z0 - 6.75), color, M.Fabric, D)
end
for _, x in { X0 + 0.4, XC, X1 - 0.4 } do
	L.rod(g, "AwningRod", V(x, TOP + 8.6, Z0 - 0.6), V(x, TOP + 10, Z0 - 6.5), 0.25, C.Steel, M.Metal, D)
end
-- sign with bulbs
local sign = L.box(g, "Sign", V(21, 4.2, 0.6), V(XC, TOP + 16.8, Z0 + 0.4), C.WoodDark, M.Wood, D)
L.text(sign, { { "СНАБЖЕНИЕ", 0.8, Color3.fromHex("ffd08a") } }, { influence = 0, brightness = 1.9, far = 400, top = 0.1 })
for _, y in { -2.3, 2.3 } do
	L.box(g, "SignTrim", V(21.8, 0.4, 0.9), V(XC, TOP + 16.8 + y, Z0 + 0.4), C.Brass, M.Metal, D)
end
for i = 0, 7 do
	L.box(g, "SignBulb", V(0.42, 0.42, 0.42), V(XC - 9.8 + i * 2.8, TOP + 19.5, Z0 + 0.1), C.Warm, M.Neon, D)
end

-- counter
L.box(g, "Counter", V(25, 3, 2.2), V(XC, TOP + 2, Z0 + 1), C.Wood, M.WoodPlanks)
L.box(g, "CounterTop", V(26, 0.35, 3), V(XC, TOP + 3.65, Z0 + 0.9), C.WoodDark, M.Wood)
for i = 0, 4 do
	L.box(g, "CounterRib", V(0.4, 3, 0.2), V(XC - 11 + i * 5.5, TOP + 2, Z0 - 0.15), C.Brass, M.Metal, D)
end
-- cash register, scales, bell, ledger
L.box(g, "Till", V(2.4, 1.5, 1.7), V(XC + 8, TOP + 4.6, Z0 + 1), C.SteelDark, M.Metal, D)
L.box(g, "TillKeys", V(2.1, 0.5, 0.8), CFrame.new(XC + 8, TOP + 4.6, Z0) * CFrame.Angles(math.rad(-35), 0, 0), C.Cream, M.SmoothPlastic, D)
L.box(g, "TillGlass", V(1.6, 0.7, 0.3), V(XC + 8, TOP + 5.7, Z0 + 0.6), C.Brass, M.Metal, D)
L.rod(g, "Bell", V(XC + 4.6, TOP + 3.85, Z0 + 0.4), V(XC + 4.6, TOP + 4.25, Z0 + 0.4), 0.9, C.Brass, M.Metal, D)
L.box(g, "Ledger", V(1.9, 0.22, 1.4), CFrame.new(XC + 1.4, TOP + 3.95, Z0 + 0.5) * CFrame.Angles(0, 0.3, 0), C.Red, M.Leather, D)
local soon = L.box(g, "SoonSign", V(5.4, 2.6, 0.2), CFrame.new(XC - 2.2, TOP + 5.1, Z0 + 0.2) * CFrame.Angles(math.rad(8), 0, 0), C.Cream, M.Wood, D)
L.text(soon, { { "ОТКРОЕМСЯ", 0.48, C.Red }, { "СКОРО", 0.48, C.SteelDark } }, { influence = 0.6 })

-- shelves on the back wall with the goods
for _, y in { 4.4, 8.4 } do
	L.box(g, "Shelf", V(30, 0.35, 2.4), V(XC, TOP + y, Z1 - 1.5), C.Wood, M.Wood, D)
	for i = 0, 4 do
		L.box(g, "ShelfBracket", V(0.3, 1, 2), V(XC - 14 + i * 7, TOP + y - 0.6, Z1 - 1.3), C.Steel, M.Metal, D)
	end
end
for i, x in { -12, -8.4, -4.8 } do
	put("Helmet", CFrame.new(XC + x, TOP + 9.8, Z1 - 1.5) * CFrame.Angles(0, math.rad(180 + (i - 2) * 14), 0), 1)
end
for _, x in { 0, 3, 6 } do
	put("Tanks", CFrame.new(XC + x, TOP + 6.1, Z1 - 1.5), 1)
end
for _, x in { 9.6, 13 } do
	put("Tanks", CFrame.new(XC + x, TOP + 10.1, Z1 - 1.5), 1)
end
for _, x in { -12, -8 } do
	put("Crate", CFrame.new(XC + x, TOP + 5.7, Z1 - 1.6), 0.95)
end
for i = 0, 5 do -- tins and flares
	L.rod(g, "Tin", V(XC - 4.4 + i * 0.8, TOP + 4.6, Z1 - 1.6), V(XC - 4.4 + i * 0.8, TOP + 5.7 + (i % 2) * 0.3, Z1 - 1.6), 0.65, ({ C.Red, C.Brass, C.Cream })[i % 3 + 1], M.Metal, D)
end
for i = 0, 2 do -- lanterns
	local p = V(XC + 0.8 + i * 2.6, TOP + 8.6, Z1 - 1.6)
	L.rod(g, "Lantern", p, p + V(0, 0.5, 0), 1, C.Brass, M.Metal, D)
	L.rod(g, "LanternGlow", p + V(0, 0.5, 0), p + V(0, 1.3, 0), 0.7, C.Warm, M.Neon, D)
	L.rod(g, "Lantern", p + V(0, 1.3, 0), p + V(0, 1.6, 0), 1, C.Brass, M.Metal, D)
end
-- hanging stock: coils of rope, a wrench, a suit helmet on the post
for i = 0, 2 do
	local c = CFrame.new(X0 + 0.7, TOP + 9.5 - i * 0.4, Z0 + 4 + i * 3.6)
	L.box(g, "Hook", V(0.6, 0.3, 0.3), c * CFrame.new(0, 1.7, 0), C.Steel, M.Metal, D)
	for k = 0, 9 do
		local a, b = k / 10 * math.pi * 2, (k + 1) / 10 * math.pi * 2
		L.rod(g, "Rope", c * V(0.3, math.cos(a) * 1.5, math.sin(a) * 1.1), c * V(0.3, math.cos(b) * 1.5, math.sin(b) * 1.1), 0.42, i == 1 and C.Orange or Color3.fromHex("b99d6b"), M.Fabric, D)
	end
end
put("Crate", CFrame.new(X0 + 3.6, TOP + 0.5, Z0 - 4) * CFrame.Angles(0, 0.35, 0), 1.35).CFrame += V(0, 1.4, 0)
put("Crate", CFrame.new(X1 - 3.4, TOP + 1.9, Z0 - 4.2) * CFrame.Angles(0, -0.2, 0), 1.35)
put("Crate", CFrame.new(X1 - 3, TOP + 4.7, Z0 - 4) * CFrame.Angles(0, 0.3, 0), 1.25)
for i, x in { X1 - 8.4, X1 - 6.6 } do
	L.rod(g, "Cylinder", V(x, TOP + 0.5, Z0 - 2.6), V(x, TOP + 5.2, Z0 - 2.6), 1.5, i == 1 and C.Orange or C.Green, M.Metal, D)
	L.rod(g, "Valve", V(x, TOP + 5.2, Z0 - 2.6), V(x, TOP + 5.9, Z0 - 2.6), 0.6, C.Brass, M.Metal, D)
end
-- light inside
local lamp = L.lamp(g, V(XC, TOP + 10, Z0 + 7), 3.6)
local p = Instance.new("PointLight")
p.Color = Color3.fromHex("ffbe70")
p.Range = 30
p.Brightness = 2.4
p.Parent = lamp
local n = 0
for _, d in g:GetDescendants() do
	n += d:IsA("BasePart") and 1 or 0
end
return "shop parts " .. n
