--!strict
-- Loads every ModuleScript in a folder.
-- Phase 1: init() on all modules, in name order. init must not yield.
-- Phase 2: start() on all modules, each in its own thread.

type Module = {
	init: (() -> ())?,
	start: (() -> ())?,
}

type Entry = {
	name: string,
	module: Module,
}

local Loader = {}

function Loader.run(folder: Instance, label: string)
	local children = folder:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)

	local entries: { Entry } = {}
	for _, child in children do
		if child:IsA("ModuleScript") then
			local ok, result = pcall(require, child)
			if not ok then
				warn(`[{label}] require {child.Name} failed: {result}`)
			elseif type(result) ~= "table" then
				warn(`[{label}] {child.Name} must return a table`)
			else
				table.insert(entries, { name = child.Name, module = result :: any })
			end
		end
	end

	for _, entry in entries do
		local init = entry.module.init
		if init then
			local thread = coroutine.create(init)
			local ok, err = coroutine.resume(thread)
			if not ok then
				warn(`[{label}] {entry.name}.init failed: {err}`)
			elseif coroutine.status(thread) ~= "dead" then
				warn(`[{label}] {entry.name}.init yielded: init must not wait, move waiting code to start()`)
			end
		end
	end

	for _, entry in entries do
		local start = entry.module.start
		if start then
			task.spawn(function()
				local ok, err = xpcall(start, debug.traceback)
				if not ok then
					warn(`[{label}] {entry.name}.start failed: {err}`)
				end
			end)
		end
	end
end

return Loader
