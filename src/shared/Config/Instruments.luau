--!strict
-- Instrument atlas: dials, wheel, plates and buttons in the boat's style (brass, enamel,
-- painted steel). Drawn by assets/ui/build.mjs into assets/ui/instruments.png, 1024x1024.
-- Sprites are drawn at 2x: on screen they are half of the cell size.
-- To change them: edit build.mjs, rebuild, upload the PNG, update Atlas and Cells.

export type SpriteName =
	"Wheel"
	| "Telegraph"
	| "Cap"
	| "CapDown"
	| "LampOn"
	| "LampOff"
	| "Grip"
	| "Gauge"
	| "Plate"
	| "Frame"
	| "Needle"
	| "Handle"
	| "ToggleOn"
	| "ToggleOff"
	| "SectorGlow"
	| "Glass"

type Cell = { offset: Vector2, size: Vector2 }

local function cell(x: number, y: number, width: number, height: number): Cell
	return { offset = Vector2.new(x, y), size = Vector2.new(width, height) }
end

local Cells: { [SpriteName]: Cell } = {
	Wheel = cell(0, 0, 400, 400),
	Telegraph = cell(400, 0, 420, 420),
	Cap = cell(824, 0, 144, 144),
	CapDown = cell(824, 148, 144, 144),
	LampOn = cell(824, 296, 64, 64),
	LampOff = cell(892, 296, 64, 64),
	Grip = cell(960, 296, 64, 64),
	Gauge = cell(0, 424, 320, 320),
	Plate = cell(324, 424, 200, 200),
	Frame = cell(528, 424, 200, 120),
	Needle = cell(732, 424, 48, 146), -- without the tail: it would cover the digits
	Handle = cell(784, 424, 120, 160),
	ToggleOn = cell(908, 424, 112, 192),
	ToggleOff = cell(908, 620, 112, 192),
	SectorGlow = cell(528, 548, 144, 120),
	Glass = cell(324, 628, 200, 200),
}

local Instruments = {}

Instruments.Atlas = "rbxassetid://132867916820357"

-- Stretchable sprites: the corners stay as drawn, the middle stretches.
Instruments.PlateSlice = Rect.new(56, 56, 144, 144)
Instruments.FrameSlice = Rect.new(40, 40, 160, 80)

-- Shows a sprite in an ImageLabel or ImageButton.
function Instruments.apply(image: ImageLabel | ImageButton, name: SpriteName)
	local found = Cells[name]
	image.Image = Instruments.Atlas
	image.ImageRectOffset = found.offset
	image.ImageRectSize = found.size
end

return table.freeze(Instruments)
