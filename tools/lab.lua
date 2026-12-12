-- Disposable lab only. No production installation or desktop key events.
if os.getenv("UGSP_DRIVE") ~= "1" then return end
local root=os.getenv("UGSP_LAB")
local function log(s) rex.log("UGSP LAB "..s) end
local function norm(s) return (s or ""):lower():gsub("\\","/"):gsub("/+$","") end
local actual=rex.cvar.get("user_data_root")
log("runtime="..tostring(rex.version).." screen_text="..type(rex.screen_text).." root="..tostring(actual))
if not root or norm(actual)~=norm(root.."/profile") then return end
local keys={}
for key in pairs(rex) do table.insert(keys,key) end
table.sort(keys)
log("lua="..table.concat(keys,","))
for _,group in ipairs({"draw","cvar","debug"}) do
  local set=rex[group]
  local names={}
  if type(set)=="table" then for k in pairs(set) do table.insert(names,k) end end
  log(group.."="..type(set).." "..table.concat(names,","))
end
local ok,err=pcall(rex.screen_text,"UGS+ isolated garden")
log("screen_text="..tostring(ok).." "..tostring(err))
local m=rex.mem


local function at(addr,fn)
  if rex.hookable(addr) then rex.hook(addr,fn) else log(string.format("missing=%08X",addr)) end
end
at(0x823D3398,function(c) log("frontend="..(c.r4 & 0xffffffff)) end)
at(0x8261F2B8,function(c) log("border="..(c.r4 & 0xffffffff)) end)
at(0x824DA050,function(c) log("profile="..(c.r3 & 0xffffffff)) end)
at(0x8227E588,function() log("load") end)

local title,menu=0,0
at(0x823D2490,function(c) log("notify="..(c.r4 & 0xffffffff)) end)
at(0x823D0FC8,function(c)
  local scene=c.r3 & 0xffffffff
  if m.u32(scene+0x36c)==6 then
    menu=menu+1
    if menu==95 then
      local profile=rex.call(0x824D9ED8)
      log("available="..profile.." profileStage="..m.u32(0x83A5A820))
      local file=assert(io.open(root.."/garden.header","rb"))
      local data=file:read(0x134)
      file:close()
      if #data~=0x134 or profile==0 then return end
      m.set_bytes(scene+0x4a0,data)
      log("device="..m.u32(scene+0x4a0).." name="..m.u32(scene+0x5a8))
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
local function populate(amount,tag,kind)
  local scene=rex.call(0x824E1120)
  if scene==0 then log("no garden") return end
  local point=rex.call(0x82223D40,32,0)
  if point==0 then return end
  local side=math.ceil(math.sqrt(amount))
  local made=0
  for i=0,amount-1 do
    local ok=rex.call(0x824DC2B8,tag,kind)
    if ok==0 then log("rejected reason="..m.u32(0x83a61610)) break end
    m.set_f32(point,(i%side-side/2)*1.25)
    m.set_f32(point+4,0.1)
    m.set_f32(point+8,(i//side-side/2)*1.25)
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
local playing=0
at(0x823D6390,function()
  playing=playing+1
  if playing==1 or playing%300==0 then log("playing="..playing.." paving="..m.u32(0x83A61344).." slab="..m.u32(0x83A5BF18)) end
  local amount=tonumber(os.getenv("UGSP_ITEMS") or "0")
  if playing==120 then
    if amount>0 then populate(amount,1418,24) end
    local animals=tonumber(os.getenv("UGSP_ANIMALS") or "0")
    if animals>0 then populate(animals,135,0) end
  end
  if playing==180 then
    log("breedCapacity="..rex.call(0x8255AF30,0).." animals="..m.u32(0x83A612E4))
    if rex.cvar.exists("ugsp_show_counts") then rex.cvar.set("ugsp_show_counts",true) end
  end
  if playing==210 then log("request="..rex.call(0x825914D0,1,1,0,0)) end
  if playing==700 or playing==1100 then
    lastFlags=nil
    log("accelerating timer")
    m.set_f32(0x83DBEDC8,0.02)
  end
end)
