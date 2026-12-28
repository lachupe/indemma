---
status: current
checked: 2026-12-21
---
# Testing and tools

How Indemma is checked: the headless smoke tests and their base, the tiers, how a change's tests are picked, the
quick gate a session runs before handing over, the background verifier, landing, the result cache, and the
measuring tools: captures, probes, the map report and the audits. Code structure is in [architecture.md](architecture.md).

## Choosing a check

| Goal | Entry point | What a pass establishes |
|---|---|---|
| Check an edit | `tools/quick_gate.sh` | File checks, direct Python tests and focused Godot checks while working. Before handover run it once with `--landing`. Use `--add-test=NAME` to extend it. |
| Exercise one behaviour | `tests/run_all.sh NAME_smoke test_example.py` | Just the named scripts or modules. A named Python run cannot supply a cached pass or a duration for the aggregate suite. |
| Catch bad inputs before a package bake | `tools/preflight.sh` after sync, applied specs and found refresh | Committed inputs, map binding, input guards, applied specs and the side probe where available. Inspect the probe log for a skip. |
| Check a merged package | Coordinator's `tools/land.sh --gate --bake` | With a required bake, selected fast Godot tests and Python without `# reads: world` run before it. Steps 3y (edges), 7y (land), 7sy (sides), 7ky (caves) and 8y (ways and layout) check what is finished and stop the bake there, step 10 the rest (all `bake/tools/verify.py`) on the actual release, including file hashes, grid sizes, door and floor alignment, water and props. The after phase runs selected non-fast Godot tests and declared Python world readers. Without a bake the gate runs once. |
| Exercise the broad suites | `tests/run_all.sh --tier=fast` or `--tier=map` | Fast includes the regular Python suite, which can read the world. Map exercises real loading, traversal, geometry and drawing. The full verifier is a separate overnight or requested run. |
| Measure performance | `tools/perf_quick.sh`, `tools/perf_tour.sh` | Compare the same route, build and machine. A smoke should fail for wrong work, lost state or leaked resources. Use idle timing warnings for noisy wall time. |
| Check expensive or special cases | Explicit nightly, capture or live tier | Extended sampling and stress, a real renderer, or a connected session. Check machine and user permissions first. |

### Inventory and costs

Run `python3 tools/test_inventory.py` for current totals by goal and slow examples. Redirect
`python3 tools/test_inventory.py --csv` to a scratch file for the individual modules, scripts and variants.
The split column applies **only to selected checks**. The preflight column explains the separate package selection.
Named methods, guard patterns and direct code uses are navigation aids. Inline assertions, dynamic dispatch and
fixtures can exercise more. Blank times mean no local observation. The last seconds in the shared Git directory
can predate an edit, include slot waits or reflect a different machine load. Parallel workers and shared Godots
make summing these times misleading. Compare actual wall time in `test-runs.log` and inspect the run's
`results.txt`, Python `times.txt` and per-test logs.

On 2026-12-15 there were 717 Godot scripts plus 14 variants, 728 Python modules under tests (11 outside
the aggregate), two standalone Python tool tests and four JavaScript files invoked through Python when Node is
available. The two renderer-only base scripts remain addressable by name. The capture tier runs their variants.
Retired readings, probes and the release workflow's artifact checks are outside these suites.

Measured during the 2026-12-15 cleanup on arch:

- The main map run at `2133fd5f96` took 2,393 s with four jobs. It reported 151 passes and 17 failures.
  The last full verifier result was from December 9. Always check the tested revision before comparing failures.
- Package Python preflight went from 137 to 113 modules. All 113 ran in 44 s with six workers.
  A warm-read audit alone had previously recorded 241 s. It still runs on relevant changes and in the regular suite.
  This measures the new Python batch, not a complete package or a paired wall-time saving.
- Six unittest hierarchies inherited 89 test executions twice. Sharing setup without inheriting tests brought
  `test_step_folders.py` from 138 cases in 31 s to 102 in 25 s. A selector run over the same diff returned
  198 Python modules in 26.5 s cold and 2.0 s warm.
- Placement previously recorded 624 s. The map check keeps the Misty block and samples ten seeded distant
  rooms instead of fifty. `placement_contract_smoke@full` samples 300. The first cleanup gate measured 137 s for 942 placements at 22 stops including 12 in the block. The numbers
  come from different runs. The smaller sample can miss isolated defects. The local-spaces check used to have two identical nightly invocations. One run recorded 164 s.
- A count can show that a test exercised its input. Prefer a complete key comparison, explicit examples,
  or an invariant over a moving map total. Justified pits and natural face counts warn under
  [ADR 0518](../adr/0518-tests-guard-rules-counts-only-report-and-a-ratchet-rises-only-by-the-u.md). Unexplained pits fail. Other limits in
  `data/count_bands.json` still have hard bands, including defect ceilings, large water loss and missing props.

### Diagnosing a slow gate

Compare the Python batches in `python-runner.log` with the Godot wall time in `run_all.log`.
The two run concurrently. Set `OUT` to the run directory printed on the verdict line.
Sort `$OUT/python/times.txt` by descending seconds and check `$OUT/tests/results.txt` for slot waits.
Replay the selection with
`python3 tools/gate_lists.py --mode=quick --kind=python --files-from="$OUT/changed.txt"` (or `--mode=land` for landing).

On 2026-12-15 the 90-file test cleanup at `0aa2571f50` selected 259 Python modules, including 42 edited
modules. Python took 290 s over two batches and Godot 264 s within a 307 s gate. A diagnostic subset of
187 Python modules and nine Godot checks gave feedback in 60 s. It omitted 17 edited Python modules,
architecture and the map checks that exposed the mine cart clearance failure. It cannot certify a handover.
Under [ADR 0513](../adr/0513-three-fixed-test-lists-quick-while-working-land-before-hand-over-full.md)
a replay of the same paths took 52 s without pass reuse. The worker ran 42 Python modules and nine Godot
checks. A repeat under contention took 217 s including 93 s waiting to start the compiler. A cart rotation
now gets a map-free geometry check. See PERF.119 for the individual timings.

For the slowest Python module, `test_warm_read_back`, keep the small map's sky and readings local to
the fixture. Each edit starts from a copy of the prepared store. The cold and warm replay checks still
use successive runs against the same store.

### Maintaining selection

Declare the tier on the first line of a smoke and run `python3 tools/tiers.py --write`, then `--check`.
Keep variants in `tests/tiers.txt`. Duplicate names, missing scripts and unknown tiers fail the check.
For Python, maintain the explicit fixed lists `tests/quick_tests.txt` and `tests/land_tests.txt`
(`tools/gate_lists.py --check` validates syntax, scopes, duplicates, headers and tiers).
Use `# reads: world` for baked outputs, `# runs: godot` for slot-taking modules and `# preflight: change-only`
for tool tests that mention data in a fixture or perform an expensive audit. That last directive only removes
the unconditional preflight run. The full Python suite (`python_unittests`) runs in the verifier.
When a bake follows, the preflight runs every module that needs no baked world (`tools/preflight.py modules --bake`).
The scopes `slot`, `landing`, `gates` and `hand` name the scripts whose change picks a tool's own test
(`SCOPE_FILES` in `tools/gate_lists.py`).

## File map

| Path | Role |
|---|---|
| `tests/*_smoke.gd` | Headless Godot tests, one script each, all `extends "res://tests/test_support.gd"` |
| `tests/test_support.gd` | The tests' base: verdict, watchdog, waits, timing checks, the live-overlay guard |
| `tests/tiers.txt` | Each test's tier and run words (`serial`, `idle`, `own`, `timeout=`) |
| `tests/leaks.txt` | Per-test allowance of objects alive at exit (default 50) |
| `tests/map_source.gd` | The map and the overlay a map test uses: shipped layers or a `tests/fixtures/` overlay |
| `tests/run_all.sh` | Runs tests through the slots and the result cache; writes logs and `results.txt` |
| `tests/shared_runner.gd`, `tests/shared_split.py` | Many fast tests in one Godot, and their logs split back |
| `tests/test_*.py` | Python unittests (`python_unittests`): every module, none left out |
| `run.sh` | Starts Godot for the game, a test or a tool; `--quiet` |
| `map.conf` | The default map is the tracked seed in `data/map/`. `MUME_MAP` can select another seed folder |
| `tools/godot_slot.sh` | The machine's Godot slots: one limit for every session |
| `tools/quick_gate.sh` | Feedback while working; with `--landing`, once, the hand-over gate (reads `tests/quick_tests.txt` / `tests/land_tests.txt`) |
| `tools/gate_lists.py` | Selects scoped tests from `tests/quick_tests.txt` and `tests/land_tests.txt` (`--check` validates them) |
| `tools/pick_tests.py` | Godot test coverage/index, strace dep recording, and sparse-checkout import closure |
| `tools/pick_tests.py --covers=src/x.gd` / `--index` | The smokes that exercise a file (recorded opens, else static graph); `--index [--out=PATH]` prints the tests index (generated on demand, not committed; `--index --durations` prints tier and last seconds). `tools/test_cache.py --slowest=N` lists the slowest tests |
| `tools/test_cache.py` | The shared pass cache |
| `tools/verifier.sh` | The background loop that verifies each new head of main |
| `tools/land.sh`, `tools/claim.sh` | Landing on main (the integrator's), and advisory file claims |
| `tools/worktree_setup.sh` | Readies a worktree: import cache, town pack link, store files, native libraries |
| `tools/project_audit.py` | Read-only inventory: line counts, duplicates, tiers, broken Markdown links |
| `tools/task_index.py` | The task records' list, show, new, rebuild and check |
| `tools/map_report.gd`, `tools/edit/map_measures.gd` | The map report |
| `tools/capture_console.gd`, `tools/verify_capture.sh`, `tools/batch_captures.sh`, `tools/capture_diff.py` | Off-screen pictures and their comparison |
| `tools/land_signatures.gd`, `tools/room_signatures.gd` | Before/after equivalence checks of a layout or a build |
| `tools/layout_reference_dump.gd`, `tools/layout_compare.py` | A layout rework's check: dump the drawn layout (`tools/godot_slot.sh ./run.sh --headless --script tools/layout_reference_dump.gd -- --map=$(tools/store_paths.py map) --out=PATH`), then `tools/layout_compare.py REFERENCE PATH --csv=OUT.csv` lists every room and space moved, restoreyed, rescaled or redisplayed, by place, largest first; the reference of 2026-12-06 (tag `layout-before-split-20261206`) is in `keep/layout-snapshot-20261206/` |
| `tools/*_probe.gd`, `tools/perf_probe.gd` | Headless measurements, one line per measure |
| `tools/*_capture.gd`, `tools/*_report.gd`, `tools/height_audit.py` | Area-specific pictures, reports and audits |

## Smoke tests and test_support

A test is a `SceneTree` script run headless:
`./run.sh --headless --script tests/NAME_smoke.gd [-- --map=PATH]`. A map test has no default map in its own
arguments: `tests/run_all.sh` passes `map.conf`'s.

`tests/test_support.gd` decides the verdict at `_finalize()`, so a later `quit(0)` cannot undo a failure. A test
fails when any of these holds:
1. `failed` is set (by `check()`) or `failures` is non-empty;
2. a SCRIPT ERROR was logged while it ran (a failed `assert()`, a script that does not parse);
3. no check ran (`checks_run` is 0); a test with nothing to check on purpose calls `skip(reason)`;
4. an `await_until()` ran out, or the watchdog's deadline passed (a little under run.sh's `INDEMMA_TIMEOUT`);
5. the explorer under the root holds an overlay read from the live `data/world_overlay.json` (`_live_overlay_held()`).

A plain `push_error` does not fail a test. A test ends with `end_test(code)`, not `quit()`, so the shared runner can
go on to the next. Other helpers: `await_frames_until()`, `timing_check()` (skips with "SKIPPED: machine busy"
under load), `fast_rooms_off()`, `test_path()`. `tests/overlay_source_smoke.gd` (fast) fails any test that names the
live overlay.

A test whose second line is `# world: readonly` (PERF.59) declares that it only reads the world it loads. It loads
through `tests/readonly_world.gd` (`ReadonlyWorld.laid(map_path)`: the shipped layers, laid out by the bake's
pipeline and committed), which holds that world for the process: the next such test in the same Godot gets the same
`LayoutResult` and lays nothing out. The held world is guarded: a write to its overlay's tables
(`set_room_entry()`, `set_space_entry()`) or to its catalogue's is a SCRIPT ERROR at once, and the base compares its
fingerprint at the end of every such test (a room, a space or a height moved, the map laid out again), fails that
test where it changed and drops the world. A test that moves, edits or lays out again carries no such line and loads
its own; the first test without the line lets the held world go. `tests/run_all.sh` runs the read-only map tests of a run in one list
(`shared-map-world.txt`), one Godot and one world for all of them; `tools/tiers.py --check` refuses any other `# world:` line. `tests/world_readonly_smoke.gd` is
the contract. The tests that load through the explorer (`begin_load`) share nothing yet.

## Tiers

`tests/tiers.txt`: one line per test, `name tier [words]`. The fallback for an unlisted test is `map`, but declarations must pass `tools/tiers.py --check`.

| Tier | What | Run by |
|---|---|---|
| `fast` | Small Godot scenarios, most share processes, plus the Python suite | the verifier at every head; `--tier=fast` |
| `map` | Needs the map | the verifier (picked within a budget, or whole) |
| `capture` | Draws off screen under xvfb | on demand, `--tier=capture` |
| `live` | Needs a running MMapper (`session_live_smoke`) | only `--tier=live` |
| `nightly` | Timing checks and long full runs | `--tier=nightly --no-cache`, explicitly or on a configured idle machine |
| `parked` | Kept, run only by name | by name |

Words after the tier: `serial` (alone, after the others), `idle` (alone, once the load is at most `INDEMMA_IDLE_LOAD`
and no Godot runs), `own` (a fast test that needs its own Godot), `timeout=SECONDS`. A line
`name_smoke@variant TIER [serial] [xvfb] [engine args] [-- test args]` is another run of the same script.

## run.sh and run_all.sh

- `tests/run_all.sh` runs every test Godot with glibc's `MALLOC_MMAP_THRESHOLD_` fixed at 128 KB (PERF.58): left to
  itself the allocator raises that threshold to 32 MB as large blocks are freed, and a freed world's tables then stay
  in the process's heap. A value already in the environment is kept.
- `./run.sh --quiet ...` writes the whole engine log to `INDEMMA_QUIET_LOGS` (default under `${TMPDIR:-/tmp}`) and
  shows only test_support's verdict, FAILED CHECK and SKIPPED lines and the log's path. On failure it also shows up
  to 8 SCRIPT ERROR/ERROR lines. The exit code is the engine's.
- Test runs get their own `user://`; the game's is never touched. A test run with a stale class cache re-imports
  under an exclusive slot.
- `tests/run_all.sh [--tier=T] [--jobs=N] [--out=DIR] [--no-cache] [--coarse] [--first=a,b] [--cold]
  [--record-deps] [--no-shared] [name_smoke ...]`. Without names or a tier it runs fast and map
  plus `python_unittests`, the same as `--tier=all`. The longest tests start first, by the last run's times
  (`<git common dir>/test-durations`). Each test is killed after `TEST_TIMEOUT` (600 s) unless its line gives a
  `timeout=`.
- Each test's line in `OUT/results.txt` is
  `name code SECONDSs [TIMEOUT | LEAK n>limit | NOSLOT | UNPAIR n | CACHED] [errors=N] [late=N] [wait=SECONDSs]`.
  A test that passed but left more objects than `tests/leaks.txt` allows fails with `LEAK`.
- Exit codes: 0 all passed, 1 a failure, 75 a test got no slot (NOSLOT: not a failure), 5 bad arguments or the worktree is not ready.
- `--record-deps` runs each test with the engine under strace and keeps what it touched in
  `<git common dir>/test-deps/NAME.txt`. The verifier records; sessions do not.

## Godot slots and machine settings

Every Godot run (test, tool, probe, import) goes through `tools/godot_slot.sh`, which `run_all.sh` uses per test.
1. One limit for the machine: `GODOT_SLOTS` in `<git common dir>/machine.conf` (2 when unset). `GODOT_SLOTS` in the
   environment may only lower it for one caller. `tools/godot_slot.sh --limit` prints the limit in force.
2. First come, first served, by tickets under `godot-slots/queue/`. With `GODOT_SLOT_YIELD=1` (the verifier) a waiter
   lets every ordinary waiter go first.
3. Staggered starts: `STAGGER` (machine.conf, or the environment of one caller) holds the seconds between two starts.
   Missing or 0 means no wait. The helpers the scripts share (`ready_or_stop`, `proc_start`, `godot_count`, `conf_get`,
   `engine_path`) are in `tools/lib/machine.sh`, sourced; nothing starts Godot without a slot
   (`tools/headless_gpu_run.sh` exits 75 unless `tools/godot_slot.sh` holds one).
4. Gates: thermal zones (`GODOT_SLOT_HOT_C`, `GODOT_SLOT_SEN_C`), load (`GODOT_SLOT_LOAD`), free memory
   (`GODOT_SLOT_MEM_GB`), and the `performance` power profile (limit 1).
5. `--exclusive` holds every slot (imports). Headless commands run on the slower cores. Each command gets a timeout
   (`GODOT_SLOT_TIMEOUT`, 900 s) and low priority. Exit 124 means timed out; 75 means no slot within
   `GODOT_SLOT_WAIT`.
6. Each command adds a line to `godot-slots/runs.log`.

The verifier's settings for a machine are in `<git common dir>/verifier/config` (see below). These files live in the
shared git directory, not in the repository.

## Picking tests

`tools/pick_tests.py [--base=REV] [--files=a,b] [--explain] [--format=names|land] [--map-budget=SECONDS]` maps
changed files to tests:
- text (docs, `.md`, pictures, `.import`, `.uid`): none;
- the test machinery (`test_support`, the runners, `tiers.txt`, `run.sh`, `project.godot` ...): every fast test;
- a changed test: that test;
- code (`.gd`, shaders, scenes, `.tres`): the fast tests within a few steps in the code graph (preload, load,
  `extends`, `class_name`, `#include`, `ext_resource`), and the nearest tests reaching it;
- data: the tests that opened it (`test-deps`), else those whose code names it or its folder.

The map-tier tests reached are printed after `# suggested (map tier): `. `--map-budget` keeps the nearest that fit, and
the rest go after `# left to the nightly run: `. `--always` prints the fixed pair `architecture_smoke` and
`overlay_source_smoke` used at landing. Python gate selection lives in `tools/gate_lists.py` with
`tests/quick_tests.txt` and `tests/land_tests.txt`.

## The quick gate

`tools/quick_gate.sh [--base=REV] [--no-cache] [--map=PATH] [--add-test=NAME]` gives feedback while
working; `--landing` once on the tip is the hand-over gate (ADR 0409). It checks the files changed against the merge base with `origin/main`, committed or not, untracked included.
Positional smoke names produce a **partial gate**. They replace normal Python and Godot selection,
including compilation. File checks still run. `--auto --dry-run` previews an optional
broader plan.

1. **Worktree readiness.** `tools/worktree_setup.sh --check`. If the worktree is not ready it runs the setup once;
   still not ready, it exits 5 with `NOT READY (not a test failure)`.
2. Every changed `*.json` parses.
3. Every changed `.sh` passes `bash -n` and every changed `.py` compiles.
4. No untracked `*.uid`.
5. Python selection comes from the fixed list `tests/quick_tests.txt` (plus edited `tests/test_*.py`), filtered by
   change scope. Modules marked `# reads: world` or `# runs: godot` wait for `--landing`.
6. Godot runs alongside Python, selecting scoped smokes from `tests/quick_tests.txt`, changed fast smokes except
   `architecture_smoke`, and extra tests added with `--add-test=NAME`. Passes can come from the cache.
   `--no-cache` also disables reuse of Python preflight passes.

   The landing gate (`tools/quick_gate.sh --landing` and the coordinator's merge gate) uses `tests/land_tests.txt`
   plus `tests/quick_tests.txt`, changed map smokes, and all edited `tests/test_*.py`. Neither mode bakes.
   See the [selection table](../manual/tests-and-gates.md#quick_gatesh-the-workers-one-gate).
7. **Failure lines (T1).** For each test that failed, leaked, timed out or left unpaired geometry, up to 8 lines of
   `ERROR`, `SCRIPT ERROR`, `test_support: FAIL`, `FAILED CHECK` or `  at:` are printed as
   `quick_gate:   NAME: ...`. A pass with `errors=N` prints `WARN NAME: N error lines (first: ...)`.

The last line is `quick_gate: PASSED|PARTIAL|NO SLOT|NOT READY|FAILED in N s; logs in DIR`. `PARTIAL` means nothing failed,
but sandbox-dependent modules could not run on that machine and must pass on arch before landing. Exit codes: 0 passed or partial,
1 failed, 75 no slot (run again; not a failure), 5 usage or the worktree is not ready. The broad tiers are the verifier's, not the gate's.
`tests/test_quick_gate_cache.py`, `tests/test_quick_gate_gate.py`, `tests/test_quick_gate_verifier.py` (one scratch repository, `tests/quick_gate_support.py`) and `tests/test_gate_syntax.py` check the gate without Godot.

## The verifier

`tools/verifier.sh` is one loop per machine (`--once`, `--status`, `--stop`). Run overnight or when requested (ADR 0025). While active it watches `origin/main` and verifies
new heads in its own worktree, `.claude/worktrees/verifier`.
1. It runs the fast tier with `python_unittests`.
2. It runs the map tier. With `map=budget`, that is the picked tests within `map_budget` seconds plus every test still
   red. With `map=whole`, it is every non-serial map test.
3. It runs the serial tests, with their tier (`serial=with`) or when idle (`serial=idle`).
4. It records dependency lists for tests that really ran, within `record_budget`.
5. Only a set `nightly_hour` enables the separate daily idle tier. It was unset here on December 15. A green fast and map run therefore says nothing about nightly cases.

The verdict always says what ran: `GREEN`, `PARTIAL` (nothing red, some tests left out) or `RED`, with counts. A red
test is rerun at the head (green again means flaky), then at the last verified head. If it is red there too it was red
before; otherwise the verifier bisects the landings and writes `verifier/reports/<time>-<test>.md`. A red test keeps a
file `verifier/red/<test>` until it is green. The verifier never lands, reverts or edits the repository.

Settings live in `<git common dir>/verifier/config` as `key = value` lines: `jobs`, `map`, `map_budget`, `serial`,
`serial_every`, `reserve`, `stagger`, `groups`, `record_budget`, `bisects`, `poll`, `nightly_hour`, `nightly_load`. A
command-line option overrides the matching `VERIFIER_<KEY>` variable, which overrides the file.

## Landing and claims

`tools/land.sh --session="NAME" [--gate | --no-tests | --tests=... | --full | --all-fast] [--dry-run | --show-tests]`
is the integrator's way onto main. The default uses the change picker, with map suggestions left out unless
required or explicitly named. `--all-fast` selects fast plus regular Python. `--full` runs `--tier=all --no-cache`.
`--tests=...` extends a picked, fast or gate run. See [the package sequence](#choosing-a-check).
- It waits for `.git/landing-queue.lock`, merges `origin/main` and runs the tests outside the push lock. It then takes
  `.git/landing-lock`, checks main has not moved, and pushes fast-forward only. If main moved it repeats, at most
  three rounds, unless only text or files the branch does not touch moved it.
- `--gate` runs the expanded gate on the merge. Use `--no-tests` for text or a revision with a full pass.
  A worker record covers handover only.
- A lock left by a dead land.sh is moved aside. A hand-made lock is never removed.
- Each landing adds a line to `.git/landing.log`.
- Exit codes: 0 landed, 1 tests failed, 2 lock not taken, 3 merge conflict, 4 push refused, 5 usage or not ready, 75 no slot.

`tools/claim.sh --session=NAME <paths>`, `--release`, `--list`, `--check`. Claims live in `<git common dir>/claims/`.
They inform and do not lock; land.sh names a clash.

## The result cache

`tools/test_cache.py` (`lookup`, `store`, `explain NAME`, `kinds`) is asked by run_all.sh before a test runs. Passes
are stored afterwards in `<git common dir>/test-results/<key>`, shared by every worktree. A skipped smoke has its own result
and never supplies a pass, whether run alone or in a shared process. Cleanup drops results older than 30 days.
Both key types account for native and service sources and the installed native binaries.
- **Fine key**, for a test with a trusted recorded list: its tiers and leaks lines, the map, the engine, the global
  files, and the state now of every file, folder and path it touched. A list is trusted only while nothing it names
  has changed since it was sealed.
- **Coarse key**, for any other test: the blob hashes of every tracked file under `src/`, `scenes/`, `data/`,
  `assets/`, `bake/`, `native/`, `services/`, `tools/`, `tests/`, plus `project.godot`, `run.sh`, `map.conf` and `export_presets.cfg`. A dirty tree is
  hashed from disk.
- Python results are reusable per module with recorded dependencies (`TEST_RECORD=1` and `strace`).
  The full `python_unittests` result cannot stand in for individual modules.
- Never cached: serial and idle tests, the capture, live and nightly tiers, variants, `--cold` runs.
- `--no-cache` (or `TEST_CACHE=0`) runs everything and stores again. `--coarse` (or `TEST_CACHE_COARSE=1`) uses the
  coarse key only.

## Worktrees and store packs

Before a worktree's first Godot run: `tools/worktree_setup.sh`. Run it again any time; it fills only what is missing.
- It brings the main checkout's `.godot` import cache.
- It links the gitignored town pack at `assets/emaceart`, only where nothing is there yet.
- It runs `tools/store.sh pull --local` for the store files that `data/store.json` names: models and pictures as
  hard links, the bake's `data/world` files as copies.
- It runs `tools/native_libs.py` for `native/bin`.

`--check` exits 0 when ready and 3 otherwise, with one line saying what is missing. A tool that rewrites a linked
file in a worktree must write a new file and rename it over the old one. Store layout and packs:
[setup.md](../setup.md), "The shared store" and "The packs". `tools/store_paths.py` resolves the store's paths.

## Equivalence checks

A landing that claims "no change of behaviour" cites a before/after check.
- `tools/room_signatures.gd`, read by `segments_smoke --against=FILE`, signs what a sample of rooms builds on its
  sides: walls, openings, doors. It loads without the land, so it cannot see a land-aware change.
- `tools/land_signatures.gd` loads the map as the game does, keeps the surface, and refuses to run without land.
  For each drawn room it records `eases()`, hashes of `land_edge()` and `land_spans()`, and for built rooms
  (a seeded 400, or all with `--build`) the sides' steps, the boxes and the room signature. Run
  `./run.sh --headless --script tools/land_signatures.gd -- --map=MAP --out=BEFORE [--build] [--level=all]`, then
  the same with `--out=AFTER --against=BEFORE`. It exits 1 and names each room that differs.
  `tests/land_signatures_smoke.gd` (fast) holds its reading and comparing on made-up rows.
- `LayoutPipeline.fingerprint()` names a whole layout; `tests/layout_pipeline_smoke.gd` compares them.
- None of these sees a picture: shader and mesh looks need captures.

## The map report

`./run.sh --headless --script tools/map_report.gd -- --map=PATH [--overlay=PATH ...] [--area=NAME ...] [--json]
[--summary] [--out=PATH]` measures what the laid-out geometry still gets wrong, per area and in total, without
drawing. It loads through `HeadlessWorld.load()`, land included. With no `--overlay` it uses the
shipped layers alone; `--area` matches area tags ignoring case and a leading "the". It exits 0 whatever it counts, and
1 only when it cannot read its input. `tools/edit/map_measures.gd` (`MapMeasures.measure(catalogue, layout, overlay,
areas)`) changes nothing; `tools/geo.gd verify` runs the same measures.

The counts (`MapMeasures.COUNTS`, in `totals` and `by_area`):
- `jumps`: exits to a room in the same frame but not where a step could reach (one-way and special counted apart);
- `unstackable_*`: storeys a space kept where MMapper drew them, with the layout's reason;
- `far_rooms`: rooms joined to rooms of their frame, none of which stands beside them;
- `split_places`: one place name shared by several spaces of an area;
- `holes`, `vacated`: world cells left empty by a room, a footprint or a move;
- `claimed_twice*`: cells claimed by two rooms, a room under a footprint, or two footprints;
- `stale`, `base_moved`, `dead`: hand positions not applied or no longer matching the map;
- `spaces`, `instance_candidates`: spaces by kind and rule, and miniatures big enough to be instances;
- `unclaimed_strips`: CITY sides facing empty space inside a partly occupied cell.

Layout warnings are listed word for word. `tests/map_report_smoke.gd` (map) checks the tool.

## Captures, probes and audits

Nothing opens on the user's screen without asking. An off-screen capture runs under a virtual display, must be
requested, and is named as off-screen in the report.
- `tools/capture_console.gd` (FEAT.355): one boot takes a script of `#` commands, so one run makes many pictures:
  `tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 --fixed-fps 30 --script
  tools/capture_console.gd -- --map=MAP --out=DIR --capture-script=FILE` (or `--capture-inbox=DIR`, a live queue).
  A line `#view name:room:eyes|orbit|overview|side|outside|way|prop|look:...` is one picture; set-ups are `#hour`,
  `#season`, `#weather`, `#hud`, `#open`, `#mobs`, `#doors`, `#profile`. Every command is listed at the top of
  tools/lib/capture_console.gd. Add `--rendering-method gl_compatibility --rendering-driver opengl3` before `--script`
  for the Compatibility look. The HUD and the prop tooltip are hidden. The diagnostics (tools/lib/capture_looks.gd):
  - `#hide LAYER,...` leaves those layers out of every later `#shot` and puts them back after each picture;
    `#hide none` brings every layer back. Layers: `land`, `distant`, `horizon`, `spaces`, `rooms`, `bake`, `edges`,
    `surround`, `water`; `figure` (every drawn part of the player's figure, its mount and the peek's ghost, so their
    shadows go too; the carried lantern stays, it lights the room), `particles` (every GPUParticles3D and
    CPUParticles3D, and the weather's rain, snow and bolts) and `boats` (every boat afloat). These three move on the
    wall clock or from an unseeded start, so no two runs draw them alike (FIX.1478). `cover` leaves out the ground
    clutter, both CoverClutter layers (cover and grass) only, not PlaceCover's ground cover or MapFiller's trees, through
    CoverClutter.shown (never `visible`, which its frame step sets): hidden, each layer keeps its chunks and totals undrawn
    (its frame step sets `visible` false) and stops building; shown again, it draws the same chunks and goes on from
    where it stood (FIX.1493). Each `#shot` reply carries `clutter`: per layer its totals (CoverClutter.totals()) and
    the caps in force for its tier (with `fill_share`), as they stand at the picture's frame (hidden: as they stood at
    the hide), so a list tells whether a cap was reached at a view.
  - `#hide pieces ACCENT,...|none`: a side's barrier pieces of those accents (rocks, lip, cairns...), `face` (every
    face_* dressing), `terrain-rock` (the rooms' own rock dressing): which draws a rock along a rim.
  - `#dial on|off|all|levels-off`: the distance dial as data/render/distance_dial.json has it, off (the pictures of
    before), every rank drawn (no saving), or the dial without its lighter levels; the rooms are drawn again.
  - `#fine on|off`: Graphics > Fine ground (off as the laptop preset has it). `#water plain|low|high`: Graphics >
    Water. `#grid off|full|soft`: the room grid's mode (FEAT.385).
  - `#accent NAME`: the look every accent takes (PropLooks.ACCENT_LOOKS), to picture each.
  - `#shell SPACE RES_PATH [ROOM ...]|off`: a shell plan drawn by the game's own shell reader over the space (its `model`
    set for the run, no bake), the space's old body (masses, lids, cap, the side walls of its rooms) hidden from every
    picture; the reply measures the shell and the named rooms in the world. Stand in a room beside the space first.
  - `#stats [FRAMES]`: draw calls, primitives and ms a frame over FRAMES (10), resident memory, the dressing.
  - `#dump sides ID,...|near X0 Z0 X1 Z1`: what stands on a room's sides (SideNodes), or every drawn node in a box.
- `tools/verify_capture.sh VIEWS OUT` runs a view list on the GPU: a view a line (`name:room:...`, as `#view` takes
  it), `#` lines for comments, and set-up lines `@hour`, `@season`, `@weather`, `@hud`, `@open`, `@close`, `@mobs`,
  `@ground`, `@discovery`, `@doors`, `@grid` and `@hide`, each with its words. A set-up line becomes its `#` command
  where it stands and is replayed at the top of each later run where the list is split; any other `@` line stops the
  script. A list shot twice to compare pictures carries `@hide figure,particles,boats`. A set-up line before the first
  `#view` that answers `ok: false` stops the run with the refused line named and exits 6; after the first `#view`, a
  refused command is an error reply in the run's log and the run goes on, and a set-up line replayed at the top of a
  later split run is tolerated as it was in the first. `verify_capture.sh` goes on with later split runs after any
  failure and stops only when a run ended with a refused set-up line (exit 6).
- `tools/batch_captures.sh OUT [fp|gl] [--views=...]`: the fixed batching poses (`p1-*`) through the slots.
  `tools/capture_diff.py` compares two sets, and `tools/render_capture_set.sh` takes a renderer set.
- `#wait` and `#shot` read tools/lib/capture_events.gd, never a clock: `settled` is every part at once: the body in
  the room asked for; the window building nothing (`MapWindow.building()`: settled, the surround, the distant map, the
  window's hooks), no plan, view or mob body waiting; no kit read, barrier or near land tile pending; the shader warm-up
  through, FeatureWarm idle and no Graphics choice held at its old word (`features_idle()`, named in the reply's `busy` as
  `feature_warm` and `held`); the camera, the words over the world, the exit lines' strength and the land's cut at rest; one laid-out
  frame of the interface.
- Repeatable pictures (FEAT.381): every capture run passes `--fixed-fps 30` (the three scripts above do; CAPTURE_FPS
  changes it). Under it the console pins the clock at each `#shot`:
  - no step smoothing;
  - the camera snapped onto its target;
  - the shot on a multiple of 240 frames, with shader `TIME` wrapping at that period;
  - the light settled and applied.
  Two runs of one view then differ in 0.1-0.6 % of pixels over 8 (water 0.12, land 0.16, town 0.6 on arch). Before,
  they differed by 3.6 % on water, from moving water. A before/after check is
  `tools/capture_diff.py BEFORE AFTER --tolerance=1`, with no second run of main for the noise. Each shot waits up to
  8 s of game time for its frame. Any other picture run (`tools/*_capture.gd`) needs the same flag before `--script`;
  the console warns when it is missing.
- Area tools: `tools/*_capture.gd` (HUD, horizon, sky, relief, room card ...), `tools/*_report.gd` (faces, far ways,
  path rules, models, upper storeys), `tools/*_probe.gd` (timings; `perf_probe.gd` prints one `PERF` line per
  measure), `tools/height_audit.py`, `tools/cold_report.py` (after `run_all.sh --cold`).
- `tools/capture_review.py` reads the game's live-capture records (Game > Capture) against the capture wishlist.

### Visual checks

The headless tests check facts. How the map should look is judged by eye, in the game or on captures. Turn a fault a
test can see into a smoke-test check of its area. The standing checks, by area (full wording and views:
`git show docs-archive-d6:docs/visual-checks.md`):
- **A** villages and miniatures: one place, walk in through doors, openings wide enough, no grey blocks, nothing
  flickers;
- **B** bridges and water: the underpass at river level, water does not climb, rivers flow one way;
- **C** caves, rock and hills: rock with a mouth facing the way in, hills are ground, rooms up a tree;
- **D** buildings: hobbit holes in the Shire only, doors are what they are named, lids above walls, Bree walled;
- **E** ground, light and sky: **E1** no grid lines or straight seams in the ground, muted palette, zooming out never
  darkens, a sky above, hedgerows not trimmed lines;
- **F** exits and marks: fall deathtraps not drawn, climbs marked, discovery hides the undiscovered, **F8** roads always
  connect and wander;
- **G** figures and camera: everyone in view, no name over the player, the Alt ghost;
- **H** minimap and panel (in game only);
- **I** rooms as rectangles: **I1** a miniature meets the world's rooms with one wall, every building side without a
  way out closed, the anchor's side facing an empty footprint open; **I2** small rooms' edges and the land's corners;
  **I3** an instance's surround; **I4** rooms that look out; **I5** in first person in a small room the ceiling is at
  the room's height and no larger than the room; **I6** no new tooltips in play.

Checks waiting for the user's eye are task records (`tools/task_index.py list --status=needs-verification`), not
doc text.

## Project audit and task index

- `python3 tools/project_audit.py [--json] [--top=N]` is read-only. It reports tracked line counts, whole-file
  duplicates, effective smoke tiers, and local Markdown links whose target is missing (`docs/history/` and the ticket records in `docs/tasks/` are skipped: tickets change all day on the ledger branch, so no audit check reads them).
  `python3 -m unittest tests.test_project_audit` keeps the docs' links valid.
- `python3 tools/task_index.py list|show ID|new --kind=K --title=T|rebuild|check`: task records live in
  `docs/tasks/backlog/`. After editing one, run `rebuild` to regenerate `TODO.md` and the indexes.

## History

`git show docs-archive-d6:docs/visual-checks.md`, `git show docs-archive-d6:docs/map-report.md`,
`git show docs-archive-d6:docs/revision.md`, `git show docs-archive-d6:docs/guide/development.md`.
