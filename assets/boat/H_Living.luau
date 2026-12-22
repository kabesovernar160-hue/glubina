local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C=I.C local C3=Color3.fromRGB local F=CFrame.lookAlong local S=workspace.Submarine local out={} local W=I.W local D=I.D K.T=nil
I.room="Living" local L=I.post("LivingRoom") for _,c in L:GetChildren() do c:Destroy() end
local m,cloth,wood=I.new(),I.new(),I.new()
local Y=I.y local function bx(M,col,x,y,z,sx,sy,sz,b,r) M.col=col K.box(M,CFrame.new(x,y,z)*(r or CFrame.identity),V(sx,sy,sz),b) end
------------------------------------------------ bunks, port side: two stacks of two
local blankets={C3(74,84,58),C3(112,48,38),C3(52,66,82),C3(120,98,66)}
local function bunk(z0,z1,y,k,messy)
	local zc,l=(z0+z1)/2,z1-z0
	bx(m,C.tealD,-6.5,y-0.12,zc,2.9,0.16,l,0.04) m.col=C.steel K.tube(m,{V(-5.05,y,z0),V(-5.05,y,z1)},0.08,6) K.tube(m,{V(-5.05,y+0.75,z0+0.1),V(-5.05,y+0.75,z0+2.2)},0.055,6) K.tube(m,{V(-5.05,y,z0+2.2),V(-5.05,y+0.75,z0+2.2)},0.055,6)
	bx(cloth,C.canvas,-6.5,y+0.18,zc,2.6,0.42,l-0.25,0.12)
	-- pillow at the z0 end, blanket over the rest
	bx(cloth,C3(168,158,136),-6.5,y+0.52,z0+0.75,1.9,0.34,1.05,0.15,CFrame.Angles(0,messy and 0.25 or 0,messy and 0.06 or 0))
	local col=blankets[k] local rings={} for i=0,8 do local t=i/8 local z=z0+1.75+(l-2.0)*t local w=1.38 local h=0.53+math.sin(t*7+k)*0.05+(messy and math.max(0,0.35-math.abs(t-0.25))*0.9 or 0)
		table.insert(rings,{V(-6.5-w,y+0.05,z),V(-6.5-w,y+h-0.06,z),V(-6.5-w*0.5,y+h+0.03*math.sin(i*2.1),z),V(-6.5+w*0.4,y+h,z),V(-6.5+w,y+h-0.05,z),V(-6.5+w+0.05,y-0.1-0.12*math.sin(i*1.7+k),z)}) end cloth.col=col K.loft(cloth,rings,true,"se")
	local fc=Color3.new(col.R*1.35,col.G*1.35,col.B*1.35) bx(cloth,fc,-6.45,y+0.52,z0+1.9,2.7,0.1,0.42,0.04)
end
local A={{-13.4,-7.2},{-6.7,-0.7}}
bunk(A[1][1],A[1][2],1.75,1,false) bunk(A[1][1],A[1][2],5.35,2,true) bunk(A[2][1],A[2][2],1.75,3,true) bunk(A[2][1],A[2][2],5.35,4,false)
for s,a in A do m.col=C.steel for _,z in {a[1],a[2]} do K.tube(m,{V(-5.05,0,z),V(-5.05,9.6,z)},0.09,8) K.tube(m,{V(-7.9,1.6,z),V(-5.05,1.6,z)},0.07,6) K.tube(m,{V(-7.9,5.2,z),V(-5.05,5.2,z)},0.07,6) end
	-- drawers under the lower bunk
	local zc=(a[1]+a[2])/2 bx(wood,C.woodD,-6.4,0.8,zc,2.5,1.5,a[2]-a[1]-0.3,0.04) for q=-1,1,2 do bx(wood,C.wood,-5.12,0.85,zc+q*1.45,0.1,1.1,2.6,0.03) bx(m,C.brass,-5.03,1.0,zc+q*1.45,0.08,0.1,0.55,0.02) end
	-- reading lamps and shelf
	for _,y in {3.9,7.5} do m.col=C.brass K.tube(m,{V(-7.95,y,a[1]+0.5),V(-7.4,y+0.12,a[1]+0.55)},0.045,6) K.lathe(m,F(V(-7.35,y+0.05,a[1]+0.55),V(0.3,-1,0.2)),{{0.06,-0.12},{0.2,0.14},{0.17,0.14},{0,-0.05}},12) end
	local lamp=I.neon(L,"BunkLamp"..s,Enum.PartType.Ball,CFrame.new(-7.3,3.88,a[1]+0.58),V(0.16,0.16,0.16),C3(232,150,72)) local pl=Instance.new("PointLight") pl.Color=C3(255,190,120) pl.Range=6 pl.Brightness=0.8 pl.Parent=lamp
	I.col(L,"BunkBox"..s,CFrame.new(-6.5,1.15,zc),V(2.9,2.3,a[2]-a[1])) I.col(L,"BunkTop"..s,CFrame.new(-6.5,5.45,zc),V(2.9,0.7,a[2]-a[1]))
end
-- bunk ladder between the stacks and half drawn curtains
m.col=C.brass for _,z in {-7.2,-6.7} do K.tube(m,{V(-4.9,0,z),V(-4.9,6.2,z)},0.06,6) end for y=1,6,0.9 do K.tube(m,{V(-4.9,y,-7.2),V(-4.9,y,-6.7)},0.05,6) end
local function curtain(z0,z1,y0,y1,col) local rings={} local n=18 for i=0,n do local z=z0+(z1-z0)*i/n local w=math.sin(i*1.9)*0.13 table.insert(rings,{V(-4.98+w,y0+0.06*math.sin(i),z),V(-4.9+w,y0+0.06*math.sin(i),z),V(-4.93+w*0.6,y1,z),V(-4.97+w*0.6,y1,z)}) end cloth.col=col K.loft(cloth,rings,true,"se") m.col=C.brass K.tube(m,{V(-4.95,y1+0.05,-13.4),V(-4.95,y1+0.05,-0.7)},0.04,6) end
curtain(-9.6,-7.4,5.5,9.0,C3(116,44,36)) curtain(-2.6,-0.9,5.5,9.0,C3(116,44,36)) curtain(-13.2,-11.6,2.0,4.9,C3(116,44,36))
------------------------------------------------ tall lockers, port side
for k=0,2 do local z=0.35+k*1.12+0.4 bx(m,C.green,-7.2,3.5,z,1.7,6.7,1.08,0.05)
	if k~=1 then bx(m,C3(62,84,70),-6.32,3.5,z,0.1,6.4,0.98,0.03) for q=0,3 do bx(m,C.steelD,-6.25,5.6+q*0.18,z,0.05,0.07,0.6) end bx(m,C.brass,-6.24,3.5,z+0.34,0.08,0.4,0.1,0.02)
	else bx(m,C.black,-6.34,3.5,z,0.06,6.3,0.95) local h=CFrame.new(-6.3,3.5,z-0.48)*CFrame.Angles(0,math.rad(25),0) m.col=C3(62,84,70) K.box(m,h*CFrame.new(0.5,0,0),V(0.98,6.4,0.08),0.03)
		cloth.col=C3(70,62,44) K.loft(cloth,{{V(-6.6,2.2,z-0.36),V(-6.15,2.2,z-0.3),V(-6.12,2.2,z+0.3),V(-6.6,2.2,z+0.36)},{V(-6.55,5.3,z-0.34),V(-6.2,5.3,z-0.34),V(-6.2,5.3,z+0.34),V(-6.55,5.3,z+0.34)},{V(-6.5,5.7,z-0.1),V(-6.3,5.7,z-0.1),V(-6.3,5.7,z+0.1),V(-6.5,5.7,z+0.1)}},true,"se") end end
bx(cloth,C3(94,84,58),-7.0,7.25,0.95,1.2,0.8,1.5,0.3) bx(m,C.leather,-7.0,7.2,2.65,1.1,0.7,1.3,0.1) bx(m,C.brass,-6.42,7.25,2.65,0.06,0.16,0.2)
for k=0,1 do bx(cloth,C.leather,-5.95+k*0.02,0.25,0.65+k*0.42,0.95,0.32,0.34,0.12,CFrame.Angles(0,k*0.3,0)) cloth.col=C.leather K.tube(cloth,{V(-6.2,0.3,0.65+k*0.42),V(-6.22,0.85,0.65+k*0.42)},{0.19,0.21},8) end
I.col(L,"LockersBox",CFrame.new(-7.2,3.5,1.87),V(1.8,7,3.4))
------------------------------------------------ galley, starboard side z -13.5..-7.3
bx(m,C.tealD,7.0,1.5,-10.4,2.1,2.9,6.0,0.05) bx(m,C.black,7.05,0.12,-10.4,1.9,0.24,5.9) bx(m,C.steel,6.95,3.02,-10.4,2.3,0.14,6.2,0.05) bx(m,C.brass,5.8,3.02,-10.4,0.08,0.16,6.2,0.03)
for k,z in {-12.7,-8.9,-7.95} do bx(m,C.teal,5.93,1.6,z,0.1,2.1,k==1 and 1.3 or 0.86,0.03) bx(m,C.brass,5.85,2.3,z,0.08,0.1,0.4,0.02) end
-- stove
bx(m,C.black,6.9,1.62,-10.8,2.2,2.75,2.1,0.05) bx(m,C.steelD,5.76,1.5,-10.8,0.12,1.5,1.7,0.05) bx(m,C.chrome,5.62,2.42,-10.8,0.08,0.08,1.5,0.03) for q=0,3 do I.knob(m,V(5.78,2.78,-11.5+q*0.46),V(-1,0,0),0.1,q==1 and C.red or C.brass) end
I.neon(L,"OvenGlow",Enum.PartType.Block,CFrame.new(5.69,1.5,-10.8),V(0.04,0.7,1.0),C3(150,62,22))
for _,z in {-11.35,-10.25} do for _,x in {6.45,7.4} do m.col=C.black K.torus(m,CFrame.new(x,3.13,z)*CFrame.Angles(math.pi/2,0,0),0.36,0.05,16,5) K.torus(m,CFrame.new(x,3.13,z)*CFrame.Angles(math.pi/2,0,0),0.18,0.04,12,5) end end
m.col=C.brass K.tube(m,{V(5.95,3.4,-11.9),V(5.95,3.4,-9.7)},0.045,6) K.tube(m,{V(5.95,3.1,-11.9),V(5.95,3.4,-11.9)},0.04,5) K.tube(m,{V(5.95,3.1,-9.7),V(5.95,3.4,-9.7)},0.04,5)
-- pot, pan, ladle on the stove
m.col=C.steelD K.lathe(m,CFrame.new(7.3,3.18,-11.3)*Y,{{0,0},{0.5,0},{0.54,0.1},{0.54,0.75},{0.6,0.8},{0.52,0.86},{0.12,0.95},{0.12,1.08},{0,1.1}},20) for _,s in {-1,1} do K.tube(m,{V(7.3,3.75,-11.3+s*0.52),V(7.3,3.82,-11.3+s*0.72),V(7.3,3.75,-11.3+s*0.54)},0.04,5) end
m.col=C.black K.lathe(m,CFrame.new(6.5,3.18,-10.25)*Y,{{0,0},{0.4,0},{0.52,0.2},{0.48,0.2},{0.38,0.05},{0,0.05}},18) K.tube(m,{V(6.2,3.36,-9.95),V(5.6,3.5,-9.4)},{0.05,0.06},6)
-- sink and tap
bx(m,C.black,6.9,3.1,-8.35,1.2,0.05,1.3,0.02) m.col=C.chrome K.tube(m,{V(6.32,3.12,-9.0),V(7.5,3.12,-9.0),V(7.5,3.12,-7.7),V(6.32,3.12,-7.7),V(6.32,3.12,-9.0)},0.05,5,true) m.col=C.brass K.tube(m,{V(7.75,3.1,-8.35),V(7.75,4.0,-8.35),V(7.45,4.2,-8.35),V(7.05,4.1,-8.35),V(7.0,3.85,-8.35)},0.07,8) I.valve(m,V(7.7,3.5,-7.95),V(-1,0,0),0.13,C.red)
bx(m,C.creamD,6.75,3.18,-8.3,0.6,0.06,0.6,0.02) K.lathe(m,CFrame.new(6.75,3.2,-8.3)*Y,{{0,0},{0.24,0.02},{0.38,0.1},{0.36,0.12},{0.22,0.05},{0,0.05}},16)
-- cutting board, knife, tins
bx(wood,C.wood,6.7,3.16,-12.8,1.1,0.1,0.8,0.03) bx(m,C.chrome,6.7,3.23,-12.75,0.6,0.02,0.14,0,CFrame.Angles(0,0.4,0)) bx(m,C.woodD,6.33,3.25,-12.9,0.34,0.07,0.09,0.02,CFrame.Angles(0,0.4,0))
-- wall cabinets, hanging pots
bx(m,C.teal,7.3,6.7,-12.3,1.5,1.9,2.2,0.05) bx(m,C.teal,7.3,6.7,-8.5,1.5,1.9,2.2,0.05) for _,z in {-12.83,-11.77,-9.03,-7.97} do bx(m,C.tealD,6.53,6.7,z,0.08,1.65,0.96,0.03) bx(m,C.brass,6.46,6.2,z+0.3,0.07,0.3,0.07,0.02) end
bx(wood,C.wood,7.45,5.6,-10.4,1.1,0.1,1.7,0.02) local tins={C.red,C.orange,C.green,C.creamD,C.teal,C.brass} for k=0,5 do m.col=tins[k+1] K.lathe(m,CFrame.new(7.3+(k%2)*0.36,5.66,-11.05+k*0.25)*Y,{{0,0},{0.15,0},{0.15,0.42+(k%3)*0.08},{0,0.42+(k%3)*0.08}},12) end
m.col=C.brass K.tube(m,{V(6.35,7.3,-11.1),V(6.35,7.3,-9.5)},0.045,6) for k=0,2 do local z=-10.9+k*0.55 local r=0.22+k*0.05 K.tube(m,{V(6.35,7.3,z),V(6.35,7.0,z)},0.03,5) m.col=k==1 and C.brass or C.steelD K.tube(m,{V(6.35,7.05,z),V(6.35,6.5,z)},0.035,5) K.lathe(m,F(V(6.4,6.35-r,z),V(1,0,0)),{{0,-0.02},{r,-0.02},{r+0.04,0.24},{r-0.02,0.24},{r-0.05,0.04},{0,0.04}},16) m.col=C.brass end
I.col(L,"GalleyBox",CFrame.new(7.0,1.55,-10.4),V(2.3,3.1,6.3)) I.pic(L,"PosterLeak",F(V(8.1,5.45,-6.15),V(-1,0,0)),1.1,1.54,I.R.leak)
------------------------------------------------ mess table under the porthole
for k=0,3 do local t=0.9+(k*3%4)*0.06 bx(wood,Color3.new(C.wood.R*t,C.wood.G*t,C.wood.B*t),5.85,3.0,-3.52+k*0.52,4.3,0.16,0.5,0.03) end bx(m,C.brass,3.68,3.0,-2.74,0.08,0.18,2.1,0.03) m.col=C.steelD K.lathe(m,CFrame.new(4.4,0,-2.74)*Y,{{0.6,0},{0.6,0.1},{0.2,0.3},{0.16,2.7},{0.5,2.9}},14) K.lathe(m,CFrame.new(6.9,0,-2.74)*Y,{{0.6,0},{0.6,0.1},{0.2,0.3},{0.16,2.7},{0.5,2.9}},14)
for _,z in {-4.75,-0.75} do bx(wood,C.woodD,5.95,0.8,z,4.0,1.3,1.1,0.05) bx(cloth,C.leather,5.95,1.62,z,4.1,0.32,1.25,0.12) for q=0,3 do bx(m,C.brass,4.4+q*1.03,0.85,z+(z<-2.7 and 0.57 or -0.57),0.08,1.0,0.05) end end
bx(cloth,C.leather,5.95,2.6,-5.32,4.1,1.5,0.24,0.1)
-- unfinished dinner
for k,q in {{4.6,-3.2},{6.6,-3.25},{5.4,-2.15}} do m.col=C.creamD K.lathe(m,CFrame.new(q[1],3.08,q[2])*Y,{{0,0},{0.26,0.01},{0.44,0.09},{0.42,0.11},{0.25,0.04},{0,0.04}},18) bx(m,C.chrome,q[1]+0.55,3.1,q[2],0.05,0.02,0.6,0,CFrame.Angles(0,0.2*k,0)) end
m.col=C.red K.lathe(m,CFrame.new(4.4,3.22,-2.2)*CFrame.Angles(0,0.6,0)*CFrame.Angles(0,0,0),{{0,0},{0.13,0},{0.15,0.34},{0.12,0.34},{0.11,0.05},{0,0.05}},14) m.col=C.creamD K.lathe(m,CFrame.new(6.0,3.08,-2.6)*Y,{{0,0},{0.13,0},{0.15,0.34},{0.12,0.34},{0.11,0.05},{0,0.05}},14)
for k=0,6 do bx(m,k%2==0 and C.paper or C.creamD,7.0+(k%3)*0.28,3.09+k*0.008,-2.0-(k%4)*0.23,0.3,0.012,0.42,0,CFrame.Angles(0,k*0.9,0)) end
bx(m,C.leather,7.45,3.16,-3.3,0.7,0.14,0.95,0.03,CFrame.Angles(0,-0.3,0)) bx(m,C.paper,7.45,3.16,-3.3,0.62,0.1,0.98,0,CFrame.Angles(0,-0.3,0))
-- hanging lantern over the table
m.col=C.brass K.tube(m,{V(5.4,9.6,-2.74),V(5.4,7.6,-2.74)},0.03,5) K.lathe(m,CFrame.new(5.4,7.0,-2.74)*Y,{{0,0.62},{0.12,0.6},{0.62,0.2},{0.66,0.12},{0.58,0.14},{0,0.5}},20) local lp=I.neon(L,"MessLamp",Enum.PartType.Ball,CFrame.new(5.4,7.12,-2.74),V(0.3,0.3,0.3),C3(232,150,72)) local pl=Instance.new("PointLight") pl.Color=C3(255,190,120) pl.Range=11 pl.Brightness=1.2 pl.Parent=lp
I.col(L,"MessTableBox",CFrame.new(5.85,1.54,-2.74),V(4.3,3.08,2.1)) I.col(L,"MessBench1",CFrame.new(5.95,0.89,-4.85),V(4.1,1.78,1.3)) I.col(L,"MessBench2",CFrame.new(5.95,0.89,-0.75),V(4.1,1.78,1.25))
------------------------------------------------ notice board and photos on the forward wall
bx(wood,C.woodD,-3.55,5.6,-13.68,1.9,2.5,0.1,0.03) bx(cloth,C3(120,86,54),-3.55,5.6,-13.62,1.7,2.3,0.06) local P={{-4.0,6.3,0.6,0.75,0.08},{-3.15,6.35,0.5,0.4,-0.1},{-3.5,5.55,0.7,0.5,0.05},{-4.05,5.1,0.5,0.6,-0.12},{-3.05,5.05,0.55,0.7,0.1},{-3.15,5.75,0.35,0.35,0.2}} for k,q in P do bx(m,k%3==0 and C3(120,104,82) or C.paper,q[1],q[2],-13.56,q[3],q[4],0.02,0,CFrame.Angles(0,0,q[5])) K.bolt(m,V(q[1],q[2]+q[4]/2-0.07,-13.55),V(0,0,1),0.04) end
I.text(L,"NoteWatch",F(V(-4.0,6.3,-13.54),V(0,0,1))*CFrame.Angles(0,0,0.08),0.56,0.7,"ВАХТА\n00–06 СОНАР\n06–12 ТИШИНА",C3(60,44,34)) I.text(L,"NoteQuiet",F(V(-3.5,5.55,-13.54),V(0,0,1)),0.66,0.44,"НЕ ОТВЕЧАТЬ\nПО РАЦИИ",C3(130,34,26))
-- laundry line with socks and a shirt
m.col=C.canvas local rope={} for i=0,12 do local t=i/12 table.insert(rope,V(-4.9+t*3.6,8.6-math.sin(t*math.pi)*0.45,-9.7)) end K.tube(m,rope,0.025,5) for k,q in {{0.25,0.5,C.creamD},{0.4,0.35,C.red},{0.52,0.35,C.red},{0.75,0.9,C3(60,74,90)}} do local x=-4.9+q[1]*3.6 local y=8.6-math.sin(q[1]*math.pi)*0.45 bx(cloth,q[3],x,y-q[2]*0.6,-9.7,q[2]>0.6 and 0.9 or 0.28,q[2]*1.2,0.06,0.02,CFrame.Angles(0,0.15*k,0.03*k)) end
-- fire hose box by the aft door
bx(m,C.red,7.8,5.2,2.1,0.7,1.8,1.8,0.06) m.col=C.canvas for q=0,2 do K.torus(m,F(V(7.4,5.2,2.1),V(1,0,0)),0.7-q*0.18,0.09,20,6) end m.col=C.brass K.lathe(m,F(V(7.4,5.2,2.1),V(-1,0,0)),{{0.16,0},{0.16,0.16},{0,0.2}},10)
bx(wood,C.wood,7.2,0.7,2.2,1.5,1.3,2.2,0.03) for _,y in {0.35,1.05} do bx(wood,C.woodD,6.42,y,2.2,0.06,0.2,2.24) end I.col(L,"CrateBox",CFrame.new(7.2,0.7,2.2),V(1.5,1.4,2.2))
for k=0,3 do bx(cloth,k%2==0 and C3(130,98,56) or C.canvas,7.2,1.5+math.floor(k/2)*0.36,1.7+(k%2)*0.9,1.1,0.36,0.8,0.15,CFrame.Angles(0,k*0.4,0)) end
------------------------------------------------ aft wall: raincoats, clock, plan of the boat
bx(wood,C.woodD,-3.2,6.6,3.62,3.2,0.35,0.12,0.03) for k=0,3 do local x=-4.4+k*0.8 m.col=C.brass K.tube(m,{V(x,6.6,3.55),V(x,6.55,3.3),V(x,6.72,3.22)},0.04,6) end
for k,q in {{-4.4,C3(150,112,30),3.6},{-2.8,C3(72,66,48),3.3}} do local x,y1=q[1],6.45 cloth.col=q[2] local rg={} for i,e in {{0,0.12,0.12},{0.35,0.5,0.2},{1.1,0.52,0.24},{2.2,0.56,0.26},{q[3],0.68,0.3}} do local r={} for j=0,11 do local a=j/12*2*math.pi table.insert(r,V(x+math.cos(a)*e[2]*(1+0.08*math.sin(j*2.6+i)),y1-e[1],3.34+math.sin(a)*e[3]*(1+0.15*math.sin(j*3.1)))) end table.insert(rg,r) end K.loft(cloth,rg,true,"se") for _,s in {-1,1} do K.tube(cloth,{V(x+s*0.38,y1-0.45,3.34),V(x+s*0.58,y1-1.3,3.3),V(x+s*0.6,y1-2.2,3.26)},{0.18,0.17,0.15},8) end end
I.dial(m,L,"DialClock",V(-0.2,7.0,3.7),V(0,0,-1),0.45,I.R.temp) I.pic(L,"Blueprint",F(V(-0.2,5.1,3.71),V(0,0,-1)),2.4,1.7,I.R.blue)
out[1]=I.part(m,"LivingMetal",Enum.Material.Metal) out[2]=I.part(cloth,"LivingCloth",Enum.Material.Fabric) out[3]=I.part(wood,"LivingWood",Enum.Material.Wood)
I.text(L,"SignToEngine",F(V(3.8,8.05,3.7),V(0,0,-1)),2.8,0.5,"МАШИННОЕ") I.text(L,"SignToBridge",F(V(0,8.05,-13.7),V(0,0,1)),1.8,0.5,"РУБКА") I.text(L,"SignGalley",F(V(6.4,8.05,-10.4),V(-0.9,-0.43,0)),1.7,0.42,"КАМБУЗ")
return table.concat(out," ")
