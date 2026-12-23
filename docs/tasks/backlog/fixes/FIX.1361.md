---
id: "FIX.1361"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"scenario": "Two made-up rooms joined by two exits: each walk uses the path of the exit that was walked"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
stage: "in-progress"
branch: "fix/me1223-portals-walker"
worktree: "mume3d-me1223-portals"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-portals", "branch": "fix/me1223-portals-walker", "started": "2026-12-23T16:07:02Z"}
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
review: {"reviewer": "independent Opus review of the corrections, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "663aeeb65ae9", "verdict": "land", "check": ["path_walk_smoke"], "remaining": "picture m1134 106087", "source": "<storage>/mapedit-batch/1223/reports/review3-corrections.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44"}
---

# FIX.1361 — The walk between two rooms joined twice takes the other exit's path
## Goal and scope

Request, the user's words:

- MAPEDIT.1134, 2026-11-20, 106087 Deep in the Tangle of Mirkwood:
  > when going east from this room it somehow make a full path south then east then north. If this is an override - it's not required anymore
- MAPEDIT.1134, 2026-12-08, at 106087:
  > however going east draws the following animation: the char goes south, then south east, lands south of the eastern room and then goes back north and in the northern part of the room. I can also see the "tracks" of this "fake road".

Outcome:

- Pass the walked direction to `path_way()` and use only that exit's path, or a straight step when it has none.
- Lay no trodden path between two rooms that already meet by a level exit.

Area: walker. Priority: the figure walks a wrong way on screen.

### Symptom

106087 and 106086 are joined east/west and also north/south. Walking east plays the south way. `found.json` holds a trodden path 106086|south.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `path_way(from, to)` at `src/runtime/app/walker.gd:792` looks a path up by the pair of rooms and never gets the direction walked.
- Proven in the data: the path of the second exit is laid though the rooms already meet.

## Acceptance

- Made-up case: two rooms joined by two exits. Each walk uses the path of the exit that was walked.
- East from 106087 is one straight step into 106086, with no tracks round the south.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m1134:106087:orbit:0:0.9:35
```

## Decisions and evidence

- Map edits: MAPEDIT.1134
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
- check: path_walk_smoke
- remaining: picture m1134 106087
- source: <storage>/mapedit-batch/1223/reports/review3-corrections.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44
