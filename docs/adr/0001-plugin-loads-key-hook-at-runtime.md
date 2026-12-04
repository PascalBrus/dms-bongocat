# The plugin loads its Hyprland key hook at runtime, not from the Hyprland config

The cat reads keys through a Hyprland Lua hook on `input.keyboard.key` that reduces each key to its key category inside the compositor. Instead of a `require("bongocat")` line in `~/.config/hypr/`, the plugin injects `bongocat.lua` with `hyprctl eval` when it starts and again on every socket2 `configreloaded` (a reload wipes the Lua state). The user wants no hook in the compositor while the cat isn't running, and this keeps the Hyprland config untouched.

The hook emits only while a single gate is on: the cat is running **and** DMS is not locked (`IdleService.isShellLocked`). Hyprland's Lua API has no lock state and the key event fires while the password is typed, so the plugin pushes lock state into the hook; the gate starts off after every reload.

## Considered Options

- **Permanent `require` in the Hyprland config, gated off by default**: survives reloads without re-injection, but leaves a hook in place when the cat is gone and needs a config edit outside the plugin.
- **Heartbeat so the hook goes quiet when DMS crashes**: rejected; a `hyprctl` call every few seconds forever, to cover a crash nobody is listening to. While locked the gate is already off.
- **setgid evdev helper**: dropped once the Lua route passed a live test.

## Consequences

- `hl.on` returns a subscription, so stopping the last cat (`bongocat_stop(owner)`) closes the gate and removes the listener with `:remove()`; re-injecting registers a new one only when `:is_active()` says the old one is gone. DMS runs one cat per screen, all sharing the hook, so each injects with its own owner id (`bongocat_start(owner)`) and the hook stops only when no owner is left: a cat leaving with its screen must not deafen the others. The plugin calls `bongocat_stop()` when the widget is destroyed and on a clean shell quit (`Qt.application.aboutToQuit`; Quickshell has no quit signal of its own).
- Locking closes the gate at once, without waiting behind a running `hyprctl` call; a call that opened the gate and finishes after the lock is followed by another close.
- Accepted risk: if DMS crashes or is killed while unlocked, neither stop path runs and categories keep flowing on socket2 to nobody until the next reload or logout.
