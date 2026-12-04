-- Bongo Cat key hook. The plugin injects this file into Hyprland's Lua state with
-- `hyprctl eval` (ADR 0001); nothing in ~/.config/hypr loads it.
--
-- Each key is reduced to its key category here, inside the compositor, so no key identity
-- ever leaves Hyprland. Emits `custom>>bongocat,<category>,<press|release>` on socket2:
-- press for every key, release only for Modifiers. No keycode, no timestamp.
--
-- Emits only while the gate is open. Every injection closes it; the plugin then opens it
-- with bongocat_set_gate(true) while DMS is unlocked. Injecting twice registers once.

local MODIFIER = { [42] = true, [54] = true, [29] = true, [97] = true, [56] = true,
                   [100] = true, [125] = true, [126] = true, [58] = true }

-- evdev code -> key category (physical positions, so every layout behaves the same).
local function category(evdev)
  if evdev == 57 then return "space" end
  if evdev == 28 or evdev == 96 then return "enter" end
  if evdev == 14 or evdev == 111 then return "erase" end
  if MODIFIER[evdev] then return "modifier" end
  return "typing"
end

_G.__bongocat_gate = false

function _G.bongocat_set_gate(on)
  _G.__bongocat_gate = (on == true)
end

-- The cat stopped: close the gate and drop the listener.
function _G.bongocat_stop()
  _G.__bongocat_gate = false
  if _G.__bongocat_sub then
    _G.__bongocat_sub:remove()
    _G.__bongocat_sub = nil
  end
end

if not (_G.__bongocat_sub and _G.__bongocat_sub:is_active()) then
  _G.__bongocat_sub = hl.on("input.keyboard.key", function(xkb, _, state)
    if _G.__bongocat_gate ~= true then return end
    local cat = category(xkb - 8)
    local edge
    if state == 1 then
      edge = "press"
    elseif state == 0 and cat == "modifier" then
      edge = "release"
    else
      return
    end
    hl.dispatch(hl.dsp.event("bongocat," .. cat .. "," .. edge))
  end)
end
