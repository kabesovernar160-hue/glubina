--!strict
-- The way down between two zones: the boat sinks by itself through a dark shaft while the
-- map changes. The crew has these seconds to patch leaks and to build upgrades.

return table.freeze({
	Time = 90, -- seconds in the shaft
	Speed = 12, -- studs per second that the walls pass by
	SlowTime = 8, -- seconds at the end in which the boat slows down

	-- The way down begins when the boat is this close to the exit (studs, seen from above)
	-- and not higher than this above it.
	ExitRange = 60,
	ExitAbove = 70,
	DiverRepeat = 8, -- seconds between reminders to bring the diver in
	RestAfter = 14, -- seconds after the start: a hint what to do meanwhile
	CreakAt = table.freeze({ 6, 31, 58, 77 }), -- seconds: the hull groans

	-- The dark curtain that hides the change of the map
	CurtainClose = 1.2, -- seconds; the server changes the map after CurtainHold
	CurtainHold = 1.6,
	CurtainOpen = 2.5,
	CurtainMax = 12, -- seconds: opens even if the map is late

	-- Walls of the shaft (client): rings of rock above the new map
	Bottom = 70, -- world Y of the lowest ring
	Rings = 13, -- how many are drawn at once
	RingStep = 38, -- studs between them
	Slabs = 11, -- rocks in a ring
	Radius = 158, -- studs from the middle to the rocks: the outside camera needs 110
	SlabSize = Vector3.new(112, 58, 40),
	DrawDistance = 260, -- studs up and down from the boat
	Color = Color3.fromRGB(44, 54, 60),
	GlowColors = table.freeze({
		Color3.fromRGB(70, 226, 206),
		Color3.fromRGB(92, 170, 255),
		Color3.fromRGB(170, 236, 130),
	}),
	GlowsPerRing = 7,
	-- It is as dark there as at this depth (meters, Config/Driver.DepthLight), until so many
	-- studs are left to the map.
	LightDepth = 1000,
	LightFrom = 110,
	-- The haze glows blue in the daytime sky of the place, so in the shaft it is night. Close to
	-- the map the hour runs through a dawn back to the day (share of LightFrom left at Dawn).
	Night = 5.5,
	Dawn = 6.6,
	DawnShare = 0.3,
})
