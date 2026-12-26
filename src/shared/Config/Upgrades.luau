--!strict
-- What the crew builds from spare parts at the workbench. An upgrade lasts for one dive.
-- Effects are factors by level; index = level + 1.

export type Id = "Hull" | "Lights" | "Oxygen"

return table.freeze({
	PartsAttribute = "Parts", -- on the submarine: spare parts on board
	Prefix = "Upgrade", -- attribute on the submarine: UpgradeHull = 0..MaxLevel
	Order = table.freeze({ "Hull", "Lights", "Oxygen" } :: { Id }),
	MaxLevel = 3,
	Cost = table.freeze({ 2, 3, 4 }), -- spare parts for level 1, 2, 3

	Damage = table.freeze({ 1, 0.82, 0.66, 0.5 }), -- hull damage
	LeakPause = table.freeze({ 1, 1.25, 1.5, 1.8 }), -- time between leaks by pressure
	LightReach = table.freeze({ 1, 1.2, 1.4, 1.65 }), -- how far the headlights reach
	SuitAir = table.freeze({ 1, 1.25, 1.5, 1.8 }), -- how long a suit lasts
	LineLength = table.freeze({ 1, 1.2, 1.4, 1.6 }),

	BenchPosition = Vector3.new(7.1, 2.6, 27.5), -- cabin coordinates
	BenchRange = 8,
	InputPriority = 2100,

	Panel = table.freeze({ Margin = 10, Column = 178, ColumnGap = 8, Cap = 58 }),

	Texts = table.freeze({
		Prompt = "Собрать улучшение",
		Bench = "Верстак",
		Title = "ВЕРСТАК",
		Parts = "ДЕТАЛИ: %d",
		Cost = "ЦЕНА %d",
		Max = "ГОТОВО",
		Names = table.freeze({ Hull = "КОРПУС", Lights = "ФАРЫ", Oxygen = "КИСЛОРОД" }),
		About = table.freeze({
			Hull = "Удары слабее,\nпробоины реже",
			Lights = "Светят дальше\nи ярче",
			Oxygen = "Дольше воздух,\nдлиннее трос",
		}),
	}),
})
