---
id: "FIX.699"
kind: "fix"
status: "done"
priority: "P3"
area: "hud/input"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.699 — Key names: accept Keypad5, Keypad_5 and Kp5 as well as 'Keypad 5'
## Goal and scope

The user, 2026-11-29: "Are button names like "Keypad 5" a good idea? Will there be no issues with the spacebar? Maybe do
Keypad5 or Keypad_5?"

Today `InputBindings.parse_chord()` (src/runtime/hud/input_bindings.gd:125) takes "Keypad 5" only.
- Spaces are safe in `#bind INPUT=COMMAND`, which splits at "=", and in chords ("Ctrl+Keypad 5").
- The space bar is the word "Space", so no character clashes.
- Godot's own names have spaces as well: "Kp Add", "Page Up", "Num Lock".

But "Keypad5", "Keypad_5" and "Kp5" are refused, and a player will type them.

- Accept these spellings in parse_chord: no space, `_`, `Kp`, any case. Also `Page_Up`/`PageUp`, `Num_Lock`/`NumLock`.
- Keep one canonical written form, "Keypad 5", in files and the keys window, so a binding is one entry.

## Acceptance

- `#bind Keypad5=...`, `#bind Keypad_5=...` and `#bind kp5=...` bind the same key as "Keypad 5"; the window shows "Keypad 5".

## Validation

client_bindings_smoke, quick_gate. No bake.

## Decisions and evidence

- The user's question, 2026-11-29 (above).

## Handoff / resume

Updated: 2026-11-29 (Europe/Riga)
Commit: fix/ui-small-1129
Implemented: InputBindings.parse_chord() reads the pad's keys as "Keypad 5", "Keypad5", "Keypad_5", "kp5", "KP 5" (any
case, `_` as a space), and a key Godot names joined ("PageUp", "NumLock") also as "Page Up" / "Page_Up". The written
form stays one (canonical_of: "Keypad 5", Godot's "PageUp"), so all spellings are one binding.
Validation: client_bindings_smoke (spellings, Ctrl+Kp_8, Keypad_Period, Page_Up, Space apart, bare Keypad refused);
quick_gate.
Next action: none
Blockers / unverified: none
