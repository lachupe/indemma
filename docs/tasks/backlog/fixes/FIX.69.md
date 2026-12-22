---
id: "FIX.69"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.69"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1824-1915"
closed: "2026-12-17"
---

# FIX.69 The Gulf of Lhun's shore: rooms walled to the west and the land drawn where the sea is

## Current triage

Explicit shoreline exceptions and cliffs partly implemented; residual waves/shader seam and sea presentation remain.

Evidence: ["TODO.md:1824 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1824–1915

- **FIX.69 The Gulf of Lhun's shore: rooms walled to the west and the land drawn where the sea is** (F M · U H · I H · C M)
  *the user, screenshot 2026-10-04, the coast by the Grey Havens*: "We are at the gulf. So there is no west only because
  it gets too deep. No stones or similar ... the whole west edge should already be open sea. The same applies to the
  'land' texture to the west - it should be sea and our rooms should be the sealine." Two joined issues; fix both ways:
  - **The shore rooms' sea side.** A room on the shore whose missing exit faces the gulf (its words: deep sea, strong or
    crashing waves, the gulf, rough waters, breakers; 111 rooms map-wide carry such words, 30 in the Grey Havens, 59 with
    no area) gets an open edge onto water there: no hedge, fence, stone or rock, and the water drawn out from it. Needs a
    "sea edge" side kind in the wall decision (MapPresentation.local_boundary/boundary, which today give hedge for
    FIELD, rock or stone) chosen from the words and the neighbouring WATER/SHALLOW rooms, plus the readings where they
    say "the shore". Check the room words one by one along this coast.
  - **The land behind.** The world surface (the heightmap/land texture under and beyond the rooms) shows sand and land
    west of these rooms where the gulf should be. Either the surface's coastline does not line up with the rooms'
    world positions here, or the surface has no sea there. Measure headless where the surface's water line runs against
    the shore rooms' cells along the gulf, then either carve the sea into the surface where shore rooms say so, or move
    the surface's frame for this region; the rooms are the sea line. The land and the surface belong to "Map soil"
    (R.3); the sea-edge side kind to Map Editing; agree the split.
  **Measured (Map soil, 2026-10-04):** the surface's gulf (the ME-GIS coastline) stands 1-4 cells west of MUME's own
  gulf water rooms (104377-104391, x 61-62, y -67..-76) and 3-6 cells west of the shore rooms (1367, 108298, 256, 257,
  1153/1158/1159), leaving a strip of land, sand and river paint between the rooms and the sea. Cause: the bake's fit
  is poor along the Lhun (15.8 km median). Proposed: refit the bake with the gulf and shore rooms as constraints, then
  carve any gap left; it re-bakes the west, so it waits for the user's go. The sea edges (a) face west/south-west on
  those rooms. Open questions: go for the refit of the west?
  **(b) Done on branch soil-gulf (Map soil, 2026-10-04; the user's go "Re-bake, then carve gaps"), to land:** bake.json
  `coast` (20 sea and 13 shore rooms, each read one by one) is fitted to ME-DEM's coast as a local correction of the
  warp (CoastWarp, faded out by 45 cells, so nothing further moves). Coast line median 0.0, p90 1.0 km. Every listed sea
  room's cell now holds the sea; 6 were carved by the hand layer `coast.carve`. FROZEN_PATHS and elevation_smoke are
  refrozen. Answered (the user, 2026-10-04): A Watery Cave (1124), which with its cave's footprint now stands in the
  gulf 2-3 cells west of the beach, "should be instance, together with the room 1n of or so, where the city of harlond
  now sits. Invisible instance, off the map." Map Editing does the hand data (FIX.70, MAPEDIT.1); nothing for Map soil
  to place.
  **The instance sea (Map soil, branch soil-isea, 2026-10-04; accepted by the user through the Coordinator):** the
  surround of an instance (InstanceSurround) gets a third kind besides rock and ground, the sea. It lies beside open
  WATER/SHALLOW rooms under the open sky, beyond a waterfront's water sides (readings_place.json `waterfront`) and beyond
  sides read as `sea_edge` (readings_sides.json `side_kinds`, read once FIX.69(a) lands). It is a flat sheet at
  `InstanceSurround.sea_level(catalogue, space, storey, overlay = null)`, runs out over the skirt, and its shore follows
  the surround's wandering line. GroundField.surface() answers kind "open" there. For every shore instance. Unseen: how
  it looks.
  **One sea level (Map soil, branch soil-sealevel, 2026-10-04):** sea_level() and its word rules live in SeaLevel
  (tools/found_gd/ground/sea_level.gd, map layer; InstanceSurround forwards its old names), and FIX.73's decks in an instance
  (MapTerrain.waterfront_drop() with the overlay) lay their water at that level, never less than 0.6 under the deck, so
  deck water and surround sea meet. SeaLevel counts FIX.74's moored ships as fronts (Map Editing's rule, moved with it).
  The sea stops at a nested space's footprint as at a room: the Watery Cave's instance (FIX.70) has the sea beyond Near
  a Dock (104402) and none round its cave rooms (the Coordinator's decision).
  **Also beaches by other water (the user, 2026-10-04):** Small Beach (1770, Grey Havens) is a beach on the far shore of
  the Sparkling Pond (1716); its walls should give way to the same open shore edge as the coast.
  **(a) Built, landed 47206d2c (Map Analysis, 2026-10-04), with FIX.73:** `side_kinds` sea_edge
  (OverlaySchema) with `boundaries` none on 58 sides, from the readings' water beside a room, the room's words of the
  sea on a side, a room of the sea across (Tall Cliff 110681 over Roaring Surf), a waterfront's water side, and Small
  Beach 1770 south by the user's word; MapPresentation.boundary() keeps such a side open from either room. Map soil's
  InstanceSurround reads the same sides (soil-isea). Of Map soil's 13 hand-read shore rooms 10 have their sea side; 257
  (a bridge, its water a river), 110595 and 110563 (their water sides are ways into the gulf's rooms, open already) none.
  Open questions: (1) Rooms that only see the gulf from afar get no sea edge (Fields 377-382, "to the south you can see
  the Gulf of Lhun"; Worn Trail 248 has one, "not possible to reach"): right? (2) A cliff top over the sea (Bend in the
  Cliff Path 255, Path above the Cliffs 256, Tall Cliff 110681, High above the Gulf 110680) is now an open edge with no
  rock; its face down to the water waits for Y.10's cliff kind: fine until then?
  **The user, 2026-10-04:** (1) right, rooms that only see the sea from afar (Fields 377-382) stay without a sea edge;
  (2) "Yes, cliff face to the water". **Built on branch soil-crag (Map soil), unseen:** a sea edge whose room is a cliff
  top (its name says cliff, or a sentence names a cliff or sheer drop with the room above it) carries `cliff` true
  (7 sides: 255 N and W, 256 W, 110681 W, 110680 W, 110593 N, 7442 S); SeaCliffs builds a face
  of rock from the floor's edge down past the sea beside it (the water rooms across in the world, the frame's sea in an
  instance; at least 3 under the floor), ragged lip, jutting by fields, boulders at its foot, no shadow.
  **The user, 2026-10-04 (after the sea cliffs were built on soil-crag):** "Also, shore line like in 255 SHOULD have a
  wall to the west. there are rocks": a cliff top over the sea gets a rocky edge along its top (natural rocks, not a
  built wall) besides the face down to the water, not an open side (Map soil, soil-crag). **Built on soil-crag, unseen:** a rocky edge of natural boulders and broken rock along
  the cliff top (SeaCliffs.edge_rocks()), with gaps, on every sea_edge cliff side; the face below as before.
  **The user, 2026-10-04, later:** "Shoreline rule is a mistake and only exceptions should be treated differently":
  the sea edges inferred from words, readings' water rows and the sea across are dropped (108298, 1368, 1367 get their
  usual west side back). Only the hand list data/overlays/sea_sides_hand.json (rooms, sides, treatment open_sea or
  sea_cliff; extend it there) and the waterfronts' water sides (FIX.73, 38 sides, kept) are sea edges: open sea for
  104383-104392 and 110691, 110690, 110701, 110700, 110698, 110699, 110704, 110563 on their sides without an exit;
  sea_cliff for 255 N/W, 256 W, 110681 W, 110680 W, 110593 N, 7442 S (kept from the user's "cliff face to the water"
  and "255 SHOULD have a wall to the west. there are rocks"; drop them from the list if plain walls are wanted).
  Rooms off the list (e.g. 104378, 104402) keep their usual sides. **Built on soil-crag, unseen.**
  And: "the actual rooms with the sea like 104383, should have no rocks. If needed we can just list all rooms with this
  speacial treatment, the others just get walls as always": rooms of the sea are open water on their exitless sides;
  an explicit hand list of the special rooms (open sea / sea cliff) is fine; every other room keeps its usual walls.
  **Seen 2026-10-08 (branch havens, off screen), and the rim taken off.** The hand list is on main (all 18 rooms the
  user named, the six sea cliffs, 1770) and 108298, 1367 have their west hedge back (/home/aza/mume/captures-2026-10-08/havens/MAPEDIT5-108298-before.png,
  FIX69-1367-before.png). But the fault still showed: no rocks, yet every open_sea side of a room of the sea carried
  a straight rim of bank on the cell's line (MAPEDIT5-104386-before.png, MAPEDIT5-110690-before.png,
  MAPEDIT1-104383-before.png). Cause: MapPresentation.water_edges() counted only a room of water across a side, so
  the room drew its bank where the sea runs on with no room. Now, for a room of water, a sea_edge side with nobody
  across counts as water (the -after pictures: the rim is gone); tests/waterfront_smoke.gd. Left: FIX.112 (the room's
  water and the world's sea are two colours on that line).
  **Needs the next bake, exactly:** the gulf's rooms of the sea stand at their own baked land, not at one sea level:
  most at -0.60 (coast.carve), but The Gulf of Lhun 104383 (61,-75) -0.18, Amidst Rough Waters 104381 (62,-74) -0.03
  and 104382 (62,-75) +0.15, Gradually Deepening Waters 110684 (52,-86) -0.17, Shallow Gulf 110683 (52,-85) -0.21,
  Estuary 110685 (53,-87) and River Mouth 110714 (52,-87) -0.07, Roaring Surf 110694 (54,-84) -0.01, Above the Waving
  Fronds 110682 (53,-84) +0.03, Gulf of Lhun 110689 (52,-84) +0.05, and lower 104377-104380 (62,-70..-73) -0.66 to
  -0.75, Sheltered Bay 104401 (63,-73) -0.90. Between two of them the step is drawn as a thin face of soil, a straight
  brown line on the water (MAPEDIT6-110683-before.png, MAPEDIT5-110690-before.png). The bake's `coast.carve` should
  take every one of these cells to the sea's level, -0.60.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Branch: mume-da/night-waters
Commit: on this branch (records only)
State then: open, with the diagnosis. The sea edges (a), the hand list, the sea cliffs and the rim fix stand on main and
are covered by waterfront_smoke and side_kinds_smoke. Two things are left, neither a contained fix in code:
1. The rooms of the sea stand at their own baked land, not at one level (the "Needs the next bake" item). Measured
   tonight on the shipped layers (MapLayout.floor_of(), land_at()): the gulf's east rooms 104376-104389 and 104401
   range from -1.31 (104387) to +0.14 (104382), most at -0.60; the south-west rooms 110682-110704 from -0.91 (110692,
   110694) to -0.09 (110685 Estuary), most at -0.60. The world's own sea is not flat either: the land the surface
   draws west of the gulf's rooms lies at -0.20 to -0.03 (x 48-60 at y -75) and -0.59 to 0.00 at y -85. So "one
   water" needs the bake: coast.carve (tools/world_bake.py carve_coast(), data/world/bake.json `coast.carve`) brings
   only cells that are not sea yet down to the nearest sea texel's height; it should also level every room of the sea
   and the sea's own texels round the gulf to one sea level. Considered and not done: levelling the world's rooms of
   the sea in MapLayout.settle_surface() (the land follows the floors, LayoutLand.settled_heights()) would remove the
   faces between two rooms of the sea, but leave them standing 0.4-0.6 under the world's sea beside them, add a step
   at the Lhun's mouth (River Mouth 110714 -0.09 against the Estuary), and break havens_block_smoke's sea_checks (the
   Estuary 110685 and the gulf 104376 "stand at their own land", FIX.63). Recommendation: the bake's owner (Map soil)
   adds a `coast.level` pass (all `coast.sea` rooms and the sea-class texels within the coast's reach at one level,
   -0.60) at the next bake, then refreshes FROZEN_PATHS / elevation_smoke as the bake does.
2. The seam between a room's water and the world's sea along an open_sea side: FIX.112 (diagnosed there).
Rooms to look at, once 1 is baked: The Gulf of Lhun 104383/104387, Amidst Rough Waters 104381/104382, Shallow Gulf
110683, Above the Waving Fronds 110682 (the straight brown lines between rooms of the sea).

### 2026-10-15 sea-mapedits (batch sea-mapedits: MAPEDIT.2, 5, 6, 3; FIX.112, FIX.69, FIX.113)

State then: open. Branch: worktree-agent-ac3229b7ae080eb6c (worktree .claude/worktrees/agent-ac3229b7ae080eb6c); pictures off screen
(xvfb, the shipped layers, noon), Forward+ `-after.png` and, for the shader, Compatibility `-after-compat.png`, in
/home/aza/mume/captures-2026-10-15/sea/. No found.json refresh is needed (nothing of the layout or the layers changed).
(a) and the hand list hold (waterfront_smoke, now room by room for MAPEDIT.5's list); the seam between the rooms' water
and the world's sea is FIX.112's, done (one sea colour and mottle). Item 1 stays, and is now the only straight line on
the gulf's water, in two forms: (i) steps between rooms of the sea at their own baked land where one of them holds its
level (the hand stack's 110683 at -0.30 against 110684 -0.13 and 110698 -0.60: MAPEDIT6-110683-top-after.png);
(ii) along every open_sea side the room's water (-0.60) stands 0.3 over the world's sea as drawn (land less
LAND_UNDER, -0.90 there), closed by the soil skirt: a thin dark line seen from the sea (MAPEDIT5-104386-east-after.png).
Adviser (2026-10-15, consulted by this batch): two rooms of water already meet halfway (MapElevation.continuous());
the steps come from rooms that hold their level. Recommended: level the world's rooms of the sea (MapTerrain.sea_look()'s
rule, as far as the layout can read it) per connected group to their median baked land in MapLayout.settle_surface(),
before the bridge-trough block, behind one switch, with havens_block_smoke's 104376 check changed to "its group's
level"; not the minimum (-1.31). For (ii) the open sides would also need the water eased down to the world's drawn sea
(side_height() and corner_height() in map_elevation.gd keep water level at a side with nobody across) or the world's
sea drawn at the rooms' level: the bake owner's call. Not done in this batch (a layout rule changing the found inputs,
or a rebake: own scope; another worker holds the bake tonight).
Question for the user: River Lhun 104393 and 104394 (north of the listed 104390-104392) keep a rocky bank west against
the open water the world draws there (FIX112-104376-mouth-after.png): add them to the sea's hand list?

### 2026-10-15 sea-mapedits, round 2 (branch sea2: the user's answers 17 and 18)

Answered: The user, 2026-10-15 (answer 18): "yes, add River Lhun 104393 and 104394 to the sea list" (their west sides open sea, no rocky bank). Built (MAPEDIT.2's round-2 note). The levels (item 1) are unchanged.

## Verification 2026-11-15: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 255 and 256 still have a continuous row of big boulders along the west shore, a wall between room and sea; the record itself says the sea-level bake part is still open.

Look at: 255/256 side-west

Pictures:
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/255-play-west.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/255-side-west.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/255-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/255-close.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/256-play-west.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/256-side-west.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/256-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/256-close.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/110681-play-west.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/110681-side-west.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/110681-overview.png
- <storage>/ticket-shots/2026-11-15-0955/FIX.69/110681-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/waterfront-usual-sides gone (2026-12-01); back to the open pool.

## Closed (2026-12-17)

Already done on main; nothing left to fix in this record.
- The sea's level (the one open item, "Needs the next bake"): FIX.271 (done) puts every reach holding a room of the sea, and
  the water joined to it under that level, at the one sea level (bake/land/sea_rules.py sea_reaches(), called from
  bake/water/water_bake.py), raises the shore's land BANK_UNDER over it (sea_shore_floors()), and the bake's verify reports
  `sea_rooms_not_at_sea` (bake/verification/checks.py), so a room of the gulf off the sea's level fails the bake.
- The seam between a room's water and the world's sea: FIX.112 (done).
- The sea edges: only the hand list data/overlays/sea_sides_hand.json (the user's 2026-10-04 rule), on main.
- The 2026-11-15 verifier's red ("255 and 256 still have a continuous row of big boulders along the west shore") is the
  look the user asked for: "255 SHOULD have a wall to the west. there are rocks" and "Yes, cliff face to the water"
  (2026-10-04); 255 N/W, 256 W and 110681 W are `sea_cliff` in the hand list on purpose. If plain open sides are wanted
  there instead, that is a new map edit dropping them from sea_sides_hand.json.
