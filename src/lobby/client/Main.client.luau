--!strict
-- Client entry point of the lobby. Loads every module in Controllers/.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Loader = require(Shared:WaitForChild("Loader") :: ModuleScript)

Loader.run(script.Parent:WaitForChild("Controllers"), "LobbyClient")
