# Bongo Cat

A desktop cat for DankMaterialShell on Hyprland that drums its paws along with your typing, without ever knowing what you type.

## Input

**Key category**:
The only thing the cat learns about a keypress: which group the physical key belongs to. It is never the key itself.
_Avoid_: key, key name, keycode (none of these ever reach the cat)

**Space**:
The key category for the space bar.

**Enter**:
The key category for Enter and numpad Enter.

**Erase**:
The key category for Backspace and Delete.

**Typing**:
The key category for every other non-modifier key: letters, digits, punctuation, umlaut positions, numpad, arrows, Tab, Esc, F-keys and the navigation block.
_Avoid_: letter, normal key

**Modifier**:
The key category for Shift, Ctrl, Alt, AltGr, Super and Caps Lock.

## Reactions

**Tap**:
A paw coming down for a non-modifier key and lifting again after a short, fixed time, regardless of when the key is released.
_Avoid_: hit, press

**Held paw**:
A paw kept down by a Modifier for as long as the Modifier is held.
_Avoid_: pinned paw, stuck paw

**Free paw**:
A paw not held by a Modifier, and so available for Taps and Slams.

**Slam**:
Both paws coming down together, triggered by Space or Enter.
_Avoid_: double slam, big hit

**Nope face**:
The cat's `>~<` expression, shown for Erase.

## Rest

**Idle**:
The awake resting stage: eyes open, blinking now and then.

**Drowsy**:
The middle sleep stage: eyes half closed.

**Asleep**:
The deepest sleep stage: eyes closed, a "z" bubble rising.
_Avoid_: sleeping, off

## Look

**Colour role**:
One of the four colours the cat is drawn in: Outline (the lines around and inside the cat), Fill (the cat's body), Accent (inner ears, blush, paw beans) and Desk (the desk edge the paws rest on). Every part of the cat, paws included, uses these four.
_Avoid_: paw colour, body-part colour

**Colour preset**:
A named, ready-made set of colours to pick from: Catppuccin Mocha or Material light for the cat, and Adaptive, Mocha base or Material light for the Background. Changing any single colour turns the choice into Custom.
_Avoid_: theme (that word means the DMS theme)

**Auto**:
The cat colour choice that uses Catppuccin Mocha while DMS is in dark mode and Material light while it is in light mode.

**Background**:
An optional card drawn behind the cat. Without it, the cat sits directly over whatever is under it.
_Avoid_: backdrop, panel

**Adaptive**:
The Background colour that follows the DMS theme.
