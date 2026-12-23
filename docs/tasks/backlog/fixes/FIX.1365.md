---
id: "FIX.1365"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"scenario": "A made-up hand portal on an exit with no known target stands and the exit's target stays unknown"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
stage: "in-progress"
branch: "fix/me1223-portals-walker"
worktree: "mume3d-me1223-portals"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-portals", "branch": "fix/me1223-portals-walker", "started": "2026-12-23T16:06:32Z"}
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
review: {"reviewer": "independent Opus review of the corrections, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "663aeeb65ae9", "verdict": "land", "check": ["test_layout_py_placement.py"], "remaining": "bake, picture 112138 east", "source": "<storage>/mapedit-batch/1223/reports/review3-corrections.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44"}
---

# FIX.1365 — An exit known but not mapped cannot stand as an entrance
## Goal and scope

Request, the user's words:

- MAPEDIT.1343, 2026-12-01, 112138 Tangled Marshlands:
  > East is actually more or less mapped. It should be at least an instance entrance

Outcome:

A hand portal on an exit with no known target is drawn as the entrance of the space it belongs to. No target is invented. Then add 112138 east to that space.

Area: layout / portals. Priority: two places have this shape.

### Symptom

112138's east exit has no target in the map, so nothing stands there. The swamp behind it exists as `space:emyn-foul-swamp`. 14455 east has the same shape.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `crossings_of()` at `bake/layout_py/space_doors.py:25` makes portals only from exits with a target.

## Acceptance

- Made-up case: a hand portal on such an exit stands, and the exit's target stays unknown.
- 112138 east shows the swamp's entrance.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m1343:112138:side:east
```

## Decisions and evidence

- Map edits: MAPEDIT.1343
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
- check: test_layout_py_placement.py
- remaining: bake, picture 112138 east
- source: <storage>/mapedit-batch/1223/reports/review3-corrections.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44
