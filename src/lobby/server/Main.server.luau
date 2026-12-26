--!strict
-- Server entry point of the lobby. Loads every module in Services/.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Loader = require(Shared:WaitForChild("Loader") :: ModuleScript)

Loader.run(script.Parent:WaitForChild("Services"), "Lobby")
