--!strict
-- Numbers and texts of the role select screen and the HUD. Fonts and colors: Config/UiStyle.
--
-- Where things are on the screen:
--   top left     HUD: depth and zone, battery, hull
--   top center   compass (driver only), the goal under it
--   top right    role button, left of the outside view button (CameraController)
--   bottom       consoles of the posts

local Icons = require(script.Parent.Icons)

export type RoleInfo = { icon: Icons.IconName, about: string }

local roles: { [string]: RoleInfo } = {
	Driver = { icon = "Wheel", about = "Ведёт лодку: ход, поворот, глубина, фары" },
	Sonar = { icon = "Sonar", about = "Слушает воду и ставит метку водителю" },
	Mechanic = {
		icon = "Repair",
		about = "Делит энергию, быстрее заделывает пробоины",
	},
	Diver = {
		icon = "Oxygen",
		about = "Сканирует существ, выходит наружу в скафандре",
	},
}

return table.freeze({
	-- Order of the role cards. Keys of Config/Texts.Roles.
	RoleOrder = table.freeze({ "Driver", "Sonar", "Mechanic", "Diver" }),
	Roles = table.freeze(roles),

	-- Seconds to wait for the server before a role card can be pressed again.
	RoleRequestTimeout = 3,

	-- Folding the Roblox chat on join: how often to check, and how many checks in a row
	-- must find it folded.
	ChatTries = 40,
	ChatRetryDelay = 0.25,
	ChatQuietTries = 12,

	-- Opens and closes the role select screen.
	RoleKey = Enum.KeyCode.T,
	RoleGamepadKey = Enum.KeyCode.ButtonL3,
	InputPriority = 1999, -- under the posts, like the outside view

	-- Hull at or below this is shown in orange. Battery: Config/Mechanic.LowBattery.
	LowHull = 30,

	Texts = table.freeze({
		RoleSelectTitle = "ВЫБЕРИТЕ РОЛЬ",
		RoleSelectHint = "За пост без хозяина может встать любой",
		RoleSelectFull = "Все роли заняты. Подождите, пока место освободится",
		RoleFree = "Свободна",
		RoleTaken = "Занята: %s",
		RoleMine = "Ваша роль",
		RolePending = "Выбираем...",

		DepthValue = "%d м",
		Battery = "БАТАРЕЯ",
		Hull = "КОРПУС",
		GaugeValue = "%d%%",
		NoRole = "Без роли",
		ChangeRole = "СМЕНИТЬ РОЛЬ",
	}),

	-- Pixels at scale 1 (Ui/Kit.autoScale). The sheet must fit a phone: 400 high at most.
	RoleSelect = table.freeze({
		DisplayOrder = 10,
		BackdropTransparency = 0.3,
		BackdropOverflow = 200, -- sticks out of the safe area to cover the screen edges
		Width = 760,
		Height = 380,
		Padding = 24,
		HeaderHeight = 58,
		Gap = 12,
		Cap = 84,
		Close = 48,
		Lamp = 22,
	}),

	Hud = table.freeze({
		DisplayOrder = 2, -- under the goal and the result of the dive
		Margin = 10, -- from the screen edges, as on the consoles
		Width = 236,
		Height = 118,
		RoleWidth = 188,
		RoleHeight = 58,
		RoleRight = 86, -- room for the outside view button
	}),
})
