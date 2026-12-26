--!strict
-- Numbers and texts for the Diver role: the scan, the suit, swimming outside, the line.

return table.freeze({
	RoleId = "Diver",
	PostName = "PostDiver", -- point in Submarine.Points
	PostRange = 8, -- studs: walking away breaks the scan
	ScanRange = 130, -- studs from the boat to the creature
	ScanTime = 9, -- seconds in total; progress stays between tries
	ScanAttribute = "ScanProgress", -- 0..1 on the point, for the screen
	OutsideScanRange = 60, -- studs: a diver this close to the creature scans it without the post

	-- Attributes on the Player, set by DiverService
	OutsideAttribute = "Outside", -- boolean: swims outside in the suit
	AirAttribute = "SuitAir", -- 0..AirMax
	CarriedAttribute = "Carried", -- how many spare parts the diver holds
	SideAttribute = "HatchSide", -- index in Hatches: where the line is fixed

	AirlockName = "Airlock", -- point in Submarine.Points with the way out
	AirlockRange = 6,
	AirlockRoom = "Airlock",
	MaxDivers = 2,
	MaxExitSpeed = 2, -- studs per second: the boat must almost stand still
	ExitTime = 1.2, -- seconds to hold the button
	Fade = 0.45, -- seconds of dark on the way through the airlock

	-- Hatches in the hull, cabin coordinates; the diver appears Clear studs in front of one.
	Hatches = table.freeze({
		table.freeze({ position = Vector3.new(11.6, 5.9, 32.7), out = Vector3.xAxis }),
		table.freeze({ position = Vector3.new(-11.6, 5.9, 32.7), out = -Vector3.xAxis }),
	}),
	Clear = 6, -- studs from the hatch where the diver appears
	ClearRadius = 3, -- studs of open water needed there
	HatchRange = 12, -- studs: how close the diver must be to go in
	InsidePosition = Vector3.new(-1, 3.5, 28), -- where the diver stands after the airlock

	-- Air of the suit
	AirMax = 100,
	AirTime = 85, -- seconds a full suit lasts
	RoleAirFactor = 0.75, -- the explorer breathes slower
	AirRefill = 14, -- per second, inside the boat
	AirLow = 40, -- first warning
	AirDanger = 15, -- last warning
	RefillBoatAir = 0.03, -- boat air spent for each unit of suit air
	BlackoutBoatAir = 14, -- boat air lost when the crew pulls an unconscious diver in

	HitAir = 30, -- suit air lost when the creature hits the diver

	-- The line between the diver and the boat
	Line = 80, -- studs
	LinePull = 4, -- how hard it pulls back (studs per second for each stud over)
	LineSlack = 30, -- studs over the length before the server brings the diver back in
	TowSpeed = 4, -- studs per second of the boat: faster than this the driver is warned
	WarnRepeat = 10, -- seconds between warnings

	-- Swimming (client)
	SwimSpeed = 13, -- studs per second
	SwimVertical = 9,
	SwimAcceleration = 5, -- how fast the speed follows the stick (per second)
	TurnResponse = 14,
	SurfaceY = 9, -- world Y the diver cannot rise above
	CameraZoom = 16, -- studs, the farthest view
	LampRange = 60,
	LampAngle = 62,
	LampBrightness = 2.2,
	InputPriority = 1900,
	Keys = table.freeze({
		Rise = Enum.KeyCode.Space,
		Sink = Enum.KeyCode.Q,
		Pull = Enum.KeyCode.One,
		Danger = Enum.KeyCode.Two,
		Found = Enum.KeyCode.Three,
	}),
	Gamepad = table.freeze({
		Rise = Enum.KeyCode.ButtonR1,
		Sink = Enum.KeyCode.ButtonL1,
		Pull = Enum.KeyCode.DPadLeft,
		Danger = Enum.KeyCode.DPadUp,
		Found = Enum.KeyCode.DPadRight,
	}),

	-- Simple shapes that stand for the hull while this client swims: axis along Z.
	HullShapes = table.freeze({
		table.freeze({ shape = "Cylinder", size = Vector3.new(81, 20.6, 20.6), position = Vector3.new(0, 5, 0) }),
		table.freeze({ shape = "Cylinder", size = Vector3.new(8, 14, 14), position = Vector3.new(0, 5, -44) }),
		table.freeze({ shape = "Cylinder", size = Vector3.new(12, 14, 14), position = Vector3.new(0, 5, 46) }),
		table.freeze({ shape = "Cylinder", size = Vector3.new(9, 7, 7), position = Vector3.new(0, 5, 56) }),
		table.freeze({ shape = "Block", size = Vector3.new(8, 9, 21), position = Vector3.new(0, 18, -12.4) }),
		table.freeze({ shape = "Block", size = Vector3.new(7.4, 9, 18), position = Vector3.new(0, 19, 23.2) }),
	}),

	-- Models in ReplicatedStorage (assets/diver)
	ModelsName = "DiverModels",
	HelmetHead = 1.2, -- studs: the head height the helmet is made for
	LineWidth = 0.08, -- studs
	LineColor = Color3.fromRGB(148, 116, 66),

	MarkMargin = 120, -- pixels: the hatch mark stays this far from the edge of the screen
	-- Quick signals for crews without voice chat; the texts are DiverSignal<name> messages.
	Signals = table.freeze({ "Pull", "Danger", "Found" }),
	SignalPause = 2, -- seconds between signals

	Panel = table.freeze({ Width = 312, Height = 86, Margin = 10, Cap = 72, SignalCap = 58, SignalGap = 96 }),

	Texts = table.freeze({
		Prompt = "Сканировать существо",
		Post = "Пост исследователя",
		Scanning = "СКАНЕР %d%%",
		ExitPrompt = "Надеть скафандр и выйти",
		Airlock = "Шлюз",
		EnterPrompt = "Войти в шлюз",
		Air = "КИСЛОРОД",
		Carried = "ДЕТАЛИ %d / %d",
		Line = "ТРОС %d / %d м",
		Hatch = "%d м",
		Rise = "ВВЕРХ",
		Sink = "ВНИЗ",
		Pull = "ТЯНИТЕ",
		Danger = "ОПАСНО",
		Found = "НАШЁЛ",
	}),
})
