-- backup, then clear the old cabin and build new collision boxes
local I=shared.Int local V=Vector3.new local S=workspace.Submarine local SS=game.ServerStorage
if not SS:FindFirstChild("Submarine_v1") then local b=S:Clone() b.Name="Submarine_v1" b.Parent=SS end
local v1=SS.Submarine_v1
local B={Z0=-36.33,Z1=36.33}
B.ribs={-35.95,-32.9,-27.9,-22.9,-17.9,-9.5,-5,-0.5,8.5,13,17.5,25.2,29.9,34.9}
-- transverse walls with doors: z, door x, rooms before and behind
B.walls={{-14,0,"Bridge","Living"},{4,3.8,"Living","Engine"},{22,-3.8,"Engine","Airlock"}}
B.rooms={{"Bridge",-36.33,-14},{"Living",-14,4},{"Engine",4,22},{"Airlock",22,36.33}}
B.ports={{1,-30.4},{-1,-30.4},{1,-25.4},{-1,-25.4},{1,-2.75},{1,27.55}}
B.door={cy=3.75,hx=1.9,hy=3.6,r=1.4}
B.lamps={{-30.4,"Bridge"},{-20.4,"Bridge"},{-11.6,"Living"},{-2.75,"Living"},{6.2,"Engine"},{19.8,"Engine"},{27.5,"Airlock"},{32.4,"Airlock"}}
B.hatch=V(4.4,9.9,23.6) -- ceiling hatch to the mini submarine
shared.B=B
for _,n in {"Interior","Exterior","Compartments"} do local d=S:FindFirstChild(n) if d then d:Destroy() end end
for _,n in {"DriverPost","SonarPost","MechanicPost","DiverPost","Common"} do for _,d in S[n]:GetChildren() do if d.Name~="DriverSeat" then d:Destroy() end end end
local H=S.Hull H:ClearAllChildren() local T=v1.Hull
local function box(src,name,c,s,rot) local p=T[src]:Clone() p.Name=name p.Size=s p.CFrame=CFrame.new(c)*(rot or CFrame.identity) p.Parent=H return p end
local W=I.W local x=7.3+W local z0,z1=-37.4,37.4 local L=z1-z0
for _,side in {1,-1} do
	local src=side==1 and "WallRight" or "WallLeft"
	local holes={} for _,p in B.ports do if p[1]==side then table.insert(holes,p[2]) end end table.sort(holes)
	local z=z0 local function piece(y0,y1,a,b) box(src,src,V(side*x,(y0+y1)/2,(a+b)/2),V(0.6,y1-y0,b-a)) end
	for _,h in holes do piece(-0.3,9.6,z,h-1) piece(-0.3,4.3,h-1,h+1) piece(6.3,9.6,h-1,h+1) z=h+1 end piece(-0.3,9.6,z,z1)
	for _,h in holes do box("PortGlass","PortGlass",V(side*(7.6+W),5.3,h),V(0.1,2,2)) end
	for _,up in {-1,1} do local c=box("Chamfer","Chamfer",V(0,0,0),V(2.8,0.8,L)) c.CFrame=CFrame.fromMatrix(V(side*(6.29+W),5+up*4.29,0),V(0.7071*side,-0.7071*up,0),V(0.7071*side,0.7071*up,0)) end
end
box("Ceiling","Ceiling",V(0,10.5,0),V(14.6,1,L))
-- the engine room floor is a clear grating with a bilge under it
box("Floor","Floor",V(0,-0.5,(z0+4)/2),V(16,1,4-z0)) box("Floor","Floor",V(0,-0.5,(22+z1)/2),V(16,1,z1-22))
local g=box("Floor","FloorGrate",V(0,-0.5,13),V(16,1,18)) g.Transparency=1
-- bow and stern
local o=16.4 local function fb(n,s) local t=T[n] local c=t.Position box(n,n,V(c.X+(c.X~=0 and math.sign(c.X)*W/2 or 0),c.Y,c.Z+s*o),V(t.Size.X+(c.X~=0 and W or t.Size.X>10 and 2*W or 0),t.Size.Y,t.Size.Z)) end
for _,n in {"FrontBottom","FrontTop","FrontLeft","FrontRight","FrontWindow"} do fb(n,-1) end for _,n in {"RearBottom","RearLeft","RearRight","RearTop"} do fb(n,1) end
-- transverse walls
for _,p in H:GetChildren() do if (p.Name:find("^Front") or p.Name:find("^Rear")) and p.Name~="FrontWindow" then local c,q=p.Position,p.Size local x0,x1=math.max(c.X-q.X/2,-8.9),math.min(c.X+q.X/2,8.9) local y0,y1=math.max(c.Y-q.Y/2,-0.4),math.min(c.Y+q.Y/2,10.2) p.Size=V(x1-x0,y1-y0,q.Z) p.Position=V((x0+x1)/2,(y0+y1)/2,c.Z) end end
for i,w in B.walls do local d=B.door local xl,xr=w[2]-d.hx,w[2]+d.hx local e=8.4 local top=d.cy+d.hy
	box("RearTop","BulkheadBox",V((-e+xl)/2,5,w[1]),V(xl+e,10,0.3)) box("RearTop","BulkheadBox",V((e+xr)/2,5,w[1]),V(e-xr,10,0.3)) box("RearTop","BulkheadBox",V(w[2],(top+10)/2,w[1]),V(2*d.hx,10-top,0.3)) end
-- room volumes: used by the client to hide far rooms, later by water and leaks
local C=Instance.new("Model") C.Name="Compartments" for i,r in B.rooms do local p=Instance.new("Part") p.Name=r[1] p.Size=V(16.6,10.2,r[3]-r[2]) p.Position=V(0,5,(r[2]+r[3])/2) p.Transparency=1 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Locked=true p:SetAttribute("Order",i) p.Parent=C end C.Parent=S
return "hull parts "..#H:GetChildren()
