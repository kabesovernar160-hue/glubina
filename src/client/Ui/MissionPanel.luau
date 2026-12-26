--!strict
-- What the whole crew sees about the dive: the goal under the compass, short messages,
-- a card with a found record, the progress of a record or a scan, and the result screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Icons = require(Config:WaitForChild("Icons") :: ModuleScript)
local MissionConfig = require(Config:WaitForChild("Mission") :: ModuleScript)
local UiStyle = require(Config:WaitForChild("UiStyle") :: ModuleScript)
local Kit = require(script.Parent:WaitForChild("Kit") :: ModuleScript)

local Colors = UiStyle.Colors
local Texts = MissionConfig.Texts
local COMPASS = 70 -- height of the driver's compass with its caption
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

export type Row = { icon: Icons.IconName, name: string, value: string }

export type Panel = {
	gui: ScreenGui,
	setGoal: (text: string) -> (),
	setCompass: (shown: boolean) -> (), -- the driver has the compass above the goal
	setProgress: (value: number?) -> (), -- 0..1, nil hides the bar
	showMessage: (text: string, seconds: number, urgent: boolean) -> (),
	showRecord: (title: string, text: string, seconds: number) -> (),
	showResult: (won: boolean, heading: string, text: string, rows: { Row }) -> (),
	setCountdown: (seconds: number, again: boolean) -> (), -- again: from the last way down
	hideResult: () -> (),
}

local MissionPanel = {}

local function backing(parent: GuiObject, transparency: number)
	parent.BackgroundColor3 = Colors.Dark
	parent.BackgroundTransparency = transparency
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = parent
end

function MissionPanel.build(parent: Instance?): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "Mission"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local top = Kit.group(gui, "Top", UDim2.fromScale(0.5, 0), UDim2.fromOffset(520, 180))
	top.AnchorPoint = Vector2.new(0.5, 0)
	local stack = Kit.group(top, "Stack", UDim2.fromOffset(0, -COMPASS), UDim2.fromScale(1, 1))

	local goal = Kit.label(stack, "", Kit.LabelFont, 18, Colors.Cream)
	goal.Name = "Goal"
	goal.AnchorPoint = Vector2.new(0.5, 0)
	goal.Position = UDim2.new(0.5, 0, 0, 78)
	goal.AutomaticSize = Enum.AutomaticSize.X
	goal.Size = UDim2.fromOffset(0, 28)
	backing(goal, 0.35)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = goal

	local track = Instance.new("Frame")
	track.Name = "Progress"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Colors.Dark
	track.AnchorPoint = Vector2.new(0.5, 0)
	track.Position = UDim2.new(0.5, 0, 0, 111)
	track.Size = UDim2.fromOffset(260, 10)
	track.Visible = false
	local rim = Instance.new("UIStroke")
	rim.Color = Colors.Brass
	rim.Thickness = 2
	rim.Parent = track
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Colors.Amber
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	track.Parent = stack

	local message = Kit.label(stack, "", Kit.LabelFont, 21, Colors.Amber)
	message.Name = "Message"
	message.AnchorPoint = Vector2.new(0.5, 0)
	message.Position = UDim2.new(0.5, 0, 0, 128)
	message.Size = UDim2.fromOffset(520, 30)
	message.TextStrokeColor3 = Colors.Dark
	message.TextTransparency = 1

	-- Record card
	local card = Kit.group(gui, "Record", UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(470, 150))
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Visible = false
	Kit.plate(card, UDim2.new(), UDim2.fromScale(1, 1))
	local cardIcon = Kit.icon(card, "Record", 34, Colors.Amber)
	cardIcon.Position = UDim2.fromOffset(46, 42)
	local cardTitle = Kit.label(card, "", Kit.LabelFont, 20, Colors.Amber)
	cardTitle.Position = UDim2.fromOffset(76, 26)
	cardTitle.Size = UDim2.new(1, -100, 0, 32)
	cardTitle.TextXAlignment = Enum.TextXAlignment.Left
	local cardText = Kit.label(card, "", Kit.LabelFont, 19, Colors.Cream)
	cardText.Position = UDim2.fromOffset(28, 62)
	cardText.Size = UDim2.new(1, -56, 0, 70)
	cardText.TextWrapped = true
	cardText.TextXAlignment = Enum.TextXAlignment.Left
	cardText.TextYAlignment = Enum.TextYAlignment.Top

	-- Result
	local result = Instance.new("Frame")
	result.Name = "Result"
	result.BorderSizePixel = 0
	result.BackgroundColor3 = Colors.Dark
	result.BackgroundTransparency = 0.2
	result.Size = UDim2.new(1, 0, 1, 120)
	result.Position = UDim2.fromOffset(0, -60)
	result.Visible = false
	result.Active = true
	result.ZIndex = 10
	result.Parent = gui
	local sheet = Kit.group(result, "Sheet", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(480, 350))
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	Kit.plate(sheet, UDim2.new(), UDim2.fromScale(1, 1))
	local title = Kit.label(sheet, "", Kit.LabelFont, 36, Colors.Cream)
	title.Position = UDim2.fromOffset(20, 24)
	title.Size = UDim2.new(1, -40, 0, 44)
	local reason = Kit.label(sheet, "", Kit.LabelFont, 19, Colors.CreamDim)
	reason.Position = UDim2.fromOffset(40, 72)
	reason.Size = UDim2.new(1, -80, 0, 50)
	reason.TextWrapped = true
	local list = Kit.group(sheet, "Rows", UDim2.fromOffset(60, 134), UDim2.new(1, -120, 0, 150))
	local countdown = Kit.label(sheet, "", Kit.LabelFont, 17, Colors.Amber)
	countdown.Position = UDim2.new(0, 20, 1, -52)
	countdown.Size = UDim2.new(1, -40, 0, 26)

	Kit.autoScale({ top, card, sheet })
	if parent then
		gui.Parent = parent
	end

	local messageTicket = 0
	local cardTicket = 0
	local self = {} :: Panel
	self.gui = gui

	function self.setGoal(text: string)
		goal.Text = text
		goal.Visible = text ~= ""
	end

	function self.setCompass(shown: boolean)
		stack.Position = UDim2.fromOffset(0, if shown then 0 else -COMPASS)
	end

	function self.setProgress(value: number?)
		track.Visible = value ~= nil
		if value then
			fill.Size = UDim2.fromScale(math.clamp(value, 0, 1), 1)
		end
	end

	function self.showMessage(text: string, seconds: number, urgent: boolean)
		messageTicket += 1
		local ticket = messageTicket
		message.Text = text
		message.TextColor3 = if urgent then Colors.Orange else Colors.Amber
		message.TextTransparency = 0
		message.TextStrokeTransparency = 0.2
		task.delay(seconds, function()
			if ticket == messageTicket then
				TweenService:Create(message, FADE, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end)
	end

	function self.showRecord(newTitle: string, text: string, seconds: number)
		cardTicket += 1
		local ticket = cardTicket
		cardTitle.Text = newTitle
		cardText.Text = text
		cardText.MaxVisibleGraphemes = 0
		card.Visible = true
		-- The words come one by one, like a voice through static.
		TweenService:Create(
			cardText,
			TweenInfo.new(seconds * 0.45, Enum.EasingStyle.Linear),
			{ MaxVisibleGraphemes = utf8.len(text) or #text }
		):Play()
		task.delay(seconds, function()
			if ticket == cardTicket then
				card.Visible = false
			end
		end)
	end

	function self.showResult(won: boolean, heading: string, text: string, rows: { Row })
		title.Text = heading
		title.TextColor3 = if won then Colors.Amber else Colors.Red
		reason.Text = text
		list:ClearAllChildren()
		for index, row in rows do
			local y = (index - 1) * 36
			local icon = Kit.icon(list, row.icon, 24, Colors.Cream)
			icon.Position = UDim2.fromOffset(14, y + 16)
			local name = Kit.label(list, row.name, Kit.LabelFont, 19, Colors.Cream)
			name.Position = UDim2.fromOffset(40, y)
			name.Size = UDim2.new(1, -40, 0, 32)
			name.TextXAlignment = Enum.TextXAlignment.Left
			local value = Kit.label(list, row.value, Kit.NumberFont, 19, Colors.Amber)
			value.Position = UDim2.fromOffset(0, y)
			value.Size = UDim2.new(1, 0, 0, 32)
			value.TextXAlignment = Enum.TextXAlignment.Right
		end
		card.Visible = false
		result.Visible = true
	end

	function self.setCountdown(seconds: number, again: boolean)
		countdown.Text = string.format(if again then Texts.NextTry else Texts.NextDive, seconds)
	end

	function self.hideResult()
		result.Visible = false
	end

	return self
end

return MissionPanel
