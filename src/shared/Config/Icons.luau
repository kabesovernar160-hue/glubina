--!strict
-- Icon atlas: white Lucide icons (ISC license, see assets/icons/LICENSE-lucide.txt),
-- 4 columns of 128 px cells in one image. Built by assets/icons/build.mjs into atlas.png.
-- Use with ImageLabel/ImageButton: Image = Icons.Atlas, ImageRectOffset/Size from Icons.rect(name).
-- Tint with ImageColor3. To add icons: add them at the end of build.mjs, rebuild, upload it, update Atlas and Cells.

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
	| "Sonar"
	| "Oxygen"
	| "Repair"
	| "Close"
	| "Plus"
	| "Minus"
	| "Mark"
	| "MarkOff"
	| "Water"
	| "Noise"
	| "Listen"
	| "Clock"
	| "Hull"
	| "Power"
	| "Scan"
	| "Record"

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
	Sonar = Vector2.new(0, 4),
	Oxygen = Vector2.new(1, 4),
	Repair = Vector2.new(2, 4),
	Close = Vector2.new(3, 4),
	Plus = Vector2.new(0, 5),
	Minus = Vector2.new(1, 5),
	Mark = Vector2.new(2, 5),
	MarkOff = Vector2.new(3, 5),
	Water = Vector2.new(0, 6),
	Noise = Vector2.new(1, 6),
	Listen = Vector2.new(2, 6),
	Clock = Vector2.new(3, 6),
	Hull = Vector2.new(0, 7),
	Power = Vector2.new(1, 7),
	Scan = Vector2.new(2, 7),
	Record = Vector2.new(3, 7),
}

local Icons = {}

Icons.Atlas = "rbxassetid://138616904692718"

-- Applies an icon from the atlas to an ImageLabel or ImageButton.
function Icons.apply(image: ImageLabel | ImageButton, name: IconName)
	local cell = Cells[name]
	image.Image = Icons.Atlas
	image.ImageRectOffset = cell * CELL
	image.ImageRectSize = Vector2.new(CELL, CELL)
end

return table.freeze(Icons)
