--!strict
-- Numbers and texts for the Mechanic role: battery, air, leaks, water, the power board.

return table.freeze({
	RoleId = "Mechanic",
	PostName = "PostMechanic", -- point in Submarine.Points
	PostRange = 9, -- studs: farther than this the power board closes
	EngineRoom = "Engine", -- when flooded, the engine gives half of its power
	FloodedEngineFactor = 0.5,

	-- Power board: each consumer takes 0..MaxUnits, all together at most TotalUnits.
	-- One unit is a share of 1 / TotalUnits.
	TotalUnits = 8,
	MaxUnits = 4,

	-- Battery, percent per second at normal supply (share 0.25)
	DrainBase = 0.03,
	DrainEngine = 0.15, -- at full speed
	DrainLights = 0.07, -- while the headlights are on
	DrainSonar = 0.02,
	DrainOxygen = 0.04,
	LowBattery = 20,

	-- Air, percent per second
	AirUse = 0.8, -- what the crew breathes
	AirSupply = 1, -- what the oxygen plant gives at normal supply
	LowAir = 35,

	-- Leaks
	FirstLeakDelay = 70, -- seconds after the start
	LeakIntervalShallow = 130, -- seconds between leaks by pressure near the surface
	LeakIntervalDeep = 65, -- and at LeakDeepDepth
	LeakDeepDepth = 200,
	LeakMinDepth = 15,
	MaxLeaks = 4,
	LeakHull = 0.22, -- hull percent per second for each open leak
	LeakWater = 0.02, -- room level per second for each open leak
	PumpWater = 0.012, -- how fast a room without leaks dries out
	RepairTime = 4, -- seconds to hold
	RepairTimeMechanic = 2, -- the mechanic is faster
	RepairRange = 9,
	-- A key of its own: only one prompt per key is shown, so a post would hide the leak. F is taken by
	-- the lights and the sonar mark.
	RepairKey = Enum.KeyCode.G,
	RepairGamepadKey = Enum.KeyCode.ButtonB,
	RepairHull = 2, -- hull percent restored by a repair

	-- Hitting rocks (DriverService reports the speed)
	ScrapeMinSpeed = 7, -- studs per second
	ScrapeHull = 0.9, -- hull percent for each stud per second above the limit
	ScrapeLeakSpeed = 13, -- a hit this fast opens a leak
	ScrapeCooldown = 3,

	-- Walking in water
	WalkSpeed = 16,
	WadeSpeed = 9, -- in a flooded room

	UpdateInterval = 0.25,

	-- Cabin visuals (client)
	WaterHeight = 4.2, -- studs at level 1
	WaterFloor = 0.05,
	WaterColor = Color3.fromRGB(38, 92, 104),
	AlarmColor = Color3.fromRGB(255, 60, 40),
	LeverAngle = 50, -- degrees from off to full
	BatteryCells = 5, -- charge bars on each battery
	Batteries = 3,

	InputPriority = 2100,

	Panel = table.freeze({
		Margin = 10,
		Column = 126,
		ColumnGap = 8,
		SegmentHeight = 20,
		Cap = 58,
	}),

	Texts = table.freeze({
		PromptBoard = "Распределить энергию",
		PromptLeak = "Заделать пробоину",
		Post = "Пост механика",
		LeakPlace = "Вода идёт в отсек",
		Title = "ЭНЕРГИЯ",
		Free = "СВОБОДНО: %d",
		Battery = "БАТАРЕЯ %d%%",
		Air = "ВОЗДУХ %d%%",
		Consumers = table.freeze({
			engine = "ДВИГАТЕЛЬ",
			lights = "ФАРЫ",
			sonar = "СОНАР",
			oxygen = "КИСЛОРОД",
		}),
		Close = "ОТОЙТИ",
	}),
	-- Order of the columns and of PowerLever1..4 in the cabin
	Order = table.freeze({ "engine", "lights", "sonar", "oxygen" }),
})
