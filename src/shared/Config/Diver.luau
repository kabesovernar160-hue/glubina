--!strict
-- Numbers and texts for the Diver role. Going outside is stage 2; for now the explorer
-- scans the creature from the airlock and learns how to deal with it.

return table.freeze({
	RoleId = "Diver",
	PostName = "PostDiver", -- point in Submarine.Points
	PostRange = 8, -- studs: walking away breaks the scan
	ScanRange = 130, -- studs from the boat to the creature
	ScanTime = 9, -- seconds in total; progress stays between tries
	ScanAttribute = "ScanProgress", -- 0..1 on the point, for the screen

	Texts = table.freeze({
		Prompt = "Сканировать существо",
		Post = "Пост исследователя",
		Scanning = "СКАНЕР %d%%",
	}),
})
