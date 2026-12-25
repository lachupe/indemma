---
id: "FEAT.114"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
legacy_id: "FEAT.114"
owner: "unassigned"
closed: "2026-12-25"
superseded_by: "FEAT.144"
---

# FEAT.114 — Outdoor doors: fill door_families from door_look(), drop RoomDoors.made_of's reach into the catalogue, leaves for open-to-roofed and open-to-underground doors
## Goal and scope

Left from docs/outdoor-doors.md "Files and landings" (source: LEGACY-the-outdoor-doors, TODO lines 6799-6815, still open in code as the
`TODO(outdoor doors)` at src/runtime/rooms/room_doors.gd:263):
- item 2: fill `view.door_families` from `door_look()` in room_sides.gd and map_room_view.gd (room_sides.gd:42 still appends ""), drop
  `RoomDoors.made_of()`'s reach into `view._catalogue`, and cache `door_look()` per edge on the layout;
- item 6: the leaves of the open-to-roofed and open-to-underground doors.
(Item 5, hand entries `door_looks` and a readings layer, is Y.6; the dwarven leaf rule is FEAT.97 / FEAT.108 / MAPEDIT.104.)

## Acceptance

- `view.door_families` is filled from `door_look()`; `RoomDoors.made_of()` no longer reads `view._catalogue`.
- Open-to-roofed and open-to-underground doors have a leaf.
- No change to how doors look today unless the user sees it.

## Validation

`doors_smoke`-class tests named in the code, then `tools/quick_gate.sh`; the look of the leaves is the user's.

## Decisions and evidence

Unverified in the bundle (docs/outdoor-doors.md): never seen in play or animated; the palisade never captured; the boulder's arc carries it about 2 into the room, where the character walks through it; a fence runs the whole side, corner to corner, and meets whatever stands at the corners.

Original words kept from the LEGACY bundle: "item 2: fill `view.door_families` from `door_look()` in room_sides.gd and map_room_view.gd, drop `RoomDoors.made_of()`'s reach into `view._catalogue`, and cache `door_look()` per edge on the layout; ... item 6: the leaves of the open-to-roofed and open-to-underground doors."

- 2026-10-28: the fixtures study's T1 (one door resolver, `door_look()` for every door, FEAT.144) and the exits
  study's package 2 (door look once, FEAT.141) are this ticket's work: one worker, one branch. Pandora door names were
  studied in `indemma-knowledge/proposals/door-names-2026-10-28/` (findings below). The user: "open
  doorway" on a DOOR flag gives "i guess a door" (Q2); an openly named hidden door, once found, is drawn by its exit's
  nature (D1).

- 2026-10-28, the door-names study (`mume3d-knowledge/proposals/door-names-2026-10-28/README.md`; rows in
  `names.tsv`, families in `families.md`):
  - MMapper has 1,714 door names (683 distinct), all on DOOR exits, and the client already reads them
    (`MapCatalogue` `door_name`, `MapPresentation.door_name()`, `RoomDoors.door_called()`, `door_family()` /
    `door_look()`). Doors look guessed because most have no name, not because names are dropped.
  - Only 2.4 % of the doors plain on both sides have a name (49 of 2,013); secret doors have one 66 % of the time.
  - Pandora adds only 16 new names (pit, door, rock, tangle, postern, stair, rubble, bushes, stonejar) and has 23
    disagreements, which go to review and are never applied. Proposed layer: `data/overlays/door_names_pandora.json`.
  - So ordinary doors' names must come from elsewhere: the game's door messages recorded during play, or the room
    text ("a heavy stone door") through an exit-words reading. That is what D8's exit-words reading (FEAT.141,
    package 0c) would be for.

## Handoff / resume

Updated: 2026-10-25
Commit: none
Implemented: nothing; record opened by the records wrap-up.
Validation: none
Next action: pick up when outdoor doors or the height owner is next worked.
Blockers / unverified: none
Proposed TODO / changelog text: none

## Refresh 2026-12-22

Item 2 is gone: neither `door_families` nor the TODO(outdoor doors) exists on main. Left: item 6, a leaf for doors from open land into roofed and underground rooms.

## Superseded 2026-12-25 by FEAT.144

same work as FEAT.144 T1; merged on the user's word of 2026-12-25
