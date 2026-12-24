---
id: "FIX.1394"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Mapedit workers session"
verification: {"visual": "boulders lie on the slope past 15161 south and 106332 north"}
topic_plan: "self"
fast_check: "redhorn smoke"
deep_check: "pictures after the bake"
review: {"reviewer": "wave 2b reviewer (read-only agent, wrote none of the code)", "model": "Opus 5.6", "day": "2026-12-24", "sha": "aa7dcdc0a350", "verdict": "land", "check": ["test_side_strewn.py"], "remaining": "Picture of 15161 south after the bake. First review held at da75c39d2b; its four faults are met.", "source": "<storage>/mapedit-batch/1223/reports/review-relook-1224.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44"}
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits", "me-1394-boulders"]
stage: "handed-over"
branch: "claude/me-1394-boulders-227f2d@aa7dcdc0a3"
worktree: "mume3d-take-ticket"
stage_note: "PLEASE LAND sent; Bake takes it on d4658ffea7's green gate, joined tree gated again after the bake"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedit workers session", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-take-ticket", "branch": "claude/me-1394-boulders-227f2d@aa7dcdc0a3", "started": "2026-12-24T00:51:24Z"}
---

# FIX.1394 — Boulders named on a slope stop at the room's edge and do not lie on the land beyond
## Goal and scope

Request, the user's words:

- MAPEDIT.9, 2026-10-05, at 15161:
  > Add this map bugs to todo
  The ticket read the rest from the user's picture: the boulder slope that blocks the way south is not there.

Outcome:

A closed side whose words say a slope covered with boulders strews them down the land beyond, where no room stands.

Area: sides. Priority: one place.

### Symptom

15161 south: the empty slope in cell (369,-152) stays bare below the edge. The map-edit package of 2026-12-21 puts four boulders on the edge by hand.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read by the worker: a side's band is as deep as its course, and a hand prop must stand within 8 units of its room's middle.

## Acceptance

- Made-up case: such a side with an empty cell beyond has boulders on that cell's slope.
- 15161 south shows boulders below its edge.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
m9:15161:orbit:20:0.6:40
```

## Decisions and evidence

- Map edits: MAPEDIT.9
- FEAT.67 (borders).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Red on main 2026-12-23

redhorn_pass_smoke red on main c63e3ed04 (source A: full suite, rented machine, session c330392c, board 398f74604f84): room 15161 four boulders stand 0.24-2.32 above the ground; room 15257 north closed by its rock screen. No other open ticket for the second part.

## Views

Capture rooms: 15161, 106332

## Independent review 2026-12-24 · aa7dcdc0a350 · wave 2b reviewer (read-only agent, wrote none of the code)

- reviewer: wave 2b reviewer (read-only agent, wrote none of the code)
- model: Opus 5.6
- day: 2026-12-24
- sha: aa7dcdc0a350
- verdict: land
- check: test_side_strewn.py
- remaining: Picture of 15161 south after the bake. First review held at da75c39d2b; its four faults are met.
- source: <storage>/mapedit-batch/1223/reports/review-relook-1224.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44
