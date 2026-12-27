-- Run in Studio (Edit): builds the five Twilight forest sets from MapKit.Plants into MapKit.Draft_Kaisar.
-- Row of LAYOUT: plant, x, z, turn in degrees, scale. Not part of the game code, Rojo does not sync it.
assert(game.PlaceId==103335868152603)
local C=Color3.fromRGB local kitRoot=game.ServerStorage.MapKit local KIT=kitRoot.Plants
assert(not workspace:FindFirstChild("Stand_Kaisar")) assert(not kitRoot:FindFirstChild("Draft_Kaisar"))
local g={GlowTree_A=C(30,200,190),GlowTree_B=C(35,85,255),GlowTree_C=C(30,200,90),GlowGrass_A=C(30,160,215),GlowGrass_B=C(50,200,120),Svetlyak_A=C(255,175,40),Svetlyak_B=C(255,175,40),Zhguchka=C(255,40,140)}
for n,c in g do KIT[n].Glow.Color=c end
local b={GlowTree_A=C(52,82,134),GlowTree_B=C(58,70,146),GlowTree_C=C(86,64,140),GlowGrass_A=C(46,94,130),GlowGrass_B=C(48,98,118),Svetlyak_A=C(78,78,132),Svetlyak_B=C(78,78,132),Zhguchka=C(114,50,126)}
for n,c in b do KIT[n].Body.Color=c end
local ORIGIN=Vector3.new(3000,0,0)
local OUT=Instance.new("Model") OUT.Name="Stand_Kaisar" OUT.Parent=workspace
local OFFSET={Set_Grove_A=Vector3.new(-200,0,0),Set_Grove_B=Vector3.new(-80,0,0),Set_Grove_C=Vector3.new(50,0,0),Set_Svetlyak=Vector3.new(150,0,0),Set_Zhguchka=Vector3.new(210,0,0)}
local LAYOUT={
Set_Grove_A={{"GlowTree_C",0,0,20,1},{"GlowTree_B",-22,-23,40,.75},{"GlowTree_B",22,-22,160,.8},{"GlowTree_B",22,23,265,.75},{"GlowTree_A",0,-32,0,1.1},{"GlowTree_A",-32,0,80,.9},{"GlowTree_A",32,1,200,1.2},{"GlowTree_A",2,32,130,.95},{"GlowTree_A",-23,24,300,1.15},{"GlowGrass_A",-14,-14,15,1.1},{"GlowGrass_A",14,15,100,.9},{"GlowGrass_A",34,-9,210,1.2},{"GlowGrass_B",13,-16,50,1},{"GlowGrass_B",-33,-13,140,1.15},{"GlowGrass_B",12,27,250,.9},{"GlowGrass_A",-12,-34,280,.8},{"GlowGrass_B",33,14,330,1.1}},
Set_Grove_B={{"GlowTree_B",-18,-18,70,.95},{"GlowTree_B",20,19,250,.85},{"GlowTree_A",27,-25,30,1.2},{"GlowTree_A",-27,27,170,.9},{"GlowTree_A",5,-32,290,.8},{"GlowGrass_A",-10,-11,0,1},{"GlowGrass_B",30,-14,90,1.1},{"GlowGrass_B",13,28,200,.9},{"GlowGrass_A",-32,20,130,1.2},{"GlowGrass_B",-32,-30,310,1.15}},
Set_Grove_C={{"GlowTree_B",-44,0,10,.75},{"GlowTree_A",-25,-7,60,1.2},{"GlowTree_A",-9,5,190,.9},{"GlowTree_B",10,-1,100,.76},{"GlowTree_A",29,6,330,1.1},{"GlowTree_A",41,-7,240,.85},{"GlowTree_A",53,6,20,1},{"GlowGrass_A",-53,8,45,1.1},{"GlowGrass_B",-33,8,120,1},{"GlowGrass_A",-16,-9,220,.9},{"GlowGrass_B",2,9,300,1.1},{"GlowGrass_A",20,-10,80,1.2},{"GlowGrass_B",53,-8,10,.9}},
Set_Svetlyak={{"Svetlyak_A",0,1,0,1.2},{"Svetlyak_B",-6,-4,40,1.1},{"Svetlyak_A",6,-5,100,1},{"Svetlyak_B",5,6,200,1.25},{"Svetlyak_A",-6,6,280,.9},{"Svetlyak_B",0,-10,320,1},{"GlowGrass_B",-9,1,20,1},{"GlowGrass_B",9,1,160,.9},{"GlowGrass_A",-9,-10,70,1},{"GlowGrass_A",10,-10,210,.85},{"GlowGrass_B",0,9,260,1},{"GlowGrass_A",11,10,330,.9}},
Set_Zhguchka={{"Zhguchka",-10.6,-10,0,1.1},{"Zhguchka",7.6,-10,90,1},{"Zhguchka",-8.4,-1,200,1},{"Zhguchka",10.2,-1,140,1.15},{"Zhguchka",-6.8,9.5,300,.9},{"Zhguchka",11.4,9.5,40,1.1},{"Zhguchka",-15.5,4,60,.9},{"Zhguchka",-16,-4.5,250,.85},{"Zhguchka",15.5,-8,310,.9},{"Zhguchka",-14,11,110,.75},{"Zhguchka",16.5,3.5,180,.8},{"Zhguchka",-17,-11.5,20,.75},{"Zhguchka",17,11.5,230,.8}}}
local rep={}
for name,rows in LAYOUT do local at=ORIGIN+OFFSET[name] local set=Instance.new("Model") set.Name=name
 for _,r in rows do local p=KIT[r[1]]:Clone() p:ScaleTo(r[5]) p:PivotTo(CFrame.new(at+Vector3.new(r[2],0,r[3]))*CFrame.Angles(0,math.rad(r[4]),0)) p.Parent=set end
 set.WorldPivot=CFrame.new(at) set.Parent=OUT
 local lo,hi,n,bad=Vector3.one*1e9,Vector3.one*-1e9,0,0
 for _,p in set:GetDescendants() do if p:IsA("BasePart") then n+=1 if not p.Anchored or p.CanCollide or p.CanTouch or p.CastShadow then bad+=1 end local s,c=p.Size/2,p.CFrame local e=Vector3.new(math.abs(c.RightVector.X)*s.X+math.abs(c.LookVector.X)*s.Z,s.Y,math.abs(c.RightVector.Z)*s.X+math.abs(c.LookVector.Z)*s.Z) lo=lo:Min(p.Position-e-at) hi=hi:Max(p.Position+e-at) end end
 table.insert(rep,("%s parts %d bad %d x %.1f..%.1f z %.1f..%.1f y %.2f..%.1f pivot %s"):format(name,n,bad,lo.X,hi.X,lo.Z,hi.Z,lo.Y,hi.Y,tostring(set:GetPivot().Position-at))) end
local mn,mx,mnz=1e9,0,0
for z=-14,14,.5 do local l,r=-20,20 for _,q in LAYOUT.Set_Zhguchka do local R=4.1*q[5] local d=z-q[3] if math.abs(d)<R then local w=math.sqrt(R*R-d*d) if q[2]<1 then l=math.max(l,q[2]+w) else r=math.min(r,q[2]-w) end end end if r-l<mn then mn=r-l mnz=z end mx=math.max(mx,r-l) end
table.insert(rep,("passage min %.1f at z %.1f, max %.1f"):format(mn,mnz,mx))
local D=Instance.new("Folder") D.Name="Draft_Kaisar" D.Parent=kitRoot
for _,s in OUT:GetChildren() do s:PivotTo(CFrame.new()) s.Parent=D end
assert(#OUT:GetChildren()==0) OUT:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Draft_Kaisar: five forest sets")
for _,c in workspace:GetChildren() do table.insert(rep,"WS "..c.Name) end
return table.concat(rep,"\n")
