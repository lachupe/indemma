---
id: "FIX.1128"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1128 — startup_in_game_smoke red on main: start window at the corner, 640x934, and the in-game checks after it
## Goal and scope

`tests/startup_in_game_smoke.gd` fails 83 checks on main (seen at c514aca7f0, and at the base W2.1 was built on). It is
red with no branch applied, so every UI branch's quick_gate shows it, and handover_check refuses because main has no stored result
for it. The failures fall into three groups:

- Before login, the start window stands at the corner instead of the middle: `(1280, 800): before login the window
  stands in the middle across: [P: (0.0, 0.0), S: (640.0, 934.0)]`, and the same at 1920x1080. "the profile list is
  above the middle and clear of it" fails with it.
- Every dialog and window "stands right of the HP bars, off them" fails at 1280x800 and 1280x1040 (account_screen,
  graphics_dialog, keys_dialog, shop_window, the sheet's Character and Inventory, skills, guild, trophies, log off,
  offline, profile), along with "the window area starts right of the HP bars and ends above the line and the action bar"
  and "the floor is over the action block".
- In play: "a profile played: the map is drawn", "in the game: the avatar, the room and the log show", "the player's
  frame shows", "the minimap shows", "the line shows, in play", "the inventory's rect does not change when a fight starts".

Likely cause, not verified: Wave 1 (UX package 2f5b8e8741, Tracks 2 and 3a) moved the HP bars, the line and the action
block, and the windows' place rule or the smoke's rule did not follow. Decide which side holds the rule (the HUD layout's
owner) and fix that one; never loosen the smoke.

Fact and owner: none found for the window area (`tools/facts.py who start_screen` names no row); find the layout owner
in hud.gd (`place_bars`, the window area) and add a row if there is none.

## Acceptance

- `startup_in_game_smoke` passes on main, with no check removed or loosened.
- The start window stands centred before login at 1280x800 and 1920x1080.
- Every window stands in the window area, off the HP bars, the line and the action block.

## Validation

`./run.sh --headless --script tests/startup_in_game_smoke.gd` (one Godot), then `tools/quick_gate.sh`. The coordinator
records a main gate result once this lands, so handover_check has main's result for this smoke.

## Decisions and evidence

- 2026-12-13: found by the W2.1 worker (its quick_gate: 6 of 7 smokes, 129 Python modules passed, this smoke red the same
  on unmodified main) and re-run on main c514aca7f0: 83 failed checks. The log is in the scratch folder
  (`<storage>/tmp/startup_smoke_main.log`).
- The gag_index GDExtension load errors in that log come from a stale `.godot` cache copied from the main checkout, not
  from git: ignore them.

## Handoff / resume

Updated: 2026-12-13 CET
Commit: none
Implemented: nothing; ticket only
Validation: smoke red on main c514aca7f0, 83 checks
Next action: a UI worker finds the HUD layout rule Wave 1 changed and fixes the side that broke
Blockers / unverified: the cause above is a guess from the failing check names
