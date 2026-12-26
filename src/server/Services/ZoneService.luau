--!strict
-- Which map is in the game. Only one is in Workspace (as "World"), the others wait in
-- ServerStorage under the names from Config/Zones: clients never load them.
-- MissionService decides when to change the zone.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local DriverConfig = require(Config:WaitForChild("Driver") :: ModuleScript)
local Zones = require(Config:WaitForChild("Zones") :: ModuleScript)
local SubStateService = require(script.Parent:WaitForChild("SubStateService") :: ModuleScript)

local MARKERS = "Markers" -- Model in the map: invisible parts that say where things are

local ZoneService = {}

local current = 1
local maps: { [number]: Instance } = {}

local function findMap(index: number): Instance?
	local zone = Zones[index]
	if zone == nil then
		return nil
	end
	local known = maps[index]
	if known then
		return known
	end
	local found = ServerStorage:FindFirstChild(zone.map)
	if found then
		maps[index] = found
	end
	return found
end

-- Number of the zone in Config/Zones.
function ZoneService.index(): number
	return current
end

function ZoneService.zone(): Zones.Zone
	return Zones[current]
end

-- The map in Workspace, or nil.
function ZoneService.map(): Instance?
	return maps[current]
end

function ZoneService.hasNext(): boolean
	return findMap(current + 1) ~= nil
end

local function markerFolder(): Instance?
	local map = maps[current]
	return if map then map:FindFirstChild(MARKERS) else nil
end

-- World position of a marker in the map, or nil.
function ZoneService.marker(name: string): Vector3?
	local folder = markerFolder()
	local found = if folder then folder:FindFirstChild(name) else nil
	return if found and found:IsA("BasePart") then found.Position else nil
end

-- All markers Prefix1, Prefix2...
function ZoneService.markers(prefix: string): { Vector3 }
	local positions: { Vector3 } = {}
	local folder = markerFolder()
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("BasePart") and string.match(child.Name, `^{prefix}%d+$`) then
				table.insert(positions, child.Position)
			end
		end
	end
	return positions
end

-- Where the boat appears in this zone.
function ZoneService.startPosition(): Vector3
	return ZoneService.marker("Start") or Vector3.zero
end

-- Where the way down to the next zone begins.
function ZoneService.exitPosition(): Vector3?
	return ZoneService.marker("Exit") or ZoneService.zone().exit
end

-- Puts the map of this zone into Workspace instead of the current one.
function ZoneService.load(index: number)
	local map = findMap(index)
	if index ~= current then
		assert(map, `no map for zone {index}`)
		local old = maps[current]
		if old then
			old.Parent = ServerStorage
			old.Name = Zones[current].map
		end
		if map:IsA("Model") and map.ModelStreamingMode ~= Enum.ModelStreamingMode.Persistent then
			warn(`[ZoneService] {map.Name} is not Persistent: far parts of it will not reach the players`)
		end
		map.Name = DriverConfig.WorldName
		map.Parent = Workspace
		current = index
	end
	SubStateService.setZone(Zones[current])
end

function ZoneService.init()
	maps[1] = Workspace:FindFirstChild(DriverConfig.WorldName)
end

return ZoneService
