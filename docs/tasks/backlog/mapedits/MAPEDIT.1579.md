---
id: "MAPEDIT.1579"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The street narrows while doors and paths remain clear"}
topic_plan: "self"
fast_check: "Compare room rectangles and connected exits, check profiles"
deep_check: "Inspect streets and harbour models on the shared bake"
implementers: ["01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "House Kit Grey Havens"]
landed: "065f082920a7 2026-12-28"
landed_work: "a692b7dac840"
review: {"reviewer": "Codex streetreview", "model": "Codex", "day": "2026-12-28", "sha": "94aa2675deed", "verdict": "land", "check": ["test_hand_exits_meet.py", "test_havens_open_walls.py", "test_havens_quays.py"], "remaining": "Check applied child shop placement against reviewed geometry. Confirm views after shared bake.", "source": "Two static layout reviews in storage/readings/havens1579/review.md and second.md", "topic": {}, "recorded_by": "01a2ba48-15a0-7892-b09f-ea0ded9eaa7f", "landed": "065f082920a7 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Note 2026-12-28

Reviewed 12 eye-level views on landed a3dc2e22ee, knowledge study/havens-streets-1228 studies/grey-havens-2026-12-28/street-review/index.html. All 28 baked plots match. Well Passage still wider than an arm span, Crab Alley lacks opposite windows, Valinor spiral stair appears disconnected from tower in view 1643 towards 1642. Shaded Lane roots intrude. Central Street and Forlond forecourt fit. No movement test. Props remain deferred.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
