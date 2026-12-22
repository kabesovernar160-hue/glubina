local K=shared.SubKit local V=Vector3.new local out={} local E=16.4
local function rep(n,t) table.insert(out,n..":"..t) end
-- like add, but faces look away from ref (for open patches)
function K.patch(m,rows,ref)
	ref=K.map(ref) local vs,fs={},{} local n=#rows[1]
	for _,r in rows do for _,p in r do table.insert(vs,K.map(p)) end end
	for i=1,#rows-1 do for j=1,n-1 do local a,b,c,d=(i-1)*n+j,(i-1)*n+j+1,i*n+j+1,i*n+j table.insert(fs,{a,b,c}) table.insert(fs,{a,c,d}) end end
	local vol=0 for _,t in fs do vol+=(vs[t[1]]-ref):Dot((vs[t[2]]-ref):Cross(vs[t[3]]-ref)) end
	local o=#m.v for _,p in vs do table.insert(m.v,p) end
	for _,t in fs do if vol<0 then table.insert(m.f,{t[1]+o,t[3]+o,t[2]+o}) else table.insert(m.f,{t[1]+o,t[2]+o,t[3]+o}) end end
end
local brass,glow,dark,light,cream,panels=K.new(),K.new(),K.new(),K.new(),K.new(),K.new()
local function hn(z,deg) local a=math.rad(deg) return V(math.cos(a),math.sin(a),0) end

-- PORTHOLES
K.T=nil for _,z in {-32.8,-24.6,-16.4,-8.2,0,8.2,16.4,24.6,32.8} do for _,d in {9,171} do
	local n=hn(z,d) local cf=CFrame.lookAlong(K.H(z,d,0),-n)
	K.lathe(brass,cf,{{1.75,-0.25},{1.75,0.1},{1.6,0.2},{1.42,0.22},{1.36,0.42},{1.14,0.42},{1.08,0.1}},24)
	K.lathe(glow,cf,{{1.12,0.14},{0.7,0.24},{0.05,0.28}},16,"e")
	for i=0,7 do local a=(i+0.5)/8*2*math.pi K.bolt(brass,cf*V(math.cos(a)*1.59,math.sin(a)*1.59,0.2),n,0.1) end
	-- rain hood
	local pts={} for i=0,6 do local a=math.rad(25+130*i/6) table.insert(pts,cf*V(math.cos(a)*1.5,math.sin(a)*1.5,0.42)) end K.tube(dark,pts,0.13,5)
end end

K.T=K.bow -- HEADLIGHT PODS (match Lights.HeadlightHousing)
for _,s in {-1,1} do
	local c=V(5.5*s,2.5,0)
	K.lathe(dark,CFrame.new(c),{{0.3,-26.6},{0.95,-27},{1.35,-28},{1.45,-29.7},{1.2,-29.75},{1.15,-29.4}},20)
	K.torus(brass,CFrame.new(c+V(0,0,-29.8)),1.4,0.17,24,6)
	for _,x in {-0.55,0.55} do local h=math.sqrt(1.4^2-x*x) K.tube(brass,{c+V(x,-h,-29.85),c+V(x,-h*0.5,-30.15),c+V(x,h*0.5,-30.15),c+V(x,h,-29.85)},0.08,5) end
end

K.T=K.sailT -- SAIL WINDOWS
local function foilPt(y,s,side,off) local z0,l,w=K.sail(y) return V(side*(K.foil(s)*w+off*math.min(1,s*8+0.0)),y,z0+s*l-off*(s<0.12 and 1 or 0)) end
local function strip(m,y0,y1,list,off) -- list of {s,side}
	local rows={} for _,y in {y0,y1} do local r={} for _,q in list do table.insert(r,foilPt(y,q[1],q[2],off)) end table.insert(rows,r) end
	K.patch(m,rows,V(0,(y0+y1)/2,-3))
end
local around={} for _,s in {0.38,0.3,0.24,0.18,0.13,0.085,0.05,0.025,0.008} do table.insert(around,{s,-1}) end table.insert(around,{0,1}) for _,s in {0.008,0.025,0.05,0.085,0.13,0.18,0.24,0.3,0.38} do table.insert(around,{s,1}) end
strip(dark,20.15,21.95,around,0.06)
strip(glow,20.45,21.65,{{0.025,-1},{0.008,-1},{0,1},{0.008,1},{0.025,1}},0.13)
for _,s in {-1,1} do
	strip(glow,20.45,21.65,{{0.045,s},{0.07,s},{0.1,s}},0.12)
	strip(glow,20.45,21.65,{{0.135,s},{0.18,s},{0.22,s}},0.12)
	strip(glow,20.45,21.65,{{0.26,s},{0.31,s},{0.355,s}},0.12)
end

K.T=nil -- ACCESS PANELS on the hull
for _,q in {{-35.3,-34,24,42},{-27.3,-25.8,24,40},{-19.2,-17.6,22,38},{-10.9,-9.4,24,42},{1.6,3.0,26,44},{5.6,7.2,24,38},{13.6,15.4,22,42},{22.2,23.6,24,40},{30,31.8,22,42},{39,41.4,20,40}} do for _,mir in {false,true} do
	local rows={} for i=0,5 do local r={} for j=0,5 do
		local fz=({0,0.08,0.3,0.7,0.92,1})[i+1] local fd=({0,0.06,0.3,0.7,0.94,1})[j+1]
		local d=q[3]+(q[4]-q[3])*fd if mir then d=180-d end
		table.insert(r,K.H(q[1]+(q[2]-q[1])*fz,d,(i==0 or i==5 or j==0 or j==5) and -0.02 or 0.1)) end table.insert(rows,r) end
	K.patch(panels,rows,V(0,5,(q[1]+q[2])/2))
	for _,fz in {0.14,0.86} do for _,fd in {0.12,0.88} do local d=q[3]+(q[4]-q[3])*fd if mir then d=180-d end K.bolt(dark,K.H(q[1]+(q[2]-q[1])*fz,d,0.1),hn(0,d),0.1) end end
end end

K.T=K.sailT -- MASTS
K.tube(dark,{V(0,22.6,-7),V(0,23.4,-7)},{1.5,1.2},14)
K.tube(light,{V(0.55,23,-7.4),V(0.55,26,-7.4),V(0.55,28.6,-7.4)},{0.34,0.3,0.24},10)
K.box(dark,CFrame.new(0.55,28.9,-7.6),V(0.8,0.9,1.5),0.15)
K.lathe(glow,CFrame.new(0.55,28.95,-8.38),{{0.05,-0.06},{0.26,0}},10)
K.tube(light,{V(-0.6,23,-5.8),V(-0.6,26.2,-5.8)},0.38,10)
K.lathe(dark,CFrame.new(-0.6,26.2,-5.8)*CFrame.Angles(-math.pi/2,0,0),{{0.4,-0.2},{0.75,0},{0.7,0.4},{0.3,0.7}},12,"se")
K.tube(light,{V(0,22.6,0.6),V(0,27,0.8),V(0,31.3,1.1)},{0.14,0.09,0.05},6)
-- sail top hatch
K.lathe(brass,CFrame.new(0,22.7,-2.6)*CFrame.Angles(-math.pi/2,0,0),{{1.35,0},{1.35,0.35},{1.1,0.5},{0.1,0.6}},20,"e")
K.torus(dark,CFrame.new(0,23.5,-2.6)*CFrame.Angles(math.pi/2,0,0),0.6,0.09,16,5)
K.tube(dark,{V(-0.6,23.5,-2.6),V(0.6,23.5,-2.6)},0.07,5) K.tube(dark,{V(0,23.5,-3.2),V(0,23.5,-2)},0.07,5) K.tube(dark,{V(0,23.1,-2.6),V(0,23.5,-2.6)},0.12,6)
K.T=nil
-- deck gear in front of the sail: hatch, capstan, bollards
K.lathe(dark,CFrame.new(0,16.3,-28.5)*CFrame.Angles(-math.pi/2,0,0),{{1.7,0},{1.7,0.4},{1.5,0.5}},20,"e") K.lathe(brass,CFrame.new(0,16.7,-28.5)*CFrame.Angles(-math.pi/2,0,0),{{1.4,0},{1.4,0.25},{1.0,0.45},{0.1,0.55}},20,"e")
K.torus(dark,CFrame.new(0,17.6,-28.5)*CFrame.Angles(math.pi/2,0,0),0.65,0.1,16,5) K.tube(dark,{V(-0.65,17.6,-28.5),V(0.65,17.6,-28.5)},0.07,5) K.tube(dark,{V(0,17.1,-28.5),V(0,17.6,-28.5)},0.13,6)
K.lathe(dark,CFrame.new(0,16.3,-33.4)*CFrame.Angles(-math.pi/2,0,0),{{0.8,0},{0.8,0.2},{0.45,0.4},{0.4,1.0},{0.65,1.25},{0.6,1.4},{0,1.45}},16)
for _,q in {{-1.9,-25},{1.9,-25},{-1.9,7.2},{1.9,7.2}} do for _,e in {-0.35,0.35} do K.lathe(dark,CFrame.new(q[1],16.3,q[2]+e)*CFrame.Angles(-math.pi/2,0,0),{{0.2,0},{0.18,0.7},{0.28,0.8},{0.28,0.95},{0,1.0}},10) end end
-- rails: bow, behind the sail, and a cage around the mini submarine dock
local function rail(zs,x) local top,mid={},{} for _,z in zs do table.insert(top,V(x,17.9,z)) table.insert(mid,V(x,17.15,z)) K.tube(light,{V(x,16.2,z),V(x,17.95,z)},0.09,5) end K.tube(light,top,0.08,5) K.tube(light,mid,0.05,4) end
for _,s in {-1,1} do rail({-36.4,-33.6,-30.8,-28,-25.4},2.35*s) rail({0.4,3,5.6,8.2},2.45*s) end
K.tube(light,{V(0,22.6,-19.6),V(0,18.8,-30),V(0,15.95,-39.8)},0.07,5) for _,s in {-1,1} do K.tube(light,{V(s*0.8,22.4,-6.2),V(s*2.3,17.9,8.2)},0.06,5) end
-- PIPES along the hull
for _,d in {56,124} do local pts={} for _,z in {-36,-35.2,0,35.2-0.9,36-0.9} do table.insert(pts,K.H(z,d,math.abs(z)>35 and -0.1 or 0.4)) end K.tube(light,pts,0.17,6)
	for _,z in {-32,-24,-16,-8,0.8,8.8,16,24,32} do K.box(dark,CFrame.lookAlong(K.H(z,d,0.25),hn(0,d)),V(0.7,0.5,0.75),0.08) end end
K.T=K.stern -- RUNGS from the deck down
for _,mir in {false,true} do for i=0,8 do local d=4+i*6.6 local function g(z,o,dd) local e=d if mir then e=180-e end return K.H(z,e,o) end
	K.tube(light,{g(18,-0.05),g(18,0.42),g(19.5,0.42),g(19.5,-0.05)},0.08,5) end end
K.T=nil -- ZINC blocks
for _,z in {-30.5,-22.5,-14.5,-6.5,1.5,9.5,17.5,25.5} do for _,d in {238,302} do K.box(light,CFrame.lookAlong(K.H(z,d,0.12),hn(0,d))*CFrame.Angles(0,0,0),V(0.5,0.5,0.4),0.1) end end
-- TANK flood slots
for _,s in {-1,1} do for i=0,17 do local z=-26.5+i*3.1 local a=math.rad(8) K.box(dark,CFrame.new(s*(8.7+2.33*math.cos(a)),-2+2.33*math.sin(a),z)*CFrame.Angles(0,0,s*a),V(0.12,0.42,1.5)) end end
K.T=K.bow -- SONAR chin dome
K.lathe(cream,CFrame.new(0,-4.7,-20.5)*CFrame.Angles(math.pi/2,0,0),{{1.9,-1.2},{1.9,0.2},{1.7,0.95},{1.15,1.55},{0.1,1.9}},18,"e")
K.torus(dark,CFrame.new(0,-5,-20.5)*CFrame.Angles(math.pi/2,0,0),1.92,0.14,20,5)
-- MANIPULATOR
local j={V(3.6,-3.2,-23.6),V(5.6,-4.6,-26.2),V(4.6,-3.6,-30),V(4.2,-3.9,-31.4)}
K.lathe(dark,CFrame.new(j[1])*CFrame.Angles(0,0.5,0),{{1.1,1.4},{1.1,-0.2},{0.7,-0.7}},14,"e")
for i=1,3 do K.tube(i==3 and dark or light,{j[i],j[i+1]},i==3 and 0.28 or 0.32,8) end
for i=1,3 do K.lathe(brass,CFrame.new(j[i])*CFrame.Angles(0,math.pi/2,0),{{0.15,-0.62},{0.52,-0.5},{0.55,0.5},{0.15,0.62}},12,"se") end
for _,a in {0.4,2.5,4.6} do local d=V(math.cos(a),math.sin(a),0) K.tube(dark,{j[4],j[4]+d*0.6+V(-0.05,0,-0.45),j[4]+d*0.55+V(-0.1,0,-1.0),j[4]+d*0.12+V(-0.1,0,-1.4)},{0.17,0.16,0.13,0.06},5) end
K.tube(dark,{j[1]+V(0,0.5,0),j[1]+V(1.6,0.1,-1.4),j[2]+V(0,0.65,0),(j[2]+j[3])/2+V(0.3,0.6,0),j[3]+V(0,0.5,0)},0.09,5)

K.T=nil local w=K.wear
rep("Brass",K.part(brass,"Brass",{Color=Color3.fromRGB(214,164,78),Material=Enum.Material.Metal},w,35))
rep("Glow",K.part(glow,"Glow",{Color=Color3.fromRGB(205,112,50),Material=Enum.Material.Neon},nil,60))
rep("Dark",K.part(dark,"Fittings",{Color=Color3.fromRGB(56,64,70),Material=Enum.Material.Metal},w,35))
rep("Light",K.part(light,"Rails",{Color=Color3.fromRGB(168,176,178),Material=Enum.Material.Metal},w,50))
rep("Panels",K.part(panels,"Panels",{Color=Color3.fromRGB(214,120,34),Material=Enum.Material.Metal},function(p,n) return math.clamp(0.85+K.noise(p,0.4)*0.3,0.3,1) end,25))

do K.T=K.sailT local cream=K.new()
local function foilPt(y,s,side,off) local z0,l,w=K.sail(y) return V(side*(K.foil(s)*w+off),y,z0+s*l) end
local L={
 ["Г"]={{0,0,0,1.6},{0,1.6,0.9,1.6}},["Л"]={{0,0,0.5,1.6},{0.5,1.6,1,0}},["У"]={{0,1.6,0.52,0.72},{1,1.6,0.2,0}},
 ["Б"]={{0,0,0,1.6},{0,1.6,0.9,1.6},{0,0.88,0.95,0.88},{0.95,0.88,0.95,0},{0,0,0.95,0}},
 ["И"]={{0,0,0,1.6},{0,0,1,1.6},{1,0,1,1.6}},["Н"]={{0,0,0,1.6},{1,0,1,1.6},{0,0.8,1,0.8}},
 ["А"]={{0,0,0.5,1.6},{0.5,1.6,1,0},{0.2,0.5,0.8,0.5}},["-"]={{0.15,0.8,0.85,0.8}},["4"]={{0.75,0,0.75,1.6},{0.75,1.6,0,0.5},{0,0.5,1,0.5}}}
local word={"Г","Л","У","Б","И","Н","А","-","4"} local t=0.13
for _,side in {-1,1} do local pitch=1.16 local total=#word*pitch
	for i,ch in word do for _,st in L[ch] do
		local a,b=Vector2.new(st[1]*0.82,st[2]*1.08),Vector2.new(st[3]*0.82,st[4]*1.08)
		local d=(b-a).Unit local p=Vector2.new(-d.Y,d.X)*t a-=d*t b+=d*t
		local rows={{},{}} for k=0,3 do local c=a+(b-a)*(k/3) for r,sg in {1,-1} do local q=c+p*sg
			local u=(i-1)*pitch+q.X-(total-0.34)/2 local z=-0.9+(side==1 and -u or u) local y=17.1+q.Y
			local z0,l=K.sail(y) table.insert(rows[r],foilPt(y,(z-z0)/l,side,0.05)) end end
		K.patch(cream,rows,V(0,18,-1))
	end end end
K.T=K.bow local k,tt=2.3,0.26
for _,side in {-1,1} do for _,q in L["4"] do
	local a,b=Vector2.new(q[1],q[2])*k,Vector2.new(q[3],q[4])*k local d=(b-a).Unit local p=Vector2.new(-d.Y,d.X)*tt a-=d*tt b+=d*tt
	local rows={{},{},{}} for i=0,6 do local e=a+(b-a)*(i/6) for r,sg in {1,0,-1} do local w=e+p*sg
		local u=w.X-k/2 local z=-22.75+(side==1 and -u or u) local deg=2+w.Y/10.75*57.3 if side==-1 then deg=180-deg end
		table.insert(rows[r],K.H(z,deg,0.05)) end end
	K.patch(cream,rows,V(0,5,-22.8)) end end
K.lathe(cream,CFrame.new(0,-4.7,-20.5)*CFrame.Angles(math.pi/2,0,0),{{1.9,-1.2},{1.9,0.2},{1.7,0.95},{1.15,1.55},{0.1,1.9}},18,"e")
K.T=nil rep("Marks",K.part(cream,"Markings",{Color=Color3.fromRGB(240,230,204),Material=Enum.Material.SmoothPlastic},function(p) return math.clamp(0.95+K.noise(p,0.9)*0.35,0.4,1) end,40))
 end
-- PROPELLER, centered on the hub
K.T=K.stern local pm=K.new() local c0=V(0,5,41.5)
K.lathe(pm,CFrame.new(c0),{{1.0,-1.1},{1.3,-0.8},{1.35,0.4},{1.1,1.1},{0.6,1.8},{0.08,2.2}},20,"se")
for i=0,4 do local base=i/5*2*math.pi local rings={}
	for _,r in {1.0,1.8,2.6,3.4,4.0,4.4,4.6} do
		local f=r/4.6 local c=({[1.0]=1.5,[1.8]=2.1,[2.6]=2.6,[3.4]=2.7,[4.0]=2.3,[4.4]=1.5,[4.6]=0.6})[r]
		local b=math.atan(8/(2*math.pi*r)) local a=base+0.5*f*f
		local rd=V(math.cos(a),math.sin(a),0) local tg=V(-math.sin(a),math.cos(a),0)
		local ch=tg*math.cos(b)+V(0,0,1)*math.sin(b) local nm=rd:Cross(ch) local th=0.17*(1.15-f)
		local ring={} for _,q in {{-0.5,0},{-0.2,1},{0.2,0.9},{0.5,0},{0.2,-0.9},{-0.2,-1}} do table.insert(ring,c0+rd*r+ch*(q[1]*c)+nm*(q[2]*th)) end table.insert(rings,ring) end
	K.loft(pm,rings,true,"se") end
K.T=nil rep("Prop",K.part(pm,"Prop",{Color=Color3.fromRGB(214,164,78),Material=Enum.Material.Metal},w,45))
K.T=nil local tot=0 for n,x in K.meshes do if n~="Test" then tot+=x.tris end end
return table.concat(out," ").." TOTAL "..tot
