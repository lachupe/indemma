---
id: "FIX.2334"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Guide update"
verification: {"test": "tests/combat_smoke.gd verifies player and opponent turn to face each other on combat engagement before any blow"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/combat_smoke.gd"
deep_check: "rented.sh gate --landing --add-test=combat_smoke.gd"
review: {"reviewer": "indemma-reviewer (2118575a)", "day": "2026-12-29", "sha": "180339e66ab7", "verdict": "land", "check": ["combat_smoke"], "source": "subagent 2118575a-aea3-4ff3-bc6c-331f499057e8", "topic": {}, "recorded_by": "unregistered"}
implementers: ["92f36bc5", "Guide update"]
stage: "handed-over"
branch: "fix/combat-face-on-engage-1229@180339e66ab7c55767e4c484d4afb7c0b8b4fb4f"
worktree: "mume3d-combat-face"
stage_note: "Combat facing on engagement implemented, reviewed (2118575a PASS), and landing-gated with combat_smoke"
assignment: {"session": "92f36bc5", "name": "Guide update", "machine": "archalpha", "worktree": "mume3d-combat-face", "branch": "fix/combat-face-on-engage-1229@180339e66ab7c55767e4c484d4afb7c0b8b4fb4f", "started": "2026-12-29T15:16:17Z"}
---

# FIX.2334 — Combat: face player and opponent toward each other as soon as engagement starts
## Goal and scope

Request: User (2026-12-29, noticing on `fighting.webp`): "On your fighting screenshot the char and the enemy are not looking at each other. Is that a general bug?" -> "oookay, fix, please".

Outcome:
- Add `CombatDirector.face_engaged()` (called from `pick_opponent()` and `on_figure_drawn()`, with `_faced_opponent` reset on disengage and `on_room_reset()`) so that as soon as `Char.Vitals` enters combat with an opponent, `CombatBlows.face_off(self, actor, foe, true)` turns both the player and their opponent to face each other immediately — without waiting for the player to land a blow and without fighting manual camera/body turning on subsequent HP ticks.
- Add a regression check in `tests/combat_smoke.gd` verifying both `actor` and `foe_view` turn toward each other upon engagement before any blow event arrives.

Depends on: none
Constraints: Guard `is_inside_tree()` before `global_position`; only face once per engaged opponent (not every vitals tick); no comments in new code.

Fact and owner: `src/runtime/world/combat_director.gd` (`CombatDirector`).

## Acceptance

- Entering combat (`Char.Vitals` engaged with an opponent) immediately turns both the player's figure and the opponent's figure to face each other before any blow event arrives.
- Switching opponents or re-engaging in a new room turns toward the new opponent; repeated vitals ticks for the same opponent do not override player turning.
- `tests/combat_smoke.gd` and `rented.sh gate --landing --add-test=combat_smoke.gd` pass.

## Validation

- `tests/combat_smoke.gd`
- `rented.sh gate fix/combat-face-on-engage-1229 --landing --add-test=combat_smoke.gd`

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: 2026-12-29 16:16 +01:00
Commit: fix/combat-face-on-engage-1229 @ 180339e66ab7c55767e4c484d4afb7c0b8b4fb4f
Implemented: Added `CombatDirector.face_engaged()` (called from `pick_opponent()` and `on_figure_drawn()`, reset on disengage and `on_room_reset()`) to turn both the player and their opponent toward each other via `CombatBlows.face_off(self, actor, foe, true)` once per engaged opponent, plus a regression check in `tests/combat_smoke.gd`.
Validation: PASS — independent review `2118575a` (LAND/PASS at `180339e66a`); `rented.sh gate fix/combat-face-on-engage-1229 --landing --add-test=combat_smoke.gd` PASSED (5/5 Godot smokes incl. `combat_smoke`, 12/12 Python modules, `gdlint` 0; gate record on arch).
Next action: Coordinator lands `fix/combat-face-on-engage-1229 @ 180339e66ab7c55767e4c484d4afb7c0b8b4fb4f`.
Blockers / unverified: none

## Independent review 2026-12-29 · 180339e66ab7 · indemma-reviewer (2118575a)

- reviewer: indemma-reviewer (2118575a)
- day: 2026-12-29
- sha: 180339e66ab7
- verdict: land
- check: combat_smoke
- source: subagent 2118575a-aea3-4ff3-bc6c-331f499057e8
- recorded_by: unregistered
