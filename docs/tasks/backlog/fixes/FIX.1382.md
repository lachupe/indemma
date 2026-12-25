---
id: "FIX.1382"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A made-up mouth under a one-way drop from a bank 4.5 high is laid"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
landed: "6d3b6b144b13 2026-12-24"
review: {"reviewer": "independent Opus review of the corrections, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "663aeeb65ae9", "verdict": "land", "check": ["test_mouth_land.py"], "remaining": "bake must confirm 16026 east", "source": "<storage>/mapedit-batch/1223/reports/review3-corrections.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "6d3b6b144b13 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1382 — A cave mouth in a stream bank is refused, and a loose rock stands there instead
## Goal and scope

Request, the user's words:

- MAPEDIT.1231, 2026-11-25, 16026 Confluence of Two Streams:
  > the entrance east does not touch the wall

Outcome:

First run the test for 16026 and name what it counts. If it is the drop, a one-way way over a bank does not refuse the mouth under it.

Area: ways / cave mouths. Priority: one place; the cause is inferred.

### Symptom

16026:east is not laid, with the reason "a walk across", and a `water_rock` is drawn. 16026 lies at 8.70 and 16159 over the bank at 13.23. 16159 has a one-way drop west into 16026.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the refusal and the rock.
- Inferred, not run: the one-way drop over the bank counts as a walk through the same side. The test is in `bake/planes/mouth_land.py` (888-932).

## Acceptance

- Made-up case: a mouth under a one-way drop from a bank 4.5 high is laid.
- 16026 east is a dark opening in the bank's own rock, with no free rock, and the drop from 16159 still works.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
mouth:16026:side:east
```

## Decisions and evidence

- Map edits: MAPEDIT.1231
- FIX.635 (done; its last check still saw the loose rock). FIX.1193.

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
- check: test_mouth_land.py
- remaining: bake must confirm 16026 east
- source: <storage>/mapedit-batch/1223/reports/review3-corrections.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
