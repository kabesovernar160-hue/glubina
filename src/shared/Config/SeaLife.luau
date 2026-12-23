--!strict
-- Fish and jellyfish around the boat. Only for looks and as a hint: fish flee from the
-- creature, so an empty sea means it is close. Each client draws its own.

export type Kind = { color: Color3, size: number }

local kinds: { Kind } = {
	{ color = Color3.fromRGB(196, 214, 216), size = 1.1 }, -- silver
	{ color = Color3.fromRGB(232, 168, 84), size = 0.85 }, -- amber
	{ color = Color3.fromRGB(104, 190, 184), size = 1.4 }, -- teal
	{ color = Color3.fromRGB(196, 214, 216), size = 0.8 },
}

return table.freeze({
	ModelsName = "SeaModels", -- in ReplicatedStorage, built by assets/sea
	Fish = "Fish", -- looks along -Z, 2 studs long
	JellyBell = "JellyBell",
	JellyParts = table.freeze({ "JellyBell", "JellyHeart", "JellyArms" }),

	Shoals = table.freeze(kinds),
	FishPerShoal = 13,
	SurfaceGap = 5, -- studs kept from the surface (Config/Driver.Camera.SurfaceY)

	-- Where a shoal appears, relative to the boat (it faces the bow): distance ahead, to the
	-- sides and up or down. Too far from the boat it is moved ahead again.
	AheadMin = 40,
	AheadMax = 125,
	Side = 48,
	Below = 16,
	Above = 24,
	LeaveDistance = 165,
	LeaveBehind = 85, -- the same behind the middle of the boat: nobody looks there
	LeaveVertical = 50, -- the same above and below
	RetryTime = 0.7, -- seconds between tries to find a free place
	FreeRadius = 9, -- studs of open water needed around it

	-- Movement, studs and seconds
	Speed = 5,
	PanicSpeed = 34,
	PanicTime = 3.5,
	Spread = Vector3.new(9, 4.5, 9), -- how wide a calm shoal is
	PanicSpread = 2.1,
	TurnSpeed = 0.9, -- how fast a shoal changes direction (per second)
	LookAhead = 24, -- rocks closer than this turn it away
	LookInterval = 0.3,
	HullGap = 6, -- studs kept from the hull box
	TailSpeed = 11,
	TailAngle = 0.3, -- radians

	-- The creature
	ScareDistance = 85, -- fish this close to it flee
	EmptyDistance = 150, -- while it is this close to the boat no new fish appear
	PingScare = 0.8, -- seconds of panic after a sonar ping

	Jellies = 6,
	JellySizeMin = 0.7,
	JellySizeMax = 1.9,
	JellyRise = 0.7, -- studs per second while the bell closes
	JellyPulse = 1.5, -- radians per second
	JellyMinDepth = 12, -- meters: none above this
	JellyColors = table.freeze({
		Color3.fromRGB(150, 196, 226),
		Color3.fromRGB(214, 150, 196),
		Color3.fromRGB(150, 226, 196),
	}),
})
