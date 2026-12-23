-- SEA LIFE: a small fish and a jellyfish. Needs shared.SubKit (assets/boat/A_K).
-- Builds the meshes, uploads them, stores parts in ReplicatedStorage.SeaModels. Run in Edit.
local K=shared.SubKit local V=Vector3.new local AS=game:GetService("AssetService") K.T=nil
local built={}
local function part(m,name,props,shade,angle)
	local lo,hi=V(1e9,1e9,1e9),V(-1e9,-1e9,-1e9) for _,p in m.v do lo=lo:Min(p) hi=hi:Max(p) end local c=(lo+hi)/2
	local mm={v={},f=m.f} for i,p in m.v do mm.v[i]=p-c end
	local em,tris=K.finish(mm,name,shade and function(p,n) return shade(p+c,n) end,angle)
	built[name]={em=em,tris=tris,props=props,pivot=-c}
end
local function ring(z,w,h,y,n) local r={} for j=0,n-1 do local a=j/n*2*math.pi table.insert(r,V(math.cos(a)*w,(y or 0)+math.sin(a)*h,z)) end return r end
-- fish: nose at -Z, 2 studs long, dark back and silver belly
local m=K.new()
K.loft(m,{ring(-1,0.03,0.04,-0.02,8),ring(-0.75,0.13,0.2,0,8),ring(-0.3,0.2,0.36,0,8),ring(0.2,0.14,0.27,0,8),ring(0.55,0.05,0.09,0.02,8)},true,"se")
local function fin(a,b,c,t) K.loft(m,{{a+V(t,0,0),b+V(t,0,0),c+V(t,0,0)},{a-V(t,0,0),b-V(t,0,0),c-V(t,0,0)}},true,"se") end
fin(V(0,0.04,0.5),V(0,0.42,1),V(0,0.02,0.78),0.015) fin(V(0,0,0.5),V(0,-0.38,1),V(0,0.02,0.78),0.015)
fin(V(0,0.33,-0.35),V(0,0.56,0.15),V(0,0.24,0.25),0.015) fin(V(0,-0.32,-0.05),V(0,-0.46,0.3),V(0,-0.22,0.3),0.015)
part(m,"Fish",{Color=Color3.fromRGB(186,204,206),Material=Enum.Material.SmoothPlastic},function(p,n) return math.clamp(0.72-n.Y*0.35-(p.Z>0.5 and 0.2 or 0),0.25,1) end,50)
-- jellyfish: the bell alone (it pulses) and the arms
local b=K.new()
local up=CFrame.Angles(math.rad(90),0,0) -- lathe axis up: local +Z goes to -Y
K.lathe(b,up,{{0.05,-1.1},{0.7,-0.98},{1.2,-0.6},{1.42,0},{1.36,0.38},{1.1,0.3},{0.95,-0.1},{0.5,-0.45},{0.05,-0.55}},14)
part(b,"JellyBell",{Color=Color3.fromRGB(150,196,226),Material=Enum.Material.SmoothPlastic,Transparency=0.35},nil,70)
local g=K.new() K.lathe(g,up,{{0.05,-0.62},{0.42,-0.5},{0.5,-0.2},{0.3,0.1},{0.05,0.16}},10)
part(g,"JellyHeart",{Color=Color3.fromRGB(120,214,236),Material=Enum.Material.Neon},nil,70)
local t=K.new()
for i=0,7 do local a=i/8*2*math.pi local r=1.15 local pts={} for k=0,5 do local w=math.sin(k*1.1+i*1.7)*0.16*k/2 table.insert(pts,V(math.cos(a)*(r-k*0.05)+w,-0.25-k*(0.62+(i%3)*0.14),math.sin(a)*(r-k*0.05)+w*0.6)) end K.tube(t,pts,{0.045,0.04,0.035,0.03,0.02,0.008},4) end
for i=0,2 do local a=i/3*2*math.pi local pts={} for k=0,4 do table.insert(pts,V(math.cos(a+k*0.5)*0.22,0-k*0.55,math.sin(a+k*0.5)*0.22)) end K.tube(t,pts,{0.16,0.2,0.16,0.1,0.02},5) end
part(t,"JellyArms",{Color=Color3.fromRGB(176,206,226),Material=Enum.Material.SmoothPlastic,Transparency=0.3},nil,60)

local RS=game:GetService("ReplicatedStorage") local out=Instance.new("Folder") out.Name="SeaModels" local log={}
for name,d in built do local uri
	for try=1,3 do local ok,x,y=pcall(function() return AS:CreatePlatformContentAsync(d.em,Enum.AssetType.Mesh,{Name="Glubina sea "..name,Description="Sea life part"}) end)
		local c=ok and (typeof(x)=="Content" and x or typeof(y)=="Content" and y) if c then uri=c.Uri break else table.insert(log,name..": "..tostring(x).." "..tostring(y)) task.wait(3) end end
	if uri then local q=AS:CreateMeshPartAsync(Content.fromUri(uri),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
		q.Name=name for k,v in d.props do q[k]=v end q.PivotOffset=CFrame.new(d.pivot) q:PivotTo(CFrame.identity)
		q.Anchored=true q.CanCollide=false q.CanTouch=false q.CanQuery=false q.CastShadow=false q.Parent=out
		table.insert(log,name.." "..d.tris.." tris "..tostring(q.Size)) end end
local old=RS:FindFirstChild("SeaModels") if old then old:Destroy() end out.Parent=RS
return table.concat(log,"\n")
