-- LOBBY BUILD KIT. Run first (Edit, lobby place). See docs/Лобби.md.
-- World axes: water level y = 0, quay floor y = 6, the quay is at z > 0, boats at z < 0.
local L = {}
local V = Vector3.new
shared.Lob = L

L.C = {
	Concrete = Color3.fromHex("6f736b"),
	ConcreteDark = Color3.fromHex("4c514d"),
	Steel = Color3.fromHex("3a4248"),
	SteelDark = Color3.fromHex("23292d"),
	Brass = Color3.fromHex("c4964a"),
	Orange = Color3.fromHex("e28426"),
	Red = Color3.fromHex("9e3c2e"),
	Cream = Color3.fromHex("ece2c8"),
	Green = Color3.fromHex("33524a"),
	Wood = Color3.fromHex("6d4c32"),
	WoodDark = Color3.fromHex("46321f"),
	Rock = Color3.fromHex("46555c"),
	Warm = Color3.fromHex("ffb35c"),
	Yellow = Color3.fromHex("d9a62e"),
	Moon = Color3.fromHex("7fc8e8"),
}
L.F = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
L.Decor = "rbxassetid://95882818795456" -- assets/ui/decor.png

-- Empty group inside Workspace.Dock; an old one with this name is replaced.
function L.group(name)
	local dock = workspace:FindFirstChild("Dock")
	if not dock then
		dock = Instance.new("Model")
		dock.Name = "Dock"
		dock.Parent = workspace
	end
	local old = dock:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local g = Instance.new("Model")
	g.Name = name
	g.Parent = dock
	return g
end

local function setup(p, parent, name, cf, color, material, opt)
	p.Name = name
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = true
	p.CanTouch = false
	for k, v in opt or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end
function L.box(parent, name, size, cf, color, material, opt)
	local p = Instance.new("Part")
	p.Size = size
	return setup(p, parent, name, typeof(cf) == "Vector3" and CFrame.new(cf) or cf, color, material, opt)
end
function L.wedge(parent, name, size, cf, color, material, opt)
	local p = Instance.new("WedgePart")
	p.Size = size
	return setup(p, parent, name, cf, color, material, opt)
end
-- Cylinder between two points.
function L.rod(parent, name, a, b, d, color, material, opt)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = V((b - a).Magnitude, d, d)
	local up = math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis
	return setup(p, parent, name, CFrame.lookAt((a + b) / 2, b, up) * CFrame.Angles(0, math.pi / 2, 0), color, material, opt)
end
-- Square bar between two points.
function L.bar(parent, name, a, b, w, h, color, material, opt)
	local p = Instance.new("Part")
	p.Size = V(w, h, (b - a).Magnitude)
	local up = math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis
	return setup(p, parent, name, CFrame.lookAt((a + b) / 2, b, up), color, material, opt)
end
L.Decoration = { CanCollide = false, CanQuery = false, CastShadow = false }

-- Text on the front (-Z of the part). lines: { {text, size share, color}, ... }
function L.text(part, lines, opt)
	opt = opt or {}
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Text"
	gui.Face = opt.face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = opt.pps or 40
	gui.LightInfluence = opt.influence or 1
	gui.Brightness = opt.brightness or 1
	gui.MaxDistance = opt.far or 220
	local y = opt.top or 0
	for i, l in lines do
		local t = Instance.new("TextLabel")
		t.Name = l.name or ("Line" .. i)
		t.BackgroundTransparency = 1
		t.FontFace = L.F
		t.Text = l[1]
		t.TextColor3 = l[3] or L.C.Cream
		t.TextScaled = true
		t.Position = UDim2.fromScale(0.04, y)
		t.Size = UDim2.fromScale(0.92, l[2])
		y += l[2]
		t.Parent = gui
	end
	gui.Parent = part
	return gui
end
-- Picture from the decor atlas on a thin board.
function L.picture(parent, name, size, cf, ox, oy, w, h)
	local p = L.box(parent, name, size, cf, L.C.WoodDark, Enum.Material.Wood, L.Decoration)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Picture"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 1
	gui.MaxDistance = 120
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Position = UDim2.fromScale(0.03, 0.03)
	i.Size = UDim2.fromScale(0.94, 0.94)
	i.Image = L.Decor
	i.ImageRectOffset = Vector2.new(ox, oy)
	i.ImageRectSize = Vector2.new(w, h)
	i.Parent = gui
	gui.Parent = p
	return p
end
-- Hanging lamp: cable, shade, bulb; light only when range is given.
function L.lamp(parent, pos, cable, range, brightness, color)
	L.rod(parent, "Cable", pos + V(0, 1.2, 0), pos + V(0, cable, 0), 0.18, L.C.SteelDark, nil, L.Decoration)
	L.rod(parent, "ShadeTop", pos + V(0, 0.9, 0), pos + V(0, 1.7, 0), 1.6, L.C.Green, Enum.Material.Metal, L.Decoration)
	L.rod(parent, "Shade", pos + V(0, 0.35, 0), pos + V(0, 0.95, 0), 3.6, L.C.Green, Enum.Material.Metal, L.Decoration)
	local bulb = L.rod(parent, "Bulb", pos + V(0, 0.05, 0), pos + V(0, 0.4, 0), 2.6, color or L.C.Warm, Enum.Material.Neon, L.Decoration)
	if range then
		local s = Instance.new("SpotLight")
		s.Face = Enum.NormalId.Left
		s.Angle = 120
		s.Range = range
		s.Brightness = brightness or 3
		s.Color = color or L.C.Warm
		s.Shadows = false
		s.Parent = bulb
		-- the cylinder axis is X: pick the side that looks down
		if bulb.CFrame.RightVector.Y < 0 then
			s.Face = Enum.NormalId.Right
		end
	end
	return bulb
end
return "kit ok"
