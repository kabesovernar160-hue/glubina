--!strict
-- Depth zones. Names are player-facing text (Russian).
-- 4000-6000 m is not defined yet: decide as a team.

export type Zone = {
	id: string,
	name: string,
	minDepth: number,
	maxDepth: number,
}

local zones: { Zone } = {
	{ id = "Light", name = "Светлая вода", minDepth = 0, maxDepth = 200 },
	{ id = "Twilight", name = "Сумерки", minDepth = 200, maxDepth = 1000 },
	{ id = "Dark", name = "Тьма", minDepth = 1000, maxDepth = 4000 },
	{ id = "Otrada", name = "Отрада", minDepth = 6000, maxDepth = 6000 },
}

return table.freeze(zones)
