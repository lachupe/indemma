---
id: "FIX.665"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/batch-f@97cd5e8a5"
stage_note: "verified by shots 2026-12-02: 7488 west: the waymark stone stands upright on the hilltop, base on the ground; 104711: the barn stands clear of the crop field; 12861 passed 11-27 (laptop pict"
verified_before: "2026-12-02"
---

# FIX.665 — Doors under the land: the 12861 hut stood beyond its side in the camp's cell, the rivendell-2 side door at 7488 W on a cross slope
## Goal and scope

tests/entrances_smoke.gd finds two portal doors whose front's ground stands more than BURIED_LIMIT (1.5) over the model's base, on
main 47c6e380a's bake (s1126c) and fix/batch-h alike:

- `space:inside-a-small-stone-dwelling 12861 south (front)`: ground 6.98 over base 5.31 at (5072.0, 2872.6).
- `space:rivendell-2 7488 west (rule)`: ground 20.48 over base 18.89 at (6186.6, 1234.0).

Not caused by the s1126b or s1126c landings: the land (height_fine.bin) at both points and the bake's rows (mouth_seats.json
`buildings`/`laid` for 12861:south) are the same in the 11-25 night release, in s1126b's world (store-kept before-pull 17:11) and in
s1126c's. entrances_smoke is a map-tier test and had no run on record before 2026-11-26, so the start is older and unknown.

**12861 south: a real fault, the hut stands in the land up to its roof** (capture: the brown hut roof inside the camp's palisade, no
walls). The hand (MAPEDIT.944/947, tools/place_by_hand/hand_20261119_dunland_track.json) puts the hut inside the track's own cell against
its south side (at (317, -179.3125), 0.375 a side) and the camp's village icon in the cell south of it (317, -180). Three readers disagree:
- The layout stands the space inside 12861 (`footprint_by` "inside", front_fit (317, -179.28) 0.4375: the cell across is the camp's),
  but not by the hand: `LayoutPlacement.stated_fit()` reads `SpaceSchema.front_said()`, which needs the record entry's `front` key or a
  `front` portal; the hand's portal is keyed by the way (`mume:8914264 south`) and the record's entry has no `front`, so the hand's
  place and size are never read, and no `hand_front` (SpaceEntries.hand_front(), only where `footprint_by` is "hand") reaches the edge.
  The front portal also says `inside: false` while the record says inside.
- The bake (bake/building_fronts.py) gets no `hand_front`, so it stands the hut's row BEYOND the side line in the camp's cell, as a hut
  5.25 x 4.5, `laid: true`, cut_most 2.09 (to 12861's floor 5.31).
- The final land there is the camp footprint's flat 7.39 (height_fine rows 2888-2893 all 7.39, past the row's laid rows too): a stage
  after mouth_land's building_fronts.apply() restores the camp's plate over the row's laid cut, and the bake's own check passes it.
  The client (BuildingFront.stand()) stands the hut where the row says, at the floor 5.31: 2.08 under the land.

**7488 west: a rule side door on a cross slope**: no building row (`buildings` has none), a side-door model (2.6 wide) stood at the
side (`at_side`), seated at the lowest ground under it (18.89); the ground across its front runs 19.06..21.63 within 6 units, 20.48 at
its middle. The bake lays no level pad for a rule side door's model. Whether it is drawn sunk needs a closer look (capture
storage scratch, 7488-play.png, inconclusive at that scale).

## Acceptance

- One rule decides where a front stands: a hand's place on a front portal keyed by its way reaches the layout and the bake
  (front_said() reads it), and a front the layout stands inside its room is `inside` in the bake's row too; no stage after
  building_fronts.apply() rewrites a laid row's land (or the row's verify reads the final land, one rule for stage and verify).
- A rule side door's model stands on level land at its threshold (the bake lays it, as a building row's), or the test's read of it
  follows a stated rule.
- tests/entrances_smoke.gd: drop both entries from `BURIED_KNOWN_TICKETS` (report-only since 2026-11-26) and it stays green.

## Validation

`tests/run_all.sh --no-cache entrances_smoke` on the fix's bake; capture 12861 and 7488 (`tools/preview_bake.sh --then=capture:12861,7488`).

## Decisions and evidence

- 2026-11-26 (batch H worker): the two lines made report-only KNOWN in entrances_smoke (the user's rule 2026-11-25, as FIX.647-649).
- Probe numbers: 12861 hut model at z 2872.0..2875.9 (south of the side line z 2872), base 5.31; land 5.31 at z 2871, 6.35 at the
  line, 7.39 from z 2873 south. 7488: model at (6186.75, 21.65, 1232.0), box 2.6 x 5.0 x 1.8.

- 2026-11-26 (batch F worker, F3; decided by the worker, Fable unavailable): **12861**: the layout's entry (SpaceEntries.resolve_entry()
  `merged`) carried no `front` where the hand states none, so a hand Portal keyed by the main way (`mume:8914264 south`) was neither the
  front's (front_said() empty: no `hand_front`, `footprint_by` "inside" by the rule) nor anything but a side way. One rule now:
  SpaceEntries.merged_front() names the main way's key in `merged` where a hand Portal is keyed by the way the main way resolved to (either
  room spelling), so front_said() reads its place, size and look for the layout, the edge's `hand_front` and the bake, and said_ways() skips
  it; the front Portal's `inside` is the record's (place()). Twelve hand spaces key their front so (the camp, the bandit camp, the paddock,
  the barn, Moria's West-gate look "none", the Old Orc Caves' look "none"/stands "room", ...): their hand's places and looks now reach the
  layout as the hand meant. The bake's row: hut 6 x 6, `inside`, `level`, laid at 12861's floor 5.31 inside the track's cell. The "stage
  after building_fronts.apply() restores the camp plate" had its only instance in the beyond-the-line row: on the preview's final land all
  246 laid building rows are level (spread under 1 unit), 12861's laid points all 5.31. No stage/verify change made.
- **7488 W** was a misread, not a sunk model: the rivendell-2 waymark's own base piece was labelled "Foot", so the foot of rock seat() lays
  under the stone (2.77 deep, the land falls 1.5-2.5 under the room's floor 21.65 at the west line) was renamed by Godot and counted as
  the model (ModelFooting.bounds() skips pieces by node name "Foot"): the "base" 18.89 was the rock foot's bottom; the stone's base is
  21.60, over the land at its front (20.48). The same class as the dark tower's ground storey (cave:mume:5892487). Fix: a foot is told by
  its label (Placement.FOOT, Placement.is_foot(): the meta PortalIcon.add_piece() keeps), never the node name; the waymark's base is
  "Plinth"; tests/test_foot_by_label.py forbids `name == "Foot"` and hand-written "Foot" labels across src/, tests/, tools/. The stone
  still stands on its rock foot there (the footing rule for a piece inside a room whose floor stands over the land): left as it is.

## Handoff / resume

Updated: 2026-11-26 CET
Commit: fix/batch-f (F3, this ticket's commit)
Implemented: SpaceEntries.merged_front() and the front Portal's `inside`; Placement.FOOT/is_foot() for every foot reader; waymark base
"Plinth"; the forbid test; entrances_smoke's BURIED_KNOWN_TICKETS emptied.
Validation: preview land bake (preview-indemma-batchf, over F1+F2) then, with MUME_WORLD_FINE on it: entrances_smoke, rules_build_smoke,
placement_contract_smoke, catacomb_entrance_smoke, path_marker_drape_smoke, great_gates_smoke, buildings_smoke, portal_drawing_smoke,
space_shape_smoke, space_verbs_smoke, room_moves_smoke, geometry_ops_smoke, architecture_smoke green; cave_mouths_smoke red on
goblin-town and the-troll-caves ("no knob stands"), red on the shipped data/world too: both are gem-fronted (GemStand.fronts(),
FEAT.287) and the test has no gem exception, not this change. Python: test_foot_by_label, test_world_bake_found, test_house_walls_baked,
test_open_world_kits, test_folder_split OK. Pictures: storage/tmp/batchf/F3/ (12861 play/wide/eyes180/frontS: the hut on level land
inside the track's cell, its door at the ground; 7488 play/wide/zoom: the waymark stone on its rock foot, not under the land).
Next action: package; bake stages stale: edges and land (the layout change).
Blockers / unverified: the twelve hand spaces whose front Portal now reaches the layout were not each captured.

Capture rooms: 10341 104711 12861

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 12861: the hut now stands north of the camp's palisade, inside the track's cell, walls and lit door at the ground (play-south), so that half is fixed; but the second named fault, rivendell-2's side door at 7488 W on the cross slope, has no picture in the set (rooms 10341, 104711 only show a house and a barn standing on their land, at night, doors not visible); at 104711 a crop bed sits against/into the barn's south wall

Look at: room 7488, the west side: the side door / waymark stone on the cross slope, its front and foot against the land (not sunk); also 104711-close.png, the crop bed overlapping the barn's south wall

Pictures:
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/10341-play-north.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/10341-play-south.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/10341-overview.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/10341-close.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/104711-play-north.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/104711-play-south.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/104711-overview.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/104711-close.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/12861-play-north.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/12861-play-south.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/12861-overview.png
- <storage>/ticket-shots/2026-11-26-2345/FIX.665/12861-close.png

## Re-shot 2026-11-27 (coordinator)

The 2026-11-26-2345 fail of the 7488 half was only a missing picture (no capture of 7488 west); the 12861 half passed.
Capture rooms: 7488 12861

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 12861 is better: the hut now stands whole, walls and door above level land, north of the palisade, no longer sunk to its roof inside the camp. But the ticket's second fault, the rivendell-2 7488 west side door on a cross slope, was not captured at all (the rooms shot were 10341, 104711 and 12861), so it is unverified. In 12861-play-south the hut's lit door faces the camera (north, away from the camp), though the way out is 12861 south to the camp. Also in 104711 a crop bed runs into the barn's south wall, and the barn's walls look very short under its roof.

Look at: rivendell-2 room 7488, the west side door: is the model sunk on the cross slope (ground 19.06..21.63)? Room 12861: which wall the hut's door is on, south toward the camp's palisade or north toward the river. Room 104711: the barn's south wall and the crop bed overlapping it.

Pictures:
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/10341-play-north.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/10341-play-south.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/10341-overview.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/10341-close.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/104711-play-north.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/104711-play-south.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/104711-overview.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/104711-close.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/12861-play-north.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/12861-play-south.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/12861-overview.png
- <storage>/ticket-shots/2026-11-27-0424/FIX.665/12861-close.png

## Reopened 2026-11-29

12861 south is back on main and on the s1129j bake: `inside-a-small-stone-dwelling 12861 south (front) its front's ground 6.98 over
its base 5.31` (entrances_smoke). Reported, not failed (BURIED_KNOWN_TICKETS) until fixed; block B11.
