--!strict
-- Numbers and texts for the Sonar role: the ping, the noise of the boat, the screen.

return table.freeze({
	RoleId = "Sonar",
	SeatName = "SonarSeat", -- Seat in Submarine.SonarPost
	Room = "Bridge", -- the sonar stops when this room is flooded

	-- Noise of the boat, 0..100 (attribute Noise). It moves toward the sum of its sources.
	NoiseEngine = 42, -- at full speed and normal engine power
	NoiseLeak = 6, -- each open leak
	NoisePing = 45, -- added at once by a ping
	NoiseRepair = 0,
	NoiseRise = 25, -- per second
	NoiseFall = 9, -- per second

	-- Active ping
	PingCooldown = 5, -- seconds at normal sonar power
	PingBattery = 1.2, -- percent of the battery
	PingRange = 260, -- studs at normal sonar power
	PingMinRange = 140,
	PingMaxRange = 340,
	NominalPowerShare = 0.25,
	Rays = 72, -- directions around the boat

	CourseMaxDistance = 700, -- studs: farthest point the operator may mark

	-- Passive listening (client): bearings without a ping, but not exact.
	HearSignalError = 7, -- degrees
	HearCreatureError = 16,
	HearCreatureRange = 300, -- studs
	HearInterval = 1.4, -- seconds between new bearings

	EchoLife = 16, -- seconds until the drawing of a ping fades out
	SweepTime = 1.6, -- seconds the wave needs to reach the edge of the screen
	SnapPixels = 26, -- a tap this close to a contact marks the contact itself

	InputPriority = 2000,
	Keys = table.freeze({
		Ping = Enum.KeyCode.R,
		Clear = Enum.KeyCode.F,
	}),
	Gamepad = table.freeze({
		Ping = Enum.KeyCode.ButtonR1,
		Clear = Enum.KeyCode.ButtonL1,
	}),

	Panel = table.freeze({
		Margin = 10,
		Scope = 368, -- diameter at scale 1; leaves room for the goal line on a phone
		CapPing = 104,
		CapSmall = 62,
		SideWidth = 190,
	}),

	Texts = table.freeze({
		Prompt = "Сесть за сонар",
		Post = "Пост акустика",
		Ping = "ИМПУЛЬС",
		Clear = "СНЯТЬ МЕТКУ",
		Exit = "ВСТАТЬ",
		Noise = "ШУМ ЛОДКИ",
		Signal = "СИГНАЛ",
		SignalFar = "далеко",
		Meters = "%d м",
		Deeper = "глубже на %d м",
		Higher = "выше на %d м",
		SameDepth = "ваша глубина",
		Unknown = "НЕИЗВЕСТНО",
		Creature = "СЛУХАЧ",
		Diver = "ВОДОЛАЗ",
		Hint = "Коснитесь экрана, чтобы дать курс водителю",
		Flooded = "ПОСТ ЗАТОПЛЕН",
		NoPower = "НЕТ ЭНЕРГИИ",
	}),
})
