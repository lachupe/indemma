---
id: "FIX.1349"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "A house's opening is levelled to the ground room it stands on"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1349-opening-ground-1222"
worktree: "mume3d-f1349"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1349", "branch": "fix/1349-opening-ground-1222", "started": "2026-12-22T01:32:13Z"}
---

# FIX.1349 — A house's opening is levelled to its room's own floor, not to the ground room it stands on
## Goal and scope

Request, the user's words:

- MAPEDIT.1446, 2026-12-12, 103154 Forest by the Temple Wall:
  > The height is still wrong. eastern room must be raise, room E S lowered. They should be SAME HEIGHT
- MAPEDIT.1426, 2026-12-11, 5705 Among the Ruins:
  > this does not work north has to be at least about as high as this room. Or this room should be lower and north still about as high as this room
- MAPEDIT.1463, 2026-12-17, 5705 Among the Ruins:
  > This whole second layer of the hill is NOT needed. THe icon to the north and room to the north should be AS HIGH

Outcome:

- A way whose own cells lie on a space's footprint stands at the footprint's level (fact space.ground_level): opening, threshold, land under the model and the model itself.
- No held point of a crest or a pass top lies on a footprint's cell.
- Inside 103154 the land climbs from its floor to the door over its last 4 units.

Area: land / heights. Priority: three tickets for one place.

### Symptom

- `heights.json` has 103154 at 4.5117 and 5705 at 7.1494, 2.6 apart, where the user wants one height.
- A height of about 6.2 further east was seen and not traced.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `bake/planes/planes_faces.py:698` `door_openings()` takes `floor = float(planes[rid][0])` and the target `floor + 0.05`. It never reads `ground_room`.
- Other readers do: `bake/land/land_lay.py:95`, `bake/land/story.py:821`, `bake/planes/footprint_levels.py:90`, `bake/inputs/spaces.py:136,166`.
- Refuted 2026-12-22 (run): this alone changes nothing. Four writers lay the cell: the opening, the pass top of 5718 (held 6.2 shelf, the height "further east"), the door's threshold and the seat under the model. The last wins.

## Acceptance

- Made-up case: an opening whose `ground_room` stands 2 over its own room is levelled to the ground room.
- The temple's cell (325,-74), which is both "east of 103154" and "north of 5705", and 5705 stand at one height, land and chapel. 103154 stays on its slope below: "firs climb up the steep slope to the wall of the ancient half-ruined temple on the hill to the east" (corrected 2026-12-22: nobody asked for 103154 at that height).
- A made-up space has one number for the opening's target, the threshold, the seat and heights.json `spaces` level.
- A list of every opening whose target changes.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
temple-wall:103154:orbit:0:0.6:40
ruins-north:5705:side:north
temple-door:103154:side:east
temple-back:5718:side:west
```

## Decisions and evidence

- Map edits: MAPEDIT.1446, MAPEDIT.1426, MAPEDIT.1463
- FIX.1193 (an exit opens its side). ADR 0163 (a house stands outside its doorway).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause
