--!strict
-- Numbers and texts for the Driver zone (boat movement, depth, headlights). See CLAUDE.md.

return table.freeze({
	-- Player attribute Role value that may drive (see CrewService).
	RoleId = "Driver",
	-- Prototype: while nobody has a Role yet, anyone may drive.
	AllowAnyoneWithoutRoles = true,

	-- Server simulation
	MaxSpeed = 16, -- studs per second at full throttle and nominal engine power
	ReverseFactor = 0.5, -- reverse is slower than forward
	Acceleration = 6, -- studs per second squared
	TurnRate = 35, -- degrees per second
	VerticalSpeed = 5, -- meters per second
	NominalPowerShare = 0.25, -- engine power share that gives full speed
	MaxPowerFactor = 2, -- extra engine power makes the boat up to this much faster
	UpdateInterval = 0.1, -- seconds between attribute writes

	-- Collisions: the hull is a box this big (studs), centered this high above the cabin floor.
	HullSize = Vector3.new(16, 11, 42),
	HullCenterHeight = 5,
	ClimbStep = 0.5, -- studs: when a low bump blocks the way, the hull rises in these steps
	MaxClimb = 4, -- studs: highest bump the hull climbs over by itself
	-- Models inside Workspace.World the boat cannot pass through. Everything else is passable.
	SolidGroups = table.freeze({ "Seabed", "Cliffs", "Rocks", "Pier", "Props" }),

	-- Client
	WorldName = "World", -- Workspace Model with everything outside the cabin (must be a Model)
	Smoothing = 10, -- how fast the client catches up with server values (per second)
	HideInsideMaxSize = 120, -- passable world parts (not SolidGroups) up to this size hide when they enter the cabin
	HeadlightTag = "Headlight", -- CollectionService tag on Light instances in the cabin

	-- Underwater light by depth (meters). The client blends between neighbours.
	DepthLight = table.freeze({
		{
			depth = 0,
			brightness = 2,
			ambient = Color3.fromRGB(40, 44, 50),
			outdoor = Color3.fromRGB(70, 120, 140),
			density = 0.38,
			color = Color3.fromRGB(60, 140, 160),
			decay = Color3.fromRGB(20, 60, 80),
		},
		{
			depth = 100,
			brightness = 1.1,
			ambient = Color3.fromRGB(30, 34, 40),
			outdoor = Color3.fromRGB(38, 72, 92),
			density = 0.46,
			color = Color3.fromRGB(30, 95, 120),
			decay = Color3.fromRGB(10, 35, 55),
		},
		{
			depth = 200,
			brightness = 0.45,
			ambient = Color3.fromRGB(22, 24, 30),
			outdoor = Color3.fromRGB(16, 30, 42),
			density = 0.55,
			color = Color3.fromRGB(14, 48, 66),
			decay = Color3.fromRGB(5, 16, 30),
		},
		{
			depth = 1000,
			brightness = 0.08,
			ambient = Color3.fromRGB(16, 16, 20),
			outdoor = Color3.fromRGB(5, 8, 12),
			density = 0.66,
			color = Color3.fromRGB(5, 14, 22),
			decay = Color3.fromRGB(2, 4, 8),
		},
	}),
	InputPriority = 2000, -- above default player controls, so WASD steers instead of walking

	Keys = table.freeze({
		Forward = Enum.KeyCode.W,
		Back = Enum.KeyCode.S,
		Left = Enum.KeyCode.A,
		Right = Enum.KeyCode.D,
		Rise = Enum.KeyCode.E,
		Dive = Enum.KeyCode.Q,
		Lights = Enum.KeyCode.F,
	}),

	Gamepad = table.freeze({
		Forward = Enum.KeyCode.ButtonR2,
		Back = Enum.KeyCode.ButtonL2,
		Left = Enum.KeyCode.DPadLeft,
		Right = Enum.KeyCode.DPadRight,
		Rise = Enum.KeyCode.ButtonR1,
		Dive = Enum.KeyCode.ButtonL1,
		Lights = Enum.KeyCode.ButtonY,
	}),

	-- Player-facing button texts (Russian)
	Texts = table.freeze({
		Forward = "Вперёд",
		Back = "Назад",
		Left = "◀",
		Right = "▶",
		Rise = "Всплыть",
		Dive = "Погрузиться",
		Lights = "Фары",
	}),

	ButtonSize = Vector2.new(88, 64), -- pixels, big enough for a thumb
})
