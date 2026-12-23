--!strict
-- The radio on the bridge. In a dive it switches itself on and calls the crew. While it
-- talks, it is heard outside: someone has to leave the post and switch it off.
-- Answering puts the goal on the compass and brings the creature.

return table.freeze({
	Enabled = true,
	-- Part in Submarine.Common: prompts, light and sound are on it.
	PartName = "RadioDial",
	CallingAttribute = "Calling", -- boolean on the part

	FirstMin = 75, -- seconds from the start of the dive to the first call
	FirstMax = 115,
	NextMin = 110, -- seconds between calls
	NextMax = 170,
	RingTime = 24, -- seconds until it goes silent by itself
	SpeechDelay = 3, -- seconds from the first noise to the words
	Noise = 28, -- added to the noise of the boat (0..100) while it talks
	-- Message keys (Config/Mission.Texts.Messages) in order; then the last one repeats.
	Calls = table.freeze({ "RadioCall1", "RadioCall2", "RadioCall3" }),

	Range = 7, -- studs: how close to stand
	OffTime = 0.6, -- seconds to hold
	AnswerTime = 1.2,
	OffKey = Enum.KeyCode.E,
	AnswerKey = Enum.KeyCode.R,
	OffGamepadKey = Enum.KeyCode.ButtonX,
	AnswerGamepadKey = Enum.KeyCode.ButtonY,

	-- Client
	LightColor = Color3.fromRGB(255, 150, 60),
	LightRange = 12,
	SoundRange = 60, -- studs: silent farther than this

	Texts = table.freeze({
		Name = "Рация",
		Off = "Выключить",
		Answer = "Ответить",
	}),
})
