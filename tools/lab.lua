-- Disposable lab only. No production installation or desktop key events.
if os.getenv("GSP_DRIVE") ~= "1" then return end
local root=os.getenv("GSP_LAB")
local function log(s) rex.log("GSP LAB "..s) end
local function norm(s) return (s or ""):lower():gsub("\\","/"):gsub("/+$","") end
local actual=rex.cvar.get("user_data_root")
log("runtime="..tostring(rex.version).." screen_text="..type(rex.screen_text).." root="..tostring(actual))
if not root or norm(actual)~=norm(root.."/profile") then return end
local drawOk,drawError=pcall(function()
  rex.draw.rect(0,0,0.01,0.01,{key="gsp.lab.sample",alpha=0})
  rex.draw.remove("gsp.lab.sample")
  rex.draw.clear("gsp.lab.")
  log("input available="..tostring(rex.input.available()).." accepts="..tostring(rex.input.accepts()))
end)
log("API probe="..tostring(drawOk).." "..tostring(drawError))
local keys={}
for key in pairs(rex) do table.insert(keys,key) end
table.sort(keys)
log("lua="..table.concat(keys,","))
for _,group in ipairs({"draw","cvar","input"}) do
  local set=rex[group]
  local names={}
  if type(set)=="table" then for k in pairs(set) do table.insert(names,k) end end
  log(group.."="..type(set).." "..table.concat(names,","))
end
local ok,err=pcall(rex.screen_text,"GSP isolated garden")
log("screen_text="..tostring(ok).." "..tostring(err))
if os.getenv("GSP_FAILURE")=="persisted" and not rex.cvar.exists("UnlimitedGardenSpace") then
  rex.cvar.boolean("UnlimitedGardenSpace",true,"Lab","Inactive mod CVar simulation")
  log("stale setting="..tostring(rex.cvar.get("UnlimitedGardenSpace")))
end
local m=rex.mem


local function at(addr,fn)
  if rex.hookable(addr) then rex.hook(addr,fn) else log(string.format("missing=%08X",addr)) end
end
at(0x823D3398,function(c) log("frontend="..(c.r4 & 0xffffffff)) end)
if not os.getenv("GSP_MENUS") then at(0x8261F2B8,function(c) log("border="..(c.r4 & 0xffffffff)) end) end
at(0x824DA050,function(c) log("profile="..(c.r3 & 0xffffffff)) end)
at(0x8227E588,function() log("load") end)

if os.getenv("GSP_FAILURE")=="corrupt" then
  at(0x8261E640,function(c)
    local a=c.r3 & 0xffffffff
    if m.u32(a+0x240)~=6 then return end
    local task=m.u32(a+0x260)
    if task==0 or m.u32(task+12)~=0x26 then return end
    local p=m.u32(task+0x18)
    if p~=0 and m.u32(task+0x41c)>=0x148 and m.u32(p+0x34)==1234 then
      log("invalidating in-memory root only")
      m.set_u32(p+0x78,0)
    end
  end)
end
local title,menu=0,0
local switching=os.getenv("GSP_SWITCHGARDEN")
local second=false
local returning=false
local jff=os.getenv("GSP_JFF")~=nil
at(0x823D2490,function(c) log("notify="..(c.r4 & 0xffffffff)) end)
at(0x823D0FC8,function(c)
  local scene=c.r3 & 0xffffffff
  if m.u32(scene+0x36c)==6 then
    menu=menu+1
    if menu==95 then
      local profile=rex.call(0x824D9ED8)
      log("available="..profile.." profileStage="..m.u32(0x83A5A820))
      local file=assert(io.open(root..(second and "/other.header" or "/garden.header"),"rb"))
      local data=file:read(0x134)
      file:close()
      if #data~=0x134 or profile==0 then return end
      returning=false
      m.set_bytes(scene+0x4a0,data)
      log("device="..m.u32(scene+0x4a0).." name="..m.u32(scene+0x5a8))
      m.set_u32(0x83dbed80,jff and 1 or 0)
      m.set_u32(scene+0x44c,1)
      rex.call(0x82544018,0,m.u32(scene+0x4a0))
      rex.call(0x823D3398,scene,0x1b)
    end
  elseif m.u32(scene+0x36c)==3 then
    title=title+1
    if title==100 and m.u32(0x83dbd4ec)<4 then rex.call(0x824D9E58,0,1) end
    if title==250 then
      log("title confirmation profile="..rex.call(0x824D9ED8))
      m.set_u8(scene+0x5ec,0)
      rex.call(0x823D2490,scene,1)
    end
  end
end)
local courting=os.getenv("GSP_COURT")
local candidates={}
local function populate(amount,tag,kind,offset)
  local scene=rex.call(0x824E1120)
  if scene==0 then log("no garden") return end
  local point=rex.call(0x82223D40,32,0)
  if point==0 then return end
  local side=math.ceil(math.sqrt(amount))
  local made=0
  for i=0,amount-1 do
    if type(tag)=="table" then error("expected single tag") end
    local ok=rex.call(0x824DC2B8,tag,kind)
    if ok==0 then log("rejected reason="..m.u32(0x83a61610)) break end
    -- Keep pressure actors away from the existing house and courtship.
    local spread=(courting or os.getenv('GSP_MENUS')) and kind==0
    m.set_f32(point,spread and 60+(i%side)*19 or (i%side-side/2)*1.25+(offset or 0))
    m.set_f32(point+4,0.1)
    m.set_f32(point+8,spread and 60+(i//side)*19 or (i//side-side/2)*1.25)
    local avatar=rex.call(0x82575C30,scene,point,point+16,0,tag,0,0,0)
    if avatar==0 then log("creation failed") break end
    made=made+1
    if i%100==0 then log("created="..made.." count="..m.u32(0x83A612E4+kind*4)) end
  end
  rex.call(0x82223DC0,point,0)
  log("population made="..made.." count="..m.u32(0x83A612E4+kind*4).." canAdd="..rex.call(0x824DC2B8,tag,kind))
end
local lastFlags
at(0x825914D0,function(c)
  local flags=(c.r3 & 0xffffffff)..","..(c.r4 & 0xffffffff)..","..(c.r5 & 0xffffffff)
  if flags~=lastFlags then log("save flags="..flags) lastFlags=flags end
end)
-- Replay the native Journal's contribution queries with a temporary
-- display scale. Do not invoke a texture setter with a fake UI control.
local contribution
rex.hook_after(0x824DD2A0,function(c) contribution=c.f1 end)
local function journal()
  local scale=m.f32(0x83a6162c)
  local total,n,excluded=0,0,0
  local terms={}
  m.set_f32(0x83a6162c,1)
  local ok,err=pcall(function()
    for tag=0,2259 do
      if m.u32(0x83a5a8f0+tag*4)>0 and rex.call(0x825A2168,tag)~=0 then
        if rex.call(0x824DD238,tag)==0 then
          contribution=nil
          rex.call(0x824DD2A0,tag)
          assert(contribution,"floating-point result unavailable")
          n=n+1 total=total+contribution
          terms[n]=contribution
        else excluded=excluded+1 end
      end
    end
  end)
  m.set_f32(0x83a6162c,scale)
  if not ok then log("journal query failed "..tostring(err)) return end
  local scaled=total>0 and m.f32(0x83a61624)*100/total or 0
  local used,part=0,0
  for _,v in ipairs(terms) do
    part=part+scaled*v
    if part>=1 and v>0 then
      local cells=math.floor(part-0.49999999)
      used=math.min(99,used+cells) part=part-cells
    end
  end
  log(string.format("journal tags=%d excluded=%d raw=%.4f scale=%.5f predictedCells=%d weight=%.5f legacy=%.5f",n,excluded,total,scaled,used,m.f32(0x83a61618),m.f32(0x83a6161c)))
end
local playing=0
-- Exercise the Journal and the actual single-player pause wheel.
local menus=os.getenv("GSP_MENUS")
local beginMenu
if menus then
  local phase,ticks="idle",0
  local quitting=false
  local function change(next)
    log("ui action="..next)
    phase,ticks=next,0
  end
  local function openChart(option)
    if m.u32(0x82ba1618)~=0 or m.u32(0x83dbd4e8)==0 then return end
    -- The guide command takes a selected row (+A0) and action ID in
    -- +4C + row*20. No caller scene is waiting for a return notification.
    local command=rex.call(0x82223D40,0xb0,0)
    if command==0 then return end
    m.set_u32(command+0xa0,0)
    m.set_u32(command+0x4c,option+6)
    change(option==1 and "categories" or "terrain")
    rex.call(0x825B64A8,command,0xffffffff,0)
    rex.call(0x82223DC0,command,0)
  end
  beginMenu=function() openChart(1) end
  at(0x82617538,function(c)
    if phase~="categories" and phase~="terrain" then return end
    ticks=ticks+1
    if ticks~=240 then return end
    local ui=m.u32(0x83dbd4e8)
    if ui==0 then return end
    change(phase=="categories" and "between" or "start")
    rex.call(0x825B63A8,m.u32(ui+100),1,0)
  end)
  at(0x82253200,function(c)
    if (c.r3 & 0xffffffff)~=m.u32(0x82c4ac60)+4 then return end
    if phase=="between" or phase=="start" or phase=="saved" then
      ticks=ticks+1
      if phase=="between" and ticks>=150 then openChart(0)
      elseif phase=="saved" and ticks>=300 and m.u32(0x82c54c04)==0 and rex.call(0x82543F40)==0 then
        quitting=true
        change("start")
      elseif phase=="start" and m.u32(0x82ba1618)==0 and ticks>=240 and ticks<1440
          and ticks%240<4 and m.u32(0x83dbdc24)==0 then
        if ticks%240==0 then log("pause requested tick="..ticks) end
        m.set_u16((c.r4 & 0xffffffff)+4,0x10)
      end
    end
  end)
  at(0x8261F2B8,function(c)
    if phase=="leaving" and not second then
      second,jff,returning=true,not jff,true
      title,menu,playing=0,0,0
      change("loading")
    end
  end)
  at(0x825CC6B8,function(c)
    log(string.format("pause wheel=%08X page=%X",c.r3 & 0xffffffff,c.r4 & 0xffffffff))
  end)
  at(0x8263AEF8,function(c)
    local ui=c.r3 & 0xffffffff
    if m.u32(ui+0x2c8)~=5 or returning then return end
    local page=m.u32(ui+0x33c)
    if phase=="start" and page==9 then change("press") end
    if phase=="press" and page==9 then
      ticks=ticks+1
      if ticks==70 then
        change("confirm")
        rex.call(0x825CBAF0,ui,quitting and 0x9a or 0x99)
      end
    elseif phase=="confirm" and page==(quitting and 11 or 10) then
      ticks=ticks+1
      if ticks==80 then
        change(quitting and "leaving" or "saved")
        rex.call(0x825CBAF0,ui,quitting and 0x9c or 0x9b)
      end
    end
  end)
  at(0x825B3CA0,function(c)
    if not second then
      second,jff,returning=true,not jff,true
      title,menu,playing=0,0,0
      change("return")
    end
  end)
end
local ready={}
local seen={}
local travel=os.getenv("GSP_TRAVEL")
local paired=false
if courting then
  for _,address in ipairs({0x823EA6B8,0x824E2FF8,0x8261FF98,0x82620EE8,0x823EC280,0x823E8460,0x82617AA8}) do
    at(address,function(c) log(string.format("stage=%08X a=%08X b=%08X",address,c.r3 & 0xffffffff,c.r4 & 0xffffffff)) end)
  end
  local phase,lastMode=0,-1
  local confirmed=false
  local stork,hatching
  at(0x824372E0,function(c) log(string.format("approach end a=%08X b=%08X",c.r4 & 0xffffffff,c.r5 & 0xffffffff)) end)
  at(0x8240BF68,function(c) stork=c.r3 & 0xffffffff end)
  rex.hook_after(0x8240BF68,function()
    local job=m.u32(stork+0x290)
    if job~=0 then
      log(string.format("stork egg=%08X parents=%08X/%08X",m.u32(job+0x1c),m.u32(job+0xc),m.u32(job+0x12)))
    end
  end)
  at(0x82588800,function(c)
    if hatching then log(string.format("hatch resident child=%08X value=%d",c.r3 & 0xffffffff,c.r4 & 0xffffffff)) end
  end)
  at(0x82337A40,function(c)
    log(string.format("hatch parent setup egg=%08X child=%08X",c.r3 & 0xffffffff,c.r4 & 0xffffffff))
  end)
  at(0x8252BB50,function(c)
    if confirmed then log(string.format("history type=%08X key=%08X quantity=%d",c.r4 & 0xffffffff,c.r5 & 0xffffffff,c.r6 & 0xffffffff)) end
  end)
  at(0x8240BBB8,function(c)
    local p,q=c.r6 & 0xffffffff,c.r7 & 0xffffffff
    if p~=0 and q~=0 then log(string.format("delivery parents=%08X/%08X",m.u32(p),m.u32(q))) end
  end)
  at(0x82334638,function(c) hatching=c.r3 & 0xffffffff end)
  rex.hook_after(0x82334638,function(c)
    if hatching then
      for _,off in ipairs({0xed4,0xed8}) do
        local child=m.u32(hatching+off)
        if child~=0 then log(string.format('hatch source=%08X child=%08X tag=%d uid=%08X',hatching,child,m.u32(child+0x84),m.u32(child+0x14))) end
      end
    end
    hatching=nil
  end)
  local function position(a)
    local p=a+(m.u32(a+0x74)~=0 and 0x2c0 or 0x68)
    return m.f32(p),m.f32(p+8)
  end
  local walking=0
  local prev={}
  local function trace(ctrl,i)
    local pair=m.u32(ctrl+0xa0)
    if pair==0 then return end
    local a=m.u32(pair+i*0x24)
    if a==0 then return end
    local s,b,mind=m.u32(a+0x968),m.u32(a+0x970),m.u32(a+0x96c)
    if s==0 or b==0 or mind==0 then return end
    local h=m.u32(s+0x14f0)
    local goal=m.u32(mind+0xa8)
    local detail=string.format("p%d=%08X uid=%08X step=%d sub=%X home=%08X ref=%08X reservation=%08X valid=%08X use=%d goal=%08X/%X body=%d/%d/%d",
      i,a,m.u32(a+0x14),m.u32(ctrl+0xb4+4*i),m.u32(s+0x1328),m.u32(s+0x6bc),m.u32(s+0x14ec),h,h~=0 and m.u32(h+4) or 0,m.u32(s+0x14f8),goal,goal~=0 and m.u32(goal+8) or 0,m.u8(b+0x41b),m.u8(b+0x426),m.u8(b+0x444))
    if goal~=0 and m.u32(goal+8)==0x14 and walking%90==1 then
      log(string.format("path p%d t=%d delta=%.4f node=%08X wait=%08X contact=%d other=%08X retries=%d",
        i,walking,m.f32(a+0x7c),m.u32(b+0x8c0),m.u32(goal+0x38),m.u32(mind+0x188),m.u32(mind+0x190),m.u32(b+0x570)))
    end
    if detail~=prev[i] or walking%300==1 then
      log(string.format("entry t=%d %s alert=%d",walking,detail,m.u32(0x83dbdc24)))
      prev[i]=detail
    end
  end
  at(0x823E9818,function(c)
    local ctrl=c.r3 & 0xffffffff
    local state=m.u32(ctrl+0xd0)
    if state==10 or state==16 or state==17 then
      walking=walking+1
      if state==10 then trace(ctrl,0) trace(ctrl,1) end
      if walking%180==1 then
        local pair=m.u32(ctrl+0xa0)
        local house=m.u32(ctrl+0x100)
        local function info(a)
          if a==0 then return "none" end
          local x,z=position(a)
          return string.format("%08X@%.1f/%.1f",a,x,z)
        end
        if pair~=0 then
          log(string.format("walk mode=%d status=%d/%d house=%s first=%s second=%s camera=%08X prompt=%08X",
              state,m.u32(ctrl+0xb4),m.u32(ctrl+0xb8),info(house),info(m.u32(pair)),info(m.u32(pair+0x24)),
              m.u32(ctrl+0x114),m.u32(ctrl+0x110)))
        end
      end
      if state==16 and walking%60==0 then
        local id=m.u32(ctrl+0x110)
        local ui=m.u32(0x83dbd4e8)
        if ui~=0 and id>>16==0x72 then
          local handle=rex.call(0x82297CC8,m.u32(ui+0x54),id)
          if handle~=0 then
            local pip=rex.call(0x822980E8,handle)
            if pip~=0 and m.u32(pip+0x228)==0 then rex.call(0x8262C968,pip) end
          end
        end
      end
    end
  end)
  -- Scoped guest A edges for tutorial speech and results. Never write
  -- input to the Windows desktop or change a score, timer or maze state.
  local pads,ackWait=0,0
  at(0x82253200,function(c)
    if confirmed or lastMode<0 or (c.r3 & 0xffffffff)~=m.u32(0x82c4ac60)+4 then return end
    pads=pads+1
    if lastMode==1 or lastMode==7 or m.u32(0x83dbdc24)~=0 then
      if pads%48<4 then m.set_u16((c.r4 & 0xffffffff)+4,0x1000) end
      if pads%120==1 then log("maze prompt pads="..pads.." alert="..m.u32(0x83dbdc24)) end
    end
  end)
  local function stick(g,x,y)
    local pad=m.u32(g+0x224)
    if pad==0 then return end
    local row=m.u32(pad+0x14)
    if row>1 then return end
    m.set_f32(pad+0x28+40*row,x)
    m.set_f32(pad+0x2c+40*row,y)
  end
  at(0x823EF078,function(c)
    local g=c.r3 & 0xffffffff
    local mode=m.u32(g+0x168)
    if mode~=lastMode then log("maze mode="..mode.." nativeResult="..m.u32(g+0x178)) lastMode=mode end
    if mode==5 or mode==8 or ((mode==1 or mode==3) and m.u32(0x83dbdc24)~=0) then
      ackWait=ackWait+1
      if ackWait==60 then
        -- Resolve only the active minigame prompt using the same handle
        -- classes as uiGameAlertCheckViewed. Never supply a result code.
        local id=m.u32(g+0x888)
        local ui=m.u32(0x83dbd4e8)
        local kind=id>>16
        log(string.format("maze tutorial handle=%08X",id))
        if ui~=0 and (kind==0x72 or (kind>=0x81 and kind<=0x87)) then
          local handle=rex.call(0x82297CC8,m.u32(ui+0x54),id)
          if handle~=0 then
            if kind==0x72 then
              local pip=rex.call(0x822980E8,handle)
              if pip~=0 and m.u32(pip+0x228)==0 then rex.call(0x8262C968,pip) end
            else
              local alert=rex.call(0x82523C98,handle)
              if alert~=0 and m.u32(alert+0x42c)==0 then rex.call(0x825D40E0,alert,0) end
            end
          end
        end
        ackWait=0
      end
    else ackWait=0 end
    if mode==3 then paired=true end
    if mode==7 and not confirmed and m.u32(g+0x9c0)==7 and m.u32(g+0x9ec)~=0 then
      -- The game has awarded all points, finished counting and enabled
      -- Continue. Dispatch only the same UI command as the results screen.
      local msg=rex.call(0x82223D40,128,0)
      if msg~=0 then
        confirmed=true
        m.set_u32(msg,0x127)
        m.set_u32(msg+4,msg+64)
        m.set_u32(msg+64,0x53)
        log("maze results continue")
        rex.call(0x82621428,m.u32(g+0x9ec),msg)
        rex.call(0x82223DC0,msg,0)
      end
    end
    if mode==2 then stick(g,0,0.8) end
  end)
  -- Sample the same live rows as the game's contact test. Route using
  -- stick axes only. Keep maze timers, hearts, collision and rewards native.
  local collected={}
  at(0x823F1290,function(c)
    local row=c.r4 & 0xffffffff
    local flags=m.u32(m.u32(row))
    if flags & 0xb8 == 0x80 then collected[row]=true end
    log(string.format("maze contact=%X at %.1f/%.1f",flags,m.f32(row+0x40),m.f32(row+0x48)))
  end)
  -- Flood a small steering grid when a goal changes. Inflate visible obstacles
  -- to leave enough space for the native animal's turning and braking.
  local path,goal,lastX,lastZ={},nil,nil,nil
  local function plan(x,z,tx,tz,walls,radius)
    local function cell(x,z) return math.floor(x/4+32.5)+math.floor(z/4+32.5)*65 end
    local function point(i) return (i%65-32)*4,(i//65-32)*4 end
    local blocked={}
    for _,w in ipairs(walls) do
      local center=cell(w[1],w[2])
      for a=-5,5 do for b=-5,5 do
        local k=center+a+65*b
        local q,r=point(k)
        if (q-w[1])^2+(r-w[2])^2<radius^2 then blocked[k]=true end
      end end
    end
    local start=cell(x,z)
    local queue,via={start},{[start]=start}
    local head=1
    while queue[head] do
      local at=queue[head]
      head=head+1
      local px,pz=point(at)
      if (px-tx)^2+(pz-tz)^2<16 then
        local rev={{tx,tz}}
        while at~=start do
          rev[#rev+1]={point(at)}
          at=via[at]
        end
        return rev
      end
      for _,step in ipairs({1,-1,65,-65,64,-64,66,-66}) do
        local next=at+step
        local nx,nz=point(next)
        if math.abs(nx)<=116 and math.abs(nz)<=116 and not blocked[next] and not via[next] then
          via[next]=at queue[#queue+1]=next
        end
      end
    end
  end
  local function route(g,x,z,tx,tz)
    local field=m.u32(g+0x218)
    local first,last=m.u32(field+8),m.u32(field+12)
    local radius=m.f32(m.u32(field+4)+0x54)
    local got,need=m.u32(g+0x238),m.u32(g+0x23c)
    local hearts,walls={},{}
    if last-first>0x5c*2048 then return 0,0 end
    for p=first,last-1,0x5c do
      local flags=m.u32(m.u32(p))
      if flags & 0x100==0 then
        local px,pz=m.f32(p+0x40),m.f32(p+0x48)
        if flags & 0xb8==0x80 and not collected[p] then
          hearts[#hearts+1]={px,pz}
        elseif flags & 0xb8==0 then
          walls[#walls+1]={px,pz}
        end
      end
    end
    local function distance(pt)
      return (pt[1]-x)^2+(pt[2]-z)^2
    end
    if need>got and #hearts>0 then
      table.sort(hearts,function(a,b) return distance(a)<distance(b) end)
      tx,tz=hearts[1][1],hearts[1][2]
    end
    local aim=string.format("%.0f/%.0f",tx,tz)
    if goal~=aim or phase%60==1 then
      goal=aim
      path=plan(x,z,tx,tz,walls,radius+7) or plan(x,z,tx,tz,walls,radius+4) or {}
    end
    while #path>1 and distance(path[#path])<=9^2 do path[#path]=nil end
    if #path>0 then tx,tz=path[#path][1],path[#path][2] end
    local vx,vz=x-(lastX or x),z-(lastZ or z)
    lastX,lastZ=x,z
    if phase==1 or phase%45==0 then
      log(string.format("maze score=%d/%d timer=%.1f hearts=%d obstacles=%d radius=%.1f aim=%.1f/%.1f",
        got,need,m.f32(g+0x184),#hearts,#walls,radius,tx,tz))
    end
    local dx,dz=tx-x-vx*3,tz-z-vz*3
    local d=math.max(0.01,math.sqrt(dx*dx+dz*dz))
    -- Choose a clear heading, steering around the edges of nearby obstacles.
    local angle=math.atan(dz,dx)
    local best,ux,uz=-1e6,0,0
    local near={}
    for _,pt in ipairs(walls) do
      if distance(pt)<(radius+28)^2 then near[#near+1]=pt end
    end
    for i=-16,15 do
      local a=angle+i*math.pi/16
      local vx,vz=math.cos(a),math.sin(a)
      local score=math.cos(a-angle)
      for _,pt in ipairs(near) do
        local u,v=pt[1]-x,pt[2]-z
        local t=math.min(u*vx+v*vz,16)
        if t>0 then
          local delta=math.sqrt((u-t*vx)^2+(v-t*vz)^2)-radius
          if delta<5 then score=score-(5-delta)*0.7 end
        end
      end
      if score>best then best,ux,uz=score,vx,vz end
    end
    local throttle=#near>0 and 0.73 or 1
    return ux*throttle,-uz*throttle
  end
  at(0x823F04D8,function(c)
    phase=phase+1
    local g=c.r3 & 0xffffffff
    local a,b=m.u32(g+0x210),m.u32(g+0x214)
    if a==0 or b==0 then return end
    local x,z=position(a)
    local tx,tz=position(b)
    if phase==1 or phase%30==0 then
      log(string.format("maze t=%d self=%.3f/%.3f target=%.3f/%.3f",phase,x,z,tx,tz))
    end
    stick(g,route(g,x,z,tx,tz))
  end)
  at(0x82511698,function(c)
    if playing<1 then return end
    local a=c.r3 & 0xffffffff
    local tag=m.u32(a+0x84)
    if playing==50 or playing==300 or playing==1050 then
      if not seen[tag] then
        seen[tag]=true
        local body=m.u32(a+0x970)
        log(string.format("actor=%08X tag=%d id=%08X ready=%d adult=%d participate=%d possible=%d body=%08X",a,tag,m.u32(a+0x14),m.u32(a+0xe30),rex.call(0x8258D1C0,a),rex.call(0x8255ADC0,a,0),rex.call(0x8255B0B8,a,0,0),body))
      end
    end
    if playing<120 and tag==135 then candidates[a]=m.u32(a+0x14) end
    if candidates[a]==m.u32(a+0x14) and m.u32(a+0xe30)==1 and playing%60==0 then
      local other=ready[tag]
      if other and other~=a then
        if not paired and playing>=300 and tag==135 then
          -- Only use a real strategy whose registered owner is this actor.
          local strategy=m.u32(a+0x968)
          if strategy==0 then return end
          local ok=rex.call(0x8255B0B8,a,other,0)
          log(string.format("pair tag=%d allowed=%d a=%08X b=%08X strategy=%08X owner=%08X",tag,ok,a,other,strategy,strategy~=0 and m.u32(strategy+0x68) or 0))
          if strategy~=0 and m.u32(strategy+0x68)==a and ok==1 then
            -- Same directed-to-avatar message as the local cursor. Leave
            -- navigation, end-of-path actions and all mind goals to the game.
            rex.call(0x82589738,a,other,0)
            paired=true
            log("directed to mate")
          end
        end
      else ready[tag]=a end
    end
  end)
end
at(0x823D6390,function()
  if returning then return end
  playing=playing+1
  if playing%60==0 then ready={} end
  if playing==50 or playing==300 or playing==1050 then
    seen={}
    rex.call(0x824DD0D8)
    journal()
    log(string.format("meter phase=%d memory=%.5f overall=%.5f kind=%d free=%d cost=%d jff=%d",playing,m.f32(0x83a61620),m.f32(0x83a61624),m.u32(0x83a61628),m.u32(0x83a5a8b8),m.u32(0x83a5a8a8)+m.u32(0x83a5a8ac),m.u32(0x83dbed80)))
  end
  if playing==1 or playing%300==0 then log("playing="..playing.." paving="..m.u32(0x83A61344).." slab="..m.u32(0x83A5BF18)) end
  local amount=tonumber(os.getenv("GSP_ITEMS") or "0")
  if playing==120 and not second then
    if amount>0 then populate(amount,1418,24) end
    local animals=tonumber(os.getenv("GSP_ANIMALS") or "0")
    if os.getenv("GSP_MIXED") then
      local tags={135,80,112,3,79,96}
      for i,tag in ipairs(tags) do
        log("species="..tag)
        populate(animals//#tags+(i<=animals%#tags and 1 or 0),tag,0,(i-3.5)*5)
      end
    elseif animals>0 then populate(animals,135,0) end
  end
  if playing==155 and os.getenv("GSP_FARM") and not second then
    for _,tag in ipairs({431,441,333,1418,171,382,386}) do
      local allowed=rex.call(0x824DD5D8,tag)
      log(string.format("shop gate tag=%d allowed=%d reason=%d",tag,allowed,m.u32(0x83a61610)))
    end
    populate(18,431,28,12)
    populate(12,441,28,20)
    populate(52,333,17,-12)
  end
  if playing==180 then
    log("original="..tostring(rex.cvar.exists("UnlimitedGardenSpace") and rex.cvar.get("UnlimitedGardenSpace")).." gsp="..tostring(rex.cvar.exists("gsp_show_counts")))
    if rex.input.available() then log("shift="..tostring(rex.input.down("Shift")).." sample="..tostring(rex.input.pressed("F11"))) end
    if rex.cvar.exists("gsp_details") then rex.cvar.set("gsp_details",true) end
    log("breedCapacity="..rex.call(0x8255AF30,0).." animals="..m.u32(0x83A612E4))
    if rex.cvar.exists("gsp_show_counts") then rex.cvar.set("gsp_show_counts",true) end
  end
  if menus and not second and playing==350 then beginMenu() end
  if playing==210 and not courting and not menus then log("request="..rex.call(0x825914D0,1,1,0,0)) end
  if switching and not menus and not second and playing==540 and m.u32(0x82c54c04)==0 and rex.call(0x82543F40)==0 then
    second,jff=true,not jff
    returning=true
    title,menu,playing=0,0,0
    log("switching via native frontend")
    rex.call(0x825B3CA0,0)
    return
  end
  if travel and playing==540 then
    log("request retained canSave="..rex.call(0x82544970))
    m.set_u32(0x83dbedb0,1)
  end
  if travel and playing>550 and m.u32(0x82c54c90)~=0 and m.u32(0x82c54c04)==0 then
    travel=nil
    -- Exercise the actual single-player mode 7 reader dispatch and the
    -- mode 12 manager start without constructing a visible loading scene.
    local border=rex.call(0x82223D40,0x300,0)
    if border==0 then return end
    m.set_u32(border+0x23c,4)
    m.set_u32(border+0x240,7)
    rex.call(0x8261E640,border)
    log(string.format("mode7 next=%d bytes=%d retained=%08X",m.u32(border+0x240),m.u32(0x82c54c84),m.u32(0x82c54c90)))
    rex.call(0x8261F2B8,border,12,0)
    rex.call(0x82223DC0,border,0)
  end
  if not menus and not courting and not travel and (playing==700 or playing==1100) then
    lastFlags=nil
    log("accelerating timer")
    m.set_f32(0x83DBEDC8,0.02)
  end
end)