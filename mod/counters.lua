-- Optional, read-only F4 diagnostics. Keep guest reads on a guest thread.
if tostring(rex.version)~="0.10.0.24-dev.gbd833a2" then return end
local option="ugsp_show_counts"
rex.cvar.boolean(option,false,"TiP/Gameplay","Show Unlimited Garden Space+ counters")
local m=rex.mem
local ticks=0
rex.hook_after(0x824DBFB8,function()
  ticks=ticks+1
  if ticks%60~=0 or not rex.cvar.get(option) then return end
  local function count(id) return m.u32(0x83A612E4+id*4) end
  local line=string.format("Garden  %d objects   %d animals   %d eggs   %d plants   %d trees   %d paving",
    m.u32(0x83A61470),count(0),count(12),count(5),count(6),count(24))
  rex.screen_text(line)
end)
rex.log("UGSP F4 counter setting registered")