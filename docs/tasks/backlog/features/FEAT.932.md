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
Commit: 4018c58cb1 on feat/932-worked-rooms-e-0101, joined with FEAT.939's branch in integration/hewn-chimney-0101 (neither landed)
Implemented, outside Moria: caves whose words tell of worked walls are drawn by the cave's rock (frames in `hewn_kept` keep their hewn stone for now); more underground places are cut out of living rock, worked or natural by their own words (list kept with the track); a tunnel that ends blind stops in the dark before the cave next door, and a one-way tunnel opens into the cave right across that it leads to unless that cave has another way on the same side
Validation: cave tests; the whole map's shell built in memory before and after, no holes or folds at the changed ends; no Godot, bake or picture yet
Next action: land with the next planned bake; repeat the count of old panels on the baked data; pictures of the changed places from both sides with the ceiling (list kept with the track)
Blockers / unverified: some rooms outside Moria each wait for a decision on their shape or their door (list kept with the track); Moria but the Chimney is stage 5; the user's look

## Note 2027-01-01

The user, 2027-01-01, on a picture of Durins Chimney (arch from the east, old map): "On the screenshot - this IS THE CITY KIT. Dont use this sides, use what dwarf kit uses for blue mountains, use cave system. Aligh with other sessions." The Chimney's seven rooms (37519 37520 37521 37522 37768 37770 37771) are pulled forward from stage 5 to go with FEAT.939.

## Note 2027-01-01

The Endless Stair (22 rooms, 38932 on) still has the old dwarven panels on every side; 38933 stands north of 37519 and 38935 north of 111034. Convert it as one job with the remaining Moria rooms. The Chimney halls' own walls cover them (made-up test, 2027-01-01).
