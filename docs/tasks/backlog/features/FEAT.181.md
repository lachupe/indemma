---
id: "FEAT.181"
kind: "feature"
status: "open"
priority: "P2"
area: "tests/speed"
renamed_from: []
owner: "unassigned"
---

# FEAT.181 — The map tier faster: less start-up per test, longest tests first

## Goal and scope

The map tier (148 tests) takes about 19 min on a free machine. Measured 2026-11-01 (storage/bake-speed-2026-11-01/PLAN.md
section 4, from storage/tmp/indemma-tests-1274021/): each test pays about 10-13 s to start, about 30% of all test time,
while loading the map itself takes only 0.65-1 s. The user asked for speed first (FEAT.133's bake speed plan).

- Cache the layout the tests build at start, so a test's start-up drops to the engine start plus a read.
- Start the longest tests first (from the last run's times) so the run does not end on one long test.

### Added 2026-11-05 (the user: "ticket it", after a 37 min gate and an out-of-memory crash on the desktop)

Survey of all 147 map tests: storage/map-tier-2026-11-05/MAP-TIER.md (what each checks, why, seconds, parallel safety).
FIX.372 gate 3: 6554 test-seconds, 1254 s wall, about 5 at once; median 29 s; 13 tests of 100 s or more take 31%.

- **Memory sets the slots, not the cores.** A map-tier Godot takes 4-9 GB on today's world, not the 1.5-2 GB
  `tools/godot_slot.sh` assumes (GODOT_SLOT_MEM_GB 6 free). Two gates at once (12 slots) ran the desktop out of memory
  on 2026-11-05 17:56: the kernel killed the coordinator's terminal; six tests ran 4-5x slower (found_equivalence
  138 to 524 s). Admit a Godot by its expected size (the last run's peak per test) against MemAvailable, and let one
  gate's map tier at a time hold the map slots.
- **Eight tests open no map** (combat, rider_combat, save_thread, animation, animation_people, animation_hands,
  animation_floor, animation_lab; 442 s): move them to the fast tier's shared runner, or a no-map tier beside it.
- **Made-up-map halves:** about 45 map tests also have a part on a made-up map; split those parts into the fast tier.
- **Overlaps to merge** (survey, "Overlap candidates"): the ten ways-up-and-down tests (~512 s), the found-layer three,
  the edge-ownership three, cliff_side_agreement with water_level_agreement, terrain_smoke's repeats of ground_edges
  and under_bridge.
- **One loaded world for many tests,** like tests/shared_runner.gd for the fast tier; first check that a map-loaded
  explorer can be reset between tests.
- **The gate bakes again what was baked.** `tools/quick_gate.sh --auto` runs a trial bake (about 11-15 min) whenever bake
  code changed, even when a bake of the same bake code and inputs already exists (FIX.372 gates 3 and 4). Reuse a trial
  bake whose inputs digest matches.

### Done 2026-11-05 (the user, from the survey's numbering)

- Removed guild_keeper_drawn_smoke (#31, 57 s; FIX.37's replayed live capture) and its two fixtures, used by no other test.
- Parked (run by name only; reason beside each line in tests/tiers.txt): overlay_provenance_smoke (#4, 173 s) and
  editor_smoke (#6, 165 s), the room editor; animation_people_smoke (#18, 78 s). Together 473 test-seconds out of the
  map tier.
- Parked too (the user, second list): seat_vertical (#32, 56 s), upper_storey_town (#33, 56 s, a known red on main),
  segments (#34, 56 s), room_moves (#41, 44 s), camera_edge (#58, 34 s), overlay_keys (#142, 13 s), map_report (#26, 60 s): 319 test-seconds.

### Measured 2026-11-08: one loaded world for many map tests, dropped

Branch feat/181-shared-map (ThinkPad, 11-05/06) packed the map tests into lists run by tests/shared_runner.gd, a list's
Godot restarting above MAP_RUNNER_MB resident. Measured on arch on the branch with main merged in (c69f232e1), --jobs=3,
--no-cache (storage/tmp/feat181):

- Each test in a Godot of its own: all 139 map tests in 2057 s wall, 5810 test-seconds.
- Shared, MAP_RUNNER_MB=7000: stopped after 66 tests (1341 s). Those 66 took 3635 test-seconds against 3951: 8% less,
  about 2.6 min wall over the whole tier, under the 3 min the acceptance asks.
- A map Godot holds about 6 GB (median) after a test, so the 7000 MB cap ended it 32 times in 66 tests: about every
  second test pays the start again. Free memory fell to 0.66 GB (85 s under 3 GB) against 4.9 GB unshared; adopt_overlay
  left one at 9.9 GB. A higher cap trades the small gain for running the machine out of memory.
- Verdicts the same in both runs.

Kept from the branch (fix/181-shared-guards): the fast tier's shared runner resets the statics where their scripts now
declare them (three were reset nowhere since they moved), tests/test_shared_statics.py holds it;
tests/test_smokes_end_test.py (a smoke ends through end_test(), never quit()); a test listed twice in tiers.txt has one tier.

Still open: memory admission across gates (Godots wait for memory), the eight no-map tests out of the map tier, the
made-up-map halves into the fast tier, the overlap merges, reusing a matching trial bake. Sharing map Godots would pay
only once a map test's resident memory after it is far below today's ~6 GB.

## Acceptance

- The same tests (moved ones keep their verdicts in their new tier); the map tier 3-6 min faster on a free machine,
  measured before and after.
- Two gates at once cannot run the machine out of memory: Godots wait for memory instead.
- A gate with an existing matching trial bake does not bake again.

## Validation

- Two map tiers of the same tree, before and after, at the same --jobs; the per-test start-up seconds in the log.
- Two gates started together on the desktop: MemAvailable stays above the floor, no OOM line in the kernel log.
