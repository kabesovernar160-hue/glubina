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
