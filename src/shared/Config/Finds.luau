--!strict
-- What lies outside: crates with spare parts and air plants. The server drops every place
-- down onto the seabed, so the map may change under them. World coordinates (Workspace.World).

export type Kind = "Crate" | "AirPlant"
export type Place = { kind: Kind, position: Vector3 }

local places: { Place } = {
	-- On the way to the first signal and around it
	{ kind = "Crate", position = Vector3.new(-12, -10, -150) },
	{ kind = "AirPlant", position = Vector3.new(4, -10, -172) },
	{ kind = "Crate", position = Vector3.new(12, -15, -196) },
	{ kind = "Crate", position = Vector3.new(-18, -15, -214) },
	{ kind = "AirPlant", position = Vector3.new(-6, -15, -236) },
	{ kind = "Crate", position = Vector3.new(30, -20, -232) },
	-- Between the signals
	{ kind = "Crate", position = Vector3.new(-14, -40, -330) },
	{ kind = "AirPlant", position = Vector3.new(6, -50, -400) },
	{ kind = "Crate", position = Vector3.new(16, -80, -462) },
	-- Around the second signal
	{ kind = "Crate", position = Vector3.new(-20, -125, -536) },
	{ kind = "AirPlant", position = Vector3.new(-4, -125, -556) },
	{ kind = "Crate", position = Vector3.new(4, -125, -588) },
	{ kind = "Crate", position = Vector3.new(-30, -125, -580) },
	{ kind = "Crate", position = Vector3.new(24, -125, -548) },
	-- Around the third signal
	{ kind = "AirPlant", position = Vector3.new(4, -165, -664) },
	{ kind = "Crate", position = Vector3.new(-24, -165, -672) },
	{ kind = "Crate", position = Vector3.new(10, -165, -690) },
	{ kind = "Crate", position = Vector3.new(-34, -165, -706) },
	{ kind = "Crate", position = Vector3.new(-4, -165, -724) },
}

return table.freeze({
	FolderName = "Finds", -- in ReplicatedStorage, one Configuration per place
	KindAttribute = "Kind",
	PositionAttribute = "Position", -- Vector3, world, on the ground
	ReadyAttribute = "Ready", -- boolean: can be taken now
	AmountAttribute = "Amount", -- spare parts in a crate

	Places = table.freeze(places),
	Crates = 9, -- crates in one dive, chosen at random; every plant is always there
	DropFrom = 6, -- studs above the place where the search for the ground starts
	DropDepth = 90,

	CrateMin = 1, -- spare parts in one crate
	CrateMax = 2,
	CarryMax = 4, -- spare parts one diver can hold

	PlantAir = 45, -- suit air from one plant
	PlantRegrow = 70, -- seconds

	Range = 10, -- studs: how close the diver must be
	ServerRange = 18, -- the same with the network delay
	CollectTime = 0.8, -- seconds to hold

	-- Client
	DrawDistance = 260,
	BeaconBlink = 2.4, -- radians per second
	EmptyColor = Color3.fromRGB(46, 66, 64), -- bulbs of a plant without air

	Texts = table.freeze({
		Crate = "Ящик с деталями",
		CrateAction = "Забрать",
		AirPlant = "Воздушник",
		PlantAction = "Вдохнуть",
	}),
})
