---
id: "FIX.691"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-02"
---

# FIX.691 — One ceiling over an open space: rooms open onto a hall share its ceiling (Gabil Felak's mixed ceilings)
## Goal and scope

The user, 2026-11-28, in the Blue Mountains: "In the hall i saw some strange discrepancies between the ceilings. Some rooms had
higher, some rooms had lower ceiling. In the same cavern i think." And: "Some of the rooms might be parts of the guilds inside theb3
mountains btw."

A room's ceiling height comes from the reading of its own hall (`data/overlays/readings_ceilings.json`, `ceiling_hall`), and only rooms
of one read hall share a ceiling (`RoomCeiling.hall_of()`). In Gabil Felak the eight cavern rooms share "unseen" (lost in darkness);
the pool room 66 Zaram Durinul and the cavern's east entrance 69 carry no height or their own, so the low vault or a middle height
stands among the dark: a slanted slab where they meet (trial 1128i, storage/bm-halls/trial-1128i, `cavern-towers`, `cavern-ne-corner`).
The grand apartment hall (rise 8) and its passage 97368 differ the same way. A map-wide class: every read hall beside rooms of other
names that open onto it. Owned paths: `src/runtime/rooms/room_ceiling.gd` (`hall_of()`), its tests.

## Acceptance

- A room joins a hall's ceiling where it opens onto a room of the hall with no wall between them (same frame and storey) and its own
  words give no height; it takes the hall's rise or its "unseen".
- A room with walls of its own (70 Locksmith's Shop) and a room inside a built thing standing in the hall (the guild rooms inside the
  three mountains: 119449 and 119450 Zirakzigil, 72 and 17676 Barazinbar, 71 Bundushathur) keep their own ceiling.
- A map-wide census lists the rooms that change, before and after, by place.

## Validation

A census of the rooms that change map-wide; tests on made-up rooms for the rule; quick_gate; a laptop trial with captures of Gabil
Felak (61, 62, 66, 68) and the grand hall (97327, 97368).

## Decisions and evidence

- Which rooms of Gabil Felak are what, by their own words (indemma-knowledge, readings/blue-mountains-halls-2026-11-15/
  levels-and-room-size-2026-11-24.md, section 4): the guilds are inside the mountains; 66 is open cavern between them; 70 is walled.
- Seen on main and on the layout branch alike; the bigger rooms of FEAT.285 only make the step larger.

## The rule as built (2026-11-29, fix/one-ceiling-691)

`RoomCeiling.join_open_rooms()`, called by `hall_of()`: a room joins a read hall (two rooms at least) when a room of the hall opens
onto it with no wall between (the side drawn open, `MapPresentation.boundary()` "none", as the ceiling's own sides are), in the same
frame and storey, its own entry says no height (no `ceiling_rise`, no `ceiling_unseen`), its walls are the same masonry
(`resolve()`), its floor the same terrain (`PlaceFloor.terrain_of()`), its ceiling the same kind (`ceiling_kind()`: rock, a vault,
boards, none under the open sky), and it is no place of its own (the map's mob flags: a shop, an inn, a guild,
`RoomCeiling.OWN_PLACE_FLAGS`). One step only: a joined room reaches no further. A joined room is under its hall's dark or takes its
hall's rise (`outline_of()`).

Census (`tools/ceiling_halls_census.gd`, map-wide, main d9da94468): the first form (any open exit, same masonry) joined 93 rooms,
among them Trader's Way's shops, Vubur's Inn and A Small Park; with the open side, the same floor and ceiling kind and no place of its
own, 46 rooms in 11 areas. The Blue Mountains: 66 Zaram Durinul under the cavern's dark, 97368 Dum Khazdul under the grand hall's
vault (rise 8), 44 Fortune's Delving under Trader's Way (rise 4). The guilds in the mountains, 70, 18059 and 69 keep their own
(dwarven walls beside the natural cavern; 69's own reading). Moria 25 (mostly roads and caves named as the hall they open onto:
Roin's Scar, Azaghal's Way, Hwain's Way), Southern Mirkwood's Murky Cave 3, the Trollshaws' Underground Ravine, the Misty Mountains'
burned caverns 3. Test: `tests/ceiling_halls_smoke.gd`.

## Handoff / resume

Updated: 2026-11-29 (Europe)
Commit: fix/one-ceiling-691 (the hand-over SHA)
Implemented: the rule (section above), its census tool and test.
Validation: ceiling_halls_smoke; quick_gate.
Next action: a trial bake with pictures of Gabil Felak (61, 62, 66, 68) and the grand hall (97327, 97368), with FIX.537's floor; then
  landing.
Paused: no (the user, 2026-11-29: "Lets do the mountains, ceilings ...").
Blockers / unverified: none

## Acceptance 2026-12-02: done

The user's words (tools/accept.py, 2026-12-02-0039.json):

> I believe you as i see no ceiling - it is very dark. But i do not see the blocky short ceiling from tbefore
