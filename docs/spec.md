# Bongo Cat for DMS: build spec

A personal DankMaterialShell (dux-shell) plugin: a pixel cat on the desktop that drums its paws along with your typing, without ever learning what you type.

This spec gathers the decisions from the wayfinding map [Bongo Cat DMS plugin](https://github.com/PascalBrus/dms-bongocat/issues/1). Each section links the ticket that holds the full reasoning. Terms in **bold** are defined in [`GLOSSARY.md`](../GLOSSARY.md).

## Target

- **Machine:** this one. Hyprland 0.57.2 (Lua config), dux-shell 2.1.2 (CLI `dms`), one 5120×1440 monitor. Test live on workspace 8.
- **Plugin:** id `dmsBongocat`, display name "Bongo Cat", type desktop widget only (no bar widget). The DMS plugin API is officially experimental.
- **Code:** all of it written ourselves. The existing `bongoCat` plugin is a behavioural reference only; nothing is copied from it. ([Build our own or start from the existing plugin?](https://github.com/PascalBrus/dms-bongocat/issues/10))

## Hard rule: privacy

The cat only ever learns a key's **key category**, never the key itself. The category is decided inside the compositor, the lowest layer that reads input, so no key identity leaves Hyprland. Nothing is logged or stored.

## Placement

([Widget or top bar?](https://github.com/PascalBrus/dms-bongocat/issues/6), [Can a DMS plugin show an always-on-top widget?](https://github.com/PascalBrus/dms-bongocat/issues/2))

- A DMS desktop widget with **Show on overlay** and **Click through** on. It stays above all windows, fullscreen included, never takes focus and never catches a click.
- The plugin can't set these two toggles; the user does, in the widget's DMS settings or with `dms ipc call desktopWidget setOverlay <id> true` and `setClickThrough <id> true`. The settings page says so (see below).
- Starting spot: top right, just below the bar's right section. DMS handles moving and resizing (widget edit mode: `dms ipc call desktopWidget edit`), saving the position and choosing the monitor.
- It shows on every workspace. There is no per-workspace logic.

## Reading keys

([Key-reading approach](https://github.com/PascalBrus/dms-bongocat/issues/8), [ADR 0001](adr/0001-plugin-loads-key-hook-at-runtime.md), [Test the Lua key bridge](https://github.com/PascalBrus/dms-bongocat/issues/11))

**The hook.** `bongocat.lua` registers a listener on Hyprland's Lua `input.keyboard.key` event. It sorts the keycode into a key category and calls `hl.dispatch(hl.dsp.event(...))`. Hyprland emits the result on socket2 as `custom>>bongocat,...`, and the plugin reads it through Quickshell's `Hyprland.rawEvent`. The listener can't consume or delay keys. Measured latency: median 0.7 ms, max 2 ms.

**Message format:** `bongocat,<space|enter|erase|typing|modifier>,<press|release>`
- Every key sends `press`. Only Modifiers also send `release`. Releases of other keys never leave the compositor.
- No timestamp: the arrival of the event is the timing.
- No repeats exist: on Wayland the client repeats keys, so a held key gives one press.

**Keycode → category** (evdev codes, i.e. the xkb keycode minus 8; physical positions, so the German layout behaves the same):

| Key category | Keys | evdev codes |
|---|---|---|
| **Space** | Space | 57 |
| **Enter** | Enter, numpad Enter | 28, 96 |
| **Erase** | Backspace, Delete | 14, 111 |
| **Modifier** | Shift L/R, Ctrl L/R, Alt, AltGr, Super L/R, Caps Lock | 42, 54, 29, 97, 56, 100, 125, 126, 58 |
| **Typing** | everything else | — |

The throwaway [spike hook](https://github.com/PascalBrus/dms-bongocat/blob/spike/lua-key-bridge/spike/bongocat.lua) shows the shape (reference only; it also emits a timestamp, which the real hook must not).

**Loading.** The plugin injects `bongocat.lua` with `hyprctl eval`:
- when the cat starts, and
- again on every socket2 `configreloaded`, because a reload wipes the Lua state.

Nothing is added to `~/.config/hypr/`. Registration must be idempotent within one Lua state.

**The gate.** The hook emits only while one flag in the compositor's Lua state is on.
- It **starts off** after every (re)injection; the plugin then sets it from the current lock state.
- **On** when the cat starts while unlocked, and when `IdleService.isShellLocked` goes false.
- **Off** when `isShellLocked` goes true (this happens inside DMS's `lock()`, before the lock surface exists, so password keys never leave the compositor), and when the cat stops: widget removed, plugin disabled, DMS quits.
- The QML side also drops events while locked, as a second layer.
- `hl.on` has no unsubscribe, so stopping only closes the gate; the inert listener stays until the next reload.

**Hook failure.** If injection fails, show a DMS toast (`ToastService`): "Bongo Cat: key hook failed to load: <error>". To retry, the user turns the widget off and on or reloads Hyprland.

**Accepted risks:** any process running as the user can read socket2 and see the category stream and its timing (no worse than today, since the user is in `input`). If DMS crashes while unlocked, the hook keeps emitting to nobody until the next reload or logout. No heartbeat.

## Behaviour

([Which key does what?](https://github.com/PascalBrus/dms-bongocat/issues/7))

| Key category | Reaction |
|---|---|
| **Space** | **Slam** |
| **Enter** | **Slam** |
| **Erase** | **Tap** + **Nope face** |
| **Typing** | **Tap** |
| **Modifier** | **Held paw**: down on press, up on release |

- **Rest pose:** both paws up.
- **Tap:** a paw comes down and lifts after the tap timer (default 100 ms), whenever the key is released.
- **Which paw:** Taps alternate left and right. A second key while one paw is down brings both down. A further key while both are tapped down restarts both timers.
- **Held paws:** a Modifier's paw stays down until its release. Every other key, Slams included, uses the **free paw**. With both paws held, nothing else moves.
- **Nope face:** lasts 400 ms (configurable) after the last Erase; each new Erase restarts it. It combines with every paw state.
- **Sleep:** **Idle** (random blinks) → **Drowsy** after 15 s → **Asleep** (z bubble) after 60 s, both counted from the last keypress and both configurable. Any key, Modifiers included, wakes the cat instantly into the matching paw pose.
- Keyboard only: no mouse input.

## Art

([Which art does the cat use?](https://github.com/PascalBrus/dms-bongocat/issues/13), [Draft the cat art](https://github.com/PascalBrus/dms-bongocat/issues/15))

- Our own pixel cat, drawn in code as QML squares on a shared **32×25 grid** and scaled with the widget (DMS's widget resize sets the size), so it stays sharp at any size. No image files.
- **Layers**, stacked at runtime on one canvas: `body` (with ears and desk band), five faces (`face_open`, `face_blink`, `face_drowsy`, `face_asleep`, `face_nope`), `pawL_up`, `pawL_down`, `pawR_up`, `pawR_down`, and `zzz` (only when Asleep).
- **Source:** [`art/pixel_cat.py`](../art/pixel_cat.py) holds the grids. Run `python3 art/pixel_cat.py` to regenerate [`art/PixelArt.js`](../art/PixelArt.js) (a `.pragma library` with `art = {w, h, layers}`); add `--png F.png` for a contact sheet. Each cell is one **colour role**: `K` Outline, `W` Fill, `P` Accent, `D` Desk, `.` empty.
- Visual reference: the throwaway prototype on branch [`prototype/cat-art`](https://github.com/PascalBrus/dms-bongocat/tree/prototype/cat-art) (`qml6 prototype/cat-art/CatArtPrototype.qml`).

## Colours

([Does the cat follow the DMS theme?](https://github.com/PascalBrus/dms-bongocat/issues/14))

**Cat colours.** The user picks a **colour preset** and can override each colour role.

| Preset | Outline | Fill | Accent | Desk |
|---|---|---|---|---|
| Catppuccin Mocha (default) | `#11111b` | `#cdd6f4` | `#f5c2e7` | `#45475a` |
| Material light | `#1d1b20` | `#fef7ff` | `#6750a4` | `#e8def8` |

- **Auto** uses Mocha while DMS is in dark mode and Material light while it's in light mode (`Theme.isLightMode`), switching live.
- **Custom** is one colour set, with no separate dark and light versions.

**Background.** An optional card behind the cat, off by default (the cat then sits straight over whatever is beneath it). The DMS desktop-widget frame is transparent, so we draw the card: a rounded rectangle with DMS's standard corner radius.

| Background preset | Colour |
|---|---|
| **Adaptive** (default) | follows the DMS theme live: `Theme.surfaceContainer` |
| Mocha base | `#1e1e2e` |
| Material light | `#f3f0f4` |
| Custom | user's colour |

## Settings page

([What goes on the settings page?](https://github.com/PascalBrus/dms-bongocat/issues/12), [Does the cat follow the DMS theme?](https://github.com/PascalBrus/dms-bongocat/issues/14))

DMS Settings → Plugins → Bongo Cat, built from DMS's `PluginSettings` controls:

1. **Help text:** "Turn on *Show on overlay* and *Click through* in this widget's DMS settings."
2. **Tap timer** slider: 50–300 ms, 10 ms steps, default 100.
3. **Drowsy after** slider: 5–120 s, default 15.
4. **Asleep after** slider: 30–600 s, default 60; its minimum always stays above the Drowsy value.
5. **Nope face** slider: 100–2000 ms, 50 ms steps, default 400.
6. **Cat colours** dropdown (`SelectionSetting`): Catppuccin Mocha (default), Material light, Auto, Custom.
7. Four colour pickers (`ColorSetting`): **Outline**, **Fill**, **Accent**, **Desk**.
   - Selecting a preset fills them. Editing one switches the dropdown to Custom and keeps the colours.
   - Under Auto they are read-only and show the preset in use.
8. **Background** switch (`ToggleSetting`), default off.
9. **Background colour** dropdown: Adaptive (default), Mocha base, Material light, Custom.
10. One **background colour** picker: the same preset/Custom behaviour; disabled under Adaptive.

Each slider's label shows its default. **Not** on the page: an extra on/off switch (DMS's enable toggle is the only one), a reset button, a bridge status line or retry button.

## Setup the user does

1. Install the plugin into `~/.config/dms/plugins/` (packaging is out of scope; a symlink is enough).
2. Settings → Desktop Widgets: add Bongo Cat.
3. Turn on Show on overlay and Click through for that widget.

No extra permissions, groups or Hyprland config edits.

## Out of scope

- Mouse input.
- Packaging and easy installation (revisit once the cat is finished).
- Publishing to the DMS plugin registry or elsewhere.
- Contributing the privacy fix upstream; removing the installed `bongoCat` plugin.
- The evdev helper fallback. If Hyprland breaks the Lua event, that's a fresh effort.
