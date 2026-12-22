local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C=I.C local C3=Color3.fromRGB local F=CFrame.lookAlong local S=workspace.Submarine local out={}
local D=I.D local W=I.W
I.room="Bridge" local wood=I.new() local cloth
local Cm=S.Common local m=I.new()
K.T=CFrame.new(0,0,-26.2)

wood.col=C.wood local tz=1 for k=0,4 do local t=0.88+(k*3%4)*0.06 wood.col=Color3.new(C.wood.R*t,C.wood.G*t,C.wood.B*t) K.box(wood,CFrame.new(-1.52+k*0.76,2.95,tz),V(0.74,0.16,2.9),0.02) end
wood.col=C.woodD for _,s in {-1,1} do K.box(wood,CFrame.new(0,2.9,tz+s*1.5),V(4.0,0.3,0.12),0.03) K.box(wood,CFrame.new(s*1.96,2.9,tz),V(0.12,0.3,3.1),0.03) end
m.col=C.steelD for _,s in {-1,1} do K.tube(m,{V(s*1.5,2.85,tz-1.1),V(s*1.5,0.1,tz+1.0)},0.09,8) K.tube(m,{V(s*1.5,2.85,tz+1.1),V(s*1.5,0.1,tz-1.0)},0.09,8) end m.col=C.brass K.tube(m,{V(-1.5,1.47,tz),V(1.5,1.47,tz)},0.07,8) for _,s in {-1,1} do K.lathe(m,F(V(s*1.55,1.47,tz),V(s,0,0)),{{0,-0.05},{0.16,-0.05},{0.16,0.06},{0,0.08}},10) end
I.pic(Cm,"Chart",F(V(-0.1,3.07,tz),V(0,1,0),V(0,0,-1)),3.4,2.4,I.R.chart)
-- dividers, magnifier, mug, lamp
m.col=C.brass K.tube(m,{V(0.75,3.08,0.75),V(0.95,3.1,0.2)},0.022,5) K.tube(m,{V(1.1,3.08,0.7),V(0.95,3.1,0.2)},0.022,5) K.torus(m,CFrame.new(-1.2,3.1,1.75)*CFrame.Angles(math.pi/2,0,0),0.2,0.03,18,5) K.tube(m,{V(-1.05,3.1,1.9),V(-0.75,3.1,2.2)},0.035,6)
m.col=C.creamD K.lathe(m,CFrame.new(1.6,3.03,1.9)*CFrame.Angles(-math.pi/2,0,0),{{0,0},{0.15,0},{0.17,0.36},{0.14,0.36},{0.13,0.08},{0,0.08}},16) K.torus(m,CFrame.new(1.8,3.2,1.9),0.1,0.03,12,5)
m.col=C.brass K.lathe(m,CFrame.new(-1.65,3.03,0.0)*CFrame.Angles(-math.pi/2,0,0),{{0.22,0},{0.22,0.06},{0.05,0.12},{0.04,0.2}},14) K.tube(m,{V(-1.65,3.15,0),V(-1.75,3.9,-0.05),V(-1.4,4.4,0.1),V(-1.05,4.35,0.25)},0.035,6) m.col=C.green K.lathe(m,F(V(-1.0,4.38,0.28),V(0.15,-1,0.1)),{{0.08,-0.12},{0.12,0},{0.34,0.24},{0.31,0.24},{0.08,0.02}},18)
local b=I.neon(Cm,"TableLamp",Enum.PartType.Ball,CFrame.new(-0.97,4.2,0.3),V(0.18,0.18,0.18),C3(232,150,72)) local pl=Instance.new("PointLight") pl.Color=C3(255,200,140) pl.Brightness=0.9 pl.Range=7 pl.Parent=b
I.col(Cm,"TableBox",CFrame.new(0,1.52,tz),V(4,3.04,3.1))
K.T=CFrame.new(W,0,-D)
m.col=C.teal K.box(m,CFrame.new(5.85,1.35,-4),V(1.9,2.4,4.2),0.06) m.col=C.black K.box(m,CFrame.new(5.95,0.1,-4),V(1.8,0.2,4.1)) m.col=C.tealD for k=-1,1 do K.box(m,CFrame.new(4.88,1.4,-4+k*1.36),V(0.08,1.9,1.24),0.03) m.col=C.brass K.lathe(m,F(V(4.84,1.5,-4+k*1.36+0.42),V(1,0,0)),{{0,-0.1},{0.09,-0.08},{0.05,0}},8) m.col=C.tealD end
wood.col=C.wood K.box(wood,CFrame.new(5.8,2.62,-4),V(2.1,0.14,4.4),0.04) K.box(wood,CFrame.new(6.35,5.0,-4),V(0.85,0.12,4.0),0.03) m.col=C.brass K.tube(m,{V(5.95,5.35,-5.95),V(5.95,5.35,-2.05)},0.035,6) for _,z in {-5.95,-4,-2.05} do K.tube(m,{V(5.95,5.05,z),V(5.95,5.35,z)},0.03,5) end
local bc={C.red,C.green,C.creamD,C.teal,C.leather,C.orange,C.black,C.canvas} local z=-5.8 for k=1,13 do local w=0.13+((k*7)%4)*0.035 local h=0.62+((k*5)%4)*0.08 cloth=cloth m.col=bc[k%8+1] K.box(m,CFrame.new(6.4,5.06+h/2,z+w/2)*CFrame.Angles(k==13 and 0.25 or 0,0,0),V(0.55,h,w-0.015),0.02) z+=w+0.01 end
-- radio
m.col=C.leather K.box(m,CFrame.new(5.95,3.25,-5.0),V(0.9,1.1,1.7),0.12) m.col=C.canvas K.box(m,CFrame.new(5.49,3.35,-5.3),V(0.05,0.7,0.8),0.02) m.col=C.brass K.box(m,CFrame.new(5.49,3.5,-4.55),V(0.05,0.34,0.5),0.02) for k=0,2 do I.knob(m,V(5.5,2.95,-4.75+k*0.22),V(-1,0,0),0.075) end K.tube(m,{V(6.1,3.8,-4.4),V(6.3,4.8,-4.0)},{0.03,0.015},5)
I.neon(Cm,"RadioDial",Enum.PartType.Block,CFrame.new(5.455,3.5,-4.55),V(0.02,0.24,0.4),C3(190,120,50))
-- kettle and mugs
m.col=C.brass K.lathe(m,CFrame.new(5.7,2.7,-2.9)*CFrame.Angles(-math.pi/2,0,0),{{0,0},{0.36,0.01},{0.4,0.12},{0.33,0.4},{0.16,0.55},{0.06,0.58},{0.06,0.68},{0,0.7}},20) K.tube(m,{V(5.42,2.95,-2.9),V(5.15,3.1,-2.9),V(5.05,3.3,-2.9)},{0.08,0.06,0.04},8) m.col=C.woodD K.tube(m,{V(5.45,3.2,-2.9),V(5.5,3.62,-2.9),V(5.9,3.62,-2.9),V(5.95,3.2,-2.9)},0.035,6)
for k=0,2 do m.col=({C.creamD,C.red,C.teal})[k+1] K.lathe(m,CFrame.new(5.35+k*0.22,2.7,-2.2+(k%2)*0.3-0.1)*CFrame.Angles(-math.pi/2,0,0),{{0,0},{0.12,0},{0.14,0.3},{0.11,0.3},{0.1,0.06},{0,0.06}},12) end
I.col(Cm,"LockerBox",CFrame.new(5.85,1.35,-4),V(2,2.7,4.3))

------------------------------------------------ ladder to the sail and hatch above it
K.T=nil I.ladder(m,5.0,-14.75,V(0,0,-1),9.8)
m.col=C.brass K.lathe(m,CFrame.new(4.4,9.78,-15.9)*CFrame.Angles(math.pi/2,0,0),{{1.2,-0.1},{1.2,0.08},{1.05,0.16},{0.92,0.12}},28) m.col=C.steelD K.lathe(m,CFrame.new(4.4,9.78,-15.9)*CFrame.Angles(math.pi/2,0,0),{{0.92,0.06},{0.5,0.14},{0,0.16}},24) I.valve(m,V(4.4,9.4,-15.9),V(0,-1,0),0.5)
-- port side by the sonar: tube rack with rolled charts, periscope housing, junction boxes
m.col=C.woodD K.box(m,CFrame.new(-7.35,1.2,-16.0),V(1.3,2.4,2.4),0.06) for k=0,5 do m.col=k%3==1 and C.canvas or C.paper K.tube(m,{V(-7.6+(k%2)*0.45,2.2,-16.8+k*0.32),V(-7.7+(k%2)*0.5,3.5+(k%3)*0.25,-16.8+k*0.33)},0.13,8) end
m.col=C.steelD K.lathe(m,CFrame.new(-3.4,0,-26.4)*I.y,{{0.55,6.1},{0.55,9.9}},18) m.col=C.brass for _,y in {6.1,7.4,9.6} do K.torus(m,CFrame.new(-3.4,y,-26.4)*CFrame.Angles(math.pi/2,0,0),0.56,0.07,20,6) end
m.col=C.steel K.lathe(m,CFrame.new(-3.4,0,-26.4)*I.y,{{0.38,5.1},{0.42,5.2},{0.42,6.1}},16,"s") m.col=C.black K.box(m,CFrame.new(-3.4,5.65,-26.05),V(0.6,0.42,0.5),0.08) for _,e in {-0.16,0.16} do K.lathe(m,CFrame.new(-3.4+e,5.65,-25.8),{{0.12,-0.1},{0.13,0.12},{0,0.06}},10) end
m.col=C.brass for _,e in {-1,1} do K.tube(m,{V(-3.4+e*0.4,5.4,-26.4),V(-3.4+e*0.95,5.35,-26.4)},0.06,6) m.col=C.leather K.tube(m,{V(-3.4+e*0.95,5.35,-26.4),V(-3.4+e*1.2,5.35,-26.4)},0.09,8) m.col=C.brass end
for k=0,1 do m.col=C.steelD K.box(m,CFrame.new(7.95,6.7,-24.3+k*1.3),V(0.45,0.9,1.0),0.08) m.col=C.brass K.box(m,CFrame.new(7.7,6.7,-24.3+k*1.3),V(0.05,0.3,0.6),0.02) m.col=k==0 and C.red or C.black K.tube(m,{V(7.9,7.15,-24.3+k*1.3),V(7.6,7.9,-24.2+k*1.3),V(6.9,8.7,-24.2+k*1.3)},0.06,6) end
-- ship clock and bell on the wall by the door
I.dial(m,Cm,"DialClock",V(-3.2,6.6,-14.32),V(0,0,-1),0.5,I.R.atm)
m.col=C.brass K.lathe(m,CFrame.new(3.0,6.6,-14.9)*I.y,{{0,0.45},{0.12,0.42},{0.2,0.25},{0.26,0},{0.4,-0.2},{0.36,-0.2},{0.2,0.0},{0,0.3}},18) K.tube(m,{V(3.0,7.0,-14.9),V(3.0,7.2,-14.9),V(3.0,7.2,-14.3)},0.05,6) m.col=C.canvas K.tube(m,{V(3.0,6.6,-14.9),V(3.0,5.9,-14.9)},0.03,5)
-- fire axe
m.col=C.red K.box(m,CFrame.new(8.05,5.3,-16.0),V(0.12,2.3,1.1),0.04) m.col=C.wood K.tube(m,{V(7.9,4.3,-16.0),V(7.9,6.2,-16.0)},0.06,6) m.col=C.chrome K.box(m,CFrame.new(7.88,6.1,-15.8),V(0.1,0.35,0.6),0.04)
I.col(Cm,"TubeRackBox",CFrame.new(-7.35,1.4,-16),V(1.4,2.8,2.4))
out[1]=I.part(m,"BridgeMetal",Enum.Material.Metal) out[2]=I.part(wood,"BridgeWood",Enum.Material.Wood)
I.pic(Cm,"PosterQuiet",F(V(-7.3,5.4,-36.28),V(0,0,1)),1.6,2.24,I.R.quiet)
I.text(Cm,"SignToLiving",F(V(0,8.05,-14.3),V(0,0,-1)),2.6,0.5,"ЖИЛОЙ ОТСЕК")
return table.concat(out," ")
