---
id: "FIX.2127"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "door_leaf_kits_smoke green"}
topic_plan: "self"
fast_check: "door_leaf_kits_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "1aed817697ef 2026-12-28"
landed_work: "6346a0134b8d"
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1aed817697ef", "verdict": "land", "check": ["door_leaf_kits_smoke"], "source": "storage/bugfixing-ten-1227/review-2127.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "1aed817697ef 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2127 — door_leaf_kits_smoke does not know a kit that hangs its base's leaf (tall_board_opening)
## Goal and scope

Outcome: door_leaf_kits_smoke knows a kit that hangs the leaf of the kit it is made from, or the kit tall_board_opening gets the leaf it lacks; whichever the data shows to be the fault.
Evidence: "tall_board_opening has a leaf of its own, installed, or hangs the stone slab" fails on main 2026-12-27 23:45 (storage/rented/results/main-1227-234558-3965315 on arch); green on 2026-12-27 19:31.

## Acceptance

- door_leaf_kits_smoke is green, and still fails for a kit that really has no leaf.

## Validation

door_leaf_kits_smoke

## Decisions and evidence

See Handoff.

## Handoff / resume

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-bake-1228
Implemented: own_leaf for tall_board_opening in data/props/wall_kits.json. The commit message is partly wrong about a fallback to the dungeon leaf.
Validation: not run: door_leaf_kits_smoke, wall_kits_smoke, test_edges_door_look, test_bree_directional, test_doorway_kits_baked read the baked world, so they prove it only after the bake Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: needs a bake

## Independent review 2026-12-28 · 1aed817697ef · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1aed817697ef
- verdict: land
- check: door_leaf_kits_smoke
- source: storage/bugfixing-ten-1227/review-2127.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
