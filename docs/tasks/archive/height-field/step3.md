# Height field, step 3: the bake enforces the story (record)

Branch `height/step3-story` (from origin/main 339269506, steps 0 and 1; origin/main with step 2a merged at 87d8bc2af), 2026-10-17. SPEC:
`SPEC.md` sections 4 and 5, table row 3, and "Decisions after the spec" 2 (`offstorey.json`). Step 2a has landed and is merged. **Step 2b has
not**: it owns `layout_land.gd`, `layout_pipeline.gd`, `map_layout.gd`, so the three hooks into them are NOT on this branch (see "Left").

## Done

Bake (`tools/world_bake.py`, one new section "The story", hooks in `main()`; commit e664d91ea):
- **Up/down inequalities.** `story_links()` finds every up/down pair between rooms of the world frame (body minus left_out, 736 on the
  map); a pair whose rects overlap is stacked (71) and gets no inequality; the other 657 become `floor(upper) >= floor(lower) + step`
  (MapElevation's word table in `story_step()`, 2.0 for silence). `story_solve()` is a Gauss-Seidel solve of the *change* from the
  first solve's heights (as `reading_pass()` is): each room pulled to its height (0.22), the exits' wires kept as springs on the
  differences, a broken inequality at weight 40 aiming 0.3 past its step, four times heavier for up to 6 rounds while one is short. It runs
  after `room_heights()` on `height` and `solve["first"]` (the land outside the areas), so the land, the areas' land and `fine_field()`
  all follow. Held: water rooms, the river channel, a built group's rooms (one level), the anchors of `stands: anchor` spaces.
- **Floor shifts.** The land moves a floor after the solve (rivers carved under a room, seats): `f = height + (final mean - laid mean)`.
  In the first trial 24 pairs lost 0.5-6 units that way. `story_finish()` writes each room's shift; `--story-passes N` runs N-1 trial passes
  that write only the shifts (`--story-shifts-out`, `--story-shifts-only`) and bakes with the last (`--story-shifts FILE`): the
  inequalities and the unions allow for them. Unmet 68 (1 pass) -> 47 (2) -> 37 (3). Use 3 for a real bake.
- **Storey reasons** (`story_storeys()`): (a) a way up/down to a room of another layout storey whose rect overlaps (`stacked:<id>`,
  origin layout); (b) the upper end of an up exit above storey 0 with the SPEC words in name or description (`words:<word>:<name|description>`,
  origin bake rule); (c) a hand statement with `storey: true` (`hand:<id>`); plus the two rooms the decisions keep (`decided:...`, from
  `bake.json heights.storey_keep`: 108052, 112362). Everything else off storey 0 is put on storey 0 (`storeys_dropped`, with its old storey)
  before the first solve, so the land carries it. 57 rooms keep a storey (stacked 51, words 4, decided 2), 60 are put on storey 0.
- **Statements** (`story_hand()`, `data/overlays/heights_hand.json`, empty with its comment): above/level/share; refused with a `why` for
  no id, duplicate, malformed, no reason/author/made ("no reason"), unknown room ("no such room"); `statement_vs_exit` when an exit chain
  contradicts it (reachability over the exit pairs); `above` = an inequality, `level`/`share` = rooms of one level of *floors* (union nodes with
  per-room offsets). Results in `heights.json statements` as the input plus `held`, `why`, `got`. A `level` holds within 0.3 (SPEC says
  0.05: the floors add rounding and the land's shifts; see Deviations).
- **Unmet** (`story_finish()`): every enforced pair re-read from the final floors; `{a, b, dir, need, got, why, solved, shift}` with `why` in
  cycle (Tarjan on the exit graph; those pairs are left out of the solve), flat_group, water, held, rounds. `solved` and `shift` are extras
  for diagnosis. Written to `heights.json unmet`.
- **`data/world/unstacked_ups.json`** (665 pairs, nearest first: 600 touching, 43 within 3 cells, 20 within 8, 2 further: 112501-111788 at 9.2
  and 9885-103784 at 10.4); `{a (leaves), b (leads to), exit, distance_cells, bearing (8-way, lower to upper), touching}`.
- **`elevation` entries** (`read_elevation_entries()`, `story_clues()`): spaces.json, readings.json, readings_ways.json, pandora.json `rooms`
  entries become steps ("X above its down neighbour by e", "X below its up neighbour by |e|", origin `elevation:<file>:<key>`); unpaired ones
  in `heights.json elevation_unpaired`. Only 4 entries are on world-frame rooms of the land (the rest sit in spaces): 4 steps, 0 unpaired,
  1 zero (counted, not a step).
- `heights.json` gains `storeys_dropped`, `unmet`, `statements`, `elevation_unpaired`, `story` (counts); `rooms[id]` of a room off storey 0 is
  `{floor (ground at the rect centre + storey * 4.6, read from the fine grid), storey, reason, origin, was}`. `world.json heights.story` has the
  solve's report. `--verify` skips rooms without a core. `rect_parity` leaves rooms the story re-storeyed out of both sides.

Client:
- `src/shared/map/height_story.gd` (`HeightStory`, an instance read from heights.json; no static state, architecture_smoke forbids it):
  `read()`, `baked()`, `storey_of()`, `statements_of()`, `unmet_of()`, `sides_words()`, and **`apply_storeys(layout)` / `settle_storeys(layout)`**:
  the dropped rooms and the hand-statement storeys are moved with `RoomPositions.move_world_room()` (x, y and centre untouched), only where
  the layout's storey is the one the bake saw (`was`); `settle_storeys()` then reads the land again and stands the spaces again. It must be
  called at the END of `MapLayout.apply_spaces()`, after `place_spaces()`: put before it, the freed cells changed 4 miniatures' placement
  (geometry_check failed on frames and rects).
- Room panel: the developer section "Elevation" is now "Height" (`RoomDossier.height()`): the old rows plus Source (grid/storey/frame), Baked
  floor, Sides (in words), Storey (reason, origin), Statement (kind, others, by, held or "NOT held: why", reason, author, date, request), Unmet.
  `RoomDossier.Sources.story` is set by `MapExplorer.dossier_sources()` (one `HeightStory.read()` kept as `_height_story`).
  `ROOM_EDIT_FIELDS` `elevation` has `world_readonly: true`; `GeometryFields.room_field/show_field` show it read-only for a world-frame room,
  "use a height statement". `room_details_window.gd` and `room_dossier_smoke.gd` renamed.

## Tests

- `python3 tools/world_bake.py --self-check`: ok. New `check_story()`: step words; an up carried by the land (both rooms move, neighbours
  follow); a held room; two held rooms stay short; a floor shift allowed for; a loop of ups; a chain; reachability; `share`, `level` (floors
  one, with shifts; with a held room); each storey reason (a, b, c, decided) and a room put on storey 0 (two kinds); statements refused
  (no reason, no such room), against an exit (above and level), storey; the unstacked list; elevation clues paired and unpaired.
- `python3 -m unittest tests.test_world_bake`: 61 tests ok.
- `tests/height_story_smoke.gd` (new, 18 checks): the panel on 3 rooms (grid room with sides/statement/unmet, a stacked storey, a room put
  on storey 0), `HeightStory.apply_storeys()` moves one room and nothing for stale data, no heights.json says so.
- `tools/quick_gate.sh architecture_smoke ground_audit_smoke height_story_smoke room_dossier_smoke`: PASSED (132 s).
- `tools/geometry_check.py` census_main.json vs a census taken with the hooks applied (`git apply docs/tasks/archive/height-field/step3-layout.patch`,
  `MUME3D_HEIGHTS=trial3/heights.json`, then reversed): rooms 29991/29991, Unqalome guard ok (110), **x, y, frame, space, rect, scale,
  realised all equal**, storeys changed on 63 rooms (the 60 dropped, and 3 realised miniature rooms, 16156, 16157 and 99342, whose miniature's
  anchor was put on storey 0 and which follow it: the next `found bake-input` must be made with this client so that the bake stamps them;
  step 4). **It FAILS on one thing: arrows 353 -> 361.** Cause: a horizontal exit between a room put on storey 0 and a neighbour that keeps
  -1/+1 (stacked or worded) is drawn as an arrow. Many are the user's own decisions (the four Burrows 12930-12933 on storey 0 beside 12929
  which stays stacked at -1; the Winding Mountain Pass chain 111421-111428 with only the stacked end kept). A flood rule (a dropped room joined
  by a compass exit to a kept room of its own storey keeps it) would remove them but would revive rooms the decisions put on storey 0; not
  done, the coordinator decides. On this branch without the hooks the census equals main's.

## The trial (storage only: ~/mume/storage/height-field/trial3/, never data/world)

    nice -n 19 python3 tools/world_bake.py --arda ~/mume/assets/downloads/arda-bake-inputs-2026-10-01 \
        --spaces trial3/bake_input.json --settle trial3/settle_input.json --census baseline/census_main.json --story-passes 3 --out trial3
    python3 tools/world_bake.py --verify trial3

(`bake_input.json` and `settle_input.json` are step 2a's, made from the same map; `data/world/reading_facts.json` made with
`tools/terrain_facts.py --readings-everywhere`.) `trial3/base_settle` is the same bake without this step (`--no-story`). Host archalpha
(Ryzen 5 9600X), one bake 52-59 s, `--story-passes 3` 2 min 16 s (timings of the last pass: fine_field 10.8 s, write_fine 18.5 s).

| | before (`--no-story`) | after (trial3) |
|---|---|---|
| ways up/down between world rooms | 736 (71 stacked) | same |
| enforced pairs short of their step (floors) | 509 of 644 with floors | **46 unmet** of 657: water 20, held 16, rounds 5, flat_group 5, cycle 0 (68 -> 57 -> 46 over the three passes) |
| `storeys_dropped` | - | **60** (25 no area, Misty Mountains 6, Southern Mirkwood 6, Old Forest Road 4, Emyn-nu-Fuin 4, ...) |
| rooms off storey 0 for a reason | - | 57 (stacked 51, words 4, decided 2) |
| `unstacked_ups.json` | - | **665** (600 touching, 43 within 3 cells, 20 within 8, 2 further) |
| statements / elevation steps | - | 0 / 4 (0 unpaired) |
| rooms the solve moved 0.05 or more | - | 4011 (median 0.02, p90 0.62, max 9.2 = the cap) |
| compass steps over their limit | 1122 | 1820 (the land carries the ups) |
| rooms stamped / overlaps | 21160 / 469 | 21218 / 512 (the dropped rooms share cells with others) |
| `--verify` | ok | ok: floors flat, rect parity 0 of 21226 |

The offstorey.json groups: the no-reason ones (31) are all put on storey 0 by the rule except the two kept by decision; 17 of the 21 "worded"
ones are put on storey 0 too because the SPEC rule needs an up exit to the room and the words (21925 "On a Small Flet" has no up/down exit
at all, 17805, 21924, 123140, 107316 ...). 118069, 118070 are in a space (not the world frame).

## Deviations and things to know

1. `story_storeys` (b): the words add plurals and a tree's top (`tree ?tops?`, `forest canopy`, `top of a (huge) tree`); no reading file names
   a tree/tower kind (readings_places has none), so the `reading:<file>#<id>` reason is not implemented.
2. (a) needs the partner's layout storey to differ as well as the rects to overlap.
3. `level` statements hold within 0.3, not 0.05 (rounding and the land's shifts); the check is on the final floors.
4. Soft-limits report (`solve_area`) is NOT folded into `unmet`: those limits are inside the areas' own solve; `unmet` is the ups/downs.
5. The client's own application of `elevation` entries for world rooms is not removed here (step 2b removes the second solver); the panel
   says the bake takes it as a step and the editor field is read-only for world rooms.
6. `why` has no "far"; two pairs are 9-10 cells apart (enforced like the rest).
7. The solve drags the land: steps over their limit rise 1122 -> 1805 (neighbours of a raised room). Step 4's checks will say whether that
   hurts; the knobs are `STORY_WEIGHT`, the springs and the 0.22 anchor.
8. Water rooms are held: 19 unmet are `water` (a dry room above/below a water room that cannot move); the dry end moves where it can.
9. `heights.storey_keep` in bake.json is data (2 rooms) because no rule fits them.

## Files that may conflict (step 2a is merged: its two conflicts in `tools/world_bake.py`, `check_settle`/`check_story` and the
`--settle-parity`/`--story-passes` blocks, were both-sides-appended and are resolved)

- Touched here: `tools/world_bake.py`, `src/shared/map/height_story.gd` (new), `src/runtime/features/room_dossier.gd`, `src/runtime/hud/room_details_window.gd`,
  `src/shared/map/map_overlay.gd`, `src/runtime/app/map_explorer.gd` (dossier_sources), `src/runtime/editor/geometry_fields.gd`, `tests/room_dossier_smoke.gd`,
  `tests/height_story_smoke.gd` (new), `data/world/bake.json` (storey_keep), `data/overlays/heights_hand.json` (new).
- NOT touched, by the coordinator's order (2b owns them): `src/map/layout_land.gd`, `layout_pipeline.gd`, `src/shared/map/map_layout.gd`.

## Left / next action

- **The hooks, after step 2b has landed** (`git fetch origin main`; `raised_rooms` gone from `src/map/layout_land.gd`):
  `git apply docs/tasks/archive/height-field/step3-layout.patch` (55 lines; applies to today's origin/main; if 2b moved the lines, redo by hand):
  `MapLayout.story: HeightStory`; `LayoutPipeline._lay_out()` reads it (`HeightStory.read()`) and `relayout()` copies the old layout's;
  `MapLayout.apply_spaces()` calls `story.settle_storeys(self)` at the end of both paths, only where `rules != null`. Then delete the patch file,
  optionally add `LayoutLand.apply_storeys()` as a forwarder (SPEC names it), run geometry_check (expect the arrow count above) and
  `tools/quick_gate.sh architecture_smoke ground_audit_smoke height_story_smoke room_dossier_smoke`. The panel and the smoke do not need the hooks.
- Open for the coordinator: the arrow count (353 -> 361) against geometry_check; whether to run the real bake with `--story-passes 3`; whether
  `flat_group`/`water` pairs want statements or storeys.
- Step 4: back up, bake (3 passes, `--settle`), the found refresh by its writer (re-made with the hooks in, for the 3 realised rooms), the
  three checks and the eye count; fix rounds by rule changes.
- Not committed: `data/world/heights.json`, `unstacked_ups.json` (they land with a bake, like `height_fine.bin`).
