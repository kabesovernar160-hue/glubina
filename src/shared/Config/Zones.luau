--!strict
-- The zones of one dive, top to bottom. Names are player-facing text (Russian).
-- Each zone is a map of its own; only one map is in the game at a time (ZoneService).
-- 4000-6000 m is not defined yet: decide as a team.

export type Zone = {
	id: string,
	name: string,
	minDepth: number, -- meters: the depth gauge names the zone by these two
	maxDepth: number,
	-- A map is about 250 studs deep, a zone is hundreds of meters: the gauge shows
	-- mapDepth at the top of the map (y = 0) and depthScale more meters for every stud below it.
	mapDepth: number,
	depthScale: number,
	-- Name of the map in ServerStorage. The first zone starts as Workspace.World.
	map: string,
	-- Where the way down begins if the map has no Markers.Exit (world coordinates)
	exit: Vector3?,
	listener: boolean, -- Слухач lives here
}

local zones: { Zone } = {
	{
		id = "Light",
		name = "Светлая вода",
		minDepth = 0,
		maxDepth = 200,
		mapDepth = 0,
		depthScale = 1,
		map = "World_Light",
		exit = Vector3.new(0, -200, -950), -- beyond the edge where the seabed ends
		listener = true,
	},
	{
		id = "Twilight",
		name = "Сумерки",
		minDepth = 200,
		maxDepth = 1000,
		mapDepth = 500,
		depthScale = 2,
		map = "World_Twilight",
		exit = nil,
		listener = false,
	},
	-- No maps yet: the scale of these two is a first guess.
	{
		id = "Dark",
		name = "Тьма",
		minDepth = 1000,
		maxDepth = 4000,
		mapDepth = 2000,
		depthScale = 8,
		map = "World_Dark",
		exit = nil,
		listener = false,
	},
	{
		id = "Otrada",
		name = "Отрада",
		minDepth = 6000,
		maxDepth = 6000,
		mapDepth = 6000,
		depthScale = 0,
		map = "World_Otrada",
		exit = nil,
		listener = false,
	},
}

return table.freeze(zones)
