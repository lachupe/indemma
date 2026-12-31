---
status: current
checked: 2026-12-15
---
# Landing: worktree, land, task records, hand-over

Policy: [agent-workflow.md](../agent-workflow.md#branches-and-integration). The designated coordinator lands on the integrator machine.
The landing writes CHANGELOG.md. A worker pushes its branch and reports.

## Worktree routine

**For**: a branch beside active work, ready for its first Godot run.

```
git fetch origin
git worktree add .claude/worktrees/my-edits -b feat/my-edits origin/main     # from the main checkout
cd .claude/worktrees/my-edits
tools/worktree_setup.sh            # idempotent: import cache, packs from the store (--local), native libraries
tools/worktree_setup.sh --check    # exit 0 ready; 3 and one line naming what is missing
tools/store.sh pull                # when data/store.json moved (a merge of main), then: tools/store.sh check
./run.sh --headless --import       # after a merge that brought assets or project.godot
```

**See**: setup prints the pack table, ending "OK: every file the records name is here" and the native libraries
copied. **Traps**: `quick_gate.sh` and `land.sh` run the setup once themselves and exit 5 (`NOT READY`) when still not ready;
commit each new script's `.uid`; claim files with `tools/claim.sh --session="name" PATH...` (`--list`, `--release`),
advisory only. Never stash, reset, `git add -A`, or touch another session's worktree.

## land.sh (the integrator)

**For**: one call lands a worktree's branch: waits in the queue (one landing at a time), merges origin/main (TODO.md and the
old task views dropped and rebuilt, `tests/architecture_allowlist.json` merged three-way by `tools/merge_allowlist.py`),
brings what the merge changed into the worktree (`tools/sync_checkout.sh`), gates, writes the CHANGELOG entry, pushes
fast-forward only, brings the shared checkout along, and with `--cleanup` removes the worktree and branch once the branch
is on main. After every landing, each branch on GitHub whose tip the landing brought to main is deleted there; a branch
with newer commits stays, and so do `release` and `ledger`. Then `tools/worktree_sweep.py --apply` clears this machine: every
worktree (with its local branch) that adds nothing to main and is clean, unused and idle for four hours (a day while its branch has no commit of its own); it names the
ones that still hold work, counts the pushed ones that wait to land, never forces and never fails the landing. Without `--apply` it only says; `git worktree lock
PATH` keeps a worktree for good; `.git/swept-worktrees.log` holds each removed branch and SHA. The coordinator lands batches through `tools/land_package.sh`, which calls land.sh (skill indemma-run-batch); land.sh
alone is for a single branch or text only.

```
tools/land.sh --session="RC: feat88" --gate --changelog-file=entry.md --cleanup   # the usual way
tools/land.sh --session="RC: docs" --no-tests              # a gated batch, or docs only: reads the gate record
tools/land.sh --session="RC: x" --show-tests               # print the tests it would run; merges and pushes nothing
tools/land.sh --session="RC: x" --gate --dry-run           # merge and test, stop before the lock
tools/land.sh --session="RC: x" --gate --mmapper=db/foo    # MMapper branch db/foo onto the target first (below)
```

**Two modes.** `--gate` runs the broader landing selection on the merge result (ADR 0378).
A worker pass is sufficient for handover only. For code, `--no-tests` requires a full gate record
such as one from `tools/quick_gate.sh --landing`. It reads
`<git common dir>/gate-results/<tip sha>.json` (which `quick_gate.sh` left for the branch tip) and refuses (exit 5, naming
the wanted record) when there is none, when the gate did not pass or when it was made on a dirty tree; a diff of text only
(`*.md`, `docs/`, symlinks such as the `.claude/skills` and `.agents/skills` links) needs none. Both modes keep the queue and the readiness check. In both modes a gate red on tests alone, every one of them red in main's stored result too, passes and is named in the log, `ACCEPTED shared red: <test> (main <sha>)` (`tools/gate_results.py accept`, ADR 0285); a new red, a failed check other than the tests, or no stored result of main still stops it. Use `--wait=MIN`, `--queue-wait=MIN` or `--after-package=MIN` for waits.

**Beside a live package only text lands** (R2, Fable's exits3 review 2026-12-04): a landing that is not the package's own and runs
tests or a bake (anything but `--no-tests` without `--bake`) is refused with exit 2, before it waits in the landing queue and again
once it holds it; `--after-package=MIN` waits outside the queue for the package's end instead, for MIN minutes from its start
(leaving the queue to a live package or a package queued ahead of it and taking its place again), and only the end of its own wait
time stops it (exit 2; FIX.1074). A package never starts while gate landings queued before it are waiting (`tools/lib/land_turns.sh`,
FIX.1226); packages still go before gate landings queued after them. Client and other tool branches
ride the batch; reviewed bake-pipeline branches ride the next batch that bakes (ADR 0524); landing-tool branches land alone between packages (R3). Every value option takes `=` (`"--session=Release train"`);
`--session X` is refused with exit 5 and says so.

**The shared checkout follows** (AGENTS.md principle 6). After the push, land.sh fast-forwards the shared checkout and syncs it.
When git refuses (a file in the way) or the sync does not finish, the landing stands but ends with `land.sh: RED:` lines (git's
words, where the checkout and origin are, the command to finish) and exit 7 (FIX.740); land_package.sh takes 7 as landed.

**The bake is decided, not chosen** (2026-11-07). After the merge `bake/needs.py` says whether `data/world` is fresh against
the merge result: fresh lands with the gate alone; otherwise it needs `--bake` (the release bake with its own verify, the props
layer, one commit of their outputs, then the gate), and without it land.sh stops with exit 5. No full tests at a landing:
they are the verifier's, run when the user asks.

**Background world upload** (BAKE.232). When `land.sh --bake` runs `bake/release.sh`, the store pushes `main` synchronously before
recording `data/store.json` and stages the new `world` commit locally under `refs/indemma/staged-world/<sha>` instead of waiting
for the `world` network push. Right after the bake commit, `land.sh` starts `tools/store.sh upload-world` in the background so the
`world` upload overlaps the landing gate (`STORE_UPLOAD_TIMEOUT`, default `1800`s). Before pushing `main`, `land.sh` waits for that
upload to finish and verifies that `origin` holds the exact `world` and `main` commits recorded in `HEAD:data/store.json`.

**Packages.** `tools/land_package.sh NAME [--changelog-file=F] [--spec-order=F] BRANCH...` lands several handed-over branches in
one run, under `tools/godot_slot.sh --package` (packages first: bakes and imports from outside wait, `bake/release.sh` refuses trials, so does `tools/preview_bake.sh`; plain tests and gates run beside it in the free slots, `GODOT_SLOT_PACKAGE_RESERVE` (2) kept for the package): one
reused landing worktree, the branches merged (a conflicting one dropped and named), the specs applied, the found layer
refreshed, the preflight, then `land.sh --gate --bake`. **One code runs it** (ADR 0323): the copy started fetches and merges; from
the moment the merge exists, the landing worktree's own `tools/land_package.sh` goes on (`--continue`, the same process and locks), so
every step and every module it names is the merged tree's (pkg26, 2026-12-11: main's copy named a module PERF.91 had moved).
**What a package is**: the lock on `godot-slots/package.live`, held by `godot_slot.sh --package` for the whole run; `godot-slots/package`
beside it only names it. Every check (`--package-status`, `--package-wait`, the slot rules, job.sh's queue, `tools/package_status.py`)
reads that lock, never a pid, and no reader removes it (a session in its own pid namespace once deleted a live package's record).
**Specs held already.** The changed specs are applied with `place_by_hand.py apply --force` in one call, in package order. Each is judged in its
turn, on the layer the ones before it left: one whose statements the layer holds, on the base and frame its rooms have now, is not written again.
The layout is asked once for all specs still to come, and again only after one was applied. `apply.log` says for each file "held already", or
"applying" with the reason and then "applied". A spec that cannot be applied (`FAILED:` with why) stops nothing: those after it are tried too
("tried only"), every one that failed is named, and the layer and `tools/place_by_hand/applied/` are put back as they were before the first of them. A resume applies the specs its new commits changed; the preflight checks every spec of the package.
Records never ride on a branch for main (ADR 0400): a conflict in the hand layers or the fact registry is merged by script; any
other conflict drops the branch. The tied tickets the package's room prints moved are written on the records branch at once.
While a package waits for slots, `godot_slot.sh` stops (SIGTERM, `HANG:` line in runs.log and on the board) Light jobs whose command
has run (since it got its slot, not since it joined the line) longer than `GODOT_SLOT_TIMEOUT_MAX` (900 s) and `--exclusive` waiters that hold slots. A Light job's timeout is capped at that value
(a package's own jobs and `GODOT_SLOT_UNCAPPED=1`, the release bake, are exempt); an `--exclusive` waiter takes all slots at once or none. The next line of `<storage>/landing-queue.txt` starts as it ends.
Batched by default: a starting package takes every waiting line of the queue into itself (one bake), and
`tools/landing_queue.py add NAME BRANCH...` puts branches into the line that already waits; `--alone` keeps a package apart.
`add` starts the queue when no package runs (FIX.789; `--no-start` only queues; `landing_queue.py start` starts it later).
To land one branch at a SHA, run `tools/land.sh --sha=SHA --name=NAME --session=... --gate` from the shared checkout: it makes
its worktree only once it is first in the queue, never one per waiting landing. Under `DISK_FLOOR_GB` free (machine.conf,
default 40) land.sh and land_package.sh make no new worktree and start no bake, and say so (exit 6 for land.sh).
The changelog comes from the merged branches' `Changelog:` trailers; a `--changelog-file` is used only when it is the one
file and nothing was dropped. A package whose world needs no bake but whose props layer is stale bakes the layer itself.
**Preflight (FEAT.357).** Right after the found step, before `land.sh` and its bake, `tools/preflight.sh` (about
a minute with no bake ahead; with one two to four, and about seven when the rehearsal bake has not passed on this tree before) runs what can fail without a bake: the Python modules of the preflight tier (`tools/preflight.py modules`: by rule those that read
committed data and no file the bake writes; `--why` gives every module's class; when `bake/needs.py` says a bake follows,
`modules --bake`: every module that needs no baked world, but those of the landing machinery and the change-only ones), every map-bound file checked against the map
(`tools/preflight.py map-bound`: the stamped files, `relief.json` through the bake's own refusal, the room-keyed files, and the tier's
modules that check the rest), and `place_by_hand.py check` of the specs the package applied (a stale, lost or clashing line fails,
and a hand space that binds no room; exits that do not meet are counted), and two pre-bake probes (Fable's exits3 review R4): the bake's input guards
(`python3 tools/input_guards.py`, a second: every stage's refusal of an input, such as found.json without `facts.masonry`) and the side
rules T0-T10 with the package's code on the kept release's world (`tools/preflight.py sides`, about 140 s beside the Python tier; the
bake-only files come by their recorded sums from `<storage>/preflight-sides/<key>/`, which release.sh writes after a verified release). The probe runs only when `bake/needs.py` says data/world is not the bake of this tree (a bake
follows); a package that needs no bake gets the line `sides: no bake needed` instead (2026-12-06: the probe was 2-3 of the 8-10
minutes of every no-bake package). Its line names the world it ran on; when it cannot run, the last line says `SIDES PROBE NOT RUN (why)`. When the kept world
predates this code's layout (an output this code's bake writes that the kept world's record lacks, or another edge-table schema), the
probe says `sides: LAYOUT CHANGED: the kept world predates X` and the preflight passes: the side rules run in the bake (ADR 0323). Any
other false red of new code on the old world (new rooms, a frame whose land the package brings) has one recorded way out, the
coordinator's `land_package.sh --sides-probe=warn:REASON` (a WARN in steps.log). When a bake follows, this tree's bake checks
run on the shipped world as well (BAKE.137; `tools/preflight.py checks`, about 80 s beside the side probe, on a copy made the
same way, with a scratch piece store): a check the branch tightened and today's world breaks fails the preflight by its name,
`preflight/checks/check-report.txt` holds the verify's lines. A world that lacks an output this code's bake writes, or of an
older layout (the edge table, the side plan, the side pieces, the way records), prints `checks: LAYOUT CHANGED` and passes; a
world that cannot be completed prints `CHECKS PROBE NOT RUN (why)`. A check is not judged, and named with the reason, when it is
judged against the bake's piece store (`door_secrets`, `layout_pieces`, `far_levels`, `land_place`), is `manifest`, or asks for
a file the world lacks: `surface_floors` is not judged while the keep lacks `rock.bin`. A red is excused only where the check
read a bake input that changed since the world's bake (a hand layer, the map, a table), and is then its own line, `checks: WARN:
red but excused: NAME: why: its first failing line`, in preflight.log and steps.log. What every check holds excuses nothing: the
limits `data/count_bands.json` and `data/verify_bands.json`, the vocabulary `data/vocab/`, and what loading the world alone
reads (`data/world/bake.json`). Any other red the package's own change repairs has one recorded way out, `land_package.sh
--checks-probe=warn:REASON` (a WARN in steps.log). When a bake follows, the rehearsal bake
(`tools/rehearsal.py`, [what it runs](tests-and-gates.md), three and a half minutes on a calm integrator, up to seven on a busy one, two runs beside each other; seconds when it is held)
runs the release's own steps on a made-up map. A step that stops or breaks its folder rule fails the preflight; a result that differs
between its runs, or a step with nothing to make, is a WARN and `REHEARSAL DIFFERS` in the last line, never a red; `REHEARSAL NOT RUN (why)` says it could not run. A false red has the
same recorded way out, `land_package.sh --rehearsal=warn:REASON`. A branch that changes the land itself can still fail only in the
bake. A red fails the package at step `preflight` (`<storage>/packages/NAME/preflight.log` and
`preflight/`); fix it on the branch and `--resume`. A module that checks committed files beside a baked one is split in two, so its
cheap half runs here (`tests/test_house_walls.py`, `tests/test_house_walls_baked.py`). The land gate and a resume do not run
a module again that passed and whose reads have not moved ([parts held](#parts-held-bake171)).
**Conflicts resolved and lists regenerated by script (FIX.1212).** `tools/lib/conflict_resolvers.sh` is sourced by `tools/land.sh` and
`tools/land_package.sh`, so both treat a merge the same way. `resolve_script_conflicts` settles, mid-merge, a conflict in
`tests/architecture_allowlist.json` / `tests/architecture_smoke.gd` (`tools/merge_allowlist.py`) and in the fact registry and its page
(`tools/facts.py merge`); any other conflict stays for the caller. `regenerate_shared_lists` runs after every merge (package branches,
a resume's merge of `origin/main`, the gate-red re-merge, land.sh's merge of main and of a moved main under the lock), before the
tests: `tools/tiers.py --write --tracked` and `tools/facts.py table --write`; it commits only a difference, only those two files. `--tracked`
takes the smokes and their headers from the index, so a smoke that only lies in the worktree is never listed, one deleted in the index
is dropped from `tests/tiers.txt` whatever the folder holds, and one tracked but missing from the folder stays listed. The facts table
reads only `docs/contracts/facts.json` and the page, so it has no such choice. A generator that fails stops the landing (land.sh exit 1,
before any lock or push; a package fails, naming the generator and `regenerate.log`). It prints one line when it committed.

**After the bake: every test once, then the failed ones alone** (the user, 2026-12-24: "We do bake, we run tests. All tests. Then we see
which tests failed, we fix them once by one, see if this is a small fix, neglectible or may be postponed. Then we rerun SINGLE TESTS and
land it"; the checks before the bake stay as they are). A package whose tests failed names them and stops; nothing restarts by itself. Fix
each, then `tools/land_package.sh --resume NAME fix/BRANCH`: when no bake is needed, `land.sh --gate --retest` reruns only the tests
that failed in the package's own last whole gate of this same baked world and have not passed since (`tools/gate_retest.py` names them), with the compile test and the lint checks, and lands. `--tests=a,b`
adds some, `--all-tests` runs every one, `--postpone=TEST:TICKET,...` lands with that test red, only by the user's word. A new bake, or a gate that did not
finish, means every test again.

**Resume (FEAT.326).** A failed package keeps `land/NAME`, its worktree and its bake (a failed run commits tracked leftovers there as
a WIP commit, so the next package cannot reset them). `tools/land_package.sh --resume NAME [BRANCH...]` continues it instead of starting
from main: `origin/main` (when it moved) is merged first, then the listed branches' new commits (the fixes); the shared lists (`tests/tiers.txt`, the facts table) are regenerated after every merge (FIX.1212), and the run starts at the first phase not done
(`<storage>/packages/NAME/phases`: sync, specs, found, preflight, props, bands, land; FIX.1074). A merge that brings new commits changed
the inputs: each phase after it runs for what they changed, and once a bake was kept, failed or finished, the preflight is narrow ([checks owed](#checks-owed-bake171)); a specs phase done before applies only the listed branches' new specs, never main's. `--bake-manual` is refused (exit 5) when main brings commits.
`--drop=BRANCH` takes a merged branch out again (FIX.1213): the rest are merged beside `land/NAME`, at the commits they had, and the package switches
to the result only when it is whole. A conflict (its files are named), a kept branch built on the dropped one, or a kill before the switch leaves the package as it was; a kill
inside the switch is finished at the start of the next `--resume`. The top of a stack can be dropped alone, its bottom only together with the top. `land.sh` merges `origin/main` again if it moved since, `bake/needs.py`
decides whether that needs a bake (a test, ticket or docs fix: none; a data or bake-code fix: a release), then the gate and the landing.
A failed bake is kept: `<storage>/packages/NAME/bake-kept` names its folder (`release.sh --kept-record`), and the resume's bake continues
it (`land.sh --bake-resume`): every step whose folder still holds (its done.json) is not run again; `--resume NAME --bake-from=TAG`
runs TAG and every later step from nothing, and `--bake-manual` with it takes the steps before TAG as the kept folder holds them. A plain run never resumes a kept bake (docs/current/bake-pipeline.md, "Resume of a failed bake").
A bake refused before its first step (found layout out of date) keeps nothing and leaves `bake-kept` as it was, so the next resume goes on from the run before it (BAKE.239). A phase
that never finished (`<storage>/packages/NAME/failed-phase` names where it stopped) checks the whole package. No `land/NAME`: exit 5. `--dry-run` prints the steps and the
branch's new commits and changes nothing. A plain run (no `--resume`) starts again from `origin/main`, as before; use it to drop a package.
A release that verified but whose store push failed (a GitHub timeout; FIX.671) is published before the resume's sync:
`tools/publish_pending.sh` pushes the world pack again, or only records it where GitHub took the earlier push, and commits
`data/store.json`; a world that is not one bake (`tools/store.sh world-pending` exit 3) or whose inputs changed is never sent, nor one no passed verify stamped
(world-pending 4): `land.sh --bake` bakes and verifies it. A push that fails again stops the resume before the sync.
The fact registry is checked on the merged package (`tools/facts.py check`, FIX.900: two branches can each pass the unchecked-row
ceiling and fail it together) before found, the preflight and a bake, and land.sh checks it again after each merge of main.

<a id="checks-owed-bake171"></a>
**Checks owed (BAKE.171, BAKE.239).** A resume with a kept bake whose preflight has passed once asks first only what the fix concerns and
runs what it left out at the end. After a failed bake it goes back to the failed step first; after a finished one it goes on to the gate, or to a
bake that takes the finished steps over when the fix needs one. The commit the whole preflight passed at stands in `<storage>/packages/NAME/preflight-at`. When a
fix is merged, sync, specs and found look only at what the merge changed, and `tools/preflight.sh --since=SHA --owe=FILE` runs the input guards,
the map-bound check, the applied specs that changed, and the Python modules that changed or that import or name a changed file
(`tools/preflight.py concerned`). That choice is an early look, never a proof: before it runs, every module, every spec, the
map-bound check, the bake checks and the rehearsal are written to `<storage>/packages/NAME/preflight-owed.txt`. `land.sh
--bake-first=SHA` then runs no gate before the bake but, when a `.gd` file changed, the compile test and the changed tests that
read no baked world; after the bake the whole gate runs once. Last, before the lock and the push, `land.sh
--owed-preflight=FILE` runs what is owed (`tools/preflight.sh --owed=FILE`). A part that passes is taken off the file; a red
one, or one without a slot, stays on it and stops the landing. A resume that merges nothing runs only the parts still owed. A
fix or a drop after that owes the whole list again, also when every part had passed: the emptied file stays and says that this
package has owed checks, until a whole preflight passes or the package starts anew. The side probe is not owed: the bake runs
the side rules itself. The bake checks are owed like the rehearsal; their `--checks-probe=warn:REASON` reaches the owed run too.
A narrowed run does not owe them but runs them before the bake when `bake/verification/`, `data/count_bands.json` or
`data/verify_bands.json` changed since the pass. A plain run owes nothing: it runs the whole preflight.

<a id="parts-held-bake171"></a>
**Parts held (BAKE.171).** A phase that runs again asks only the parts that need it. A part is one Python test
module, one Godot test, the side probe, the input guards, the map-bound check or the rehearsal, before or after the bake. It is held when it
passed and nothing it read has moved, and asked otherwise. There is no list kept by hand:

- The proof is what `strace` saw the part's own processes read (files, folder listings, files looked for and not there), kept with their sums by `tools/test_cache.py`
  (Godot tests) and `tools/part_cache.py` (the others) under `<git common dir>/test-deps/sealed`. The part's command, the settings it runs under and the gate's own tools count as read.
  The rehearsal keeps its own sum of all it copies or runs.
- **One switch, off by default: `TEST_RECORD=1`** (an environment variable `tests/run_all.sh`, `tools/quick_gate.sh`, `tools/py_tests.sh` and `tools/part_cache.py` already read;
  it is not a `machine.conf` key). Installing `strace` alone changes nothing: with the switch off the gate records no new traces.
  Turn it on after a measured trial of the slower recorded runs; to keep it on, export it in the shell profile.
- With the switch on, **`strace` must be installed** (`command -v strace`). Without `strace`, or with the switch off, each selected Python module runs again.
  A Git tree alone cannot identify untracked inputs, ignored bake outputs or the interpreter. The side probe, guards
  and map-bound check run each time. Godot tests use their own result cache.
- The key takes in `PATH` and `HOME` as found: `PATH` decides which interpreter or tool a name runs and which probes happen, and `HOME` decides which dotfiles and caches are read, and a list made on one value cannot predict the other. `TMPDIR` is left out: what a part makes there is its own and not read from outside, what it did not make is listed by absolute path and keyed by state, and `TMPDIR` is set per machine, so keying it would only cost holds.
- A read the reader cannot place makes the part unrecorded, never silently left out: a file below a directory handle the trace does not name, a relative path after `chdir` in a call for which the trace names no directory, a path through a link that leads out of the repository, an existing file whose name holds a line break, a read of `.git`, a network connection, a swap of two names, and `/proc/self/cwd`, `/proc/self/root` or `/proc/self/fd/N/...`. In a Godot test also a read through a link the test made. `/proc/mounts` counts by what it says and must say the same before and after the run. The tracer runs with `-y`, so handles carry their path and every successful open counts for the file the kernel names, whatever link or handle led there. In a Godot test a second hard link to a file of the repository makes the test unrecorded.
- A Godot test that is red under the tracer and green on the untraced rerun ends green with a `NOTE` line in the run's output and `TRACED-RED=N` in its result; that pass is never stored or held.
- The key also takes in the Python that runs the part, `BAKE_JOBS`, `SHAPE_LAND_ONLY` and every `MUME_`, `INDEMMA_`, `PYTHON`, `LC_`, `LANG` and `GODOT_BIN` setting, a symlink's target, the exec bit
  and a new `.uid` or `.import` file in a folder a part lists. A compiled `__pycache__/X.cpython-NN.pyc` read counts as a read of `X.py`, a read through a link the part made counts as a read of its target (a Godot test is unrecorded then),
  and a trace counts only when every process has its exit line and every line was read; otherwise the part is asked.
- Asked every time: a red, cut-off or NO SLOT part; one that reads git, the network or another process, or whose files moved while it ran; a Python module that runs
  Godot; a side probe that said LAYOUT CHANGED; a part whose pass is older than 24 hours (the rehearsal has no such limit).
- A recorded run is slower. A module that is red or timed out runs once, never again for the trace, and its list is not kept.
- Not seen: the time of day; for files outside the repository and the store, and for those over 16 MB, only size and time of change count.
- Each log has a line `part: NAME asked (WHY)` or `part: NAME held from HH:MM`, and a sum: `preflight: parts:` in preflight.log and steps.log, `quick_gate: parts:` in land.log.
  `PY_TEST_REUSE=0` turns off the holding and the tracing alike (every module runs plain); leaving `TEST_RECORD` unset or `0` turns recording off.

**Every fault at once.** The preflight and both halves of the gate finish all their parts, whichever is red. The merge names every missing, unmergeable
or conflicting branch, the sync also checks the ids when the import is red, and the specs phase names every spec that cannot be applied. Facts, publish and found stop at once: what follows them needs their result.

`tools/package_status.py NAME [--json]` (FEAT.391, read-only) shows a package's attempts in order, where each failed, the evidence files (`land.attempt-N.log` keeps an earlier attempt's land log) and the next command; a run that is not landed is never shown as landed.

Wait for a package with `tools/wait_for.sh package-NAME` (its job record), never with pgrep. A running package says what it
waits for (R7): `package_status.py` prints `NOW waiting in the landing queue behind X for N min` and `NOW waiting for slots N min`,
and `wait_for.sh package-NAME` ends with exit 3 (`WAITING: ...`; the package still runs) once either passes `--wake=S` (300 s).

A landing that carries a bake (`data/world/` but `bake_pending.json`) or changes `data/release/` runs the release closure check itself (`tools/release_check.py`): skipped is refused
(exit 5: run it in a checkout with the store, `tools/store.sh pull`), failed stops (exit 1).

**Exit**: 0 landed, 1 tests failed (or `tools/facts.py check` refused the merge result), 2 lock not taken, 3 merge conflict
(resolve in the worktree and run again), 4 push refused or main kept moving, 5 usage, state, a worktree that is not ready, a refused gate record, CHANGELOG.md
edited by the branch or a fresh `data/world` that is not verified and published (`world-pending` 4: no passed release verify stamped it; 0: verified but `data/store.json` does not record it yet), with the hint to publish it (`tools/publish_pending.sh NAME` or `land_package.sh --resume NAME`), never a bare verify, 6 under the disk floor (no landing
worktree, no bake), 7 landed and pushed but the shared checkout behind (its `land.sh: RED:` lines say how to finish; a land job
ending 7 is landed), 75 no slot (below). **Traps**: take `--gate` when main moved under the branch; a lock without a pid is never removed by the script;
each landing appends a line to `<git common dir>/landing.log` (with how far the verifier is behind main).

**No slot (FIX.1345).** 75 has one meaning along a landing: a Godot of the import, the gate or the bake got no slot or no memory. It is
neither pass nor failure, and a true red beside it still wins (exit 1, handled as any red). The same holds for `run.sh`'s own import of a test or tool script, `tools/place_by_hand.py`'s probe, the preflight and a Python test that raises `NoSlot` (`tools/python_test_timeout.py`; `py_tests.sh` lists it in `noslot.txt`). `tools/godot_slot.sh` writes the reason of each
such refusal to `godot-slots/refused.log`, and `--refusal=SINCE` prints this worktree's largest one; `land.sh` and `land_package.sh` say it
as `NO SLOT ...` and end with 75. Nothing is pushed, no branch is dropped, `land/NAME` and its bake stay. A bake step that failed
after its job was refused ends `bake/release.sh` with 75 and its kept run goes on with the resume. When the import after the merge gets no slot,
land.sh takes the merge back, so the next run sees the change and imports it. `--resume NAME` without a branch right after a NO SLOT may
still drop a red branch, as the interrupted start could (`<storage>/packages/NAME/no-slot`).

**The hold.** The next package would meet the same shortage, so a package that ends NO SLOT holds the queue (`tools/landing_queue.py hold`,
record `<storage>/landing-queue.hold`): its `--resume NAME`, with its options, is first, and nothing starts from the queue. The recorded
job `landing-hold` holds no slot, ticket or lock and asks once a minute `tools/godot_slot.sh --room=KEY`: could the refused job start once
the slots' own commands have ended, by the rules of a real start? Two yes in a row start the first line. It gives up, with one notice and
the queue still held, after `LANDING_HOLD_MAX` (6 h), at the same package's third refusal running, when the job can never fit, or when
the question fails five times. `tools/landing_queue.py show` and `package_status.py` say what holds it. `add`, `resume` and `start`
only queue meanwhile, and ask afresh where the job gave up or died (a reboot); `start --now` goes on at once. Gates, previews and
`land.sh` landings are not held. A package started by hand goes past the hold. The held package started by hand ends the hold; its waiting line
leaves the queue only when that start names every branch and option of it, a line without `--alone` is batched in as always, and any other
stays queued (steps.log says what the start did not name). Whoever looks next tells once that a hold's job is gone (killed, a reboot);
the machine's beat looks too, and a job in another pid namespace counts as there while the record shows it still asks. **Queue only from
the shared checkout** (`tools/landing_queue.py` there): a held line lies in the hold's record, so an older copy of the tool in another
worktree cannot start it, but such a copy knows no hold and starts the lines behind it. A package whose wait for the bake lock ran out (`PACKAGE_LOCK_WAIT`) goes back first the same way, and the queue is held until
that lock is free. Where the shared checkout's queue tool is older than the package's, nothing starts and the notice names the command.

### The machine lease

(BAKE.189, ADR 0550) From the start of its bake until it has landed the test machine is one package's (`tools/machine_lease.py`, record
`<storage>/machine-lease.json`; not "the hold" above, which is the queue's). `land.sh` takes it for a package right before the bake, when the tests before the bake have
passed; it stays through every failure and `--resume` and goes with `LANDED`. A package without a bake never takes it. What ran already ends undisturbed: the
bake waits for it (30 min at most) and says for what. Meanwhile:

- a slot job (`godot_slot.sh`) or a Python run (`py_tests.sh`) of anybody else ends at once with 75, neither pass nor failure, naming the holder. Test on the rented machine;
- other packages wait (`add` starts one, which takes the later lines along when it goes on), and so do `job.sh --when-free` and `land.sh --after-package=MIN`; a plain
  `land.sh` with tests, a preview and a bake by hand are refused as beside a package. Text landings go on;
- the user's own game is never refused or delayed: `run.sh` starts it, and its import in the shared checkout does not look at the lease.

A session that fixes the held package says so on each command: `MACHINE_LEASE=NAME tools/quick_gate.sh x_smoke`, `MACHINE_LEASE=NAME tools/py_tests.sh OUT test_x.py`.
Each such command, `tools/preview_bake.sh` too, is a sign of work for as long as it runs, and so is the package; `tools/machine_lease.py renew NAME` is one while you read or
edit. 30 minutes after the last sign the lease ends by itself, also after a package that was killed; a reboot ends it too, and the package's `--resume` has it again. A package given up: `tools/machine_lease.py release NAME`. `show` says who has the
machine. A record that cannot be read is moved aside, said once, and holds nobody.

### Candidates of the next bake

(BAKE.189) `tools/bake_candidates.py add BRANCH...` when a branch is meant for the next bake, `list`, `drop BRANCH...`. Each line is read
from the gate record of exactly the commit that was added: `green`, `waits for the bake` (red only in tests the gate says need the new world), `red`, or `not tested`, with the
command that tests it on the rented machine (nothing is started). A branch that moved is not tested until it is added again. A starting package writes its candidates that are not green into
`steps.log` and refuses none; the landing drops those that landed. The rented gate brings home only the record of a gate that passed; after a red one run `rented.sh fetch RUN`.

`tools/sync_checkout.sh [--to=REV] [--from=REV] [--local] [--no-import] [--background]` is the one place that knows what a
commit needs beyond git (store pull, native libraries, Godot import); land.sh, the verifier, the remote gate and the
worktree setup call it. `--to` does not move the code while a game runs from that checkout (exit 75: close it, run it again), and
a native library that is not there is named with the way it was left out. `tools/install_hooks.sh` installs `tools/hooks/pre-commit` (conflict markers, files over 95 MB, `*.import`,
a new `.gd` without `.uid`, edits to CHANGELOG.md, world_overlay.json from a worktree, absolute home-directory paths); not installed by default.

`tools/package_locks.sh COMMAND` (land_package.sh starts itself through it) takes the bake lock (`BAKE_LOCK`, else `<storage>/bake.lock`)
BEFORE the package marks itself live or holds a slot, then runs COMMAND with `BAKE_LOCK_HELD=1` (bake/release.sh then takes none): a bake
from outside that holds the lock and needs a Godot slot can never wait for a live package that waits for the lock (2026-11-14/15). While
it waits it leaves `package-waiting` beside the lock, so a preview started later waits behind it. The lock is the inherited descriptor 7:
a child that outlives the package closes it (`7>&-`). `PACKAGE_LOCK_WAIT` is the seconds to wait (7200; exit 75 then, and
a landing package goes back first into the queue, which is held until the lock is free: "The hold" above).

## MMapper half of a landing

**For**: a task needing an MMapper commit. The record carries one line, `MMapper: <https URL> <branch> <SHA>` (all three; a
URL, never a remote alias; no other line of a record names an MMapper SHA: `task_index.py check` refuses both). `land.sh`
fetches the MMapper remote with that URL (`MMAPPER_REPO`, default `../MMapper`; `MMAPPER_REMOTE`; target branch
`MMAPPER_BRANCH`, default `mume3d`) and refuses (exit 5, before the queue, merge and gate) unless the SHA is on
the target. The SHA on another fork branch: `tools/land.sh --session=... --gate --mmapper=<branch>`: that branch must contain the
target; once the gate passed and the lock is taken it is pushed onto the target (fast-forward only) BEFORE Indemma's push, so a
failed gate publishes nothing (the MMapper build script of AGT.14 runs its tests first, once it exists). After every landing
the MMapper checkout's target branch fast-forwards from the fork and `land.sh` prints `MMapper: ... rebuild needed
(the build script) when the head moved. **Traps**: push the SHA to `lachupe` first; the refusal names the remote, branch
and (when it is on the record's branch) the `--mmapper=` to use. **The GUI line** (FIX.722): the target is the user's
mapper, so a branch without its GUI (MMapper's main-window and display folders, `MMAPPER_GUI_PATHS`; the embedded core's
`exp/core-backend`) never reaches it: `--mmapper=` refuses such a branch; a record naming one is checked on that branch and
nothing is pushed (no `MMAPPER_REPO`/`MMAPPER_BRANCH` by hand); the checkout is never fast-forwarded onto a target without
the GUI (it stays, with a note: restoring the target is the user's call).

## CHANGELOG

Written by `land.sh` at the landing, never by the branch (a branch that edits `CHANGELOG.md` is refused): one grouped entry per
landing, from `--changelog-file=FILE` (a complete `## YYYY-MM-DD title (ids)` entry), `--changelog=TEXT`, or the `Changelog:`
trailers of the branch's commits (a file or text given wins; the trailers are read only when neither is; first line the title, indented lines the body, as git folds a trailer; it must sit in the
message's last paragraph, beside `Co-Authored-By:`, with no blank line between, or git does not read it as a trailer). Reason and
result; long dumps go to the task. The entry is one commit on the merge result, added after the gate passed and taken back
if the push does not happen. Keep the file short:

```
python3 tools/changelog_roll.py --dry         # "nothing to roll", or what would move to the archive
python3 tools/changelog_roll.py               # rolls entries older than 7 days / past 300 lines; --max-lines, --max-days
```

The archive goes beside the main checkout, not into the repo. `tools/changelog_add.py` (so `land.sh`) rolls after each entry; run it by hand for a roll alone.

## Task records

**For**: one canonical Markdown record per task in `docs/tasks/backlog/{mapedits,fixes,features,perf,bake}/`; `TODO.md` and the
indexes are generated. See [refinement and closure](../agents/issue-tracker.md).

```
python3 tools/task_index.py show FEAT.82                       # one record
python3 tools/task_index.py list --kind=mapedit --priority=P0  # filtered, tab separated; bare `list` is compact
python3 tools/task_index.py find "Bree"                        # id, status, path: ids, former ids, titles, bodies
python3 tools/task_index.py new --kind=mapedit --title="Bree gate, closer to the road"   # WRITES a record; reserves the ID on origin
python3 tools/task_index.py set FIX.12 needs-verification      # status (clears the owner of a finished record); `done` is refused with what is missing (ADR 0521)
python3 tools/task_index.py assign FIX.12 --track="House kit"  # the track that owns the ticket; `--clear` removes it; the assigned category is derived
python3 tools/task_index.py close FIX.12 --quote="WORDS" --day=2026-12-21 --source="chat"   # the user's own word closes it, never a session's opinion
python3 tools/ticket_review.py closing                         # read only: every landed ticket still open, `closes` or what is missing
python3 tools/accept.py [IDS...]                               # the user's Done/Broken/Skip page (stage `user` only); then `accept.py apply RESULTS.json` (written on the records branch at once); a ticket with a `## Cases to check` table opens at any stage and lists its rooms
python3 tools/accept.py --questions                    # only the open `## Question for the user` sections (also listed above the tickets on the plain page); answers land under `## Answer DATE` with apply
python3 tools/task_index.py rename PERF.48 --kind=bake --dry-run   # a new id of another kind; shows each line that changes, then without --dry-run one commit
python3 tools/records.py commit -m MSG PATH...                 # publish records edited by hand (docs/tasks, docs/adr, docs/plan, docs/decisions)
python3 tools/task_index.py check                              # "Records checked: N records", else what breaks a rule (hand edits first)
```

**Traps**
- The records live on the branch `ledger`, apart from main (ADR 0400, tools/records.py). Each checkout holds a copy in
  `.records` and links `docs/tasks`, `docs/adr`, `docs/plan`, `docs/decisions` and `TODO.md` to it. Every tool that
  changes a record (task_index.py, land_stages.py, accept.py, verify_tickets.py, ticket_review.py, finds.py) publishes it
  there at once: one commit and a push, no branch, no gate, no landing, never the landing lock. A hand edit is published
  with `tools/records.py commit`. A writer behind the branch merges line by line, then by ticket blocks; only the same
  lines changed twice are refused (sync and write again), never lost. `TODO.md` and the pipeline view are written into
  the copy after each sync and write, never committed.
- `new` reserves its number through origin (`refs/tickets/<ID>`, one push, refused if taken). Offline it refuses.
- `rename` keeps the old id in `renamed_from`. Every command, the board and a `Fixes:` trailer resolve it to the ticket that
  holds it now, so branches and commits with the old id need no change (ADR 0522). Quotes, dated lines, decisions and finished tickets keep it.
- A ticket of a kind added later (its kind, id prefix and folder are all unknown to the checkout) is left out and counted; merge
  origin/main there. An unknown kind beside a known prefix or folder is a damaged record and stops the command.
- A branch for main carries no records (`tools/handover_check.sh` refuses one); its commits name the ticket they close
  with a `Fixes: ID` trailer, and land.sh refuses a trailer naming a ticket no record holds.
- A branch handed over for a ticket must name it in a `Fixes:` or `Root:` trailer (FIX.1189). A record claims the branch
  when its stage is gate, package or baking and its `branch:` is the branch, its `@sha` is one of the branch's commits, or
  origin's copy of that name is merged. `tools/handover_check.sh` fails such a branch without the trailer, land.sh refuses
  it (exit 5, before the merge; `--sha` and text-only landings too) and land_package.sh drops it before merging it. Fix it
  with the trailer, or move the record back to `fixing` when the branch does not finish the ticket.
- A task's remaining scope and status say what is left; set `needs-verification` for finished work; it closes by the rule of ADR 0521.
- `assigned` is a derived category: an `open` ticket with no pipeline stage and a track (the `track` field, a goals or bake-track listing, or owner/assignment). Never write `status: "assigned"` into a record; old checkouts reject unknown statuses. `assign ID [ID...] --track=NAME` writes the optional `track` field, which old checkouts ignore.

## Screenshot check

For new tickets follow [the evidence route](../agents/issue-tracker.md#refine-once-before-fixing).
A usable saved pose gives the reported room its player view and overview, plus requested sides.
A retake restores the fuller set and adds the named direction. A pass closes a reviewed ticket (ADR 0521).

**For**: no ticket reaches the user's page unchecked. The landing (land.sh, so land_package.sh) stages each ticket with a stored request camera a landed
commit's `Fixes:` trailer names (`tools/land_stages.py`) to stage `shots` and writes `landed: "<sha> <day>"` into its record,
in one commit beside the CHANGELOG entry. The trailer is the ONLY source of "landed" (FIX.791): an id in a subject, a body, a
branch field or a file name lands nothing, so an intake, verdict or triage commit can never put a ticket on the page.
A fix commit carries it in its last paragraph, like `Changelog:` (`Fixes: MAPEDIT.1119, MAPEDIT.795`); name only the tickets
the branch really changed, never one it left. The package prints those tickets' rooms (tools/room_fingerprint.gd --rooms: the room's view, the space roots and side doors a window draws for it, tools/lib/space_roots.gd, and what the bake
lays round it: particles, ground cover, mist, light, land, water, cave rock and its house, each asked of its owner, tools/lib/room_around.gd; sound, the forest filler,
the distant map and exit lines are not in it; it holds what was baked to the last step of its rounding, so land that moved by millimetres near a
rebaked place also reads as changed, which only leaves the word to the pictures) on
main's world before its merges and on the landed world after; tools/room_changes.py writes per ticket whether they changed
(<storage>/room-changes/ID.json, steps.log "room changes: N changed, M UNCHANGED"); an UNCHANGED ticket goes back to the
pool at the feed with a `## Verification DAY: failed` section (steps.log "feed: held"), so it never waits for pictures;
"unchanged" is written only where the landing carries a new bake (`data/world/manifest.json` changed) and the ticket's branch as
merged (for a tied one, its root's branch) changed something the bake reads; a window, the log, light or a shader gets no word
and stays where the closing rule put it (`land_stages.not_baked()`, room-changes.log "unchanged, no word", FIX.1571);
two prints of different formats (the file's `_format`) give no word: no ticket is judged changed or unchanged and the pictures decide; capture shows the word to the verifier and apply refuses a pass on an unchanged room (FIX.791 step 5). After each package the coordinator runs:

```
python3 tools/verify_tickets.py capture --queue          # or IDS...; --plan-only; --local (this machine's Godot)
python3 tools/verify_tickets.py judge DIR                      # the independent verifier's brief
python3 tools/verify_tickets.py apply DIR/verdicts.json        # on ledger at once: pass -> done if reviewed, fail -> open backlog
```

For legacy tickets `capture` plans up to three rooms (the request's viewed and current room, numbers in the title, a FIX's named
rooms) and per room a play view towards each side the user named (north ... ; north and south when none), the eyes on that
side, up/down views when named, an overview and a close view; all in ONE off-screen Godot on the test machine
(`VERIFY_SSH`, default ssh to the test machine; its checkout `VERIFY_DIR`, i.e. landed main) through `tools/verify_capture.sh`, a Light job
that waits for a running package. DIR (default `<storage>/ticket-shots/DATE-HHMMSS`) gets `<ID>/<room>-<view>.png`,
`<ID>/ticket.md` (rooms, the user's words and last "broken", the fix's Outcome note) and `index.json` (with the main sha drawn).
The verifier reads every picture and writes `{"ID": {"verdict": "pass"|"fail"|"retake", "reason": "...", "look_at": "..."}}`: pass
only when the room matches the user's words; unclear pictures stay at shots for a retake with a named view. `apply` refuses the whole file on an
unknown id or verdict and changes nothing the second time; a fail appends `## Verification DATE: failed` with the reason and
the picture paths. Only `user` tickets reach `tools/accept.py`; there is no switch to force others (FIX.791), it prints the counts instead.

## Coordinator rules and lessons

The standing rules behind the skill indemma-run-batch (moved from AGENTS.md, 2026-11-28).

- **The batch loop and its recovery are skill indemma-run-batch** (the one statement; ADR 0140 one builder; the user,
  2026-11-14: "collect a few changes and land them at once", 2026-12-01: "solo warrior"). A red package is fixed on the
  branch and resumed (skill indemma-run-batch step 6); a branch is dropped only when it cannot be fixed within the hour.
  One exception the package makes itself (FIX.791 9c): a gate red that only some branches reach (tools/package_culprit.py:
  the branch that edits the red test, else those whose change picks it) drops those branches, merges land/NAME again with
  the rest and queues `--resume NAME` first (tools/landing_queue.py resume); the dropped branches go back to their sessions.
- **No routine trial bakes** (the user, 2026-12-06), with one exception (the user, 2026-12-25: "If we get a machine for that..."): one trial for
  each bake window, on the finished merge, by who builds that merge, on a machine that is free for it, never on arch beside a landing.
  `python3 -m bake.look_ahead trial --store=<storage>/bake-store/indemma-landing/pieces.sqlite` runs the steps the merge wakes in a throwaway
  copy (BAKE.191), names each red one and places nothing; after a mend `--go-on` runs what the mend woke. It is refused beside a package or a
  bake, and a landing stops it. The machine must let a step run sealed (bwrap), or undeclared reads stay unseen. Check bake inputs, keys and
  post-bake tests before handover all the same. The landing package produces the release.
- Follow the [stage and evidence table](../agents/issue-tracker.md#evidence-and-closure). The landing routes
  test-only work to gate proof or `prove_by`. Use `capture --queue` for the oldest pending picture batch.
  A full `capture --stage=shots` is an explicit backlog pass.
- **Verify each ticket before acceptance.** Run the appropriate check from the table above. For visual work,
  run `python3 tools/verify_tickets.py capture --queue` after each package.
  A verifier judges each picture (see "Screenshot check"). Never mark a map edit verified from a green gate.
- **The WHOLE room** (the user, 2026-11-15, after MAPEDIT.800 passed with one odd wall and a grey floor): every side, the
  floor and the look against the user's words, by the worker before staging and by the verifier. A ticket closed as a side
  effect of a code rule stays `fixing` until its own picture.
- Propose TODO changes in the task.
- Lessons of the night 2026-11-21/22:
  - Before a package, on the merged integration branch: `tools/merge_survival.py BRANCH...` (every added line still there).
    A conflicted hand layer goes through `tools/hand_merge.py`, never a hand resolution (lost HS.685-687 cost a bake).
  - A red at the release verify (step 3y, 7y, 7sy, 7ky, 8y or 10; it names its check): prove the fix offline on the failed bake's own land (the landing worktree's
    `data/world`), then `tools/land_package.sh --resume`, not a new package (s1122h → s1122i baked everything again).
  - One rule for stage and verify: an exception a bake stage gains is read by the release verify through the same
    function (the E21 rock door and the gem thresholds passed their stage and failed the verify).
  - A hand statement that does not move the bake is a mechanism fault, not a reason for another statement: find the
    stage that reads it. Broken-ground and walls classes are fixed by a map-wide detector, one fix of the mechanism, and
    the detector as a ratchet (the user, 2026-11-22: "fix the broken mechanics, so that all of the issues disappear").
  - Dry fits see only their stage's input: check a gem's result on the final land (R6) or in the bake's rule check.
  - After fixing named reds, rerun those tests uncached (`tests/run_all.sh --no-cache NAME...`), not the whole verifier.
  - Remove a landed worktree and its `storage/tmp` scratch right after the landing (about 7 GB each on the test machine).
  - A generated special-place model: a place study first (rooms around, lore, exits and leaves), Fable reviews the
    prompt, the user approves the price, `tools/gem_spec.py check` at install.

## Hand-over

**For**: report branch, SHA and gate evidence so the integrator can land without asking.

```
tools/quick_gate.sh --landing --add-test=clashes_smoke  # hand-over gate plus the clash check
tools/handover_check.sh --what="FEAT.80 mput in worlds" --left="a look in the live editor"
git push -u origin feat/my-edits
```

`handover_check.sh` refuses (exit 1, each check named) unless: no tracked file is modified; the branch lands on origin/main as it is
(at most `--max-behind`, default 5, commits behind, or up to 60 when a trial merge is clean; a conflict with main is
refused and named); `store.sh check` passes; the import is newer than the merge; a
passed gate record exists for HEAD with no red beyond main's; the branch holds no claim (`claim.sh --release`). On success
it prints the hand-over line: branch, SHA, gate line, reds shared
with main, what is left, and the notes: `NEEDS BAKE` (the checks of the baked world that wait for the package's bake: the
plain gate passes with them when `bake/needs.py` says the branch needs the bake) and `CONTAINS` (another unlanded branch
merged into this one). **See** on a fresh worktree: `FAIL: no gate record for HEAD ...: run tools/quick_gate.sh`.
**Traps**: check the project Git identity, stage named files, put reason, result and the unverified parts in the commit
body, and never push main yourself.

## A failed package is not lost: recover and continue

Seen in packages wide1229b and wide1230 (2026-12-29/30). **Keep the same package**: fix, commit, push, then
`rm -f ~/mume/storage/jobs/package-NAME.status` and
`tools/job.sh start package-NAME -- env TEST_TIMEOUT=1200 tools/land_package.sh --resume NAME [BRANCH]`.
Logs: `~/mume/storage/packages/NAME/` (`steps.log`, `land.log`, `land.attempt-N.log`).

- **The cheap resume:** merge the fix by hand in the landing checkout (`git merge --no-edit origin/BRANCH`), then resume
  with no branch listed. "The merge brought nothing new" keeps the passed phases, the ~11 min preflight included.
- **Preflight red** (nothing baked yet): fix all the failed modules at once, not one per resume.
- **Rehearsal "not run", too many kept folders:** remove your own old folders in `storage/rehearsal`, nobody else's.
- **Gate before the bake red** (ruff, a unit test): fix, cheap resume.
- **A bake step or its verify fails** (step 3: sides closed by nothing; step 7y: a height point): fix the data or take the
  change out (the user decides if it is visible), resume. It continues the kept failed run at the failed step; do not
  start a fresh bake.
- **Found layout out of date** after a hand layer changed: **before** resuming run
  `tools/found_refresh.sh --map=<landing checkout>/data/map` and commit `data/overlays/found.json` by name. Forgetting it
  left an empty failed run, the next resume continued that one, and the whole bake ran again (20 min).
- **Gate after the bake red:** first see what needs no rebake. A generated list is made again and committed
  (`tools/warm_kinds.sh`). A test or bookkeeping fault goes to the next landing (below). Bake code or hand layers rebake.
- **Red the user agrees to land with:** `--resume NAME --postpone=TEST:TICKET,...`. Only after a whole gate has finished;
  only with the user's word; the ticket carries the fix.
- **A resume replays steps already done**, with what they wrote then. After fixing what a step writes, look at the output
  itself (a home path stayed in `data/world/manifest.json` this way; never push one).
- **Only the manifest changed:** all steps replay, about a minute. Do not fear that resume.
- **To stop a running package:** TERM the whole process tree of `godot_slot.sh --package=NAME`. Never wait with
  `pgrep -f` on a pattern your own command contains.
