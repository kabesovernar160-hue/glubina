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

	-- Client
	WorldName = "World", -- Workspace Model with everything outside the cabin (must be a Model)
	Smoothing = 10, -- how fast the client catches up with server values (per second)
	HeadlightTag = "Headlight", -- CollectionService tag on Light instances in the cabin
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
