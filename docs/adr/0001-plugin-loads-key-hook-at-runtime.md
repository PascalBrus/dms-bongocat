# The plugin loads its Hyprland key hook at runtime, not from the Hyprland config

The cat reads keys through a Hyprland Lua hook on `input.keyboard.key` that reduces each key to its key category inside the compositor. Instead of a `require("bongocat")` line in `~/.config/hypr/`, the plugin injects `bongocat.lua` with `hyprctl eval` when it starts and again on every socket2 `configreloaded` (a reload wipes the Lua state). The user wants no hook in the compositor while the cat isn't running, and this keeps the Hyprland config untouched.

The hook emits only while a single gate is on: the cat is running **and** DMS is not locked (`IdleService.isShellLocked`). Hyprland's Lua API has no lock state and the key event fires while the password is typed, so the plugin pushes lock state into the hook; the gate starts off after every reload.

## Considered Options

- **Permanent `require` in the Hyprland config, gated off by default**: survives reloads without re-injection, but leaves a hook in place when the cat is gone and needs a config edit outside the plugin.
- **Heartbeat so the hook goes quiet when DMS crashes**: rejected; a `hyprctl` call every few seconds forever, to cover a crash nobody is listening to. While locked the gate is already off.
- **setgid evdev helper**: dropped once the Lua route passed a live test.

## Consequences

- An `hl.on` listener can't be unsubscribed, so stopping the cat turns the gate off; the inert listener stays until the next reload.
- If DMS crashes while unlocked, categories keep flowing on socket2 to nobody until the next reload or logout.
