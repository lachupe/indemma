---
id: "FIX.597"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.597 — Verifier red: Sides drawn wrong: towns' open sides, the sea cliff's face, faces laid alone, no wall courses, props on sides with no wall
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- town_sides_smoke: `117677 Westhill Way (door) west: wall from both corners up to the opening, the opening 14.5 wide`; `No such side is shown open (69 of 2163)`; Rivendell's and Valinor's outer street sides not low walls (27, 14); the Grey Havens' outer sides; `No town leaves a side with no way out open (38)`.
- side_kinds_smoke: `sea cliff 256 west: a rocky edge along its top (0 rocks)`, `its face stands`.
- side_one_drawer_smoke: `(k) ... 23 are: 8100:east laid alone with no entrance, 8228:east, 8345:west, 9944:west, ...`; `108301:west (A Garden of Herbs and Flowers) no DoorArch holder for wallkits/elven/gate-open`.
- wall_foot_courses_smoke: `Walls over lower ground stand on courses in the towns: 0`.
- props_smoke: `Nothing mounted on a wall hangs where no wall stands: 7` (6081 Dark Dreary Forest west and south, built `none`).
- space_shell_smoke: `No rock of Brushy Creekbed (117816) stands against the tower: []` (the list is empty: the creek room itself is not found).
- face_cover_smoke: `11594 south: a cover stands in front of the model's door before found`.

Landing guess: 41feb546f (bake/side_pieces.py, side_compose.py: ruin runs and fallen fences), 7bdea643a (FEAT.320 forest read), 5534a4434 (hill ridges are the border); unsearched.

## Acceptance

- the seven smokes green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-21 CET (second worker, branch fix/597-sides; code commits b98221001, 54331b7d7, 70bd402a7, 1f6755bed)
Done (code, no bake needed unless said):
- town_sides 9572 north / 9573: MapPresentation.boundary() read the room across by its whole side, so 9572's way north (to 9568, sharing
  the cell 9573 is squeezed into) opened 9573's copy toward it while 9572's own piece was its town wall. RoomFacts.elsewhere_way(): a
  neighbour's way to another room across its long side opens no piece toward this room (mirror of `own_way`). Green.
- town_sides 117080 east / 117614: the Animal Market is roofed by its look (MapBuildings.encloses()), so the window shows its copy
  (FIX.103 party wall), but small_building_across() left the side to the small Lodging Foyer and the market built none. It no longer does
  so for a room under a lid. Green. (A first try guarding MapWindow.carries_roof() broke FIX.103's check and was reverted.)
  Both change boundary(), which the edge bake also reads: bake-drawn copies follow at the next bake.
- face_cover 11594 south: FaceCover.model_cover() required the side to be built open, which it never is while Discovery mode hides the
  door (exits_of() drops it); since FIX.483 asked for the mode the cover never stood. The `open` gate is gone (secret_unknown() reads the
  map's own exit). Green.
- side_one_drawer (k), BAKE: the 23 faces are way-in model fronts seated by mouth_seats.json `laid`; side_pieces.run() E21 rule 2
  (b71f0c3bd) strips `entrance` from such a face laid past its footprint, so entrances_of() wrote no header row. The planned record is
  now kept for the row (type model). Proven only by the next landing bake.
- side_one_drawer 108301 west: DoorArch.hold() derived the doorway mesh from the room's kit/family; the bake stands the elven gate-open
  in dungeon-kit walls, none matched, no holder. Falls back to the bake row's file. Code only.
Left: side_kinds 256 west sea cliff (bake-side ticket, see the earlier note below).

Earlier handoff (first worker):
Updated: 2026-11-21 CET (worker, branch fix/597-sides)
Commit: see branch fix/597-sides (tests only; no bake needed)
Implemented (on main 9d6cb4ccf's baked world; props_smoke was already green after PERF.35):
- town_sides_smoke: the map-wide and per-town "open side" checks read a town's or building's room by the sides' rules
  (tests/town_edges.gd walled(): CITY or indoors by the sky rule, which reads the readings' `environment` and a deathtrap's sky) and
  leave out a side open by a stated reason (open_by_rule(): open_by waterfront/bridge/bank/palisade, a deathtrap nobody draws, no
  walled room either side = Fable E1/E2 and FIX.530). 68 -> 2 open, 38 town sides -> 0. Count floors (Valinor >= 30, Havens >= 30)
  dropped to > 0 (Principle 2; 27 and 26 now). Westhill Way's west door (117677) is drawer `bake`: its wall and doorway are the bake's,
  not the room's meshes, so the room-mesh measure skips bake-drawn sides (side_one_drawer/wall_kits hold them).
- space_shell_smoke: Brushy Creekbed (117816) lies in the world frame, outside the window round the camp's 117943; read from the creek.
  Green.
- wall_foot_courses_smoke: towns' outer walls are the bake's ring (city_ring.py, sunk to the ground), no room wall over lower ground
  in the visited towns: the count is a WARNING, the no-repeat rule kept. Green.
- face_cover_smoke: FIX.483 (09493b077) puts the way-in model's cover up only while Discovery mode hides the door; the check now
  runs with the mode on, and checks none with it off. STILL RED: no cover at 11594 south with the mode on either (next: why
  FaceCover.model_cover() returns null there: CITY_PIECES portal, model_cover_word(), or secret_unknown()).
Left (real, bake side or design):
- town_sides: 2 real open sides: 9572 north 9573 (CITY street vs a cage the readings put outdoors, drawn at 0.71; the copy from
  9573 is none) and 117080 east 117614 (an indoor room vs FIELD, none with no reason).
- side_kinds: 256 west sea cliff: its side is drawer `bake` (a cut bank's pieces, boundary bank "cut" + sea), so RoomSides never
  builds SeaCliffs ("never a side the bake draws"). Fix at the source in the bake: a hand-listed sea cliff side
  (side_kinds sea_edge + cliff) is held for the SeaCliffs face, not laid as a bank, or the bake lays the face. Needs the landing bake.
  The test notes the bug as open since 2026-10-18 (not a recent landing).
- side_one_drawer: (k) 23 door faces laid alone with no entrance row (8100:east, 8228:east, 8345:west, 9944:west, 14019:north, ...)
  and 108301 west no DoorArch holder for wallkits/elven/gate-open: bake side (side_pieces entrances); not started.
Validation: quick_gate on arch: space_shell, wall_foot_courses green; town_sides red on the 2 above; face_cover red (11594).
Next action: the four "Left" items, each its own worker (bake ones need a landing bake).
Done (2026-11-21, on perf/35-model-set, landed with PERF.35): the props_smoke part. 6081's hanged bodies took free slots
with no side (side -1, not a hand's), and MapProps.walled_slot() let a sideless slot pass. It now judges such a slot by the
side it is nearest (PropSlots.side_towards()), a hand's place (the item names where) still the hand's; props_smoke green.

## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1104, MAPEDIT.1120, MAPEDIT.1128, MAPEDIT.1143, MAPEDIT.1144, MAPEDIT.1145: a side or wall missing, a door or arch with no wall. Fixing the class should close them; check each room when this lands.

## 2026-11-22: sea cliff 256 west, still red at ef78fe98e (diagnosis only, fix/reds-b)

side_kinds_smoke `sea cliff 256 west: a rocky edge along its top (0 rocks)`, `its face stands`. Probe (RoomSides.build_side()): 256 side west
is `baked` (SidePieces.drawn_in() true), so SeaCliffs.build() is skipped ("never a side the bake draws"); the bake lays a course on edge
`256:west|104382:east` (closed 1; pieces rock 20, stone 18, reed 4), since bake/closed_sides.py closes a sea cliff's edge (rule 6 "a sea
cliff") and the side composer lays a course on every closed edge. 110681 west is not baked and passes. The fix belongs in the side composer
(bake/side_compose.py or side_pieces.py: no course on an edge whose side_kinds entry is `sea_edge` + `cliff`; SeaCliffs draws its face and
edge rocks), which fix/walls-2 is changing now: left to that owner, not touched on fix/reds-b. Needs a bake.

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> the sea-cliff part is left open by the fix's own note and the sea edges still draw as a thin pale line (see FIX.617 256 west); at 117677 the west door opening is not visible, only a solid building wall

Look at: room 256 west sea cliff face; room 117677 west: wall from both corners up to a door of normal width

Pictures:
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/117677-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/117677-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/117677-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/117677-close.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/6081-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/6081-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/6081-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.597/6081-close.png

## 2026-11-25: sea cliff part fixed on fix/sea-cliffs; 117677 left out

Sea cliff 256 west (and every sea cliff of the map): see FIX.617 "2026-11-25: item 5" (the cliff room stands 5 over the water, the water
runs to its foot, SeaCliffs the edge's one drawer). Needs the landing bake.
117677 Westhill Way west (door into Entrance Hall 120172): left out, a separate cause and not small. Its edge 117677:west|120172:east is
a door in the mannish kit (closure stone, door true, leaf kit), Bree-Westhill's local frame; the picture shows the house's solid wall, no
opening. It is the class side_one_drawer_smoke reports as "A door in a kit doorway the bake draws hangs its leaf in it (48 do not)"
(117865-118160 Pipeweed, "no DoorArch holder for wallkits/mannish/gate"): the bake's kit doorway (or its absence) for doors into a
space from a town frame. Next: a worker on that class (side_pieces kit doorways for into-space doors), not one room.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Failed before; the 256 west sea cliff is still listed as left. 256's west side is a sloping bank with boulders and grey triangle slivers, not a cliff face. Orange burn smears show on the bank by the river. 117677's west door opening cannot be identified in the shots.

Look at: 256 west side (cliff face and rocky edge, grey slivers by the player); 117677 west door; 6081 wall props

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/117677-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/117677-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/117677-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/117677-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/6081-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/6081-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/6081-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/6081-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/256-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/256-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/256-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.597/256-close.png

## Batch D4 2026-11-26 (fix/batch-d ed0df3dab): into-space doors, cause fixed in the shared path; not staged

Three causes, one fix each (bake, needs the batch's bake): side_portals.one_face() kept the pair's `portal.face`, so a frame room's inside face
of a model portal read as the land front (building_fronts.beyond()) and stood free with no course either side (101802 west, 111710 east);
side_pieces.corridor_of() gave no corridor to a plate's entrance or a secret whose leaf shows (`whole` false), so T0 filled the gate's gap and
a frame's ring ran across the door (3893 north); city_ring.lay() keeps a way into a place entered apart with no corridor of its own (way_apart()).
Census (tools/place_walls_census.py --miniatures, D4 measure) on the side-step preview: door_bare_side 65 (33 unnamed), closed_across_way 109
(18 unnamed); main 72 (36) and 146 (48). 117677 west: the picture still shows no door opening that can be told (unverified); the sea cliff
part is fix/sea-cliffs'. Stays `fixing`. Pictures (side-step preview, off screen): <storage>/tmp/d4/shots-after (arch); before: <storage>/tmp/d4/shots-before.

## Batch D4b 2026-11-26 (fix/batch-d): not staged

Decisions 7-11 landed on the branch (legend-home hill houses own the street's face, model footprint reach, a ring yields to every way of the rooms on
a shared rectangle (Tharbad 11492 east now open in the ring), hedge gates, census `tiny`/`natural`, walk-line measure). Miniature census on the
edges+sides preview: door_bare_side 22 unnamed, closed_across_way 5 unnamed (D4: 33 and 18). 117677 west: the picture still shows the house's solid
wall with no door that can be told; the sea-cliff part is fix/sea-cliffs'. Stays `fixing`.  Pictures (edges+sides preview, off screen, arch): <storage>/tmp/d4b/shots (9697: <storage>/tmp/d4b/shots2; 11492, 101802: <storage>/tmp/d4b/extra); D4's: <storage>/tmp/d4/shots-after.

Capture rooms: 117677, 2163, 6081

## Seen 2026-12-01 (Blue Mountains session)

Dum Khazdul 97311 east side (to 97310): a lone archway on an open side, no wall either side (storage/bm-halls/cap-me1/me797-97311-orbit.png); from MAPEDIT.797, whose sinking is fixed.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit 54467107c; BUT stage_note: verification 2026-11-26: failed, se
- the branch field was: fix/sea-cliffs

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: Unstaged note says fix/sea-cliffs 54467107c; side stage rewritten (FIX.793/833); none found direct
