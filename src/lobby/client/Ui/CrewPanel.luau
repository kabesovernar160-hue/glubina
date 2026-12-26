--!strict
-- Screens of the lobby: the crew panel aboard, the hint on the quay, the dark dive screen.
-- Only builds the interface; CrewController fills it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("UiStyle") :: ModuleScript)
local Config = require(ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("Config") :: ModuleScript)
local Kit = require(script.Parent.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Texts = Config.Texts

export type Panel = {
	aboard: Frame,
	title: TextLabel,
	status: TextLabel,
	lamps: { ImageLabel },
	exit: ImageButton,
	hint: Frame,
	notice: Frame,
	noticeText: TextLabel,
	dark: Frame,
	downTitle: TextLabel,
	downHint: TextLabel,
}

local CrewPanel = {}

local function newScreen(parent: Instance?, name: string, order: number, full: boolean): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ScreenInsets = if full then Enum.ScreenInsets.None else Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = parent
	return gui
end

local function place(label: TextLabel, position: UDim2, size: UDim2, align: Enum.TextXAlignment)
	label.Position = position
	label.Size = size
	label.TextXAlignment = align
end

local function darkScreen(parent: Instance): (Frame, TextLabel, TextLabel)
	local dark = Kit.group(parent, "Dark", UDim2.new(), UDim2.fromScale(1, 1))
	dark.BackgroundColor3 = Color3.fromRGB(3, 9, 12)
	local title = Kit.label(dark, Texts.Down, Kit.LabelFont, 58, Colors.Cream)
	place(title, UDim2.new(0, 0, 0.5, -48), UDim2.new(1, 0, 0, 64), Enum.TextXAlignment.Center)
	local hint = Kit.label(dark, Texts.DownHint, Kit.LabelFont, 22, Colors.Amber)
	place(hint, UDim2.new(0, 0, 0.5, 20), UDim2.new(1, 0, 0, 30), Enum.TextXAlignment.Center)
	return dark, title, hint
end

-- A plate with one or two lines of text in the upper middle of the screen.
local function banner(parent: Instance, name: string, first: string, second: string?): (Frame, TextLabel)
	local width = 470
	local height = if second then 84 else 64
	local group = Kit.group(parent, name, UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(width, height))
	group.AnchorPoint = Vector2.new(0.5, 0)
	Kit.plate(group, UDim2.new(), UDim2.fromScale(1, 1))
	local text = Kit.label(group, first, Kit.LabelFont, 22, Colors.Cream)
	text.TextWrapped = true
	place(
		text,
		UDim2.fromOffset(30, if second then 12 else 6),
		UDim2.new(1, -60, 0, if second then 32 else height - 12),
		Enum.TextXAlignment.Center
	)
	if second then
		local more = Kit.label(group, second, Kit.LabelFont, 17, Colors.CreamDim)
		place(more, UDim2.fromOffset(30, 44), UDim2.new(1, -60, 0, 26), Enum.TextXAlignment.Center)
	end
	return group, text
end

function CrewPanel.build(playerGui: Instance): Panel
	local screen = newScreen(playerGui, "Lobby", 5, false)
	local hint = banner(screen, "Hint", Texts.Hint, Texts.HintMore)
	local notice, noticeText = banner(screen, "Notice", "")
	notice.Visible = false

	local cluster = Kit.group(screen, "Aboard", UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(470, 128))
	cluster.AnchorPoint = Vector2.new(0.5, 1)
	cluster.Visible = false
	Kit.plate(cluster, UDim2.new(), UDim2.fromScale(1, 1))
	local title = Kit.label(cluster, "", Kit.LabelFont, 30, Colors.Cream)
	place(title, UDim2.fromOffset(34, 18), UDim2.fromOffset(180, 36), Enum.TextXAlignment.Left)
	local status = Kit.label(cluster, "", Kit.LabelFont, 22, Colors.Amber)
	place(status, UDim2.fromOffset(34, 70), UDim2.fromOffset(290, 30), Enum.TextXAlignment.Left)
	local lamps = {}
	for index = 1, Config.CrewSize do
		local lamp =
			Kit.sprite(cluster, "LampOff", UDim2.fromOffset(196 + (index - 1) * 36, 20), UDim2.fromOffset(32, 32))
		table.insert(lamps, lamp)
	end
	local exit = Kit.cap(cluster, "Exit", "Exit", UDim2.new(1, -112, 0, 12), 78)
	local caption = Kit.label(cluster, Texts.Leave, Kit.LabelFont, 17, Colors.CreamDim)
	place(caption, UDim2.new(1, -123, 0, 90), UDim2.fromOffset(100, 22), Enum.TextXAlignment.Center)
	exit:GetPropertyChangedSignal("Visible"):Connect(function()
		caption.Visible = exit.Visible
	end)
	Kit.autoScale({ hint, notice, cluster })

	local dive = newScreen(playerGui, "LobbyDive", 20, true)
	local dark, downTitle, downHint = darkScreen(dive)
	dark.Visible = false

	return {
		aboard = cluster,
		title = title,
		status = status,
		lamps = lamps,
		exit = exit,
		hint = hint,
		notice = notice,
		noticeText = noticeText,
		dark = dark,
		downTitle = downTitle,
		downHint = downHint,
	}
end

function CrewPanel.setCrew(panel: Panel, count: number)
	for index, lamp in panel.lamps do
		Kit.setLamp(lamp, index <= count)
	end
end

-- Roblox shows this one between the places.
function CrewPanel.buildTeleportGui(): ScreenGui
	local gui = newScreen(nil, "LobbyTeleport", 50, true)
	local dark = darkScreen(gui)
	dark.BackgroundTransparency = 0
	return gui
end

return CrewPanel
