--!strict
-- Submarine numbers. All tuning values for the shared sub state live here.

return table.freeze({
	-- Name of the submarine model in Workspace (built in Studio via Team Create).
	ModelName = "Submarine",

	MaxDepth = 6000,
	StartDepth = 0,

	BatteryMax = 100,
	HullMax = 100,
	NoiseMax = 100,

	-- Share of energy per consumer. SubStateService normalizes the sum to 1.
	DefaultPower = table.freeze({
		engine = 0.25,
		lights = 0.25,
		sonar = 0.25,
		oxygen = 0.25,
	}),
})
