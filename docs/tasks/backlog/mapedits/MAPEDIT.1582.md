---
id: "MAPEDIT.1582"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "7c9c9544-631c-59f0-8b4a-404938212f80"
verification: {"visual": "Picture of 12132 with the reported camera after the bake"}
topic_plan: "self"
fast_check: "focused test of the changed rule"
deep_check: "fresh review and picture"
worker_size: "medium"
stage: "handed-over"
branch: "mapedit/1582-causeway-shore-1228@35ec1203521b6f44428fc37d2c29381be3de9b33"
worktree: "mume3d-mapedit-1582-causeway-1228"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "7c9c9544-631c-59f0-8b4a-404938212f80", "machine": "archalpha", "worktree": "mume3d-mapedit-1582-causeway-1228", "branch": "mapedit/1582-causeway-shore-1228@35ec1203521b6f44428fc37d2c29381be3de9b33", "started": "2026-12-28T17:12:53Z"}
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
review: {"reviewer": "independent Sonnet review", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "35ec1203521b", "verdict": "land", "check": ["test_bridges_under.py"], "source": "<storage>/mapedits-1227/ten/review-1582.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
---

# MAPEDIT.1582 — The waterline at the Great Causeway is a ruled straight line

Reported by the user on 2026-12-28, relayed by the session Showcase redesign for alpha release: "the waterline at the Great Causeway is very straight."

Picture: <storage>/topics/showcase/causeway-waterline-1228.png (main 1b3a1ecfb6, after nb5). View: room 12132, `#cam orbit 0 0.3 36`.
The western pool's north edge is a ruled line under the bridge, its east edge runs straight along the causeway's ramp, and dry bed lies
between the water and the piers on both sides of the ramp.

## Acceptance

- The pool's shore under the bridge and along the ramp is as irregular as the other shores of the same water, with no ruled edge.
- Water stands under the bridge's arches where the rooms there are water; the ways over and under the causeway stay walkable.

## Validation

Capture rooms: 12132

## Cause and choice, 2026-12-28

The rooms under the arches (95760, 95761, 95762, 99350) lie at -2.26, 5.0 under the decks at 2.74 (HS.161 to HS.164); the river beside them stands at
0.36 and ends at their cells' edges. Chosen by the session, not asked: the decks go up to about 5.2 and the ground under them to just below
the river, so the headroom stays 5.0 and shallow water stands under the arches. Why: 95760 "Water stands about six inches deep", 12139 "Sixty
feet above the mud flats", "columns ... fifty feet or more". Not chosen: arches half as high. Notes: <storage>/mapedits-1227/ten/work-1582.md.

## Independent review 2026-12-28 · 2bd164dc39e6 · independent Sonnet review

- reviewer: independent Sonnet review
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 2bd164dc39e6
- verdict: land
- check: test_bridges_under.py
- source: <storage>/mapedits-1227/ten/review-1582.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Independent review 2026-12-28 · 35ec1203521b · independent Sonnet review

- reviewer: independent Sonnet review
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 35ec1203521b
- verdict: land
- check: test_bridges_under.py
- source: <storage>/mapedits-1227/ten/review-1582.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80

## Note 2026-12-29

Missed the night bake nb10 (2026-12-28): the hand-over went to the session Bake instead of the coordinator. Goes in the 13:00 bake of 2026-12-29: after nb10 lands, merge main and send PLEASE LAND to the coordinator. Not baked or pictured yet.
