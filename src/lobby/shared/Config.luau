--!strict
-- All numbers and texts of the lobby (separate place, see docs/Lobby.md).

return table.freeze({
	GamePlaceId = 103335868152603, -- the place with the dive itself
	CrewSize = 4,

	-- Seconds. The countdown starts with the first player aboard.
	WaitTime = 25,
	FullTime = 5, -- when the crew is full
	DiveTime = 7, -- hatch closed, the boat goes down, then the teleport
	TeleportTimeout = 25,
	AwayTime = 6, -- the berth stands empty
	RiseTime = 5,
	TeleportTries = 3,
	RetryDelay = 2,

	-- Who leaves the boat stands behind its square: from the middle of the square, studs.
	ExitOffset = Vector3.new(-3, 1, 9),
	ExitSpacing = 2.5,
	SquareOpen = Color3.fromHex("28c8b4"),
	SquareClosed = Color3.fromHex("d8402c"),

	PromptDistance = 11,
	PromptHold = 0.25,

	-- The boat on its way down: studs from the berth and the angle of the bow.
	DiveBack = 30,
	DiveDepth = 30,
	DivePitch = 5,
	GangwaySlide = 12,
	GangwayTime = 1.6,

	-- Camera of the crew: point and target from the berth (x, z) and the water.
	CameraOffset = Vector3.new(17, 17, -4),
	CameraTarget = Vector3.new(-1, 9, -44),
	CameraFov = 62,
	CameraSway = 0.5,
	CameraBlend = 3, -- how fast the view flies there, per second
	FadeTime = 2.6, -- darkness at the end of the dive

	Radio = table.freeze({
		QuietMin = 25,
		QuietMax = 60,
		TalkMin = 5,
		TalkMax = 10,
		Range = 70,
		Volume = 0.7,
	}),
	SeaVolume = 0.22,
	DripVolume = 0.35,

	Attributes = table.freeze({
		-- on a berth
		State = "State", -- "Open" | "Leaving" | "Away"
		Crew = "Crew",
		EndsAt = "EndsAt", -- server time when the state (or the countdown) ends, 0: no countdown
		Title = "Title",
		-- on a player
		Berth = "Berth", -- number of the berth, nil on the quay
		Notice = "Notice", -- key from Texts.Notices
	}),

	Texts = table.freeze({
		Boat = "Лодка %s",
		Board = "Сесть в лодку",
		Crew = "%d / %d",
		Leaving = "ПОГРУЖЕНИЕ",
		Away = "УШЛА",
		Countdown = "Отплытие через %d",
		Waiting = "Ждём отплытия",
		Leave = "Выйти",
		Dive = "Люк закрыт. Идём вниз.",
		Down = "ГЛУБИНА",
		DownHint = "Погружение…",
		Hint = "Встань в квадрат у любой лодки",
		HintMore = "Экипаж от 1 до 4. Лодка уйдёт сама.",
		Notices = table.freeze({
			TeleportFailed = "Лодка вернулась: связи с глубиной нет. Попробуй ещё раз.",
			Local = "Локальная копия места: в игру отсюда не попасть.",
		}),
	}),
	NoticeTime = 7,
	HintTime = 14, -- the hint about the boats after joining
})
