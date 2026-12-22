-- lamps, wake, points, headlight lenses for the longer hull
local V=Vector3.new local C3=Color3.fromRGB local S=workspace.Submarine local ex=S.Exterior local v1=game.ServerStorage.Submarine_v1 local E=16.4
for _,d in ex:GetChildren() do if d.Name=="NavLight" or d.Name=="Beacon" or d.Name=="WorkLight" or d.Name=="PropBubbles" or d.Name=="HeadlightLens" then d:Destroy() end end
for _,n in v1.Exterior:GetChildren() do
	local dz=({NavLight=-10,Beacon=-10,PropBubbles=E,HeadlightLens=-E})[n.Name] if dz then local c=n:Clone() c.CFrame+=V(0,0,dz) c.Parent=ex end
	if n.Name=="WorkLight" then local z=n.Position.Z local c=n:Clone() c.CFrame+=V(0,0,z<-20 and -E or z>20 and E or z<0 and -13 or 6) c.Parent=ex end
end
local prop=ex:FindFirstChild("Propeller") local hub=ex:FindFirstChild("Prop") or prop and prop:FindFirstChild("Hub")
if not prop then prop=Instance.new("Model") prop.Name="Propeller" prop.Parent=ex end hub.Name="Hub" hub.Parent=prop hub.PivotOffset=CFrame.new(V(0,5,41.5+E)-hub.Position) prop.PrimaryPart=hub
ex.WorldPivot=CFrame.new(0,5,0)
local P=S.Points local function pt(n,p) local q=P:FindFirstChild(n) if not q then q=P.PostDriver:Clone() q.Name=n q.Parent=P end q.Position=p end
pt("PostDriver",V(0,3,-14.4-E)) pt("PostSonar",V(-4.1,3,-20.4)) pt("PostMechanic",V(5.0,3,6.3)) pt("PostDiver",V(-4.4,3,27.4)) pt("PostMiniSub",V(4.4,3,32.4)) pt("MiniSubHatch",V(4.4,8,23.9)) pt("Airlock",V(0,3.5,19+E))
pt("LeakPoint1",V(8.2,3,34.2)) pt("LeakPoint2",V(-8.2,2.6,-25.4)) pt("LeakPoint3",V(8.2,2.4,-29)) pt("LeakPoint4",V(8.2,2.6,3.2)) pt("LeakPoint5",V(8.2,4,16.3)) pt("LeakPoint6",V(-8.2,3.4,16.2)) pt("LeakPoint7",V(-8.2,4,24.7))
for i,r in {[1]="Airlock",[2]="Bridge",[3]="Bridge",[4]="Living",[5]="Engine",[6]="Engine",[7]="Airlock"} do P["LeakPoint"..i]:SetAttribute("Room",r) end
S.SpawnLocation.Position=V(-1.2,S.SpawnLocation.Position.Y,-8)
S.Outside.Bubbles.Position=V(0,0,-24-E) S.Outside.MarineSnow.Position=V(0,6,-34-E)
local cf,sz=ex:GetBoundingBox() return "ext box "..tostring(cf.Position).." "..tostring(sz).." spawn "..tostring(S.SpawnLocation.Size)
