-- CREATURE: Listener. Needs shared.SubKit (assets/boat/A_K). Builds a preview in Workspace.CreaturePreview.
local K=shared.SubKit local V=Vector3.new local AS=game:GetService("AssetService") K.T=nil
local folder=workspace:FindFirstChild("CreaturePreview") if folder then folder:Destroy() end folder=Instance.new("Model") folder.Name="CreaturePreview" folder.Parent=workspace
local C={meshes={}} shared.CreatureKit=C
function C.part(m,name,props,shade,angle)
	local lo,hi=V(1e9,1e9,1e9),V(-1e9,-1e9,-1e9) for _,p in m.v do lo=lo:Min(p) hi=hi:Max(p) end local c=(lo+hi)/2
	local mm={v={},f=m.f} for i,p in m.v do mm.v[i]=p-c end
	local em,tris=K.finish(mm,name,shade and function(p,n) return shade(p+c,n) end,angle)
	local mp=AS:CreateMeshPartAsync(Content.fromObject(em),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
	mp.Name=name mp.CFrame=CFrame.new(c) mp.PivotOffset=CFrame.new(-c) mp.Anchored=true mp.CanCollide=false mp.CanTouch=false mp.CanQuery=false mp.CastShadow=false mp.Locked=true
	for k,v in props do mp[k]=v end C.meshes[name]={em=em,tris=tris} mp.Parent=folder return mp
end
local function ring(z,w,h,y,n,top) local r={} for j=0,n-1 do local a=j/n*2*math.pi local x,yy=math.cos(a),math.sin(a) table.insert(r,V(x*w,(y or 0)+(yy>0 and yy*h*(top or 1) or yy*h),z)) end return r end
-- pale belly, dark back, blotches
local function skin(p,n) local b=math.noise(p.X*0.35,p.Y*0.35,p.Z*0.3)*0.22 return math.clamp(0.62-n.Y*0.3+b,0.22,1) end
local skinColor=Color3.fromRGB(178,170,160)
local m=K.new()
K.loft(m,{ring(3,4.3,4.6,0,20),ring(0,4.9,5.1,0,20),ring(-4,5.1,5.0,0.5,20),ring(-8,4.8,3.9,1.4,20),ring(-12,4.0,2.7,2.1,20),ring(-15.5,2.6,1.6,2.3,20),ring(-17.3,1.0,0.7,2.2,20)},true,"se")
for _,sx in {-1,1} do for i=0,2 do K.tube(m,{V(sx*4.2,1.5+i*0.9,-1.5+i),V(sx*(8.5+i),3.5+i*2.4,1.5+i*2),V(sx*(11+i*1.2),4.6+i*3.4,5+i*2.6)},{0.45,0.28,0.06},6) end
	-- scars where the eyes should be
	K.tube(m,{V(sx*3.6,4.0,-8.2),V(sx*3.75,4.1,-9.6),V(sx*3.35,4.0,-11)},{0.12,0.34,0.12},6) end
for i=0,4 do K.tube(m,{V(0,5.4-i*0.1,-3-i*2.1),V(0,7.2-i*0.45,-1.6-i*2.1),V(0,8-i*0.6,0.4-i*2.1)},{0.5,0.28,0.04},6) end
C.part(m,"Head",{Color=skinColor,Material=Enum.Material.SmoothPlastic},skin,60)
local j=K.new() K.loft(j,{ring(1,3.9,1.9,-3.1,16),ring(-5,4.2,1.7,-3.6,16),ring(-10,3.4,1.2,-3.4,16),ring(-14.5,1.9,0.8,-2.9,16),ring(-16,0.6,0.4,-2.7,16)},true,"se")
C.part(j,"Jaw",{Color=Color3.fromRGB(160,140,132),Material=Enum.Material.SmoothPlastic},skin,60)
local mo=K.new() K.loft(mo,{ring(0,4.2,2.2,-1.2,14),ring(-6,4.0,2.0,-1.1,14),ring(-12,2.8,1.4,-0.6,14)},true,"se")
C.part(mo,"Mouth",{Color=Color3.fromRGB(70,14,18),Material=Enum.Material.SmoothPlastic},nil,60)
local t=K.new() for _,sx in {-1,1} do for i=0,9 do local z=-4.8-i*1.12 local w=4.5-math.max(0,i-2)*0.32 local up=i%2==0 local base=V(sx*w*0.92,up and 0.6 or -2.7,z) local tip=base+V(-sx*0.15,(up and -1 or 1)*(2.3+(i%3)*0.6),-0.5) K.tube(t,{base,(base+tip)/2,tip},{0.34,0.24,0.03},6) end end
C.part(t,"Teeth",{Color=Color3.fromRGB(232,224,196),Material=Enum.Material.SmoothPlastic},nil,30)
local w=K.new() for _,sx in {-1,1} do local rows={{V(sx*4.4,1.5,-1.5),V(sx*4.4,2.4,-0.5),V(sx*4.4,3.3,0.5)},{V(sx*8.5,3.5,1.5),V(sx*9.4,5.9,3.5),V(sx*10.5,8.3,5.5)},{V(sx*10.8,4.5,4.8),V(sx*12.0,7.8,7.4),V(sx*13.2,11.2,10)}}
	K.loft(w,rows,false) for r=1,3 do for c=1,3 do rows[r][c]+=V(0,0,0.12) end end K.loft(w,{rows[3],rows[2],rows[1]},false,nil,true) end
C.part(w,"EarWeb",{Color=Color3.fromRGB(168,74,78),Material=Enum.Material.SmoothPlastic,Transparency=0.2},nil,60)
local b=K.new() K.loft(b,{ring(-3.8,4.0,4.2,0,16),ring(-1.8,4.6,4.9,0,16),ring(0,4.7,5.0,0,16),ring(2,4.3,4.6,0,16),ring(4,3.6,3.8,0,16)},true,"se")
K.tube(b,{V(0,4.3,-1.6),V(0,6.6,-0.4),V(0,8.2,1.8)},{0.5,0.3,0.04},6) K.tube(b,{V(0,4.2,1),V(0,6,2.2),V(0,7.2,4)},{0.4,0.25,0.04},6)
C.part(b,"Body",{Color=skinColor,Material=Enum.Material.SmoothPlastic},skin,60)
local g=K.new() for _,sx in {-1,1} do for _,z in {-1.7,0.8} do local a=math.rad(10) local p=V(sx*4.5*math.cos(a),4.9*math.sin(a),z) local n=V(sx,0.15,0).Unit K.lathe(g,CFrame.lookAlong(p,-n),{{0.66,-0.2},{0.6,0.12},{0.36,0.3},{0.05,0.36}},10,"se") end end
C.part(g,"Glow",{Color=Color3.fromRGB(96,225,205),Material=Enum.Material.Neon},nil,60)
local q=K.new() K.loft(q,{ring(-4,2.2,2.5,0,12),ring(2,1.3,1.8,0,12),ring(8,0.4,0.7,0,12)},true,"se") K.loft(q,{{V(-0.15,1.5,0),V(0.15,1.5,0),V(0.15,-1.5,0),V(-0.15,-1.5,0)},{V(-0.12,4.2,7),V(0.12,4.2,7),V(0.12,-4.2,7),V(-0.12,-4.2,7)},{V(-0.05,9.5,17),V(0.05,9.5,17),V(0.05,-6.5,15),V(-0.05,-6.5,15)}},true,"se")
C.part(q,"Tail",{Color=Color3.fromRGB(150,112,110),Material=Enum.Material.SmoothPlastic},skin,60)
local out,sum={},0 for n,d in C.meshes do table.insert(out,n.." "..d.tris) sum+=d.tris end
-- pose for a look: jaw open, body behind
local base=CFrame.new(0,300,0)
for _,n in {"Head","Teeth","Mouth","EarWeb"} do folder[n]:PivotTo(base) end folder.Jaw:PivotTo(base*CFrame.new(0,-1,0)*CFrame.Angles(math.rad(-10),0,0))
for i=1,13 do local k=1-(i/13)^1.6*0.62 local cf=base*CFrame.new(math.sin(i*0.55)*3.5,math.cos(i*0.4)*1.5-1.5,2+i*5.4*0.92)*CFrame.Angles(0,math.cos(i*0.55)*0.3,0) for _,n in {"Body","Glow"} do local c=folder[n]:Clone() c.Name=n..i local s=c.Size c.Size=V(s.X*k,s.Y*k,s.Z) c.PivotOffset=CFrame.new(folder[n].PivotOffset.Position*V(k,k,1)) c:PivotTo(cf) c.Parent=folder end if i==13 then folder.Tail:PivotTo(cf*CFrame.new(0,0,6)) end end
folder.Body:Destroy() folder.Glow:Destroy()
return table.concat(out,", ").." unique "..sum.." drawn "..(sum+12*(C.meshes.Body.tris+C.meshes.Glow.tris))
