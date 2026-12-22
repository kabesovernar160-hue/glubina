local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C=I.C local C3=Color3.fromRGB local F=CFrame.lookAlong local S=workspace.Submarine local out={}
local D=I.D local W=I.W
I.room="Bridge" K.T=CFrame.new(0,0,-D)
do local m=I.new() local function wring(o,z) local r={} for _,p in I.rrect(0,5.75,3.95+o,2.2+o,0.9+o,8) do table.insert(r,V(p.X,p.Y,z)) end return r end
m.col=C.brass local rs={wring(0.5,-19.95),wring(0.5,-19.74),wring(0.42,-19.66),wring(0.12,-19.62),wring(0,-19.72)} K.loft(m,rs,true,nil,true) K.loft(m,rs,true,nil,false) m.col=C.steelD I.patch(m,{wring(0,-19.72),wring(0,-20.55)},V(0,5.75,-20.1),true)
out[1]=I.part(m,"WindowFrame",Enum.Material.Metal)
 end
do local P=S.DriverPost local m=I.new()
local function cz(x) return 0.9*(x/5.2)^2 end
local rings={} for i=0,16 do local x=-5.2+10.4*i/16 local c=cz(x) table.insert(rings,{V(x,0,-19.95),V(x,0,-18+c),V(x,0.35,-17.9+c),V(x,2.4,-17.5+c),V(x,2.6,-17.05+c),V(x,2.78,-17+c),V(x,2.85,-17.2+c),V(x,3.42,-18.9+c*0.5),V(x,3.42,-19.95)}) end
m.col=function(p) return p.Y<0.36 and C.black or C.teal end K.loft(m,rings,true,"se")
local lip={} for i=0,20 do local x=-5.2+10.4*i/20 table.insert(lip,V(x,2.7,-16.99+cz(x))) end m.col=C.brass K.tube(m,lip,0.075,8)
local N=V(0,0.949,0.318) local U=V(0,0.318,-0.949)
local function on(x,t) local c=cz(x) local a,b=V(x,2.85,-17.2+c),V(x,3.42,-18.9+c*0.5) return a:Lerp(b,t) end
-- front doors with louvers
for _,x in {-3.5,-1.2,1.2,3.5} do local z=-17.71+cz(x) local cf=CFrame.new(x,1.35,z)*CFrame.Angles(math.rad(11),0,0) m.col=C.tealD K.box(m,cf,V(1.9,1.5,0.1),0.04) m.col=C.steelD for k=0,3 do K.box(m,cf*CFrame.new(0,-0.45+k*0.2,0.06)*CFrame.Angles(math.rad(25),0,0),V(1.3,0.1,0.04)) end m.col=C.brass K.box(m,cf*CFrame.new(0.7,0.5,0.09),V(0.12,0.3,0.1),0.03) end
I.dial(m,P,"DialPressure",on(-3.9,0.5),N,0.5,I.R.atm,U) I.dial(m,P,"DialTemp",on(-2.6,0.5),N,0.5,I.R.temp,U) I.dial(m,P,"DialCharge",on(2.6,0.5),N,0.5,I.R.charge,U) I.dial(m,P,"DialOxygen",on(3.9,0.5),N,0.5,I.R.o2,U)
for _,s in {-1,1} do for k=0,3 do I.toggle(m,on(s*(1.05+k*0.26),0.22),N,V(0,0,k%2==0 and 0.6 or -0.6)) end for k=0,2 do I.knob(m,on(s*(1.1+k*0.36),0.55),N,0.11,k==1 and C.red or C.brass) end end
-- steering compass in the middle
m.col=C.brass K.lathe(m,CFrame.new(on(0,0.62))*CFrame.Angles(-math.pi/2,0,0),{{0.52,-0.1},{0.52,0.25},{0.44,0.32},{0.4,0.3}},24) m.col=C.paper K.lathe(m,CFrame.new(on(0,0.62))*CFrame.Angles(-math.pi/2,0,0),{{0.41,0.27},{0,0.27}},24)
m.col=C.red K.box(m,CFrame.new(on(0,0.62)+V(0,0.29,-0.14)),V(0.07,0.03,0.28)) m.col=C.black K.box(m,CFrame.new(on(0,0.62)+V(0,0.29,0.14)),V(0.07,0.03,0.28))
-- telegraph pedestal
local tp=V(2.75,3.35,-15.35) local tn=V(-0.62,0.3,0.72).Unit
m.col=C.steelD K.lathe(m,CFrame.new(tp.X,0,tp.Z)*CFrame.Angles(-math.pi/2,0,0),{{0.6,0},{0.6,0.12},{0.45,0.25},{0.24,0.45},{0.2,1.9},{0.3,2.4},{0.34,2.8}},18) m.col=C.brass K.torus(m,CFrame.new(tp.X,0.5,tp.Z)*CFrame.Angles(math.pi/2,0,0),0.24,0.06,18,6)
local tf=F(tp,-tn) K.lathe(m,tf,{{0,-0.3},{0.7,-0.3},{0.86,-0.18},{0.86,0.05},{0.8,0.09}},28)
I.pic(P,"TelegraphFace",F(tp+tn*0.1,tn),1.76,1.76,{400,0,420,420},I.ATLAS)
m.col=C.chrome local h=tp+tn*0.14 local up=F(h,tn).UpVector K.lathe(m,F(h,-tn),{{0.2,-0.02},{0.2,0.08},{0,0.1}},14) K.tube(m,{h+tn*0.05,h+tn*0.12+up*1.0},{0.06,0.04},8) m.col=C.red K.lathe(m,CFrame.lookAlong(h+tn*0.12+up*1.08,up,tn),{{0,-0.13},{0.09,-0.09},{0.13,0},{0.09,0.09},{0,0.13}},12)
-- column and seat base
m.col=C.steelD K.tube(m,{V(0,2.6,-17.5),V(0,3.25,-16.95),V(0,3.62,-16.6)},{0.2,0.15,0.12},12)
K.lathe(m,CFrame.new(0,0,-14.4)*CFrame.Angles(-math.pi/2,0,0),{{0.95,0},{0.95,0.12},{0.5,0.22},{0.2,0.4},{0.17,1.2},{0.5,1.4}},18)
for _,s in {-1,1} do m.col=C.steelD K.tube(m,{V(s*0.9,1.4,-14),V(s*1.2,1.6,-13.7),V(s*1.22,2.65,-13.7),V(s*1.2,2.72,-14.0),V(s*1.18,2.72,-15)},0.06,8) end
for k=-3,3 do m.col=C.brass K.bolt(m,V(k*0.3,1.66,-15.42),V(0,0,-1),0.045) end
out[1]=I.part(m,"HelmMetal",Enum.Material.Metal)
m=I.new() m.col=C.leather K.box(m,CFrame.new(0,1.68,-14.4),V(2.15,0.44,2.05),0.16)
local bc=CFrame.new(0,3.05,-13.28)*CFrame.Angles(math.rad(8),0,0) for k=-1,1 do K.box(m,bc*CFrame.new(k*0.7,0,-0.05+math.abs(k)*-0.08),V(0.72,2.3,0.34),0.13) end K.box(m,bc*CFrame.new(0,1.2,0.02),V(2.05,0.3,0.36),0.12)
for _,s in {-1,1} do K.box(m,CFrame.new(s*1.2,2.8,-14.5),V(0.28,0.16,1.1),0.06) end
out[2]=I.part(m,"SeatLeather",Enum.Material.Fabric)
-- wheel: own part, can turn later
m=I.new() local wn=V(0,0.42,0.91).Unit local wf=F(V(0,3.72,-16.5),wn,Vector3.yAxis)
m.col=C.woodD K.torus(m,wf,0.86,0.085,36,8) m.col=C.chrome for q=0,2 do local a=math.pi/2+q/3*2*math.pi K.tube(m,{wf.Position,wf*V(math.cos(a)*0.84,math.sin(a)*0.84,0)},{0.07,0.045},8) end
m.col=C.brass K.lathe(m,wf,{{0,-0.12},{0.2,-0.1},{0.22,0},{0.2,0.1},{0,0.12}},18) for q=0,2 do local a=math.pi/2+q/3*2*math.pi local c=wf*CFrame.Angles(0,0,a) K.box(m,c*CFrame.new(0.86,0,0),V(0.21,0.24,0.21),0.05) end
out[3]=I.part(m,"HelmWheel",Enum.Material.Metal)
local seat=P.DriverSeat seat.Transparency=1
I.col(P,"ConsoleBox",CFrame.new(0,1.7,-18.6),V(10.4,3.4,2.8)) I.col(P,"PedestalBox",CFrame.new(tp.X,2.1,tp.Z),V(1.1,4.2,1.1))
for i,x in {-2.0,-1.7,1.7,2.0} do local c=({C3(200,60,30),C3(215,120,40),C3(60,150,90),C3(215,120,40)})[i] I.neon(P,"PanelLamp"..i,Enum.PartType.Ball,CFrame.new(on(x,0.88)+N*0.03),V(0.16,0.16,0.16),c) end
local l=I.neon(P,"ConsoleGlow",Enum.PartType.Block,CFrame.new(0,3.9,-18.2),V(0.1,0.1,0.1),C.brass) l.Transparency=1 local pl=Instance.new("PointLight") pl.Color=C3(255,190,120) pl.Brightness=0.7 pl.Range=8 pl.Parent=l
I.pic(P,"SignDriver",F(V(0,8.95,-19.85),V(0,0,1)),2.6,0.53,I.R.driver)
 seat.CFrame=CFrame.new(0,1.65,-14.4-D)*seat.CFrame.Rotation end
K.T=CFrame.new(-W,0,-D)
do local P=S.SonarPost local m=I.new() local Z=-4
local function prof(z) return {V(-6.8,0,z),V(-4.7,0,z),V(-4.6,0.35,z),V(-4.25,2.4,z),V(-3.85,2.6,z),V(-3.85,2.78,z),V(-4.1,2.85,z),V(-5.6,3.4,z),V(-6.8,3.4,z)} end
m.col=function(p) return p.Y<0.36 and C.black or C.teal end K.loft(m,{prof(Z-2.1),prof(Z+2.1)},true,"se")
m.col=C.brass K.tube(m,{V(-3.84,2.69,Z-2.1),V(-3.84,2.69,Z+2.1)},0.07,8)
-- housing with rounded corners
local function hr(x,o) local r={} for _,p in I.rrect(Z,5.35,2.0-o,1.95-o,0.45,5) do table.insert(r,V(x,p.Y,p.X)) end return r end
m.col=C.steel K.loft(m,{hr(-6.8,0),hr(-6.25,0),hr(-6.15,0.1)},true,"se")
local sc=F(V(-6.15,5.35,Z),V(-1,0,0)) m.col=C.brass K.lathe(m,sc,{{1.75,-0.02},{1.75,0.12},{1.68,0.2},{1.5,0.22},{1.42,0.12},{1.42,-0.02}},40) for j=0,11 do local a=(j+0.5)/12*2*math.pi K.bolt(m,sc*V(math.cos(a)*1.6,math.sin(a)*1.6,0.21),V(1,0,0),0.06) end
m.col=C.chrome for _,y in {-1.65,1.65} do for _,z in {-1.7,1.7} do K.bolt(m,V(-6.14,5.35+y,Z+z),V(1,0,0),0.08) end end
local N=V(0.344,0.939,0) local U=V(-0.939,0.344,0) local function on(z,t) return V(-4.1,2.85,Z+z):Lerp(V(-5.6,3.4,Z+z),t) end
I.dial(m,P,"DialLeft",on(1.55,0.55),N,0.38,I.R.charge,U) I.dial(m,P,"DialRight",on(-1.55,0.55),N,0.38,I.R.temp,U)
for k=0,4 do I.toggle(m,on(-0.8+k*0.4,0.2),N,V(k%2==0 and 0.6 or -0.6,0,0)) end for k=0,2 do I.knob(m,on(0.75+k*0-0.0,0.45+k*0.2),N,0.1) end
-- bearing hand wheel
local hw=F(on(-0.15,0.62)+N*0.22,-N,V(0,0,1)) m.col=C.brass K.torus(m,hw,0.4,0.05,24,6) for q=0,3 do local a=q*math.pi/2 K.tube(m,{hw.Position,hw*V(math.cos(a)*0.4,math.sin(a)*0.4,0)},0.03,6) end K.lathe(m,hw,{{0.12,-0.24},{0.1,0.06},{0,0.08}},12) m.col=C.woodD K.lathe(m,F(hw*V(0.4,0,0),N,V(0,0,1)),{{0.06,0},{0.07,0.2},{0,0.24}},8)
-- drawers
for k=0,1 do for _,z in {-1.05,1.05} do local cf=F(V(-4.49+k*0.17,0.95+k*0.85,Z+z),V(-1,0.18,0)) m.col=C.tealD K.box(m,cf,V(1.8,0.7,0.08),0.03) m.col=C.brass K.box(m,cf*CFrame.new(0,0,0.08),V(0.5,0.1,0.1),0.03) end end
-- stool
m.col=C.steelD K.lathe(m,CFrame.new(-2.7,0,Z)*CFrame.Angles(-math.pi/2,0,0),{{0.7,0},{0.7,0.1},{0.3,0.2},{0.12,0.35},{0.11,1.6},{0.4,1.68}},16) m.col=C.brass K.torus(m,CFrame.new(-2.7,0.75,Z)*CFrame.Angles(math.pi/2,0,0),0.45,0.045,20,6) for q=0,2 do local a=q/3*2*math.pi K.tube(m,{V(-2.7,0.75,Z),V(-2.7+math.cos(a)*0.45,0.75,Z+math.sin(a)*0.45)},0.03,5) end
-- headphones on a hook at the side of the housing
local hp=V(-6.0,5.6,Z+2.25) m.col=C.brass K.tube(m,{V(-6.3,6.15,Z+1.95),V(-6.05,6.15,Z+2.2),V(-6.05,6.25,Z+2.35)},0.04,6) m.col=C.steelD local band={} for i=0,12 do local a=math.pi*i/12 table.insert(band,hp+V(math.cos(a)*0.38,math.sin(a)*0.5,0)) end K.tube(m,band,0.045,6)
m.col=C.rubber for _,s in {-1,1} do K.lathe(m,F(hp+V(s*0.36,-0.12,0),V(s,0,0)),{{0,-0.1},{0.24,-0.08},{0.26,0.04},{0.2,0.12},{0,0.13}},14) end
m.col=C.rubber local cord={} for i=0,14 do local t=i/14 table.insert(cord,hp+V(0.36,-0.35-t*1.75,-t*0.55)+V(math.cos(t*14)*0.07,0,math.sin(t*14)*0.07)) end K.tube(m,cord,0.025,5)
out[2]=I.part(m,"SonarMetal",Enum.Material.Metal)
m=I.new() m.col=C.leather K.lathe(m,CFrame.new(-2.7,1.66,Z)*CFrame.Angles(-math.pi/2,0,0),{{0,0},{0.68,0},{0.76,0.1},{0.74,0.24},{0.6,0.3},{0,0.26}},22) out[3]=I.part(m,"SonarStool",Enum.Material.Fabric)
-- screen: the sonar zone draws on SonarScreen; the grid is only decoration
local s=I.neon(P,"SonarScreen",Enum.PartType.Cylinder,CFrame.new(-6.1,5.35,Z),V(0.06,2.86,2.86),C3(8,46,34)) local pl=Instance.new("PointLight") pl.Color=C3(80,255,170) pl.Brightness=0.9 pl.Range=8 pl.Parent=s
m=I.new() local g=C3(60,190,120) m.col=g local gf=F(V(-6.05,5.35,Z),V(-1,0,0)) for _,r in {0.46,0.92,1.38} do K.torus(m,gf,r,0.012,40,4) end for q=0,5 do local a=q*math.pi/6 local d=V(math.cos(a)*1.38,math.sin(a)*1.38,0) K.tube(m,{gf*d,gf*-d},0.008,4) end
m.col=C3(120,255,170) K.tube(m,{gf.Position,gf*V(0.98,0.97,0.02)},0.022,5) K.lathe(m,gf,{{0.06,0.02},{0,0.04}},10)
out[4]=I.part(m,"SonarGrid",Enum.Material.Neon,{flat=true})
for k,z in {-0.9,-0.5,0.5,0.9} do I.neon(P,"SonarLamp"..k,Enum.PartType.Ball,CFrame.new(on(z,0.9)+N*0.02),V(0.13,0.13,0.13),k==2 and C3(200,60,30) or C3(60,150,90)) end
I.col(P,"DeskBox",CFrame.new(-5.45,1.7,Z),V(2.9,3.4,4.2)) I.col(P,"StoolBox",CFrame.new(-2.7,0.95,Z),V(1.2,1.9,1.2))
I.pic(P,"SignSonar",F(V(-5.9,8.35,Z),V(0.86,-0.5,0)),2.4,0.49,I.R.sonar)
 end
K.T=nil return table.concat(out," ")
