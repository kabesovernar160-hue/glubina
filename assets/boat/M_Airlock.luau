local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C=I.C local C3=Color3.fromRGB local F=CFrame.lookAlong local S=workspace.Submarine local out={} local W=I.W local D=I.D local Y=I.y K.T=nil
local function bx(M,col,x,y,z,sx,sy,sz,b,r) M.col=col K.box(M,CFrame.new(x,y,z)*(r or CFrame.identity),V(sx,sy,sz),b) end
I.room="Airlock"
local P=S.DiverPost local R=V(1,0,0)
local m=I.new() local cloth=I.new() K.T=CFrame.new(-W,0,D)
------------------------------------------------------------------ suit in an open locker, bay z = 8.5..13.5
local Z=11
m.col=C.tealD K.box(m,CFrame.new(-6.6,3.4,Z),V(0.3,6.6,3.6),0.05) m.col=C.teal for _,s in {-1,1} do K.box(m,CFrame.new(-5.95,3.4,Z+s*1.75),V(1.5,6.6,0.14),0.04) end K.box(m,CFrame.new(-5.95,6.75,Z),V(1.6,0.16,3.7),0.04) K.box(m,CFrame.new(-5.95,0.18,Z),V(1.6,0.36,3.7),0.05)
m.col=C.brass K.tube(m,{V(-5.18,0.36,Z-1.75),V(-5.18,6.7,Z-1.75)},0.05,6) K.tube(m,{V(-5.18,0.36,Z+1.75),V(-5.18,6.7,Z+1.75)},0.05,6) K.tube(m,{V(-5.6,6.45,Z-1.7),V(-5.6,6.45,Z+1.7)},0.05,6)
local X=-5.75
-- torso: stacked soft ovals
local function oval(y,rx,rz,x) local r={} for j=0,19 do local a=j/20*2*math.pi table.insert(r,V((x or X)+math.cos(a)*rx,y,Z+math.sin(a)*rz)) end return r end
cloth.col=C.canvas K.loft(cloth,{oval(2.35,0.38,0.62),oval(2.6,0.46,0.7),oval(3.1,0.44,0.66),oval(3.3,0.41,0.62),oval(3.8,0.46,0.72),oval(4.3,0.44,0.78),oval(4.6,0.36,0.66),oval(4.75,0.28,0.45)},true,"se")
for _,s in {-1,1} do
	K.tube(cloth,{V(X,2.55,Z+s*0.33),V(X+0.02,1.9,Z+s*0.36),V(X+0.05,1.4,Z+s*0.38),V(X,1.15,Z+s*0.38),V(X+0.02,0.85,Z+s*0.38)},{0.34,0.33,0.28,0.31,0.27},12)
	K.tube(cloth,{V(X,4.45,Z+s*0.62),V(X+0.02,4.1,Z+s*0.98),V(X+0.08,3.5,Z+s*1.12),V(X+0.14,3.2,Z+s*1.12),V(X+0.2,2.75,Z+s*1.08)},{0.26,0.27,0.23,0.26,0.2},12)
	m.col=C.brass K.lathe(m,F(V(X+0.2,2.75,Z+s*1.08),V(0.1,-1,0)),{{0,-0.05},{0.22,-0.05},{0.22,0.08},{0,0.08}},14)
	cloth.col=C.rubber K.lathe(cloth,F(V(X+0.22,2.62,Z+s*1.08),V(0.1,-1,0)),{{0,0},{0.19,0},{0.24,0.2},{0.2,0.42},{0,0.5}},12) cloth.col=C.canvas
	m.col=C.steelD K.box(m,CFrame.new(X+0.14,0.62,Z+s*0.38),V(0.95,0.5,0.52),0.14) m.col=C.brass K.box(m,CFrame.new(X+0.52,0.58,Z+s*0.38),V(0.24,0.34,0.54),0.08)
	cloth.col=C.leather K.tube(cloth,{V(X+0.3,0.75,Z+s*0.38-0.27),V(X+0.32,0.92,Z+s*0.38),V(X+0.3,0.75,Z+s*0.38+0.27)},0.05,5) cloth.col=C.canvas
end
cloth.col=C.leather K.loft(cloth,{oval(3.12,0.5,0.72),oval(3.32,0.48,0.7)},true,"se") m.col=C.brass K.box(m,CFrame.new(X+0.5,3.22,Z),V(0.08,0.26,0.34),0.03)
for _,s in {-1,1} do m.col=C.steelD K.box(m,CFrame.new(X+0.5,3.2,Z+s*0.42),V(0.18,0.42,0.3),0.05) end
-- brass collar and helmet
m.col=C.brass K.lathe(m,CFrame.new(X,4.55,Z)*CFrame.Angles(-math.pi/2,0,0),{{0.72,0},{0.74,0.1},{0.55,0.3},{0.44,0.38},{0.44,0.5}},24) for j=0,11 do local a=j/12*2*math.pi K.bolt(m,V(X+math.cos(a)*0.64,4.72,Z+math.sin(a)*0.64),V(0,1,0),0.05) end
local hc=V(X,5.62,Z) local prof={} for i=0,12 do local a=-1.12+i/12*(math.pi/2+1.12) table.insert(prof,{math.cos(a)*0.72,math.sin(a)*0.74}) end K.lathe(m,CFrame.new(hc)*CFrame.Angles(-math.pi/2,0,0),prof,28) K.torus(m,CFrame.new(X,5.0,Z)*CFrame.Angles(math.pi/2,0,0),0.47,0.07,24,6)
for _,d in {V(1,0.02,0),V(0.25,0.02,0.97),V(0.25,0.02,-0.97)} do local n=d.Unit local big=d.X>0.9 local r=big and 0.36 or 0.25 local cf=F(hc+n*0.62,-n) m.col=C.brass K.lathe(m,cf,{{r+0.09,-0.1},{r+0.09,0.12},{r+0.02,0.17},{r-0.02,0.1}},20) m.col=C3(24,44,50) K.lathe(m,cf,{{0,0},{r,0},{r,0.09},{r*0.6,0.13},{0,0.15}},20) m.col=C.brassD for q=-1,1 do K.tube(m,{cf*V(q*r*0.5,-r*0.95,0.17),cf*V(q*r*0.5,r*0.95,0.17)},0.022,4) end end
m.col=C.brass K.lathe(m,CFrame.new(X-0.1,6.3,Z)*CFrame.Angles(-math.pi/2,0,0),{{0.13,0},{0.13,0.14},{0,0.16}},10)
cloth.col=C.rubber local hose={} for i=0,20 do local t=i/20 table.insert(hose,V(X-0.45+0.1*math.sin(t*9),6.2-t*4.8,Z+0.55+math.sin(t*math.pi)*0.75)) end K.tube(cloth,hose,0.07,8)
I.col(P,"LockerBox",CFrame.new(-6.05,3.4,Z),V(1.6,6.8,3.7)) I.pic(P,"SignDiver",F(V(-5.6,7.15,Z),V(0.97,-0.25,0)),2.6,0.53,I.R.diver)
------------------------------------------------------------------ oxygen tanks, bay z = 13.5..18.5
for k=0,2 do local z=14.75+k*1.05 m.col=k==1 and C.creamD or C.orange K.lathe(m,CFrame.new(-6.1,0.25,z)*CFrame.Angles(-math.pi/2,0,0),{{0,0},{0.4,0.02},{0.46,0.12},{0.46,3.3},{0.38,3.62},{0.15,3.8},{0.15,3.95},{0,3.95}},20)
	m.col=C.brass K.lathe(m,CFrame.new(-6.1,4.15,z)*CFrame.Angles(-math.pi/2,0,0),{{0,0},{0.12,0},{0.12,0.3},{0,0.32}},10) K.tube(m,{V(-6.1,4.3,z),V(-5.75,4.3,z)},0.06,6) K.torus(m,F(V(-5.72,4.3,z),R),0.16,0.035,14,5) K.tube(m,{V(-6.1,4.4,z),V(-6.1,5.0,z),V(-6.5,5.2,z)},0.045,6) end
m.col=C.brass K.tube(m,{V(-6.5,5.2,14.4),V(-6.5,5.2,17.2)},0.08,8) m.col=C.steelD for _,y in {1.2,2.9} do K.box(m,CFrame.new(-5.66,y,15.8),V(0.07,0.22,3.3),0.02) K.box(m,CFrame.new(-6.1,y,14.2),V(0.9,0.22,0.08)) K.box(m,CFrame.new(-6.1,y,17.4),V(0.9,0.22,0.08)) end K.box(m,CFrame.new(-6.0,0.13,15.8),V(1.3,0.24,3.4),0.04)
I.dial(m,P,"DialTanks",V(-6.7,5.95,15.8),R,0.42,I.R.o2)
I.col(P,"TankBox",CFrame.new(-6.1,2.2,15.8),V(1.2,4.4,3.4))
K.T=CFrame.new(W,0,27.5+6.1)*CFrame.Angles(0,math.pi,0)
local wood=I.new() for k=0,3 do local t=0.9+(k%2)*0.12 wood.col=Color3.new(C.wood.R*t,C.wood.G*t,C.wood.B*t) K.box(wood,CFrame.new(-6.3+k*0.42,1.62,6.1),V(0.38,0.12,4.0),0.03) end
m.col=C.steelD for _,z in {4.6,7.6} do K.box(m,CFrame.new(-5.7,1.5,z),V(1.7,0.1,0.14)) K.tube(m,{V(-5.0,1.48,z),V(-5.0,0.05,z)},0.06,6) K.tube(m,{V(-6.2,1.48,z),V(-6.0,0.05,z)},0.06,6) end
-- scanner, wound rope, lamp
m.col=C.orange K.box(m,CFrame.new(-5.7,1.92,5.0)*CFrame.Angles(0,0.3,0),V(0.7,0.4,1.0),0.09) m.col=C.black K.lathe(m,F(V(-5.72,1.98,4.45),V(0.3,0,-1)),{{0.13,0},{0.18,0.35},{0.14,0.36},{0,0.25}},12) K.tube(m,{V(-5.8,2.1,4.75),V(-5.75,2.42,4.9),V(-5.65,2.42,5.2),V(-5.6,2.1,5.3)},0.05,6)
I.neon(P,"ScannerScreen",Enum.PartType.Block,CFrame.new(-5.34,1.95,5.1)*CFrame.Angles(0,0.3,0),V(0.03,0.22,0.42),C3(40,110,130))
cloth.col=C.canvas for k=0,3 do K.torus(cloth,CFrame.new(-5.7,1.74+k*0.1,7.3)*CFrame.Angles(math.pi/2,0,0),0.42-(k%2)*0.05,0.065,20,5) end
-- coat hooks with a towel and a life ring
m.col=C.brass for _,z in {4.2,7.9} do K.tube(m,{V(-6.8,6.9,z),V(-6.35,6.9,z),V(-6.3,7.05,z)},0.035,6) end
I.col(P,"BenchBox",CFrame.new(-5.7,0.84,6.1),V(1.7,1.68,4))
K.T=CFrame.new(W,0,D)
for k,r in {0.85,0.7} do local cf=CFrame.new(6.05-k*0.16,0.86,17.4+k*0.35)*CFrame.Angles(0,math.pi/2,0)*CFrame.Angles(-0.28,0,0) m.col=k==1 and C.steel or C.orange K.lathe(m,cf,{{0,-0.05},{r,-0.05},{r,0.03},{r-0.1,0.07},{0,0.07}},20) m.col=C.brass for q=0,5 do local a=q/6*2*math.pi K.bolt(m,cf*V(math.cos(a)*(r-0.17),math.sin(a)*(r-0.17),-0.06),cf:VectorToWorldSpace(V(0,0,-1)),0.06) end end
local tb=CFrame.new(3.9,0.42,18.7)*CFrame.Angles(0,0.25,0) m.col=C.red K.box(m,tb,V(1.7,0.6,0.8),0.07) K.box(m,tb*CFrame.new(0,0.38,0),V(1.6,0.2,0.7),0.07) m.col=C.brass K.tube(m,{tb*V(-0.4,0.48,0),tb*V(-0.4,0.68,0),tb*V(0.4,0.68,0),tb*V(0.4,0.48,0)},0.045,6) for _,x in {-0.5,0.5} do K.box(m,tb*CFrame.new(x,0.28,-0.42),V(0.18,0.26,0.06),0.02) end
I.col(P,"ToolBox",tb,V(1.7,1,0.8))
K.T=nil

out[1]=I.part(m,"DiveMetal",Enum.Material.Metal) out[2]=I.part(cloth,"DiveCloth",Enum.Material.Fabric) out[3]=I.part(wood,"DiveWood",Enum.Material.Wood) I.pic(P,"SignAirlock",F(V(0,7.4,36.26),V(0,0,-1)),2.3,0.47,I.R.airlock)
------------------------------------------------ mini submarine station: console, winch counter, hatch and ladder
local M=I.post("MiniSubPost") for _,c in M:GetChildren() do c:Destroy() end m=I.new() local L=V(-1,0,0) local z=32.4
local function pr(q) return {V(8.2,0,q),V(6.5,0,q),V(6.4,0.35,q),V(6.1,2.5,q),V(5.85,2.7,q),V(5.85,2.88,q),V(6.1,2.95,q),V(7.2,3.5,q),V(8.2,3.5,q)} end m.col=function(p) return p.Y<0.3 and C.black or C.orange end K.loft(m,{pr(z-1.7),pr(z+1.7)},true,"se") m.col=C.brass K.tube(m,{V(5.84,2.79,z-1.7),V(5.84,2.79,z+1.7)},0.06,6)
bx(m,C.steelD,7.75,5.3,z-0.55,0.9,2.0,2.1,0.12) bx(m,C.brass,7.28,5.3,z-0.55,0.08,1.6,1.7,0.05) local sc=I.neon(M,"MiniSubScreen",Enum.PartType.Block,CFrame.new(7.23,5.3,z-0.55),V(0.04,1.4,1.5),C3(12,44,56)) local pl=Instance.new("PointLight") pl.Color=C3(90,200,230) pl.Range=7 pl.Brightness=0.8 pl.Parent=sc
I.text(M,"MiniSubStatus",F(V(7.2,5.3,z-0.55),L),1.36,1.2,"МИНИ-ЛОДКА\nВ ДОКЕ\nТРОС 0 м",C3(120,220,235),Font.new("rbxasset://fonts/families/RobotoMono.json",Enum.FontWeight.Medium))
local N=V(-0.447,0.894,0).Unit local U=V(0.894,0.447,0) local function on(q,t) return V(6.1,2.95,z+q):Lerp(V(7.2,3.5,z+q),t) end
m.col=C.black K.lathe(m,F(on(-0.6,0.45),-N,V(0,0,1)),{{0.3,0},{0.3,0.06},{0.16,0.16},{0.08,0.2}},14) m.col=C.steelD K.tube(m,{on(-0.6,0.45)+N*0.15,on(-0.6,0.45)+N*0.75+V(0.05,0,0.06)},{0.05,0.06},6) m.col=C.red K.lathe(m,F(on(-0.6,0.45)+N*0.8,N,V(0,0,1)),{{0,-0.16},{0.11,-0.1},{0.13,0.02},{0.08,0.12},{0,0.14}},10)
for q=0,3 do I.toggle(m,on(0.0+q*0.24,0.25),N,V(0,0,q%2==0 and 0.5 or -0.5)) end I.knob(m,on(0.05,0.65),N,0.13,C.red) I.knob(m,on(0.45,0.65),N,0.13) I.dial(m,M,"DialCable",on(1.2,0.5),N,0.4,I.R.charge,U)
-- winch brake lever
bx(m,C.steelD,7.8,5.2,z+1.15,0.5,1.8,0.8,0.08) bx(m,C.black,7.53,5.2,z+1.15,0.06,1.4,0.16) m.col=C.chrome K.tube(m,{V(7.5,5.0,z+1.15),V(6.9,5.5,z+1.15)},{0.06,0.05},6) m.col=C.red K.lathe(m,F(V(6.86,5.53,z+1.15),V(0,0,1)),{{0,-0.22},{0.09,-0.2},{0.11,0},{0.09,0.2},{0,0.22}},10) I.text(M,"SignWinch",F(V(7.52,6.35,z+1.15),L),1.0,0.3,"ЛЕБЁДКА")
bx(m,C.steelD,7.75,7.0,z-0.2,0.1,0.5,3.0,0.04) I.text(M,"SignMiniSub",F(V(7.66,7.0,z-0.2),L),2.8,0.44,"МИНИ-ПОДЛОДКА")
for q=0,2 do I.neon(M,"MiniSubLamp"..(q+1),Enum.PartType.Ball,CFrame.new(on(-1.3+q*0.0,0.2+q*0.3)+N*0.03),V(0.15,0.15,0.15),({C3(200,60,30),C3(215,120,40),C3(60,150,90)})[q+1]) end
-- ladder and ceiling hatch
I.ladder(m,5.4,22.75,V(0,0,1),9.8) local h=B.hatch local hf=CFrame.new(h.X,9.78,h.Z+0.35)*CFrame.Angles(math.pi/2,0,0) m.col=C.orange K.lathe(m,hf,{{1.35,-0.1},{1.35,0.1},{1.2,0.22},{1.02,0.18},{1.02,0.02}},30) for q=0,11 do local a=q/12*2*math.pi K.bolt(m,hf*V(math.cos(a)*1.22,math.sin(a)*1.22,0.2),V(0,-1,0),0.07) end m.col=C.steel K.lathe(m,hf,{{1.0,0.06},{0.6,0.2},{0,0.24}},24) I.valve(m,V(h.X,9.25,h.Z+0.35),V(0,-1,0),0.55) m.col=C.brass K.tube(m,{V(h.X,9.7,h.Z+0.35),V(h.X,9.25,h.Z+0.35)},0.08,6)
bx(m,C.steelD,2.6,8.05,22.36,1.7,0.5,0.06,0.03) I.text(M,"SignHatch",F(V(2.6,8.05,22.42),V(0,0,1)),1.6,0.44,"К МИНИ-ЛОДКЕ")
-- cable reel on the port wall by the door, drain grid, wet floor marks, wall hoses
m.col=C.steelD for _,s in {-1,1} do K.lathe(m,F(V(-7.5+s*0.32,2.0,23.9),V(1,0,0)),{{0.0,-0.05},{1.05,-0.05},{1.1,0},{1.05,0.05},{0,0.05}},22) end m.col=C.orange for q=0,2 do K.torus(m,F(V(-7.66+q*0.17,2.0,23.9),V(1,0,0)),0.72,0.1,20,5) end m.col=C.steelD K.box(m,CFrame.new(-7.5,0.6,23.9),V(1.1,1.2,0.3),0.05) m.col=C.orange K.tube(m,{V(-7.4,1.3,23.9),V(-6.8,0.4,24.0),V(-6.0,0.1,24.4),V(-5.6,0.1,25.0)},0.09,6)
bx(m,C.black,0,0.02,34.3,2.6,0.04,1.6) for q=0,7 do bx(m,C.steel,-1.15+q*0.33,0.05,34.3,0.09,0.05,1.55) end
for q=0,7 do bx(m,q%2==0 and C.orange or C.black,-1.75+q*0.5,0.03,33.2,0.5,0.03,0.3) end
m.col=C.creamD K.tube(m,{V(3.6,9.6,34.4),V(3.6,8.6,34.4),V(3.6,8.3,34.2)},0.1,8) m.col=C.brass K.lathe(m,CFrame.new(3.6,8.2,34.1)*Y,{{0,0.25},{0.1,0.2},{0.4,0},{0,-0.02}},14)
I.col(M,"MiniSubDeskBox",CFrame.new(7.0,1.75,z),V(2.4,3.5,3.4)) I.col(M,"ReelBox",CFrame.new(-7.5,1.5,23.9),V(1.1,3,2.2))
out[4]=I.part(m,"MiniSubStation",Enum.Material.Metal)
I.text(M,"SignToEngine",F(V(-3.8,8.05,22.3),V(0,0,1)),2.4,0.5,"МАШИННОЕ") I.pic(P,"PosterLeak",F(V(-5.9,5.6,36.27),V(0,0,-1)),1.4,1.96,I.R.leak)
return table.concat(out," ")
