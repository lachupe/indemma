---
id: "FEAT.932"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Zero old hewn pieces drawn on either face, no gap, no lost door", "visual": "Pilot rooms and one view a place from both sides, ceilings included"}
worker_size: "large"
topic_plan: "self"
fast_check: "old hewn piece census test (stage 0), cave shell and side piece tests on made-up rooms"
deep_check: "every changed place built in memory before and after, then the count repeated on the baked data"
---

# FEAT.932 — No old hewn wall panels anywhere: worked and rough rooms take the cave surface, with vaulted ceilings
## Goal and scope

Request: the user, 2026-12-31: "Get rid of ALL the old hewn panels, including in worked stone rooms. Keep the surface, use the cave system. Keep going." and "Only question - why is the ceiling and the floor so straight? floot may be fine, but the ceiling?"
Outcome: no old hewn piece (wall, lining, half, mirrored, detail, corner; old hewn arches too) is drawn on either face of any side, worked-stone rooms and Moria included. Each room keeps its surface (smooth, rough-cut, decorated, natural); its shape comes from the cave shell. Ceilings are no longer dead flat where a vault or uneven rock fits the words. Floors may stay flat. Open-air pieces get the rock or ruin stone of their place and no ceiling.
Excluded: layout edits in Moria; another city's kit as a replacement; the coming bake.
Depends on: FEAT.920 (tool-cut relief), FEAT.931 (rough and tool-cut roofs), FEAT.912 (room 36, the pattern of a hewn hall), FEAT.889 (Moria's reading and halls).
Related: FIX.2246 (its rule that leaves worked walls alone is superseded by this ticket, after the coming bake), FIX.2491 (109790/109782), FEAT.897 (old kit list).
Constraints: ADR 0456, ADR 0589, ADR 0190, ADR 0504. An old wall goes only where the new rock stands. Doors, bearings, routes, raised floors, pillars and wall art stay. The main-thread limit of 4 ms is not raised.

Fact and owner: kit.stands_on, kit.panel_fit (bake/side_pieces/side_kits.py), side.rock_side (bake/side_pieces/rock_sides.py:settle), cave.opening_crown (bake/cave_shell/field.py:crowns).

## Acceptance

- Zero drawn old hewn pieces, counted by a census test that may only fall. Panels and arches on separate lines, Moria apart.
- The count is repeated on the baked data after each merge and bake, not only predicted.
- No gap, no new open edge, no lost door, exit, route or stair; floor heights equal.
- Each room shows the surface its words give; smooth and decorated rooms keep their size and get a worked vault unless the words call the ceiling flat.
- The user has looked at the pilot rooms, and at a side-by-side in Moria, before each rollout.

## Validation

Census test of old hewn pieces (stage 0); cave shell and side piece tests on made-up rooms; every changed place built in memory before and after with the cave census; the count again on the baked data; pictures from both sides, ceilings included; performance tour through Moria.

## Decisions and evidence

Plan and tables: storage/topics/hewn-out-1230/NO-HEWN-PLAN.md, NO-HEWN-CENSUS.tsv, SPLIT-SIDES.tsv.
Predicted state after the coming bake, from the release 7905a77fa8 with FIX.2246 applied: outside Moria 294 panels on 63 sides in 26 rooms; Moria 11,600 panels on 2,271 sides in 1,002 rooms, and 372 old arches.
Why ceilings are flat: kit ceilings start on walls of one height and a cut ceiling may rise only 0.45 m (src/runtime/rooms/room_ceiling.gd). The shell's finished roof rises only about 0.13 m (bake/cave_shell/mesh.py roof_field, finish factors in field.py), so a worked vault must be built.

Stages, one branch each, riding with planned bakes: 0 count and test; 1 building blocks (room size and corners, dressed surface, worked vault, dressed arch with a leaf, art places, told floors); 2 pilot 97403, 10365, 17523, 99010; 3 Blue Mountains 10, 14, 15, 97369, 97404, 0, 35; 4 the other places; 5 Moria by district; 6 the hewn kits leave the release.

Not cured by this ticket: 16 built walls whose sloping side is stretched in one slot and lifted in the next (18058's strip on 97309 south is one). tiers() in bake/side_pieces/side_kits.py needs its own small fix.

## Handoff / resume

Updated: 2027-01-01
Commit: 52d7eefdad on feat/932-worked-rooms-c-0101 (not landed; it builds on feat/932-worked-rooms-0101 @ 5fdb3a553e)
Implemented, outside Moria: caves whose words tell of worked walls are drawn by the cave's rock (frames in `hewn_kept` keep their hewn stone, Moria for now); 17523 is a worked room; 99010, 123175, 123177, 123178, 123180 and 123186 are natural caves; the frames of 10365 and 103989 join the cave system; a tunnel that leads elsewhere ends in the dark before the cave next door
Validation: cave tests green; on the whole map, built in memory, 12 tunnel ends with another cave right across are all closed, no holes or folds; no Godot, bake or picture yet
Next action: review of the last commit, then land with the next planned bake; repeat the count of old panels on the baked data; pictures of 17523, 99010, 123180, 123186, 10365, 103988 and 116613 toward 96473, from both sides with the ceiling
Blockers / unverified: open rooms outside Moria: 102852, 109782, 113256, 113266, 113268, 110128, 5427, 21961 (each needs a decision on its shape or its door); all of Moria but the Chimney is stage 5; the user's look

## Note 2027-01-01

The user, 2027-01-01, on a picture of Durins Chimney (arch from the east, old map): "On the screenshot - this IS THE CITY KIT. Dont use this sides, use what dwarf kit uses for blue mountains, use cave system. Aligh with other sessions." The Chimney's seven rooms (37519 37520 37521 37522 37768 37770 37771) are pulled forward from stage 5 to go with FEAT.939.

## Note 2027-01-01

The Endless Stair (22 rooms, 38932 on) still has the old dwarven panels on every side; 38933 stands north of 37519 and 38935 north of 111034. Convert it as one job with the remaining Moria rooms. The Chimney halls' own walls cover them (made-up test, 2027-01-01).
