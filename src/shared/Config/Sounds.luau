--!strict
-- Sounds. Assets by ProSoundEffects (licensed by Roblox for all experiences) and the engine.

return table.freeze({
	-- Loops; the client changes their volume
	Loops = table.freeze({
		Sea = table.freeze({ asset = "rbxassetid://9112889917", volume = 0.5, speed = 1 }),
		Engine = table.freeze({ asset = "rbxassetid://9112777364", volume = 0.55, speed = 1.1 }),
		Leak = table.freeze({ asset = "rbxassetid://9120551479", volume = 0.35, speed = 1.7 }),
	}),
	-- One-shots by cue name (Net.Names.Cue)
	Cues = table.freeze({
		Ping = table.freeze({ assets = { "rbxasset://sounds/electronicpingshort.wav" }, volume = 0.6, speed = 0.55 }),
		Hit = table.freeze({ assets = { "rbxassetid://9116887596" }, volume = 1.3, speed = 0.7 }),
		Scrape = table.freeze({ assets = { "rbxassetid://9126147889" }, volume = 0.8, speed = 0.8 }),
		Leak = table.freeze({ assets = { "rbxassetid://9119662931" }, volume = 0.35, speed = 0.95 }),
		Creak = table.freeze({
			assets = { "rbxassetid://9126148927", "rbxassetid://9126147789", "rbxassetid://9126148128" },
			volume = 0.35,
			speed = 0.6,
		}),
		Growl = table.freeze({
			assets = { "rbxassetid://9114628818", "rbxassetid://9114628620" },
			volume = 0.8,
			speed = 0.5,
		}),
		Voice = table.freeze({ assets = { "rbxassetid://9114628321" }, volume = 0.6, speed = 0.75 }),
	}),
	CreakMin = 25, -- seconds between creaks of the hull
	CreakMax = 60,
	CreakDepth = 30, -- meters: shallower than this the hull is silent
	GrowlRange = 260, -- studs: a growl farther than this is not heard
	Fade = 2, -- how fast loop volumes change (per second)
})
