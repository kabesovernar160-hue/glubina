--!strict
-- Submarine numbers. All tuning values for the shared sub state live here.

return table.freeze({
	-- Name of the submarine model in Workspace (built in Studio via Team Create).
	ModelName = "Submarine",

	-- World scale: Workspace.World is built at this many studs per meter of depth.
	StudsPerMeter = 1,

	MaxDepth = 6000,
	StartDepth = 0,

	BatteryMax = 100,
	HullMax = 100,
	NoiseMax = 100,
	AirMax = 100,

	-- Rooms of the boat from the bow: names of the boxes in Submarine.Compartments.
	Rooms = table.freeze({ "Bridge", "Living", "Engine", "Airlock" }),
	-- A room with this much water (0..1) stops the posts inside it.
	FloodedAt = 0.6,

	-- Share of energy per consumer: 0.25 is the normal supply. The sum is never above 1.
	DefaultPower = table.freeze({
		engine = 0.25,
		lights = 0.25,
		sonar = 0.25,
		oxygen = 0.25,
	}),
})
