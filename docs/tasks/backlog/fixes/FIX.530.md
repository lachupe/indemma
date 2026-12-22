---
id: "FIX.530"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.530 — Towns stand open: a street side with no exit has no wall, an archway stands with no wall
## Goal and scope

The user, 2026-11-15 (MAPEDIT.774-832), on walls missing in towns: Tharbad's Inside the South Gate 11507 "Where is northern wall???",
Main Street 11535 "where is the exit east? I mean why is there no wall???", West Alley 11547 "wall east missing", The Old Tower Street
11545 "wall south missing", Chapman's Lane 11575 "also walls N and S missing"; and on archways: Zaram Durinul 66 "why is there an archway
without walls to the west", Gabil Felak 68, the Fish Farm 17240 "why is ther ean archway without a wall?". Cause: Fable E1+E2 (58cc1578f,
2026-11-12: nothing closes a side under the sky unless something states it; a building's wall needs a roofed room) reached into towns: a
street has the sky over it, so its sides with no exit were held `unstated` and nothing was laid. And an archway the props layer stands
on a way (not the words) left the way open floor, so no wall run was laid for it.

Owned paths: tools/found_gd/rooms/settlements.gd (own_side(), town_open(), open_place(), merge_side()), tools/found_gd/rooms/map_presentation.gd (local_boundary(), boundary()), tools/found_gd/edges/kit_face.gd, src/shared/rooms/edge_rules.gd (arch_named()),
src/shared/rooms/edge_ways.gd, src/shared/rooms/edge_table.gd, bake/side_open.py. Design: docs/current/room-rendering.md, "A town closes
its own sides".

## Acceptance

- A side with no way out of a town's room under the sky (CITY) is the town's wall: room-high as a building's, a waist-high one round an
  open place of the town (a balcony, a terrace, a garden, a rampart, a wall top). What the side or the room across states (a hand's or
  a reading's row, the town's stated edge, a park's hedge, a river's bank) wins over that default.
- It stays open only for a reason the edge table records on the closure (`open_by`): a waterfront's room (pier, dock, quay, vessel), a
  bridge's deck, a hand's none, the sea, a bank, a palisade's ring. EdgeTable.problems() stops the edge bake on a town side with neither
  a closure nor a reason (ratchet 0), and the side pass holds a side open (`unstated`) only where the table says why.
- A level way with an archway or portcullis of its own is an OPENING with its wall run (the bake's R2), never open floor (0 in the table).
- The open country keeps E1: a field, a road or a hill is closed by the land's course, not by a wall.

## Validation

tests/edge_kinds_smoke.gd (fast: a made street's sides, KitFace `built`, EdgeTable.town_side_open()); tests/test_edge_kinds.py (the two
rules on the shipped table, asked once the table carries `open_by`); tests/test_side_compose.py, tests/test_side_frames.py (unstated()
needs a stated reason). Preview (tools/preview_bake.sh --steps=edges,sides, on main 8335d21b5 + this branch): edge bake's problems()
passed; side pass T0-T9 failures 0, walkable sides with no exit 0, listing with no new reason (frame_left 0); test_edge_kinds and
test_side_listing green on the preview output. Captures (off screen): arch:~/mume/storage/city-walls-2026-11-15/after and after2
(11507, 11535, 11547, 11575, 1677: walls stand; 66: wall runs either side of the archway's gap).

Census, sides with no exit (closed + void edges, 31,760), on main's table before and the preview after:

| what is drawn on the side | before | after |
|---|---|---|
| pieces laid by the bake | 30,471 | 30,753 |
| nothing, a town's room under the sky, no reason (`unstated`): WRONG | 299 (290 town, 9 open tunnel) | 0 |
| nothing, with a stated reason (waterfront, bridge deck) | 0 | 18 |
| nothing, a city's own list with closure none (11517 E, 11524 N, ...): WRONG | 12 | 0 (8 a village's fence, 4 stone; the room's builders) |
| the room's own builders (a walled town's outer wall, gates) | ~130 | ~130 |
| nothing by design: a model's room 203, a bridge's parapet 107, a cave mouth's land 104, a twin on one line 126, a drop 66, the land closes it 63, a palisade ring 22 | ~690 | ~690 |
| nothing, the interface beside a town (see below) | 151 | 151 |
| archways on a way that was open floor | 211 (169 with no wall at all) | 0 in the table; 23 arch openings still with no laid wall (below) |

## Decisions and evidence

Decided by Fable, 2026-11-15 (the user may overturn it):

1. Exits decide passage everywhere (the user, 2026-11-13); WHAT closes a side with no exit is the place's own thing. Open country: the
   land's course (E1 stands there: no invented wall, hedge or rock by terrain). A built place closes its own sides: a town's room has the
   town's wall, a tunnel or cavern drawn under the sky its rock. E1's reach into towns is withdrawn.
2. The town's wall is room-high (KitFace `built`), as the walls the town draws beside it; E2 ("a building's wall needs a roofed room")
   stands for every other stone side. Round an open place it is a parapet (`low` 1.6), by the room's name
   (Settlements.OPEN_PLACE_NAMES, an explicit list). Reason: in Tharbad the new low field wall (0.6 high) read as no wall beside the
   town's own room-high walls; on a balcony or a rampart a room-high wall shuts the view.
3. Open by explicit exception only, recorded (`open_by`): waterfront rooms (their water sides are the waterfront's, quay_sides()) and
   bridge decks (the bridge's parapet). No inference.
4. The town's wall is a default: a stated row on the side, or what the room across states, wins (Shady Street 1677 east keeps the
   park's hedge).
5. An archway is an opening in a wall (the user, 2026-11-08: "Archway whenever named, wall ADDED if freestanding"): the props layer's
   archway makes the way_kind "arch" as the words' does, and the bake's R2 lays the wall run.

Left over, each its own class (not fixed here; numbers from the same census):

- Kit walls with a gap left for another room's way (bake/side_kits.py lay(), S4 B5): 97 closed sides with no exit show a gap of a wall
  or more. Inside a Small Stone Building 93651 east is one ("there is NO exit leading east"); so 11526:west|11534:east, 14419:east|14420:west.
- The interface beside a town (bake/side_city.py near_keys(), MARGIN 17): 151 sides with no exit get nothing because a town or a town
  miniature stands within a cell. Hills before a Gate 120584 south ("exit south must be blocked") is one: the ruins' miniature covers
  the cell south of it and draws no wall there.
- Low closures on wild land: A Slag Pit 101262 east (scree, 2.3 at most), Rocky Path 8291 north (scree 1.45), The King Hill 2162 east
  (rocks and mounds under 2): closed by the census (FIX.496) and they no longer vanish on zoom (FIX.505), but they read as passable.
- 23 arch openings with no laid wall: 10 on Moria's roads (through-ways held `open`), 7 the rooms keep, 3 on the interface, 1 a model's.
  The flank's stone is the plain town wall, not the place's kit (66: "Even non dwarven one").
- Tharbad's outer walls drawn by the room's own builders: "holes in the western walls" at Shadows' Street 11511 and the Mail Office 11566
  north and south are the city list's (not the bake's); not looked at here. Rest Room 11558 "door north is missing" and Warrior Training
  Yard 96845 north (a Portal's way in) are door and entrance matters (FIX.512, FIX.515).

## Handoff / resume

Updated: 2026-11-15 CET
Commit: see the branch fix/city-walls
Implemented: the rule above at its source (the edge bake's closure), the table's two rules, the side pass's stated reason.
Validation: preview bake edges+sides PASSED with captures; quick gate on the branch (see the stage note).
Next action: land with a bake (edges, sides); then the screenshot check on MAPEDIT.817, 820, 824, 826, 828, 800, 801, 806.
Blockers / unverified: the left-over classes above need tickets of their own.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Most town sides now walled (817-828, 800, 801 pass), but the Fish Farm 17240 still has pale archway slabs standing free inside the room (MAPEDIT.806).

Look at: 17240-close

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11517-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11517-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11517-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11517-close.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11524-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11524-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11524-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/11524-close.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/203-play-north.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/203-play-south.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/203-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.530/203-close.png

Capture rooms: 11507, 11535, 11547

## 2026-12-02 (Cities session): Rushey 3176 south, routed from Blue Mountains (FIX.663), and its class

Rushey's In Front of the River Inn 3176 (drawn 0.5 x 0.333 of a cell at (179, -88.5)) has the River Inn 18106 drawn INSIDE its rectangle on
its south line (0.109 x 0.146 at (179.25, -88.5)). The edge table has one edge on that line, 3176:south|18106:north (a Portal's way in), its
stretch the overlap of the two rectangles (side_pieces' geo, coarse_bodies.stretch_of()): the inn's kit walls cover 2.26-5.74 of the 8-unit
line and the rest of the line has NO edge at all, so no drawer ever lays it (the words: "Flanked by several Hobbit-houses, the River Inn lies
directly to the south").

The class: a room side covered only in part by the rooms across it, the rest carried by no edge. Census on the release world of 2026-12-02
(<storage>/release-keep/20261202-021924.1Ydw/land/edges.json.gz: per room side, the union of its two-face edges' overlaps against its own
line, sides with no one-face edge): 84 sides with a remainder over 1 unit; the largest 111407 W 48, 107779 E 32, 107786 W 32, 111407 E 32,
8536 W 24, 2463 E 20 (Hobbiton's patch), ...; 3176 S 4.

Design (not started; price about 3 h, an edge-bake change: one bake, a before/after census of what the 84 sides then draw): EdgeWays gives a
side's uncovered remainder a one-face closed edge of its own ("room:side|" with its stretch), so the side bake composes it as any closed side
(a town's side: side_houses' rule; the land: its course). Asked the Coordinator whether to take it under stabilization.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): main commit e0c7b085f: FIX.530: a town closes its own sides; an archway is an opening with it; BUT stage_note:
- the branch field was: fix/city-walls@85e4c99c4

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: sweep note: e0c7b085f town closes own sides; b009c88f28 class (84 partly covered sides) under FIX.793
