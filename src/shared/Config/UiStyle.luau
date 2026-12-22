--!strict
-- Common look of the game interface: worn brass, cream enamel, painted steel, warm lamps.
-- Every screen takes its fonts and colors from here. Parts are built with client Ui/Kit.

return table.freeze({
	-- Screens are drawn for this size at scale 1 and shrink on smaller screens.
	DesignWidth = 1010,
	DesignHeight = 720,
	MaxScale = 1.4, -- large monitors
	MinScale = 0.75, -- limit by height: buttons stay thumb-sized on phones

	LabelFont = "rbxasset://fonts/families/Oswald.json",
	NumberFont = "rbxasset://fonts/families/RobotoMono.json",

	Colors = table.freeze({
		Ink = Color3.fromRGB(29, 35, 38), -- print on enamel
		InkSoft = Color3.fromRGB(104, 88, 62),
		Cream = Color3.fromRGB(240, 230, 204), -- enamel, text on dark
		CreamDim = Color3.fromRGB(176, 170, 148),
		Red = Color3.fromRGB(190, 62, 40),
		Orange = Color3.fromRGB(226, 112, 42),
		Amber = Color3.fromRGB(255, 186, 84), -- glowing digits
		Dark = Color3.fromRGB(20, 25, 27),
		Brass = Color3.fromRGB(196, 150, 74), -- rims and lines drawn without a sprite
		Phosphor = Color3.fromRGB(122, 255, 176), -- lines on the sonar tube
		PhosphorDim = Color3.fromRGB(38, 104, 74),
		PhosphorBack = Color3.fromRGB(7, 26, 20),
	}),
})
