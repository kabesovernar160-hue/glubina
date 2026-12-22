local K=shared.SubKit local V=Vector3.new local E=16.4 local A=game:GetService("AssetService")
local ex=workspace.Submarine:FindFirstChild("Exterior") if ex then ex:Destroy() end ex=Instance.new("Model") ex.Name="Exterior" ex.Parent=workspace.Submarine shared.ExtRoot=ex table.clear(K.meshes)
function K.part(m,name,props,shade,angle)
	local lo,hi=V(1e9,1e9,1e9),V(-1e9,-1e9,-1e9)
	for _,p in m.v do lo=lo:Min(p) hi=hi:Max(p) end
	local c=(lo+hi)/2
	local mm={v={},f=m.f} for i,p in m.v do mm.v[i]=p-c end
	local em,tris=K.finish(mm,name,shade and function(p,n) return shade(p+c,n) end,angle)
	local mp=A:CreateMeshPartAsync(Content.fromObject(em),{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
	mp.Name=name mp.CFrame=CFrame.new(c)
	mp.Anchored=true mp.CanCollide=false mp.CanTouch=false mp.CanQuery=false mp.CastShadow=false mp.Locked=true
	for k,v in props do mp[k]=v end
	K.meshes[name]={em=em,tris=tris,center=c}
	local folder=shared.ExtRoot
	local old=folder:FindFirstChild(name) if old then old:Destroy() end
	mp.Parent=folder
	return tris
end

-- hull shape. With a transform set (bow, stern, sail pieces) z is in the old, short hull.
local function R0(z) if z<-21 then local t=(-21-z)/9.434 return 10.75*math.sqrt(math.max(0,1-t*t)) elseif z<=18 then return 10.75 else local t=math.min((z-18)/22.5,1) return 2.3+8.45*(0.55*(1-t*t)+0.45*0.5*(1+math.cos(math.pi*t))) end end
local function CY0(z) if z<-21 then local s=(-21-z)/8 return 5+1.3*s*s end return 5 end
local function old(z) if K.T then return z elseif z<-21-E then return z+E elseif z>18+E then return z-E else return 0 end end
function K.R(z) return R0(old(z)) end function K.CY(z) return CY0(old(z)) end
function K.H(z,deg,o) local a=math.rad(deg) local r=K.R(z)+(o or 0) return V(math.cos(a)*r,K.CY(z)+math.sin(a)*r,z) end
function K.noise(p,s) return math.noise(p.X*s+3.1,p.Y*s+7.7,p.Z*s+1.3) end
K.bow=CFrame.new(0,0,-E) K.stern=CFrame.new(0,0,E) K.sailT=CFrame.new(0,0,-10)
K.stretch=function(p) local z=p.Z if z<-8 then z-=E elseif z>8 then z+=E else z=z*(8+E)/8 end return V(p.X,p.Y,z) end
K.T=nil
K.frames={} for i=-4.5,4.5 do table.insert(K.frames,i*8.2) end
local grooves={-41,42.4,47.9,52.9} for i=-4,4 do table.insert(grooves,i*8.2) end
local rows={} for _,z in {-29,-28.2,-27,-26,-23.2,-22,-21} do table.insert(rows,{z-E,0}) end for _,z in {18,20.5,22.5,24.3,28,29.7,33.5,35,38,39.3,40.5} do table.insert(rows,{z+E,0}) end
for _,f in K.frames do table.insert(rows,{f,0}) if f<30 then table.insert(rows,{f+2.1,0}) end end
for _,g in grooves do table.insert(rows,{g-0.2,0}) table.insert(rows,{g-0.09,-0.14}) table.insert(rows,{g+0.09,-0.14}) table.insert(rows,{g+0.2,0}) end
table.sort(rows,function(a,b) return a[1]<b[1] end)
local function band(m,a0,a1,n,out)
	local rings={}
	for _,r in rows do local ring={} for j=0,n do table.insert(ring,K.H(r[1],a0+(a1-a0)*j/n,r[2]+(out or 0))) end table.insert(rings,ring) end
	K.loft(m,rings,false)
end
local function shade(base) return function(p,n)
	local v=0.9+K.noise(p,0.16)*0.22+K.noise(p,0.55)*0.10
	for _,f in K.frames do local d=math.abs(p.Z-f) if d<1.6 then v-=0.16*(1-d/1.6) end end
	for _,g in grooves do if math.abs(p.Z-g)<0.15 then v*=0.35 end end
	v*=0.80+0.20*math.clamp((n.Y+1)/1.4,0,1)
	return math.clamp(v,0.05,1)
end end
K.shade=shade local out={}
local m=K.new() band(m,-11,191,38) table.insert(out,K.part(m,"HullTop",{Color=Color3.fromRGB(226,132,38),Material=Enum.Material.Metal},shade(),40))
m=K.new() band(m,-11,-16,1) band(m,191,196,1) table.insert(out,K.part(m,"HullStripe",{Color=Color3.fromRGB(236,226,200),Material=Enum.Material.Metal},shade(),40))
m=K.new() band(m,196,344,28) table.insert(out,K.part(m,"HullBottom",{Color=Color3.fromRGB(158,60,46),Material=Enum.Material.Metal},shade(),40))
return table.concat(out,",")
