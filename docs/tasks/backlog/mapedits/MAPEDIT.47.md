---
id: "MAPEDIT.47"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.47"
owner: "unassigned"
closed: "2026-10-18"
---

# MAPEDIT.47 — Angmar citadel: roofs and the rock in the yard (Gates to the Citadel 102823)

## Request

Request: the user, 2026-10-16, standing at Gates to the Citadel (102823, Angmar) and looking over the citadel from
above: "I guess angmar needs some touch. It is a citadel, so need roofs. This rock in the middle is not clear, why is
it here?" Screenshot: /home/db/mume/storage/captures/angmar-citadel-102823-20261016.webp (the guard keep, the rooms
round its yard and the citadel drawn as an open maze of low walls with no roofs; a big pale mound of rock in the middle
of the yard ring with a dark square beside it; a lone dark glossy square roof in the citadel's east part).
Rooms / stable keys: Angmar's guard keep and citadel, MMapper 433..447, -126..-119 (74 rooms of area Angmar plus the
untagged rooms between). Inside a Towering Keep 102812 (mume:14857956) and 102813 (fp:bf75e690aeb0); The Burning Stakes
102807 (mume:11464854); Black Hall 102811, Dark Chamber 102810, Ghastly House 102798; Checkpoint 102824 (mume:7012933),
Passages 102825 (mume:5445886) and 102835 (mume:12072818); Fountain Court 103000 (mume:9055211); Descending Stairs 102851.
Expected result: the keep, its halls and the citadel roofed from outside (the lid off while the character is inside,
as every lid); streets, squares and courtyards whose words say open stay open; no unexplained rock.

## What the rock was

**A rule cave: the keep's own ground floor.** Inside a Towering Keep (102812, 102813; INDOORS, NO_SUNDEATH) says "an
entryway to a tall tunnel with a rounded roof" and "A narrow tunnel with rounded roof departs into the western wall":
"tunnel" is one of rule_settings' `under_rock_words`, so SkyRule put both rooms under rock, and a room under rock seen
from outside is drawn as rock with its opening (the caves look). The two cells of the keep's tower stood as a mound of
rock in the middle of the yard. Not baked land (no land-bake height was touched), not a reading, not a hand prop.
Its words are a built tower: "The round base of the keep's tower ... The staircase is constructed of solid stone
blocks". The same rock words ("carved into", "carved out of") sank three rooms of the citadel's floor (Checkpoint
102824, Passages 102825, 102835; their place readings already look roofed), and MapBuildings.sunk() then left the
whole 27-room floor without a lid.

The dark square beside the mound was, as far as the census tells, the one-room lid of The Burning Stakes (102807): the
plaza read roofed (CITY, NO_SUNDEATH) and, cut off from the rock keep, got a lid of its own. The dark glossy square in
the east is the lid of Descending Stairs (102851), a one-room miniature stack over the Dank Dungeon (stack:map:102851):
it was the only roofed piece of the citadel. It stays (now beside the citadel's roof; not inspected whether its height
matches).

## Edit and acceptance

Batch / shared handoff: alone; worktree /home/db/mume/mume3d-angmar, branch claude/angmar-citadel.
Edit / owned layer entries (data/overlays/readings.json, hand entries, `curated`, notes "hand, 2026-10-16 (MAPEDIT.47"):
- mume:14857956, fp:bf75e690aeb0 (the keep's two ground rooms) and mume:7012933, mume:5445886, mume:12072818 (the
  citadel's three rooms read under rock): `sky: roofed`, as other built rooms the rock words misread got (A Crude Camp,
  MAPEDIT.45). The laid-out frames and spaces of the census stay as they were. The three citadel rooms' place-reading
  look lines (data/world/readings/places_accept.json, roofed as well) say `over_hand` with the user's word, and
  tools/readings_places.py rewrote data/overlays/readings_places.json (their notes only).
- mume:11464854 (The Burning Stakes) and mume:9055211 (Fountain Court): `sky: open`, by their words ("in the middle of
  the plaza", "A large stone-laid courtyard ... the huge open space"). A reading's open look cannot override
  NO_SUNDEATH (SkyRule.look_sky()), hence the stated sky. NO_SUNDEATH is no roof here: Angmar's forests carry it too.
Code: tools/found_gd/rooms/map_buildings.gd off_streets(): in a town's streets (streets(), map-wide only the guard keep's Dark
Roads, 102796), the rooms that are no open way get lids of their own, joined among themselves; a room opening onto
two or more of the streets is a stretch of them and has none (the Gates to the Citadel, 102823). The Black Hall,
the Dark Chamber and the Ghastly House were lidless with the streets since 2026-10-15.
tools/roof_census.gd: rows gain `stable` (the overlay key) and the reasons for no lid say streets apart.
Not changed, by their words: the Dark Roads and the Black Square (roofed by rule, walled, open on top: the user's
2026-10-15 answer), the Gates (a road), the citadel's upper storey (the Black Throne, 103006..103022: "a perforation in
the dark stone of Carn Dum", "a natural fissure"; under rock and lidless as the rock halls are), Ascending Stairs
103003 (its reading: under rock, hewn; it stays a rock cell at the citadel's south-east corner, under the upper storey).
Headless census (tools/roof_census.gd, box 426,-130..448,-118, shipped layers), before -> after:
- keep stack (stack:map:102812): no lid, 102812/102813 under rock -> one lid over 7 rooms (102812, 102813, 102814,
  102815, 102844, 102846, 102847), 102812/102813 roofed;
- citadel floor (special:mume:12994237): no lid (sunk) -> one lid over 24 rooms (key 102824), and the two small
  groups the open Fountain Court cuts off, Passages 103001-103002 (key 103001) and the guard post 103005, a lid each;
- 102811, 102810, 102798: no lid -> a lid each; 102807: own lid -> open, none; 103000: under the (absent) lid -> open.
- unchanged: Guard House + Dark Pit (lid 102808), Descending Stairs (102851), the streets and the gates (none).
Undo: drop the seven readings.json entries named above and off_streets() with its call in key_of().
Dependencies / unresolved choices: none blocking. Possible follow-up: the Ornate Balcony (102847, "A semi-circular
stone platform protruding from the wall") is under the keep's lid by its INDOORS terrain.

## Result and handoff

Geometry acceptance: lids and skies as above, headless on the laid-out map with today's found.json; no room changed
frame, space or cell. Whether the found tool's spaces change with the seven stated skies shows at its refresh.
Focused checks / batch quick gate: tests/buildings_smoke.gd (synthetic: a hall off nine roads has its lid, a room
between two of them none; on the laid-out map: angmar_checks()); tools/quick_gate.sh --map=adra.xml buildings_smoke
room_sky_smoke: PASSED (5 of 5, python 10 modules), 2026-10-16.
Found refresh: needed (seven stated skies change the layers' skies; found.gd warns "layers changed"): by its
designated writer.
Visual acceptance: not inspected (no capture taken).
Branch / SHA / dirty paths: see Handoff.
Status / next action / blockers: needs-verification: the user's look from 102823.

## Handoff

Updated: 2026-10-16, claude/angmar-citadel. Look at: from Gates to the Citadel (102823) over the yard: no rock mound,
the keep's tower roofed, the Black Hall / Dark Chamber / Ghastly House roofed, the plaza of the stakes open, the
citadel's floor one roof with the Fountain Court open in it. Walk into the keep and the citadel: the lid comes off.

Closed 2026-10-18: the user looked in the game ("done"; Angmar as a whole goes to a separate rework record).
