---
status: current
checked: 2026-12-24
---
# Combat track: where everyone stands in a fight

Goal 13 in [the goals](goals.md). The user, 2026-12-24: "Add new track for all of this - combat".

## Topic acceptance

- In a fight of 13 against 13, or of three sides, the player sees at a glance who is on which side, and who tanks (is being hit).
- Everyone stands on the playable area, on a narrow bridge too, nobody inside another. Figures shrink and the camera comes closer as far as that needs.
- Within a kind's area, left to right is MUME's order. Across the battle lines it is not; numbers on nameplates wait until the user has fought with the lines.
- The client sends no command by itself in a fight.

## Order of work

1. FIX.1640: figures past the 36th stay invisible, and a look makes the crowd forget its places.
2. FEAT.757: one floor for fighters, crowd size and zoom.
3. FEAT.756: the battle line.
4. FEAT.758: areas by kind (agreed by the user, 2026-12-24).
5. FEAT.759: look in a fight.

All of it is game code. No step needs a bake unless ramps and ledges turn out to need a measured zone (FEAT.757).

## Evidence

The review of 2026-12-24 measured made-up floors without a map; no real room and no picture yet. Probes and logs: `<storage>/topics/crowd-review-1224/`.
Current behaviour: [the room's people](../current/props-and-figures.md#the-rooms-people).
