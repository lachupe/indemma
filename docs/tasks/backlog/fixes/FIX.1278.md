---
id: "FIX.1278"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Default keys bind F5-F8 doors, F1 hit target, F2-F4 per-class starter templates, and Ctrl/Alt/Shift+Keypad door actions"}
topic_plan: "self"
fast_check: "tests/test_default_bindings.py, tests/map_doors_smoke.gd, tests/client_bindings_smoke.gd, tests/slot_keys_smoke.gd, tests/slot_bindings_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
landed: "0e2e3749a2d9 2026-12-19"
implementers: ["side-tickets-f34ea953"]
review: {"reviewer": "fresh reviewer 5c5f17fb (Antigravity subagent)", "day": "2026-12-19", "sha": "0e2e3749a2", "verdict": "land", "check": ["test_default_bindings.py", "map_doors_smoke"], "source": "reviewer's own transcript, Antigravity session 5c5f17fb (verdict LAND at 0e2e3749a2)", "landed": "0e2e3749a2d9 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1278 — Default config keybindings: doors on F5-F8 and keypad, combat on F1-F4
## Goal and scope

Request: The user, 2026-12-19:
```
Fix keybinding in default config:
F5 open door
F6 close
F7 unlock door
F8 lock door

F1 hit target
F2, F3, F4 - depending on the char, copy from my set

ctrl + numpad - open exit (secret exit) in given direction
alt + numpad - close exit in give direction
shift + numpad - set door variable to exit in given direction (secret or not)
```

Outcome: Update the shipped default keybindings (`data/config/system/keys.txt`) and per-class/character starter templates (`data/config/templates/characters/*.txt`, plus any class templates as appropriate) so:
- Doors on function keys:
  - `F5` = `open $door`
  - `F6` = `close $door`
  - `F7` = `unlock $door`
  - `F8` = `lock $door`
- Combat on `F1`-`F4`:
  - `F1` = `hit $target`
  - `F2`, `F3`, `F4` = per-character/class starter bindings copied from the user's powwow set (`keep/powwow/pow/`):
    - Warrior (`binds.pow`): `F2` = `bash`, `F3` = `bash $target`, `F4` = `bash dis $target`
    - Mage (`bn` / `vasilisa`): `F2` = `cast 'burning hands' $target`, `F3` = `cast 'lightning bolt' $target`, `F4` = `cast 'fireball' $target`
    - Cleric / Shaman (`cleric`, `shaman`): `F2` = `cast 'burning hands' $target`, `F3` = `cast 'lightning bolt' $target`, `F4` = `cast 'harm' $target`
    - Thief / Scout (`thief`): `F2` = `shoot $target`, `F3` = `backstab $target`, `F4` = `shoot`
- Keypad door controls (directions `Keypad 8/4/2/6/7/1` for north/west/south/east/up/down, plus `Keypad 5` for `$door` / `exit`):
  - `Ctrl+Keypad <dir>` = open exit (secret exit) in given direction (`open $map.door.<dir> <dir>`)
  - `Alt+Keypad <dir>` = close exit in given direction (`close $map.door.<dir> <dir>`)
  - `Shift+Keypad <dir>` = set door variable to exit in given direction, secret or not (`#var door=$map.door.<dir> <dir>`)

Depends on: FEAT.365, FEAT.400, FEAT.478 (all done)
Constraints: ADR 0164 (doors as plain lines over `$map.door.<dir>` and `$door`), ADR 0302 (config layers on disk: `data/config/system/keys.txt` and `data/config/templates/`). Check existing `Alt+Keypad <dir>` (`#ghost <dir>`) and `Shift+Keypad <dir>` (`escape <dir>`) conflicts and action-bar `#slot 1..8` bindings on `F1`-`F8` during refinement before editing.

Fact and owner: client-language keybindings (`data/config/system/keys.txt`, `data/config/templates/characters/`, `src/runtime/hud/input_bindings.gd`).

## Acceptance

- Default shipped bindings bind `F5` (`open $door`), `F6` (`close $door`), `F7` (`unlock $door`), `F8` (`lock $door`), and `F1` (`hit $target`).
- Character/class starter templates provide `F2`, `F3`, `F4` matching the user's powwow set for each class (warrior, mage, cleric/shaman, thief/scout as supported by character creation).
- `Ctrl+Keypad <dir>` opens the exit/secret exit in that direction, `Alt+Keypad <dir>` closes it, and `Shift+Keypad <dir>` sets `$door` to that direction's exit (secret or not).
- Existing keybinding tests and `InputBindings.as_shipped()` pass with zero refused bindings or unintended slot collisions.

## Validation

- Fast: keybinding / config tree tests (e.g. `tests/input_bindings_smoke.gd` or equivalent config/key tests; confirm exact test names during refinement).
- Deep: `tools/quick_gate.sh` and `tools/handover_check.sh` on the test machine.

## Decisions and evidence

- Reference files in `keep/powwow/pow/`: `binds.pow` (warrior/general F1-F8 and keypad doors), `bn` and `vasilisa` (mage F2-F4), `cleric` and `shaman` (cleric/shaman F2-F4), `thief` (thief F2-F4).
- Conflicts to resolve during refinement:
  - `data/config/system/keys.txt` currently binds `Alt+Keypad <dir>` to `#ghost <dir>` (`Alt+WASD` also does `#ghost`) and `Shift+Keypad <dir>` to `escape <dir>`.
  - `data/config/system/keys.txt` currently binds `F1`-`F8` to `#slot 1`..`#slot 8` (alongside `1`-`4` for `#slot 1`..`#slot 4`).
  - `data/config/templates/characters/` currently has `warrior.txt` and `mage.txt`; check which classes character creation generates templates for.

## Handoff / resume

Updated: 2026-12-19 00:46 CET
Commit: none (filed, ready for refinement/pickup)
Implemented: none
Validation: none
Next action: Refine conflict resolution (`Alt+Keypad` ghost, `Shift+Keypad` escape, `F1`-`F8` vs action-bar slots, and supported class templates), then update `data/config/system/keys.txt` and `data/config/templates/characters/`.
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-19. Handed over at 0e2e3749a2; the message names no separate SHA for the review. That is the landed commit. Verdict: LAND. Original: status board, message ace57381a7c2, from side-tickets-f34ea953.

## Independent review 2026-12-19 · 0e2e3749a2 · fresh reviewer 5c5f17fb (Antigravity subagent)

- reviewer: fresh reviewer 5c5f17fb (Antigravity subagent)
- day: 2026-12-19
- sha: 0e2e3749a2
- verdict: land
- check: test_default_bindings.py, map_doors_smoke
- source: reviewer's own transcript, Antigravity session 5c5f17fb (verdict LAND at 0e2e3749a2)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
