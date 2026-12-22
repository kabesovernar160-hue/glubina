local I=shared.Int local K=I.K local V=Vector3.new local C3=Color3.fromRGB local F=CFrame.lookAlong local S=workspace.Submarine local out={} local Y=I.y local ex=S.Exterior K.T=nil
local org,yel,cream,brass,steel,dark,redc,black=C3(232,150,44),C3(196,112,32),C3(236,226,200),C3(214,164,78),C3(150,158,162),C3(58,66,72),C3(158,60,46),C3(28,32,36)
for _,n in {"MiniSub","MiniSubDock"} do local o=ex:FindFirstChild(n) if o then o:Destroy() end end
local M=Instance.new("Model") M.Name="MiniSub" M.Parent=ex local DK=Instance.new("Model") DK.Name="MiniSubDock" DK.Parent=ex
local O=V(0,19.75,20.5) -- middle of the mini submarine on the deck, nose to -Z
K.T=CFrame.new(O) local m=I.new()
local prof={{1.9,-1.35},{2.12,-1.2},{2.2,-0.3},{2.18,0.8},{2.0,1.9},{1.65,2.9},{1.15,3.8},{0.7,4.4}}
local function rad(z) for i=1,#prof-1 do local a,b=prof[i],prof[i+1] if z<=b[2] then return a[1]+(b[1]-a[1])*(z-a[2])/(b[2]-a[2]) end end return 0.7 end
m.col=function(p) local y=p.Y-O.Y return y<-0.75 and redc or org end
do local rings={} for _,q in prof do local r={} for j=0,35 do local a=j/36*2*math.pi table.insert(r,V(math.cos(a)*q[1],math.sin(a)*q[1],q[2])) end table.insert(rings,r) end K.loft(m,rings,true,"e") end
-- collar of the glass dome
m.col=brass K.lathe(m,CFrame.new(0,0,0),{{1.86,-1.75},{2.1,-1.75},{2.32,-1.55},{2.32,-1.25},{2.15,-1.1},{1.86,-1.1}},36,nil,false,true) for q=0,17 do local a=q/18*2*math.pi K.bolt(m,V(math.cos(a)*2.16,math.sin(a)*2.16,-1.68),V(0,0,-1),0.09) end
for _,z in {0.1,1.5} do m.col=yel local r=rad(z) K.lathe(m,CFrame.new(0,0,z),{{r-0.05,-0.12},{r+0.1,-0.1},{r+0.1,0.1},{r-0.08,0.12}},36) end
-- dome cage
m.col=dark for q=0,4 do local a=math.pi/2+q/5*2*math.pi local pts={} for i=0,6 do local t=i/6*math.rad(72) table.insert(pts,V(math.cos(a)*2.03*math.cos(t),math.sin(a)*2.03*math.cos(t),-1.6-1.95*math.sin(t))) end K.tube(m,pts,0.07,5) end K.torus(m,CFrame.new(0,0,-1.6-1.95*math.sin(math.rad(72))),2.03*math.cos(math.rad(72)),0.09,16,5)
-- cockpit: floor, seat, desk
m.col=dark K.lathe(m,CFrame.new(0,0,-1.3),{{0,0},{1.85,0}},24) K.box(m,CFrame.new(0,-1.35,-2.1),V(2.0,0.15,1.6)) m.col=redc K.box(m,CFrame.new(0,-0.85,-1.75),V(1.1,0.3,0.8),0.1) K.box(m,CFrame.new(0,-0.1,-1.45),V(1.05,1.3,0.22),0.09) m.col=steel K.box(m,CFrame.new(0,-0.75,-2.85)*CFrame.Angles(0.5,0,0),V(1.5,0.12,0.5),0.04) for _,s in {-1,1} do m.col=dark K.tube(m,{V(s*0.45,-0.7,-2.75),V(s*0.45,-0.35,-2.6)},0.05,5) m.col=redc K.lathe(m,CFrame.new(s*0.45,-0.33,-2.6)*Y,{{0,-0.08},{0.08,0},{0,0.1}},8) end
-- hatch on top with a wheel, tow eye behind it
m.col=brass K.lathe(m,CFrame.new(0,2.0,0.2)*Y,{{0.95,0},{0.95,0.35},{0.8,0.5},{0.7,0.52},{0.3,0.68},{0,0.7}},22) I.valve(m,V(0,2.95,0.2),V(0,1,0),0.4,redc) m.col=dark K.tube(m,{V(0,2.6,0.2),V(0,2.95,0.2)},0.07,6)
m.col=dark K.box(m,CFrame.new(0,2.0,1.9),V(0.4,0.35,0.9),0.08) m.col=steel K.torus(m,CFrame.new(0,2.42,1.9)*CFrame.Angles(0,math.pi/2,0),0.28,0.08,16,6)
-- side ballast tanks, skids
for _,s in {-1,1} do
	m.col=cream K.lathe(m,CFrame.new(s*2.35,-0.95,0),{{0,-1.7},{0.35,-1.65},{0.55,-1.4},{0.6,-1.1},{0.6,2.2},{0.5,2.6},{0.2,2.9},{0,2.92}},18) m.col=dark for _,z in {-0.7,0.6,1.9} do K.torus(m,CFrame.new(s*2.35,-0.95,z),0.61,0.06,18,5) end
	m.col=steel K.tube(m,{V(s*1.6,-2.15,-2.5),V(s*1.6,-2.5,-2.1),V(s*1.6,-2.6,-1.6),V(s*1.6,-2.6,2.6),V(s*1.6,-2.4,3.1)},0.15,8) for _,z in {-0.9,0.7,2.1} do K.tube(m,{V(s*1.6,-2.6,z),V(s*1.1,-1.6,z)},0.09,6) K.tube(m,{V(s*1.6,-2.6,z),V(s*2.2,-1.4,z)},0.07,5) end
	-- side thrusters
	local c=V(s*2.75,0.55,2.1) m.col=dark K.tube(m,{V(s*1.8,0.45,2.0),c},0.13,8) m.col=org K.lathe(m,CFrame.new(c),{{0.62,-0.5},{0.76,-0.45},{0.8,-0.2},{0.72,0.45},{0.6,0.5}},22,nil,false,true) m.col=steel K.lathe(m,CFrame.new(c),{{0,-0.55},{0.16,-0.4},{0.2,0.2},{0.08,0.5},{0,0.52}},12) for q=0,3 do K.box(m,CFrame.new(c)*CFrame.Angles(0,0,q*math.pi/2+0.4)*CFrame.new(0.36,0,0)*CFrame.Angles(0.6,0,0),V(0.5,0.07,0.32),0.02) end
	-- lamps on brackets
	local l=V(s*1.25,2.05,-1.5) m.col=dark K.tube(m,{V(s*1.0,1.7,-0.9),l+V(0,0,0.3)},0.09,6) K.lathe(m,CFrame.new(l),{{0,0.45},{0.25,0.4},{0.36,0.05},{0.38,-0.25},{0.32,-0.27},{0.3,-0.15}},16) m.col=brass K.torus(m,CFrame.new(l+V(0,0,-0.25)),0.36,0.05,16,5)
	-- stern fins
	m.col=cream K.box(m,CFrame.new(s*1.35,0,3.9)*CFrame.Angles(0,s*0.25,0),V(1.5,0.12,1.0),0.05)
end
m.col=cream for _,s in {-1,1} do K.box(m,CFrame.new(0,s*1.45,3.95)*CFrame.Angles(-s*0.25,0,0),V(0.12,1.5,1.0),0.05) end
m.col=org K.lathe(m,CFrame.new(0,0,5.0),{{0.95,-0.45},{1.1,-0.4},{1.14,-0.1},{1.02,0.45},{0.9,0.5}},24,nil,false,true) m.col=dark for q=0,3 do local a=q*math.pi/2+math.pi/4 K.tube(m,{V(math.cos(a)*0.5,math.sin(a)*0.5,4.4),V(math.cos(a)*1.02,math.sin(a)*1.02,4.8)},0.07,5) end
-- arm with a claw to starboard, drill to port, sample basket
local a={V(1.3,-1.5,-1.9),V(2.2,-1.9,-3.0),V(1.6,-1.2,-4.2),V(1.45,-1.6,-4.9)} m.col=steel for i=1,3 do K.tube(m,{a[i],a[i+1]},i==3 and 0.12 or 0.15,8) end m.col=brass for i=1,3 do K.lathe(m,CFrame.new(a[i])*CFrame.Angles(0,math.pi/2,0),{{0,-0.26},{0.24,-0.24},{0.24,0.24},{0,0.26}},12) end m.col=dark for _,t in {0.5,2.6,4.7} do local d=V(math.cos(t),math.sin(t),0) K.tube(m,{a[4],a[4]+d*0.3+V(0,-0.05,-0.25),a[4]+d*0.26+V(0,-0.1,-0.55),a[4]+d*0.06+V(0,-0.1,-0.75)},{0.09,0.08,0.06,0.03},5) end
local b={V(-1.3,-1.5,-1.9),V(-2.1,-1.8,-3.0),V(-1.7,-1.7,-4.0)} m.col=steel for i=1,2 do K.tube(m,{b[i],b[i+1]},0.16,8) end m.col=brass K.lathe(m,CFrame.new(b[2])*CFrame.Angles(0,math.pi/2,0),{{0,-0.28},{0.26,-0.26},{0.26,0.26},{0,0.28}},12) m.col=org K.lathe(m,CFrame.new(b[3]),{{0,0.45},{0.3,0.4},{0.34,-0.2},{0.22,-0.35}},14) m.col=steel K.lathe(m,CFrame.new(b[3]),{{0.26,-0.35},{0.3,-0.45},{0.2,-0.6},{0.24,-0.7},{0.14,-0.88},{0.16,-0.98},{0,-1.35}},10)
m.col=dark for x=-0.9,0.9,0.3 do K.tube(m,{V(x,-2.35,-3.5),V(x,-2.35,-2.2)},0.035,4) K.tube(m,{V(x,-2.35,-3.5),V(x,-1.85,-3.6)},0.035,4) end for _,y in {-2.35,-1.85} do K.tube(m,{V(-0.95,y,-2.2),V(-0.95,y,-3.55),V(0.95,y,-3.55),V(0.95,y,-2.2)},0.05,5) end
-- name КРОХА on both sides, painted strokes that follow the body
local Ls={["К"]={{0,0,0,1.6},{0,0.7,0.9,1.6},{0.2,0.9,0.95,0}},["Р"]={{0,0,0,1.6},{0,1.6,0.9,1.6},{0.9,1.6,0.9,0.75},{0,0.75,0.9,0.75}},["О"]={{0,0,0,1.6},{0,1.6,0.9,1.6},{0.9,1.6,0.9,0},{0,0,0.9,0}},["Х"]={{0,0,0.95,1.6},{0,1.6,0.95,0}},["А"]={{0,0,0.48,1.6},{0.48,1.6,0.96,0},{0.2,0.5,0.76,0.5}}}
local word={"К","Р","О","Х","А"} m.col=cream for _,side in {-1,1} do local k,pitch,t=0.42,0.52,0.045 for i,ch in word do for _,st in Ls[ch] do local p,q=Vector2.new(st[1],st[2])*k,Vector2.new(st[3],st[4])*k local d=(q-p).Unit local n=Vector2.new(-d.Y,d.X)*t p-=d*t q+=d*t local rows={{},{}} for e=0,2 do local c=p+(q-p)*(e/2) for r,sg in {1,-1} do local w=c+n*sg local u=(i-1)*pitch+w.X-#word*pitch/2 local z=0.8+(side==1 and -u or u) local y=0.35+w.Y local R=rad(z)+0.13 table.insert(rows[r],V(side*math.sqrt(R*R-y*y),y,z)) end end I.patch(m,rows,V(side*20,0.7,0.8)) end end end
local mb="MiniBody" out[1]=I.part(m,mb,Enum.Material.Metal,{parent=M})
m=I.new() m.col=Color3.new(1,1,1) do local rings={} for j=0,7 do local t=j/7*math.rad(89) local r={} for q=0,27 do local a=q/28*2*math.pi table.insert(r,V(math.cos(a)*1.95*math.cos(t),math.sin(a)*1.95*math.cos(t),-1.6-1.88*math.sin(t))) end table.insert(rings,r) end K.loft(m,rings,true,"e") end out[2]=I.part(m,"MiniGlass",Enum.Material.SmoothPlastic,{parent=M,flat=true,props={Color=C3(150,220,235),Transparency=0.72,Reflectance=0.12}})
m=I.new() m.col=brass K.lathe(m,CFrame.new(0,0,5.0),{{0,-0.4},{0.22,-0.35},{0.26,0.2},{0.1,0.45},{0,0.48}},12) for q=0,3 do K.box(m,CFrame.new(0,0,5.0)*CFrame.Angles(0,0,q*math.pi/2)*CFrame.new(0.54,0,0)*CFrame.Angles(0.65,0,0),V(0.72,0.07,0.4),0.02) end out[3]=I.part(m,"MiniPropeller",Enum.Material.Metal,{parent=M}) M.MiniPropeller.PivotOffset=CFrame.new(O+V(0,0,5)-M.MiniPropeller.Position)
for _,s in {-1,1} do local p=I.neon(M,"MiniLamp"..(s<0 and "L" or "R"),Enum.PartType.Cylinder,CFrame.new(s*1.25,2.05,-1.68)*CFrame.Angles(0,math.pi/2,0),V(0.06,0.58,0.58),C3(255,232,190)) end
local g=I.neon(M,"MiniCockpitLight",Enum.PartType.Ball,CFrame.new(0,1.2,-1.8),V(0.2,0.2,0.2),C3(255,205,140)) local pl=Instance.new("PointLight") pl.Color=C3(255,205,140) pl.Range=7 pl.Brightness=1.4 pl.Parent=g
M.PrimaryPart=M.MiniBody M.WorldPivot=CFrame.new(O)
------------------------------------------------ dock on the deck: platform, saddles, clamps, winch, frame, cable
K.T=nil m=I.new()
local function hy(x) return 5+math.sqrt(10.75^2-x*x) end
do local rings={} for _,z in {14.2,14.6,27.2,27.6} do local e=(z<14.5 or z>27.5) and 0.25 or 0 table.insert(rings,{V(-3.7+e,hy(3.7)-0.3,z),V(-3.6+e,16.35-e,z),V(3.6-e,16.35-e,z),V(3.7-e,hy(3.7)-0.3,z)}) end m.col=dark K.loft(m,rings,true,"se") end
m.col=yel for _,s in {-1,1} do K.box(m,CFrame.new(s*3.35,16.38,20.9),V(0.25,0.05,12.6)) end for q=0,5 do m.col=q%2==0 and yel or black K.box(m,CFrame.new(-3.0+q*1.2,16.39,14.75),V(1.2,0.05,0.35)) K.box(m,CFrame.new(-3.0+q*1.2,16.39,27.05),V(1.2,0.05,0.35)) end
for _,z in {19.0,22.2} do m.col=steel for _,s in {-1,1} do K.tube(m,{V(s*2.9,16.3,z),V(s*2.75,17.3,z),V(s*2.2,17.9,z)},0.2,8) m.col=dark K.box(m,CFrame.new(s*1.6,16.75,z),V(0.9,0.75,0.7),0.12) m.col=redc K.box(m,CFrame.new(s*1.6,17.25,z),V(0.55,0.25,0.4),0.06) m.col=steel end end
m.col=brass K.lathe(m,CFrame.new(0,16.3,20.7)*Y,{{1.15,0},{1.15,0.55},{1.0,0.75},{0.85,0.75}},24) m.col=black K.lathe(m,CFrame.new(0,16.95,20.7)*Y,{{0,0},{0.86,0}},20)
-- winch
m.col=dark K.box(m,CFrame.new(0,16.5,30.6),V(4.2,0.5,3.4),0.08) for _,s in {-1,1} do m.col=yel K.loft(m,{{V(s*1.5-0.14,16.7,29.3),V(s*1.5-0.14,16.7,31.9),V(s*1.5-0.14,18.9,31.1),V(s*1.5-0.14,18.9,30.1)},{V(s*1.5+0.14,16.7,29.3),V(s*1.5+0.14,16.7,31.9),V(s*1.5+0.14,18.9,31.1),V(s*1.5+0.14,18.9,30.1)}},true,"se") m.col=brass K.lathe(m,CFrame.new(s*1.68,18.2,30.6)*CFrame.Angles(0,s*math.pi/2,0),{{0.4,-0.05},{0.4,0.1},{0.2,0.2},{0,0.2}},14) end
m.col=steel K.lathe(m,CFrame.new(2.0,17.4,30.6)*CFrame.Angles(0,math.pi/2,0),{{0,-0.3},{0.5,-0.25},{0.55,0},{0.55,0.9},{0.4,1.0},{0,1.0}},16) for q=0,5 do K.box(m,CFrame.new(2.4,17.4,30.6)*CFrame.Angles(q/6*2*math.pi,0,0)*CFrame.new(0,0.58,0),V(0.8,0.1,0.07)) end
-- A frame leaning over the mini submarine
for _,s in {-1,1} do m.col=yel K.tube(m,{V(s*2.7,16.2,28.2),V(s*2.5,20.5,26.9),V(s*1.7,24.2,24.9)},{0.3,0.26,0.22},8) m.col=steel K.tube(m,{V(s*2.2,16.4,32.1),V(s*2.45,20.9,26.8)},0.13,6) m.col=dark K.box(m,CFrame.new(s*2.7,16.35,28.2),V(1.0,0.35,1.0),0.08) m.col=brass K.lathe(m,CFrame.new(s*2.5,20.5,26.9)*CFrame.Angles(0,math.pi/2,0),{{0,-0.36},{0.34,-0.34},{0.34,0.34},{0,0.36}},12) end
m.col=yel K.tube(m,{V(-1.9,24.2,24.9),V(1.9,24.2,24.9)},0.24,8) m.col=dark K.box(m,CFrame.new(0,23.9,24.75),V(0.7,0.7,0.5),0.08) local pc=V(0,23.35,24.4) m.col=steel for _,s in {-1,1} do K.box(m,CFrame.new(s*0.2,23.5,24.5),V(0.08,1.0,0.6),0.02) end m.col=brass K.lathe(m,CFrame.new(pc)*CFrame.Angles(0,math.pi/2,0),{{0,-0.14},{0.5,-0.14},{0.38,0},{0.5,0.14},{0,0.14}},20)
out[4]=I.part(m,"DockFrame",Enum.Material.Metal,{parent=DK})
m=I.new() local dc=CFrame.new(0,18.2,30.6)*CFrame.Angles(0,math.pi/2,0) m.col=dark K.lathe(m,dc,{{0,-1.3},{0.95,-1.3},{0.98,-1.2},{0.95,-1.1},{0.55,-1.08},{0.55,1.08},{0.95,1.1},{0.98,1.2},{0.95,1.3},{0,1.3}},22) m.col=C3(196,170,120) for q=0,8 do K.torus(m,dc*CFrame.new(0,0,-0.96+q*0.24),0.66,0.13,18,5) end m.col=yel for q=0,4 do K.box(m,dc*CFrame.Angles(0,0,q/5*2*math.pi)*CFrame.new(0.72,0,1.31),V(0.35,0.12,0.04)) end
out[5]=I.part(m,"WinchDrum",Enum.Material.Metal,{parent=DK}) DK.WinchDrum.PivotOffset=CFrame.new(dc.Position-DK.WinchDrum.Position)
m=I.new() m.col=C3(196,170,120) K.tube(m,{V(0,18.95,30.3),V(0,21.4,27.6),V(0,23.72,24.72)},0.09,6) K.tube(m,{V(0,23.72,24.1),V(0,23.4,23.9),V(0,O.Y+2.7,O.Z+1.9)},0.09,6) m.col=steel K.torus(m,CFrame.new(0,O.Y+2.62,O.Z+1.9),0.18,0.06,12,5) out[6]=I.part(m,"TowCable",Enum.Material.Fabric,{parent=DK})
for _,p in {V(-3.3,16.6,14.4),V(3.3,16.6,14.4),V(-3.3,16.6,27.5),V(3.3,16.6,27.5)} do I.neon(DK,"DockLamp"..#DK:GetChildren(),Enum.PartType.Ball,CFrame.new(p),V(0.35,0.35,0.35),C3(255,90,40)) end
return table.concat(out," ")
