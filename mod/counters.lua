-- Optional Garden Space+ panel. Only guest hooks read game memory.
if tostring(rex.version)~="0.10.0.24-dev.gbd833a2" or not rex.draw then return end
local draw,m,cv,input=rex.draw,rex.mem,rex.cvar,rex.input
local option,key,details="gsp_show_counts","gsp_toggle_key","gsp_details"
local category="TiP/Gameplay"
cv.boolean(option,false,category,"Show the Garden Space+ panel")
cv.string(key,"F10",category,"Garden Space+ shortcut with Shift (empty disables)")
cv.boolean(details,false,category,"Show extra Garden Space+ diagnostics")
local prefix="gsp.panel."
local lab=os.getenv("GSP_DRIVE")=="1"
local function trace(s) if lab then rex.log("GSP panel "..s) end end
local pending,last,slot,status=nil,nil,nil,"No save yet"
local sample,visible,updated=nil,false,0
local function hide()
  if visible then draw.clear(prefix) visible=false end
end
local function leave()
  sample=nil
  hide()
end
rex.hook(0x823D3398,leave)
-- During Save and Quit the old garden still ticks underneath the loading
-- screen (1 -> 11 -> 2 -> 3). Do not republish that garden's snapshot.
local leaving=false
rex.hook(0x8261F2B8,function(c)
  local mode=c.r4 & 0xffffffff
  leaving=mode==1 or mode==11 or mode==2 or mode==3
  leave()
end)
rex.hook(0x8227E6B0,function()
  leaving=false
  leave()
  pending,last,slot,status=nil,nil,nil,"No save yet"
end)
rex.hook(0x821C5D40,function(c)
  local p,size=c.r6 & 0xffffffff,c.r7 & 0xffffffff
  if slot and size>=0x148 and p~=0 and m.u32(p+0x34)==1234 then
    pending=size+0x400 -- two 512-byte file sectors outside the submitted stream
    status="Saving..."
  end
end)
rex.hook(0x825442F0,function(c)
  local unit=c.r3 & 0xffffffff
  slot=m.u32(unit)==0 and m.u32(unit+0x38) or nil
  if slot==0 then slot=nil end
end)
rex.hook_after(0x825442F0,function()
  if slot and pending then
    local state=m.u32(slot)
    if state==3 or m.u32(slot+4)~=0 then
      pending,status=nil,"Write failed"
    elseif state==2 then
      last,pending,status=pending,nil,"Saved"
      trace("complete bytes="..last)
    end
  end
  slot=nil
end)
rex.hook(0x824CB440,function(c)
  if (c.r4 & 0xffffffff)==0x100 then pending,status=nil,"Save warning" end
end)

local labels={{"Animals",0},{"Helpers",2},{"Plants",5},{"Trees",6},{"Eggs",12},{"Paving",24},
              {"Fruit",17},{"Homes",18},{"Contracts",9," / 5"},{"Crates",10," / 4"}}
local stamp=0
rex.hook_after(0x823D6390,function()
  if leaving then return end
  local t=rex.now()
  if t-stamp<0.15 then return end
  stamp=t
  if not cv.get(option) then sample=nil return end
  local s={at=t,ratio=m.f32(0x83A61620),total=m.u32(0x83A61470),
    free=m.u32(0x83A5A8B8),charge=m.u32(0x83A5A8A8)+m.u32(0x83A5A8AC)}
  for i,row in ipairs(labels) do s[i]=m.u32(0x83A612E4+4*row[2]) end
  sample=s
end)

local mint,gold,white,muted=0x85EBC0,0xFFCD75,0xF6F8F2,0xB8CFD1
local function panel(s)
  local extra=cv.get(details)
  local x,y,w=0.024,0.145,0.275
  local function opts(id,rgb,alpha)
    return {key=prefix..id,rgb=rgb,alpha=alpha or 1,seconds=0.65}
  end
  local function box(id,l,t,width,height,rgb,alpha,r)
    local o=opts(id,rgb,alpha)
    o.rounding=r
    draw.rect(x+l,y+t,width,height,o)
  end
  local function label(id,str,l,t,size,rgb,align)
    local o=opts(id,rgb)
    o.size,o.align=size,align or "left"
    draw.text(str,x+l,y+t,o)
  end
  local p=s.ratio
  if p~=p or p<0 then p=0 end
  p=math.min(p,1)
  local tint=p>=0.9 and 0xFF9284 or p>=0.75 and gold or mint
  box("base",0,0,w,extra and 0.474 or 0.426,0x0D222B,0.94,0.018)
  draw.circle(x+0.018,y+0.033,0.007,opts("light",tint))
  label("title","Garden Space+",0.03,0.032,0.027,white)
  label("percent",string.format("%.1f%%",p*100),w-0.015,0.032,0.027,tint,"right")
  label("model","Estimated game budget",0.015,0.068,0.019,muted)
  box("track",0.015,0.089,w-0.03,0.012,0x36515B,1,0.006)
  if p>0 then box("used",0.015,0.089,(w-0.03)*p,0.012,tint,1,0.006)
  else draw.remove(prefix.."used") end
  label("scope","Budgeted objects",0.015,0.133,0.021,mint)
  label("total",tostring(s.total),w-0.015,0.133,0.022,white,"right")
  for i,row in ipairs(labels) do
    local left=i%2==1
    local t=0.17+((i-1)//2)*0.033
    label("l"..i,row[1],left and 0.015 or 0.147,t,0.018,muted)
    label("c"..i,s[i]..(row[3] or ""),left and 0.126 or w-0.015,t,0.019,white,"right")
  end
  label("note","Includes visitors and off-screen animals",0.015,0.335,0.016,muted)
  draw.line(x+0.015,y+0.358,x+w-0.015,y+0.358,opts("line",0x36515B))
  label("state",status,0.015,0.39,0.019,status=="Saved" and mint or gold)
  label("size",last and string.format("Last save   %.2f MiB",last/1048576) or "Last save   --",
        w-0.015,0.39,0.018,white,"right")
  if extra then
    label("diagnostic",string.format("Model   %.1f MiB charged    %.1f MiB free",
      s.charge/1048576,s.free/1048576),0.015,0.439,0.017,muted)
  else draw.remove(prefix.."diagnostic") end
end
local frames,cost,disabled=0,0,false
local held=false
local function frame()
  local k=cv.get(key)
  -- pressed() has a shared edge. Track this chord privately so we do
  -- not consume the underlying key from a second mod.
  if input and k and k~="" and input.available() then
    local down=input.down(k)
    if down and not held and input.accepts() and input.down("Shift") then
      cv.set(option,not cv.get(option))
    end
    held=down
  else held=false end
  local now=rex.now()
  if not sample or now-sample.at>0.55 or not cv.get(option) then hide() return end
  if visible and now-updated<0.2 then return end
  visible,updated=true,now
  panel(sample)
  if lab then
    frames,cost=frames+1,cost+rex.now()-now
    if frames==1 or frames%50==0 then
      trace(string.format("updates=%d avg_us=%.1f animals=%d status=%s input=%s",frames,cost*1e6/frames,sample[1],status,tostring(input.available())))
    end
  end
end
rex.on("frame",function()
  if disabled then return end
  local ok,err=pcall(frame)
  if not ok then
    disabled=true
    hide()
    rex.warn("GSP panel unavailable "..tostring(err))
  end
end)
rex.log("GSP panel registered")
