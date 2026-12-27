--!strict
-- Numbers and texts for the Driver zone (boat movement, depth, headlights). See CLAUDE.md.

return table.freeze({
	-- Player attribute Role value that may drive (see CrewService).
	RoleId = "Driver",
	-- Only a player sitting in this Seat (inside Workspace.Submarine) drives the boat.
	DriverSeatName = "DriverSeat",

	-- Server simulation
	MaxSpeed = 16, -- studs per second at full throttle and nominal engine power
	ReverseFactor = 0.5, -- reverse is slower than forward
	Acceleration = 6, -- studs per second squared
	TurnRate = 35, -- degrees per second
	VerticalSpeed = 5, -- meters per second
	NominalPowerShare = 0.25, -- engine power share that gives full speed
	MaxPowerFactor = 2, -- extra engine power makes the boat up to this much faster
	UpdateInterval = 0.1, -- seconds between attribute writes

	-- Collisions: the whole boat (hull, sail, tail) is a box this big (studs), its center
	-- this high above the cabin floor and this far back along +Z.
	HullSize = Vector3.new(22, 30, 111),
	HullCenterHeight = 8,
	HullCenterBack = 6,
	ClimbStep = 0.5, -- studs: when a low bump blocks the way, the hull rises in these steps
	MaxClimb = 4, -- studs: highest bump the hull climbs over by itself
	TurnMargin = 1, -- studs cut from every side of the hull box when checking a turn, so grazing a wall is fine
	TurnSlide = 0.6, -- studs the hull slides along a wall for one step of a turn
	NoRoomAfter = 0.8, -- seconds the wheel is held in vain before the driver gets a hint
	NoRoomRepeat = 8, -- seconds between hints
	NoRoomDepth = 6, -- meters: deeper than this the hint is to rise, above it to back off
	MaxPenetration = 10, -- studs: how deep into the hull box the check looks (less than half of its width)
	-- Models inside Workspace.World the boat cannot pass through. Everything else is passable.
	SolidGroups = table.freeze({ "Seabed", "Cliffs", "Rocks", "Pier", "Props" }),

	-- Client
	WorldName = "World", -- Workspace Model with everything outside the cabin (must be a Model)
	Smoothing = 10, -- how fast the client catches up with server values (per second)
	MinShift = 0.0005, -- studs, meters or degrees: the world is not redrawn for less
	HideInsideMaxSize = 120, -- passable world parts (not SolidGroups) up to this size hide when they enter the cabin
	HeadlightTag = "Headlight", -- CollectionService tag on Light instances in the cabin
	PropellerName = "Propeller", -- Model in Submarine.Exterior that spins with the speed
	PropellerSpin = 0.6, -- radians per second for each stud per second of speed
	WakeTag = "PropWake", -- ParticleEmitters that bubble while the boat moves
	WakeRate = 30, -- particles per second at full speed

	-- Outside view (CameraController)
	ExteriorName = "Exterior", -- Model in Submarine: the hull seen from outside, hidden while inside
	Camera = table.freeze({
		Key = Enum.KeyCode.C,
		GamepadKey = Enum.KeyCode.ButtonX,
		Target = Vector3.new(0, 8, 4), -- point the camera orbits, in cabin coordinates
		Distance = 110,
		MinPitch = -35, -- degrees
		MaxPitch = 60,
		StartYaw = 210,
		StartPitch = 15,
		KeySpeed = 90, -- degrees per second for arrow keys and the gamepad stick
		DragSpeed = 0.35, -- degrees per pixel of mouse or finger drag
		IdleSpin = 4, -- degrees per second while nobody touches the camera
		MinDistance = 42, -- never closer than this to the boat (it is ~110 studs long)
		ReturnSpeed = 1.5, -- how fast the camera moves back after an obstacle (per second)
		SpawnOffset = Vector3.new(0, 4, 10), -- first view after spawning: from behind the back, towards the bow
		WallGap = 2, -- studs kept between the camera and rocks or the sea surface
		SurfaceY = 13, -- world Y of the sea surface
	}),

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

	-- Hold actions steer while held; press actions fire once.
	Keys = table.freeze({
		ThrottleUp = Enum.KeyCode.W,
		ThrottleDown = Enum.KeyCode.S,
		TurnLeft = Enum.KeyCode.A,
		TurnRight = Enum.KeyCode.D,
		Rise = Enum.KeyCode.E,
		Dive = Enum.KeyCode.Q,
		Lights = Enum.KeyCode.F,
	}),

	Gamepad = table.freeze({
		ThrottleUp = Enum.KeyCode.DPadUp,
		ThrottleDown = Enum.KeyCode.DPadDown,
		TurnLeft = Enum.KeyCode.DPadLeft,
		TurnRight = Enum.KeyCode.DPadRight,
		Rise = Enum.KeyCode.ButtonR1,
		Dive = Enum.KeyCode.ButtonL1,
		Lights = Enum.KeyCode.ButtonY,
	}),

	-- Engine order telegraph, top to bottom. The driver picks a step; it stays until changed.
	Telegraph = table.freeze({
		table.freeze({ value = 1, label = "ПОЛНЫЙ" }),
		table.freeze({ value = 0.5, label = "МАЛЫЙ" }),
		table.freeze({ value = 0, label = "СТОП" }),
		table.freeze({ value = -0.5, label = "МАЛЫЙ\nНАЗАД" }),
		table.freeze({ value = -1, label = "ПОЛНЫЙ\nНАЗАД" }),
	}),
	TelegraphStop = 3, -- index of the stop step

	-- Player-facing texts (Russian)
	Texts = table.freeze({
		Lights = "ФАРЫ",
		Exit = "ВСТАТЬ",
		View = "СНАРУЖИ",
		ViewBack = "САЛОН",
		Speed = "%d м/с",
		Course = "МЕТКА АКУСТИКА: %d м",
		CourseDeeper = "МЕТКА АКУСТИКА: %d м, глубже на %d м",
		CourseHigher = "МЕТКА АКУСТИКА: %d м, выше на %d м",
		Cardinals = table.freeze({ [0] = "С", [90] = "В", [180] = "Ю", [270] = "З" }),
	}),

	-- Console sizes (pixels at scale 1). Fonts and colors: Config/UiStyle.
	Panel = table.freeze({
		Margin = 10, -- from the screen edges
		PlateHeight = 136,
		Wheel = 184,
		TelegraphDial = 210,
		DepthDial = 164,
		CapTurn = 76,
		CapDepth = 64,
		CapSmall = 58, -- stand up, view
		CompassWidth = 330,
		CompassHeight = 46,
		CompassPixelsPerDegree = 3,
		TelegraphStepAngle = 48, -- degrees between telegraph sectors (as drawn on the dial)
		WheelTurnAngle = 70, -- degrees the wheel turns while a turn button is held
		CourseSameDepth = 8, -- meters: closer than this counts as the same depth
		DepthPerTurn = 100, -- meters for one full turn of the depth needle
	}),
})
