-- CREATURE: Listener, second part. Splits the teeth, uploads the meshes, stores the model.
local K=shared.SubKit local C=shared.CreatureKit local V=Vector3.new local AS=game:GetService("AssetService") K.T=nil
local folder=workspace.CreaturePreview folder.Teeth:Destroy()
for _,up in {true,false} do local t=K.new() for _,sx in {-1,1} do for i=(up and 0 or 1),9,2 do local z=-4.8-i*1.12 local w=4.5-math.max(0,i-2)*0.32 local base=V(sx*w*(up and 0.92 or 0.8),up and 0.6 or -2.9,z) local tip=base+V(-sx*0.15,(up and -1 or 1)*(2.3+(i%3)*0.6),-0.5) K.tube(t,{base,(base+tip)/2,tip},{0.34,0.24,0.03},6) end end
	C.part(t,up and "Teeth" or "JawTeeth",{Color=Color3.fromRGB(232,224,196),Material=Enum.Material.SmoothPlastic},nil,30) end
local RS=game.ReplicatedStorage local models=RS:FindFirstChild("CreatureModels") if not models then models=Instance.new("Folder") models.Name="CreatureModels" models.Parent=RS end
local old=models:FindFirstChild("Listener") if old then old:Destroy() end
local out=Instance.new("Model") out.Name="Listener" local log={}
for _,n in {"Head","Jaw","Mouth","Teeth","JawTeeth","EarWeb","Body","Glow","Tail"} do
	local uri for try=1,3 do local ok,a,b=pcall(function() return AS:CreatePlatformContentAsync(C.meshes[n].em,Enum.AssetType.Mesh,{Name="Glubina creature "..n,Description="Creature part"}) end)
		local c=ok and (typeof(a)=="Content" and a or typeof(b)=="Content" and b) if c then uri=c.Uri break else table.insert(log,n..": "..tostring(a).." "..tostring(b)) task.wait(3) end end
	if uri then local src=folder:FindFirstChild(n) or folder:FindFirstChild(n.."1") local q=AS:CreateMeshPartAsync(Content.fromUri(uri),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
		q.Name=n q.Color=src.Color q.Material=src.Material q.Transparency=src.Transparency
		-- pivot at the neck (or the middle of a body segment)
		local k=(n=="Body" or n=="Glow") and q.Size.X/src.Size.X or 1 local pv=src.PivotOffset.Position q.PivotOffset=CFrame.new(V(pv.X*k,pv.Y*k,pv.Z)) q:PivotTo(CFrame.identity)
		q.Anchored=true q.CanCollide=false q.CanTouch=false q.CanQuery=false q.CastShadow=false q.Parent=out end end
out.Parent=models folder:Destroy() shared.CreatureKit=nil
local names={} for _,p in out:GetChildren() do table.insert(names,p.Name.." "..tostring(p.Size).." pv "..tostring(p.PivotOffset.Position)) end
return table.concat(names,"\n").."\n"..table.concat(log,"\n")
