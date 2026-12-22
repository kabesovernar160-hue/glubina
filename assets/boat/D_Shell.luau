local I=shared.Int local K=I.K local B=shared.B local V=Vector3.new local C3=Color3.fromRGB local C=I.C K.T=nil
I.room="Structure"
local PY,PR=5.3,0.92 I.PY=PY I.PR=PR
local up={Bridge=C3(158,134,110),Living=C3(142,130,112),Engine=C3(104,98,92),Airlock=C3(146,140,128)}
local low={Bridge=C3(40,55,52),Living=C3(56,64,52),Engine=C3(92,42,32),Airlock=C3(36,54,64)}
B.up=up B.low=low
local s0=I.sec(0) local N=#s0
local function pt(p,z) return V(p.X,p.Y,z) end
local m=I.new()
local function strip(i0,i1,z0,z1) local rows={} for k=0,2 do local z=z0+(z1-z0)*k/2 local r={} for i=i0,i1 do table.insert(r,pt(s0[i],z)) end table.insert(rows,r) end I.patch(m,rows,V(0,5,(z0+z1)/2)) end
local cuts={B.Z0,-14,4,22,B.Z1} for _,z in B.ribs do table.insert(cuts,z) end table.sort(cuts)
local function room(z) for _,r in B.rooms do if z<r[3] then return r[1] end end return "Airlock" end
local X=6.8+I.W
for b=1,#cuts-1 do local z0,z1=cuts[b],cuts[b+1] local zc=(z0+z1)/2 local r=room(zc)
	m.col=low[r] strip(1,3,z0,z1) strip(N-2,N,z0,z1) m.col=up[r] strip(4,N-3,z0,z1)
	for _,side in {1,-1} do
		local hole for _,p in B.ports do if p[1]==side and p[2]>z0 and p[2]<z1 then hole=p[2] end end m.col=up[r]
		if not hole then if side==1 then strip(3,4,z0,z1) else strip(N-3,N-2,z0,z1) end
		else local rows={{},{},{}} local rect={Vector2.new(z0,4.2),Vector2.new(z1,4.2),Vector2.new(z1,6.4),Vector2.new(z0,6.4)} local c=Vector2.new(hole,PY)
			local as={} for j=0,39 do table.insert(as,j/40*2*math.pi) end for _,q in rect do table.insert(as,math.atan2(q.Y-PY,q.X-hole)%(2*math.pi)) end table.sort(as)
			for j,a in as do local o=I.ray(rect,c,a) local n=c+Vector2.new(math.cos(a),math.sin(a))*(PR+0.02) for k=0,2 do local q=o:Lerp(n,k/2) table.insert(rows[k+1],V(side*X,q.Y,q.X)) end end
			I.patch(m,rows,V(0,5,zc),true)
			local r1,r2={}, {} for j=0,31 do local a=j/32*2*math.pi table.insert(r1,V(side*(X-0.02),PY+math.sin(a)*PR,hole+math.cos(a)*PR)) table.insert(r2,V(side*(X+1.25),PY+math.sin(a)*PR,hole+math.cos(a)*PR)) end
			m.col=C.steelD I.patch(m,{r1,r2},V(side*(X+0.6),PY,hole),true)
		end end
end
-- flat wall with an opening, built from vertical columns so the two paint colours stay sharp
local function bulk(z,c,inner,face,r)
	local xs={} local function add(x) table.insert(xs,math.clamp(x,-X+0.001,X-0.001)) end
	for _,p in s0 do add(p.X) end for i=0,12 do add(-X+2*X*i/12) end
	local ilo,ihi=1e9,-1e9 for _,p in inner do add(p.X) ilo=math.min(ilo,p.X) ihi=math.max(ihi,p.X) end table.sort(xs)
	local function span(poly,x) return I.ray(poly,Vector2.new(x,c.Y),-math.pi/2).Y,I.ray(poly,Vector2.new(x,c.Y),math.pi/2).Y end
	for i=1,#xs-1 do local xa,xb=xs[i],xs[i+1] if xb-xa>0.004 then local ia,ib=xa+0.0005,xb-0.0005
		local a0,a1=span(s0,ia) local b0,b1=span(s0,ib) local al,ah,bl,bh=4.2,4.2,4.2,4.2
		if ia>ilo and ib<ihi then al,ah=span(inner,ia) bl,bh=span(inner,ib) end
		for q,e in {{a0,al,b0,bl,low[r]},{ah,a1,bh,b1,up[r]}} do local rows={} for k=0,2 do table.insert(rows,{V(xa,e[1]+(e[2]-e[1])*k/2,z),V(xb,e[3]+(e[4]-e[3])*k/2,z)}) end
			m.col=e[5] local base=e[5] if q==1 then local top=al m.col=function(p) return p.Y>4.25 and up[r] or base end end I.patch(m,rows,V(0,5,face)) end end end
end
I.win=I.rrect(0,5.75,3.95,2.2,0.9,8)
bulk(B.Z0,Vector2.new(0,5.75),I.win,0,"Bridge")
local circ={} for j=0,47 do local a=j/48*2*math.pi table.insert(circ,Vector2.new(math.cos(a)*2.35,3.3+math.sin(a)*2.35)) end
bulk(B.Z1,Vector2.new(0,3.3),circ,0,"Airlock")
local d=B.door
for _,w in B.walls do local inner=I.rrect(w[2],d.cy,d.hx,d.hy,d.r,6) local c=Vector2.new(w[2],d.cy)
	bulk(w[1]-0.25,c,inner,w[1]-9,w[3]) bulk(w[1]+0.25,c,inner,w[1]+9,w[4]) end
local t1=I.part(m,"Shell",Enum.Material.SmoothPlastic,{angle=50})
------------------------------------------------ ribs, door frames, porthole rims
m=I.new()
local function ribRing(z,w,d0,d1,col) m.col=col local a,b=I.sec(d0),I.sec(d1) local rings={} for i=1,#a do table.insert(rings,{V(a[i].X,a[i].Y,z-w),V(b[i].X,b[i].Y,z-w),V(b[i].X,b[i].Y,z+w),V(a[i].X,a[i].Y,z+w)}) end K.loft(m,rings,true,"se") end
local fl=I.sec(0.1) local cx=3.3+I.W
for i,z in B.ribs do ribRing(z,0.32,-0.05,0.1,C.steelD) ribRing(z,0.09,0.05,0.42,C.steel) ribRing(z,0.24,0.4,0.5,C.steel)
	for _,k in {2,3,5,8,11,N-10,N-7,N-4,N-2,N-1} do local p=fl[k] if p then for _,s in {k%3==0 and -0.2 or 0.2} do local nrm=(k<=4) and V(-1,0,0) or (k>=N-3) and V(1,0,0) or -(V(p.X,p.Y,0)-V(p.X>0 and cx or -cx,6.4,0)).Unit K.bolt(m,V(p.X,p.Y+((k==2 or k==N-1) and 0.5 or 0),z+s),nrm,0.05) end end end end
for _,z in {-14,4,22} do for _,s in {-1,1} do ribRing(z+s*0.36,0.12,-0.05,0.22,C.steelD) end end
local t3=I.part(m,"Ribs",Enum.Material.Metal) m=I.new()
m.col=C.brass
for b=1,#cuts-1 do local z0,z1=cuts[b]+0.32,cuts[b+1]-0.32 if z1-z0>0.5 then for _,side in {1,-1} do K.box(m,CFrame.new(side*(X-0.04),4.2,(z0+z1)/2),V(0.1,0.13,z1-z0),0.03) end end end
for _,p in B.ports do local cf=CFrame.lookAlong(V(p[1]*X,PY,p[2]),V(p[1],0,0)) m.col=C.brass K.lathe(m,cf,{{PR+0.34,-0.02},{PR+0.34,0.1},{PR+0.28,0.17},{PR+0.1,0.19},{PR,0.13},{PR-0.02,-0.1}},32)
	for j=0,7 do local a=(j+0.5)/8*2*math.pi K.bolt(m,cf*V(math.cos(a)*(PR+0.2),math.sin(a)*(PR+0.2),0.17),V(-p[1],0,0),0.065) end m.col=C.brassD K.box(m,cf*CFrame.new(0,PR+0.36,0.14),V(0.5,0.16,0.2),0.04) end
-- door frames: a thick rounded coaming on both faces, bolts, sill plate
for _,w in B.walls do
	local function ring(o,z) local r={} for _,p in I.rrect(w[2],d.cy,d.hx+o,d.hy+o,d.r+o,6) do table.insert(r,V(p.X,p.Y,z)) end return r end
	m.col=C.steelD K.loft(m,{ring(0.34,w[1]-0.34),ring(0.08,w[1]-0.42),ring(-0.05,w[1]-0.3),ring(-0.05,w[1]+0.3),ring(0.08,w[1]+0.42),ring(0.34,w[1]+0.34)},true,nil,false,true)
	for _,s in {-1,1} do m.col=C.brass local bw=I.rrect(w[2],d.cy,d.hx+0.2,d.hy+0.2,d.r+0.2,3) for i,p in bw do local q=bw[i%#bw+1] local n=math.max(1,math.floor((q-p).Magnitude/1.0)) for k=0,n-1 do local e=p:Lerp(q,k/n) if e.Y>0.3 then K.bolt(m,V(e.X,e.Y,w[1]+s*0.4),V(0,0,s),0.07) end end end
		m.col=C.orange K.box(m,CFrame.new(w[2],0.16,w[1]+s*0.5),V(2.6,0.1,0.22),0.03)
		-- dogs around the frame
		m.col=C.brass for _,y in {2.2,5.4} do for _,e in {-1,1} do K.box(m,CFrame.new(w[2]+e*(d.hx+0.34),y,w[1]+s*0.42),V(0.42,0.2,0.16),0.04) end end end
end
local t2=I.part(m,"Trim",Enum.Material.Metal)
return t1.." "..t3.." "..t2
