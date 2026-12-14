# Surface bake (whole map): done / left / next

Branch `height/surface-bake` (from `height/step4` 580dcb690). Design `storage/height-field/design/surface.md`, prototype `storage/height-field/proto/`, rendering
design `design/render.md`. Trials, logs and the three scratch worlds: `storage/height-field/surface-bake/` (`today/`, `quick/`, `release/`, `dev/shape_*.txt|json`,
`dev/inputs.pkl` = the surface's inputs: `python3 tools/surface_bake.py --inputs dev/inputs.pkl --mode release|quick [--cache DIR] [--cells x0,x1,y0,y1]`).
The release bake is in `data/world` (committed on this branch; `height_fine.bin` untracked, push it with `tools/world_data.sh`). Format and rules: `docs/world-surface.md` "The solved surface".

## Done
- `tools/surface_bake.py` (numpy only; scipy is not in the system python and is not needed): constraints (plates with content minimum and entrance spill, tilt;
  walked corridors with S-bends and a `steep_walks` list; cuts from C sides; deathtraps by their words; gorges under ravine bridges; bridge abutment strips;
  river banks; open-water sides; hand summits, ridges, courses, lakes), quick and release solves per tile, outputs. `world_bake.py --surface release|quick|off`
  (default release), `--surface-cache`, `--surface-dump`, `--surface-workers`.
- Hand data: `heights_hand.json` kind `at` (HS.9 8260 124.5, HS.10 8259 120.0; HS.11-16 the Deep Valley rim and the rooms behind it), `land_hand.json` `lakes` (LK.1),
  `open_water_sides` (104356 west, 104359 north), `ridges`; `rivers_hand.json` RV.1 from the lake's outflow as a canyon.
- Outputs: ownership mask `surface_mask.bin` (+ `world.json` `surface`), `cuts.bin`, `rock.bin`, `surface.json`, `corridors.bin`; `paint.bin` format fixed, not written.
- Checks: `tools/shape_checks.py` (plates, fins, overshoot, affinity, `line_faces_in_rooms`, `placement_contract` with `--compare`), `world_bake.py --check` (made-up surface
  cases: plate under a 15 drop, cliff cut, S-bend/steep walk, corridor between floors, hand river not rising, quick = release on corridors, tile seams), `--verify` on plates.

## Numbers (whole map, box 10576 x 4976 points, 12 cores, full speed; re-measured 2026-10-17 evening after the merge, MAPEDIT.61 and the D1/flow/grid-measure changes)
Worlds: `storage/height-field/surface-bake/final/` (`w_off` = today, `w_quick`; release = data/world), logs `bake_*.log`, `shape_*.txt|json`.
| measure | today | quick | release |
|---|---|---|---|
| whole bake (3 story passes) | 3:00 | 3:00 | 3:37 (surface 19.1 s, 254 tiles) |
| plates / corridors / cuts / areas | - | 21224 / 32419 (528 bent) / 2363 / 649 | same |
| steep walks (still stairs after the longest S-bend) | - | 320 | 320 |
| plate floors off > 0.05 (not overlap losers) | - | 0 | 0 |
| placement contract (release vs quick) | - | plates exact | plates 0 faults, corridors 0 of 32302, worst 0.05 |
| GRID walk measures: over grade (kept as stairs) | 193 (212) | 125 (202) | 127 (204) |
| GRID walked cliffs, of 32410 walked pairs | 559 | 40 | 39 |
| GRID corridor fins | 5 | 10 | 8 |
| (floor based, unchanged by design) walked cliffs / steps > 6.9 / dips | 631 / 125 / 77 | same | same |
| steep-edge cell-line affinity (uniform 0.375) | 0.851 = 2.27 x | 0.546 = 1.46 x | 0.582 = 1.55 x |
| straight face runs on cell lines in the room areas / map-wide | 12 / 6048 | 6 / 6032 | 6 / 6029 |
| fins (rooms) | 8 | 665 | 470 |
| FLOW exits rising > 0.1 on the derived land | 94 (0.80) | 0 (0.00) | 0 (0.00) |
| hand courses max rise after (RV.1 / RV.2) | - | - | 0.06 / 0.03 |
| story: unmet; statements held | 58; 5 of 9 | same | same |
Flows are drained after the solve (601 FLOW pairs, 173 cells let down, residual 0.52). The statements not held (story "rounds"): HS.5-7 (the Deep Valley west rim, step4's `above`
statements: the D1 rim is land now, not floors, so they stay as step4 left them) and HS.9 (8088 over 8207). HS.1-4, 8, 20, 21 (at), LK.1 held.
Client checks on the release world (Misty block unless said): height audit 100 plain ways over a storey (45 unsaid) against 84 (34) at step4 round 4; Redhorn 29 (23) against 25 (23);
eye IN_ROCK 40 (BURIED 0, IN_PROP only 22) against 36; ways on ground Misty 19 (8 proud + 11 buried) against 22, Redhorn 5 against 4 (map-wide proud 110 / buried 137 on 1020 ways, step4 r4 96 / 122).
These client numbers are of the old band-based client over the new land; the audit's rise comes from the land and the layout batch, not looked into.

## Decisions and reasons
- **Residual over B, B from the coarse land with the texels under old blocks filled (pull-push + Laplace), globally once** (not per tile): continuous with the land at the
  blocks' edge, tile independent, and it needs only the bake's own coarse surface (the prototype used the stamped grid and `scipy`).
- **CG matrix free from the quick solution, 700 iterations cap, instead of multigrid**: eps (2e-3) bounds the condition number; 18 s map-wide is far under the 10-20 min target.
- **Tiles 16 cells + 5 overlap**, only where a constraint is within 3 cells; final = tiles blended where their weights make 1, the old grid (bare land there) elsewhere.
- **Corridors clamp to 0.05 of the profile on every corridor point** (not only the centre) so quick and release agree to 0.1 including one float16 step; the contract is read at the
  nearest grid point of the centre line (bilinear reads would mix non-corridor points).
- **Overlaps**: the smaller room's plate wins, then the one stamped later (as the old stamping), then the nearer centre; the loser may not read its floor at its centre (shape_checks and `--verify` skip those).
- **Plate content**: ring 1 of the mobs (3.0) is a floor on every radius; the stairwell footprint spills into the rest of the cell; 2271 rooms still list a `does_not_fit`
  -- REPLACED by the stand/edge split below.
- **Stand vs edge content (the user, 2026-10-17)**: the plate holds STAND content only (the landing spot at the centre, the mobs' ring 1 = radius 3.0 floor on every plate, props slots):
  the radius floor `MOB_RING` already makes the plate follow it; where a squeezed part is smaller (cap < 3.0) the room is listed in `surface.json` `stand_does_not_fit` (391 rooms, all
  mob rings in parts under 6.7 across). EDGE content (stairwells, up/down ways, doors) is not the plate's: `surface.json` `edge_content` lists per room the exits that stand on the plate's edge
  or in the corridor toward the target, on `at()` (up/down and the compass exits with a DOOR); the stairwell rect no longer enlarges the plate. The 2271 old misfits are 391 stand misfits and 0 edge misfits by definition.
- **Cuts toward water, deathtraps and bridges are not made from C letters** (their own features, or none: open water has no bank wall).
- **`at` floors are applied after the story**, and not in the trial passes of `--story-passes` (else the passes learn them as land shifts and compensate). Costs: the story's unmet
  count is unchanged (57) but D1 makes 2-3 new walked steps over 6.9 (7822-7856, 7846-7853; 7842-7844 23.4): the user's +20 with the land behind it, for the user to judge.
- **Deathtraps**: a room whose words say crevice/gully/cliff/drop/fall, beside a plated room by a compass exit: 15252 crevice (level 101.6, 9 under 15251), 15272/15273 cliff
  (100.7, 14 under 15274), 109082 ravine walls beside 107494. The traps' own floors (15252 stood 122 over 15251) are ignored.
- Ownership: cells of plated rooms, deathtraps and bridges (20153 cells); miniature footprints are not owned; the client's own settlement rule applies on top.
- `cuts.bin` is a byte a point (design said 2 bits): same information, compresses as well, decodes without bit work.
- Erosion is not done (optional in the design). The old stamping still runs (floors, letters, `core`/`inset` in heights.json are the old blocks' and mean nothing about flat ground now).

Quick gate on the release world (43 tests, 15:40, logs `final/gate_logs`): 33 pass; fail editor_smoke and terrain_smoke (main's known), camera_keep_out, redhorn_pass (15270 side, 15162 hangs),
ground_audit, side_kinds, under_bridge, world_surface (glacier-caves cell), ground_height (cell middle vs coarse mean: the pin of the removed mechanism), rules_build (no portal model wholly in the land:
4 spaces); Python: test_place_reading angmar-12994237 (main's). The client still builds bands over this land: these are the surface-pending ones (R1-R7 / test replacement).

## Left / next
1. `height_fine.bin` push with `tools/world_data.sh`; land on `height/step4`/main is the coordinator's.
2. Client (render.md R0-R7): read `world.json` `surface`, `surface_mask.bin`, `cuts.bin`, `rock.bin`; for edge content use `surface.json` `edge_content` and `at()`; `paint.bin` (R6) is to be written.
3. Look at the walks: Dangerous Climb, Deep Valley (D1 crest behind the rim; HS.5-7 unheld, a statement decision for the user), 15251/15274, 118738, the lake and canyon, Lhun mouth; fins 470; the Misty height audit (100, 45 unsaid).
4. Erosion if the mountains look too smooth; `r0`/`R_MIN` tuning with the user.

## height/surface2 (2026-10-17 night): fins (review 12a), the story cap, the Stairfalls
Branch `height/surface2` (from `height/step4` 0c4f40aa4, then merged with origin/height/step4 07baea1d1: the ways branch and RV.3-RV.5).
Files: `storage/height-field/surface2/` (`q0` = the quick bake before, `w0`-`w4` the trials on its dump `inputs0.pkl`, `r1` = the release in
data/world, `q1` = a quick on the release's dump `inputs1.pkl`, `shape_*`, `logs/`). Item 2 of the brief (side-door footprints, 8604) was
dropped by the coordinator for `height/entrances`; an adviser's view on it is in the report.

What the fins were (quick bake, 640 rooms, each room's worst point by why the tile's clamp let it stand): 520 within 2 points of a river
BANK area, where the clamp in the old blocks was skipped altogether (7650/7720: 86.8 on the river's own line between two waters at 81.1);
84 beside a climbing corridor whose high end lay inside the clamp's 5-point reach (the clamp's `hi` was the max within the reach, so the
land beside the corridor's low part could stand at its high part); 17 on a higher neighbour's flank; 6 cut tops; a few gorges.

Decisions (an Opus adviser agreed on the direction):
- **The clamp keeps its upper bound inside areas that only lower the land** (banks, gorges, deathtraps, open water) and skips only the lower
  bound there; areas that raise the land (ridges) keep the lower bound and skip the upper.
- **The upper bound is also the NEAREST plate or corridor point + 0.5 + COVER_RISE (0.15) a unit**, the nearest found in at most 6 moves
  that cross no cut (a cliff's top never takes the floor at its foot as its nearest: the first try without that dug 47 into cliff tops), and
  **never under the highest floor of the rooms within 2 points + 0.5** (no pits: the second try took 105.9 down to 58.4 through a gap in a cut).
  0.25 left 21 fins over 2; 0.15 leaves 4.
- **The fin measure (shape_checks.py) is fixed in two places, both counted**: within 2 points of a corridor's centre line the reference is
  max(the floors, the profile at the nearest centre point) (`excluded_by_corridor`: the land beside a steep walk climbs with it, between the
  floors); a point within 2 points of a cut is the cliff's top or foot (`excluded_by_cut`: cuts wander inside the low room's cell by design,
  so their top band lies in its old block). On the old release these two take 461 to 380; the land change takes the rest.
- **Story cap** (the user, via the coordinator: "Why is that limit present at all? Just move whatever is needed wherever needed"):
  STORY_HAND_CAP is gone; the rooms of the hand's statements and their level groups have no cap; STORY_CAP (2 storeys) guards the automatic
  rules only, and every room stopped at it is listed in world.json `heights.story.capped` (room, wanted, got) and counted in the log
  (release: 5: 7844 9.44, 8107 -9.66, 9885 9.48, 9894 12.33, 119346 9.21). Self-test: an automatic step over the cap stops and is listed; a
  statement's room moves the whole way. (The brief said bake.json; bake.json is the recipe the bake reads, so the list is in world.json.)
- **HS.22: Top of the Stairfalls 116235 at least 9.5 over Base of Stairfalls 14975.** The readings.json hand entry (2026-10-11) meant its
  `elevation` 2.6 as "raised 2.6 so that it stands 9.5 over 14975" (the words' five fathoms, 9.1); the bake reads an elevation as a step of
  that size, 2.6, which 6.91 already kept. Now 61.84 over 52.09 = 9.75.

| measure (shape_checks, census_storyoff) | old release (same checker) | quick before | quick after | release after |
|---|---|---|---|---|
| fins (new measure; old measure in brackets) | 380 (461; worst 9.4) | 589 (640) | 6 | 4 (62; worst 7.56 8747) |
| GRID walked cliffs | 36 | 37 | 37 | 36 (same pairs) |
| GRID over grade | 128 | 126 | 126 | 128 (same pairs) |
| FLOW exits rising on the derived land | 0 | 0 | 0 | 0 |
| affinity ratio / line faces in rooms | 1.58 / - | 1.48 / 3 | 1.58 / 3 | 1.59 / 3 |
| placement contract (release vs quick) | - | - | - | 0 faults, worst corridor 0.05 |
The 127/39 of the brief were another checker run; the old release read with this checker gives 128/36, and the release after has the very
same pairs. Affinity rises in the quick (fewer steep edges off the cell lines: the fins were those), not in the release.
Statements (release): HS.1-8 held (HS.5 10.25, HS.6 10.06, HS.7 6.13), HS.22 9.75 held, HS.20/21 `at`; **HS.9 1.44 of 1.6 not held, and not
the cap**: 8088 is a bridge whose floor the settle rule sets after the story (deck at its banks), so the story's move is overwritten.
`--verify data/world` ok; `tools/sea_mask.py` rerun. height_fine.bin sha256 1716968c401a95e417bdf1c73e7b8ba7601bbaf2f56edf09aa69bb708455558e
(untracked; a copy in storage `surface2/height_fine_release1.bin`).

Left: 8747 7.56 (a 2-cell room on a hillside beside its steep walk north to 8716, 116 -> 133: the land 3-4 points off the corridor climbs
with the hill; the measure's 2-point corridor window does not see it), 7721 2.88 and 12034 2.54 (a few points of bank / crossing),
15162 1.62. HS.9 (a deck rule question). The side-door footprints (height/entrances).

## height/surface3 (2026-10-17 night): HS.9 and the statements' last word, the fins left
Branch `height/surface3` (from `height/step4` 934ce7982). Files: `storage/height-field/surface3/` (`in/` = the story-off inputs: found run, bake-input
`spaces.json`, settle_input, census, all with `MUME3D_HEIGHTS=/nonexistent`; `q0` the quick bake before, `q1` with the statement keeper, `t0`/`t1` surface
trials on its dump `inputs0.pkl`, `q2` a quick on the release's dump `inputs_release.pkl`, `shape_*`, `logs/`, `bin/` the trial, probe and fin-point scripts).
The found run had 2 `placed` entries (step 6 on the shipped land, the after-the-bake kind); not accepted here (found.json's writer).

**HS.9 (8088 at least 1.6 over 8207) and every later pass.** 8088 is a bridge: settle_bridges() stands it between its banks (8087 115.19, 8199 117.31) after
the story, so the story's move was overwritten (1.44). Decision: the settle runs first and the statements are applied after it (`keep_statements()` in
fine_stage(), after the settle, the rivers' let-down and the `at` floors and lakes): every `above` statement short of its `by` moves a free end by what
it lacks, the upper end up, or where it is pinned (a bridge or deck, an `at` floor, a lake) the lower end down; a `level` group goes to its pinned
member or its middle. So a bridge never moves and keeps meeting its banks (no float, no bury). Not the other option (the banks follow the statement):
it moves a trail room and has to redo the banks' ramps to the deck. HS.9: 8207 113.75 -> 113.5625, 1.625 (heights.json `hand_floors` kind `kept`).
Cost: one automatic step, 8194 (river) up to 8207, 2.81 of its 3.0 (unmet 58 -> 59, why water). Only the final pass applies it (as the `at` floors).
Checked every statement against the written world (`statement_faults()`): HS.1-9, HS.22, HS.20/21 (`at`), LK.1 (level and under its neighbours less
its step), LH.1 (the summit's land): none other was overwritten. **`world_bake --check` and `--verify DIR` fail when one is more than 0.05 short**
(overshoot is fine; --check reads data/world when it is there), the bake logs it, and a self-test pins the keeper (bridge, chain, level, both pinned).

**Fins.** 8747: the stated rule (land beside a steep walk no higher than the corridor + the allowance) already held: its S-bend runs east along the
north rows of 8747's block (the -47/-46 cell line) climbing 116 -> 125, and the fin points SE of its elbow stood under the corridor (124.6 beside 124.9,
3 points off), between 8747's floor and 8716's 133. Pushing them under 116.25 + 1.6 would cut a ~60 degree bank along the cell line. An Opus adviser
agreed: a measure artifact. Done instead:
- surface (`COVER_RISE_COR` 0.06, `COVER_OVER_COR` 1.0): in the old blocks, where the nearest plate-or-corridor point is a corridor's, the land rises
  0.06 a unit off it and at most 1.0 over it (0.15 a unit off a plate as before; the no-pit guard stays). 7721 2.88 -> 2.25 (its points stand next to
  a room at 85.3, between the floors); 8747's west points (1.75) go.
- measure (shape_checks): beside a corridor the reference is the highest centre-line profile within 2 points of ANY corridor (12034: two corridors
  meet, the nearest centre was the other one at -0.41), or within `CORRIDOR_REACH` 4 points for a corridor of the point's own room (8747).
- 15162 1.62 left (at the threshold: the no-pit guard holds it, another room's floor within 2 points).

| measure (shape_checks, census_storyoff) | old release, new measure | quick before (q0) | release after |
|---|---|---|---|
| fins (new measure) | 4 (2.88 7721) | 3 | 2 (7721 2.25, 15162 1.62) |
| fins (old measure) | 4 (7.56 8747) | 6 (8.38 8747) | - |
| GRID walked cliffs / over grade | 36 / 128 | 37 / 126 | 36 / 128 |
| FLOW exits rising on the derived land | 0 | 0 | 0 |
| affinity ratio / line faces in rooms | 1.59 / 3 | 1.58 / 3 | 1.59 / 3 |
| placement contract (release vs quick q2) | - | - | 0 faults, worst corridor 0.05 |
Statements (release): HS.1 2.77/2.5, HS.2 5.38/5, HS.3 5.25/5, HS.4 5.25/5, HS.5 10.25/10, HS.6 10.06/10, HS.7 6.12/6, HS.8 4.31/4, **HS.9 1.62/1.6**,
HS.22 9.75/9.5, HS.20 124.5, HS.21 120.0, LK.1 76.125 (neighbours from 78.125, step 2), LH.1 146.84/146.5: all 14 held. Story cap list unchanged (5).
Release bake 3:53; `--verify data/world` ok; `tools/sea_mask.py` rerun (unchanged); `--check` ok; tests/test_world_bake.py 61 ok.
height_fine.bin sha256 1f23db19f6f179b1e568f7d75be703f604ad5b15c779ae42fa8e595cbd6f6e14 (untracked; copy `surface3/height_fine_release.bin`).

### HS.9 raised to 3.0 (coordinator decision, 2026-10-17 night)
The user's words for 8207 Ledge: "let it sit under the bridge ... half room on the west side". A deck 1.44 (then 1.6) over the ledge is not one a body
stands under; 1.6 was our own guess, not the user's number. HS.9 is now **8088 at least 3.0 over 8207** (standing headroom; the reason is in
heights_hand.json). The way it is held, as the coordinator preferred: the ledge (and the river under it) go down, the deck stays at its banks.
- The story's solve leaves a statement whose upper room is a bridge or a deck (settle_input's `bridges` and `decks`) to keep_statements(): with it in
  the solve the story lifted 8088 and its bank 8087 by 0.94 (the settle then stood the deck at that bank).
- keep_statements() runs after the settle and BEFORE the rivers' let-down (the `at` rooms and lakes count as pinned), and a room it lowers takes the
  rooms under it by the enforced ways down with it, as far as their steps need (at most 4 deep, never a pinned room); the let-down after it keeps the
  water from rising downstream. Self-test: the ledge and its river go down, the room under the river does not.
- Release (on height/step4 aa21f5355, ways2 in; the story-off inputs remade, the settle input's `land` follows the new data/world): deck 8088 114.625
  at its bank 8087 114.625 (8199 116.69); ledge 8207 113.81 -> 111.625; river 8194 110.75 -> 108.625 (= 8080 downstream, so no rise); RV.2's bed under
  the ledge 108.8 (2.8 under the ledge, 5.8 under the deck). HS.9 3.00 of 3.0; the way up 8194 -> 8207 keeps its 3.0; story unmet 58 (as before HS.9's
  keeper). ways2's rope ladder from the deck's west edge takes the 3.0 drop on its own.
- Measures: fins 2 (7721 2.25, 15162 1.62), walked cliffs 36, over grade 129 (one new: 8694-8695 0.7, Dark Valley 438,-47, floors unchanged: the
  release solve's tile, not this change's rooms), FLOW rising 0, placement 0 faults (worst corridor 0.05), affinity 1.59, line faces in rooms 3.
  All 14 statements held. `--verify` ok, `tools/sea_mask.py` rerun, `--check` ok, tests/test_world_bake.py ok. Bake 3:47.
- height_fine.bin sha256 75b6a89b13a882ed73b56194afc5729f3bd1660f3b54cb244f0d6243fa16cf85 (untracked; copy `surface3/height_fine_release3.bin`).

## height/bake2 (2026-10-18): roots B and C of the review (storage/height-field/knots/review-2026-10-18.md)
Branch `height/bake2` (from `height/step4` 47dd354b3, step4's ways3 merged). Files: `storage/height-field/bake2/` (`in/` the story-off inputs
remade with `inputs.sh`, `inputs_release.pkl` the release's dump, `logs/`, `bin/` the trial scripts: `ab.py` A/B of the solve, `cones.py`,
`shade.py`, `wq.py`). The found run listed 2 `placed` entries (cave:fp:ef1d3f84db63 at 244,-187 and a stairwell seat at 392,-28): not accepted.

**B. The surface owns the ground.**
- Bridges: `GroundHeight.land_under_deck()` (a deck of storey 0 in an owned cell): the land is not cut under the deck (detail mask, `world_owned`),
  and the bridge lays no floor, sheet or drop of its own (MapTerrain.build()); the deck is the bridge's own model over the land. `land_draws()`.
- Built floors by the place kind, as a class (PlaceFloor, both sides: `tools/found_gd/rooms/place_floor.gd`, `world_bake.natural_places()`): an INDOORS room of the
  world's grid is a built floor only when its name names a built thing (BUILT_NAME, widened: cabin, shed, shop, ferry, hovel, smial, ...) or more of
  its compass ways lead to CITY rooms than to the land; else it is under rock or sheltered, its floor the land's (the neighbours' land, the name's,
  else MOUNTAINS), on the surface, no plate (`GroundHeight.built_floor()`, MapRoomView `surfaced`). A sunlit CAVERN/TUNNEL room is natural too.
  Floor plates of the bake: 159 before (INDOORS 106, CAVERN 28, TUNNEL 15, UNDERWATER 10) -> 155 (8551 Below a Ledge, 761 Dank Grove,
  1409 Scarred Pit, 105039 Caved-in Corridor now land); map-wide 964 rooms are natural places (most in no grid cell: spaces).
- Water (the user: "water is contained in the middle, unless next room is water too. Then there is a small coast line"): R4's reaches
  (`tools/water_bake.py`, height/r4 3a821e48e) with: marshes (by name) are ground paint, no reach; the flood takes only shallow land (FLOOD_DEPTH 1.5)
  and never a lower room of water's rect; a bank is raised at most LEVEE_MOST 1.0 and not in a lower room's rect; where a drop is left the water
  points beside it are taken back (8482: no sheet over the cliff); a room's stand area (3 units round its plate's and its cell's middle) is always
  its water. water.json + water.bin (the mask) beside the surface; WaterReaches draws one flat sheet per reach and the falls from the steps; the
  land's shader paints water only inside the mask AND under the level in owned cells (`water_level_near`), a surfaced room of water's own floor
  is hidden (no per-room square). Water rooms' floor = their reach's level (`GroundHeight.reach_level()`).
- Checks reading water: shape_checks walks/fins on the walked surface (`water_surface()`, `SHAPE_LAND_ONLY=1` for the land), height_invariants reads a
  room of water at its plate on the water; the FLOW check reads reach levels (5 of 600 left: a reach into a land/marsh room, the most 0.84).

**C. The solve.**
- Between held plates in the rooms' blocks: tension eased to SADDLE_T 0.08 (thin plate) within SADDLE_REACH 10 of a plate, and a floor field
  (the plates' floors spread, SADDLE_W 0.06) instead of the base land as the target: a ramp or saddle between rooms. Rock/mountain plates no
  smaller than ROCK_STAND 4.0. A hand summit is an area: a top of 3 units, a dome down to the floors round it over its radius (LH.1 was a needle).
- Cones: `shape_checks.cone_points()` (a point more than 4.0 over its whole 4-point ring, in room cells, hand summits apart); `shape_checks.py`
  exits 1 on any. Release: 0.
- Cuts wander over the gap the plates leave at each place along the side, kept CUT_OFF_LINE 2.6 off the cell line where they can: affinity
  1.59 -> 1.03. The client splits ring 0 at the cuts (`WorldTerrain.ring0_arrays()`: quads apart, seams and corner patches; the shader's
  `split_corner()` = `GroundHeight.split_quad()`: a split quad stands on its largest side, the lower on a tie), so a cliff is a face.
  `MUME_CUTS=off` reads no cuts.

| measure | step4 release (0ee849ed) | bake2 release |
|---|---|---|
| fins | 3 | 2 |
| GRID walked cliffs / over grade / corridor fins | 37 / 129 / 3 | 55 / 152 / 4 (water: falls between reaches; 43 / 134 / 3 without the water stage) |
| affinity / line faces in rooms | 1.60 / 3 | 1.03 / 2 |
| cones | - | 0 |
| steep walks | 328 | 330 |
| water: reaches / steps / dry points beside water under its level | - | 918 / 611 / 44 |
Statements: all 14 held. height_fine.bin sha256 1786a562e90001213bf865612a108e7f6d52d73ad7e10d05f59f794622681eb1 (untracked; copy `storage/height-field/bake2/height_fine.bin`). `--verify` ok, `--check` ok, sea_mask rerun, tests/test_world_bake.py + test_water_bake.py ok, architecture_smoke ok.
entrances_smoke: buried 21 (24 at step4), floating 1: tower:mume:5213486 at 87 east, 1.17 over its footprint's lowest ground (the land there moved
under 0.3; with the step4 grid it does not float: open, placement). height_invariants golden re-accepted (ring off 315 -> 250, shape as above).

## height/bake3 (2026-10-18): the morning review's classes (review-2026-10-18.md 14-16, 20, 22, 23, 25, 26) and the miniature terraces
Branch `height/bake3` (from `height/step4` 09b8560eb, step4 merged up to a96b9a171). Files: `storage/height-field/bake3/` (`in/` the story-off inputs
remade with `inputs.sh`, `in/inputs_release.pkl`, `logs/`, `bin/` the trial scripts: `trial.py` (the surface from a dump into a world copy),
`trial_cache.py` + `water_only.py` (the water stage alone), `look.py` / `cellh.py` / `bladeat.py` / `paintlook.py` (ASCII looks), `height_fine.bin`).
- Rivers (16): a river's rooms are one channel (`water_bake.py`): wider room and link shapes (RIVER_HALF 4.6, RIVER_LINK_HALF 4.4); the step between
  two channel reaches stays wet (a rapid or a fall in the water, its lip and foot as before), and a bank beside a channel may stand in a lower room of
  the same river; only lakes keep the dry sill. A shape's point outside every room of water on land over its level + 1.5 is dry (no carving the
  cliff under 8260 into the lake). Steps 611 -> 715.
- Cuts (25): a cut only where the room's or its neighbour's words say cliff, a CLIMB crosses the side, a portal's face, or the drop is over
  CUT_GRADE 1.8 a unit of the gap between the plates; else the solve's steep slope. Cuts 2403 -> 1175. RV.1's canyon keeps a skirt falling 1.8 a
  unit from the plates and walks round it (the slot through 8260 and the pillars there); drain_flows lets a cell down in a bump, not its square.
- Blades (23): `unblade()` in each tile (rows and columns: a point more than 6 over both sides within 2 points goes down to the higher side,
  plates, corridors, summits and ridges kept) and in the water windows (banks kept). shape_checks: `blades` (4 within 2 points, rows and columns)
  and `pillars` (a plate whose land 2 units off its rim lies 3 under its floor on 3/4 of 16 bearings). Release: blades 467 -> 239, pillars 5.
- Sub-point cuts (26): cuts.bin bits 2-4 / 5-7 say where along the east / south edge the cut crosses (q / 8 + 1/16); GroundHeight.split_height()
  and the shader's split_height() stand a point on its side of the line between the crossings (bilinear over its group's corners); ring 0 is one
  continuous mesh of the lattice quads cut 4 x 4 (WorldTerrain.RING0_SUB), each vertex at its quad's split height.
- Miniatures: `miniature_terraces()`: the realised rooms side by side are one plate at their median floor, no tilt, reaching over shared sides
  (surface.json `terraces`, 356, 223 of more than one room). Their edge is bordered as a room's (border_relief()).
- Borders (22): the crest sways BORDER_WANDER 1.4 over 5-6 units on top of its wander (it may cross the cell line, never run on it) and fades out
  2-6 units before a side's ends (no right angle at a corner); fins 66 -> 35. A closed side's natural accents are two rows, denser (RoomBands
  ACCENT_ROW, pitches), and no piece stands astride a face (on_a_face()).
- Paint (15, 20): where paths meet the most worn kind within 2.5 half widths holds (119's trails meet at the middle); the plate ground and the room
  tint read the cell through a fine warp and blend over 3 units (land_paint, world_terrain), the classes through a second warp.
- Docks (14): Placement.Spot.water / the WATER meta: LEVEL, SLOPE, STAND and EDGE never under the water + WATER_CLEAR 0.15; a waterfront's deck
  takes the highest reach within half a cell (GroundHeight.water_near(), WorldSurface.water_level_in()).
- Story: a room over a TUNNEL or CAVERN room of its own cell keeps its storey before any decision (`rock:<id>`; 745 over 545: no plate, floor 11.5).
- found: 761's cellar move (L-4) and house:mume:12052673's re-seat accepted; cave:fp:ef1d3f84db63's seat and the 297 other re-seats of the
  merged ways code left open (no entry for cave:116556 was proposed).

| measure | step4 release (832b5159) | bake3 release |
|---|---|---|
| fins / cones / blades / pillars | 66 / 0 / 467 / 5 | 35 / 0 / 239 / 5 |
| affinity / line faces in rooms | 1.05 / 2 | 1.43 / 4 (the slopes between plates straddle the line where the faces wandered off it) |
| GRID walked cliffs / over grade / corridor fins | 55 / 152 / 4 | 55 / 152 / 15 |
| water: reaches / steps / dry points beside water under its level | 918 / 611 / 44 | 919 / 715 / 50 |
Grid sha256 565d61fa35a9f4fb017784365f968a1aba93dbe994ac7ebc54160ffce0decceb (`storage/height-field/bake3/height_fine.bin`). `--verify` ok, `--check` ok
(14 statements held), sea_mask rerun, tests/test_world_bake.py 61 ok, test_water_bake.py ok; architecture_smoke ok, borders_smoke 1006 views 0 bad,
height_invariants golden accepted (55b8af9d7). under_bridge_smoke fails the same with step4's client on this world (5012's deck walk: 5.30 against 4.70).
Left: the lake point north of 8260 (452,-51, a bank point kept), affinity.

## height/bake4 (2026-10-18): water, rivers, bridges, piers
Branch `height/bake4` (step4 merged up to a5efeb42e). Files: `storage/height-field/bake4/` (`in/` the story-off inputs remade after the merge,
`in/inputs_release.pkl`, `logs/` (`release5.log` the release), `bin/` the trial scripts: `trial4.py` (the water stage alone on `ctx.pkl` +
`pre_water.npy`, the water rooms' middles checked), `dbg.py` / `dbg2.py` (which mask takes a point from the water), `lookpt.py` (labels round a
point), `falls_drawn.py` (WaterReaches.build_falls()'s tests on every fall of water.json), `height_fine.bin`).
- Rivers (1): one smooth line through the rooms' middles (Hermite, swayed between the middles, meandered), half widths by kind, banks wandered
  on four scales; levels fall in rapids between two NODE_HOLD stands, one fall where the drop is too big. Each step carries its own `way` and
  `across`; WaterReaches draws every across step (a step whose every lip chain turns off its way falls from the chain that turns least; a
  lip point whose foot is only on a diagonal falls toward it): 283 falls, 0 undrawn (falls_drawn.py). 110755 Twisting Silverlode: a fall
  8.7 high, drawn.
- Hand falls: `world_bake.hand_falls()` reads readings.json's hand waterfalls (top, foot by the exit; 12354's is its climb down) into the
  surface's inputs (`falls`); water_bake never joins the pair into one reach and `hand_fall_levels()` raises the top toward the reach above
  (HAND_RISE 0.5 at most) and lets the foot and every reach downstream down to HAND_FALL 1.6 under it. Glanduin: 2.36 over 0.76, a fall 1.6.
- Lakes (2): a lake's rooms are one flat body at its lowest floor; inside its own rooms the water is the land's master (carved to its bed)
  and its shore the blurred outline (Mirrormere: 16465 at 61.2 and 16466 at 65.3 in a lake at 55.75 were dry ground the swimmer floated
  over). Every swum room's middle (NODE_HOLD) is its own reach's water; a shallow's middle is waded SHORE_LEAST under it.
- Bridges, trails, docks (3-5): as in 1088f664f (water under every deck over a river, the slab, the ladder off the deck; corridors of land
  dry but at fords, bridges and water rooms' ways; docks' land at the shore). The dock's `deck` in water.json is now its planks' height
  (level + DOCK_OVER, as Placement.WATER_CLEAR stands them). water.json `vessels`; surface.json plates `deck` / `afloat`, which
  height_invariants and shape_checks leave out of the plate and ring checks as verify_fine() does.
- found: `RoomPositions.detached_moves_of()` leaves out the rooms heights.json put back on storey 0 (rule "storeys", no anchor: a found run
  with the story crashed on them); found_fresh_smoke lays the map out as `found bake-input` does (`apply_story = false`). Two re-seats
  accepted (cave:mume:5182530, compact:mume:5467596: their anchor 115325 on storey 0 by heights.json `storeys_dropped`).

| water check (release) | bake4 first release (f129d501) | bake4 release |
|---|---|---|
| falls / undrawn | 278 / 2 | 283 / 0 |
| shore on cell lines / straight shores | 16 / 404 | 20 / 350 |
| river breaks, bridges over rivers dry, planks near land, corridor points under water | 0 | 0 |
| plates off / floors off (height_invariants) | 9 / 38 | 0 / 0 |
Grid sha256 968861cb5bd4b42973f5860a465fd5c6e14ae2031a72e07f12abada24d591523 (`storage/height-field/bake4/height_fine.bin`). `--verify` ok,
`--check` ok (14 statements held), sea_mask rerun, test_world_bake.py 61 ok, test_water_bake.py ok; architecture_smoke, found_fresh_smoke,
under_bridge_smoke ok; falls_hand_smoke all but the gate view (6 of 25, step4's known red); height_invariants golden accepted (its own commit).
Left: 20 shore points on cell lines and 350 straight shore runs (water.json checks), the walked cliffs the lakes' carving adds where a way
between two of a lake's rooms crosses its bed (16466, 14742/14973).

## height/bake5 (2026-10-18): geometry round 1 (the walking regression, water in gorges, miniatures one ground, 8604's cheeks, E7/E22)
Branch `height/bake5` (from `height/step4` 7efe0761e, step4 merged up to 8533770a9: ways5 rounds 1-2). Files: `storage/height-field/bake5/`
(`inputs.sh`, `in/` the story-off inputs and `inputs_release.pkl`, `logs/` (`release.log`, `shape_*.txt`), `bin/` the trial scripts:
`trial5.py` (the surface from a dump into a world copy, the water floors applied first), `fincmp.py` (grid walk measures of two worlds pair by
pair), `line.py` / `cliffat.py` (a pair's walk), `leaks.py`, `wascii.py` / `nums.py` / `look.py` (ASCII looks), `height_fine.bin`).
- **Water and walks agree (one rule, the source of bake4's walking regression).** `water_bake.room_reaches()` is the one reach rule (lakes at
  their lowest floor, a river's stretch within SAME_LEVEL at its lowest, the hand's falls, and a reach never over a land room beside it:
  BANK_UNDER 0.1 when that takes it down by BANK_DROP_MOST 1.0 at most); `world_bake.water_floors()` stands every room of water no higher than
  its reach's level BEFORE the surface is solved (810 floors, the FLOW rooms let down after: 108), so plates, corridors and water agree
  (Mirrormere 16466 65.3 in a lake at 55.75, the Festering Lake 14742 63.3 at 53.4). Between two rooms of a river at different levels the
  levels follow the walked corridor's profile (`_walk_profile()`, cascades of WALK_STEP 0.5 a sample apart); one fall only where a room's
  name says so (FALL_NAMES) or the hand's falls. On a walked corridor's point the water lies only within WALK_WET 0.35 of its profile
  (WALK_SWIM 1.2 on a swum way; a steep swum way and a named fall's are the river's own; a room's middle and a river line's core always
  water), no levee rises on a walk (a bank just holds the water at need + 0.02), unblade keeps walks.
- **Shores off the cell lines**: the points beside a cell line stand LINE_PUSH 0.9 out of the shape near its edge; a lake's inner rect
  is the water's only 1.8 in from a line.
- **Miniatures one ground (E1, E3, E4, E10)**: `owned_cells()` owns every terrace (but over a realised cellar: `realised_over_cellars`); the
  game's `GroundHeight.land_holds()` then surfaces a miniature's open rooms (no plate, skirt, band), buildings keep their floor and the land
  is cut under them; a terrace's outline wanders in by TERRACE_WANDER 2.4 (out 0.5; shared sides reach past by the wander more);
  `RoomExits.keep_clear_of_buildings()` + TerrainDressing.add() keep a miniature room's dressing off its neighbours' buildings (4337).
  Check: `miniature_ground_smoke` one_ground().
- **8604's cheeks**: `door_area()` is a 'niche' area: its floor within a wandering half width, its cheeks and back leaning DOOR_LEAN 1.6 up
  to the face's top (were a rect's two vertical sides).
- E7 `house:119961`, E22 `house:mume:5844336`: display portal by hand (spaces.json, the user's words).

| measure (shape_checks, bake5 census) | bake3 | bake4 | bake5 release |
|---|---|---|---|
| GRID walked cliffs / corridor fins / over grade | 55 / 15 / 152 | 132 / 83 / 210 | 57 / 16 / 167 |
| fins / blades / pillars / cones | 35 / 239 / 5 / 0 | 36 / 275 / 7 / 0 | 33 / 261 / 8 / 0 |
| affinity / line faces in rooms | 1.43 / 4 | 1.38 / 2 | 1.36 / 0 |
| water: falls / shore on cell lines / straight shores / dry beside water / river breaks | - | 283 / 20 / 350 / 23 / 0 | 269 / 11 / 300 / 7 / 0 |
The cliffs over bake3's are big drops in one cell (the Dark Stream 9.4, River Isen 8.3, the Twisting Silverlode 8.7) and the named falls
(16444, 110837, 16426); 7760-7793 (14.95) is the misty-block knowledge area's edge (7793 Overgrown Ruins in its mask at 66.9, 7760 outside at
36.3), the story's, not the surface's. Over grade: land rooms down to rivers 0.40-0.45 on a 0.4 limit (the water rooms' floors lower).
Grid sha256 d31de17fed338461ba2d8fa0c69515085e93ffd69a13fa1f1a458abb53ac6871 (`storage/height-field/bake5/height_fine.bin`). --verify ok,
--check ok (14 statements held), sea_mask rerun (unchanged), test_world_bake.py 61 ok, test_water_bake.py 6 ok (the fall test now: cascades
along the walk, one fall where named).
found (writer): story-on run 0 entries, header settled (rules 0a9f29ab882e: the "rules changed" warning); the story-off run's 2 re-seats
(cave:mume:5182530, compact:mume:5467596) and the run after the bake's 8 stairwell re-seats (anchor spots moved to the middle: ways5's
"ways inside the stand", the code's, not this bake's) listed, not accepted.
Left: falls_not_across 3; water in the 8077 gorge still fills the corridor's straight trench between its walls (cascades now, finer steps);
the steep swum pairs; 14742's underwater room 103969 over the lake.
