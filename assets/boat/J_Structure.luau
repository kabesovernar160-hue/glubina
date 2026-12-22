local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C=I.C local C3=Color3.fromRGB local F=CFrame.lookAlong local S=workspace.Submarine local out={} local W=I.W local D=I.D K.T=nil
-- main pipes, floor boards, lamp cages, bow and stern fittings
I.room="Structure" local m=I.new() local cx=3.3+W
local function P(side,deg,z,R) local a=math.rad(deg) return V(side*(cx+math.cos(a)*R),6.4+math.sin(a)*R,z) end
local function run(side,deg,R,r,col,z0,z1,fl) m.col=col local pts={} for i=0,6 do table.insert(pts,P(side,deg,z0+(z1-z0)*i/6,R)) end K.tube(m,pts,r,8) for _,z in fl do I.flange(m,CFrame.new(P(side,deg,z,R)),r) end m.col=C.steel for i=1,#B.ribs,2 do local z=B.ribs[i] if z>z0 and z<z1 then K.torus(m,CFrame.new(P(side,deg,z,R)),r+0.02,0.05,10,4) end end end
run(1,32,2.62,0.2,C.red,-36.2,36.2,{-29.4,-14.6,-7,6.6,15,28}) run(1,50,2.6,0.26,C.creamD,-36.2,36.2,{-24.4,-13.3,2.2,12,31}) run(1,66,2.66,0.12,C.brass,-36.2,36.2,{-20,5,21})
run(-1,32,2.62,0.22,C.green,-36.2,36.2,{-31,-15,0.4,10.6,26}) run(-1,68,2.66,0.13,C.brass,-36.2,36.2,{-25,-9.4,7,33})
for k=0,4 do local d=44+k*3.6 m.col=({C.rubber,C.black,C.red,C.rubber,C.orange})[k+1] local pts={} for i=0,28 do local z=-36.2+72.4*i/28 table.insert(pts,P(-1,d,z,2.72-0.05*math.abs(math.sin(i*1.9+k)))) end K.tube(m,pts,0.065,5) end
for z=-34,34,4 do m.col=C.steelD K.box(m,CFrame.new(P(-1,51,z,2.6))*CFrame.Angles(0,0,math.rad(219)),V(0.75,0.05,0.18)) end
out[1]=I.part(m,"Pipes",Enum.Material.Metal)
-- boards
m=I.new() local cuts={-36,-32.9,-27.9,-22.9,-17.9,-14.4} local function boards(z0,z1,x0) for i=0,5 do local x=x0-1.4+i*0.56 local t=0.85+((i*7+math.floor(z0)*3)%5)*0.07 m.col=Color3.new(C.wood.R*t,C.wood.G*t,C.wood.B*t) K.box(m,CFrame.new(x,0.09,(z0+z1)/2),V(0.44,0.08,z1-z0)) end m.col=C.woodD for k=0,2 do K.box(m,CFrame.new(x0,0.03,z0+0.4+(z1-z0-0.8)*k/2),V(3.3,0.05,0.26)) end end
for _,q in {{-32.7,-28.1,0},{-27.7,-23.1,0},{-22.7,-18.1,0},{-17.7,-14.6,0},{-13.4,-9.6,0},{-9.4,-5.1,0},{-4.9,-0.6,0},{22.7,25.1,-2.4},{25.3,29.8,-0.6},{30.0,32.9,0}} do boards(q[1],q[2],q[3]) end
out[2]=I.part(m,"Duckboards",Enum.Material.Wood)
-- carpet in the living room corner is only colour, so it lives with the boards' neighbours: lamp cages next
m=I.new()
for _,q in B.lamps do local lc=F(V(0,9.88,q[1]),V(0,1,0),V(0,0,1)) m.col=C.steelD K.lathe(m,lc,{{0.72,-0.05},{0.72,0.12},{0.6,0.2},{0.5,0.2}},16) lc=lc*CFrame.Angles(0,math.pi,0) m.col=C.brass for k=0,3 do local a=k*math.pi/4 local pts={} for i=0,8 do local t=i/8*math.pi table.insert(pts,lc*V(math.cos(a)*math.cos(t)*0.56,math.sin(a)*math.cos(t)*0.56,0.06+math.sin(t)*0.52)) end K.tube(m,pts,0.028,4) end K.torus(m,lc*CFrame.new(0,0,0.36),0.47,0.028,16,4) end
-- window bolts
K.T=CFrame.new(0,0,-D) m.col=C.brass local bw=I.rrect(0,5.75,4.23,2.48,1.18,3) for i,p in bw do local q=bw[i%#bw+1] K.bolt(m,V(p.X,p.Y,-19.63),V(0,0,1),0.07) if (q-p).Magnitude>1.5 then local n=math.floor((q-p).Magnitude/0.9) for k=1,n-1 do local w=p:Lerp(q,k/n) K.bolt(m,V(w.X,w.Y,-19.63),V(0,0,1),0.07) end end end
-- stern airlock hatch
K.T=CFrame.new(0,0,D) local hc=F(V(0,3.3,19.93),V(0,0,1))*CFrame.Angles(0,math.pi,0) hc=CFrame.new(0,3.3,19.93)*CFrame.Angles(0,math.pi,0) -- +Z looks into the cabin
m.col=C.brass K.lathe(m,hc,{{2.85,-0.02},{2.85,0.2},{2.75,0.3},{2.42,0.3},{2.3,0.2},{2.3,-0.05}},40) for j=0,15 do local a=(j+0.5)/16*2*math.pi K.bolt(m,hc*V(math.cos(a)*2.6,math.sin(a)*2.6,0.3),V(0,0,-1),0.08) end
m.col=C.steel K.lathe(m,hc,{{2.32,0.02},{2.2,0.16},{2.05,0.2},{1.95,0.12},{1.2,0.34},{0.5,0.42},{0,0.43}},36) for j=0,5 do local c=hc*CFrame.Angles(0,0,j/6*2*math.pi+math.pi/6) m.col=C.steelD K.box(m,c*CFrame.new(1.72,0,0.3),V(1.1,0.2,0.16),0.04) m.col=C.brass K.box(m,c*CFrame.new(2.3,0,0.36),V(0.34,0.3,0.16),0.04) end
m.col=C.brassD K.lathe(m,hc,{{0.42,0.4},{0.42,0.55},{0.2,0.6},{0.2,0.95},{0,0.95}},20) m.col=C.steelD K.box(m,CFrame.new(-2.75,3.3,19.7),V(0.5,1.5,0.4),0.08) m.col=C.brass K.tube(m,{V(-2.95,2.5,19.5),V(-2.95,4.1,19.5)},0.12,10)
m.col=C.steelD K.box(m,CFrame.new(0,0.2,19.2),V(3,0.4,0.9),0.05) m.col=C.orange K.box(m,CFrame.new(0,0.41,18.8),V(3,0.04,0.12))
out[3]=I.part(m,"Fittings",Enum.Material.Metal)
m=I.new() m.col=C.red local wc=hc*CFrame.new(0,0,0.9) K.torus(m,wc,0.95,0.085,32,8) for q=0,4 do local a=q/5*2*math.pi K.tube(m,{wc.Position,wc*V(math.cos(a)*0.95,math.sin(a)*0.95,0)},0.055,6) end m.col=C.brass K.lathe(m,wc,{{0.2,-0.1},{0.2,0.1},{0.1,0.16},{0,0.16}},14) I.room="Airlock"
out[4]=I.part(m,"HatchWheel",Enum.Material.Metal) K.T=nil
-- lamps: one light per position, colour by room
local Lg=S.Lights local tmpl=game.ServerStorage.Submarine_v1.Lights local col={Bridge=C3(255,216,176),Living=C3(255,212,164),Engine=C3(255,186,136),Airlock=C3(190,222,232)} local neon={Bridge=C3(232,150,72),Living=C3(232,140,62),Engine=C3(214,96,44),Airlock=C3(150,190,200)}
for _,l in Lg:GetChildren() do if l.Name=="CeilingLamp" or l.Name=="AlarmLamp" then l:Destroy() end end
for _,q in B.lamps do local l=tmpl.CeilingLamp:Clone() l.CFrame=CFrame.new(0,9.62,q[1]) l.Color=neon[q[2]] local p=l.PointLight p.Color=col[q[2]] p.Range=17 p.Brightness=q[2]=="Engine" and 1.05 or 1.1 l:SetAttribute("Room",q[2]) l.Parent=Lg end
for _,q in {{"Bridge",V(-2.9,8.2,-14.6)},{"Living",V(-2.9,8.6,-13.4)},{"Engine",V(-1.2,8.2,21.4)},{"Airlock",V(-3.7,6.3,36.15)}} do local l=tmpl.AlarmLamp:Clone() l.Position=q[2] l:SetAttribute("Room",q[1]) l.Parent=Lg end
for _,l in Lg:GetChildren() do if l.Name=="HeadlightHousing" then l.Position=V(l.Position.X,2.5,-29.2-D) end end
return table.concat(out," ")
