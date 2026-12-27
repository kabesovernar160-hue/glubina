-- Run in Studio (Edit): colours the corals of MapKit.Coral and builds two reefs into MapKit.Draft_Kaisar.
-- Row of LAYOUT: coral, x, z, turn in degrees, scale. Not part of the game code, Rojo does not sync it.
local C = Color3.fromRGB
local kit = game.ServerStorage.MapKit
local coral, draft = kit.Coral, kit.Draft_Kaisar
local COLORS = {
	Coral_A = { C(100, 60, 128) },
	Coral_B = { C(58, 70, 146), C(30, 160, 215) },
	Coral_C = { C(46, 92, 124) },
	Coral_D = { C(78, 66, 140), C(30, 200, 150) },
	Sponge_A = { C(62, 92, 112) },
}
for name, color in COLORS do
	for _, part in coral[name]:GetChildren() do
		local glow = part.Name == "Glow"
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CastShadow, part.CanQuery = false, false, false, true
		part.CollisionFidelity = Enum.CollisionFidelity.Box
		part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = color[if glow then 2 else 1]
	end
end
local LAYOUT = {
	Set_Reef_A = { -- a dense heap, highest in the middle
		{ "Coral_B", 1, -1, 20, 1.15 }, { "Coral_C", -8, -4, 60, 1.2 }, { "Coral_A", 9, -10, 200, 1.1 },
		{ "Coral_D", 9, 6, 110, 0.95 }, { "Coral_A", -11, 9, 30, 1 }, { "Sponge_A", 0, 10, 300, 1.2 },
		{ "Coral_C", 14, -2, 250, 0.8 }, { "Sponge_A", -9, -15, 140, 1 }, { "Coral_A", -1, -13, 340, 0.8 },
		{ "Sponge_A", 16, 13, 45, 0.85 }, { "Coral_C", 4, 15, 170, 0.75 }, { "Sponge_A", -16, 0, 220, 0.8 },
	},
	Set_Reef_B = { -- two groups with a dark gap about 10 wide between them
		{ "Coral_D", -12, -6, 0, 1.15 }, { "Coral_A", -12, 5, 80, 1.15 }, { "Coral_C", -13, 13, 130, 0.9 },
		{ "Sponge_A", -10, -14, 200, 1.1 }, { "Sponge_A", -17, -1, 20, 0.75 },
		{ "Coral_C", 13, 8, 300, 1.05 }, { "Coral_B", 13, -4, 240, 0.85 }, { "Coral_A", 12, -14, 10, 0.9 },
		{ "Sponge_A", 11, 16, 90, 1 }, { "Sponge_A", 17, 1, 330, 0.8 },
	},
}
local report = {}
for name, rows in LAYOUT do
	assert(not draft:FindFirstChild(name), name .. " is already in the draft")
	local set = Instance.new("Model")
	set.Name = name
	local lo, hi, count = Vector3.one * 1e9, Vector3.one * -1e9, 0
	for _, r in rows do
		local copy = coral[r[1]]:Clone()
		copy:ScaleTo(r[5])
		copy:PivotTo(CFrame.new(r[2], 0, r[3]) * CFrame.Angles(0, math.rad(r[4]), 0))
		copy.Parent = set
		for _, part in copy:GetChildren() do
			local c, s = part.CFrame, part.Size / 2
			local e = Vector3.new(math.abs(c.RightVector.X) * s.X + math.abs(c.LookVector.X) * s.Z, s.Y,
				math.abs(c.RightVector.Z) * s.X + math.abs(c.LookVector.Z) * s.Z)
			lo, hi, count = lo:Min(part.Position - e), hi:Max(part.Position + e), count + 1
		end
	end
	set.WorldPivot = CFrame.new()
	set.Parent = draft
	table.insert(report, ("%s parts %d from %s to %s"):format(name, count, tostring(lo), tostring(hi)))
end
return table.concat(report, "\n")
