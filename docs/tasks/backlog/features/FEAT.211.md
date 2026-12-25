---
id: "FEAT.211"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.211 — 92 open ways between two open-land stone faces get no kit record from side_compose, so the client still draws them
## Goal and scope

FEAT.67 S3.3 C follow-up (sides; owner the P2.2 developer). After S3.3 C (package s33c-1108: doorways in kit walls on the land
move into the bake's entrances, kit_door / kit_mouth / gate_open, with the leaf in the DoorArch holder), 92 open ways between two
open-land stone faces get no kit record from bake/side_compose.py. So the client still draws them, and they keep the client's
`kit` drawer path that S3.3 C retires elsewhere. The bake should give each a kit entrance record, so one drawer (the bake) owns
the side.

Out of scope: the 130 of the 522 kit ways on small rooms, rooms up a tree or eased slopes stay with S3.4 / FIX.397
(local spaces, small rooms).

## Acceptance

- The 92 ways have a kit entrance record from side_compose after a bake. The census's client-drawn count falls by them, and
  none is drawn twice.
- A rule test in the side tests (tests/test_side_compose.py or test_side_kits.py) on a made-up pair of open-land stone faces
  with an open way: a kit entrance record.

## Validation

The side Python tests; the side census before/after (tools/kit_census.gd); the plain quick gate; the landing package's bake.

## Decisions and evidence

Filed 2026-11-08 by the openings (follow-up) session at the coordinator's request, from the S3.3 C landing's count. The
coordinator: "92 open ways between two open-land stone faces get no kit record from side_compose, so the client still draws them".

2026-11-09 (feat/211-open-stone, on main 23a130e8c): the 92 are room sides of 69 edges (23 of two faces, 46 of one: Portal ways in). None
is natural rock: the "stone" face is the wall KitFace gives a door on the open land (closure kind stone, family worked). The ticket's "no
record" was out of date: since S4c C2 (side_compose.open_framed(), decide() 'field') the bake frames all 69 with the land's course and the
way's gap, gate, doorway or portal entrance. The user's split (2026-11-09): a way into a cave, tunnel, mine or built stone gets the kit's
arch or gateway; open land on both sides keeps the land's frame; a way-in model or front keeps its front (D5 answer 6); secrets unframed (D4).
- Into built stone or a cave, 15 edges / 15 sides: side_kits.way_in() (decide() 'lay' instead of 'field' on the land) makes 12 the kit's.
  The kit's arch (dungeonkit/gate, cavekit/gate for 2125) with the wall either side and an entrance row: 1878:north|, 2125:north|,
  3168:west|, 107213:east|, 107213:north|, 108301:west|, 108546:west|, 108548:east|, 113719:west|, 114930:east|, 114930:west| (11). A plain
  gap between the wall's ends: 12917:west| (its words stand an archway prop in the gap, side_kits.doorless(), FEAT.144). A way-in model
  keeps its front (entrance type model, unchanged): 116935:north|, 117032:east|, 117141:north|.
- A door between two open rooms (farm, garden and paddock gates, thorn and outpost ways), 19 edges / 28 sides; open ways with no door,
  6 / 7; secrets, 29 / 42: the land's frame, unchanged.
Scratch side pass (storage/tmp/f211): failures 0, nothing unlisted; kit_door 82 -> 93, field_gate entrances 42 -> 35, T7 kit_client
unchanged (1747). Test: test_side_kits.WayIn; test_side_portals' land half (the way in as the field's course, S4c C1) removed as outdated.
Client check (scratch bin, a one-off drawer_of() over the 92 sides): before 85 bake + 7 city, after 89 bake + 3 city, none drawn by the client.
The four leaving `city` (1878:north, 108548:east, 114930:east/west) were the city margin's (`interface`, nothing drawn there); a kit way is never
the margin's (S4 B11), so the bake lays them. Census: client_drawn 1129 of 38967 and kit ways on the land 28 before and after. Smokes
side_one_drawer, side_draw, wall_kits, doors, architecture pass. Captures storage/p22-f211/{before,after}: arch-1878 + orbit-1878a/b
(the tower's front is the kit's wall and arch), gap-12917 (the kit walls with the gap, the low course gone), model-117141 (unchanged).
Seen: 1878 stands on a slope (floor 5.5, ground under the wall up to 10.4): the arch stands on the room's floor in a notch below the walls.

## Handoff / resume

Updated: 2026-11-09 (Europe/Berlin)
Commit: feat/211-open-stone (not landed; needs the landing's bake, the edge bake unchanged)
Implemented: side_kits.way_in(): a Portal's way in from the open land into built stone or a cave is the kit's arch or gap (12 edges)
Validation: side Python tests, quick gate; scratch side pass failures 0; five smokes with the scratch bin; census; captures
Next action: land with the bake
Blockers / unverified: none

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 709a0b5c0 (2026-11-09) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-09: 709a0b5c0 (old history, came over with the import aed458f614 of 2026-12-01). "Not landed; next: land with the bake" in the handoff is over. Open: an independent review and the named check (tests/test_side_portals.py).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
