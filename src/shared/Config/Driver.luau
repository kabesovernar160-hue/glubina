--!strict
-- Numbers and texts for the Driver zone (boat movement, depth, headlights). See CLAUDE.md.

return table.freeze({
	-- Player attribute Role value that may drive (see CrewService).
	RoleId = "Driver",
	-- Prototype: while nobody has a Role yet, anyone may drive.
	AllowAnyoneWithoutRoles = true,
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
	HullSize = Vector3.new(22, 30, 78),
	HullCenterHeight = 8,
	HullCenterBack = 6,
	ClimbStep = 0.5, -- studs: when a low bump blocks the way, the hull rises in these steps
	MaxClimb = 4, -- studs: highest bump the hull climbs over by itself
	-- Models inside Workspace.World the boat cannot pass through. Everything else is passable.
	SolidGroups = table.freeze({ "Seabed", "Cliffs", "Rocks", "Pier", "Props" }),

	-- Client
	WorldName = "World", -- Workspace Model with everything outside the cabin (must be a Model)
	Smoothing = 10, -- how fast the client catches up with server values (per second)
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
		Distance = 80,
		MinPitch = -35, -- degrees
		MaxPitch = 60,
		StartYaw = 210,
		StartPitch = 15,
		KeySpeed = 90, -- degrees per second for arrow keys and the gamepad stick
		DragSpeed = 0.35, -- degrees per pixel of mouse or finger drag
		IdleSpin = 4, -- degrees per second while nobody touches the camera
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

	-- Player-facing texts (Russian): icon and caption for each control
	Buttons = table.freeze({
		Forward = table.freeze({ icon = "▲", caption = "ХОД" }),
		Back = table.freeze({ icon = "▼", caption = "НАЗАД" }),
		Left = table.freeze({ icon = "◀", caption = "" }),
		Right = table.freeze({ icon = "▶", caption = "" }),
		Rise = table.freeze({ icon = "⏫", caption = "ВСПЛЫТЬ" }),
		Dive = table.freeze({ icon = "⏬", caption = "ГЛУБЖЕ" }),
		Lights = table.freeze({ icon = "💡", caption = "ФАРЫ" }),
	}),
	Texts = table.freeze({
		Title = "ПУЛЬТ ВОДИТЕЛЯ",
		Status = "%d м · ход %d · курс %03d°",
		View = "ВИД",
		ViewIcon = "🎥",
		ViewBack = "САЛОН",
		Hint = "Сядь в кресло водителя, чтобы вести лодку",
	}),

	-- Pult look
	ButtonSize = 62, -- pixels, square buttons big enough for a thumb
	ButtonGap = 8,
	Colors = table.freeze({
		Panel = Color3.fromRGB(8, 18, 26),
		PanelStroke = Color3.fromRGB(70, 190, 220),
		Button = Color3.fromRGB(18, 42, 56),
		ButtonPressed = Color3.fromRGB(40, 120, 150),
		ButtonStroke = Color3.fromRGB(90, 200, 230),
		Depth = Color3.fromRGB(14, 50, 52),
		LightsOn = Color3.fromRGB(230, 170, 60),
		Icon = Color3.fromRGB(225, 245, 255),
		Caption = Color3.fromRGB(140, 200, 220),
	}),
})
