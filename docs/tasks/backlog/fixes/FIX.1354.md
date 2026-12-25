---
id: "FIX.1354"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A room stacked over another counts its storey from the floor under it"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "76766a4e4085 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1354 — A room stacked over another counts its storey from the ground, not from the floor under it
## Goal and scope

Request, the user's words:

- MAPEDIT.1345, 2026-12-01, 14631 In the Tree:
  > platform has to be higher, like twice

Outcome:

A stacked room's height starts at the floor of the storey 0 room under it.

Area: land / heights. Priority: one place named, others not counted.

### Symptom

14631 stands one storey over 14702 at 33.491, and 14702's floor is 32.149: 1.34 apart instead of 4.6. 14702 is a ridge crown with a hill lift of 9.2.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Proven (corrected 2026-12-22): the story seats each stacked room before the planes stage, and that stage then moves the land's
rooms. 14702 stood at 28.71 when the story put 14631 a storey over the ground there (28.89), and at 32.15 at the end. No pass
seated the stacked rooms again. The first reading of this ticket blamed `story_floors()` alone. Changing only that would have left
14631 at 33.31, 1.17 over 14702.

Proven, smaller: the ground is a river's bed, not its water, so 1054, 110704 and 1377 had rooms 3.67 over the water.

### Rule

One function, `seat_storeys()` in `bake/land/story.py`, seats every room off storey 0 a storey (4.6) off the final floor of the room
under it (over it, for a pit). The story calls it, and the planes stage calls it again once the land is final. Ways up and down still climb
their step. Two kinds keep the height they have today:

- A room over water whose way down leads into that water: 110713 Narrow Pier and 17804 Out on a Limb. The user asked the pier "to the
  ground (almost)", so this fix does not lift it. The pier's own map edit (MAPEDIT.1460) settles its height.
- A room with none under it: 106065, 108052, 109014, 109137 and 12932. 106065 needs its own ticket if its height is wrong.

## Acceptance

- Made-up case: a room on storey 1 over a room lifted 9 stands 4.6 over that room's floor.
- 14631 stands 4.6 over 14702. That is more than three times today's gap; the user asked for "like twice", so show the picture.
- The list of every stacked room that moves: `<storage>/topics/stabilize-1221/plans2/FIX.1354-moves.txt`.
- 22735 In a Tree, today 0.86 under 8425, stands 4.6 over it; its level exits become drops of 8.0 and 9.2, so show the picture. 95121 A Pit gets 1.9 shallower: a picture too.
- `bake/tools/verify.py` check `storey_seats` holds on the baked world, and `height_fine.bin`, `water.bin` and `ledges.json` are byte-equal to the base bake.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
tree-platform:14631:orbit:165:0.36:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1345
- ADR 0203 and ADR 0018 bar outdoor storeys by hand, so no hand line can do this.

### Finished edits that wait for this

`<storage>/mapedit-batch/1221/wave2/dunland/review/spec-with-1345.json`: drop its storey 2 line for 14631. With this fix that line would
put the platform 9.2 over the ridge. Mapedits said on 2026-12-22 that the line is dropped.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Implemented 2026-12-22

Branch fix/1354-storey-from-floor-1222 @ b7fa3d3b61, on base/stab2-1222; not baked. The planes stage seats the stacked rooms again on the final floors (story.reseat_storeys()). 110713 Narrow Pier is left at its height on purpose, 17804 Out on a Limb by the same rule. Still to prove at the bake: height_fine.bin, water.bin and ledges.json byte-equal to the base, verify storey_seats, pictures of 14631, 22735 and 95121.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
