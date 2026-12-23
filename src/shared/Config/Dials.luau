--!strict
-- Gauges on the walls of the cabin: which face each one has and what its needle shows.
-- Gauges are parts named Dial* in Workspace.Submarine with a SurfaceGui "Picture".

export type Face = "High" | "Low" | "Plain" | "Clock"
export type Dial = { face: Face, name: string, source: string, max: number }

local function dial(face: Face, name: string, source: string, max: number): Dial
	return table.freeze({ face = face, name = name, source = source, max = max })
end

return table.freeze({
	-- Cells of the decor sheet (assets/ui/decor.mjs)
	FaceSize = Vector2.new(164, 164),
	Faces = table.freeze({
		High = Vector2.new(688, 424), -- red at the end
		Low = Vector2.new(856, 424), -- red at the start
		Plain = Vector2.new(688, 592),
		Clock = Vector2.new(856, 592),
	}),
	Prefix = "Dial",
	PictureName = "Picture",

	-- Sources are computed in DialController. max: value at the end of the scale.
	Dials = table.freeze({
		-- Driver
		DialPressure = dial("High", "АТМ", "Depth", 260),
		DialTemp = dial("Plain", "°C", "Temperature", 20),
		DialCharge = dial("Low", "ЗАРЯД", "Battery", 100),
		DialOxygen = dial("Low", "O₂", "Air", 100),
		-- Sonar
		DialLeft = dial("Low", "ЗАРЯД", "Battery", 100),
		DialRight = dial("High", "ШУМ", "Noise", 100),
		-- Power board, above the levers
		DialPower1 = dial("Plain", "ТОК", "PowerEngine", 0.5),
		DialPower2 = dial("Plain", "ТОК", "PowerLights", 0.5),
		DialPower3 = dial("Plain", "ТОК", "PowerSonar", 0.5),
		DialPower4 = dial("Plain", "ТОК", "PowerOxygen", 0.5),
		-- Engine room
		DialEngine1 = dial("High", "ОБ/МИН", "Speed", 32),
		DialEngine2 = dial("High", "°C", "Heat", 1.4),
		DialBoiler = dial("High", "ПАР", "Heat", 1.5),
		DialManifold1 = dial("High", "АТМ", "Depth", 260),
		DialManifold2 = dial("High", "ВОДА", "Water", 1),
		-- Airlock
		DialTanks = dial("Low", "O₂", "Air", 100),
		DialCable = dial("Plain", "ТРОС", "Zero", 1),
		-- Both clocks show the time of the dive
		DialClock = dial("Clock", "", "Zero", 1),
	}),

	StartAngle = -130, -- degrees: where the scale starts and ends
	EndAngle = 130,
	Follow = 3, -- how fast needles follow the value (per second)
	Tremble = 1.1, -- degrees
	Interval = 1 / 20, -- seconds between updates
	Range = 34, -- studs: farther gauges are not updated
	MinStep = 0.35, -- degrees: smaller moves are not drawn

	SurfaceTemperature = 14, -- degrees Celsius
	TemperatureDrop = 0.055, -- degrees per meter
	MinTemperature = 3,
	HeatRate = 0.12, -- how fast the engine warms and cools (per second)
	HeatIdle = 0.35, -- heat of the engine while the boat stands still, 1 = full speed
})
