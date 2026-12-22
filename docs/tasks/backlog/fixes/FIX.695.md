---
id: "FIX.695"
kind: "fix"
status: "done"
priority: "P1"
area: "hud/input"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.695 — A door click sets $door once, then no more (the user's try, 2026-11-29)
## Goal and scope

The user, 2026-11-29, trying FEAT.366 in the game: "targeting works, tab works. Clicking on doors I think worked once,
and then no more." A click on a door should set `$door` every time (FEAT.366's door clicks). FEAT.400 has landed
since: `$door` reads bare `$map.door` while unset, and the Ctrl+Alt+keypad pick sets it.

A lead: `tests/found_doors_smoke.gd` fails on main (2026-11-29, outside the gate): "a found hidden door is shown, and
still never filled in by a key or by Tab". Check whether one cause covers both, for example the click handler or
FEAT.400's `value_of()` fallback shadowing a set `$door`.

## Acceptance

- Clicking door A, then door B, then door A again sets `$door` each time, checked in a smoke over three clicks.
- found_doors_smoke passes, or is removed if its rule is outdated after FEAT.400.

## Validation

The door smokes, selection_target_smoke, quick_gate. No bake.

## Decisions and evidence

- Leads found 2026-11-29:
  - The capture tool had set `#var door=gate` in the user's Core profile (FIX.697, removed by hand). A set `$door` then
    never fell back to `$map.door`.
  - The doors pack's actions set `$door` from game lines ("The X is open", `do $1`), so a click can be overwritten by
    the next door line.

- The user's try, 2026-11-29 (above). Target picking and Tab work (FEAT.366, FIX.684: done).

## Handoff / resume

Updated: 2026-11-29 (Europe/Riga)
Commit: fix/user-rules-guard
Implemented: the cause was a missing binding: nothing shipped bound `Left on door`, and the player's profile had none,
so a click on a door set nothing; the "once" was the planted `#var door=gate` (FIX.697). Shipped now in
data/profiles/default/bindings.txt: `#bind Left on door=#var door=$door $dir` (the door's word and direction, as the
Ctrl+Alt keypad pick of FEAT.400). found_doors_smoke's old rule (a found secret is never the keys' door word nor
offered by Tab) is outdated since FEAT.369/400 (the door names follow the Discovery setting; $map.door is the first
secret, else exit): the check now asserts that.
Validation: selection_target_smoke (three clicks, A then B then A, each sets $door) and found_doors_smoke pass;
quick_gate.
Next action: the user tries clicking doors in game.
Blockers / unverified: the click's hit test on a real baked door is not exercised by a test (as in FEAT.366).
