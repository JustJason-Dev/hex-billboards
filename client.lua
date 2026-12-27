local boards, textures = {}, {}
local geometry, pool = {}, {}
local dirty=true
local previewTexture
local function wake() dirty=true end
local editing=false
local managing=false
local managerList=false
local serial=0
local notice,untilTime='',0
local function msg(s) notice=s; untilTime=GetGameTimer()+5000 end
RegisterNetEvent('hex-billboards:notice',msg)
local function text(s,y)
 SetTextFont(4); SetTextScale(0.36,0.36); SetTextCentre(true); SetTextOutline(); BeginTextCommandDisplayText('STRING'); AddTextComponentSubstringPlayerName(s); EndTextCommandDisplayText(0.5,y)
end
local function make(url)
 serial=serial+1; local name='hexbb_'..serial
 local dui=CreateDui(('https://cfx-nui-%s/html/index.html'):format(GetCurrentResourceName()),1024,1024)
 local txd=CreateRuntimeTxd(name); CreateRuntimeTextureFromDuiHandle(txd,'media',GetDuiHandle(dui))
 local t={dui=dui,name=name,url=url,ready=false}
 CreateThread(function() local deadline=GetGameTimer()+10000; while not t.dead and not IsDuiAvailable(dui) and GetGameTimer()<deadline do Wait(50) end; if not t.dead and IsDuiAvailable(dui) then Wait(300); if not t.dead then SendDuiMessage(dui,json.encode({url=url})); t.ready=true end end end)
 return t
end
local function destroy(t) if t and not t.dead then t.dead=true; DestroyDui(t.dui) end end
local function V(t) return vector3(t.x,t.y,t.z) end
local function plain(v) return {x=v.x,y=v.y,z=v.z} end
local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
local function cross(a,b) return vector3(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x) end
local function distanceToBoard(pos,g)
 local delta=pos-g.a
 local x=math.max(0,math.min(1,dot(delta,g.u)/g.u2))
 local y=math.max(0,math.min(1,dot(delta,g.v)/g.v2))
 return #(delta-g.u*x-g.v*y)
end
local function unit(v) if #v<0.0001 then return vector3(0,0,1) end return v/#v end
local function rotate(vec,axis,angle)
 local c,s=math.cos(angle),math.sin(angle)
 return vec*c+cross(axis,vec)*s+axis*(dot(axis,vec)*(1-c))
end
local function tri(t,a,b,c,ua,va,ub,vb,uc,vc)
 DrawSpritePoly(a.x,a.y,a.z,b.x,b.y,b.z,c.x,c.y,c.z,255,255,255,255,t.name,'media',ua,va,1.0,ub,vb,1.0,uc,vc,1.0)
end
local function draw(t,a,u,v,cam,g)
 if not t or not t.ready then return end
 -- Increase the depth separation at distance to reduce coplanar z-fighting.
 -- Keep the stored geometry unchanged; this is a render-only adjustment.
 local n=g and g.normal or unit(cross(u,v))
 cam=cam or GetGameplayCamCoord()
 local center=g and g.center or a+(u+v)*0.5
 local dist=#(cam-center)
 local bias=math.min(Config.MaxRenderBias,Config.BaseRenderBias+dist*Config.RenderBiasPerMeter)
 local front=dot(cam-center,n)>=0
 if not front then n=-n end
 a=a+n*bias
 local b,c,d=a+u,a+u+v,a+v
 -- Draw only the camera-facing winding, never overlapping reverse faces.
 if front then
  tri(t,a,b,c,0.,0.,1.,0.,1.,1.); tri(t,a,c,d,0.,0.,1.,1.,0.,1.)
 else
  tri(t,c,b,a,1.,1.,1.,0.,0.,0.); tri(t,d,c,a,0.,1.,1.,1.,0.,0.)
 end
end
local function orb(p) DrawMarker(28,p.x,p.y,p.z,0.,0.,0.,0.,0.,0.,0.04,0.04,0.04,225,130,255,220,false,false,2,false,nil,nil,false) end
local function camera()
 local r=GetGameplayCamRot(2); local z,x=math.rad(r.z),math.rad(r.x); return GetGameplayCamCoord(),vector3(-math.sin(z)*math.cos(x),math.cos(z)*math.cos(x),math.sin(x))
end
local function aim(distance,snap)
 local p,d=camera(); local target=p+d*distance
 if snap then
  local endpoint=p+d*80.0
  local h=StartExpensiveSynchronousShapeTestLosProbe(p.x,p.y,p.z,endpoint.x,endpoint.y,endpoint.z,17,PlayerPedId(),7)
  local status,hit,pos,n=GetShapeTestResult(h)
  if status==2 and (hit==1 or hit==true) then return pos+unit(n)*0.012,unit(n) end
 end
 return target,-d
end
-- Default to world-up: only yaw follows the two anchors.
local function rectangle(a,b,reference,roll)
 local delta=b-a
 local horizontal=vector3(delta.x,delta.y,0.)
 if #horizontal<0.0001 then return nil end
 local r=unit(horizontal)
 local d=vector3(0.,0.,-1.)
 local n=unit(cross(d,r))
 -- Only explicit player input rotates the axes within the vertical plane.
 local rr=r*math.cos(roll)+d*math.sin(roll)
 local dd=d*math.cos(roll)-r*math.sin(roll)
 return rr*dot(delta,rr),dd*dot(delta,dd),n
end
local function keyboard()
 AddTextEntry('HEXBB_URL','Direct HTTPS image or GIF URL'); DisplayOnscreenKeyboard(1,'HEXBB_URL','','','','','',2048)
 while UpdateOnscreenKeyboard()==0 do Wait(0) end
 return GetOnscreenKeyboardResult()
end
RegisterCommand('hexbillboards',function() TriggerServerEvent('hex-billboards:open') end,false)
RegisterCommand('hexbillboardsdelete',function(_,args) if args[1] then TriggerServerEvent('hex-billboards:delete',args[1]) end end,false)
RegisterCommand('hexbillboardslist',function() TriggerServerEvent('hex-billboards:list') end,false)
RegisterNetEvent('hex-billboards:listResult',function(data) for id,b in pairs(data) do print(id,b.name or ('Billboard '..id),b.url) end; msg('Billboard IDs printed in F8') end)
RegisterNetEvent('hex-billboards:editor',function()
 if editing or managing then return end
 managing=true; managerList=false; SetNuiFocus(true,true); SendNUIMessage({action='createForm',defaultDistance=Config.Distance,minDistance=Config.MinDistance,maxDistance=Config.MaxDistance})
end)
RegisterNUICallback('place',function(data,cb)
 if not managing or editing then cb({ok=false,error='Editor unavailable'}); return end
 local name=type(data.name)=='string' and data.name:match('^%s*(.-)%s*$') or ''
 if name=='' or #name>120 or name:find('%c') then cb({ok=false,error='Enter a billboard name (maximum 120 bytes)'}); return end
 local url=type(data.url)=='string' and data.url or ''
 if not Config.ValidateMediaUrl(url) then cb({ok=false,error=Config.RestrictDomains and 'Use a direct HTTPS link from an approved image host' or 'Use a valid direct HTTPS image or GIF link'}); return end
 local renderDistance=tonumber(data.distance)
 if not renderDistance or renderDistance~=renderDistance or renderDistance<Config.MinDistance or renderDistance>Config.MaxDistance then cb({ok=false,error='Invalid rendering distance'}); return end
 managing=false; managerList=false; editing=true; SetNuiFocus(false,false); cb({ok=true})
 CreateThread(function()
 Wait(250)
 local t=make(url); previewTexture=t; local stage=1; local distance=10.; local snap=true; local guides=true; local a,b,reference,normal,u,v; local offset=0.; local roll=0.; local active=2; local finalOrigin,finalU,finalV
 while editing do
  Wait(0)
  for _,key in ipairs({38,177,14,15,172,173,174,175,44,20,47,10,11}) do DisableControlAction(0,key,true) end
  if stage==3 then
   for _,key in ipairs({30,31,32,33,34,35,44,45}) do DisableControlAction(0,key,true) end
  end
  local function pressed(k) return IsDisabledControlJustPressed(0,k) or IsControlJustPressed(0,k) end
  if pressed(14) then distance=math.max(0.5,distance-0.5) end; if pressed(15) then distance=math.min(80.,distance+0.5) end
  if pressed(47) then snap=not snap end; if pressed(20) then guides=not guides end
  local p,n
  if stage~=3 then p,n=aim(distance,snap) end
  if stage==1 then
   orb(p); text('~p~HEX BILLBOARDS~s~ | Aim top-left | E: lock | G: snap '..(snap and 'ON' or 'OFF')..' | Backspace: cancel',0.88)
   if pressed(38) then a=p; reference=unit(n); stage=2 end
   if pressed(177) then editing=false end
  else
   local step=IsControlPressed(0,21) and 0.002 or 0.02
   if stage~=3 then
   if IsDisabledControlPressed(0,174) then roll=roll-step end; if IsDisabledControlPressed(0,175) then roll=roll+step end
   if IsDisabledControlPressed(0,172) then offset=offset+step end; if IsDisabledControlPressed(0,173) then offset=offset-step end
   end

   if stage==2 then b=p end
   if stage==4 then if active==1 then a=p else b=p end end
   if stage==3 then u,v=finalU,finalV; normal=unit(cross(u,v))
   else u,v,normal=rectangle(a,b,reference,roll) end
   local valid=u and v and #u>=0.05 and #v>=0.05
   local invalidReason = not u and "Move the second corner sideways to give the billboard width" or (u and (#u<0.05 or #v<0.05)) and "Billboard width and height must be at least 0.05m" or nil
   if stage==3 and valid then
    local speed=IsControlPressed(0,21) and Config.PrecisionMoveSpeed or Config.MoveSpeed
    local amount=speed*math.min(GetFrameTime(),0.05)
    local movement=vector3(0.,0.,0.)
    local east=vector3(1.,0.,0.)
    local north=vector3(0.,1.,0.)
    local up=vector3(0.,0.,1.)
    if IsDisabledControlPressed(0,174) then movement=movement-east end
    if IsDisabledControlPressed(0,175) then movement=movement+east end
    if IsDisabledControlPressed(0,172) then movement=movement+north end
    if IsDisabledControlPressed(0,173) then movement=movement-north end
    if IsDisabledControlPressed(0,10) then movement=movement+up end
    if IsDisabledControlPressed(0,11) then movement=movement-up end
    if #movement>0 then finalOrigin=finalOrigin+unit(movement)*amount end
    local angular=math.rad(IsControlPressed(0,21) and Config.PrecisionRotateSpeed or Config.RotateSpeed)*math.min(GetFrameTime(),0.05)
    local function held(k) return IsDisabledControlPressed(0,k) and 1 or 0 end
    local yaw=(held(34)-held(35))*angular
    local pitch=(held(32)-held(33))*angular
    local spin=(held(45)-held(44))*angular
    if yaw~=0 or pitch~=0 or spin~=0 then
     local center=finalOrigin+(u+v)*0.5
     local width,height=#u,#v
     u,v=rotate(u,up,yaw),rotate(v,up,yaw)
     v=rotate(v,unit(u),pitch)
     local axis=unit(cross(u,v))
     u,v=rotate(u,axis,spin),rotate(v,axis,spin)
     u=unit(u)*width; v=unit(v-u*(dot(v,u)/dot(u,u)))*height
     finalU,finalV=u,v
     finalOrigin=center-(u+v)*0.5
    end
   end
   local origin=stage==3 and finalOrigin or a+(normal or reference)*offset
   if u then draw(t,origin,u,v) end
   if guides then
    orb(origin); orb(stage==3 and origin+u+v or b+(normal or reference)*offset)
    if u then local corners={origin,origin+u,origin+u+v,origin+v,origin}; for i=1,4 do local x,y=corners[i],corners[i+1]; DrawLine(x.x,x.y,x.z,y.x,y.y,y.z,220,150,255,220) end end
   end
   text(('~p~HEX BILLBOARDS~s~ | %.2fm x %.2fm | %s'):format(u and #u or 0,v and #v or 0,stage==2 and 'E: lock bottom-right' or stage==4 and 'E: lock adjusted corner' or 'E: save'),0.86)
   text(stage==3 and 'Arrows: N/S/E/W | PgUp/PgDn: raise/lower | A/D: yaw | W/S: pitch | Q/R: roll' or 'Arrows: roll/depth | Shift: fine | Z: guides | G: snap '..(snap and 'ON' or 'OFF')..' | Backspace: back',0.89)
   if stage==3 then text('Shift: precise | Z: guides | Backspace: edit corners',0.915) end
   if pressed(38) then if not valid then msg(invalidReason or 'Invalid billboard corners') elseif stage==2 or stage==4 then
    if math.abs(roll)<=0.0001 and b.z>a.z then
     local az,bz=a.z,b.z; a=vector3(a.x,a.y,bz); b=vector3(b.x,b.y,az)
    end
    finalU,finalV,normal=rectangle(a,b,reference,roll)
    finalOrigin=a+(normal or reference)*offset
    stage=3
   else TriggerServerEvent('hex-billboards:save',{a=plain(origin),u=plain(u),v=plain(v),url=url,name=name,distance=renderDistance}); editing=false end end
   if pressed(177) then if stage==2 then stage=1; offset=0.; roll=0. else stage=2 end end
  end
 end
 destroy(t); previewTexture=nil
 end)
end)
local function release(id)
 local t=textures[id]; if not t then return end
 textures[id]=nil; t.refs=t.refs-1
 if t.refs==0 then pool[t.url]=nil; destroy(t) end
end
local function acquire(id,url)
 local t=pool[url]
 if not t then t=make(url); t.refs=0; pool[url]=t end
 t.refs=t.refs+1; textures[id]=t
end
RegisterNetEvent('hex-billboards:sync',function(data)
 boards=data or {}; geometry={}
 for id,b in pairs(boards) do
  local a,u,v=V(b.a),V(b.u),V(b.v)
  geometry[id]={a=a,u=u,v=v,center=a+(u+v)*0.5,u2=dot(u,u),v2=dot(v,v),normal=unit(cross(u,v)),range=b.distance or Config.Distance,url=b.url}
 end
 for id,t in pairs(textures) do if not geometry[id] or geometry[id].url~=t.url then release(id) end end
 wake()
 if managing and managerList then SendNUIMessage({action='boards',boards=boards,defaultDistance=Config.Distance,position=plain(GetEntityCoords(PlayerPedId()))}) end
end)
CreateThread(function()
 Wait(1000); TriggerServerEvent('hex-billboards:request')
 local lastPos, lastScan
 while true do
  if next(geometry) then
   local pos=GetEntityCoords(PlayerPedId()); local now=GetGameTimer()
   if dirty or not lastPos or #(pos-lastPos)>=0.5 or now-lastScan>=1000 then
    dirty=false; lastPos=pos; lastScan=now
    local near={}
    for id,g in pairs(geometry) do
     local dist=distanceToBoard(pos,g)
     if dist<g.range then near[#near+1]={id=id,dist=dist} end
    end
    if #near>Config.MaxActive then table.sort(near,function(a,b) return a.dist<b.dist end) end
    local keep={}
    for i=1,math.min(#near,Config.MaxActive) do local id=near[i].id; keep[id]=true; if not textures[id] then acquire(id,geometry[id].url) end end
    for id in pairs(textures) do if not keep[id] then release(id) end end
   end
   Wait(250)
  else Wait(500) end
 end
end)
CreateThread(function()
 while true do
  local now=GetGameTimer()
  if next(textures) or now<untilTime then
   if next(textures) then
    local pos=GetEntityCoords(PlayerPedId()); local cam=GetGameplayCamCoord()
    for id,t in pairs(textures) do
     local g=geometry[id]
     if g and t.ready and distanceToBoard(pos,g)<g.range then draw(t,g.a,g.u,g.v,cam,g) end
    end
   end
   if now<untilTime then text(notice,0.92) end
   Wait(0)
  else Wait(250) end
 end
end)
AddEventHandler('onResourceStop',function(r)
 if r==GetCurrentResourceName() then
  for _,t in pairs(pool) do destroy(t) end
  destroy(previewTexture)
 end
end)

RegisterCommand('hexbillboardsadmin',function() if not editing then TriggerServerEvent('hex-billboards:manage') end end,false)
RegisterNetEvent('hex-billboards:manager',function(data)
 if editing then return end
 managing=true; managerList=true; SetNuiFocus(true,true); SendNUIMessage({action='open',boards=data,defaultDistance=Config.Distance,position=plain(GetEntityCoords(PlayerPedId()))})
end)
RegisterNUICallback('close',function(_,cb) managing=false; managerList=false; SetNuiFocus(false,false); cb({ok=true}) end)
RegisterNUICallback('delete',function(data,cb) if managing and type(data.id)=='string' then TriggerServerEvent('hex-billboards:delete',data.id) end; cb({ok=true}) end)
RegisterNUICallback('create',function(_,cb) managing=false; managerList=false; SetNuiFocus(false,false); cb({ok=true}); TriggerServerEvent('hex-billboards:open') end)
AddEventHandler('onResourceStop',function(r) if r==GetCurrentResourceName() and managing then SetNuiFocus(false,false) end end)

CreateThread(function() while true do if managing and managerList then SendNUIMessage({action="position",position=plain(GetEntityCoords(PlayerPedId()))}) end; Wait(1000) end end)
