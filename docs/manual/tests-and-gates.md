---
status: current
checked: 2026-12-21
---
# Tests and gates: commands and examples

Policy: [AGENTS.md, Verify](../../AGENTS.md#verify). Machine limits (slots, jobs, niceness):
[store-and-machine.md](store-and-machine.md). Every Godot run goes through `run.sh` / `tools/godot_slot.sh`.

## Choosing tests for a ticket

- Start with the smallest deterministic behaviour test that catches the original failure and protects an existing caller.
  Prefer tiny synthetic inputs, no network and no bake. Show that the test distinguishes a broken case from a working one.
  Keep a focused rerun in seconds where feasible. Record the command, result, input and elapsed time.
- For a format change, migration, shared API, rendering, concurrency or performance risk, exercise the producer and consumer
  together. Include restart, boundary or fault cases relevant to the risk. Use representative measurement, replay or
  whole-room capture where a unit test cannot answer the question. Batch expensive checks and reuse proof for the same revision.
- Name that deeper check during refinement or explain why it adds little. At completion the reviewer inspects the tests for
  missing assertions, accidental passes and regressions in existing behaviour. Keep rule assertions independent of today's map.
  Preserve the normal gate and package checks. A focused rerun has a different scope.

## Where a test belongs

Ask what the rule is about. The test declares only what it needs; when it runs follows from that (ADR 0450).

| The rule is about | Write | It runs |
|---|---|---|
| Code, or a committed file | A Python test on made-up input, no header | At night, on the land list if listed, and before every bake |
| What the bake wrote | A check in `bake/verification/` with its place in `STAGES` and its row in `data/verify_bands.json`; its test holds a made-up red and green case | In the bake, right behind the last step that writes what it reads: 3y, 7y, 7sy, 7ky, 8y or 10. The test before the bake |
| Whether the client behaves | A `# tier: fast` smoke on `tests/small_world.gd` | When changed, and at night |
| Whether the game reads or draws the baked world | A `# tier: map` smoke with `# world: readonly` on line 2, unless it changes the world | When changed, and at night; all read-only ones share one world |
| Length, stress or a sweep over every body | `nightly`, or a `NAME@full` variant beside a short default | At night |

A count of today's world is a note of the bake, not a test. `tools/tiers.py --check` refuses a `map` smoke that opens no map.

## quick_gate.sh (the worker's one gate)

Aim for one minute of feedback on the worker branch. The gate uses explicit fixed test lists (`tools/gate_lists.py`)
instead of a transitive Python dependency graph:
- **Quick** (`tests/quick_tests.txt`): worker feedback while iterating (`tools/quick_gate.sh`, target <= 60 s).
- **Land** (`tests/land_tests.txt`, plus `tests/quick_tests.txt`): hand-over and landing gate (`tools/quick_gate.sh --landing`, `tools/land.sh --gate`, target ~1-3 min).
- **Full / map** (`tests/tiers.txt` + `python_unittests`): background verifier (`tools/verifier.sh`, overnight or when requested, ADR 0025).

Before PLEASE LAND run `tools/quick_gate.sh --landing` once on the tip; the landing gate repeats it on the merge.

| Where | Python | Godot |
|---|---|---|
| Quick (`tests/quick_tests.txt`) | Scoped entries from `tests/quick_tests.txt` plus edited short `tests/test_*.py` (modules marked `# reads: world` or `# runs: godot` wait for landing) | Scoped entries from `tests/quick_tests.txt` (`scripts_compile_smoke`, `overlay_source_smoke`, `prop_footprint_smoke`), changed fast smokes except `architecture_smoke`, and `--add-test` |
| Land (`tests/land_tests.txt`) | Quick list plus scoped entries from `tests/land_tests.txt` and all edited `tests/test_*.py` (`# reads: world` waits for `GATE_PHASE=after` when baking) | Quick list plus scoped entries from `tests/land_tests.txt` (`architecture_smoke`, `overlay_source_smoke`, `warm_kinds_smoke`, `props_smoke`, `found_fresh_smoke`, `overlay_compiled_smoke`), changed fast/map smokes, and `--add-test` |
| Full verifier | Regular Python suite (`python_unittests`) | Broad fast and map coverage (`tests/tiers.txt`). Nightly, live, capture and parked tiers have separate entry points |

The worker also checks JSON, Python and shell syntax, lint and script UIDs. It runs Python alongside Godot.
Validate list syntax, scopes, duplicates, headers and tiers with `python3 tools/gate_lists.py --check`.

`PY_TEST_TIMEOUT` gives each Python module 300 seconds by default. Modules marked `# runs: godot` use
`tools.python_test_timeout.run_godot()` for synchronous commands that acquire a slot through `tools/godot_slot.sh`.
The Python timer pauses for those calls. The slot separately limits queue wait and command runtime, with
`PY_TEST_TIMEOUT` as the default `GODOT_SLOT_TIMEOUT` for those modules.

```
tools/quick_gate.sh                          # quick fixed list (tests/quick_tests.txt) against origin/main
tools/quick_gate.sh --landing                # land fixed list (tests/land_tests.txt) without baking
tools/quick_gate.sh --add-test=clashes_smoke # normal gate plus this smoke
tools/quick_gate.sh rectangles_smoke clashes_smoke # partial, only these smokes plus file checks
tools/quick_gate.sh --auto --dry-run         # prints the tests tools/gate_auto.py would choose; runs nothing
tools/quick_gate.sh --auto                   # the picked tests; a bake change says "needs a bake (the package bakes)", no trial bake; workers gate plain (ADR 0140)
```

**See**: a verdict line last; logs in the folder the last line names. Exit codes:

| Exit | Meaning |
|---|---|
| 0 | gate passed. Report any shared reds and checks waiting for the package bake (ADR 0285). |
| 1 | something failed (the failing tests and up to 8 error lines are listed) |
| 5 | usage or refusal: unknown test name (no cap on changed files since 2026-11-30), or the worktree is not ready (`NOT READY`: nothing ran; `tools/worktree_setup.sh --check` names what is missing) |
| 75 | no Godot slot or no gate token: **neither pass nor failure**, run it again |

**Gate tokens** (FIX.899): at most `GATE_TOKENS` worker gates (machine.conf, default 3) run their tests at once on a
machine, one while a package runs (`tools/godot_slot.sh --package-status`); the others wait first come, first served,
saying `waiting for a gate token: N gate(s) ahead`. A gate takes its token before its Python and Godot tests and keeps it to
its end (its compile check too), so its place in the queue is never lost. A killed gate's token no longer counts.
A landing tool's gate (GATE_PHASE, GATE_MAIN_REF, a package's own jobs) takes none. No token within `GATE_TOKEN_WAIT`
seconds (7200): exit 75. Code: `tools/lib/gate_tokens.sh`.

**Lint**: the gate also runs gdlint on the changed `.gd` files (no Godot), failing only on findings beyond
`tools/gdlint_baseline.json`, and reports gdformat's view without failing: [profiling.md](profiling.md#gdlint-and-gdformat-in-the-quick-gate).
Likewise ruff on the changed `.py` files against `tools/ruff_baseline.json`, with `ruff format` as a report:
[profiling.md](profiling.md#ruff-in-the-quick-gate).

**Quick text check** (FEAT.727, no Godot): `tools/text_check.py [--base=REV]` runs before the gate and does not replace
it. It checks the working tree against its merge base with origin/main, as last fetched: ruff, gdlint, uid, tiers, the
fact registry, machine paths, the layer map and text counts of `tests/architecture_smoke.gd`, and, where a file that places rooms
changed, whether a room stands on another ([One room, one place](map-edits.md#one-room-one-place)). Every fault is named as
`FAULT check: file:line`; what it cannot check is a `SKIP` line, never a pass. Exit 0 no fault, 1 faults, 2 no base,
3 a whole check could not run. `tools/handover_check.sh` does not call it: it already asks for a passed gate record.

**Traps**: run it once per hand-over (a batch gets one); it leaves a record for HEAD that `tools/handover_check.sh`
reads, so commit first. Offline: `--no-fetch`. A test unknown to you: `ls tests/*_smoke.gd`. Text-only changes skip the gate and handover check (ADR 0057).

For the proof of test-only tickets (ADR 0222), a clean full gate records passing smoke names and completed Python
modules, including those held from an earlier run ([parts held](landing.md#parts-held-bake171)). Missing or failed checks never count.
A commit that only updates ticket history lacks implementation evidence. See [ticket routing](../agents/issue-tracker.md#evidence-and-closure).

**Stopping a gate** (or a landing): its `xargs -P ... work` loop is left to init and keeps starting smokes. Find it from a
`godot_slot.sh` child up (`ps -o ppid=`), kill it by pid, then its children; check with `ps -eo pid,args | grep indemma-gate`.
Never `pkill -f` a pattern your own command line contains: it kills your shell (2026-10-18).

## preview_bake.sh (the one trial bake)

Outside the normal gate and package workflow. Workers never bake. Only use this for an explicitly
assigned trial look. The coordinator builds the release in the landing package.

**For**: look at a map or bake edit in minutes instead of a full trial. Bakes what the edit touches into the worktree's
scratch, building on the kept trial and the incremental stages; never the found refresh, the store push, a census or a suite.
Then ONE look, the one you name with `--then` (a smoke, or an off-screen capture); `--verify` later runs the bake's checks and
the map tier on the SAME output. The full checks stay with the landing package. The one trial: `release.sh --out` trials, the
old scratch edge bake plus python side pass and `INDEMMA_SIDE_PIECES` are folded into it.
What each step costs: [bake pipeline, "The preview bake"](../current/bake-pipeline.md#the-preview-bake-feat222).

```
tools/preview_bake.sh --dry-run                                        # what bake/needs.py says, the planned commands
tools/preview_bake.sh --then=capture:8186                              # the default plan (bake/needs.py), one capture of room 8186
tools/preview_bake.sh --steps=edges,sides --then=side_draw_smoke     # door/side edit: the edge table and the sides, one smoke
tools/preview_bake.sh --verify                                         # checks + map tier on the same output; no new bake
tools/preview_bake.sh --no-bake --then=NAME                            # another look at the output as it is
```

**See**: the output folder (`$SCRATCH/preview-<worktree>` under `<storage>/tmp/<agent>/<session>/<ticket>`, or `--out`), a timing per step, a last line `VERDICT: PASSED (...)`
or `FAILED`. The folder is one complete bake: the baked files are real, the rest link to `data/world`; the client reads it
through `MUME_WORLD_FINE=OUT` (`BakeFolder.named()` for edges.json.gz and side_pieces.bin too). Exit 0 / 1 failed / 2 usage /
5 refused (output older than the head or tracked files changed since: `--verify`; `--out` inside the checkout, another
worktree or the store) / 75 a landing package holds the machine, or no slot. **Traps**: props is not previewable; never
write data/world (steps unlink their own files before writing); a capture is off screen (it is the request CAPTURES=ask waits for).

## pick_tests.py

**For**: which smokes exercise a file, nearest first.

```
tools/pick_tests.py --covers=tools/edit/geometry_ops.gd
tools/pick_tests.py --explain          # broader smoke suggestions for the branch
tools/pick_tests.py --always           # fixed landing pair for scripts, project or JSON
tools/gate_lists.py --mode=quick --kind=python --files=data/props/rules.json
tools/gate_lists.py --mode=land --kind=python --files=data/props/rules.json
tools/gate_lists.py --check            # validate tests/quick_tests.txt and tests/land_tests.txt
```

**See**: `# tools/edit/geometry_ops.gd: 244 smokes; method: static`, then `name  static|recorded  N steps`, the
nearest first. Add relevant ones with one `--add-test=NAME` each.

A change to rule code (a script in `RulesHash.SOURCES`, or `rules_hash.gd`) makes `found_fresh_smoke` and
`found_equivalence_smoke` (map and nightly respectively) required in picker mode: the picker names them with the picked tests, so a landing runs them
(`RULE_TESTS` in `tools/pick_tests.py`, ARCH.16 S2).

## Which checks run around a bake

See the [selection and timing guide](../current/testing-and-tools.md#choosing-a-check) for the full sequence.
`python3 tools/test_inventory.py` groups all tests by goal and reports the slowest in each group.
`--csv` lists individual modules, scripts and variants. `python3 tools/preflight.py modules --why` explains
which Python checks the package always runs after the found refresh. The split gate runs selected fast Godot and
input Python checks before a required bake. After release verification it runs selected map checks and Python
modules declaring `# reads: world`. With no bake the gate runs once.

**The rehearsal bake.** When a bake follows, the preflight also runs `python3 tools/rehearsal.py`: the release's own steps, by
their own runner, on a made-up map of a few rooms in a scratch folder that alone can be written. It runs four times: from nothing,
once more with nothing changed, with an edited map on the kept store, and the edited map from nothing (with two workers, the others with one).
A step that stops, breaks its folder rule or hangs fails it (exit 1), by the step's name. A step that makes something with nothing
changed, that gives another result than the run from nothing, or that has nothing to make on this map, is a difference (exit 4): the preflight warns of it and passes. The folder of a
rehearsal that did not pass is kept in `<storage>/rehearsal` (the newest only) and its path printed; `verdict` and `one` look at it again. A pass is remembered
by the sums of all it copies or runs, so an unchanged tree says "passed before, held from HH:MM" (`--fresh` runs it all the same). `LEFT_OUT` in that file names the steps it cannot
run and why (a new step is rehearsed unless it stands there); `KNOWN` names the differences the steps still have, each a fault to mend in its step.

## run_all.sh tiers

**For**: the verifier's and integrator's broad runs; a worker names tests instead.

```
tests/run_all.sh --tier=fast                    # fast Godot plus python_unittests, including world readers
tests/run_all.sh --tier=map --jobs=1            # needs the map; add --no-cache for clean inputs
tests/run_all.sh geometry_ops_smoke test_task_index.py   # named smokes or Python modules, nothing else
```

Tiers (`tests/tiers.txt`): `fast`, `map` (default for an unlisted test), `capture` (off screen) and `live` (both only when the user asks),
`nightly` (timing checks and long full runs, idle machine), `parked` (explicit only), `all` (default, fast and map plus the regular Python modules).
A line's words: `serial` runs alone, `idle` waits for an idle machine, `xvfb` is off screen, `name@variant` is one more
run. **See** a results line per test (name, exit, seconds, TIMEOUT) under `--out`. **Traps**: cached green is proof
only over recorded inputs (`--no-cache`, `--cold` for clean ones); `./run.sh --quiet --headless --script
tests/NAME.gd -- --map=...` runs one test and prints only the verdict lines and the log path.

## shader_inputs.py (texture inputs per shader)

**For**: count the texture inputs every `.gdshader` under `src/` declares, as Forward+ and as Compatibility, with its
includes and defines followed and any variant code makes by defines in front of a shader (named in
`tests/shader_inputs_ratchet.json`; the land's five variants are shader files of their own, each with a saved material). **The rule is decided** (ADR 0293; the user, 2026-12-08: "Ok, lets do for 16 always"): no shader variant
declares more than 16 texture inputs on any renderer (macOS OpenGL, the lowest bar's run, gives a fragment shader 16; `rd` is Forward+ and Mobile, one source).
`tests/test_shader_inputs.py` (fast tier) holds the tree to it. The land variants over 16 are exempt by name, each with its
present count as a ceiling that may only fall: the test fails when one rises, when an unlisted variant goes over, and when a
ceiling stands above its present count, so the change that lowers a count lowers its ceiling (PERF.15 does). Shaders under
the limit are not recorded.

```
python3 tools/shader_inputs.py                  # the table: shader, variant, renderer, declared, used
python3 tools/shader_inputs.py --over=16        # only the rows over the limit
python3 tools/shader_inputs.py --json           # the same rows as data
python3 tools/shader_inputs.py --lower-ratchet  # write the present counts into the lowered ceilings (never raises one)
python3 -m unittest tests.test_shader_inputs
```

**See**: "declared" is every `uniform`, `global uniform` and `instance uniform` of a `sampler*` type (an array counts its
size); "used" is those named in code reachable from `vertex`, `fragment`, `light` or `sky`; the engine's own textures come
on top. **Traps**: a new variant made in code is named in the data file's `variants`, or its count is never taken (the test
checks the land's `variant("...")` calls); a ceiling rises only by the user's word.

## A test's map goes through the bake

The game reads only baked rows, so a test reads its map as the game does: a made-up map through `bake_made_up()`
(`BakedFixture`), the real map through `open_baked_map()` (`BakedMapLoad.open_map`). A map with no bake folder that a test
reads anyway is an error starting `MapBake: a map that never went through the bake was read`, and the test fails
(FIX.1089): `tests/test_support.gd` names an empty bake folder in `INDEMMA_UNBAKED`, and `MapBake.of_map()` hands it to such
a map. A rule test of the bake's own steps, whose made-up map is the bake's input, says so with
`BakedFixture.bake_input(map)`. The tests that still read such a map are named in `tests/unbaked_reads_ratchet.json`; the
list only falls: a listed test that no longer reads one fails until it is taken off. `unbaked_read_smoke` holds the guard.

## Timing checks warn

A check by the clock uses `timing_check()` (`tests/test_support.gd`) in a `nightly` test whose line says `idle`. On a
busy machine it prints `SKIPPED: machine busy (load X)` instead of failing; read the line, do not call it green or
red. Never add a clock check to an ordinary behaviour test.

## remote_gate.sh (the edit machine hands over, the test machine tests)

**For**: gate a pushed branch on the test machine (`TEST_HOST`) from the edit machine, the same way every time.

```
tools/remote_gate.sh feat/my-edits clashes_smoke    # names as for quick_gate
tools/remote_gate.sh --record-main                 # keep main's map-tier result, to tell a branch's reds from main's
```

**See**: it fetches, checks the branch out detached in the desktop's test checkout, pulls the store, imports, runs
`quick_gate`, then prints the gate line, the reds and which are red on main too. Exit as quick_gate; 1 also for a refused
checkout. **Traps**: `origin/BRANCH` must contain `origin/main` (merge main on the branch and push; never merge in the
test checkout); one gate at a time (a flock waits up to `REMOTE_GATE_WAIT` seconds); settings `REMOTE_GATE_SSH`,
`REMOTE_GATE_DIR`, `REMOTE_GATE_MAIN`. Where the test checkout is missing, the first gate makes it: a detached worktree
of the test machine's main checkout (`REMOTE_GATE_MAIN`, default the main checkout's folder under `~/mume`), readied by
`tools/worktree_setup.sh`, so no folder is made by hand (FIX.891).

## verifier.sh

Read status during development. Run the full verifier overnight or on explicit request (ADR 0025). Its optional nightly tier requires a configured `nightly_hour` or a separate explicit tier run.

```
tools/verifier.sh --status     # read-only: last head, GREEN/RED counts, red now, settings
tools/verifier.sh --once       # verify the head as it is now, then stop (0 green or partial, 1 red, 75 no slot)
tools/verifier.sh --once --tests=clashes_smoke   # try it on a few tests
```

**See** (status): `result: GREEN: fast 235 of 235, map 140 of 140, serial 5 of 5`, `red now:` with the landing that
broke each test. `--stop` asks a running loop to stop. Settings live in `<git common dir>/verifier/config`.

## typing_warnings.py (strict typing, FEAT.379)

**For**: count the five strict-typing warnings per folder, folders that `project.godot`'s `directory_rules` still exclude
included (ADR 0173, docs/current/plan-strict-typing-2026-11.md). A headless editor's language server, a few minutes.

```
tools/typing_warnings.py                          # every script: a table per folder and per warning
tools/typing_warnings.py --zero res://src/shared/core   # a package's proof: exit 1 unless 0 there (folders or files)
```

## The proofs

**For**: show a change moved nothing it should not. Each writes a JSON with `--out`, and `--against=OLD.json` compares
and prints the first differences (exit 1 if any). Take the base before the change, the second run after it.

```
M=$(tools/store_paths.py map)
./run.sh --headless --script tools/space_dump.gd -- --map=$M --all --out=$SCRATCH/before.json
./run.sh --headless --script tools/space_dump.gd -- --map=$M --all --out=$SCRATCH/after.json --against=$SCRATCH/before.json
./run.sh --headless --script tools/room_fingerprint.gd -- --map=$M --out=$SCRATCH/rooms.json --around=1917,117184 --reach=2
./run.sh --headless --script tools/room_fingerprint.gd -- --map=$M --out=$SCRATCH/rooms2.json --around=1917,117184 --reach=2 --against=$SCRATCH/rooms.json
```

`space_dump.gd` modes: `--space=ID`, `--all` (every space's layout), `--nodes`, `--walker`, `--discovery`;
`--overlay=PATH` (repeatable) lays a file over the shipped layers. `room_fingerprint.gd`: `--around=IDS --reach=N`
(rooms built alone as the window builds them), `--reverse`, `--steps`, `--kit`. **See** (quiet) `run.sh: exit 0; log ...`;
a difference names the room and its first differing line. **Traps**: use `$SCRATCH` (`source tools/machine.sh` sets it from machine.conf), not `/tmp`;
`tools/mapedit_batch.py` runs the whole set for a batch; run the base on the same checkout state as the after.
