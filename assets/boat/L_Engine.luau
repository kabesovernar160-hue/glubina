local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C=I.C local C3=Color3.fromRGB local F=CFrame.lookAlong local S=workspace.Submarine local out={} local W=I.W local D=I.D local Y=I.y K.T=nil
local function bx(M,col,x,y,z,sx,sy,sz,b,r) M.col=col K.box(M,CFrame.new(x,y,z)*(r or CFrame.identity),V(sx,sy,sz),b) end
I.room="Engine" local P=S.MechanicPost local m=I.new() local Z=1 local L=V(-1,0,0)
K.T=CFrame.new(W,0,5.3)
local function hr(x,o,cy,hy,hz) local r={} for _,p in I.rrect(Z,cy,hz-o,hy-o,0.25,4) do table.insert(r,V(x,p.Y,p.X)) end return r end
m.col=C.steelD K.loft(m,{hr(6.82,0,4.75,1.95,2.1),hr(6.5,0,4.75,1.95,2.1),hr(6.42,0.08,4.75,1.95,2.1)},true,"se")
m.col=C.brass local fr={} for _,p in I.rrect(Z,4.75,1.98,1.83,0.2,4) do table.insert(fr,V(6.41,p.Y,p.X)) end table.insert(fr,fr[1]) K.tube(m,fr,0.045,6,true)
local names={{"engine",C.brass},{"lights",C3(200,130,50)},{"son",C3(60,130,84)},{"oxy",C3(70,120,150)}}
for k=1,4 do local z=Z-1.5+(k-1)*1.0
	-- slot with a scale, the lever itself is a separate part
	m.col=C.black K.box(m,CFrame.new(6.41,4.55,z),V(0.06,1.5,0.22),0.02) m.col=C.brass for q=0,4 do K.box(m,CFrame.new(6.4,3.95+q*0.3,z+0.24),V(0.04,0.03,q%2==0 and 0.18 or 0.1)) end
	K.bolt(m,V(6.4,5.42,z),L,0.05) K.bolt(m,V(6.4,3.7,z),L,0.05)
	I.pic(P,"SignPower"..k,F(V(6.39,3.3,z),L),0.92,0.19,I.R[names[k][1]])
	I.dial(m,P,"DialPower"..k,V(6.42,6.05,z),L,0.33,I.R[({"charge","temp","charge","o2"})[k]])
	local lm=I.new() lm.col=C.chrome K.tube(lm,{V(6.45,4.55,z),V(5.85,4.55+0.12,z)},{0.06,0.05},8) lm.col=names[k][2] K.lathe(lm,F(V(5.85,4.67,z),V(0,0,1)),{{0,-0.32},{0.1,-0.3},{0.12,0},{0.1,0.3},{0,0.32}},12) I.part(lm,"PowerLever"..k,Enum.Material.Metal)
end
-- cables from the board up to the ceiling
for k=0,3 do m.col=({C.black,C.red,C.black,C.orange})[k+1] local z=Z-0.6+k*0.4 K.tube(m,{V(6.6,6.6,z),V(6.55,7.2,z),V(5.9,8.3,z+0.1),V(5.0,9.0,z+0.1)},0.07,6) end
-- shelf bench under the board
m.col=C.tealD K.box(m,CFrame.new(5.75,1.45,Z),V(2.0,0.16,4.1),0.04) m.col=C.steelD for _,z in {-0.8,2.8} do K.box(m,CFrame.new(5.2,0.7,z),V(0.16,1.4,0.16)) end m.col=C.brass K.tube(m,{V(4.76,1.45,-1.05),V(4.76,1.45,3.05)},0.05,6)
-- vise and tools
m.col=C.red K.box(m,CFrame.new(5.2,1.7,2.4),V(0.55,0.34,0.4),0.08) K.box(m,CFrame.new(4.95,2.0,2.4),V(0.16,0.4,0.6),0.04) K.box(m,CFrame.new(5.35,2.0,2.4),V(0.16,0.4,0.6),0.04) m.col=C.chrome K.tube(m,{V(4.6,1.8,2.4),V(5.2,1.8,2.4)},0.045,8) K.tube(m,{V(4.62,1.8,2.15),V(4.62,1.8,2.65)},0.03,6)
for k=0,2 do K.box(m,CFrame.new(5.6,1.56,0.2-k*0.35)*CFrame.Angles(0,0.3*k-0.2,0),V(0.9,0.05,0.1),0.02) K.torus(m,CFrame.new(V(5.6,1.56,0.2-k*0.35)+V(math.cos(0.3*k-0.2)*-0.5,0,math.sin(0.3*k-0.2)*0.5))*CFrame.Angles(math.pi/2,0,0),0.09,0.035,10,5) end
K.T=CFrame.new(W,0,0)
for b,z in {9.75,11.85,14.2} do
	local function br(y,o) local r={} for _,p in I.rrect(5.85,z,0.95-o,0.95-o,0.22,3) do table.insert(r,V(p.X,y,p.Y)) end return r end
	m.col=C.green K.loft(m,{br(0.35,0),br(5.75,0),br(5.9,0.12)},true,"se") m.col=C.black K.loft(m,{br(0,0.1),br(0.36,0.1)},true,"se")
	m.col=C.brass for _,y in {0.9,5.2} do K.box(m,CFrame.new(4.89,y,z),V(0.06,0.08,1.7),0.02) end
	-- charge window
	m.col=C.brass K.box(m,CFrame.new(4.88,3.0,z),V(0.1,2.5,0.66),0.04) m.col=C.black K.box(m,CFrame.new(4.85,3.0,z),V(0.1,2.3,0.48),0.02)
	for q=0,4 do I.neon(P,"ChargeBar"..b.."_"..(q+1),Enum.PartType.Block,CFrame.new(4.79,2.08+q*0.46,z),V(0.06,0.36,0.38),q<1 and C3(150,60,30) or q<2 and C3(170,110,40) or C3(48,120,76)) end
	m.col=C.steelD for q=0,4 do K.box(m,CFrame.new(4.9,1.05+q*0.13,z)*CFrame.Angles(0,0,0.4),V(0.1,0.03,1.3)) end
	m.col=C.brass K.tube(m,{V(4.88,4.75,z-0.3),V(4.7,4.75,z-0.3),V(4.7,4.75,z+0.3),V(4.88,4.75,z+0.3)},0.045,6)
	I.pic(P,"SignBattery"..b,F(V(4.88,5.45,z),L),1.5,0.305,I.R["b"..b])
	-- terminals and cables
	for _,s in {-0.4,0.4} do m.col=C.brass K.lathe(m,CFrame.new(5.6,5.85,z+s)*CFrame.Angles(-math.pi/2,0,0),{{0.16,0},{0.16,0.15},{0.09,0.2},{0.09,0.4},{0,0.4}},10) m.col=s<0 and C.red or C.black K.tube(m,{V(5.6,6.2,z+s),V(5.55,6.8,z+s),V(5.2,7.6,z+s*1.4),V(4.85,8.2,z+s*1.6)},0.085,8) end
	I.col(P,"BatteryBox"..b,CFrame.new(5.85,2.95,z),V(2,5.9,1.9))
end
K.T=CFrame.new(W,0,4.4)
m.col=C.red K.lathe(m,CFrame.new(6.35,3.0,12.2)*CFrame.Angles(-math.pi/2,0,0),{{0,0},{0.28,0.02},{0.32,0.1},{0.32,1.3},{0.24,1.5},{0.09,1.58},{0.09,1.72},{0,1.72}},16) m.col=C.black K.tube(m,{V(6.35,4.7,12.2),V(6.0,4.75,12.2),V(5.9,4.4,12.2),V(6.0,3.5,12.25)},0.05,6) m.col=C.brass K.torus(m,CFrame.new(6.35,3.9,12.2)*CFrame.Angles(math.pi/2,0,0),0.33,0.03,16,4)
K.T=CFrame.new(W,0,5.3)
I.col(P,"BenchBox",CFrame.new(5.75,0.77,1),V(2,1.54,4.1)) I.col(P,"BoardBox",CFrame.new(6.6,4.75,1),V(0.4,3.9,4.2)) I.pic(P,"SignMechanic",F(V(6.36,7.02,1),V(-1,0,0)),2.2,0.45,I.R.mech)
K.T=nil out[1]=I.part(m,"MechanicMetal",Enum.Material.Metal)

------------------------------------------------ main engine in the middle, z 9.6..17
local E=I.post("MainEngine") for _,c in E:GetChildren() do c:Destroy() end
m=I.new() bx(m,C.steelD,0,0.3,13.3,3.9,0.6,8.0,0.08) for _,s in {-1,1} do bx(m,C.steel,s*1.85,0.68,13.3,0.5,0.16,7.9,0.03) for q=0,6 do K.bolt(m,V(s*1.85,0.76,9.8+q*1.17),V(0,1,0),0.1) end end
local eg=C3(64,86,72) local egD=C3(46,62,54)
local function hexa(w0,w1,y0,y1,z0,z1) return {V(-w0,y0,z0),V(w0,y0,z0),V(w1,y1,z0),V(-w1,y1,z0)},{V(-w0,y0,z1),V(w0,y0,z1),V(w1,y1,z1),V(-w1,y1,z1)} end
m.col=eg do local a,b=hexa(1.55,1.7,0.7,1.5,9.7,16.9) K.loft(m,{a,b},true,"se") a,b=hexa(1.7,1.15,1.5,2.7,9.7,16.9) K.loft(m,{a,b},true,"se") a,b=hexa(1.0,1.0,2.7,3.6,9.9,16.7) K.loft(m,{a,b},true,"se") end
bx(m,egD,0,2.7,13.3,2.3,0.14,7.1,0.03)
-- six cylinders with heads, inspection doors, pushrods
for k=0,5 do local z=10.45+k*1.14
	m.col=egD K.lathe(m,CFrame.new(0,3.5,z)*Y,{{0.56,0},{0.56,0.5},{0.62,0.54},{0.62,0.66},{0.5,0.7},{0.5,0.95},{0.3,1.0},{0,1.0}},16) for q=0,2 do m.col=eg K.lathe(m,CFrame.new(0,3.6+q*0.14,z)*Y,{{0.55,0},{0.66,0.02},{0.66,0.06},{0.55,0.08}},16) end
	for q=0,5 do local a=q/6*2*math.pi m.col=C.brass K.bolt(m,V(math.cos(a)*0.52,4.18,z+math.sin(a)*0.52),V(0,1,0),0.065) end
	for _,s in {-1,1} do local n=V(s*0.91,0.42,0).Unit local c=V(s*1.44,2.08,z) local cf=F(c,-n) m.col=C.steelD K.lathe(m,cf,{{0.42,-0.03},{0.42,0.08},{0.34,0.12},{0,0.12}},14) for q=0,5 do local a=q/6*2*math.pi K.bolt(m,cf*V(math.cos(a)*0.36,math.sin(a)*0.36,0.1),n,0.045) end end
	-- exhaust branch to starboard, intake to port, thin fuel lines
	m.col=C3(92,56,40) K.tube(m,{V(0.45,4.05,z),V(0.95,4.1,z),V(1.25,3.75,z)},0.17,8) I.flange(m,CFrame.new(0.72,4.08,z)*CFrame.Angles(0,math.pi/2,0),0.17)
	m.col=C.steel K.tube(m,{V(-0.45,4.0,z),V(-0.9,4.0,z),V(-1.15,3.65,z)},0.13,8) m.col=C.brass K.tube(m,{V(-0.2,4.45,z+0.1),V(-0.55,4.65,z+0.25),V(-0.95,4.3,z+0.3),V(-1.05,3.2,z+0.3)},0.035,5)
end
m.col=C3(92,56,40) K.tube(m,{V(1.32,3.62,9.9),V(1.32,3.62,16.6),V(1.32,3.9,17.3),V(1.32,5,17.7),V(1.32,7.5,17.7),V(1.5,9.9,17.7)},0.34,12) for _,z in {11.6,13.9,16.2} do I.flange(m,CFrame.new(1.32,3.62,z),0.34) end I.flange(m,CFrame.new(1.32,6.2,17.7)*Y,0.34) m.col=C.canvas for q=0,5 do K.torus(m,CFrame.new(1.32,6.6+q*0.22,17.7)*CFrame.Angles(math.pi/2,0,0),0.37,0.1,12,5) end
m.col=C.steel K.tube(m,{V(-1.2,3.5,9.9),V(-1.2,3.5,16.7)},0.24,10) m.col=C.brass K.tube(m,{V(-1.08,3.15,10),V(-1.08,3.15,16.7)},0.06,6) for q=0,2 do I.valve(m,V(-1.65,3.5,11.3+q*2.1),L,0.2) m.col=C.brass K.tube(m,{V(-1.2,3.5,11.3+q*2.1),V(-1.65,3.5,11.3+q*2.1)},0.06,6) end
-- hand rails, gauge board at the front, name plate
for _,s in {-1,1} do m.col=C.brass K.tube(m,{V(s*1.95,0.7,9.7),V(s*1.95,2.7,9.7),V(s*1.95,2.7,16.9),V(s*1.95,0.7,16.9)},0.05,6) end
bx(m,C.steelD,1.0,5.1,9.35,1.9,1.1,0.16,0.05) m.col=C.steelD K.tube(m,{V(0.4,3.4,9.75),V(0.4,4.6,9.4)},0.07,6) K.tube(m,{V(1.6,2.2,9.75),V(1.6,4.6,9.4)},0.07,6) for q,n in {"atm","temp"} do I.dial(m,E,"DialEngine"..q,V(-0.34+q*0.9,5.15,9.24),V(0,0,-1),0.36,I.R[n]) end
bx(m,C.brass,-1.0,3.05,9.86,1.3,0.55,0.05,0.02) I.text(E,"EnginePlate",F(V(-1.0,3.05,9.82),V(0,0,-1)),1.2,0.48,"ДИЗЕЛЬ 6-Д\nОТРАДА, 1986",C3(40,28,18))
-- flywheel guard, generator, coupling, shaft through the bilge
m.col=C.orange local gd={} for i=0,12 do local a=math.pi*i/12 table.insert(gd,V(math.cos(a)*1.85,1.9+math.sin(a)*1.85,8.95)) end table.insert(gd,1,V(1.85,0.1,8.95)) table.insert(gd,V(-1.85,0.1,8.95)) K.tube(m,gd,0.07,6) local g2={} for i,p in gd do g2[i]=p+V(0,0,-0.7) end K.tube(m,g2,0.07,6) for i=2,14,3 do K.tube(m,{gd[i],g2[i]},0.05,5) end
m.col=C.steel K.lathe(m,CFrame.new(0,1.9,0),{{0.3,8.4},{0.3,9.8}},12,"s")
m.col=eg K.lathe(m,CFrame.new(0,1.9,0),{{0.5,17.0},{0.5,17.3},{1.35,17.35},{1.45,17.45},{1.45,19.2},{1.3,19.35},{0.6,19.4},{0.55,19.75},{0,19.8}},24) for q=0,5 do m.col=egD K.lathe(m,CFrame.new(0,1.9,17.65+q*0.27),{{1.44,-0.05},{1.56,-0.04},{1.56,0.04},{1.44,0.05}},24) end bx(m,C.steelD,0,0.3,18.3,2.6,0.6,2.2,0.06) bx(m,C.steelD,0,3.5,18.3,0.9,0.6,1.1,0.06) m.col=C.black for q=-1,1 do K.tube(m,{V(q*0.25,3.7,18.3),V(q*0.3,5.5,18.5),V(q*0.5,8.4,19.2),V(q*0.6,9.8,19.4)},0.07,6) end
m.col=C.steel K.tube(m,{V(0,-0.75,16),V(0,-0.75,22)},0.28,10) for _,z in {17,19.2,21} do I.flange(m,CFrame.new(0,-0.75,z),0.28,C.brass) end
out[2]=I.part(m,"EngineBlock",Enum.Material.Metal)
-- moving parts: the client turns the flywheel and rocks the levers (tags EngineFlywheel, EngineRocker)
local CS=game:GetService("CollectionService")
m=I.new() local fw=CFrame.new(0,1.9,8.62) m.col=C.red K.lathe(m,fw,{{1.25,-0.2},{1.6,-0.22},{1.66,-0.16},{1.66,0.16},{1.6,0.22},{1.25,0.2}},36,nil,false,true) m.col=C.steelD K.lathe(m,fw,{{0,-0.3},{0.36,-0.3},{0.42,-0.2},{0.42,0.2},{0,0.2}},16) for q=0,4 do local a=q/5*2*math.pi m.col=C.red K.box(m,fw*CFrame.Angles(0,0,a)*CFrame.new(0.82,0,0),V(1.0,0.26,0.16),0.05) end m.col=C.creamD K.box(m,fw*CFrame.Angles(0,0,0.6)*CFrame.new(1.45,0,-0.22),V(0.3,0.3,0.04))
out[3]=I.part(m,"Flywheel",Enum.Material.Metal) local fp=I.folder("Engine").Flywheel fp.PivotOffset=CFrame.new(fw.Position-fp.Position) fp:AddTag("EngineFlywheel")
m=I.new() local rz=10.45 m.col=C.steelD K.box(m,CFrame.new(0,4.62,rz-0.16),V(0.16,0.34,0.12),0.03) m.col=C.chrome K.box(m,CFrame.new(0,4.78,rz),V(1.05,0.16,0.2),0.05) m.col=C.brass K.tube(m,{V(0,4.78,rz-0.24),V(0,4.78,rz+0.24)},0.09,8) m.col=C.chrome K.tube(m,{V(-0.42,4.75,rz),V(-0.42,4.35,rz)},0.05,6) K.tube(m,{V(0.42,4.75,rz),V(0.42,4.45,rz)},0.07,6)
out[4]=I.part(m,"EngineRocker1",Enum.Material.Metal) local r1=I.folder("Engine").EngineRocker1 r1.PivotOffset=CFrame.new(V(0,4.78,rz)-r1.Position) r1:AddTag("EngineRocker") r1:SetAttribute("Phase",0)
I.col(E,"EngineBox",CFrame.new(0,2.2,13.9),V(3.9,4.4,11.2))
------------------------------------------------ port side: boiler, condenser, pumps, manifold
local Q=I.post("EnginePort") for _,c in Q:GetChildren() do c:Destroy() end m=I.new() local R=V(1,0,0)
m.col=C3(96,48,38) K.lathe(m,CFrame.new(-6.5,0,6.3)*Y,{{1.35,0},{1.35,0.25},{1.22,0.35},{1.22,5.4},{1.0,5.95},{0.5,6.2},{0.45,6.4}},22) m.col=C.brass for _,y in {0.9,2.6,4.3,5.3} do K.torus(m,CFrame.new(-6.5,y,6.3)*CFrame.Angles(math.pi/2,0,0),1.23,0.07,22,5) end m.col=C.steelD K.tube(m,{V(-6.5,6.3,6.3),V(-6.5,8.0,6.3),V(-6.2,8.8,6.3),V(-5.4,9.9,6.3)},0.42,10) I.flange(m,CFrame.new(-6.5,7.0,6.3)*Y,0.42)
bx(m,C.steelD,-5.3,1.75,6.3,0.4,1.3,1.4,0.08) bx(m,C.black,-5.12,1.75,6.3,0.14,1.0,1.1,0.05) I.neon(Q,"FireDoor",Enum.PartType.Block,CFrame.new(-5.06,1.85,6.3),V(0.06,0.5,0.8),C3(196,74,22)) m.col=C.black for q=0,3 do K.box(m,CFrame.new(-5.02,1.85,5.98+q*0.21),V(0.07,0.6,0.07)) end bx(m,C.brass,-4.98,1.4,6.75,0.1,0.12,0.4,0.03)
local fl=I.neon(Q,"FireLight",Enum.PartType.Ball,CFrame.new(-4.6,1.7,6.3),V(0.1,0.1,0.1),C.orange) fl.Transparency=1 local pl=Instance.new("PointLight") pl.Color=C3(255,112,48) pl.Range=10 pl.Brightness=1.5 pl.Parent=fl
I.dial(m,Q,"DialBoiler",V(-5.22,3.9,6.3),R,0.42,I.R.atm) m.col=C.brass K.tube(m,{V(-5.4,3.2,7.0),V(-5.25,3.2,7.0),V(-5.25,4.9,7.0),V(-5.4,4.9,7.0)},0.05,6)
-- condenser on saddles
m.col=C.creamD K.lathe(m,CFrame.new(-6.75,2.3,0),{{0,9.0},{0.7,9.05},{1.0,9.3},{1.05,9.5},{1.05,14.6},{1.0,14.8},{0.7,15.05},{0,15.1}},22) for _,z in {9.6,14.5} do I.flange(m,CFrame.new(-6.75,2.3,z),1.05) for q=0,9 do local a=q/10*2*math.pi K.bolt(m,V(-6.75+math.cos(a)*1.1,2.3+math.sin(a)*1.1,z-0.13),V(0,0,-1),0.05) end end m.col=C.brass K.torus(m,CFrame.new(-6.75,2.3,11.2),1.06,0.06,22,5) K.torus(m,CFrame.new(-6.75,2.3,12.9),1.06,0.06,22,5) for _,z in {10.3,13.8} do bx(m,C.steelD,-6.75,0.65,z,1.7,1.3,0.4,0.06) end
-- manifold with six valves
for k,y in {4.4,5.3} do m.col=k==1 and C.green or C.red K.tube(m,{V(-8.3,y,k==1 and 8.3 or 8.8),V(-7.75,y,k==1 and 8.45 or 8.8),V(-7.6,y,8.8+k*0.1),V(-7.6,y,15.4),V(-7.75,y,15.75),V(-8.3,y,15.9)},0.2,10) for q=0,2 do local z=9.9+q*2.1+(k-1)*0.7 I.flange(m,CFrame.new(-7.6,y,z+0.45),0.2) m.col=C.brass K.tube(m,{V(-7.6,y,z),V(-7.0,y,z)},0.08,8) I.valve(m,V(-6.95,y,z),R,0.34,q==1 and C.brassD or C.red) end end
m.col=C.green K.tube(m,{V(-6.75,3.3,10.6),V(-6.75,3.9,10.6),V(-7.2,4.35,10.6),V(-7.6,4.4,10.6)},0.18,8) m.col=C.red K.tube(m,{V(-6.75,3.3,13.6),V(-6.75,4.6,13.6),V(-7.2,5.25,13.6),V(-7.6,5.3,13.6)},0.18,8) m.col=C.creamD K.tube(m,{V(-7.6,5.3,8.8),V(-7.6,5.3,8.2),V(-7.3,5.2,7.6),V(-6.9,5.0,7.3)},0.16,8)
I.dial(m,Q,"DialManifold1",V(-7.35,6.35,11),R,0.36,I.R.atm) I.dial(m,Q,"DialManifold2",V(-7.35,6.35,12.2),R,0.36,I.R.temp)
-- bilge pump
bx(m,C.steelD,-6.5,0.2,18.4,2.6,0.4,3.6,0.05) m.col=C.orange K.lathe(m,CFrame.new(-6.6,1.35,0),{{0,16.9},{0.65,16.95},{0.75,17.1},{0.75,18.5},{0.65,18.65},{0.3,18.7}},18) for q=0,8 do local a=q/9*2*math.pi K.box(m,CFrame.new(-6.6,1.35,17.8)*CFrame.Angles(0,0,a)*CFrame.new(0.78,0,0),V(0.14,0.08,1.2)) end m.col=C.steel K.lathe(m,CFrame.new(-6.6,1.35,0),{{0.2,18.6},{0.2,19.0},{0.9,19.05},{0.98,19.2},{0.98,19.6},{0.85,19.75},{0,19.8}},20) m.col=C.creamD K.tube(m,{V(-6.0,1.9,19.4),V(-5.9,3.2,19.4),V(-6.2,3.9,19.4),V(-7.4,4.4,19.4),V(-7.6,6.2,19.4),V(-7.2,7.9,19.4)},0.24,10) I.flange(m,CFrame.new(-5.95,2.6,19.4)*Y,0.24) m.col=C.creamD K.tube(m,{V(-6.6,1.35,19.8),V(-6.6,1.35,20.4),V(-6.4,0.9,20.8),V(-6.0,-0.6,20.8)},0.26,10) I.valve(m,V(-5.75,3.6,19.4),R,0.3) bx(m,C.steelD,-6.6,2.3,17.7,0.6,0.4,0.6,0.05) I.neon(Q,"PumpLamp",Enum.PartType.Ball,CFrame.new(-6.28,2.35,17.7),V(0.16,0.16,0.16),C3(60,150,90))
bx(m,C.steelD,-7.8,3.3,17.4,0.3,1.4,1.2,0.05) I.text(Q,"SignPump",F(V(-7.62,4.3,17.4),R),1.5,0.36,"ПОМПА") bx(m,C.brass,-7.62,3.3,17.4,0.06,0.9,0.7,0.02) I.knob(m,V(-7.58,3.3,17.4),R,0.16,C.red)
I.col(Q,"BoilerBox",CFrame.new(-6.5,3.1,6.3),V(2.5,6.2,2.5)) I.col(Q,"CondenserBox",CFrame.new(-6.9,1.75,12.05),V(2.2,3.5,6.2)) I.col(Q,"PumpBox",CFrame.new(-6.5,1.2,18.4),V(2.4,2.4,3.6))
------------------------------------------------ starboard aft: oil drums and spare parts rack
for k,q in {{7.0,17.5,0},{7.0,19.15,0}} do local cf=CFrame.new(q[1],0,q[2]) m.col=k==1 and C3(58,78,96) or C.orange K.lathe(m,cf*Y,{{0,0.05},{0.72,0.05},{0.78,0.1},{0.75,0.2},{0.75,0.95},{0.8,1.0},{0.75,1.05},{0.75,1.75},{0.8,1.8},{0.75,1.85},{0.75,2.55},{0.78,2.6},{0.72,2.62},{0,2.56}},20) m.col=C.brass K.lathe(m,cf*CFrame.new(0.35,2.56,0.2)*Y,{{0.12,0},{0.12,0.1},{0,0.1}},8) end
m.col=C.steelD for _,z in {20.15,21.55} do for _,x in {6.4,7.9} do K.box(m,CFrame.new(x,3.2,z),V(0.12,6.4,0.12)) end end for y=0.6,6,1.35 do bx(m,C.steel,7.15,y,20.85,1.65,0.08,1.55,0.02) end for k=0,7 do local y=0.64+math.floor(k/2)*1.35 bx(m,({C.red,C.green,C.woodD,C.orange,C.teal,C.canvas,C.creamD,C.steelD})[k+1],7.0+(k%3)*0.12,y+0.35,20.45+(k%2)*0.75,1.0,0.66,0.6,0.05,CFrame.Angles(0,(k%3-1)*0.12,0)) end
I.col(Q,"DrumBox",CFrame.new(7.0,1.35,18.3),V(1.6,2.7,3.2)) I.col(Q,"RackBox",CFrame.new(7.15,3.2,20.85),V(1.7,6.4,1.6))
-- wrench board on the forward wall (port of the door)
bx(m,C.tealD,-3.9,5.4,4.33,2.4,1.9,0.1,0.03) for k=0,4 do local x=-4.75+k*0.42 local l=0.55+k*0.16 bx(m,C.chrome,x,5.5,4.44,0.12,l,0.06,0.02) m.col=C.chrome K.torus(m,CFrame.new(x,5.5+l/2+0.08,4.44),0.12,0.045,10,5) K.torus(m,CFrame.new(x,5.5-l/2-0.06,4.44),0.09,0.04,10,5) end
out[5]=I.part(m,"EnginePortMetal",Enum.Material.Metal)
------------------------------------------------ grating, bilge with pipes and black water
m=I.new() local x1=6.25 for i=0,22 do local x=-x1+i*(2*x1/22) if math.abs(x)>1.9 then bx(m,C.steelD,x,-0.05,13,0.1,0.1,17.5) else bx(m,C.steelD,x,-0.05,6.6,0.1,0.1,4.7) bx(m,C.steelD,x,-0.05,20.7,0.1,0.1,2.0) end end for i=0,17 do bx(m,C.steel,0,-0.07,4.5+i*1.0,2*x1,0.1,0.08) end
bx(m,C.orange,-2.9,0.02,13,0.12,0.05,17.4) bx(m,C.orange,3.4,0.02,13,0.12,0.05,17.4)
local bl={} for _,z in {4.05,21.95} do table.insert(bl,{V(-6.4,0,z),V(-5.6,-1.0,z),V(-3.6,-2.0,z),V(0,-2.4,z),V(3.6,-2.0,z),V(5.6,-1.0,z),V(6.4,0,z)}) end m.col=C3(52,34,28) I.patch(m,bl,V(0,3,13)) for _,z in {4.05,21.95} do local r=z<10 and bl[1] or bl[2] I.patch(m,{r,{V(-6.4,0,z),V(-4,0,z),V(-2,0,z),V(0,0,z),V(2,0,z),V(4,0,z),V(6.4,0,z)}},V(0,-1,13)) end
for _,q in {{-3.4,-0.75,0.22,C.green},{-2.6,-0.7,0.14,C.red},{2.7,-0.8,0.26,C.creamD},{3.5,-0.7,0.12,C.brass}} do m.col=q[4] K.tube(m,{V(q[1],q[2],4.1),V(q[1],q[2],21.9)},q[3],8) for z=6,21,5 do I.flange(m,CFrame.new(q[1],q[2],z),q[3]) end end
for z=8.5,18,4.5 do bx(m,C.steelD,0,-1.6,z,9.0,0.8,0.16) end
out[6]=I.part(m,"Bilge",Enum.Material.Metal)
local w=I.neon(Q,"BilgeWater",Enum.PartType.Block,CFrame.new(0,-1.55,13),V(9.4,0.1,17.8),C3(16,26,26),Enum.Material.SmoothPlastic) w.Reflectance=0.12 w.Transparency=0.15
I.text(Q,"SignToAirlock",F(V(-3.8,8.05,21.7),V(0,0,-1)),2.4,0.5,"ШЛЮЗОВАЯ") I.text(Q,"SignToLiving",F(V(3.8,8.05,4.3),V(0,0,1)),2.6,0.5,"ЖИЛОЙ ОТСЕК")
return table.concat(out," ")
