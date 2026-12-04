-- Tests the Hyprland key hook offline: a mock `hl` stands in for the compositor.
--   lua tests/lua/test_bongocat.lua    (exit code 1 on failure; run from the repo root)
local hook = "dmsBongocat/bongocat.lua"

local listeners, emitted
local function fresh_state()
  for _, k in ipairs({ "__bongocat_gate", "__bongocat_sub", "__bongocat_owners", "bongocat_set_gate", "bongocat_start", "bongocat_stop" }) do _G[k] = nil end
  listeners, emitted = {}, {}
  hl = {
    on = function(name, fn)
      local l = { name = name, fn = fn, active = true }
      listeners[#listeners + 1] = l
      return { remove = function() l.active = false end, is_active = function() return l.active end }
    end,
    dispatch = function(x) emitted[#emitted + 1] = x end,
    dsp = { event = function(s) return { event = s } end },
  }
end

local function active()
  local out = {}
  for _, l in ipairs(listeners) do if l.active then out[#out + 1] = l end end
  return out
end

-- Sends evdev `code` with `state` (1 press, 0 release, 2 repeat) to every active listener,
-- the way Hyprland does: xkb keycode (evdev + 8), libinput time, state.
local function key(code, state)
  for _, l in ipairs(active()) do l.fn(code + 8, 123456, state) end
end

local function last() return emitted[#emitted] and emitted[#emitted].event end

local tests, failed = {}, 0
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end

test("listens on input.keyboard.key", function()
  dofile(hook)
  assert(#listeners == 1 and listeners[1].name == "input.keyboard.key")
end)

test("the gate starts off: nothing is emitted", function()
  dofile(hook)
  key(30, 1); key(42, 1); key(42, 0)
  assert(#emitted == 0)
end)

test("every keycode in the table maps to its category", function()
  dofile(hook); bongocat_set_gate(true)
  local cases = {
    [57] = "space", [28] = "enter", [96] = "enter", [14] = "erase", [111] = "erase",
    [42] = "modifier", [54] = "modifier", [29] = "modifier", [97] = "modifier", [56] = "modifier",
    [100] = "modifier", [125] = "modifier", [126] = "modifier", [58] = "modifier",
  }
  for code, cat in pairs(cases) do
    key(code, 1)
    assert(last() == "bongocat," .. cat .. ",press", code .. " -> " .. tostring(last()))
  end
end)

test("any other key is typing", function()
  dofile(hook); bongocat_set_gate(true)
  -- Esc, 1, Q, A, #/backslash, the German <> key, Tab, Up, F1, NumLock, KP0, Mute, unknown
  for _, code in ipairs({ 1, 2, 16, 30, 43, 86, 15, 103, 59, 69, 82, 113, 240 }) do
    key(code, 1)
    assert(last() == "bongocat,typing,press", code .. " -> " .. tostring(last()))
  end
end)

test("only modifiers send release; repeats and other releases never leave", function()
  dofile(hook); bongocat_set_gate(true)
  key(30, 0); key(57, 0); key(28, 0); key(14, 0); key(30, 2); key(42, 2)
  assert(#emitted == 0, "got " .. tostring(last()))
  key(42, 0)
  assert(last() == "bongocat,modifier,release")
end)

test("messages carry exactly category and edge: no keycode, no timestamp", function()
  dofile(hook); bongocat_set_gate(true)
  key(30, 1); key(125, 1); key(125, 0)
  assert(#emitted == 3)
  for _, e in ipairs(emitted) do
    assert(e.event:match("^bongocat,%l+,%l+$"), e.event)
  end
end)

test("injecting twice in one Lua state registers one listener", function()
  dofile(hook); dofile(hook)
  bongocat_set_gate(true)
  assert(#active() == 1)
  key(30, 1)
  assert(#emitted == 1)
end)

test("re-injection closes the gate again", function()
  dofile(hook); bongocat_set_gate(true)
  dofile(hook)
  key(30, 1)
  assert(#emitted == 0)
end)

test("closing the gate silences the hook", function()
  dofile(hook); bongocat_set_gate(true); bongocat_set_gate(false)
  key(30, 1); key(42, 1)
  assert(#emitted == 0)
end)

test("only a literal true opens the gate", function()
  dofile(hook)
  bongocat_set_gate("yes"); key(30, 1)
  bongocat_set_gate(1); key(30, 1)
  assert(#emitted == 0)
end)

test("stop closes the gate and removes the listener; the next injection registers again", function()
  dofile(hook); bongocat_start("a"); bongocat_set_gate(true)
  bongocat_stop("a")
  assert(#active() == 0)
  key(30, 1)
  assert(#emitted == 0)
  dofile(hook); bongocat_start("a"); bongocat_set_gate(true)
  assert(#active() == 1)
  key(30, 1)
  assert(last() == "bongocat,typing,press")
end)

test("one cat stopping leaves the hook running for the others", function()
  dofile(hook); bongocat_start("a"); bongocat_set_gate(true)
  dofile(hook); bongocat_start("b"); bongocat_set_gate(true)
  bongocat_stop("a")
  assert(#active() == 1)
  key(30, 1)
  assert(last() == "bongocat,typing,press")
  bongocat_stop("b")
  assert(#active() == 0)
end)

test("a stop that arrives after a new cat's injection leaves the new cat running", function()
  dofile(hook); bongocat_start("old"); bongocat_set_gate(true)
  dofile(hook); bongocat_start("new"); bongocat_set_gate(true)
  bongocat_stop("old")
  key(30, 1)
  assert(last() == "bongocat,typing,press")
end)

test("stopping an unknown owner while none run still stops the hook", function()
  dofile(hook); bongocat_set_gate(true)
  bongocat_stop("ghost")
  assert(#active() == 0)
end)

test("a reload (fresh Lua state) registers again with the gate off", function()
  dofile(hook)
  fresh_state()
  dofile(hook)
  assert(#active() == 1)
  key(30, 1)
  assert(#emitted == 0)
end)

for _, t in ipairs(tests) do
  fresh_state()
  local ok, err = pcall(t.fn)
  if ok then print("ok   " .. t.name) else failed = failed + 1; print("FAIL " .. t.name .. "\n     " .. tostring(err)) end
end
print(string.format("%d/%d passed", #tests - failed, #tests))
os.exit(failed == 0 and 0 or 1)
