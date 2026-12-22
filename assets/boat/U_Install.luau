local AS=game:GetService("AssetService") local S=workspace.Submarine local U=shared.Up local v1=game.ServerStorage.Submarine_v1 local n,miss=0,{}
local leather={SeatLeather=true,SonarStool=true}
local function swap(p,key) local u=U[key] if not u then table.insert(miss,key) return end
	local q=AS:CreateMeshPartAsync(Content.fromUri(u.uri),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
	for _,k in {"Name","Size","CFrame","PivotOffset","Material","Color","Transparency","Reflectance"} do q[k]=p[k] end if leather[p.Name] then q.Material=Enum.Material.Leather end
	q.Anchored=true q.CanCollide=false q.CanTouch=false q.CanQuery=false q.CastShadow=false q.Locked=true for _,t in p:GetTags() do q:AddTag(t) end for k,v in p:GetAttributes() do q:SetAttribute(k,v) end
	local par=p.Parent local prim=par:IsA("Model") and par.PrimaryPart==p q.Parent=par if prim then par.PrimaryPart=q end p:Destroy() n+=1 end
for _,p in S.Interior:GetDescendants() do if p:IsA("MeshPart") and p.MeshContent.SourceType==Enum.ContentSourceType.Object then swap(p,"I:"..p.Name) end end
for _,p in S.Exterior:GetDescendants() do if p:IsA("MeshPart") and p.MeshContent.SourceType==Enum.ContentSourceType.Object then local mini=p:FindFirstAncestor("MiniSub") or p:FindFirstAncestor("MiniSubDock") swap(p,mini and "I:"..p.Name or "K:"..(p.Name=="Hub" and "Prop" or p.Name)) end end
-- the other rockers are copies of the first one
local E=S.Interior.Engine for i=2,6 do local o=E:FindFirstChild("EngineRocker"..i) if o then o:Destroy() end local c=E.EngineRocker1:Clone() c.Name="EngineRocker"..i c.CFrame+=Vector3.new(0,0,(i-1)*1.14) c:SetAttribute("Phase",({0,4,2,5,1,3})[i]/6) c.Parent=E end
local parts,tris=0,0 for _,d in S:GetDescendants() do if d:IsA("BasePart") then parts+=1 end end
return "installed "..n.." parts "..parts.." missing "..table.concat(miss,",")
