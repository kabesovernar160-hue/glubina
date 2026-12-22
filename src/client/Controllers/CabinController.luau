--!strict
-- Driver zone, client side: draws only the rooms near the camera (phones cannot afford
-- all four at once) and keeps the main engine moving while the battery has charge.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CabinConfig = require(Shared:WaitForChild("Config"):WaitForChild("Cabin") :: ModuleScript)
local DriverConfig = require(Shared:WaitForChild("Config"):WaitForChild("Driver") :: ModuleScript)
local SubState = require(Shared:WaitForChild("SubState") :: ModuleScript)

type Room = {
	name: string,
	order: number,
	box: BasePart,
	shown: boolean,
	parts: { [BasePart]: boolean },
	-- Lights and picture surfaces that were on when their room was hidden.
	paused: { [Light | SurfaceGui]: boolean },
}

local CabinController = {}

local rooms: { Room } = {}

-- Distance from a point to the box of a room, 0 inside.
local function distanceTo(room: Room, position: Vector3): number
	local offset = room.box.CFrame:PointToObjectSpace(position)
	local half = room.box.Size / 2
	return (offset - offset:Max(-half):Min(half)).Magnitude
end

local function nearest(position: Vector3): (Room?, number)
	local best: Room? = nil
	local bestDistance = math.huge
	for _, room in rooms do
		local distance = distanceTo(room, position)
		if distance < bestDistance then
			best, bestDistance = room, distance
		end
	end
	return best, bestDistance
end

local function setPart(room: Room, part: BasePart, shown: boolean)
	part.LocalTransparencyModifier = if shown then 0 else 1
	for _, child in part:GetChildren() do
		if child:IsA("Light") or child:IsA("SurfaceGui") then
			local item = child :: Light | SurfaceGui
			if shown then
				if room.paused[item] then
					item.Enabled = true
				end
			elseif item.Enabled then
				room.paused[item] = true
				item.Enabled = false
			end
		end
	end
end

local function showRoom(room: Room, shown: boolean)
	if room.shown == shown then
		return
	end
	room.shown = shown
	for part in room.parts do
		setPart(room, part, shown)
	end
	if shown then
		table.clear(room.paused)
	end
end

local function refresh()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local room, distance = nearest(camera.CFrame.Position)
	if room == nil then
		return
	end
	local outside = distance > CabinConfig.OutsideMargin
	for _, other in rooms do
		if outside then
			showRoom(other, other.order == CabinConfig.OutsideRoom)
		else
			showRoom(other, math.abs(other.order - room.order) <= CabinConfig.VisibleRooms)
		end
	end
end

local function addPart(part: BasePart)
	local room = nearest(part.Position)
	if room then
		room.parts[part] = true
		if not room.shown then
			setPart(room, part, false)
		end
	end
end

local function removePart(part: BasePart)
	for _, room in rooms do
		room.parts[part] = nil
	end
end

local function watch(container: Instance)
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("BasePart") then
			addPart(descendant)
		end
	end
	container.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			addPart(descendant)
		end
	end)
	container.DescendantRemoving:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			removePart(descendant)
		end
	end)
end

local function collectRooms(sub: Model): boolean
	local boxes = sub:WaitForChild(CabinConfig.RoomsName, 10)
	if boxes == nil then
		warn(`[CabinController] {CabinConfig.RoomsName} not found, all rooms stay visible`)
		return false
	end
	for _, box in boxes:GetChildren() do
		local order = box:GetAttribute(CabinConfig.OrderAttribute)
		if box:IsA("BasePart") and type(order) == "number" then
			table.insert(rooms, { name = box.Name, order = order, box = box, shown = true, parts = {}, paused = {} })
		end
	end
	return #rooms > 0
end

local function collectParts(sub: Model)
	for _, child in sub:GetChildren() do
		if child.Name == CabinConfig.InteriorName then
			for _, group in child:GetChildren() do
				if group.Name ~= CabinConfig.StructureName then
					watch(group)
				end
			end
		elseif child:IsA("Model") and not table.find(CabinConfig.SkipModels, child.Name) then
			watch(child)
		end
	end
end

local function engineShown(): boolean
	for _, room in rooms do
		if room.name == CabinConfig.EngineRoom then
			return room.shown
		end
	end
	return true
end

local function animateEngine(sub: Model)
	local rest: { [PVInstance]: CFrame } = {}
	local function track(tag: string)
		for _, item in CollectionService:GetTagged(tag) do
			if item:IsA("PVInstance") then
				rest[item] = item:GetPivot()
			end
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(item)
			if item:IsA("PVInstance") then
				rest[item] = item:GetPivot()
			end
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(item)
			rest[item :: any] = nil
		end)
	end
	track(CabinConfig.FlywheelTag)
	track(CabinConfig.RockerTag)

	local angle = 0
	local swing = math.rad(CabinConfig.RockerAngle)
	RunService.RenderStepped:Connect(function(dt: number)
		local snapshot = SubState.read(sub)
		if snapshot.battery <= 0 or not engineShown() then
			return
		end
		local speed = math.min(math.abs(snapshot.speed), DriverConfig.MaxSpeed * DriverConfig.MaxPowerFactor)
		-- The rockers repeat after whole flywheel turns, so the angle can wrap here.
		angle = (angle + (CabinConfig.IdleSpin + speed * CabinConfig.SpeedSpin) * dt) % (math.pi * 2)
		for item, pivot in rest do
			if item:HasTag(CabinConfig.FlywheelTag) then
				item:PivotTo(pivot * CFrame.Angles(0, 0, angle))
			else
				local phase = item:GetAttribute(CabinConfig.PhaseAttribute)
				local offset = if type(phase) == "number" then phase * math.pi * 2 else 0
				item:PivotTo(pivot * CFrame.Angles(0, 0, math.sin(angle * CabinConfig.RockerRatio + offset) * swing))
			end
		end
	end)
end

function CabinController.start()
	local sub = SubState.waitForModel()
	if sub == nil then
		return
	end
	if collectRooms(sub) then
		collectParts(sub)
		local since = 0
		RunService.RenderStepped:Connect(function(dt: number)
			since += dt
			if since >= CabinConfig.CheckInterval then
				since = 0
				refresh()
			end
		end)
	end
	animateEngine(sub)
end

return CabinController
