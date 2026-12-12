-- Passive evidence only, scoped to a marked, disposable profile.
local root=os.getenv("GSP_LAB")
local function norm(s) return (s or ""):lower():gsub("\\","/"):gsub("/+$","") end
if os.getenv("GSP_OBSERVE")~="1" or not root or norm(rex.cvar.get("user_data_root"))~=norm(root.."/profile") then return end
local m=rex.mem
local function log(s) rex.log("GSP OBS "..s) end
local function observe(addr,before,after)
  if not rex.hookable(addr) then log(string.format("missing %08X",addr)) return end
  rex.hook(addr,before)
  if after then rex.hook_after(addr,after) end
end
local function count(p)
  return (m.u32(p+0x1e4c)-m.u32(p+0x1e48))//0x78
end
local pending={}
observe(0x8252B498,function(c)
  local player,award=c.r3 & 0xffffffff,c.r4 & 0xffffffff
  local id=""
  for i=0x2c,0x6f do
    local b=m.u8(award+i)
    if b==0 then break end
    id=id..string.char(b)
  end
  pending[#pending+1]={player,count(player),id}
end,function()
  local row=table.remove(pending)
  if row then log(string.format("award=%s delta=%d",row[3],count(row[1])-row[2])) end
end)
for addr,name in pairs({
  [0x825CBAF0]="wheel action", [0x825CCE98]="wheel save check", [0x825CC6B8]="wheel page",
  [0x8259CE38]="shop delivery", [0x8259CD40]="shop removal", [0x8235EFC0]="seed action",
  [0x8258C1B0]="helper dispatch", [0x823AA288]="builder state", [0x823A8F98]="builder departure",
  [0x8252B390]="master check", [0x8263D0E8]="start menu", [0x825B3CA0]="frontend request",
  [0x822D7050]="checkout buy", [0x822D7980]="checkout sell", [0x822DF468]="plant command",
  [0x82453BC0]="evolve init", [0x82453C98]="evolve release", [0x824CB440]="character event",
  [0x825914D0]="save request", [0x8261F2B8]="border", [0x823D3398]="frontend",
  [0x823EA6B8]="romance", [0x82337A40]="egg and child", [0x82589738]="direct",
}) do
  observe(addr,function(c)
    if addr==0x824CB440 then
      local event=c.r4 & 0xffffffff
      if event~=0x100 and event~=0x98 and event~=0xa3 and event~=0xa4 then return end
      log(string.format("warning candidate=%X overall=%.5f",event,m.f32(0x83a61624)))
    end
    log(string.format("%s r3=%08X r4=%08X",name,c.r3 & 0xffffffff,c.r4 & 0xffffffff))
  end)
end
local chart
observe(0x82617D60,function(c)
  chart={option=c.r4 & 0xffffffff,cells=0}
end,function()
  if chart then
    log(string.format("journal option=%d textures=%d usedCells=%d ratio=%.4f",
      chart.option,chart.cells,chart.used or -1,m.f32(0x83a61624)))
    chart=nil
  end
end)
observe(0x82298680,function() if chart then chart.cells=chart.cells+1 end end)
local used
observe(0x82617AA8,function(c) used=c.r4 & 0xffffffff end,function()
  if chart and used and used~=0 then chart.used=m.u32(used) end
  used=nil
end)
-- Class charges provide context for observed actions. The counts include
-- visitors and are not proof of a completed transaction by themselves.
local snapshot,frames=nil,0
observe(0x823D6390,function()
  frames=frames+1
  if frames%60~=1 then return end
  local values={}
  for _,class in ipairs({0,2,5,6,12,17,18,24,28}) do
    values[#values+1]=m.u32(0x83a612e4+class*4)
  end
  local current=table.concat(values,",")
  if snapshot~=current then
    snapshot=current
    log("counts animal,helper,plant,tree,egg,fruit,home,paving,seed="..current)
  end
end)
local last,held
rex.on("frame",function()
  local cv,input=rex.cvar,rex.input
  if not cv.exists("gsp_show_counts") then return end
  if input and input.available() then
    local key=cv.get("gsp_toggle_key")
    local down=key and key~="" and input.down(key) and input.down("Shift")
    if down and not held then log("shortcut focus="..tostring(input.accepts())) end
    held=down
  end
  local shown=cv.get("gsp_show_counts")
  if shown~=last then log("panel setting="..tostring(shown)) last=shown end
end)
log("attached")