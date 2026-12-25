---
id: "FIX.1371"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "15258, 15266 and 15267 north and 15276 west draw no wall block"}
topic_plan: "self"
fast_check: "Python rule test of the side pieces"
deep_check: "whole-map count before and after; pictures after the bake"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "Sonnet worker of the Bugfixing session"]
landed: "28759f700208 2026-12-25"
landed_work: "47237ae19ac8"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "28759f700208", "verdict": "land", "check": ["test_side_compose.py"], "remaining": "pictures of 15267 north, 15279 north and 12848 south after the bake", "source": "<storage>/topics/bugfixing-1223/review-1371.md; review started by the Bugfixing session", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "28759f700208 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1371 — Wall blocks named by one edge spread to the natural sides of the same run
## Goal and scope

Request, the user's words:

- MAPEDIT.753, 2026-11-14, 15279 Mountain Trail:
  > There are walls on the west. City walls. or house walls, hanging in the air. This needs to be fixed and removed

Outcome:

Guard built kinds, field fences and broken walls in the same place as mounds.

Area: sides. Priority: 610 edges mix wall blocks with natural pieces, by the worker's count.

### Symptom

15258 north has 6 wall blocks, 15266 north 3, 15267 north 19, and 15276 west has some, on a mountain side. 15279 north had 13 and is closed by hand in the map-edit package of 2026-12-21.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `course_pool()` in `bake/side_pieces/side_small.py` returns the whole run's total for a natural main kind. The guard in `side_compose.py` covers only MOUND_KINDS.
- Which side of the run brings in the wall was not traced.

## Acceptance

- Made-up case: a run with one walled edge and one rock edge lays no wall block on the rock edge.
- 15258, 15266 and 15267 north and 15276 west draw no wall block. 15279 north draws none with its hand line dropped.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture rooms: 15279, 15267, 15258

Capture lines:

```
m753:15279:orbit:0:0.6:40
m15267:15267:side:north
```

## Decisions and evidence

- Map edits: MAPEDIT.753
- FIX.793 (one course per closed stretch). 8288 north is a whole wall on a mountain side and may have another cause.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-24 · 28759f700208 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 28759f700208
- verdict: land
- check: test_side_compose.py
- remaining: pictures of 15267 north, 15279 north and 12848 south after the bake
- source: <storage>/topics/bugfixing-1223/review-1371.md; review started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Reviewed LAND at 28759f7002. Waits for tonight's bake: then one branch with FIX.1453 from the new main (conflict in side_compose.py: keep both model_bodies() and closes_corner()), one gate, next bake. The review's one bad case: 571 south loses 6 units of fence beside the gate at 573 west; a hand line cures it. House kit asked about the 193 building openings.

## Note 2026-12-24

House kit, 2026-12-24 (9ff3d8fcfdb7): no clash, take all 193. Conditions: merge main after feat/house-kit-all-1223 landed (conflict in side_compose.py) and make the list again; send them any room of Fornost, Grey Havens, Rivendell, Bree or Tharbad on it; after the bake look at 15120 (wears their crown) and the building_back ones 103416, 514, 86.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
