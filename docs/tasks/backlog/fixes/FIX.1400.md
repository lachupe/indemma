---
id: "FIX.1400"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "A walked path across a canyon dips a little and is never the canyon's deepest room"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1400-canyon-crossing-1222"
worktree: "mume3d-f1400"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1400", "branch": "fix/1400-canyon-crossing-1222", "started": "2026-12-22T01:33:09Z"}
---

# FIX.1400 — A walked path that crosses a canyon drops by the canyon's whole depth
## The user's words

- MAPEDIT.769, Greenway 120469:
  > The cliffs should be raising up, not this room dropping like 100m down all at once
- The user, 2026-12-21, on the rule (ADR 0451):
  > the path should "react" and go down some. [...] It shouldn't be the deepest room of the canyon for sure. So, i would per default rule: drop the height by some, but not awfully much.

## Symptom

- Greenway 120469 stands at 5.0; its road neighbours stand at 10.7 (120468, north) and 7.7 (120504, south).
- Of 119 one-room canyon bodies, 23 stand more than 4.6 under every level way they have. The largest: 120760 (17.0), 7845 (15.1), 111448 (10.0), 7234 (9.6), 110570 (9.0). Some may be meant.

## Cause

- Read: `bake/land/landform_field.py` `canyon_clamps()` holds every walled member (`walled_members()`) at the depth its words give, "the canyon wins" (2026-11-12). A room the path only crosses is not told apart from the canyon's bottom.

## What to change

- Tell a crossing from the rest: a canyon member that a walked path enters from outside the canyon and leaves again to outside it. A room with one way in is a destination, not a crossing.
- A crossing goes down some under the lower of the path's rooms outside. Start from 0.5 to 1.5 units; the user has not set the number.
- Where the canyon has other members, the crossing is never its deepest room.
- The walls keep their height over the crossing, so the cliffs rise beside the path.
- A hand line for a room wins over the default. List the hand exceptions NC.1 to NC.6 that the rule makes unnecessary; do not remove them unseen.

## Acceptance

- Made-up cases: a one-room crossing dips by the set amount; a longer canyon keeps its depth away from the crossing; a quarry with one way in keeps its depth.
- The ticket lists every room whose floor changes, old and new height, each read against its words before landing.
- No walk over its limit that was within it before.

Capture lines:

```
greenway-gorge:120469:orbit:180:0.6:40
greenway-gorge-eyes:120469:eyes:0
```

## Related

- ADR 0451, ADR 0054, FEAT.227, FIX.596
- Map edits: MAPEDIT.769, MAPEDIT.955, MAPEDIT.1341 (single places, corrected by hand in the map-edit package of 2026-12-21)

## Design state 2026-12-22

The size of the dip is not the user's: their words are "drop the height by some, but not awfully much" (ADR 0451). 1.0 is the choice of the worker's plan and the adviser; the first pictures go to the user, who decides. Built on FIX.1347's branch; plan and room list in <storage>/topics/stabilize-1221/plans2/.
