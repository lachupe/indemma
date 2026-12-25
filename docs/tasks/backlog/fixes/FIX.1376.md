---
id: "FIX.1376"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The made-up bed round a sunken room has no straight run of 6 or more points at the cell's border"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
landed: "6eb598ab46c4 2026-12-24"
review: {"reviewer": "independent Opus review of the corrections, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "663aeeb65ae9", "verdict": "land", "check": ["test_under_water_rooms.py"], "remaining": "bake, picture 110683", "source": "<storage>/mapedit-batch/1223/reports/review3-corrections.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "6eb598ab46c4 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1376 — The sea bed over a sunken room is cut as a square pit
## Goal and scope

Request, the user's words:

- MAPEDIT.260, 2026-10-31, 110683 Shallow Gulf:
  > the ship looks amazing, but this square water piece and esp. the land around is strange.

Outcome:

Let the bed fall to the sunken room over a sloped, wandering edge outside the rectangle.

Area: water. Priority: one wreck named.

### Symptom

The bed is at -4.6 over exactly the cell (52,-85), and at -2.2 to -0.3 one point outside it.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `bake/water/fall_beds.py:78` lowers the bed only inside the sunken room's rectangle.
- Inferred: the square in the water's colour comes from this step of depth.

## Acceptance

- Made-up case: the bed round a sunken room has no straight run of 6 or more points at the cell's border.
- The wreck at 110683 stays at -4.6 and in sight.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
gulf-wreck:110683:orbit:0:0.9:30
```

## Decisions and evidence

- Map edits: MAPEDIT.260
- FIX.796 (done; the pit is still there).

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
- check: test_under_water_rooms.py
- remaining: bake, picture 110683
- source: <storage>/mapedit-batch/1223/reports/review3-corrections.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
