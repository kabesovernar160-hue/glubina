--!strict
-- The player aboard a boat: view of the berth, the crew panel, darkness at the end of the dive.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("Config") :: ModuleScript)
local CrewPanel = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("CrewPanel") :: ModuleScript)
local Attributes = Config.Attributes
local Texts = Config.Texts

local localPlayer = Players.LocalPlayer

local CrewController = {}

local berth: Model? = nil
local origin = Vector3.zero -- the berth at the water level
local blend = 0
local noticeEnds = 0

local function humanoid(): Humanoid?
	local character = localPlayer.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function leave()
	local current = humanoid()
	if berth and berth:GetAttribute(Attributes.State) == "Open" and current then
		current.Sit = false
	end
end

local function setBerth(panel: CrewPanel.Panel, model: Model?)
	if model == berth then
		return
	end
	berth = model
	blend = 0
	ProximityPromptService.Enabled = model == nil
	if model then
		local hatch = model:WaitForChild("Hatch") :: BasePart
		origin = Vector3.new(hatch.Position.X, 0, 0)
		panel.hint.Visible = false
		panel.title.Text = string.format(Texts.Boat, tostring(model:GetAttribute(Attributes.Title)))
		return
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid()
		camera.FieldOfView = 70
		-- the server is putting the player back on the quay: look at the boats from behind the back
		task.delay(0.35, function()
			local character = localPlayer.Character
			local root = if character then character.PrimaryPart else nil
			if root and berth == nil then
				camera.CFrame =
					CFrame.lookAt(root.Position + Vector3.new(0, 5, 13), root.Position + Vector3.new(0, 1, 0))
			end
		end)
	end
end

local function findBerth(): Model?
	local index = localPlayer:GetAttribute(Attributes.Berth)
	if index == nil then
		return nil
	end
	return Workspace:WaitForChild("Dock"):WaitForChild("Berths"):FindFirstChild(`Berth{index}`) :: Model?
end

-- After the default camera scripts, so that they cannot move the view back.
local function updateCamera(dt: number)
	local camera = Workspace.CurrentCamera
	if berth == nil or camera == nil then
		return
	end
	local boat = berth:FindFirstChild("Boat") :: Model?
	local time = os.clock()
	local sway = Vector3.new(math.sin(time * 0.4), math.sin(time * 0.63) * 0.5, 0) * Config.CameraSway
	local target = origin + Config.CameraTarget
	local position = origin + Config.CameraOffset + sway
	local shake = CFrame.identity
	if berth:GetAttribute(Attributes.State) == "Leaving" and boat then
		-- the view follows the sail under the water
		local pivot = boat:GetPivot().Position
		target += Vector3.new(0, math.max(pivot.Y + 6, -14), (pivot.Z + 55.5) * 0.7)
		shake = CFrame.Angles(math.noise(time * 9, 1) * 0.012, math.noise(time * 9, 5) * 0.012, 0)
	end
	local goal = CFrame.lookAt(position, target) * shake
	camera.CameraType = Enum.CameraType.Scriptable
	if blend < 1 then
		blend = math.min(1, blend + dt * Config.CameraBlend * 0.33)
		goal = camera.CFrame:Lerp(goal, blend)
	end
	camera.CFrame = goal
	camera.FieldOfView = Config.CameraFov
end

local function refresh(panel: CrewPanel.Panel)
	local now = Workspace:GetServerTimeNow()
	local dark = 0
	if berth then
		local state = berth:GetAttribute(Attributes.State)
		local endsAt = tonumber(berth:GetAttribute(Attributes.EndsAt)) or 0
		local left = endsAt - now
		CrewPanel.setCrew(panel, tonumber(berth:GetAttribute(Attributes.Crew)) or 0)
		panel.exit.Visible = state == "Open"
		if state == "Open" then
			panel.status.Text = if endsAt > 0
				then string.format(Texts.Countdown, math.max(0, math.ceil(left)))
				else Texts.Waiting
		else
			panel.status.Text = Texts.Dive
			dark = math.clamp(1 - left / Config.FadeTime, 0, 1)
		end
	end
	panel.dark.BackgroundTransparency = 1 - dark
	panel.dark.Visible = dark > 0
	local text = math.clamp((dark - 0.6) / 0.4, 0, 1)
	panel.downTitle.TextTransparency = 1 - text
	panel.downHint.TextTransparency = 1 - text
	panel.aboard.Visible = berth ~= nil and dark < 0.5
	panel.notice.Visible = os.clock() < noticeEnds
end

function CrewController.start()
	local panel = CrewPanel.build(localPlayer:WaitForChild("PlayerGui"))
	panel.exit.Activated:Connect(leave)

	localPlayer:GetAttributeChangedSignal(Attributes.Berth):Connect(function()
		setBerth(panel, findBerth())
	end)
	localPlayer:GetAttributeChangedSignal(Attributes.Notice):Connect(function()
		local key = localPlayer:GetAttribute(Attributes.Notice)
		local text = if key then (Texts.Notices :: { [string]: string })[tostring(key)] else nil
		panel.noticeText.Text = text or ""
		noticeEnds = if text then os.clock() + Config.NoticeTime else 0
	end)
	localPlayer.CharacterAdded:Connect(function()
		setBerth(panel, findBerth())
	end)
	setBerth(panel, findBerth())
	task.delay(Config.HintTime, function()
		panel.hint.Visible = false
	end)

	-- The dark screen stays while Roblox moves the crew to the game.
	TeleportService:SetTeleportGui(CrewPanel.buildTeleportGui())

	RunService:BindToRenderStep("LobbyCrewCamera", Enum.RenderPriority.Camera.Value + 1, updateCamera)
	RunService.RenderStepped:Connect(function()
		refresh(panel)
	end)
end

return CrewController
