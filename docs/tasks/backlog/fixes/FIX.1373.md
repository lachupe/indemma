---
id: "FIX.1373"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"scenario": "A made-up road in a bed narrower than itself has no paint on the walls"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
stage: "in-progress"
branch: "fix/me1223-paint-hills"
worktree: "mume3d-me1223-paint"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-paint", "branch": "fix/me1223-paint-hills", "started": "2026-12-23T16:05:58Z"}
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
review: {"reviewer": "independent Opus review of the corrections, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "663aeeb65ae9", "verdict": "land", "check": ["test_paint_walls.py"], "remaining": "bake, pictures 116968, 116014, 8639, 16312", "source": "<storage>/mapedit-batch/1223/reports/review3-corrections.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44"}
---

# FIX.1373 — Road paint climbs the walls of a narrow pass
## Goal and scope

Request, the user's words:

- MAPEDIT.983, 2026-11-18, 116968 Narrow Mountain Road:
  > in this room the trail texture got on the sides of the room. it is narrow

Outcome:

Fade the road out on a wall, or hold its width to the flat bed. A way that climbs along its own line keeps its paint.

Area: paint. Priority: 35 of 3870 road cells, by the worker's count.

### Symptom

At 116968 the road's half width is 2.2 to 2.3 and the flat bed is 4 to 6 wide. 7 of its 19 road points lie on land steeper than 45 degrees.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `src/shared/world/shaders/land_paint.gdshaderinc:147` takes only a fifth of a road's paint away on a wall. `bake/paint/surface_paint.py` writes the half width without looking at the land.

## Acceptance

- Made-up case: a road in a bed narrower than itself has no paint on the walls.
- The seven points of 116968 are bare rock.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m983:116968:orbit:0:0.8:30
```

## Decisions and evidence

- Map edits: MAPEDIT.983
- None found.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-23 · 663aeeb65ae9 · independent Opus review of the corrections, fresh context

- reviewer: independent Opus review of the corrections, fresh context
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 663aeeb65ae9
- verdict: land
- check: test_paint_walls.py
- remaining: bake, pictures 116968, 116014, 8639, 16312
- source: <storage>/mapedit-batch/1223/reports/review3-corrections.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44
