---
id: "FIX.1371"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "15258, 15266 and 15267 north and 15276 west draw no wall block"}
topic_plan: "self"
fast_check: "Python rule test of the side pieces"
deep_check: "whole-map count before and after; pictures after the bake"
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
