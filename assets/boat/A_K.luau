
local AssetService=game:GetService("AssetService")
local K={}
local V=Vector3.new
K.meshes=K.meshes or {}
function K.new() return {v={},f={}} end
-- add a piece: verts, faces(tri list of idx); auto-orient outward; inside=true flips
function K.add(m,vs,fs,inside)
	local c=Vector3.zero for _,p in vs do c+=p end c/=#vs
	local vol=0
	for _,t in fs do local a,b,d=vs[t[1]]-c,vs[t[2]]-c,vs[t[3]]-c vol+=a:Dot(b:Cross(d)) end
	local flip=vol<0 if inside then flip=not flip end
	local o=#m.v
	for _,p in vs do table.insert(m.v,p) end
	for _,t in fs do
		local a,b,d=vs[t[1]],vs[t[2]],vs[t[3]]
		if (b-a):Cross(d-a).Magnitude>1e-6 then
			if flip then table.insert(m.f,{t[1]+o,t[3]+o,t[2]+o}) else table.insert(m.f,{t[1]+o,t[2]+o,t[3]+o}) end
		end
	end
end
-- rings: array of arrays of points. wrap: closed loops. caps: "s","e","se" or nil
function K.loft(m,rings,wrap,caps,inside,closeV)
	local n=#rings[1] local vs,fs={},{}
	for _,r in rings do for _,p in r do table.insert(vs,p) end end
	local function id(i,j) return (i-1)*n+j end
	local R=#rings
	for i=1,(closeV and R or R-1) do local i2=i%R+1
		for j=1,(wrap and n or n-1) do local j2=j%n+1
			local a,b,c,d=id(i,j),id(i,j2),id(i2,j2),id(i2,j)
			table.insert(fs,{a,b,c}) table.insert(fs,{a,c,d})
		end end
	local function cap(i,rev)
		local c=Vector3.zero for _,p in rings[i] do c+=p end c/=n table.insert(vs,c) local ci=#vs
		for j=1,n do local j2=j%n+1 if rev then table.insert(fs,{ci,id(i,j2),id(i,j)}) else table.insert(fs,{ci,id(i,j),id(i,j2)}) end end
	end
	if caps then if caps:find("s") then cap(1,true) end if caps:find("e") then cap(R,false) end end
	K.add(m,vs,fs,inside)
end
-- lathe around the -Z..+Z axis of cf; profile {{r,z},...}
function K.lathe(m,cf,prof,seg,caps,inside,closeV)
	local rings={}
	for _,p in prof do local r={} for j=0,seg-1 do local a=j/seg*2*math.pi table.insert(r,cf*V(math.cos(a)*p[1],math.sin(a)*p[1],p[2])) end table.insert(rings,r) end
	K.loft(m,rings,true,caps,inside,closeV)
end
function K.torus(m,cf,R,r,sR,sr)
	local rings={}
	for i=0,sr-1 do local a=i/sr*2*math.pi table.insert(rings,{R+math.cos(a)*r,math.sin(a)*r}) end
	K.lathe(m,cf,rings,sR,nil,false,true)
end
function K.tube(m,pts,r,seg,noCaps)
	local rings={} local up
	for i,p in pts do
		local t=((pts[i+1] or p)-(pts[i-1] or p)).Unit
		if not up then up=math.abs(t.Y)<0.9 and Vector3.yAxis or Vector3.xAxis end
		local x=t:Cross(up).Unit up=x:Cross(t).Unit
		local rr=type(r)=="table" and r[i] or r
		local ring={} for j=0,seg-1 do local a=j/seg*2*math.pi table.insert(ring,p+(x*math.cos(a)+up*math.sin(a))*rr) end
		table.insert(rings,ring)
	end
	K.loft(m,rings,true,(not noCaps) and "se" or nil)
end
function K.box(m,cf,s,bev)
	local h=s/2 bev=bev or 0
	local function ring(z,k) return {cf*V(-h.X+k,-h.Y+k,z),cf*V(h.X-k,-h.Y+k,z),cf*V(h.X-k,h.Y-k,z),cf*V(-h.X+k,h.Y-k,z)} end
	if bev>0 then K.loft(m,{ring(-h.Z,bev),ring(-h.Z+bev,0),ring(h.Z-bev,0),ring(h.Z,bev)},true,"se")
	else K.loft(m,{ring(-h.Z,0),ring(h.Z,0)},true,"se") end
end
-- bolt head at p pointing along n
function K.bolt(m,p,n,r)
	local cf=CFrame.lookAlong(p,-n,math.abs(n.Y)>0.95 and Vector3.xAxis or Vector3.yAxis)
	K.lathe(m,cf,{{r,-0.05},{r*0.8,r*0.55}},6,"e")
end
-- build an EditableMesh with angle-based smoothing; shade(pos,normal)->number or Color3
function K.finish(m,name,shade,angle)
	local cosA=math.cos(math.rad(angle or 38))
	local key,rep={}, {} -- weld
	for i,p in m.v do local k=string.format("%.3f,%.3f,%.3f",p.X,p.Y,p.Z) if not key[k] then key[k]=i end rep[i]=key[k] end
	local fn,adj={},{}
	local faces={}
	for _,t in m.f do local a,b,c=rep[t[1]],rep[t[2]],rep[t[3]]
		if a~=b and b~=c and a~=c then
			table.insert(faces,{a,b,c}) local n=(m.v[b]-m.v[a]):Cross(m.v[c]-m.v[a]) table.insert(fn,n)
			for _,q in {a,b,c} do adj[q]=adj[q] or {} table.insert(adj[q],#faces) end
		end end
	local em=AssetService:CreateEditableMesh()
	local used,pos,idx={}, {}, {}
	for _,t in faces do for _,q in t do if not idx[q] then table.insert(pos,m.v[q]) idx[q]=#pos end end end
	local vid=em:BatchAdd(Enum.MeshAttribute.Vertex,pos)
	local ns,ni,cs,as,ci={}, {}, {}, {}, {}
	local faceV,faceN,faceC={}, {}, {}
	for fi,t in faces do
		local u=fn[fi].Unit local a,b,c={}, {}, {}
		for k,q in t do
			local s=Vector3.zero for _,o in adj[q] do if fn[o].Unit:Dot(u)>=cosA then s+=fn[o] end end
			s=s.Unit
			local nk=string.format("%d|%.2f,%.2f,%.2f",q,s.X,s.Y,s.Z)
			if not ni[nk] then table.insert(ns,s) ni[nk]=#ns
				local col=shade and shade(m.v[q],s) or 1
				if type(col)=="number" then col=math.clamp(col,0,1) col=Color3.new(col,col,col) end
				table.insert(cs,col) table.insert(as,1) end
			a[k]=vid[idx[q]] b[k]=ni[nk]
		end
		faceV[fi]=a faceN[fi]=b
	end
	local nid=em:BatchAdd(Enum.MeshAttribute.Normal,ns)
	local cid=em:BatchAdd(Enum.MeshAttribute.Color,cs,as)
	local fid=em:BatchAdd(Enum.MeshAttribute.Face,faceV)
	for fi,b in faceN do local x,y={}, {} for k,i in b do x[k]=nid[i] y[k]=cid[i] end faceN[fi]=x faceC[fi]=y end
	em:BatchSetFaceAttributes(fid,faceN) em:BatchSetFaceAttributes(fid,faceC)
	em:RemoveUnused()
	return em,#faces
end
-- preview MeshPart placed so that mesh coordinates = world coordinates
function K.part(m,name,props,shade,angle)
	local em,tris=K.finish(m,name,shade,angle)
	local mp=AssetService:CreateMeshPartAsync(Content.fromObject(em),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
	local lo,hi=V(1e9,1e9,1e9),V(-1e9,-1e9,-1e9)
	for _,p in m.v do lo=lo:Min(p) hi=hi:Max(p) end
	mp.Name=name mp.CFrame=CFrame.new((lo+hi)/2)
	mp.Anchored=true mp.CanCollide=false mp.CanTouch=false mp.CanQuery=false mp.CastShadow=false mp.Locked=true
	for k,v in props do mp[k]=v end
	K.meshes[name]={em=em,tris=tris,lo=lo,hi=hi}
	local folder=workspace:FindFirstChild("SubPreview") if not folder then folder=Instance.new("Model") folder.Name="SubPreview" folder.Parent=workspace end
	local old=folder:FindFirstChild(name) if old then old:Destroy() end
	mp.Parent=folder
	return mp,tris
end
shared.SubKit=K

-- transform applied to every added point: nil, CFrame, or function
K.addRaw=K.add
function K.map(p) local T=K.T if not T then return p elseif type(T)=="function" then return T(p) else return T*p end end
K.add=function(m,vs,fs,inside)
	if K.T then local t={} for i,p in vs do t[i]=K.map(p) end vs=t end
	local n0=#m.v K.addRaw(m,vs,fs,inside)
	if m.c then m.pid+=1 for i=n0+1,#m.v do m.c[i]=m.col m.p[i]=m.pid end end
end
return "K ok"
