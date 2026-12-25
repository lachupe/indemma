---
id: "FIX.1375"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A made-up beach at 0.54 with an open sea side has water at its edge"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
landed: "4e7708328a70 2026-12-24"
review: {"reviewer": "independent Opus review of the corrections, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "663aeeb65ae9", "verdict": "land", "check": ["test_coast_stands_back.py"], "remaining": "bake, picture 110563 west", "source": "<storage>/mapedit-batch/1223/reports/review3-corrections.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "4e7708328a70 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1375 — Sand stays above the sea past the open side of a beach
## Goal and scope

Request, the user's words:

- MAPEDIT.259, 2026-10-31, 110563 Sandy Beach:
  > west appears to be walkable, but its not

Outcome:

Past an open sea side the land lies under the sea, also for a land room.

Area: land / water. Priority: one beach named.

### Symptom

Past the west side of 110563 the land stands at 0.1 to 0.5 for half a cell. The sea is at 0.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `bake/surface/surface_features.py:83` holds the land past an open side under the sea for a sea room, and at the room's floor less 0.25 for any other room. Here that is 0.29.

## Acceptance

- Made-up case: a beach at 0.54 with an open sea side has water at its edge.
- 110563 west shows water at its edge and no rocks, as the user listed it on 2026-10-04.
- The count of such sides before and after.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
beach-west:110563:side:west
```

## Decisions and evidence

- Map edits: MAPEDIT.259
- FIX.564, FIX.375 (neither is this).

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
- check: test_coast_stands_back.py
- remaining: bake, picture 110563 west
- source: <storage>/mapedit-batch/1223/reports/review3-corrections.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
