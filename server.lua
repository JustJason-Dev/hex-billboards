local resource = GetCurrentResourceName()
local boards = {}
local raw = LoadResourceFile(resource,'boards.json')
if raw then local ok,data=pcall(json.decode,raw); if ok and type(data)=='table' then boards=data end end
for id,b in pairs(boards) do if type(b.name)~='string' or not b.name:match('%S') then b.name='Billboard '..id end end
local function allowed(s) return IsPlayerAceAllowed(s,Config.Permission) end
local function vec(v)
 if type(v)~='table' then return false end
 for _,k in ipairs({'x','y','z'}) do local n=v[k]; if type(n)~='number' or n~=n or math.abs(n)>20000 then return false end end
 return true
end
local function save() SaveResourceFile(resource,'boards.json',json.encode(boards),-1); TriggerClientEvent('hex-billboards:sync',-1,boards) end
RegisterNetEvent('hex-billboards:request',function() TriggerClientEvent('hex-billboards:sync',source,boards) end)
RegisterNetEvent('hex-billboards:open',function() if allowed(source) then TriggerClientEvent('hex-billboards:editor',source) else TriggerClientEvent('hex-billboards:notice',source,'Access denied: '..Config.Permission) end end)
RegisterNetEvent('hex-billboards:save',function(b)
 local s=source
 if not allowed(s) then TriggerClientEvent('hex-billboards:notice',s,'Access denied: '..Config.Permission); return end
 if type(b)~='table' or not Config.ValidateMediaUrl(b.url) or not vec(b.a) or not vec(b.u) or not vec(b.v) then return end
 if type(b.distance)~='number' or b.distance~=b.distance or b.distance<Config.MinDistance or b.distance>Config.MaxDistance then return end
 local name=type(b.name)=='string' and b.name:match('^%s*(.-)%s*$') or ''
 if name=='' or #name>120 or name:find('%c') then TriggerClientEvent('hex-billboards:notice',s,'A valid billboard name is required'); return end
 local a,u,v=vector3(b.a.x,b.a.y,b.a.z),vector3(b.u.x,b.u.y,b.u.z),vector3(b.v.x,b.v.y,b.v.z)
 if #u<0.05 or #v<0.05 or #u>Config.MaxSize or #v>Config.MaxSize or math.abs((u.x*v.x+u.y*v.y+u.z*v.z)/(#u*#v))>0.01 then return end
 local ped=GetPlayerPed(s); if ped==0 or #(GetEntityCoords(ped)-a)>100 then return end
 local count=0; for _ in pairs(boards) do count=count+1 end
 if count>=Config.MaxBoards then TriggerClientEvent('hex-billboards:notice',s,'Billboard limit reached'); return end
 local id=tostring(os.time())..'-'..tostring(math.random(100000,999999)); while boards[id] do id=id..'x' end
 boards[id]={name=name,a=b.a,u=b.u,v=b.v,url=b.url,id=id,distance=b.distance}; save(); TriggerClientEvent('hex-billboards:notice',s,'Billboard saved: '..id)
end)
RegisterNetEvent('hex-billboards:delete',function(id) if not allowed(source) then TriggerClientEvent('hex-billboards:notice',source,'Access denied: '..Config.Permission); return end; if type(id)=='string' and boards[id] then boards[id]=nil; save(); TriggerClientEvent('hex-billboards:notice',source,'Billboard removed') end end)

RegisterNetEvent('hex-billboards:manage',function() if allowed(source) then TriggerClientEvent('hex-billboards:manager',source,boards) else TriggerClientEvent('hex-billboards:notice',source,'Access denied: '..Config.Permission) end end)

RegisterNetEvent('hex-billboards:list',function()
 local s=source
 if not allowed(s) then TriggerClientEvent('hex-billboards:notice',s,'Access denied: '..Config.Permission); return end
 TriggerClientEvent('hex-billboards:listResult',s,boards)
end)
