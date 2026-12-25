---
id: "FIX.1349"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A house's opening is levelled to the ground room it stands on"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "76766a4e4085 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Handoff 2026-12-22, implemented

Branch fix/1349-opening-ground-1222 @ 3251b88f36. No bake, no Godot run. - One opening of the world changes: 103154 east, 4.56 to 7.20. 5567 east (same space, no cells on the footprint), 11262 east and 93651 west keep theirs. One pass top's stub leaves a footprint: 5718 west. - Run on the baked tile with the real opening, crest, hold() and lay() (runs/fix1349/impl/sim.py in the topic folder): the cell 7.15 to 7.20 whole, the climb inside 103154 4.5, 5.85, 7.15 over 4 units, the chapel seated at 7.15 (row's rise 2.6377), no door fault. The tile solve, the banks and the pits were not run. - hold() and lay() over the whole baked map, old code against new without a ground room: equal land and rows. With it: 118 points, all in x 324 to 326, y -75 to -73. - Pictures decide the east and south-east edge of the pad over 5718 and 5706 (2.5 to 5 down). - Say to the user with the picture: chapel and courtyard are level at 7.15; if the hill still reads as a second layer, 5705 and the chapel come down together by a hand line (about 1.0). - Left alone, a small ticket of its own (editing spaces.py wakes about 14 steps): bake/inputs/spaces.py picks the first stated ground room in spaces_of() and the last in space_levels; land_lay.py lays the footprint at the ground room's coarse height (6.2) before the planes end it at 7.15.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
