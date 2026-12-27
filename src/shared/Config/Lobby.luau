--!strict
-- The lobby is a separate place of the same game, see docs/Lobby.md.

return table.freeze({
	-- 0: there is no lobby yet, players stay in the place they joined.
	PlaceId = 139838325124831,
	Tries = 3,
	RetryDelay = 3, -- seconds
})
