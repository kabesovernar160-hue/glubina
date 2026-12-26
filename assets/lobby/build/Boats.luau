-- Four boats, bow to the quay, with gangways, seats and boxes to walk on.
local L = shared.Lob
local C, V, M = L.C, Vector3.new, Enum.Material
local g = L.group("Berths")
local source = game.ServerStorage.Models.Boat
local X = { -66, -22, 22, 66 }
local NAMES = { "А", "Б", "В", "Г" }
local HIDDEN = { Transparency = 1, CastShadow = false, CanQuery = false }
for i, x in X do
	local berth = Instance.new("Model")
	berth.Name = "Berth" .. i
	berth:SetAttribute("Title", NAMES[i])
	berth.Parent = g
	-- cabin coordinates of the game to the world: the bow looks at the quay
	local T = CFrame.new(x, -6, -55.5) * CFrame.Angles(0, math.pi, 0)
	local boat = source:Clone()
	boat.Name = "Boat"
	boat.WorldPivot = CFrame.new()
	for _, d in boat:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = T * d.CFrame
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
		elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			d:Destroy()
		end
	end
	boat.WorldPivot = T
	boat.Parent = berth
	-- soft light of the headlights on the water and the quay
	local lens = boat:FindFirstChild("HeadlightLens")
	if lens then
		local s = Instance.new("SpotLight")
		s.Face = Enum.NormalId.Front
		s.Angle = 80
		s.Range = 34
		s.Brightness = 1.4
		s.Color = Color3.fromHex("fff0d0")
		s.Shadows = false
		s.Parent = lens
	end
	local solid = Instance.new("Model")
	solid.Name = "Solid"
	solid.Parent = berth
	L.box(solid, "Deck", V(6.2, 1, 40), T * CFrame.new(0, 15.8, -20), C.Steel, nil, HIDDEN)
	L.box(solid, "DeckAft", V(6.2, 1, 46), T * CFrame.new(0, 15.8, 23), C.Steel, nil, HIDDEN)
	L.box(solid, "Hull", V(17, 14, 98), T * CFrame.new(0, 8, 5), C.Steel, nil, HIDDEN)
	L.box(solid, "Sail", V(7.6, 9, 20), T * CFrame.new(0, 19.5, -12.3), C.Steel, nil, HIDDEN)

	-- gangway from the pier to the deck in front of the sail
	local a, b = V(x + 18.6, 6, -31.4), V(x + 2.9, 10.35, -31.4)
	local way = Instance.new("Model")
	way.Name = "Gangway"
	way.Parent = berth
	way.WorldPivot = CFrame.new(a)
	L.bar(way, "Planks", a - V(0, 0.2, 0), b - V(0, 0.2, 0), 3.6, 0.4, C.Wood, M.WoodPlanks)
	for _, s in { -1, 1 } do
		local o = V(0, 0, s * 1.8)
		L.bar(way, "Side", a + o - V(0, 0.2, 0), b + o - V(0, 0.2, 0), 0.3, 0.7, C.Steel, M.Metal, L.Decoration)
		L.rod(way, "Rope", a + o + V(0, 3, 0), b + o + V(0, 3, 0), 0.22, C.Yellow, M.Metal, L.Decoration)
		for k = 0, 3 do
			local p = a:Lerp(b, k / 3) + o
			L.rod(way, "Post", p, p + V(0, 3, 0), 0.22, C.Yellow, M.Metal, L.Decoration)
		end
	end
	-- the square on the quay: step in and you are aboard (BerthService reads Pad)
	local square = Instance.new("Model")
	square.Name = "Square"
	square.Parent = berth
	local SX, SZ, CZ = 15, 10, 9.5
	local ghost = { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }
	L.box(berth, "Pad", V(SX, 8, SZ), V(x, 10, CZ), C.Warm, nil, ghost)
	local floor = L.box(square, "Floor", V(SX, 0.1, SZ), V(x, 6.09, CZ), C.SteelDark, M.SmoothPlastic, L.Decoration)
	floor.Transparency = 0.25
	-- the text reads from the stairs, looking at the water
	local face = L.box(square, "Text", V(SX - 2, SZ - 2, 0.05), CFrame.new(x, 6.17, CZ) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.pi / 2, 0, 0), C.SteelDark, nil, ghost)
	L.text(face, { { "ЛОДКА " .. NAMES[i], 0.36, C.Cream }, { "0 / 4", 0.5, C.Warm, name = "Crew" } }, { influence = 0, brightness = 1.8, far = 200, top = 0.06 })
	for _, e in {
		{ V(SX + 0.6, 0.25, 0.6), V(0, 0, SZ / 2), 0, SX },
		{ V(SX + 0.6, 0.25, 0.6), V(0, 0, -SZ / 2), 0, SX },
		{ V(0.6, 0.25, SZ), V(SX / 2, 0, 0), math.pi / 2, SZ },
		{ V(0.6, 0.25, SZ), V(-SX / 2, 0, 0), math.pi / 2, SZ },
	} do
		local edge = L.box(square, "Edge", e[1], V(x, 6.14, CZ) + e[2], Color3.fromHex("28c8b4"), M.Neon, L.Decoration)
		-- a curtain of light over the edge
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		low.Parent, high.Parent = edge, edge
		local turn = CFrame.Angles(0, e[3] + math.pi / 2, 0)
		low.CFrame = turn * CFrame.fromMatrix(V(0, 0, 0), V(0, 1, 0), V(0, 0, 1), V(1, 0, 0))
		high.CFrame = low.CFrame + V(0, 7, 0)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.Width0, beam.Width1 = e[4], e[4]
		beam.FaceCamera = false
		beam.Segments = 1
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(edge.Color)
		beam.Transparency = NumberSequence.new(0.55, 1)
		beam.Parent = edge
	end
	-- where the hatch prompt stands
	local hatch = L.box(berth, "Hatch", V(3, 1, 3), T * CFrame.new(0, 17.4, -28.5), C.Brass, nil, HIDDEN)
	hatch.CanCollide = false
	-- the crew sits under the rock floor, out of sight; the view of the boat is CrewController's
	for k = 1, 4 do
		local seat = Instance.new("Seat")
		seat.Name = "Seat" .. k
		seat.Size = V(2, 1, 2)
		seat.CFrame = CFrame.new(x + k * 6 - 15, -60, -40)
		seat.Transparency = 1
		seat.Anchored = true
		seat.CanCollide = false
		seat.CanTouch = false
		seat.Parent = berth
	end
end
return "boats " .. #X
