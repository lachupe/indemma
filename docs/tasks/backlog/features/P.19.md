---
id: "P.19"
kind: "feature"
status: "superseded"
priority: "P1"
area: "performance"
legacy_id: "P.19"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5228-5239"
closed: "2026-10-29"
---

# P.19 The fill's stalls: the kits' files read on the main thread

## Current triage

2026-10-23: the four quick fixes are done, and so is the warmer follow-up ("Done 2026-10-23, the warmer's scan", branch
perf/warmer-scan): KitWarmer now costs the main thread far less than the loads it saves. What remains, ranked: every
shared side built twice (update_owners), the land border, the props' room_items(). Cold disk and real renderers are
still unverified.

Evidence: ["docs/tasks/backlog/features/P.19.md: Done 2026-10-23", "docs/tasks/backlog/features/P.19.md: Evidence 2026-10-23", "TODO.md:5228 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5228–5239

- **P.19 The fill's stalls: the kits' files read on the main thread** (F H · U H · I H · C M) *the user, 2026-10-11:
  "Forest rendering is slow, even old one"; branch fill-stalls*. A long frame of 818 ms, "fill 710 ms", 508 ms blocked
  on folio_wait_bit_common: NatureKit.mesh() load()ed each piece's scene the first time a room asked (273 loads on a
  walk by Mirkwood's edge and the Old Forest; a Meshy prop 20-130 ms each). Done: the fill split in the long-frame line
Done 2026-10-11 (branch fill-stalls): the fill split in the long-frame line, KitWarmer (src/runtime/world/kit_warmer.gd) reading the kits' files with load_threaded_request, the soil skirt deferred in slices (RoomPlans.defer_skirt()); switches MUME3D_KIT_WARM=0/1 (off under the headless display), MUME3D_SKIRT_DEFER=0; history in docs/history/todo-done-2026-10.md
  **Next:** the room's sides (room.sides 30-70 ms a wood's room: RoomBands.build_band()'s setup, band_joins() and
  MapPresentation.boundary() read again and again; BuildClock --clock in tools/long_frames_probe.gd shows it) and the
  rest of the build off the main thread or memoised; the props' MultiMesh/transforms on a worker.
  Open questions: none. Unverified: the cold-disk case itself (the probe ran with the files in the page cache; the
  loads it removed are the ones that waited on the disk); the warmer under the real renderers (Forward+, Compatibility)
  and its memory (+150-240 MB static on the walk, the `any` models held 20 s); not seen in the user's window.

## Evidence 2026-10-23: what building rooms costs the main thread (Bree and Fornost walk)

Run on the Arch desktop, headless (CPU only), branch `perf/room-build-costs` (origin/main 9284c0f82 plus 9f89130a1, the
probe's places found by a room): `tools/long_frames_probe.gd --places=bree,fornost --live --phases`, with and without
`--clock`, `MUME3D_KIT_WARM=0` and `=1`, `MUME3D_ROOM_BUDGET_GB=0.5`. The extra laps and logs (finer laps inside the
walls, borders and dressing, MapPresentation.boundary() in the side facts, a KITLOAD/KITMESH line for each main-thread
load, the sampled callers and the FrameBudget owner of each data accessor) were a temporary patch. It is not committed;
it is kept with the raw logs in the arch `storage/tmp/roomcost/` (instrumentation.diff, warm0/warm1/noclock/callers/deep/scopes.log).
The desktop was shared with other sessions' captures (load 4-9), so the times vary by about ±15% between runs. The
probe walks about 500 rooms built in 1952 frames. No frame went over 250 ms on this machine (worst 98 ms without the
clock), so the laptop's 250-500 ms hitches are these same costs at the laptop's speed, plus the disk and the renderer.

Walk totals without the clock (FrameBudget's own time of each owner, walk frames only): room.build (its own part, the
facts and side facts) 2624 ms, room.sides 2498, room.props 579, kit.load 545, room.dressing 393, room.ground 349,
fill.plans 125, room.tail 87, kit.mesh 12. RoomPhases over all 1048 rooms (the load included): facts 3763 ms, sides 3513,
props 3505, ground 1765, side_facts 982, markers 240. The clock inflates its laps by 20-40% and counts the load too, so
the lap times below are shares, not walk times.

Ranked main-thread costs, with the change each would need:

1. **Town walls reaching to the ground**: `RoomGroundFrame.reach_to_ground()` (src/runtime/rooms/room_ground_frame.gd:220), from
   `MapRoomView.build_cave_boundary()` (src/runtime/rooms/map_room_view.gd:1152/1159). It takes 916 of the 1543 ms of
   `side.kit_walls` (4662 calls), plus `lowest_ground()` 281 ms. Each wall piece samples the ground 9 times through
   `foot_at()` (:171), and each sample asks `MapElevation.on_grid()` (:176) again: 105k `layout.frame_of` calls from
   that line alone. The two pieces of a segment stand back to back on the same footprint and sample the same points.
   Change: memo `on_grid` (and `has_land()`) once per room in `soil_context()`, and sample the ground once per segment
   for both pieces. Both are trivially safe and roughly halve the lap. Then: item 2.
2. **Every shared side is built twice**: each room builds all four of its sides, walls, borders, bands and faces. The
   window then shows one copy (`MapWindow.update_owners()`, src/runtime/world/map_window.gd:2422). About half of room.sides
   (2.5 s) is built only to be hidden. A memo does not remove it, because both copies are their room's own nodes.
   Change: build a shared side only in the room that shows it, and build the other copy when that room's ownership
   flips. This is a design change to the window's ownership, not a quick fix.
3. **The land border**: `RoomBorders.build_land_border()` (src/runtime/rooms/room_borders.gd:310) is 943 of the 1127 ms of
   `side.natural`, 957 sides at about 1 ms each. The surfaced rooms' accents are placed through
   `Placement.under_ground()`, `side_cover()` and `border_place()` for each side. The second copy of item 2 is part of
   this. Change: item 2, then the same ground memo as item 1. The accents could be planned on a worker as the bands are
   (RoomPlans.defer_band()).
4. **The facts before the ground**, the `facts` phase, 3.6 ms a room without the clock, inside room.build. The
   sampled callers name two sources:
   - SkyRule (tools/found_gd/rooms/sky_rule.gd, reached by `RoomSky.look_sky_of()`, map_room_view.gd:216, and again for each room
     beside at :703). `sundeath()`/`sunlit()` and `flanked_by_rock()` → `beside()` are asked again and again for the
     same rooms: about 260k `catalogue.field` and about 94k `layout.beside` sampled calls on the walk. Change: a
     per-room memo of `sunlit` and `flanked_by_rock` on the sky rule's map (it keeps rock pockets already), cleared
     with the layout's versions as RoomDataCache is.
   - `MapOverlay.resolve()` (src/shared/map/map_overlay.gd:453): 120k calls. Its memo is found only after it has worked out
     the key, `PlaceFloor.terrain_of()`, `region_of()` and `derived_variant()`, at each call: 121k + 119k
     `catalogue.field` calls from those two lines. Change: memo the key's parts by room, forgotten with
     `forget_resolved()` and the layout's versions, so that FIX.126's rule (the memo knows its patches) stands.
   - `GroundEdges.cell_grounds()` (tools/found_gd/ground/ground_edges.gd:581): 0.65 ms a room, once a room. That is no repeated
     work within a room; it is a worker candidate.
5. **MapPresentation.boundary() with arguments**: `RoomDataCache` serves only the default arguments
   (tools/found_gd/rooms/map_presentation.gd:292). The calls with a piece's rooms (`RoomSides.build_segments()`,
   src/runtime/rooms/room_sides.gd:65/71), `RoomWays.wall_depths()` and `RoomBands.band_closed()` (room_bands.gd:443, `[]`) go
   to the body: 2224 calls at 0.43 ms. The memoised calls (`mv.boundary`, 3424 sides) cost 0.15 ms each: the cache's
   deep copy. Change: key the memo by (id, side, across, own_way), and hand out a shallow copy, since callers set only
   "opening". The band part P.19 named is small here: `band.setup.joins` 19 ms over 26 bands.
6. **kit.load (KitWarmer's blind spots)**: with the warmer off, 411 main-thread loads, 270 of them during the load
   (2.1 s) and 141 on the walk (1.7 s; FrameBudget's walk kit.load 545 ms). The dearest: Forest_Grass_Tall_Clump 102 ms,
   Gallows_Platform 61 ms (45 ms of that frame blocked on the disk), Single_Pillar_Mossy_Column 39 ms, and Meshy props
   at 20-35 ms each. With `MUME3D_KIT_WARM=1` the walk's kit.load falls to 134 ms. But the warmer's own main-thread
   time, `fill.warm`, is 1004 ms (`scan_ms` 1304 over 1441 rooms: `overlay.room_items()` and `gather()`), more than it
   saves with the files in the page cache. These still read the disk on the main thread with the warmer on, more than
   2 ms each:
   - kit trees of 2026-10-21 (imported pieces, chosen by the dressing's trial, never props):
     `meshy-evolution-of-a-tree-2k/` Tree_Oak_Great_Mossy_2k 19 ms, Tree_Old_Leaning_Heavy_2k 19, Tree_Gnarled_Tall_Bare_2k
     18, Tree_Sapling_Small_2k 17, Tree_Dead_Branching_2k 17, Tree_Gnarled_Sparse_2k 17, Tree_Twisted_Sapling_2k 16;
   - way models (`NatureKit.way_pieces()`, RoomWaysBuilder): `meshy-ways/Way_Scree_Slope.glb` 25 ms,
     `meshy-stairs/Stair_Spiral_Stone.glb` 9 ms;
   - an instance's entrance (layout_hand): `meshy-entrances/Ruined_Catacomb_Entrance.glb` 28 ms;
   - border accents (RoomBorders, room_borders.gd:567): `meshy-stone-towers-garden/Towers_Rock_Pile_Cairn.glb` 18 ms;
   - CaveKit's wall kits (`CaveKit.loaded()`, src/runtime/rooms/cave_kit.gd:103, never warmed): `wallkits/dwarven/` pillar,
     pillar-foot, pillar-head, pillar-shaft 14 ms each, `wallkits/hewn/` wall-half 12 ms, wall 11 ms; with the warmer
     off, 41 cave-kit loads, 335 ms;
   - TownKit (`TownKit.mesh()`, src/runtime/rooms/town_kit.gd:145, never warmed): 10 loads, 46 ms (Cozy_Cottage, Timbered_House 19 ms).
   Change: `KitWarmer.room_files()` (src/runtime/world/kit_warmer.gd:180) should also gather the room's kit-tree trial pool,
   its way pieces, its entrance model, its border accents, and the CaveKit/TownKit files of its side kits and masonry.
   `warm_kit()` (:86) should warm the trial trees as it warms PIECES. The scan itself should get cheaper (memo the
   prop kinds' piece sets instead of `gather()` over each spec), or its SCAN_USEC cap should be kept: 1441 rooms scanned
   for about 500 built.
7. **room.props** (579 ms own; the props phase 3.3 ms a room with its loads): `overlay.room_items()` 0.24 ms a call,
   3877 calls. It is asked again by `room_props()` in build_map_room(), by `RoomFacts.stands_aloft()`,
   `SoilSkirt.bridge()`, `PropSlots.spaced_spots()` and MapProps.build(), and by KitWarmer's scan. Change: a per-room
   memo (it is already the second-dearest repeated read).
8. **room.dressing** (393 ms on the walk; FeatureDressing is not its cost): `dress.draws` (the terrain's scatter) about
   half, `lay_groups` the other half (`settle_on_ground` 196 ms of the clocked 402, materials and add_child 120, the kit
   pieces' first meshes 64). FeatureDressing (land features, on since 2026-10-21) is `features_dress` 30 ms +
   `features_lay` 15 ms over 824 dressed rooms, small. `toned_mesh()`/`canopy_mesh()` are memoised already. Change: none
   needed for the main thread now; the draws and the settle are a worker candidate (pure functions of the room's relief).
9. **kit.mesh**: 12 ms headless. A piece is meshed once (`NatureKit.mesh()`, src/runtime/rooms/nature_kit.gd:1141; `_cache`),
   and the per-room meshes (`toned_mesh`, `canopy_mesh`, the wall courses through `MaterialLibrary.shapes().built()`)
   are memoised. KITMESH: 360 pieces made, 76 ms of making beside their loads. Nothing is re-meshed per room in this
   walk. The laptop's 3.7 s is the first-use making under a real renderer: `instantiate()`, `merged_mesh()` (:1363),
   `centred()`/`as_rock()`, and the upload. Change: merge the pieces at import into saved meshes (`.res`) so the main
   thread only loads them, or merge them on the loader thread beside KitWarmer's read. Unverified: needs a run under the
   real renderers.

Outside room building, the same accessors are dear on the walk under other owners. FarWays (`ExitLines.jump()` →
`RectIndex.adjacent()` → `layout.beside`, `ExitLines.inside_place()`): 347k `frame_of`, 177k `cell_of`, 61k `beside`.
ReachPreload.plan_ahead / `key_storey`: 238k `frame_of`. `window` (SkyRule again, `update_owners`): 397k
`catalogue.field`. `GroundTextures.update_detail` → `GroundHeight.land_draws`. `MapLayout.beside()`
(src/shared/map/map_layout.gd:522) itself costs about 9 µs a call through `rect_of()`/`storey_of()`. A per-(id, side) memo
on the layout's versions would serve every caller at once; it is the cheapest broad change. Not measured: woods (the
Old Forest walk, where bands dominate), the cold disk, Forward+/Compatibility, and the laptop itself.

## Evidence 2026-10-23, Grey Mountains (the same probe, the same branch, the user's request)

The same patch and setup as above, with routes in place of the places: `--route=7726>7645>7929,7649>8737>109279`, from
the Ettenmoors' side of the Grey Mountains (7726) over the road (7645) into the caverns (7929, 45 steps), and from the
foothills (7649) to the river valley and the Stone Giants' Refuge tunnels (109279), each walked out and back. The
region is 628 rooms within reach: mountains 202, hills 128, fields 71, forest 57, caverns 52, water 51, tunnels 43.
The desktop was quiet (load about 2). The walk built only 131 rooms in 2584 frames; the window woke the rest.
Raw logs: arch `storage/tmp/roomcost/grey/` (noclock, deep, warm1, scopes).

Walk totals without the clock (ms): room.build's own part 831 (6.3 ms a room built, against about 5 in the towns),
room.sides 539 (4.1 a room), kit.load 360, room.ground 123, room.dressing 104, room.props 41, kit.mesh 5; worst frame
103 ms (kit.load 70 of it), none over 250. RoomPhases over 417 rooms (the load included): facts 1585 ms (3.8 a room),
sides 1103 (2.6), props 889, ground 688, side_facts 360.

What changes against Bree and Fornost:

- **The land border leads the sides**: `natural.land_border` 474 of the 587 ms of `side.natural` (781 sides, 0.6 ms
  each; build_land_border(), room_borders.gd:310). The town walls are 175 ms (`reach_to_ground` 81). Items 2 and 3 above
  (each shared side built twice, the border's ground reads) are the mountains' sides cost.
- **Bands**: 28 bands, 79 ms, 2.8 ms each (`band.setup` 51, `band.setup.joins` 19). Dear per band, but few here.
  `band_closed()`'s unmemoised boundary() calls appear (about 100 sampled).
- **The facts** (room.build's own part) are the largest owner: the same SkyRule `sundeath`/`sunlit` and
  `MapOverlay.resolve()` key work as in the towns (about 90k and 89k sampled `catalogue.field`). Item 4's change holds.
- **FeatureDressing** is dearer here than in the towns: `dress.features_dress` 95 ms over 375 dressed rooms (0.25 ms a
  room), `features_lay` 12. That is still under a fifth of the dressing.
- **KitWarmer**: with it on, the walk's kit.load falls from 333 to 111 ms, but `fill.warm` is 573 ms (scan 425 ms
  over 819 rooms for 131 built). These still read the disk on the main thread with it on, besides the kit trees,
  Way_Scree_Slope and Towers_Rock_Pile_Cairn listed above:
  - **FeatureDressing's crags** (feature_dressing.gd:329): `meshy-stone-towers-garden/` Towers_Rock_Spire_Tall_Single 24 ms
    and Towers_Rock_Spire_Slender 17 ms. Towers_Rock_Spire_Narrow 31 ms with the warmer off;
  - **the orcish wall kit** (CaveKit): `wallkits/orcish/` wall-eye 15, gate 13, wall-shored 12, door-leaf 12, wall 10,
    wall-half 10 ms; `wallkits/hewn/` wall 10, wall-half 9 ms;
  - `meshy-stairs/Stair_Flight_Weathered.glb` 7 ms and `meshy-rustic/Rustic_Cairn.glb` 6 ms.
  So item 6's change also needs FeatureDressing's pieces (`FeatureDressing.entries_for()` of the room) in
  `KitWarmer.room_files()`.
- Outside room building, the mountains' main thread also goes to `reach` (ReachPreload: 187k `frame_of`, 121k
  `cell_of` sampled), ZonePreload.read_reach (67k `catalogue.field`), `crowd`, `land`, `place_cover` and `maze_mist`.
  FarWays is small here (3k `beside`).

## Done 2026-10-23: the four quick fixes (branch perf/room-build-memos)

On the user's yes ("the four quick fixes ... on a fresh branch from main, measure on arch, short laptop check"), items
1, 5, 4 and 6 of the ranked list above:

1. **The walls' ground**: `RoomGroundFrame.foot_at()` reads whether the room stands on the land's grid once a build
   (`LAND_GRID` in its soil context). `reach_to_ground()` reads the ground under each measured point once a build, by
   the point to a millimetre (`FEET`): back-to-back and end-to-end pieces share most of their points. The two pieces
   of a segment are not sampled as one, because their footprints lie on either side of the line.
2. **boundary()**: `RoomDataCache.boundary()` serves the calls with `across` and `own_way`, keyed by them. It hands out
   a shallow copy: the values are a kind and flags, and callers only set keys.
3. **The facts**: SkyRule keeps the map's sun flag by room (OnLayout, per catalogue) and `flanked_by_rock()` by room
   until the layout's counts of changes move (`beside_moved()`). `MapOverlay.resolve()` keeps its key's map facts by
   room (`map_facts()`: PlaceFloor's terrain, the area, rural) for one catalogue and layout, cleared by
   `forget_resolved()`. The overlay's own layers are still read at each call (FIX.126).
4. **KitWarmer**: `likely()` asks, without the room waiting, for what a room is likely to want: the trees trial's kit
   trees, `FeatureDressing.warm_pieces()` (its inline pools are now constants), every imported way model and a hand's
   `way_models`, `RoomBorders.ACCENTS`, and its wall kit's and masonry family's files (`wall_files()`). These go in a
   queue behind the props' files, in at most 3 of the 6 reads. A first try that queued them with the props' files held
   rooms back twice as often (held_back 2366 against 1116). Each prop kind's pieces are gathered once a map. The props
   are read without seeding their accents (`collect_items(..., false)`; the accents' pieces come from the patch).
   That last change saved little: the scan's time is `RoomProps.derive()`'s first reading of each room scanned, which
   the build would do later for the rooms it builds. It cannot go to a worker as it stands (RoomProps' shared static
   RegEx).

`tools/long_frames_probe.gd --digest=FILE` writes each room's built nodes as a hash (and FILE.lines), to compare two
runs of a walk room by room.

**Same build**: the digests of both walks, before (twice) and after. Of the rooms the same in both before runs (towns
177 of 181, Grey Mountains 140 of 153; the rest differ from run to run), none was built differently after, except one
label's distance scale in 8666 (2.446 against 2.447, which also moved between before runs). Gate on arch:
`tools/quick_gate.sh` with room_data_cache, room_sky, look_sky, cave_wall_foot, feature_dressing, wall_kits, props and
architecture smokes: 10 of 10 passed in 69 s.

**Before and after on arch** (headless, walk totals in ms; arch storage/tmp/memos/):

| walk, KitWarmer | room.sides | room.build own | room.props | kit.load | fill.warm | held_back |
| --- | --- | --- | --- | --- | --- | --- |
| Bree+Fornost, off | 2400 → 1935 | 2450 → 2255 | 540 → 473 | 516 → 515 | 11 → 9 | — |
| Bree+Fornost, on | 2249 → 1746 | 2406 → 2135 | 509 → 438 | 96 → 1 | 749 → 619 | 1116 → 1079 |
| Grey Mountains, off | 512 → 490 | 779 → 802 | 35 → 36 | 328 → 318 | 12 → 12 | — |
| Grey Mountains, on | 544 → 449 | 741 → 639 | 36 → 30 | 97 → 0 | 686 → 548 | 1158 → 1110 |

No frame of these walks goes over 100 ms on arch either way. The medians and p99 move within the runs' noise
(Bree+Fornost with the warmer on: median 3.5 → 2.9 ms, p99 53 → 52). The Grey Mountains with it off move within noise.

**Laptop** (ThinkPad, one walk, after only, headless, KitWarmer on, beside another session's animation lab; 8.6 min):
room.build own 15950 ms, room.sides 13612, room.props 3415, room.dressing 3034, room.ground 2661, fill.warm 3866
(scan 5396 ms over 1529 rooms, 4689 of it the props' reading), kit.load 254. Median 61 ms, p99 365, 47 frames over
250 ms. It is about 7-8 times arch, so the same work. There is no laptop before-run (the user's rule: one short run), so
the gain is arch's. The warmer's scan costs the laptop more than the loads left (3.9 s against 254 ms with the files in
the page cache). Whether it pays on a cold disk is unmeasured.

Next, by size: build a shared side once (update_owners); the land border's ground reads; KitWarmer's scan (derive()'s
first reading: share it with the build, or scan only the rooms about to be built); a memo of room_items().



## Done 2026-10-23, the warmer's scan (branch perf/warmer-scan)

The laptop's walk had KitWarmer's scan at 3.9 s of main thread against 254 ms of loads left. Measured on arch (new
counters in KitWarmer.counters()): of 1459 rooms scanned in the towns 1121 were built, and only 216 ms of the scan went
to rooms never built. The scan was RoomProps.derive()'s first reading of rooms the build reads anyway. Once that went to a
worker, poll()'s sweep of the files held was most of what was left (486 ms of 512 in the Grey Mountains).

- `MapOverlay.derive_ahead()`: the window hands it, each frame, the rooms it builds next (MapWindow.warm_ahead(),
  whether the warmer is on or not). Their words are read on a WorkerThreadPool task (RoomProps.warm() first, as
  LayoutPipeline.warm() does for the loader's thread) and taken into `_derived_props` on the main thread
  (`take_derived()`). This only happens for the catalogue they were read of, and only while `forget_derived()` has not
  run since; the Discovery switch now calls it instead of clearing the dict. It is off with Discovery on
  (MapCatalogue.exits_of() writes then) and under BuildClock.
- `KitWarmer.scan()` leaves a room the worker is still reading for a later frame (`MapOverlay.derived_ready()`).
- `KitWarmer.poll()` lets go of the files it holds every `SWEEP_MSEC` (250 ms), not every frame.

Arch, walk totals in ms (main → this branch):

| walk, KitWarmer | fill.warm | its scan | its poll | kit.load | room.build own | room.sides |
| --- | --- | --- | --- | --- | --- | --- |
| Bree+Fornost, on | 615 → 90 | 887 → 273 | — → 58 | 1 → 1 | 2139 → 2114 | 1745 → 1735 |
| Grey Mountains, on | 564 → 63 | 441 → 105 | 510 → 54 | 0 → 0 | 604 → 627 | 428 → 434 |
| Bree+Fornost, off | 9 → 23 | — | — | 515 → 514 | 2255 → 2076 | 1935 → 1735 |
| Grey Mountains, off | 12 → 22 | — | — | 318 → 151 | 802 → 602 | 490 → 416 |

KitWarmer's held_back is a little higher (1112 → 1221) and waited_out stays 0. No frame over 100 ms on arch either way.
Same build: digests of both walks, main twice and this branch once. No reproducible room changed except three town
labels' distance scale (116852, 116953, 117114), which varies from run to run. Gate on arch (`--auto`): 150 of 152;
elevation_frames_smoke and found_fresh_smoke fail on main as well, with the same checks.

Laptop (ThinkPad, one walk, warmer on, headless; 9 min; main's run from the quick fixes above → this branch):
fill.warm 3866 → 899 ms (scan 5396 → 1114), room.build own 15950 → 14214, room.sides 13612 → 11793, room.props
3415 → 2877, kit.load 254 → 226, median frame 61 → 50 ms, p99 365 → 325, frames over 250 ms 47 → 41. The two runs had
different loads beside them, so the frames are rough. The poll (693 ms) and ready_for (471 ms) are now the warmer's
largest parts there.

## Reusable tooling, not landed (2026-10-28, coordinator)

Branch perf/frame-detail 6cc747a3c (one commit, 2026-10-23) gives FrameBudget detail per long frame: what each
scope worked on (room id, model path), clocks and disk reads per kit load, pipeline counts (+256 lines,
frame_budget_smoke). Unmeasured; conflicts with main in map_room_view.gd and nature_kit.gd. Port it onto main when
this task's stalls are measured next; the branch is kept until then.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
