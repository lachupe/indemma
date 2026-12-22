---
id: "FIX.1388"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "Wooden supports draw timber, stone pillars stay columns"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1388-timber-supports-1222"
worktree: "mume3d-f1388"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1388", "branch": "fix/1388-timber-supports-1222", "started": "2026-12-22T02:36:26Z"}
---

# FIX.1388 — Wooden supports are drawn as columns
## Goal and scope

Request, the user's words:

- MAPEDIT.1199, 2026-11-25, 101110 A Hidden Tunnel:
  > The desc states, this is a smoothly carved tunnel in a sandy (?) soil. So, i'd like sandy colours. and i guess if its well craften we should get some much more regular room sizes and smoothness? Pillars, for example are hidden in the soil atm. Also the pillars are of the wrong design i guess?

Outcome:

A support or pillar of wood under rock or earth draws `timber_supports`, clear of the wall.

Area: props. Priority: 27 rooms, by the worker's count.

### Symptom

101110 bakes `column` from "a few wooden support pillars". 27 rooms do the same from words with wooden, timber or beam. 101110 itself is set by hand in the map-edit package of 2026-12-21.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: 101110.
- Proven by running the props decision over every room (2026-12-22): the reading decides these, not a word rule. The reread
  had no timber kind, so it called wooden posts `column`, and `y13_look()` in `bake/props/looks.py` never asked the material.
  Three registry rows (`timber_support`, `timber_shoring`, `wooden_pillars`) said "the sides system draws it", which is not so.
- Read: pillars inside the wall come from `MapProps.arrange()` in `src/runtime/rooms/map_props.gd`. It set columns at fixed
  places of the cell and never asked the cave field how wide the hollow is; every other prop does (`PropSlots.usable()`).

## Acceptance

- Made-up case: "wooden support pillars" in a tunnel draw timber. "Stone pillars" stay columns.
- 101110 (hand row dropped), 115542 and 118621 show timber.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
tunnel:101110:orbit:200:0.7:26
supports:115542:eyes:0
supports-2:118621:eyes:0
```

## Decisions and evidence

- Map edits: MAPEDIT.1199
- FEAT.145 (word rules for props).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
