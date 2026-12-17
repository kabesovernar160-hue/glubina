--!strict
-- Icon atlas: white Lucide icons (ISC license, see assets/icons/LICENSE-lucide.txt),
-- 4x4 cells of 128 px in one image. Source PNG: assets/icons/driver-atlas.png.
-- Use with ImageLabel/ImageButton: Image = Icons.Atlas, ImageRectOffset/Size from Icons.rect(name).
-- Tint with ImageColor3. To add icons: rebuild the atlas, upload it, update Atlas and Cells.

export type IconName =
	"TurnLeft"
	| "TurnRight"
	| "Rise"
	| "Dive"
	| "LightsOn"
	| "LightsOff"
	| "View"
	| "Exit"
	| "Compass"
	| "Gauge"
	| "Stop"
	| "Wheel"
	| "Depth"
	| "Battery"
	| "Alert"
	| "Seat"

local CELL = 128

local Cells: { [IconName]: Vector2 } = {
	TurnLeft = Vector2.new(0, 0),
	TurnRight = Vector2.new(1, 0),
	Rise = Vector2.new(2, 0),
	Dive = Vector2.new(3, 0),
	LightsOn = Vector2.new(0, 1),
	LightsOff = Vector2.new(1, 1),
	View = Vector2.new(2, 1),
	Exit = Vector2.new(3, 1),
	Compass = Vector2.new(0, 2),
	Gauge = Vector2.new(1, 2),
	Stop = Vector2.new(2, 2),
	Wheel = Vector2.new(3, 2),
	Depth = Vector2.new(0, 3),
	Battery = Vector2.new(1, 3),
	Alert = Vector2.new(2, 3),
	Seat = Vector2.new(3, 3),
}

local Icons = {}

Icons.Atlas = "rbxassetid://112806697466716"

-- Applies an icon from the atlas to an ImageLabel or ImageButton.
function Icons.apply(image: ImageLabel | ImageButton, name: IconName)
	local cell = Cells[name]
	image.Image = Icons.Atlas
	image.ImageRectOffset = cell * CELL
	image.ImageRectSize = Vector2.new(CELL, CELL)
end

return table.freeze(Icons)
