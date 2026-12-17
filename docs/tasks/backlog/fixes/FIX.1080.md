---
id: "FIX.1080"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5c2978069940 2026-12-11"
asked_user: "2026-12-16 5c2978069940 44b6cf93e63ca767 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1080 — After death the character stands in the Halls of Mandos, a room the client does not recognise (not in data/map)
## Goal and scope

The user, 2026-12-11: "Another bug - after death the char is moved into hall of mandos. But this room is not recognised!"

MUME moves a dead good character to the Halls of Mandos (server id 10578781). MMapper seeds that room in
World-BaseMap.cpp beside the Halls of Awaiting (4489332), but data/map/rooms has no `room mume:10578781`, while
the Halls of Awaiting is there (018.txt, id 18052). The client therefore knows no room to stand in. Find where it
is lost: the player's map MMapper reads, the export into data/map, or a filter that drops rooms with no ways in
(like the death and start rooms), and what the client does with a room the map lacks.

Fact and owner: the map export's room set (`tools/facts.py who data/map/rooms`).

## Acceptance

- The Halls of Mandos is a room of the map with its own place (its readings), drawn like the Halls of Awaiting.
- Any other room the game can put a character in with no way in (the seeds MMapper names) is in the map too, by
  the same rule, not by a hand-made list.
- A room the map lacks shows as an unknown room with a clear notice, never a silent failure.

## Validation

A test over the export that every MMapper seed room is in data/map; the client's unknown-room path in a smoke;
quick_gate.

## Decisions and evidence

Filed from the user's report above.

Cause (2026-12-11): the room is in no map we had. data/map's base export (store maps/nazgum-faine-2026-11-25-541dc62a.xml)
and the store's other maps (adra, both Pandora) lack 4 of MMapper's 9 seed rooms: 10578781 Halls of Mandos, 5495709 Hall of
Orcs, 7854852 The Frozen North, 4831075 Cosy Room. MMapper's seeds only start its walk where the room exists; they create
nothing. MUME's own map (github.com/MUME/arda tag 42, which MMapper's build downloads to <build>/map/arda) holds all nine.
The client then said "MUME's room "Halls of Mandos" is not in the loaded map." and left the body a spirit where it died
(session_controller apply_remote_position): the "not recognised".

Fix: tools/map_import.py reads MMapper's seed list from its source (World-BaseMap.cpp) and refuses an import lacking a seed
room unless --reference names a map holding it; then it adds the seed room and the rooms its ways reach that the map lacks,
placed by the nearest shared room's offset (docs/current/map-seed.md, "MMapper's seed rooms"). Run once with the arda map:
22 rooms added to data/map/rooms/123.txt (Mandos at -5 -112 0, beside the Halls of Awaiting). Facts row map.room_set.
Notes: the hunt notes in the storage folder (hunt/mandos1080-notes.md).

## Handoff / resume

Updated: 2026-12-11 CET
Commit: this branch, fix/mandos-room
Implemented: seed-room rule in tools/map_import.py; data/map gains the 22 rooms; the unknown-room notice is in profiles_smoke
Validation: tests/test_map_seed.py SeedRooms (the checkout test red on main: 4 seeds missing; green here); quick_gate
Next action: the package bakes (data/map is a bake input); readings for the new rooms come with the next readings pass
Blockers / unverified: the new rooms have no readings or hand layout yet; how the bake draws a lone room (Mandos) unseen;
the arda map is not in the store (MMapper's build holds it), so a later re-import that needs it names it by --reference
