--!strict
-- Boats at the piers: who sits in which one, when it leaves, and the teleport to the game.
-- Clients read attributes of the berth models and of the players (Config.Attributes).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Lobby"):WaitForChild("Config") :: ModuleScript)
local Attributes = Config.Attributes
local Texts = Config.Texts

type State = "Open" | "Leaving" | "Away"
type Berth = {
	index: number,
	model: Model,
	pad: BasePart,
	prompt: ProximityPrompt,
	seats: { Seat },
	aboard: { [Seat]: Player },
	solid: { BasePart },
	state: State,
	endsAt: number,
}

local BerthService = {}

local berths: { Berth } = {}
-- Teleports that Roblox refused: repeated with the same options, so the crew stays together.
local tries: { [Player]: number } = {}
local failed: { [Player]: boolean } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function crewOf(berth: Berth): { Player }
	local crew = {}
	for _, seat in berth.seats do
		local player = berth.aboard[seat]
		if player then
			table.insert(crew, player)
		end
	end
	return crew
end

local function publish(berth: Berth)
	berth.model:SetAttribute(Attributes.State, berth.state)
	berth.model:SetAttribute(Attributes.Crew, #crewOf(berth))
	berth.model:SetAttribute(Attributes.EndsAt, berth.endsAt)
end

local function setState(berth: Berth, state: State, duration: number)
	berth.state = state
	berth.endsAt = if duration > 0 then now() + duration else 0
	berth.prompt.Enabled = state == "Open"
	for _, part in berth.solid do
		part.CanCollide = state == "Open"
	end
	publish(berth)
end

-- Someone boarded or left: start, shorten or cancel the countdown.
local function refreshCountdown(berth: Berth)
	if berth.state ~= "Open" then
		return
	end
	local count = #crewOf(berth)
	if count == 0 then
		berth.endsAt = 0
	elseif count >= Config.CrewSize then
		local soon = now() + Config.FullTime
		berth.endsAt = if berth.endsAt == 0 then soon else math.min(berth.endsAt, soon)
	elseif berth.endsAt == 0 then
		berth.endsAt = now() + Config.WaitTime
	end
	publish(berth)
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- Puts the player on the quay behind the square, outside of it.
local function toQuay(berth: Berth, seat: Seat, player: Player)
	local character = player.Character
	local humanoid = humanoidOf(player)
	if character and humanoid and humanoid.Health > 0 then
		local place = (table.find(berth.seats, seat) or 1) - 1
		local offset = Config.ExitOffset + Vector3.new(place * Config.ExitSpacing, 0, 0)
		character:PivotTo(CFrame.new(berth.pad.Position + offset))
	end
end

local function release(berth: Berth, seat: Seat)
	local player = berth.aboard[seat]
	if player == nil then
		return
	end
	berth.aboard[seat] = nil
	player:SetAttribute(Attributes.Berth, nil)
	refreshCountdown(berth)
	if berth.state ~= "Open" then
		publish(berth)
	end
end

local function board(berth: Berth, player: Player)
	if berth.state ~= "Open" or player:GetAttribute(Attributes.Berth) ~= nil then
		return
	end
	local humanoid = humanoidOf(player)
	if humanoid == nil or humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		return
	end
	for _, seat in berth.seats do
		if berth.aboard[seat] == nil and seat.Occupant == nil then
			berth.aboard[seat] = player
			player:SetAttribute(Attributes.Notice, nil)
			player:SetAttribute(Attributes.Berth, berth.index)
			seat:Sit(humanoid)
			refreshCountdown(berth)
			return
		end
	end
end

-- The seats are under the rock floor, out of sight: a player who stands up goes back to the quay.
local function onOccupantChanged(berth: Berth, seat: Seat)
	local player = berth.aboard[seat]
	if player == nil or berth.state ~= "Open" then
		return
	end
	local occupant = seat.Occupant
	if occupant and occupant.Parent == player.Character then
		return
	end
	release(berth, seat)
	task.defer(toQuay, berth, seat, player)
end

-- Stepping into the square of a boat is enough to board it.
local function boardFromSquares()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character.PrimaryPart else nil
		if root and player:GetAttribute(Attributes.Berth) == nil then
			for _, berth in berths do
				local offset = berth.pad.CFrame:PointToObjectSpace(root.Position)
				local half = berth.pad.Size / 2
				if math.abs(offset.X) < half.X and math.abs(offset.Y) < half.Y and math.abs(offset.Z) < half.Z then
					board(berth, player)
				end
			end
		end
	end
end

local function teleport(crew: { Player })
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	for attempt = 1, Config.TeleportTries do
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(Config.GamePlaceId, crew, options)
		end)
		if ok then
			return
		end
		warn(`[Lobby] teleport failed, try {attempt}: {err}`)
		if attempt < Config.TeleportTries then
			task.wait(Config.RetryDelay)
		end
	end
	for _, player in crew do
		failed[player] = true
	end
end

local function inGame(crew: { Player }): boolean
	for _, player in crew do
		if player.Parent == Players and not failed[player] then
			return true
		end
	end
	return false
end

local function depart(berth: Berth)
	local crew = crewOf(berth)
	for _, player in crew do
		tries[player] = nil
		failed[player] = nil
	end
	setState(berth, "Leaving", Config.DiveTime)
	task.wait(Config.DiveTime)

	local notice = "TeleportFailed"
	-- A local file is not a place of the game: Roblox has nowhere to teleport from.
	if game.GameId == 0 then
		notice = "Local"
	else
		teleport(crew)
		local limit = os.clock() + Config.TeleportTimeout
		while inGame(crew) and os.clock() < limit do
			task.wait(0.5)
		end
	end

	-- Those who are still here come back to the berth.
	setState(berth, "Away", Config.AwayTime)
	for _, seat in berth.seats do
		local player = berth.aboard[seat]
		if player and player.Parent == Players then
			player:SetAttribute(Attributes.Notice, notice)
			local humanoid = humanoidOf(player)
			if humanoid then
				humanoid.Sit = false
			end
			local character = player.Character
			local spawnPart = Workspace:FindFirstChild("Spawn")
			release(berth, seat)
			if character and spawnPart and spawnPart:IsA("BasePart") then
				task.delay(0.1, function()
					character:PivotTo(spawnPart.CFrame + Vector3.new(0, 4, 0))
				end)
			end
		end
	end
	task.wait(Config.AwayTime)
	setState(berth, "Open", 0)
end

local function onTeleportFailed(
	player: Player,
	result: Enum.TeleportResult,
	message: string,
	placeId: number,
	options: Instance?
)
	warn(`[Lobby] teleport of a player failed: {result.Name} {message}`)
	local count = (tries[player] or 0) + 1
	tries[player] = count
	if count >= Config.TeleportTries or result == Enum.TeleportResult.IsTeleporting then
		failed[player] = result ~= Enum.TeleportResult.IsTeleporting
		return
	end
	task.wait(Config.RetryDelay)
	if player.Parent == Players then
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(placeId, { player }, options :: any)
		end)
		if not ok then
			warn(`[Lobby] teleport retry failed: {err}`)
			failed[player] = true
		end
	end
end

local function build(index: number, model: Model): Berth
	local hatch = model:WaitForChild("Hatch") :: BasePart
	local title = string.format(Texts.Boat, tostring(model:GetAttribute(Attributes.Title)))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = title
	prompt.ActionText = Texts.Board
	prompt.HoldDuration = Config.PromptHold
	prompt.MaxActivationDistance = Config.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = hatch

	local berth: Berth = {
		index = index,
		model = model,
		pad = model:WaitForChild("Pad") :: BasePart,
		prompt = prompt,
		seats = {},
		aboard = {},
		solid = {},
		state = "Open",
		endsAt = 0,
	}
	for _, item in model:GetDescendants() do
		if item:IsA("Seat") then
			table.insert(berth.seats, item)
			item:GetPropertyChangedSignal("Occupant"):Connect(function()
				onOccupantChanged(berth, item)
			end)
		elseif item:IsA("BasePart") and item.CanCollide then
			table.insert(berth.solid, item)
		end
	end
	prompt.Triggered:Connect(function(player)
		board(berth, player)
	end)
	return berth
end

local function onPlayerRemoving(player: Player)
	tries[player] = nil
	failed[player] = nil
	for _, berth in berths do
		for _, seat in berth.seats do
			if berth.aboard[seat] == player then
				release(berth, seat)
			end
		end
	end
end

function BerthService.start()
	local dock = Workspace:WaitForChild("Dock")
	local folder = dock:WaitForChild("Berths")
	for index = 1, #folder:GetChildren() do
		local berth = build(index, folder:WaitForChild(`Berth{index}`) :: Model)
		table.insert(berths, berth)
		publish(berth)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	TeleportService.TeleportInitFailed:Connect(onTeleportFailed :: any)

	while true do
		task.wait(0.2)
		boardFromSquares()
		for _, berth in berths do
			if berth.state == "Open" and berth.endsAt > 0 and now() >= berth.endsAt then
				task.spawn(depart, berth)
			end
		end
	end
end

return BerthService
