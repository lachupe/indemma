---
id: "FIX.1358"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "13133 shows rubble and broken wood of a ruined house, its ways clear"}
topic_plan: "self"
fast_check: "ruined-house rule tests"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits"]
landed: "f99f5264053e 2026-12-24"
landed_work: "f99f5264053e"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1358 — A ruined house has whole furniture and no ruin props
## Goal and scope

Request, the user's words:

- MAPEDIT.546, 2026-11-09, 13133 Ruined Farmhouse:
  > this room needs more props of a ruined house and room below is a cellar, not a cave
- MAPEDIT.546, 2026-12-11, at 13133 (decision as the ticket records it):
  > (2) Ruined houses get a ruin prop list (broken furniture, rubble, debris).

Outcome:

A ruined house takes a ruin prop list: broken furniture, rubble, debris.

Area: props. Priority: the user decided the rule on 2026-12-11.
On the House kit list of 2026-12-21.

### Symptom

13133 Ruined Farmhouse has the kit mannish_ruined. Its props are a table and chairs, with no rubble and no debris.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Inferred from the data: no prop list is chosen by a room's ruined state. The place in the prop builder was not traced.

## Acceptance

- Made-up case: a room of state ruined gets ruin props with a roof and without one. A whole house does not.
- 13133, which lies under open sky, shows broken furniture, rubble and debris.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
ruined-farmhouse:13133:orbit:200:0.7:22
```

## Decisions and evidence

- Map edits: MAPEDIT.546
- FIX.1123 (props by sky, terrain and reading; not by state).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

Capture rooms: 13133, 13163, 9210, 119168

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
