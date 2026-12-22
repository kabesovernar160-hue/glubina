-- open watertight doors, one part each, pivot on the hinge
local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C=I.C K.T=nil local d=B.door local F=CFrame.lookAlong
local out={}
for i,w in B.walls do
	-- built around the hinge: the leaf spans x = 0..4.2, y centre 3.75, thickness along z
	local m=I.new() local cx=2.1 local function ring(o,z) local r={} for _,p in I.rrect(cx,d.cy,d.hx+0.12+o,d.hy+0.12+o,d.r+0.12+o,6) do table.insert(r,V(p.X,p.Y,z)) end return r end
	m.col=i==2 and C.red or C.teal K.loft(m,{ring(-0.08,-0.16),ring(0,-0.1),ring(0,0.1),ring(-0.08,0.16)},true,"se")
	m.col=C.steelD for _,s in {-1,1} do for _,y in {1.7,5.8} do K.box(m,CFrame.new(cx,y,s*0.19),V(3.0,0.3,0.12),0.04) end K.box(m,CFrame.new(cx,3.75,s*0.19),V(0.3,5.6,0.1),0.04) end
	m.col=C.brass for _,s in {-1,1} do K.lathe(m,F(V(cx,3.9,s*0.2),V(0,0,s)),{{0.62,0},{0.62,0.06},{0.5,0.1},{0,0.1}},20) I.valve(m,V(cx,3.9,s*0.55),V(0,0,s),0.62) m.col=C.brass K.tube(m,{V(cx,3.9,s*0.2),V(cx,3.9,s*0.55)},0.09,8)
		for q=0,3 do local a=math.pi/4+q*math.pi/2 K.tube(m,{V(cx+math.cos(a)*0.5,3.9+math.sin(a)*0.5,s*0.26),V(cx+math.cos(a)*1.75,3.9+math.sin(a)*2.6,s*0.24)},0.05,5) end end
	m.col=C.steel for _,y in {1.7,5.8} do K.tube(m,{V(0,y-0.35,0),V(0,y+0.35,0)},0.13,8) end
	table.insert(out,I.part(m,"BulkheadDoor"..i,Enum.Material.Metal))
	local p=I.folder("Structure")["BulkheadDoor"..i] local ctr=p.Position p.PivotOffset=CFrame.new(-ctr)
	-- 1: opens into the living room to starboard; 2: into the engine room towards port; 3: into the airlock towards starboard
	local hinge=({V(2.35,0,-13.35),V(1.45,0,4.65),V(-1.45,0,22.65)})[i]
	p:PivotTo(CFrame.new(hinge)*CFrame.Angles(0,i==2 and math.rad(180) or 0,0)) p:SetAttribute("Open",true)
end
return table.concat(out," ")
