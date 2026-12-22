---
id: "FIX.712"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.712 — Keypad 9 with Num Lock off fired a PageUp binding
## Goal and scope

The user, 2026-11-29: "Page_Up is a different key depending on numpad". With Num Lock off, Godot reports Keypad 9
as keycode PageUp (its physical key stays KP_9). A binding on the navigation PageUp matched by keycode, so it also
fired from Keypad 9. Owned: `src/runtime/hud/input_bindings.gd` (Chord.matches, Chord.on_keypad),
`src/runtime/hud/keys_dialog.gd` (reuses on_keypad).

## Acceptance

- A Keypad 9 binding fires from Keypad 9 with Num Lock on and with it off (pad chords match the physical key).
- A PageUp binding fires only from the real PageUp key, never from Keypad 9 with Num Lock off.
- Keypad Enter still answers its own key.

## Validation

`tests/client_bindings_smoke.gd` presses Keypad 9 in both Num Lock states, the navigation PageUp and Keypad Enter,
against a Keypad 9 and a PageUp chord. Then quick_gate.

## Decisions and evidence

A key off the pad never answers a press on the pad: the check is in Chord.matches, one helper
(`Chord.on_keypad`, the KEY_KP_* run) shared with the keys dialog (no duplicate helpers).

## Handoff / resume

Updated: 2026-11-29 CET
Commit: fix/pad-vs-nav-keys
Implemented: Chord.matches refuses a non-pad chord for a press from a pad key; keys_dialog uses Chord.on_keypad.
Validation: client_bindings_smoke green; quick_gate on the handed-over head.
Next action: none
Blockers / unverified: not tried on a real keyboard.
