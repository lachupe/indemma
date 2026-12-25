---
id: "FIX.1370"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_named_walls"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_named_walls"
deep_check: "120206 and 11404 show timber walls after the next bake"
implementers: ["House kit worker"]
landed: "15a9340bf147 2026-12-23"
landed_work: "15a9340bf147"
review: {"reviewer": "indemma-reviewer", "model": "Claude Sonnet 5.5 (Medium)", "day": "2026-12-23", "sha": "aecfe6da12", "verdict": "land", "check": ["test_named_walls.py"], "remaining": "120206 and 11404 on pictures after the next bake", "source": "subagent review e180159d-2655-4227-80c2-488d9e1b3e7e", "topic": {}, "recorded_by": "unregistered", "landed": "15a9340bf147 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1370 — Barns and the insides of trees are drawn with the town's stone kit
## Goal and scope

Request, the user's words:

- MAPEDIT.1223, 2026-11-25, 120206 Old Barn:
  > this is a barn, not a city. We need better inner kits
- MAPEDIT.588, 2026-11-12, 553 Inside a Tree:
  > This room is "inside a tree" Not a dwarven building. Outside it's also presented as a hut, But it has to be a tree, likely old one or something. Check the room descriptions and fix this.

Outcome:

Where no wall material is read, a barn or a stable by name gives timber, and the inside of a tree gives living wood.

Area: house kit / materials. Priority: two tickets, a rule by the room's name.
On the House kit list of 2026-12-21.

### Symptom

120206 Old Barn and 553 Inside a Tree have no `wall_look`, so the mannish town kit stays. The map-edit package of 2026-12-21 sets both by hand.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `wall_look()` at `bake/room_rules/room_facts/look.py:108` reads only `materials.walls`. A name such as Old Barn never sets it.

## Acceptance

- Made-up case: a room named Old Barn with no read walls has timber.
- 120206 and 11404 Inside the Barn have timber with no hand row.

## Validation

Rule test: tests/test_named_walls.py (test_named_walls) on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
barn:120206:orbit:30:0.5:20
```

## Decisions and evidence

- Map edits: MAPEDIT.1223, MAPEDIT.588
- The barn's own wall piece is the model request module:barn-wall-timber-interior. FEAT.657 (rooms in a trunk).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-23 · aecfe6da12 · indemma-reviewer

- reviewer: indemma-reviewer
- model: Claude Sonnet 5.5 (Medium)
- day: 2026-12-23
- sha: aecfe6da12
- verdict: land
- check: test_named_walls.py
- remaining: 120206 and 11404 on pictures after the next bake
- source: subagent review e180159d-2655-4227-80c2-488d9e1b3e7e
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
