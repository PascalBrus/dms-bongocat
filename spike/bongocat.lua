-- THROWAWAY spike for "Test the Lua key bridge". Loaded via hyprctl eval, never via config.
-- Emits only category + state (+ libinput timestamp for latency). Never the key.
local MOD = { [42]=1,[54]=1,[29]=1,[97]=1,[56]=1,[100]=1,[125]=1,[126]=1,[58]=1 }
local function category(xkb)
  local c = xkb - 8
  if c == 57 then return "space" end
  if c == 28 or c == 96 then return "enter" end
  if c == 14 or c == 111 then return "erase" end
  if MOD[c] then return "modifier" end
  return "typing"
end
if not _G.__bongocat_registered then
  _G.__bongocat_registered = true
  hl.on("input.keyboard.key", function(xkb, t, state)
    if not _G.__bongocat_on then return end
    hl.dispatch(hl.dsp.event("bongocat," .. category(xkb) .. "," .. state .. "," .. t))
  end)
end
_G.__bongocat_on = true
return "bongocat spike on"
