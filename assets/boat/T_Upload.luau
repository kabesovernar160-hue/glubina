local I=shared.Int local K=shared.SubKit local AS=game:GetService("AssetService") shared.Up=shared.Up or {} local U=shared.Up local log,n={},0
local list={} for _,q in {{"I",I.meshes,"interior"},{"K",K.meshes,"hull"}} do for name,d in q[2] do table.insert(list,{q[1]..":"..name,d,q[3],name}) end end
local pending=0
for _,q in list do if not U[q[1]] or U[q[1]].em~=q[2].em then pending+=1 task.spawn(function()
	for try=1,3 do local ok,a,b=pcall(function() return AS:CreatePlatformContentAsync(q[2].em,Enum.AssetType.Mesh,{Name="Glubina-4 v2 "..q[3].." "..q[4],Description="Submarine part"}) end)
		local c=ok and (typeof(a)=="Content" and a or typeof(b)=="Content" and b) if c then U[q[1]]={uri=c.Uri,em=q[2].em} n+=1 break elseif try==3 then table.insert(log,q[1]..": "..tostring(a).." "..tostring(b)) else task.wait(3) end end
	pending-=1 end) if pending>=6 then while pending>=6 do task.wait(0.2) end end end end
while pending>0 do task.wait(0.2) end
return "uploaded "..n.." of "..#list.." "..table.concat(log," | ")
