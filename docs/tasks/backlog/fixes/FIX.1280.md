---
id: "FIX.1280"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Occupant walk-out completes briskly under 1 s and rapid in/out spam never duplicates the figure"}
topic_plan: "self"
fast_check: "tests/creature_entrances_smoke.gd, tests/room_chars_smoke.gd, tests/riding_smoke.gd, tests/spammed_moves_gait_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
landed: "369aa81e0348 2026-12-19"
implementers: ["side-tickets-f34ea953"]
review: {"reviewer": "fresh reviewer d547628a (Antigravity subagent)", "day": "2026-12-19", "sha": "369aa81e03", "verdict": "land", "check": ["creature_entrances_smoke"], "source": "reviewer's own transcript, Antigravity session d547628a (verdict LAND at 369aa81e03)", "landed": "369aa81e0348 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1280 — Occupant walk-out/walk-in is too slow and duplicates figure on rapid in/out
## Goal and scope

Request: The user, 2026-12-19:
> "One other thing i noticed while playing - very slow animation of a player walking out south. Took like several seconds. In game it happens like instantly. You may have to already start rendering the player coming back! (Spamming in, out, in, out)"

Outcome:
1. Make occupant walk-out (and walk-in) animations brisk enough for MUME's instant room transitions — still visibly walking through the exit rather than popping (preserving FIX.26), but completing in well under a second (e.g. ~0.5–0.9 s cap instead of up to 3.0 s) rather than strolling for several seconds.
2. Handle rapid in/out spamming cleanly: track departing figures so if the same character re-enters while its departure walk is still running, the figure does not duplicate (either turn the departing figure back in / reuse it cleanly, or cancel/retire the departing view before starting the return walk).

Depends on: FIX.26 (done — keep walking in/out visible rather than popping)
Constraints: Preserve FIX.26 (figures still walk in/out through doorways rather than vanishing instantaneously) and existing occupant smoke tests (`tests/room_occupants_smoke.gd` or equivalent).

Fact and owner: occupant arrival/departure pacing and lifecycle (`src/runtime/world/room_occupants.gd:entrance_seconds`, `WALK_PACE`, `ENTRANCE_MOST`, `FADE_SECONDS`; `src/runtime/world/room_occupants_departure.gd:remove_occupant`, `walk_off`).

## Acceptance

- Walking out (or in) across a normal or large room completes briskly (under ~1.0 s instead of 2–3 s), while still visibly walking toward the doorway and fading out at the exit.
- Rapidly removing and re-adding the same character (`out`, `in`, `out`, `in`) never leaves two visible copies of the same figure in the room at once; the character smoothly transitions to returning (or cleanly replaces the stale departing view) with zero leaked or orphaned `EntityView` nodes.

## Validation

- Fast: occupant departure/arrival smoke tests (check `tools/pick_tests.py --covers=src/runtime/world/room_occupants_departure.gd`) with a new regression test for brisk departure duration and rapid `Remove` -> `Add` -> `Remove` -> `Add` spam of the same character.
- Deep: `tools/quick_gate.sh --landing` on the test machine.

## Decisions and evidence

- Root cause 1 (`src/runtime/world/room_occupants.gd:136-147, 1610-1611`): `WALK_PACE = 4.0` and `ENTRANCE_MOST = 3.0` cause `entrance_seconds()` to take 2.0–3.0 s on a typical 8–12 unit room exit.
- Root cause 2 (`src/runtime/world/room_occupants_departure.gd:35-45, 257-279`): `remove_occupant` immediately erases `id` from `occ.views` while the departing `EntityView` remains alive until its tween finishes; a quick `Room.Chars.Add` for the same character spawns a second `EntityView` alongside the still-departing one.

## Handoff / resume

Updated: 2026-12-19 09:09 CET
Commit: none (filed, ready for pickup)
Implemented: none
Validation: none
Next action: Tighten departure/entrance duration in `room_occupants.gd` and deduplicate/reclaim departing figures on rapid re-entry in `room_occupants_departure.gd` / `room_occupants.gd`, with smoke regression coverage.
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-19. Handed over at 369aa81e03; the message names no separate SHA for the review. That is the landed commit. Verdict: LAND. Original: status board, message ed1e28ef3851, from side-tickets-f34ea953.

## Independent review 2026-12-19 · 369aa81e03 · fresh reviewer d547628a (Antigravity subagent)

- reviewer: fresh reviewer d547628a (Antigravity subagent)
- day: 2026-12-19
- sha: 369aa81e03
- verdict: land
- check: creature_entrances_smoke
- source: reviewer's own transcript, Antigravity session d547628a (verdict LAND at 369aa81e03)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
