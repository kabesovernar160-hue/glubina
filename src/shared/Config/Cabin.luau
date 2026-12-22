--!strict
-- Numbers for the cabin: which rooms are drawn and how the engine moves. See CLAUDE.md.

return table.freeze({
	-- Model in Submarine with one invisible box per room; attribute Order counts from the bow.
	RoomsName = "Compartments",
	OrderAttribute = "Order",
	InteriorName = "Interior", -- one model per room inside, plus the shared one below
	StructureName = "Structure", -- walls, ribs, pipes and doors: always drawn
	-- Models in Submarine that never belong to a room.
	SkipModels = table.freeze({ "Exterior", "Hull", "Points", "Compartments", "Outside" }),
	VisibleRooms = 1, -- how many rooms away from the camera are still drawn
	OutsideRoom = 1, -- the only room drawn in the outside view (it is behind the bow window)
	OutsideMargin = 4, -- studs: farther than this from every room the camera is outside
	CheckInterval = 0.1, -- seconds between checks of the camera's room

	-- Main engine
	EngineRoom = "Engine",
	FlywheelTag = "EngineFlywheel", -- turns around its Z axis
	RockerTag = "EngineRocker", -- rocks around its Z axis, attribute Phase 0..1
	PhaseAttribute = "Phase",
	IdleSpin = 1.2, -- radians per second while the boat stands still
	SpeedSpin = 0.45, -- extra radians per second for each stud per second of speed
	RockerAngle = 7, -- degrees each way
	RockerRatio = 2, -- rocker strokes per flywheel turn
})
