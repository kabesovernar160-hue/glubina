--!strict
-- Crates with spare parts and air plants outside. The server puts them on the seabed and
-- decides who takes what; clients draw them (Controllers/FindController).
-- State: attributes on ReplicatedStorage.Finds.<name>. Numbers and places: Config/Finds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local FindsConfig = require(Config:WaitForChild("Finds") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)
local DiverService = require(script.Parent:WaitForChild("DiverService") :: ModuleScript)
local ZoneService = require(script.Parent:WaitForChild("ZoneService") :: ModuleScript)

local FindService = {}

local random = Random.new()
local folder: Folder? = nil
local records: { Configuration } = {}
local builtFor: Instance? = nil -- the map these places belong to
local dive = 0 -- grows with every reset, so a plant of the last dive does not regrow in this one

-- The ground under a place, or nil if there is none.
local function ground(position: Vector3): Vector3?
	local world = Workspace:FindFirstChild(DriverConfig.WorldName)
	if world == nil then
		return nil
	end
	local solids = {}
	for _, name in DriverConfig.SolidGroups do
		local group = world:FindFirstChild(name)
		if group then
			table.insert(solids, group)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = solids
	local from = position + Vector3.yAxis * FindsConfig.DropFrom
	local hit = Workspace:Raycast(from, Vector3.yAxis * -(FindsConfig.DropFrom + FindsConfig.DropDepth), params)
	return if hit then hit.Position else nil
end

-- The first zone has its places in Config/Finds, the maps of the others carry markers.
local function placesOfZone(): { FindsConfig.Place }
	local places: { FindsConfig.Place } = {}
	for _, kind in { "Crate", "AirPlant" } :: { FindsConfig.Kind } do
		for _, position in ZoneService.markers(kind) do
			table.insert(places, { kind = kind, position = position })
		end
	end
	return if #places == 0 and ZoneService.index() == 1 then FindsConfig.Places else places
end

local function build()
	local parent = folder
	if parent == nil then
		return
	end
	builtFor = ZoneService.map()
	for _, record in records do
		record:Destroy()
	end
	table.clear(records)
	for index, place in placesOfZone() do
		local position = ground(place.position)
		if position then
			local record = Instance.new("Configuration")
			record.Name = place.kind .. index
			record:SetAttribute(FindsConfig.KindAttribute, place.kind)
			record:SetAttribute(FindsConfig.PositionAttribute, position)
			record:SetAttribute(FindsConfig.ReadyAttribute, false)
			record.Parent = parent
			table.insert(records, record)
		else
			warn(`[FindService] No ground under {place.kind} at {place.position}, it is left out`)
		end
	end
end

local function onCollect(player: Player, name: unknown)
	local parent = folder
	local position = DiverService.worldPosition(player)
	if parent == nil or position == nil or type(name) ~= "string" then
		return
	end
	local record = parent:FindFirstChild(name)
	if record == nil or record:GetAttribute(FindsConfig.ReadyAttribute) ~= true then
		return
	end
	local place = record:GetAttribute(FindsConfig.PositionAttribute)
	if typeof(place) ~= "Vector3" or (place - position).Magnitude > FindsConfig.ServerRange then
		return
	end

	if record:GetAttribute(FindsConfig.KindAttribute) == "AirPlant" then
		DiverService.giveAir(player, FindsConfig.PlantAir)
		record:SetAttribute(FindsConfig.ReadyAttribute, false)
		Net.get(Net.Names.Cue):FireClient(player, "Breath")
		local now = dive
		task.delay(FindsConfig.PlantRegrow, function()
			if now == dive then
				record:SetAttribute(FindsConfig.ReadyAttribute, true)
			end
		end)
		return
	end
	local amount = record:GetAttribute(FindsConfig.AmountAttribute)
	if DiverService.carry(player, if type(amount) == "number" then amount else 1) then
		record:SetAttribute(FindsConfig.ReadyAttribute, false)
		Net.get(Net.Names.Cue):FireClient(player, "Collect")
	else
		Net.get(Net.Names.Message):FireClient(player, "HandsFull")
	end
end

-- A new dive: all plants are full, some of the crates lie on the seabed.
function FindService.reset()
	dive += 1
	if builtFor ~= ZoneService.map() then
		build()
	end
	local crates: { Configuration } = {}
	for _, record in records do
		if record:GetAttribute(FindsConfig.KindAttribute) == "Crate" then
			record:SetAttribute(FindsConfig.ReadyAttribute, false)
			record:SetAttribute(
				FindsConfig.AmountAttribute,
				random:NextInteger(FindsConfig.CrateMin, FindsConfig.CrateMax)
			)
			table.insert(crates, record)
		else
			record:SetAttribute(FindsConfig.ReadyAttribute, true)
		end
	end
	random:Shuffle(crates)
	for index = 1, math.min(FindsConfig.Crates, #crates) do
		crates[index]:SetAttribute(FindsConfig.ReadyAttribute, true)
	end
end

function FindService.init()
	local created = Instance.new("Folder")
	created.Name = FindsConfig.FolderName
	created.Parent = ReplicatedStorage
	folder = created
end

function FindService.start()
	build()
	FindService.reset()
	Net.get(Net.Names.RequestCollect).OnServerEvent:Connect(onCollect)
end

return FindService
