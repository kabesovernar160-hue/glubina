local K=shared.SubKit local V=Vector3.new local out={} local E=16.4
local function rep(n,t) table.insert(out,n..":"..t) end
local steel={Color=Color3.fromRGB(78,88,96),Material=Enum.Material.Metal}
local function wear(p,n) return math.clamp(0.82+K.noise(p,0.5)*0.35+(n.Y)*0.12,0.2,1) end
K.wear=wear K.steel=steel
-- airfoil half width for s 0..1
function K.foil(s) if s<0.3 then return math.sqrt(math.max(0,1-((0.3-s)/0.3)^2)) elseif s<0.52 then return 1 else return 1-((s-0.52)/0.48)^1.8*0.93 end end
-- closed foil ring; pt(chord s, side x)->Vector3
function K.foilRing(ss,w,pt) local r={} for _,s in ss do table.insert(r,pt(s,K.foil(s)*w)) end for i=#ss,1,-1 do local s=ss[i] if K.foil(s)*w>0.001 or i<#ss then if not (i==1 and K.foil(s)==0) then table.insert(r,pt(s,-K.foil(s)*w)) end end end return r end

-- FRAMES: hull rings with bolts, nose collar, dome cage, nozzle, keel, skids
local m=K.new()
for _,z in K.frames do
	local r=K.R(z)
	K.lathe(m,CFrame.new(0,K.CY(z),z),{{r-0.2,-0.45},{r+0.1,-0.42},{r+0.24,-0.28},{r+0.24,0.28},{r+0.1,0.42},{r-0.2,0.45}},48)
end
K.T=K.bow
local ny=6.3
K.lathe(m,CFrame.new(0,ny,-29),{{5.3,1.1},{6.15,0.75},{6.3,0.45},{6.3,-0.35},{6.05,-0.65},{5.0,-0.65},{4.9,-0.5},{4.9,0.9}},48)
for i=0,19 do local a=i/20*2*math.pi K.bolt(m,V(math.cos(a)*5.55,ny+math.sin(a)*5.55,-29.62),V(0,0,-1),0.2) end
-- dome cage: 6 ribs and a front ring
local function dome(r,a,k) return V(math.cos(a)*r*math.cos(k),ny+math.sin(a)*r*math.cos(k),-29.5-3.55*(r/5)*math.sin(k)) end
K.dome=dome
for i=0,5 do local a=(i+0.5)/6*2*math.pi local pts={} for j=0,6 do table.insert(pts,dome(5.06,a,math.rad(j/6*70))) end K.tube(m,pts,0.15,6) end
K.torus(m,CFrame.new(0,ny,-29.5-3.59*math.sin(math.rad(70))),5.06*math.cos(math.rad(70)),0.2,24,6)
K.T=K.stern
-- stern: nozzle around the propeller
K.lathe(m,CFrame.new(0,5,41.2),{{4.85,-1.9},{5.25,-2.1},{5.6,-1.8},{5.62,-0.6},{5.35,1.2},{5.0,2.0},{4.8,2.0},{4.72,0},},48,nil,false,true)
for i=0,3 do local a=math.pi/4+i*math.pi/2 K.box(m,CFrame.new(V(math.cos(a)*3.6,5+math.sin(a)*3.6,39.8))*CFrame.Angles(0,0,a),V(3.2,0.28,1.1),0.08) end
K.lathe(m,CFrame.new(0,5,0),{{2.2,39.5},{2.55,39.7},{2.55,40.4},{1.9,40.7}},24,"e")
K.T=K.stretch
local ks={{-17,0.2,-5.3},{-15,0.8,-6.3},{-12,0.9,-6.75},{18,0.9,-6.75},{22,0.7,-6.0},{27,0.2,-4.2}}
local kr={} for _,k in ks do local z,w,y=k[1],k[2],k[3] local top=5-K.R(z)+0.6 table.insert(kr,{V(-w,top,z),V(w,top,z),V(w,y+0.25,z),V(w*0.6,y,z),V(-w*0.6,y,z),V(-w,y+0.25,z)}) end
K.loft(m,kr,true,"se")
-- landing skids
for _,s in {-1,1} do
	K.tube(m,{V(5*s,-5.2,-16.5),V(5*s,-6.2,-15),V(5*s,-6.7,-13),V(5*s,-6.7,14),V(5*s,-6.2,16),V(5*s,-5.2,17.5)},0.34,8)
	K.T=nil for _,z in {-26,-13,0.5,14,27} do K.tube(m,{V(5*s,-6.7,z),V(4.1*s,-4.2,z)},0.24,6) K.tube(m,{V(5*s,-6.7,z),V(6.2*s,-3.6,z+1.4)},0.18,6) end K.T=K.stretch
end K.T=nil
rep("Frames",K.part(m,"Frames",steel,wear,35))

-- rivets along the frames (separate mesh, light steel)
m=K.new()
for _,z in K.frames do for i=0,31 do local d=i/32*360+5.6 local p=K.H(z,d,0.23) local a=math.rad(d) K.bolt(m,p,V(math.cos(a),math.sin(a),0),0.17) end end
rep("Rivets",K.part(m,"Rivets",{Color=Color3.fromRGB(150,156,158),Material=Enum.Material.Metal},wear,30))

K.T=K.bow
m=K.new() local rings={}
for j=0,8 do local r={} for i=0,31 do table.insert(r,dome(4.98,i/32*2*math.pi,math.rad(j/8*88))) end table.insert(rings,r) end
K.loft(m,rings,true,"e")
rep("Glass",K.part(m,"DomeGlass",{Color=Color3.fromRGB(150,220,235),Material=Enum.Material.SmoothPlastic,Transparency=0.78,Reflectance=0.12},nil,60))

-- LINER: tunnel from the dome to the cabin window
m=K.new() rings={}
for _,q in {{-28.6,4.95,4.95,6.3},{-26.5,4.9,4.5,6.2},{-24,4.7,3.4,6.0},{-21.1,4.45,2.6,5.8}} do local r={} for i=0,31 do local a=i/32*2*math.pi table.insert(r,V(math.cos(a)*q[2],q[4]+math.sin(a)*q[3],q[1])) end table.insert(rings,r) end
K.loft(m,rings,true,nil,true)
rep("Liner",K.part(m,"NoseLiner",{Color=Color3.fromRGB(96,82,64),Material=Enum.Material.Metal},function(p) return math.clamp(1-( -21.1-16.4-p.Z)/7.5*0.55,0.2,1) end,60))
K.T=nil return table.concat(out," ")
