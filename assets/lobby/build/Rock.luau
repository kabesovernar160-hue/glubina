-- The grotto and the water, as Terrain: the lobby never moves, so Terrain is fine here.
local V = Vector3.new
local T = workspace.Terrain
local M = Enum.Material
T:Clear()
local CX, CZ, AX, AZ = -45, -72, 196, 140
local LO, HI = V(-268, -32, -236), V(176, 104, 100)
local RES = 4
local rng = Random.new(41)
local noise = math.noise

-- Icicles of rock under the roof: x, z, radius, length
local spikes = {}
for _ = 1, 42 do
	local x, z = rng:NextNumber(-215, 125), rng:NextNumber(-195, 18)
	table.insert(spikes, { x, z, rng:NextNumber(5, 10), rng:NextNumber(12, 34) })
end
local GATE = { x = -20, r = 32, y = 8 } -- the tunnel out to sea in the far wall

-- How deep the point is in the rock, studs; below zero is open air.
local function depth(x, y, z)
	local px, pz = x - CX, z - CZ
	local r = math.sqrt(px * px + pz * pz) + 1e-3
	local c, s = px / r, pz / r
	local edge = (math.abs(c / AX) ^ 3.4 + math.abs(s / AZ) ^ 3.4) ^ (-1 / 3.4)
	-- shelves: the wall steps in and out with height, wide folds along the wall
	local fold = math.abs(noise(x / 52, 3.1, z / 52)) * 30
	local shelf = noise(x / 34, math.floor(y / 11 + noise(x / 40, z / 40) * 2) * 0.73, z / 34) * 13
	local chip = noise(x / 11, y / 11, z / 11) * 5
	local wall = r - edge + fold + shelf + chip
	-- keep the quay, the balcony and the shop free of rock
	if z > -6 and y < 50 then
		wall = math.max(wall - 40, math.max(z - 61 - chip, x - 133 - chip, -198 - x - chip))
	end
	local k = math.clamp(r / edge, 0, 1)
	local roof = 84 - 34 * k ^ 3 + noise(x / 38, 9.2, z / 38) * 16 + noise(x / 13, 2.2, z / 13) * 6
	for _, q in spikes do
		local d = math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2)
		if d < q[3] then
			roof -= q[4] * (1 - d / q[3]) ^ 1.3
		end
	end
	local rock = math.max(wall, y - roof)
	-- the tunnel
	if z < -120 then
		local d = math.sqrt((x - GATE.x) ^ 2 + (y - GATE.y) ^ 2 * 1.15)
		rock = math.min(rock, d - GATE.r + chip * 0.5)
	end
	return rock
end

local size = (HI - LO) / RES
local SX, SY, SZ = size.X, size.Y, size.Z
local STEP = 16
local solids = 0
for x0 = 0, SX - 1, STEP do
	local nx = math.min(STEP, SX - x0)
	local mat, sol, liq = {}, {}, {}
	for i = 1, nx do
		mat[i], sol[i], liq[i] = {}, {}, {}
		local x = LO.X + (x0 + i - 0.5) * RES
		for j = 1, SY do
			mat[i][j], sol[i][j], liq[i][j] = {}, {}, {}
			local y = LO.Y + (j - 0.5) * RES
			for k = 1, SZ do
				local z = LO.Z + (k - 0.5) * RES
				local d = depth(x, y, z)
				local o = math.clamp(d / RES + 0.5, 0, 1)
				if d > 54 or (y < -26 and d < 0) then
					o = if d > 54 then 0 else 1 -- hollow behind the wall; a floor under the water
				end
				local m = M.Air
				if o > 0 then
					local tone = noise(x / 27, y / 15, z / 27)
					m = if y < 4 + tone * 6 then M.Basalt else M.Slate
					solids += 1
				end
				mat[i][j][k] = m
				sol[i][j][k] = o
				liq[i][j][k] = if y < 0 and d < 6 and z < 2 then 1 else 0
			end
		end
	end
	local a = LO + V(x0 * RES, 0, 0)
	local region = Region3.new(a, a + V(nx * RES, SY * RES, SZ * RES))
	T:WriteVoxelChannels(region, RES, { SolidMaterial = mat, SolidOccupancy = sol, LiquidOccupancy = liq })
	task.wait()
end
T:SetMaterialColor(M.Basalt, Color3.fromHex("2b3539"))
T:SetMaterialColor(M.Slate, Color3.fromHex("4a565b"))
T.WaterColor = Color3.fromHex("0d3b42")
T.WaterTransparency = 0.2
T.WaterReflectance = 0.35
T.WaterWaveSize = 0.08
T.WaterWaveSpeed = 6
return `rock voxels {solids}`
