local K=shared.SubKit local V=Vector3.new local out={} local E=16.4
local function rep(n,t) table.insert(out,n..":"..t) end
K.T=K.sailT
local paint={Color=Color3.fromRGB(226,132,38),Material=Enum.Material.Metal}
local dark={Color=Color3.fromRGB(44,50,56),Material=Enum.Material.Metal}
local SS={0,0.02,0.06,0.12,0.2,0.3,0.41,0.52,0.64,0.76,0.88,1}
-- SAIL: y, z front, length, half width
local prof={{14.6,-12.6,20.5,3.9},{15.9,-11.8,18.6,3.3},{16.9,-11.2,17.2,2.95},{18.6,-10.8,16.2,2.8},{20.6,-10.4,15.2,2.68},{22.0,-10.1,14.5,2.58},{22.5,-9.9,14.1,2.45},{22.75,-9.5,13.3,2.1}}
K.sail=function(y) for i=1,#prof-1 do local a,b=prof[i],prof[i+1] if y<=b[1] then local t=math.max(0,(y-a[1])/(b[1]-a[1])) return a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t,a[4]+(b[4]-a[4])*t end end end
local m=K.new() local rings={}
for _,q in prof do table.insert(rings,K.foilRing(SS,q[4],function(s,x) return V(x,q[1],q[2]+s*q[3]) end)) end
K.loft(m,rings,true,"e")
-- fairing block of the aft mast
rep("Sail",K.part(m,"Sail",paint,function(p,n) local v=0.95+K.noise(p,0.3)*0.25 v-=0.35*math.clamp((17-p.Y)/2.4,0,1) return math.clamp(v,0.1,1) end,40))

K.T=K.stern
do
-- FINS (painted fixed part) + RUDDERS (cream trailing part)
local f,r=K.new(),K.new()
local function fin(a,root,tip,zr,cr,zt,ct,th)
	local dir=V(math.cos(a),math.sin(a),0) local side=V(-math.sin(a),math.cos(a),0)
	local function part(m2,ss,capA)
		local rg={}
		for i=0,3 do local t=i/3 if i==3 then t=1 end local d=root+(tip-root)*t local z0,c=zr+(zt-zr)*t,cr+(ct-cr)*t local w=th*(1-0.45*t)
			local ring={} for _,s in ss do table.insert(ring,V(0,5,0)+dir*d+side*(K.foil(s)*w)+V(0,0,z0+s*c)) end
			for j=#ss,1,-1 do if ss[j]>0 then table.insert(ring,V(0,5,0)+dir*d-side*(K.foil(ss[j])*w)+V(0,0,z0+ss[j]*c)) end end
			table.insert(rg,ring) end
		K.loft(m2,rg,true,"se")
	end
	part(f,{0,0.03,0.1,0.2,0.3,0.45,0.58}) part(r,{0.62,0.7,0.85,1})
end
fin(math.pi/2,4,13.6,26.5,13,32.5,7.6,0.62)
fin(-math.pi/2,4,11.4,27.5,12,33,6.8,0.55)
fin(0,4,11.0,26.5,13,32.5,7.4,0.58) fin(math.pi,4,11.0,26.5,13,32.5,7.4,0.58)
K.T=nil rep("Rudders",K.part(r,"Rudders",{Color=Color3.fromRGB(236,226,200),Material=Enum.Material.Metal},function(p) return math.clamp(0.85+K.noise(p,0.4)*0.35,0.2,1) end,35))

end
K.T=K.stern
local f=K.new()
local function fin(a,root,tip,zr,cr,zt,ct,th)
	local dir=V(math.cos(a),math.sin(a),0) local side=V(-math.sin(a),math.cos(a),0)
	local ss={0,0.03,0.1,0.2,0.3,0.45,0.58} local rg={}
	for i=0,3 do local t=i/3 local d=root+(tip-root)*t local z0,c=zr+(zt-zr)*t,cr+(ct-cr)*t local w=th*(1-0.45*t)
		local ring={} for _,s in ss do table.insert(ring,V(0,5,0)+dir*d+side*(K.foil(s)*w)+V(0,0,z0+s*c)) end
		for j=#ss,2,-1 do table.insert(ring,V(0,5,0)+dir*d-side*(K.foil(ss[j])*w)+V(0,0,z0+ss[j]*c)) end
		table.insert(rg,ring) end
	K.loft(f,rg,true,"se")
end
fin(math.pi/2,4,13.6,26.5,13,32.5,7.6,0.62) fin(-math.pi/2,4,11.4,27.5,12,33,6.8,0.55)
fin(0,4,11.0,26.5,13,32.5,7.4,0.58) fin(math.pi,4,11.0,26.5,13,32.5,7.4,0.58)
K.T=K.sailT for _,s in {-1,1} do local rg={} for _,q in {{1.2,-10.3,3.8,0.4},{4.6,-9.7,3.1,0.32},{6.8,-9.1,2.4,0.22},{7.1,-8.7,1.7,0.1}} do local ring={} local ss={0,0.05,0.15,0.3,0.55,0.8,1} for _,t in ss do table.insert(ring,V(q[1]*s,19.45+K.foil(t)*q[4],q[2]+t*q[3])) end for j=#ss,2,-1 do table.insert(ring,V(q[1]*s,19.45-K.foil(ss[j])*q[4],q[2]+ss[j]*q[3])) end table.insert(rg,ring) end K.loft(f,rg,true,"se") end
K.T=nil local t1=K.part(f,"Fins",{Color=Color3.fromRGB(226,132,38),Material=Enum.Material.Metal},function(p) return math.clamp(0.9+K.noise(p,0.3)*0.3,0.2,1) end,35)
rep("Fins",t1)
K.T=K.stretch
-- DECK
m=K.new() rings={}
for _,q in {{-25,0.5,15.05},{-23,1.6,15.85},{-20,2.4,16.25},{-17,2.7,16.35},{20,2.7,16.35},{24,2.3,15.9},{28,1.5,14.6},{31,0.5,12.4}} do
	local z,w,y=q[1],q[2],q[3] local b=math.min(y-0.9,K.CY(z)+math.sqrt(math.max(0,K.R(z)^2-(w+0.5)^2))-0.25)
	table.insert(rings,{V(-w-0.45,b,z),V(-w-0.1,y-0.22,z),V(-w+0.15,y,z),V(0,y+0.05,z),V(w-0.15,y,z),V(w+0.1,y-0.22,z),V(w+0.45,b,z)}) end
K.loft(m,rings,true,"se")
rep("Deck",K.part(m,"Deck",{Color=Color3.fromRGB(58,66,72),Material=Enum.Material.DiamondPlate},function(p,n) return math.clamp(0.9+K.noise(p,0.6)*0.3-(n.Y<0.5 and 0.25 or 0),0.2,1) end,30))

K.T=nil
m=K.new()
for _,s in {-1,1} do local pr={{0.15,-33},{1.1,-32.6},{1.85,-31.6},{2.25,-30},{2.35,-28.4}} for _,g in {-20.5,-12.3,-4.1,4.1,12.3,20.5} do for _,q in {{2.35,-0.15},{2.22,-0.05},{2.22,0.15},{2.35,0.25}} do table.insert(pr,{q[1],g+q[2]}) end end for _,q in {{2.35,29.4},{2.1,31.9},{1.5,34},{0.7,35.4},{0.15,35.8}} do table.insert(pr,q) end K.lathe(m,CFrame.new(8.7*s,-2,0),pr,20,"se") end
rep("Tanks",K.part(m,"Tanks",{Color=Color3.fromRGB(158,60,46),Material=Enum.Material.Metal},function(p,n) return math.clamp(0.85+K.noise(p,0.4)*0.35+n.Y*0.15,0.15,1) end,40))
return table.concat(out," ")
