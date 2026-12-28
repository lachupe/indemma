---
id: "MAPEDIT.1579"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "House Kit Grey Havens"
verification: {"visual": "The street narrows while doors and paths remain clear"}
topic_plan: "self"
fast_check: "Compare room rectangles and connected exits, check profiles"
deep_check: "Inspect streets and harbour models on the shared bake"
review: {"reviewer": "Codex streetreview", "model": "Codex", "day": "2026-12-28", "sha": "94aa2675deed", "verdict": "land", "check": ["test_hand_exits_meet.py", "test_havens_open_walls.py", "test_havens_quays.py"], "remaining": "Check applied child shop placement against reviewed geometry. Confirm views after shared bake.", "source": "Two static layout reviews in storage/readings/havens1579/review.md and second.md", "topic": {}, "recorded_by": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f"}
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "House Kit Grey Havens"]
stage: "handed-over"
branch: "feat/havens-streets-1228"
worktree: "mume3d-havens-streets-1228"
stage_note: "feat/havens-streets-1228 @ a692b7dac8 passed landing gate in 954s, 3 Godot and 26 Python modules. Sent to Bake 8c163f6c2321. Verify regenerated roofs and views after shared bake."
assignment: {"session": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "name": "House Kit Grey Havens", "machine": "archalpha", "worktree": "mume3d-havens-streets-1228", "branch": "feat/havens-streets-1228", "started": "2026-12-28T08:24:50Z"}
---

# MAPEDIT.1579 — Grey Havens street widths, building layout and special place study

## Request

User, 28 December 2026, following the Grey Havens kit FEAT.843

> Please, go on with the outstanding work. Finish layout and streets narrowness. Study special buildings and unique props.

## Acceptance

- Distinguish the narrowest passages, ordinary lanes and wider thoroughfares of Harlond and Forlond. Bring fronts up to narrow streets where neighbouring plots allow. Protect public ways, private walls, harbour edges, landmark entrances and earlier hand edits.
- Study both towns’ special buildings and unique props against room descriptions and installed work. Record gaps separately from changes made.

## Validation

Capture rooms: 1658 1670 1688 1759

Check the whole street and its ends, clear entrances and public ways, then the models on the fresh bake.

## Edit and acceptance

The Grey Havens frame uses room.hand_position through tools/place_by_hand.py and the existing street widths in metres. Keep original map coordinates intact. Undo by reversing the scoped spec and profile changes together.

## Result and handoff

Study and layout in progress. Shared bake and views pending.

## Note 2026-12-28

Two independent geometry reviews passed the revised plan 94aa2675de. Full width changes include 8 m on Old Ropemaker’s Street, Crab Lane, central Small Cobblestone Street and Shaded Lane, 5 m at Well Passage (1.8 m walking centre with edge lamp) and 6 m at Crab Alley. 28 plots, 21 paving profiles, all 50 same-level pairs meet. Knowledge study 1d6223a, studies/grey-havens-2026-12-28 (200 rooms including attached places). Projected roof and miniature inputs e70c8aeab6 include the vineyard move. Next apply and check layout, refresh model stand-ins, gate and hand to Bake.

## Independent review 2026-12-28 · 94aa2675deed · Codex streetreview

- reviewer: Codex streetreview
- model: Codex
- day: 2026-12-28
- sha: 94aa2675deed
- verdict: land
- check: test_hand_exits_meet.py, test_havens_open_walls.py, test_havens_quays.py
- remaining: Check applied child shop placement against reviewed geometry. Confirm views after shared bake.
- source: Two static layout reviews in storage/readings/havens1579/review.md and second.md
- recorded_by: 01a2ba48-15a0-7892-b09f-ea0ded9eaa7f

## Note 2026-12-28

Applied 28 plots and 21 street profiles. All 63 centres and sizes matched, including both pet shop rooms. Zero drift, broken ways or clashes. Static review pair at 94aa2675de. Study and plans on private knowledge study/havens-streets-1228 at 55e4df0. Check Well Passage lamp, arch, adjoining roofs and east turn after bake.
