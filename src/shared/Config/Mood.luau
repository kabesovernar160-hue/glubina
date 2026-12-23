--!strict
-- Small things that make the boat feel alive: it leans in turns, hanging things swing,
-- water drips from the ceiling at depth, lamps blink after a hit.

return table.freeze({
	-- Lean of the view inside the cabin, degrees
	RollPerTurn = 0.055, -- for each degree per second of turning
	PitchPerDive = 0.28, -- for each meter per second down
	MaxLean = 2.4,
	LeanFollow = 1.6, -- per second
	Swell = 0.35, -- slow rocking near the surface
	SwellDepth = 25, -- meters: no rocking below this

	-- Things that hang: models with this tag, pivot where they are tied
	SwingTag = "Swing",
	SwingStiffness = 14, -- higher swings faster
	SwingDamping = 0.9,
	SwingPerTurn = 0.05, -- push for each degree per second of turning
	SwingPerSpeed = 0.35, -- push for each stud per second squared of braking
	SwingHit = 3, -- push when something hits the boat
	SwingMax = 38, -- degrees

	-- Drips from the ceiling: cabin coordinates
	Drips = table.freeze({
		Vector3.new(4.6, 9.2, -27.5),
		Vector3.new(-3.4, 9.4, -17),
		Vector3.new(2.6, 9.4, -7.5),
		Vector3.new(-4.4, 9.2, 0.8),
		Vector3.new(4.2, 9.2, 13.5),
		Vector3.new(-4.6, 9.2, 19),
		Vector3.new(-2.2, 9.4, 25),
		Vector3.new(4.4, 9.2, 33),
	}),
	DripStart = 25, -- meters: dry above this
	DripFull = 170, -- meters: drips the most
	DripRate = 1.6, -- drops per second from one place at most
	DripHullBonus = 1.5, -- times more with an empty hull bar

	-- Lamps after a hit
	BlinkTime = table.freeze({ Hit = 1.8, Scrape = 0.7 }),
})
