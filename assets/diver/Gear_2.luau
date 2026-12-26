-- DIVER GEAR, second part: uploads the preview and stores it in ReplicatedStorage.DiverModels.
-- The pivot of every part is the origin it was built around. Run in Edit after Gear.
local I = shared.Int
local AS = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
local P = workspace.DiverPreview
local out = Instance.new("Folder")
out.Name = "DiverModels"
local log = {}
local left = #shared.Gear
for _, name in shared.Gear do
	task.spawn(function()
		local src = P[name]
		local d = I.meshes[name]
		local uri
		for try = 1, 3 do
			local ok, a, b = pcall(function()
				return AS:CreatePlatformContentAsync(
					d.em,
					Enum.AssetType.Mesh,
					{ Name = "Glubina diver " .. name, Description = "Diver gear part" }
				)
			end)
			local c = ok and (typeof(a) == "Content" and a or typeof(b) == "Content" and b)
			if c then
				uri = c.Uri
				break
			else
				table.insert(log, name .. ": " .. tostring(a) .. " " .. tostring(b))
				task.wait(3)
			end
		end
		if uri then
			local q = AS:CreateMeshPartAsync(
				Content.fromUri(uri),
				{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic }
			)
			q.Name = name
			q.Color = src.Color
			q.Material = src.Material
			q.Transparency = src.Transparency
			q.PivotOffset = CFrame.new(-d.ctr)
			q:PivotTo(CFrame.identity)
			q.Anchored = true
			q.CanCollide = false
			q.CanTouch = false
			q.CanQuery = false
			q.CastShadow = false
			q.Parent = out
			table.insert(log, name .. " " .. d.tris .. " tris " .. tostring(q.Size))
		end
		left -= 1
	end)
end
while left > 0 do
	task.wait(0.2)
end
if #out:GetChildren() < #shared.Gear then
	return "NOT STORED\n" .. table.concat(log, "\n")
end
local old = RS:FindFirstChild("DiverModels")
if old then
	old:Destroy()
end
out.Parent = RS
P:Destroy()
return table.concat(log, "\n")
