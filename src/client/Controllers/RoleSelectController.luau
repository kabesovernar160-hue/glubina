--!strict
-- Interface zone, client side: role select. Shown until the player has a role,
-- reopened from the HUD role button or with a key. Taken roles come from the "Role"
-- attribute of every player; the server decides (CrewService). The screen is Ui/RoleSelectScreen.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Crew = require(Shared:WaitForChild("Crew") :: ModuleScript)
local DiverConfig = require(Config:WaitForChild("Diver") :: ModuleScript)
local Interface = require(Config:WaitForChild("Interface") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local Texts = require(Config:WaitForChild("Texts") :: ModuleScript)
local Ui = script.Parent.Parent:WaitForChild("Ui")
local RoleSelectScreen = require(Ui:WaitForChild("RoleSelectScreen") :: ModuleScript)

local UiTexts = Interface.Texts
local roleNames: { [string]: string } = Texts.Roles :: any
local localPlayer = Players.LocalPlayer

local RoleSelectController = {}

local screen: RoleSelectScreen.Screen? = nil
local pendingRole: string? = nil
local pendingId = 0

local function getRole(player: Player): string?
	local role = player:GetAttribute(Crew.RoleAttribute)
	return if type(role) == "string" then role else nil
end

-- leaving: PlayerRemoving can fire while the player is still in GetPlayers().
local function refresh(leaving: Player?)
	local view = screen
	if view == nil then
		return
	end

	local takenBy: { [string]: Player } = {}
	for _, player in Players:GetPlayers() do
		local role = getRole(player)
		if role and player ~= leaving then
			takenBy[role] = player
		end
	end
	-- Someone was faster: the request is refused, do not wait for the timeout.
	if pendingRole and takenBy[pendingRole] then
		pendingRole = nil
	end

	local hasFree = false
	for _, role in Interface.RoleOrder do
		local holder = takenBy[role]
		if holder == localPlayer then
			view.setCard(role, "Mine")
		elseif holder then
			view.setCard(role, "Taken", holder.DisplayName)
		else
			hasFree = true
			if pendingRole == role then
				view.setCard(role, "Pending")
			else
				-- While a request is on its way, the other cards wait for the answer.
				view.setCard(role, if pendingRole == nil then "Free" else "Waiting")
			end
		end
	end

	local hasRole = getRole(localPlayer) ~= nil
	view.setHint(if hasRole or hasFree then UiTexts.RoleSelectHint else UiTexts.RoleSelectFull)
	view.setCloseVisible(hasRole)
end

local function requestRole(role: string)
	local view = screen
	if view == nil or pendingRole ~= nil or not view.cards[role].Active then
		return
	end

	pendingRole = role
	pendingId += 1
	local id = pendingId
	refresh()
	Net.get(Net.Names.RequestRole):FireServer(role)

	-- The server does not answer a refused request: unlock the cards after a while.
	task.delay(Interface.RoleRequestTimeout, function()
		if pendingId == id and pendingRole ~= nil then
			pendingRole = nil
			refresh()
		end
	end)
end

-- The Roblox chat sits in the top left corner above every screen: on a phone it takes the
-- touches of the first card and hides the HUD. The chat icon opens it again.
-- Returns true if the chat was already folded. SetCore fails until the Roblox scripts run.
local function foldChat(): boolean
	local ok, active = pcall(function()
		return StarterGui:GetCore("ChatActive")
	end)
	pcall(function()
		StarterGui:SetCore("ChatActive", false)
	end)
	return ok and active == false
end

-- On join the chat opens itself at some moment, even after it was folded: watch it for a while.
local function foldChatOnJoin()
	local quiet = 0
	for _ = 1, Interface.ChatTries do
		quiet = if foldChat() then quiet + 1 else 0
		if quiet >= Interface.ChatQuietTries then
			return
		end
		task.wait(Interface.ChatRetryDelay)
	end
end

local function setOpen(open: boolean)
	local view = screen
	if view == nil then
		return
	end
	refresh()
	view.gui.Enabled = open
	if open then
		foldChat()
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		if open then
			GuiService:Select(view.gui)
		else
			GuiService.SelectedObject = nil
		end
	end
end

local function onMyRoleChanged()
	pendingRole = nil
	setOpen(getRole(localPlayer) == nil)
end

local function watchPlayer(player: Player)
	player:GetAttributeChangedSignal(Crew.RoleAttribute):Connect(function()
		if player == localPlayer then
			onMyRoleChanged()
		else
			refresh()
		end
	end)
end

-- Opens the screen to change the role, or closes it. A diver outside keeps the role.
function RoleSelectController.toggle()
	local view = screen
	if view == nil or getRole(localPlayer) == nil or Crew.isOutside(localPlayer) then
		return
	end
	setOpen(not view.gui.Enabled)
end

local function buildInput()
	local context = Instance.new("InputContext")
	context.Name = "RoleContext"
	context.Priority = Interface.InputPriority
	local action = Instance.new("InputAction")
	action.Name = "ToggleRoles"
	action.Type = Enum.InputActionType.Bool
	for _, code in { Interface.RoleKey, Interface.RoleGamepadKey } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = code
		binding.Parent = action
	end
	action.Pressed:Connect(RoleSelectController.toggle)
	action.Parent = context
	context.Parent = ReplicatedStorage
end

function RoleSelectController.start()
	local cards: { RoleSelectScreen.RoleCard } = {}
	for _, role in Interface.RoleOrder do
		local info = Interface.Roles[role]
		table.insert(cards, { id = role, name = roleNames[role] or role, about = info.about, icon = info.icon })
	end

	local view = RoleSelectScreen.build(cards, localPlayer:WaitForChild("PlayerGui"))
	screen = view
	for role, button in view.cards do
		button.Activated:Connect(function()
			requestRole(role)
		end)
	end
	view.closeButton.Activated:Connect(function()
		setOpen(false)
	end)
	buildInput()

	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player)
		refresh(player)
	end)
	localPlayer:GetAttributeChangedSignal(DiverConfig.OutsideAttribute):Connect(function()
		if getRole(localPlayer) ~= nil then
			setOpen(false)
		end
	end)
	onMyRoleChanged()
	foldChatOnJoin()
end

return RoleSelectController
