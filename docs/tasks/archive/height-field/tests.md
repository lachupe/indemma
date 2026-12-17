# Height field step 5: tests consolidated (2026-10-17)

Branch `height/tests` (from `height/step4` 3e09aab0c; step4 merged again at df2623ab0 (R2), 0c4f40aa4 (review), 07baea1d1
(ways) and b083d7833 (surface2 release bake)). Plan: storage/height-field/AWAY-PLAN-2026-10-17.md step 5. Full speed, 8 jobs.

## The five invariant checks, both bake modes

| check | where | release (data/world) | quick |
|---|---|---|---|
| 1 shape (tools/shape_checks.py) | `height_invariants_smoke` | map tier | `@quick` (nightly) |
| 2 placement contract | `height_invariants_smoke` | map tier | `@quick` |
| 3 the eye | `rooms_eye_smoke` | map tier | `@quick` |
| 4 ways on the ground | `ways_ends_smoke` (from height/ways) | map tier | `@quick` |
| 5 height audit (tools/height_audit.py) | `height_invariants_smoke` | map tier | `@quick` |

- `tests/run_all.sh height_checks` runs all six runs. A run that names an `@quick` test first makes the quick bake
  current (`tools/height_quick_world.sh`, stamp = data/world/heights.json + world_bake.py + surface_bake.py + map; about
  5 minutes when stale, nothing otherwise). The `@quick` variants are in the nightly tier (variants run only when their
  tier is named), so `--tier=nightly` runs them too.
- `--bake=quick` (tiers.txt test argument) is read by `tests/test_support.gd` (`bake_mode`, set before any test's
  `_initialize()`): it sets `MUME_WORLD_FINE` to the quick bake, so the fine grid and heights.json are the quick bake's
  and every other file data/world's (plates and ownership are the same in both modes). A `MUME_WORLD_FINE` given from
  outside also names its mode, which is how a quick golden is accepted:
  `MUME_WORLD_FINE=$(git rev-parse --path-format=absolute --git-common-dir)/height-quick-world tests/accept_golden.sh height_invariants_smoke "why"`.
- The quick bake is `world_bake.py --surface quick` with data/world's recipe (settle_input.gd and arrow_census.gd with
  the story off, `--settle --census --story-passes 3`), in the common git dir's `height-quick-world/`. Its floors equal
  the release's but for 8 rooms the rivers' drain lets down by its own amount per mode (115324 0.34, 8290 0.25, the rest
  under 0.05); the script fails over 50 such rooms or over 0.5.
- `tools/height_invariants.py CENSUS --world=DIR [--compare=OTHER] [--map=MAP] [--json=FILE]` is the report;
  `tools/arrow_census.gd` gained a static `make()` so the smoke makes its census in its own process.

`height_invariants_smoke` holds:
- plain checks (whatever the map does): every plate's floor exact (0.05) at its centre; every room the client stands on
  the world's land (world frame, not realised) and the bake plated reads its drawn floor on the grid under its middle
  (0.06); quick and release agree (shape_checks' placement contract: plates exact in both, corridors within 0.1);
- golden `tests/golden/height_invariants_<mode>.json`: the shape counts, each plain way over a storey of the Misty block
  and the Redhorn Pass (said / UNSAID), and the plates whose stand ring (radius 3 on 8 bearings: the mobs' ring 1, the
  props' slots) is off their plane by more than 0.3.

## Tests changed and why

| test | change | why |
|---|---|---|
| ground_height_smoke | "cell middle within 3 of the coarse cell mean" printed, not held | pinned the flat block filling its cell; with plates a cut may cross the cell. The middle is held to floor_of() in the same test and map-wide by height_invariants. |
| world_surface_smoke | LAID_CELLS glacier-caves 1 -> 0 | a stale count: none of the glacier caves' cells is laid since the layout batch re-bake (MAPEDIT.53-59, 310a2a236); 0 is the aim. |
| side_kinds_smoke | runs with MUME_SURFACE=off | the side kinds' band bodies are retired in owned cells (R2): every kind read "no band", the gates lost their fence band. Checked on the build without the surface until R5's dressing, as R2 did for band_line_smoke. |
| redhorn_pass_smoke | a fall with nobody across reads its drop off the land (lowest at() 4-12 out); 15161's scree band held only outside owned cells | the drop was read to "the room across", none since the surface (the cut is the land's); the scree band is a retired piece (R5). |
| road_up_mountain_cliff_smoke | the face-slab checks replaced by the land's step: floors at the middles, no climb going down (1.0), a cliff on the line (slope 1.0) | faces on cell lines are not built for world rooms since step 2b (render.md: the cliff is the land's cut); it failed on `<null>` faces with the surface on and off. |
| rooms_eye_smoke | the golden named by bake mode (rooms_eye / rooms_eye_quick) | the quick variant. |
| test_support.gd | `bake_mode`, `--bake=quick` | the quick variants. |
| ways_ends_smoke | in (step4's, from height/ways) | check 4. |
| tiers.txt, run_all.sh | the checks and their quick variants; `height_checks` | the wiring. |

Goldens: see the accept commits (each its own commit with its reason).

Goldens accepted (each its own commit, the reason in the message): rooms_eye (99 -> 6: the rock retired in owned
cells; 8107 new, the Goblin-town back door's cave rock), rooms_eye_quick (7: the release's 6 and 8099),
height_invariants_release and height_invariants_quick (first records).

## Numbers (surface2 release bake, height_fine 1716968c; quick bake 96bd7557)

| measure | release | quick |
|---|---|---|
| plates off at the centre / checked | 0 / 20775 | 0 / 20775 |
| census floors off the grid / checked | 0 / 20030 | 0 / 20030 |
| quick vs release contract (plates, corridors 32302) | 0 | 0 |
| stand ring off its plane > 0.3 (of 20527; 391 squeezed left out) | 305 | 895 |
| height audit Misty / Redhorn (unsaid) | 97 (43) / 29 (23) | same |
| grid walked cliffs / over grade / corridor fins / fins | 36 / 128 / 4 / 4 | 37 / 126 / 6 / 6 |
| cell-line affinity ratio / line faces in rooms | 1.59 / 3 | 1.58 / 3 |
| eye IN_ROCK (Misty) | 6 | 7 |
| ways ends off / aim off / twice (sample) | within ways_ends_ruled | same |

The stand ring is the new finding: the plates hold their floor at the centre exactly, but on 305 (release) the ring at
radius 3 is off the plane by more than 0.3 (worst 8260 the hand summit, 118735/118734 by the ravine bridge, 13671,
115327, the Deep Valley rim 7821-7856): the mobs' ring 1 and the props' slots stand off the plate there. The quick
solve leaves three times as many.

## The gate (quick_gate's list against origin/main, run by run_all.sh --jobs=8 --no-cache)

Before (3e09aab0c, 43 tests): 33 pass. After (this branch, 50 tests, after the accepts): 40 pass; the six height-check
runs pass (height_checks: 6 of 6).

| failing | cause | kind |
|---|---|---|
| editor_smoke | main's (Put back / left side) | known |
| terrain_smoke | main's (R2c mask, course 1384/1375) | known |
| Python test_place_reading angmar-12994237 | main's (Angmar's accepted found entries) | known |
| layout_pipeline_smoke | the fingerprint differs between two loads (and with the ways worked ahead / by relayout()); fails on height/step4's own tip (934ce7982) too, passed at 3e09aab0c: came with the ways or surface2 merge, not bisected | real, step4 |
| profiles_smoke | SCRIPT ERROR: 'mode' on ProfileScreen; fails on step4's tip too (main's FEAT.9 merge) | real, main merge |
| ground_audit_smoke class f | bridge decks 96263 A Slender Bridge and 3184 Brandywine Bridge: the figure stands 2.0 over the drawn ground; since step4 round 3 (decks at the higher bank's floor, 47ac611fb), with the surface on and off | real, client deck height |
| under_bridge_smoke | 5012: down again the player stays at 2.10 in the river at 1.70 (same round 3 deck change); on and off | real, client |
| camera_keep_out_smoke | 15262: the camera's line crosses 15265 Bridge in the Pass's TerrainSurface (a bridge deck, kept), a mesh the rig does not class (10 of 144 poses) | real, rig classes |
| redhorn_pass_smoke | 15161's boulder gone (0 props; there before R2: plate slot clipping?); 15162's pieces hang 3.9-8.5 and 15158's exit sign 0.95 over anything solid; 15257's door heap 0.36 over; 15254's ground 8.5 under its floor at the fall's cell line. The 15270 fall now passes (read off the land) | real (R2 clip, old pieces on the new land; Redhorn is R7's) |
| side_kinds_smoke | sea cliff 256 west not built: 256's overlay has the sea edge, but SeaCliffs.applies() wants a whole side and the side is built in pieces (two piece nodes under its wall group) since the surface bake; passed on step4 at 04:38. And cliff 262 north is drawn "rock/" (new with the regenerated readings_sides / new land; not in LEFT_TO_ANOTHER_BAND) | real |
| road_up_mountain_cliff_smoke | (rewritten) the land from 7637 to the river 105092 falls to 56.2, climbs a ridge to 71.0, then drops to 49.4: a trench and a fin between a road and its river; 7637 to 7636 holds | real, surface |

Passing now that failed before: world_surface, ground_height (pins retired), rules_build and facing_ways (fixed on
step4 by review2 and surface2), the 15270 fall in redhorn_pass.
