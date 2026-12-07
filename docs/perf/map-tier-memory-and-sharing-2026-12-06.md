---
status: current
checked: 2026-12-06
---
# Map tier: why a Godot test needs 10-12 GB, and how map tests can share one Godot

Goal 4 of [goals](../plan/goals.md), the user, 2026-12-06: "a) godot reused during map tier tests b) find out why godot needs 11 Gb for godot tests during map tier tests".
Tickets: [PERF.57](../tasks/backlog/perf/PERF.57.md), [PERF.58](../tasks/backlog/perf/PERF.58.md), [PERF.59](../tasks/backlog/perf/PERF.59.md); PERF.51 part B item 8 is narrowed to them.

Sources: arch slot log (godot-slots/runs.log, passed runs since 2026-11-20, 164 map tests; median of each test's peak and seconds), the
laptop's startup.jsonl of a headless test (phases below), arch's INDEMMA_MEM_LEDGER run of ground_model_smoke (storage/perf/2-memory/LEDGER-ground_model_smoke-2026-12-06.md),
PERF.2's notes (storage/perf/2-memory/NOTES.md), and two trial runs of map tests under tests/shared_runner.gd on the laptop (below).

## (b) Where the memory goes: one table

A headless map test Godot is the sum of: the engine, one world load, what the test builds on it, and what the test's own rebuilds leave behind.

| layer | MB (rss, step) | tests | owner / allocation | removable at the source? |
|---|---|---|---|---|
| engine, project, autoloads | 860 | every one | scripts, kits, autoloads (static 650) | inherent |
| load.map: parse of 30,035 rooms | +980 | every map test | MapCatalogue.rooms (341 MB as Dictionaries) plus parse garbage | partly: a compact room record is FEAT work; the parse is shared per process already (INDEMMA_SHARE_PARSE) |
| load.overlay | +384 | every map test | MapOverlay (_features.rooms 97, base 83, found 24 ...) | partly: PERF.51 compiled overlay (done); records stay |
| place..ground (layout stages) | +97 | every map test | layout, derived, ground | inherent (small) |
| load.seat | +777 | tests that run the loader's "seat" step (all but the pure made-up ones) | Storeys.prepare_vertical caches | candidate: seat the spaces on demand, not for the whole map (to measure) |
| load.edges | **+1970** | every test that loads the world through the game's loader (the ~90 app tests, and layout tests with edges) | edges.var parse (+1.0 GB static for sections the game never reads, 0.45 GB parse garbage kept by the loader thread's arena) and the EdgeWays table (721 MB as EdgeWay objects) | **yes**: PERF.2 / feat/baked-layout (records decoded on demand from per-edge bytes: 68 MB instead of 721; the twin without "sides"/frames/houses; malloc_trim after the load: -0.7 GB on arch, -4 GB on the laptop) |
| load.commit, view, horizon, mask, rooms, distant | +210 +230 +850 | app tests (begin_load): world window, distant map | built rooms, frames, meshes; headless the dummy renderer keeps every mesh surface and every texture Image in RAM (+0.5 GB over a GPU run) | partly: the light load for one-room tests (PERF.51 item 7) skips view/horizon/distant (-1.1 GB, -11 s); the dummy copies are the engine's |
| room buffer (MemoryBudget) | up to 8 GB ceiling, sized from free RAM | app tests | kept rooms; sized "as the player's game" in every test Godot, so the same test peaks 8.4 / 11.4 / 9.7 GB by what is free at the time | **yes**: a fixed small ceiling for test Godots (PERF.57) |
| the test's own sweeps | +940 (ground_model) | tests that do work on the world | tests' own structures | per test |
| **re-layouts** | **+5000** | ground_model_smoke (9 re-lays: 8.2, 9.5, 10.7 ... 11.3 GB peak), found_equivalence_smoke (2-3 whole LayoutResults by design), adopt_overlay_smoke (14.9 GB), layout_pipeline_smoke (4 loads, 11 re-lays), local_spaces_smoke (12 apps) | two layouts alive during each re-lay (+75k objects, ~0.9 GB static), and the allocator never returns the freed pages (rss never falls) | **yes**: free the old layout before the next re-lay, malloc_trim after each, or re-lay a small map (PERF.58) |

Reading by test class (arch, median of passed runs; 164 map tests, 8,192 s of Godot time summed):

| class | tests | peak | seconds each | what it is |
|---|---|---|---|---|
| made-up or no world (combat, spell, animation, fx ...) | ~25 | 0.85-1.0 GB | 7-120 | engine only; they are in the map tier by habit, not need |
| world data only (LayoutPipeline.load, no window) | ~25 | 3.0-4.0 GB | 12-33 | map + overlay + layout + seat |
| world with edges, no window | ~12 | 4.6-6.3 GB | 15-60 | the same plus edges |
| app tests (begin_load: explorer, window, distant) | ~90 | 5.0-8.0 GB | 15-190 | the whole world, one view |
| re-lay, multi-world | ~9 | 8.5-14.9 GB | 50-535 | two or more worlds in one Godot |

Answer in one sentence: a world costs about 5.3 GB (2.0 of it the edge table's load), a window on it about 1 GB more, and what takes a test to 10-12 GB is
its own re-layouts or second world on top, which the allocator does not give back; the machine's free RAM then moves the room buffer, so the number is not even stable.
Inherent: engine, catalogue, overlay, layout, the dummy renderer's copies (~3.3 GB). Removable at the source: edge table and its parse (~1.5-2 GB, PERF.2), the room buffer's
sizing (up to several GB, PERF.57), the re-lays' double layouts and unreturned heap (~5 GB in 5-9 tests, PERF.58), the window for one-room tests (~1 GB, PERF.51 item 7).

## (a) What stops map tests from sharing one Godot

The runner is already almost enough. Facts:

1. Only `run_all.sh` stops it: `shared_of()` pools a test only when its tiers.txt tier is `fast`. Nothing in tests/shared_runner.gd knows tiers.
2. The world's biggest static is already shared: LayoutPipeline's parsed-map cache (`INDEMMA_SHARE_PARSE`, set by tests/test_support.gd), read-only, so a test that mutates the shared catalogue fails at once instead of poisoning the next test. The compiled overlay (PERF.51) is merged once per process.
3. Everything else a world load builds (layout, surface, edges, vertical, ground) is per test and lives on the test's own nodes; the runner frees the root's children after each test, so it goes with them.
4. What can leak between tests is statics: 164 `static var` in 70 files, of which the runner restores 9 (STATICS) and the rest are caches that are "made the same again" by design (tests/test_shared_statics.py checks the 9 name real vars).
5. Per-test arguments: map tests take `--map=` only (the runner passes it), a few take `--seed`/`--visits`; those with their own arguments or timeouts (`timeout=`, `serial`, `idle`, variants) stay alone as in the fast tier.

Trial on the laptop (2026-12-06, one Godot each, through godot_slot.sh, main 0c410979e):

| trial | tests | result |
|---|---|---|
| layout-only map tests in one runner | front_stairs, big_places, rectangles, road_facts | all four pass (20, 22, 33, 28 s), peak 3.9 GB (alone each 3.0), the compiled overlay merged once |
| app map tests in one runner | context_menu, character_sheet, exit_teardown, discovery_city_edges | all four pass (44, 33, 36, 36 s), peak 6.8 GB (alone 5.7-5.8 each), one engine start |

So the first step needs no new mechanism, only the pooling rule and a memory rule. What it saves is the engine start and script compile (16-20 s on the laptop's cold run, ~8-10 s on arch), the map parse (2 s) and the overlay merge, once per group instead of once per test; each app test still lays out its own world (the 22 s of place..edges), which is what a second step would share.

## The smallest rule

**Rule 1 (PERF.57): a map test runs in a shared Godot unless its tiers.txt line says `own`, `serial`, `idle`, or it is a variant.** The same rule as the fast tier, with:
- groups packed by median peak, not only by seconds: a group's sum of peaks (the world once, each test's own beyond it) stays under the slot's charge; one group per slot, two on the laptop, three on arch;
- the room-buffer ceiling set to a fixed small value in every test Godot, not sized from free RAM;
- an `own` list written by measurement, not by hand: the tests whose peak is over 9 GB (map_smoke, local_spaces, found_equivalence, ground_model, adopt_overlay, found_live_area, instance_cache, ceilings, buildings, layout_pipeline) run `own` until PERF.58 lowers them, and any test the runner reports as leaking objects past its allowance in tests/leaks.txt or failing only when pooled is marked `own` by the same measurement, not left to a person.
- the runner prints the process's rss after each test (a column of the `@@shared end` line), and a group stops and restarts its Godot when rss passes the group's cap (the runner already restarts after a test that quits).

**Rule 2 (PERF.59, only after Rule 1's number is in): a read-only world product.** A test whose header says `# world: readonly` (a layout or app test that does not re-lay, commit an edit, or mutate the catalogue, overlay or layout) gets the LayoutResult of the process's one load, held read-only like the parsed map (the same make_read_only guard, so a mutation fails at once). The loader returns the held product instead of running place..edges again. The 22 s world build is then paid once per Godot, not once per test. Tests that mutate stay on Rule 1.

## Expected numbers (estimates from the arch records; each landing replaces its row with the measured figure)

Record of the last map tier: 165 tests, 149 passed, 79 min wall (arch, 1-2 Godots at a time, memory-bound). Summed median Godot time 136 min.

| step | loads of the world | engine starts | Godot minutes saved (of 136) | wall (2 Godots, was 79 min) |
|---|---|---|---|---|
| today | ~175 (one per test, 10 tests load twice or more) | ~165 | | 79 |
| Rule 1 | ~140 (the app tests still build their own) | ~10 groups + the `own` list (~12) | ~25-30 (165 starts x 10 s less ~12 groups) | ~55-60 |
| Rule 1 + PERF.58 (own list shrinks, rebuild memory) | ~140 | ~10 | the same, and 2 Godots become 3 on arch (peaks fit) | ~45 |
| Rule 1 + Rule 2 | ~25 (one per group, plus the mutating tests) | ~10 | another ~28 (140 loads x ~12 s) | ~35-40, bounded below by the longest tests (placement_contract 534 s, float 346, ground_model 316, instance_cache 290) |

Honest limit: this brings the map tier from 79 to roughly 35-40 minutes, not to one minute. The goal's "tests in a minute" is the fast and scene tiers (a light load, PERF.51 item 7, ~11 s per one-room test) plus a map tier that no gate needs whole: pick_tests selects the map tests a change touches, and the full tier belongs to the nightly run.

## Risks and checks

- A pooled test that passes alone and fails pooled is a leak between tests: the runner's report names it, and it is marked `own` with the ticket for its cause (never a retry).
- The dummy renderer keeps meshes of freed nodes only while they are referenced: the trial's rss growth over 4 app tests was +1.0-1.1 GB, not +5 GB, so frees work; the cap-restart bounds the rest.
- Rule 2's guard is the existing read-only catalogue trick; a contract test (PERF.59) loads two `world: readonly` tests in one runner and checks the second's world is the first's object.
