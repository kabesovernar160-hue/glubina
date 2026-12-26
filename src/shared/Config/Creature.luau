--!strict
-- The first creature: Слухач. Blind, comes to noise, afraid of the headlights.
-- The server moves it in world coordinates (CreatureService), each client draws it.

return table.freeze({
	FolderName = "Creatures", -- in ReplicatedStorage, one Configuration per creature
	ModelsName = "CreatureModels", -- in ReplicatedStorage, built in Studio
	Id = "Listener",
	-- Attributes on the Configuration
	PositionAttribute = "Position", -- Vector3, world
	StateAttribute = "State", -- string: Hidden, Roam, Search, Hunt, Flee

	-- Speed by state, studs per second. The boat makes 16.
	Speed = table.freeze({ Roam = 8, Search = 12, Hunt = 19, Flee = 26 }),
	TurnRate = 1.6, -- how fast it changes direction (per second)
	Radius = 9, -- studs kept from rocks
	LookAhead = 22,
	HullGap = 18, -- studs kept between its neck and the hull box (the head is 17 long)
	BodyGap = 7, -- the same for the body (client)

	-- Hearing. Loudness at the creature = noise of the boat - distance * Falloff.
	HearFalloff = 0.16,
	HearMin = 4, -- quieter than this it hears nothing
	AlertGain = 0.4, -- alert per second for each point of loudness (times danger)
	AlertFade = 8, -- alert lost per second in silence
	PingAlert = 42, -- alert added by every sonar ping (times danger)
	PingRange = 420, -- studs: how far it hears a ping
	SearchAt = 25, -- alert that makes it come and look
	HuntAt = 100, -- alert that makes it attack
	LoseAt = 20, -- a hunt ends below this
	SearchError = 60, -- studs: how wrong its guess is when it barely hears

	-- Before an attack it circles the boat, so the crew can fall silent or turn the lights on it.
	StalkTime = 11, -- seconds at danger 1; more danger, less time
	StalkMin = 6,
	StalkMax = 14,
	StalkDistance = 62, -- studs from the hull
	StalkSpeed = 17,

	-- Attack
	HitDistance = 20, -- studs from its head to the hull box
	HitHull = 11, -- percent
	HitLeaks = 1,
	RetreatTime = 16, -- seconds it stays away after a hit

	-- Divers outside. It hears one who swims; one who keeps still is lost to it.
	DiverHearRange = 95, -- studs
	DiverLoudSpeed = 5, -- studs per second: slower than this is silent
	DiverAlert = 13, -- alert per second for a loud diver close by (times danger)
	DiverForget = 2.5, -- seconds of silence before it turns back to the boat
	DiverHullSafe = 9, -- studs from the hull: closer than this it cannot reach the diver
	DiverHitDistance = 15,
	DiverStalk = 5, -- seconds of circling before it goes for a diver

	-- Light
	LightAngle = 26, -- degrees from the bow
	LightRange = 150, -- studs at normal power
	LightTime = 1.4, -- seconds in the beam before it flees
	LightTimeKnown = 0.6, -- when the crew has scanned it
	ScareTime = 22, -- seconds it stays away

	NearDistance = 120, -- message "something moves" when it first comes this close
	UpdateInterval = 0.1,

	-- Where it wanders (inside the canyon) and hides before the dive starts
	Waypoints = table.freeze({
		Vector3.new(-10, -50, -330),
		Vector3.new(15, -45, -380),
		Vector3.new(-25, -65, -420),
		Vector3.new(10, -85, -470),
		Vector3.new(-5, -100, -520),
		Vector3.new(0, -115, -560),
		Vector3.new(8, -110, -610),
		Vector3.new(0, -130, -650),
		Vector3.new(0, -150, -700),
		Vector3.new(10, -100, -760),
		Vector3.new(-50, -60, -700),
		Vector3.new(-40, -50, -620),
		Vector3.new(40, -50, -540),
		Vector3.new(-30, -40, -470),
	}),

	-- Drawing (client)
	Smoothing = 6,
	BodyParts = 13, -- Body1..Body13 follow the head
	SegmentGap = 5.4, -- studs between them
	SwayAngle = 0.17, -- radians
	SwaySpeed = 2.6,
	DrawDistance = 420,
})
