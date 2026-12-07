---
id: "FIX.995"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bake reshaping"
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

tests/test_warm_read_back.py KeyedByValue (7 tests, on the fixture's made-up map baked warm through world_bake.main()); the six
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
  open: readings.json is opened only by the three readers (`<storage>/tmp/height-window-key/who_reads_real.py`, `who_reads.py`);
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

## Follow-ups (out of this slice)

- The other whole-file reads of every window: heights_hand.json (arg:statements), terrain_facts_hand.json (arg:facts_hand),
  landmarks_hand.json, gems_hand.json, sides_hand.json, layout_hand.json and readings_sides.json (still read whole by the elevation
  and sea-cliff readers), pandora_areas/match, terrain_facts.json, relief.json, land_hand.json and the land_compile inputs in `before`.
- The settle (arg:settle) and reading_facts.json (arg:readings): regenerated each run from all layers; per-room parts not keyed.
- Whole-value members of `shared`: spaces, spaces_source's realised/land_rooms/levels/space_levels, paths, moved, shaped: one space,
  path or hand position anywhere moves every key; key them per window.

## Handoff / resume

Updated: 2026-12-07 (Europe)
Commit: branch fix/height-window-key
Implemented: causes 1-3 (slice 1).
Validation: see Validation; no bake.
Next action: the coordinator's review of the diff, then a trial bake of the measured case.
Blockers / unverified: no real-map bake of the measured case; a room outside a window whose hand row reaches into it other than by a
waterfall foot is assumed not to (as for every other per-room value of the store).
