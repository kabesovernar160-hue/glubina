--!strict
-- Server entry point. Creates remotes, then loads every module in Services/.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Loader = require(Shared:WaitForChild("Loader") :: ModuleScript)
local Net = require(Shared:WaitForChild("Net") :: ModuleScript)

Net.setup()
Loader.run(script.Parent:WaitForChild("Services"), "Server")
