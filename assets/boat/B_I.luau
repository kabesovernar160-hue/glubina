local AssetService=game:GetService("AssetService")
local K=shared.SubKit local V=Vector3.new
local I={} shared.Int=I I.K=K I.meshes={}
function I.new() return {v={},f={},c={},p={},pid=0,col=Color3.new(1,1,1)} end
local C3=Color3.fromRGB
I.C={cream=C3(226,214,184),creamD=C3(196,182,150),teal=C3(58,88,88),tealD=C3(40,62,64),steel=C3(78,88,96),steelD=C3(50,58,64),black=C3(30,34,38),
 brass=C3(204,152,72),brassD=C3(150,106,46),red=C3(158,60,46),orange=C3(222,128,40),chrome=C3(176,184,186),wood=C3(142,92,54),woodD=C3(92,56,34),leather=C3(122,52,38),canvas=C3(176,148,100),rubber=C3(34,36,38),green=C3(70,104,78),paper=C3(222,208,172)}
-- soft baked shading: darker near the floor, slight stains
function I.shade(p,n,col)
	local f=0.78+0.22*math.clamp(p.Y/3.5,0,1)
	f*=1+math.noise(p.X*0.7+3,p.Y*0.7+7,p.Z*0.7+1)*0.14+math.noise(p.X*3+1,p.Y*3+2,p.Z*3+5)*0.05
	if n.Y<-0.5 then f*=0.82 end
	return Color3.new(math.clamp(col.R*f,0,1),math.clamp(col.G*f,0,1),math.clamp(col.B*f,0,1))
end
function I.part(m,name,material,opts)
	opts=opts or {}
	local cosA=math.cos(math.rad(opts.angle or 40))
	local key,rep={}, {}
	for i,p in m.v do local k=string.format("%d|%.3f,%.3f,%.3f",m.p[i],p.X,p.Y,p.Z) if not key[k] then key[k]=i end rep[i]=key[k] end
	local fn,adj,faces={}, {}, {}
	for _,t in m.f do local a,b,c=rep[t[1]],rep[t[2]],rep[t[3]]
		if a~=b and b~=c and a~=c then local n=(m.v[b]-m.v[a]):Cross(m.v[c]-m.v[a])
			if n.Magnitude>1e-7 then table.insert(faces,{a,b,c}) table.insert(fn,n)
			for _,q in {a,b,c} do adj[q]=adj[q] or {} table.insert(adj[q],#faces) end end end end
	local lo,hi=V(1e9,1e9,1e9),V(-1e9,-1e9,-1e9)
	for _,t in faces do for _,q in t do lo=lo:Min(m.v[q]) hi=hi:Max(m.v[q]) end end
	local ctr=(lo+hi)/2
	local em=AssetService:CreateEditableMesh()
	local pos,idx={}, {}
	for _,t in faces do for _,q in t do if not idx[q] then table.insert(pos,m.v[q]-ctr) idx[q]=#pos end end end
	local vid=em:BatchAdd(Enum.MeshAttribute.Vertex,pos)
	local ns,ni,cs,as,fv,fnn={}, {}, {}, {}, {}, {}
	for fi,t in faces do local u=fn[fi].Unit local a,b={}, {}
		for k,q in t do local s=Vector3.zero for _,o in adj[q] do if fn[o].Unit:Dot(u)>=cosA then s+=fn[o] end end s=s.Unit
			local nk=string.format("%d|%.2f,%.2f,%.2f",q,s.X,s.Y,s.Z)
			if not ni[nk] then table.insert(ns,s) ni[nk]=#ns local col=m.c[q] if type(col)=="function" then col=col(m.v[q],s) end
				table.insert(cs,opts.flat and col or I.shade(m.v[q],s,col)) table.insert(as,1) end
			a[k]=vid[idx[q]] b[k]=ni[nk] end
		fv[fi]=a fnn[fi]=b end
	local nid=em:BatchAdd(Enum.MeshAttribute.Normal,ns) local cid=em:BatchAdd(Enum.MeshAttribute.Color,cs,as)
	local fid=em:BatchAdd(Enum.MeshAttribute.Face,fv) local fc={}
	for fi,b in fnn do local x,y={}, {} for k,i in b do x[k]=nid[i] y[k]=cid[i] end fnn[fi]=x fc[fi]=y end
	em:BatchSetFaceAttributes(fid,fnn) em:BatchSetFaceAttributes(fid,fc) em:RemoveUnused()
	local mp=AssetService:CreateMeshPartAsync(Content.fromObject(em),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
	mp.Name=name mp.CFrame=CFrame.new(ctr) mp.Material=material mp.Color=Color3.new(1,1,1)
	mp.Anchored=true mp.CanCollide=false mp.CanTouch=false mp.CanQuery=false mp.CastShadow=false mp.Locked=true
	for k,v in opts.props or {} do mp[k]=v end
	local folder=opts.parent or I.folder(opts.room or I.room)
	local old=folder:FindFirstChild(name) if old then old:Destroy() end
	if I.meshes[name] then pcall(function() I.meshes[name].em:Destroy() end) end
	mp.Parent=folder I.meshes[name]={em=em,tris=#faces,ctr=ctr,material=material}
	return #faces
end
-- cabin cross-section, d = inset from the wall. Right floor edge, over the top, to the left floor edge.
function I.sec(d)
	local r={} local function a(x,y) table.insert(r,Vector2.new(x,y)) end
	a(4.9+I.W-1.414*d,0.02) a(6.8+I.W-d,1.92+0.414*d) a(6.8+I.W-d,4.2) a(6.8+I.W-d,6.4)
	for i=1,7 do local t=i/7*math.pi/2 a(3.3+I.W+math.cos(t)*(3.5-d),6.4+math.sin(t)*(3.5-d)) end
	for i=#r,1,-1 do a(-r[i].X,r[i].Y) end
	return r
end
-- distance along a ray from c to a closed polygon
function I.ray(poly,c,ang)
	local d=Vector2.new(math.cos(ang),math.sin(ang)) local best=1e9
	for i,p in poly do local q=poly[i%#poly+1] local e=q-p local den=d.X*e.Y-d.Y*e.X
		if math.abs(den)>1e-9 then local w=p-c local t=(w.X*e.Y-w.Y*e.X)/den local s=(w.X*d.Y-w.Y*d.X)/den if t>0 and s>=-1e-6 and s<=1+1e-6 then best=math.min(best,t) end end end
	return c+d*best
end
function I.rrect(cx,cy,hx,hy,r,n)
	local o={} for q=0,3 do local sx=(q==0 or q==3) and 1 or -1 local sy=q<2 and 1 or -1
		for i=0,n do local t=(q+i/n)*math.pi/2 table.insert(o,Vector2.new(cx+sx*(hx-r)+math.cos(t)*r,cy+sy*(hy-r)+math.sin(t)*r)) end end return o
end


I.W=1.4 I.D=16.4
function I.cf(cf) local T=K.T if not T then return cf elseif type(T)=="function" then return CFrame.new(T(cf.Position))*cf.Rotation else return T*cf end end
I.root=workspace.Submarine
function I.folder(room) local In=I.root:FindFirstChild("Interior") if not In then In=Instance.new("Model") In.Name="Interior" In.Parent=I.root end
	local f=In:FindFirstChild(room) if not f then f=Instance.new("Model") f.Name=room f.Parent=In end return f end
I.room="Structure"
local C=I.C
-- open patch: rows of points, triangles face the point ref
function I.patch(m,rows,ref,wrap)
	local n=#rows[1] ref=K.map(ref) local o=#m.v m.pid+=1
	for _,r in rows do for _,p in r do table.insert(m.v,K.map(p)) m.c[#m.v]=m.col m.p[#m.v]=m.pid end end
	local function tri(a,b,c) local A,B,D=m.v[a],m.v[b],m.v[c] if (B-A):Cross(D-A):Dot(ref-(A+B+D)/3)<0 then b,c=c,b end table.insert(m.f,{a,b,c}) end
	for i=1,#rows-1 do for j=1,wrap and n or n-1 do local j2=j%n+1 local a,b,c,d=o+(i-1)*n+j,o+(i-1)*n+j2,o+i*n+j2,o+i*n+j tri(a,b,c) tri(a,c,d) end end
end
I.DECOR="rbxassetid://130230128395201" I.ATLAS="rbxassetid://132867916820357"
I.R={chart={0,0,680,480},quiet={0,484,300,420},leak={684,0,300,420},blue={304,484,380,270},atm={688,424,164,164},charge={856,424,164,164},o2={688,592,164,164},temp={856,592,164,164}}
for i,n in {"driver","sonar","mech","diver","airlock","engine","lights","son","oxy","b1","b2","b3"} do I.R[n]={304+((i-1)%3)*240,760+math.floor((i-1)/3)*52,236,48} end
local function fresh(parent,name) local o=parent:FindFirstChild(name) while o do o:Destroy() o=parent:FindFirstChild(name) end end
-- flat picture; cf looks along the surface normal
function I.pic(parent,name,cf,w,h,rect,image)
	fresh(parent,name) local p=Instance.new("Part") p.Name=name p.Size=V(w,h,0.02) p.CFrame=I.cf(cf) p.Transparency=1 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Locked=true
	local g=Instance.new("SurfaceGui") g.Name="Picture" g.Face=Enum.NormalId.Front g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize g.CanvasSize=Vector2.new(rect[3],rect[4]) g.LightInfluence=1 g.MaxDistance=60 g.Parent=p
	local i=Instance.new("ImageLabel") i.BackgroundTransparency=1 i.Size=UDim2.fromScale(1,1) i.Image=image or I.DECOR i.ImageRectOffset=Vector2.new(rect[1],rect[2]) i.ImageRectSize=Vector2.new(rect[3],rect[4]) i.Parent=g
	p.Parent=parent return p
end
function I.col(parent,name,cf,size) fresh(parent,name) local p=Instance.new("Part") p.Name=name p.Size=size p.CFrame=I.cf(cf) p.Transparency=1 p.Anchored=true p.CanTouch=false p.CastShadow=false p.Locked=true p.Parent=parent return p end
function I.neon(parent,name,shape,cf,size,color,mat) fresh(parent,name) local p=Instance.new("Part") p.Name=name p.Shape=shape p.Size=size p.CFrame=I.cf(cf) p.Color=color p.Material=mat or Enum.Material.Neon p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Locked=true p.Parent=parent return p end
local F=CFrame.lookAlong
-- dial body in a mesh plus its picture; n is the outward normal
function I.knob(m,pos,n,r,col) m.col=col or C.brass K.lathe(m,F(pos,-n,math.abs(n.Y)>0.95 and Vector3.xAxis or Vector3.yAxis),{{r,-0.03},{r,0.06},{r*0.8,0.12},{r*0.75,0.2},{0,0.21}},12) end
function I.toggle(m,pos,n,tilt) m.col=C.steelD K.lathe(m,F(pos,-n),{{0.07,-0.02},{0.07,0.04},{0,0.04}},8) m.col=C.chrome K.tube(m,{pos,pos+(n+tilt).Unit*0.2},{0.022,0.035},6) end
local function disc(m,cf,r) m.col=C.paper K.lathe(m,cf,{{0,-0.02},{r,-0.02},{r,0.035},{0,0.035}},24) end
function I.dial(m,parent,name,pos,n,r,rect,up)
	local cf=F(pos,-n,up or Vector3.yAxis) m.col=C.brass K.lathe(m,cf,{{r+0.1,-0.05},{r+0.1,0.07},{r+0.05,0.11},{r,0.09},{r,0.03}},24) disc(m,cf,r)
	I.pic(parent,name,F(pos+n*0.05,n,up or Vector3.yAxis),r*2,r*2,rect)
end
C.brass=C3(182,122,58) C.brassD=C3(122,80,38) C.cream=C3(176,152,120) C.creamD=C3(146,124,96) C.red=C3(132,46,36) C.orange=C3(200,104,34) C.teal=C3(44,60,64) C.tealD=C3(30,42,46)
C.wood=C3(116,72,44) C.woodD=C3(74,44,28) C.leather=C3(104,42,30) C.canvas=C3(150,122,84) C.green=C3(52,72,60) C.steel=C3(70,74,82) C.steelD=C3(44,48,54) C.chrome=C3(150,152,158)

-- sign with text (new plates that are not in the picture atlas)
function I.text(parent,name,cf,w,h,text,color,font) fresh(parent,name) local p=Instance.new("Part") p.Name=name p.Size=V(w,h,0.02) p.CFrame=I.cf(cf) p.Transparency=1 p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Locked=true
	local g=Instance.new("SurfaceGui") g.Name="Picture" g.Face=Enum.NormalId.Front g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize g.CanvasSize=Vector2.new(w*110,h*110) g.LightInfluence=1 g.MaxDistance=45 g.Parent=p
	local t=Instance.new("TextLabel") t.BackgroundTransparency=1 t.Size=UDim2.fromScale(1,1) t.Text=text t.TextScaled=true t.TextColor3=color or C3(222,208,172) t.FontFace=font or Font.new("rbxasset://fonts/families/Oswald.json",Enum.FontWeight.Medium) t.Parent=g p.Parent=parent return p end
-- red hand wheel at p facing n
function I.valve(m,p,n,r,col) local cf=CFrame.lookAlong(p,-n,math.abs(n.Y)>0.9 and Vector3.xAxis or Vector3.yAxis) m.col=col or C.red K.torus(m,cf,r,r*0.14,16,5) for q=0,3 do local a=q*math.pi/2 K.tube(m,{cf.Position,cf*V(math.cos(a)*r,math.sin(a)*r,0)},r*0.1,5) end m.col=C.brass K.lathe(m,cf,{{r*0.26,-0.06},{r*0.26,0.06},{0,0.08}},8) end
function I.flange(m,cf,r,col) m.col=col or C.steelD K.lathe(m,cf,{{r,-0.12},{r+0.11,-0.12},{r+0.11,-0.02},{r+0.07,0},{r+0.11,0.02},{r+0.11,0.12},{r,0.12}},12) end
function I.post(name) local P=I.root:FindFirstChild(name) if not P then P=Instance.new("Model") P.Name=name P.Parent=I.root end return P end
I.y=CFrame.Angles(-math.pi/2,0,0) -- lathe axis points up
-- ladder on a wall: x,z of its middle, n away from the wall
function I.ladder(m,x,z,n,y1) local s=V(n.Z,0,-n.X) m.col=C.steel for _,k in {-0.55,0.55} do local b=V(x,0,z)+s*k K.tube(m,{b,b+V(0,y1,0)},0.075,6) for _,y in {1.2,5,y1-1} do K.tube(m,{b+V(0,y,0),b+V(0,y,0)-n*0.5},0.05,5) end end m.col=C.brass for y=0.8,y1-0.3,0.95 do K.tube(m,{V(x,y,z)-s*0.55,V(x,y,z)+s*0.55},0.055,6) end end
return "I ok"
