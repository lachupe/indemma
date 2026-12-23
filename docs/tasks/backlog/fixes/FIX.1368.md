---
id: "FIX.1368"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"scenario": "A made-up front on water with another room's land behind it is seated in its own water room"}
topic_plan: "self"
fast_check: "the rule test on the made-up case in Acceptance"
deep_check: "bake verification of the landing package"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
stage: "in-progress"
branch: "fix/me1223-piers"
worktree: "mume3d-me1223-piers"
assignment: {"session": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "name": "Mapedits", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-me1223-piers", "branch": "fix/me1223-piers", "started": "2026-12-23T16:04:48Z"}
---

# FIX.1368 — A house over the water stands on its side line and over the lawn behind, not inside its water room
## Goal and scope

Request, the user's words:

- MAPEDIT.840, 2026-11-15, at 21446:
  > 21446 is broken as a miniature, at least it has no walls. May be make it an instance. Its placed properly
- MAPEDIT.840, 2026-11-20, at 21446:
  > It is placed, but should be more central in the room. like eastern side, but more center of the eastern side

Outcome:

Let a front that stands on the water, with no seat beyond its line, be seated in its own water room. This must be squared with ADR 0163, which says a house stands outside its doorway and refuses a hand `inside`.

Area: fronts / water. Priority: asked again on 2026-11-20.

### Symptom

21446:east in `mouth_seats.json` is 11.37 x 12.8, `on_water` true, not laid, with no `inside`. The cell behind it is the Shining Lawn 21725.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `inside_strip()` in `bake/planes/building_fronts.py` refuses a seat in the room because there is water under the model, also for a house whose words put it on the water.
- Read: the `on_water` branch (about line 630) then keeps the full size on the side line. The hand keys are along, width, depth and drop, so no hand line can move it in.

## Acceptance

- Made-up case: a front on water with another room's land behind it is seated in the water room.
- The boathouse stands on the middle of the east side of 21446, with nothing over 21725. North, south and west stay open.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
boathouse:21446:side:east
```

## Decisions and evidence

- Map edits: MAPEDIT.840
- ADR 0163.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
