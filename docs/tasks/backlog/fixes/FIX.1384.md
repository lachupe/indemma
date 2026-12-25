---
id: "FIX.1384"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Pot-holes in a road's words give no hole, a hole that leads down still does"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "76766a4e4085 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1384 — "Pot-holes" in a road's words are read as a hole in the ground
## Goal and scope

Request, the user's words:

- MAPEDIT.1451, 2026-12-16, 1940 Old East Road:
  > the room up is literally 1S of this room. Try to re-layout

Outcome:

Do not match a kind's word inside a compound such as pot-hole or well-worn.

Area: ways / words. Priority: one pair of ways.

### Symptom

1940 up and 3233 down bake as `hole`, with the pot-holes sentence as evidence. That this is the brown block in the user's picture is inferred.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Proven: in `data/props/ways.json` the kind `hole` has the pattern `\bholes?\b`, which matches inside "pot-holes". The same fault, proven over all 4833 way ends: "a well-worn floor" matches the well of `hole`.

## Acceptance

- Made-up case: "full of pot-holes" gives no hole. "A hole leads down" still does.
- 1940 up and 3233 down bake as `slope`. The only other ways that change are those whose `hole` was read inside a compound (21985/22024, 117903/118101, 2109/19814, 93650/93651).

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
old-east-road:1940:orbit:180:0.9:90
pot-holes:1940:orbit:0:0.6:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1451
- MAPEDIT.1451 itself asks for a new layout. That is a separate question to the user.

### Finished edits that wait for this

Only the kind of the way waits for this. The layout of MAPEDIT.1451 does not.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Note 2026-12-22

2026-12-22: fixed on fix/1384-pot-holes-1222 @ ddea6e4bff, not landed. One entry, not_before in data/props/ways.json, read by both twins. tests.test_way_kinds passes; way_kind_rules_smoke.gd was extended and not run. Open: 93650 up is now a trapdoor (door ceiling) while 93651 down stays a hole (door pegs), as derive() reads each end's own door name first. Next: Godot smoke, the bake, the pictures.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
