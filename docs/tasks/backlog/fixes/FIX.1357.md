---
id: "FIX.1357"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "13163 has worked walls, the same room under a hill stays a cave, and the changed rooms are listed"}
topic_plan: "self"
fast_check: "unit rule test"
deep_check: "bake and picture"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session"]
landed: "bdc2a9f3ea2e 2026-12-24"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1357 — An underground room under a house reads as a cave, not a cellar
## Goal and scope

Request, the user's words:

- MAPEDIT.546, 2026-11-09, 13133 Ruined Farmhouse:
  > this room needs more props of a ruined house and room below is a cellar, not a cave
- MAPEDIT.546, 2026-12-11, at 13133 (decision as the ticket records it):
  > (1) An underground room below a house reads as a cellar, not a cave.

Outcome:

An underground room under a house takes worked masonry and the house's cellar walls.

Area: house kit / materials. Priority: the user decided the rule on 2026-12-11.
On the House kit list of 2026-12-21.

### Symptom

13163 A Musty Cellar (TUNNEL) has natural masonry, no kit and closed kind rock, though its materials say mannish and its words say "cellar of the ruined farmhouse".

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `kit_for()` in `bake/room_rules/room_facts/look.py` (from line 328) returns no kit when the base of the kit differs from the masonry.
- Inferred: the terrain gives the masonry before the building above is asked.

## Acceptance

- Made-up case: a TUNNEL room with a house over it has the house's kit. The same room under a hill stays a cave.
- 13163 has worked walls.
- The list of every room that changes.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
ruined-farmhouse:13133:orbit:200:0.7:22
musty-cellar:13163:eyes:0
```

## Decisions and evidence

- Map edits: MAPEDIT.546
- The ruin props of the same ticket are FIX.1358. FIX.793 (one material resolver).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
