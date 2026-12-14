---
id: "FIX.995"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a46ea9b76794 2026-12-08"
asked_user: "2026-12-08 a46ea9b76794 057e062bcc6236c3 the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
stage: "user"
branch: "fix/height-window-key"
---

# FIX.995 — A hand reading that moves no height re-solves every height window
## Goal and scope

Measured (`<storage>/bake-model/switch/BAKE-CLOCKS-peredit1207.md`, 2026-12-07): one hand line in data/overlays/readings.json,
`mume:7055046` (Grass, 10211) `materials.floor: cobbles`, made the height windows step ("regions", step 5) solve 11 of 11 blocks and
read back 0, in each of the three passes, about 28 s a pass, about 85 s a bake; the baseline bake read all 11 back. Nothing a window's
solve takes changed: a floor material moves no height.

Three causes, any one of which refuses every window (diagnosis `<storage>/bake-model/switch/HEIGHT-WINDOW-KEY.md`):
1. the window's solve opens readings.json whole, in three readers (story.read_elevation_entries(), water_falls.hand_falls(),
   side_hand.sea_cliffs()); the recorded read is the file's sha256, so any byte of it refuses every window;
2. world_bake.window_shared() puts ctx.spaces_source whole into every key, and spaces_source["found"]["layers"] is found.json's
   header (`placements`: an md5 of every overlay layer's statements), which every found refresh rewrites;
3. found.json itself is a recorded read of every window (`arg:found`, whole-file sha), and the refresh rewrites its header.

Owned paths: bake/solve_regions.py window_keys(), tools/world_bake.py window_shared()/window_leave()/window_regions(),
bake/hand_layers.py solve_rows(), the three readers. Rule: ADR 0291 (a window's key holds per room exactly the values its solve takes;
no whole file, no provenance).

Fact and owner: new: bake.height_window_key, owner bake/solve_regions.py:window_keys.

## Acceptance

- A `materials` entry on one room in readings.json, followed by a found refresh that rewrites only found.json's header
  (`layers.placements`, `made`), leaves every window key and every window's recorded reads equal: every window is read back.
- An `elevation`, a hand `waterfall` or a sea cliff's `side_kinds` entry on room R, and R moved in found.json's `bake` section, solve
  the windows holding R (for a waterfall also those holding a room whose exit leads to R) and no other.

## Validation

tests/test_warm_read_back.py KeyedByValue (8 tests, on the fixture's made-up map baked warm through world_bake.main()); the six
non-control tests fail on origin/main's code (`git apply -R` of the code diff) and pass on the branch. The Python modules
tools/pick_tests.py --python-modules names for the touched files. No bake run (workers do not bake): the measured case on the real
map is the coordinator's trial.

## Decisions and evidence

What each path left out of a window's recorded reads gave the solve, and where it now sits in the key:

- data/overlays/readings.json (hand_layers.path_of("readings")): the solve takes per room entry only `elevation` (story's elevation
  steps), `waterfall` (the hand's falls: origin, partner, corner, role, side) and `side_kinds` (each side's entry; a later layer's entry
  on the same side masks an earlier one, so every side's entry, not only sea cliffs). All three come from hand_layers.solve_rows();
  the readers take their rows from it. Key: solve_regions.window_keys() per room inside the window, hand_of(): the room's own row
  plus the `waterfall` of each room its exits lead to (a top takes its foot among them). Map-wide: nothing else. Keys with no room of
  the map: the solve takes nothing from them (elevation "waiting", fall and cliff dropped). Readers proved: the forked solve run on
  the real map with the real found.json for the busiest window (block (2,-2), 4497 rooms) and on the test map, an audit hook on every
  open: readings.json is opened only by the three readers (who_reads_real.py and who_reads.py in the scratch folder height-window-key under storage);
  the other modules that name readings.json (room_floors, mouth_water, side_facts.facts_for_map, closed_sides, folk,
  transform_people, readings_sides) run in later stages, not in solve_stage's window path.
- data/overlays/found.json (`--found`, arg:found): the window's solve opens it nowhere (same audit). The parent reads it in
  land_compile.compile_into() (its result: OUT/landform_groups.json and room_land.json.gz, already left, keyed per room as
  land.rows and per object naming a room: hills, canyons, crests, saddles) and in read_stage(): client_spaces() and bake_paths().
  From read_stage: positions -> the room record's x, y, z and `mmapper` (spaces.apply_positions()), rects -> its `rect`
  (apply_rects()): both in `r`, which window_keys() hashes per room; the spaces -> ctx.spaces, whole in window_shared();
  realised, land_rooms, levels, space_levels -> ctx.spaces_source, whole in window_shared(); paths -> ctx.paths, whole; moved,
  shaped -> whole. The header (`rules`, `layers` with placements, rule_inputs, layout_inputs and the bake stamp) is spaces_source
  ["found"]: read by the stamp check (an exit, not a value) and by world.json's writer (a later stage); left out of the key
  (world_bake.SOURCE_PROVENANCE). No module cache filled from found.json before the fork is read by the solve (side_canopy.ALOFT and
  side_bodies.MODEL_SIDES are filled by the side stages only).

What reaches a window's solve from the parent (mechanical: the real solve_stage for window (2,-2) of the real map, ctx wrapped in a
recording subclass; module state of the repo's modules compared at import and at the fork; an audit hook on every open of
readings.json and found.json from process start; ctx_reads_real.py and its log in the same scratch folder). Classes: (a) in
window_shared() by value, (b) in the per-room sha, (c) land rows/objects, (d) a path still in the recorded reads, (e) none.

| reached by the window's solve | class | from readings.json / found.json? |
|---|---|---|
| ctx.arda, ctx.box, ctx.grid | (a) Arda's key (its inputs include ctx.spaces' stand cells) | found, by value |
| ctx.args | (a) values; handed paths as None, their files (d); map, readings.json, --found left | no |
| ctx.dem_path, ctx.gis_root | (a) None (handed) + (d) | no |
| ctx.recipe, ctx.moved, ctx.shaped, ctx.paths, ctx.spaces | (a) | found (paths, spaces, moved, shaped), by value |
| ctx.spaces_source | (a) without its header ("found") | found, by value; header not read by the solve |
| ctx.rooms | (b) per room `r` (positions -> x, y, z, mmapper; rects -> rect) | found, by value |
| ctx.story_shifts | (b) per room, and whether given in (a) | no |
| ctx.mark, ctx.started | (e) the stage timer and start time: no value of the solve | no |
| hand_layers._CACHE: sea_sides_hand.json, land_hand.json | (d) both files in the reads | no |
| hand_layers._CACHE: readings.json (filled by solve_rooms() for the key) | (b) | readings, by value |
| arda_cache._MEMORY | (a) under Arda's key | no |
| manifest._KEYS/_PARSED | (a) the code key | no |
| map_seed._CACHE, mapxml._PARSED (the map) | (b) per room; the map left | no |
| paths._machine_cache, stage_clocks.CPU_AT, constants of modules imported on the way | (e) machine paths, clocks, constants | no |
| landform files (OUT/landform_groups.json, room_land.json.gz) | (c) | found: land_compile reads it (sky.recorded() facts.sky, drawn_sides.read_drawn()) into these files only |

No (e) depends on readings.json or found.json. Parent opens before the fork: readings.json none (beside solve_rooms() for the key);
found.json only land_compile (into the landform files) and read_stage (client_spaces(), bake_paths()). The window opens readings.json
once (hand_layers' cache serves the other two readers) and found.json never.

When the other readings.json readers run in tools/world_bake.py: all after the windows' solve, none handed in. side_facts.facts_for_map()
(the hand cliffs) through land_features in planes_region (planes stage); closed_sides through footprint_levels (side stages);
mouth_water through building_fronts/mouth_land (fine field and side stages); room_floors.write() in write_stage; hand_receipts.write()
in fine_field_stage and after planes (it reads the receipts the story made, not the file). side_facts is imported before the fork
(constants only) and none of its readers is called there (no parent open of readings.json).

## Follow-ups (out of this slice)

- The other whole-file reads of every window: heights_hand.json (arg:statements), terrain_facts_hand.json (arg:facts_hand),
  landmarks_hand.json, gems_hand.json, sides_hand.json and readings_sides.json (still read whole by the sea-cliff reader; layout_hand.json
  keyed like readings.json since fix/land-windows-per-room: its rooms' solve rows per room, its house lines whole), pandora_areas/match, terrain_facts.json, relief.json, land_hand.json and the land_compile inputs in `before`.
- reading_facts.json (arg:readings) and the store's terrain fact, relief and fact pieces (`small_inputs`): whole; per-room parts not keyed.
- Done in fix/land-settle-per-room: the settle is keyed per room (bake/land/settle_rows.py: the storey decision, rivers under a deck
  and settle floors by room, each chasm by the rooms it names), the spaces per window (those naming a room of the window or a room its
  exits lead to), and paths, moved, shaped and spaces_source are withheld from the window's solve, which takes none of them.

## Handoff / resume

Updated: 2026-12-07 (Europe)
Commit: branch fix/height-window-key
Implemented: causes 1-3 (slice 1).
Validation: see Validation; no bake.
Next action: the coordinator's review of the diff, then a trial bake of the measured case.
Blockers / unverified: no real-map bake of the measured case; a room outside a window whose hand row reaches into it other than by a
waterfall foot is assumed not to (as for every other per-room value of the store).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (a46ea9b767 2026-12-07 Height windows keyed by value: a hand reading that moves no height rea); not re-verified by picture.
