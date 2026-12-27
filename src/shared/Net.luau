--!strict
-- Every RemoteEvent name lives in Net.Names. Do not create remotes anywhere else.
-- The server creates all remotes in Net.setup(); clients get them with Net.get().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

local Net = {}

Net.Names = table.freeze({
	-- Client asks the server to change the energy split (Mechanic): units per consumer.
	RequestPowerSplit = "RequestPowerSplit",

	-- Driver: held controls (throttle, turn, vertical), each -1..1.
	RequestDriveInput = "RequestDriveInput",
	-- Driver: switch headlights on or off.
	RequestLights = "RequestLights",

	-- Sonar: send an active ping.
	RequestPing = "RequestPing",
	-- Sonar: mark a world point for the driver (Vector3), or nil to clear it.
	RequestCourse = "RequestCourse",
	-- Server to clients: what the last ping saw (Sonar.Echo, see SonarService).
	SonarEcho = "SonarEcho",

	-- Diver: take the find with this name (Config/Finds).
	RequestCollect = "RequestCollect",
	-- Diver: go back in through the hatch.
	RequestEnter = "RequestEnter",
	-- Diver: quick signal to the crew, "Pull" | "Danger" | "Found" (Config/Diver.Signals).
	RequestSignal = "RequestSignal",
	-- Anyone at the workbench: build the next level of an upgrade (Config/Upgrades.Id).
	RequestUpgrade = "RequestUpgrade",

	-- Crew: take a free role, a key of Config/Texts.Roles (CrewService).
	RequestRole = "RequestRole",

	-- Server to clients: something to hear or feel right now (cue name, optional number).
	Cue = "Cue",
	-- Server to clients: a message from Config/Mission.Texts.Messages (key).
	Message = "Message",
})

local function isKnown(name: string): boolean
	for _, known in Net.Names do
		if known == name then
			return true
		end
	end
	return false
end

-- Server only. Call once before services start.
function Net.setup()
	assert(RunService:IsServer(), "Net.setup is server-only")

	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if folder == nil then
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = ReplicatedStorage
		folder = created
	end
	assert(folder, "Remotes folder missing")

	for _, name in Net.Names do
		if folder:FindFirstChild(name) == nil then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
end

function Net.get(name: string): RemoteEvent
	assert(isKnown(name), `Unknown remote "{name}": add it to Net.Names`)

	local remote: Instance?
	if RunService:IsServer() then
		local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		remote = if folder then folder:FindFirstChild(name) else nil
	else
		remote = ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name)
	end

	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	error(`Remote "{name}" not found: was Net.setup() called on the server?`)
end

return Net
