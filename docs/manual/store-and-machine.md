---
status: current
checked: 2026-12-15
---
# Store, machine and probes: commands and examples

Setup of a clean machine: [setup.md](../setup.md). Policy: AGENTS.md "Verify".

## Where a file goes

Start with the owner of the file. The Git links below name the repositories. The tools resolve siblings
beside the main checkout even when run from a worktree. Existing `mume3d*` folders work alongside the
new `indemma*` names. To see the parent folder run `python3 tools/store_paths.py beside`.

| Owner | What goes there | How to locate or verify it |
|---|---|---|
| [indemma](https://github.com/lachupe/indemma) | Game, tools, bake, engineering docs, ADRs and ticket records. The tracked [map seed](../current/map-seed.md) owns rooms and exits. Reviewed game data and asset manifests live in `data/`. | `git remote get-url origin`, `python3 tools/store_paths.py map` |
| [indemma-libs](https://github.com/lachupe/indemma-libs) | Shared C++ core, text parsing, protocol and position sync. The Godot wrapper lives in Indemma. | `python3 tools/native_libs.py libs-dir` for the local build. CI uses main or the selected ref. |
| [MMapper fork](https://github.com/lachupe/MMapper/tree/mume3d) | Separate mapper and protocol adapter. Its `mume3d` branch pins the shared libraries as a submodule. The [protocol contract](../specs/mmapper_frontend_protocol_spec.md) lives in Indemma. | In MMapper run `git remote -v` and `git submodule status external/indemma-libs`. A leading + means the checkout differs from the pin. The fork is `lachupe` in the shared checkout. Never push to upstream. |
| [indemma-release-kit](https://github.com/lachupe/indemma-release-kit) (private; its clone's folder is `indemma-store`) | Asset library, map exports for import, Arda and bake inputs. Each baked world is a file on its draft release `baked-worlds`. Indemma pins files and pack manifests in `data/store.json`. | `python3 tools/store_paths.py repo`, `tools/store.sh check`. Only store tools change the files. The [release set](#the-library-and-the-release-set-assetspy) chooses what ships. |
| [indemma-knowledge](https://github.com/lachupe/indemma-knowledge) (private) | Game and lore studies, questions, methods, prompts, findings and illustrations. Start a study here. Commit the data the game consumes to Indemma. | `python3 tools/store_paths.py knowledge`. Check the branch before citing a finding. Public sharing requires a separate reviewed extract (ADR 0141). |
| [indemma-status](https://github.com/lachupe/indemma-status) (private) | [Board](status-board.md) events, messages, answers, topic notes and machine snapshots. Tools write this repository. A board click leaves the ticket record unchanged until applied. | `tools/status.py setup` on first use, then `tools/status.py board`. The usual sibling can be overridden with `INDEMMA_STATUS_REPO`. |
| `keep/` outside Git | Paid or irreplaceable originals, picture inboxes, vendor kits, raw reading runs and archives. Preserve these files. | `python3 tools/store_paths.py keep`. Backups are manual. |
| `storage/` outside Git | Regenerable trial bakes, captures, logs, reports and scratch. Temp and scratch files live under `storage/tmp/<agent>/<session>/<ticket>` (resolved via `tools/machine.sh` `$SCRATCH`/`$TMPDIR` and `tools/store_paths.py scratch`) so finished sessions and tickets sweep cleanly (`tools/sweep_scratch.py`). The job and package tools own their live records. | `python3 tools/store_paths.py storage`, `python3 tools/store_paths.py scratch`. Preserve the finding in the ticket or study before clearing your scratch. |

[Player releases](releasing.md) use GitHub Releases for the base and for a single cumulative
delta. Private source repositories are development inputs. See ADRs 0096, 0141, 0188, 0196, 0265 and 0306.

For a cross-repository task record the branch and commit of each input in the ticket. Verify each
checkout with `git status -sb` and `git rev-parse HEAD`. A successful store check verifies the installed
inputs. It can still report missing local originals in `keep/`.

For the group reader, check that the knowledge checkout contains both prompts before preparing a run.
On 2026-12-15 only `reading/gr1-1208` held them. If absent from main, use `git show` in the knowledge
checkout to extract each file at the recorded revision to your own scratch folder. Pass the extracted
file as `--prompt FILE` to the corresponding `tools/readings_group.py` command.

| Command | Knowledge input |
|---|---|
| `prepare` | [Group reading](https://github.com/lachupe/indemma-knowledge/blob/a56cac6e7b5c91371b7a776b6e8602725a71e965/prompts/group-reading-gr1-2026-12-08.md) |
| `rollup` | [Group rollup](https://github.com/lachupe/indemma-knowledge/blob/a56cac6e7b5c91371b7a776b6e8602725a71e965/prompts/group-rollup-gr1-2026-12-09.md) |

## store.sh

**For**: the files kept out of Indemma's git (maps, bake outputs, model and texture packs) in the private repository
`indemma-release-kit`, cloned beside the checkout as `indemma-store`; `data/store.json` is the record in git. Subcommands live in
`tools/store_check.py`'s header.

```
tools/store.sh check                 # records against this machine: missing, differing, extra (read-only)
tools/store.sh pull                  # git pull the store, take the baked world's release file, put every pack where it is read, then check
tools/store.sh pull --local          # the same without fetching (a worktree's setup uses it)
tools/store.sh push --only=world -m "Release bake 2026-10-24"   # the bake as a release file of its own, store.json's world entry
tools/store.sh record                # only rewrite data/store.json from the store checkout's HEAD
tools/store.sh restore [NAME]        # the sets a pull kept (storage/store-kept/), or put one back whole
tools/store.sh provenance [--record] # FIX.605: data/asset-provenance.json's sha256 against the installed files (land.sh refuses a mismatch); --record writes the installed ones
```

**See** (check): a table `pack  want  have  missing  differing  extra  folder` per pack, last line `OK: every file the
records name is here`; exit 0 only then. **Push**: `--only=PACK,..` one pack; `--take-mine` / `--keep-store` when another branch pushed a version of the pack; `--big` above 1 GB;
`--add-map=FILE[:NAME]` keeps another map without making it current. Never forced. A push writes only
the entries of the packs it sent. On a conflict it names the file and stops. After a push, commit `data/store.json` on
your branch.

**A new MMapper map** goes through [map intake](new-map-intake.md). The store keeps the export
for three-way merges. Only a reviewed change to `data/map/` changes the game's map (ADR 0265).

After the rekey, and after any hand space laid for the new map's rooms (a new instance, a rejected rules' patch), check
that every hand space entry still binds rooms (FIX.660: Farthing Lane's instance listed its rooms as `members`, the
rules' word, and was ignored without a failure):

```
python3 -m unittest tests.test_hand_spaces_bound                 # offline: each names its `rooms` or a space found.json holds
python3 tools/place_by_hand.py check SPEC                                # with the map: any UNBOUND hand space fails it (exit 1)
```

A hand's own space lists its rooms as `rooms`; `members` belongs to a rejection only (a layer saying it elsewhere does
not load). An UNBOUND entry names a space the rules no longer find (point it at the space that holds its rooms now, give
it its `rooms`, or turn it down) or lists only rooms the map lacks (rekey them).

**The keep/ rule** (the user, 2026-10-22, widened 2026-10-29): sources live in `keep/` beside the checkouts
(`tools/store_paths.py keep`), never in the store, which holds only `packs/`, `maps/`, `arda/`, `bake-inputs/` and the baked worlds' files:
Meshy and Tripo jobs, the picture library, the readings runs, the fine grids, rejects, shortlists, split models and
any file over 95 MB. The tools read them from keep/ (`store_paths.store()`, `folder()`); `store.sh push` refuses
`--all` and a source folder in `--only`; `check` notes a catalogue source missing from this machine's keep/ (it is
per machine) and fails only on one that differs. The user syncs keep/ by hand; delete nothing there.

**Pictures inside their `.glb`** (FIX.2397): Godot unpacks a `.glb`'s pictures beside it, and every checkout needs them there.
The store keeps such a picture once. A push leaves it out when a `.glb` of the same pack holds the same bytes and says where in
`packs/<pack>.inside.json` (`glb`, `at`, `bytes`); a pull takes it out again and checks the recorded sha256. The manifest still
lists the picture, its `.import` is stored as before, and a picture that differs by one byte is stored as a file. "cannot
rebuild PATH" in a pull: the `.glb` in the store does not give the picture back; push the pack again from a checkout that has it.
Whatever reads files straight out of the store's git goes through `tools/store_inside.py at_commit()`.

**Bakes as release files** (FEAT.915, ADR 0614): each bake is a file of its own, `world-<id8>-<commit12>.bundle`, on the draft
release `baked-worlds` of the store repository: a git bundle of the very commit `data/store.json` names. No later bake replaces it, and
no bake is a branch. `push --only=world` sends the file before it writes the record. A landing stages its bake in the store clone
(`refs/indemma/staged-world/`), sends the file while the gate runs (`upload-world`) and pushes main only when the file is there. A pull takes
the file when the store clone lacks the recorded commit; a missing or damaged file is named and the pull fails. It needs `gh`, signed in.
The clone keeps the newest three bakes and main's (`refs/indemma/worlds/`).
`tools/store.sh world-files` lists the files and what names each. `--send` makes up for bakes that landed without a file (held by
`refs/indemma/unsent-worlds/`), two a run, main's first; `land.sh` starts it after each landing (log: `world-files-<pid>.log` in the main
checkout's `.git`; `INDEMMA_WORLD_FILES=off` leaves it out, for tests). `--prune` lists those that no branch, release tag or local branch
names and that are not among the newest five; `--prune --yes` removes them. Nothing else does. A package that failed leaves its
file there: prune takes it.

**The store's address** is `store` in `data/store.json`. A store clone that belongs to another repository than main's record names
pushes and records nothing and says which command changes it (`tools/store_switch.py clone URL`). Each pull and push puts a guard into the
clone (`tools/store_guard.py`, its `pre-commit` and `pre-push` hooks): it refuses what an older store tool would push, a
picture the store keeps inside its `.glb` or a bake as the branch `world`, puts the pack's folder back and says to merge main.

**A new store repository** (`tools/store_switch.py`, FIX.2397). No push, package or landing between `build` and the landed record. In this order:
1. `build FOLDER` (a new folder, about 5 GB): a new history of the newest content, over the pack versions named by main and by each
   release that still has its baked world. It names the old commit it was built from.
2. `push FOLDER URL` sends it in parts; run it again after a broken connection. It cannot go on after another `build`: empty the new repository first.
3. `files URL` copies the bakes' files, each checked.
4. `clone URL` changes this machine's store clone over and keeps the old history in it as `refs/archive/main`. It refuses when the old store
   took a push after the build. Run it again after an interruption.
5. `record` writes `data/store.json`; land it. Until then push and record refuse everywhere, and a landing with a bake stops.
6. `clone URL` on every other machine after it fetched main.

It creates and deletes no repository. A new clone holds no other old pack version; `tools/store.sh check` then names the command that fetches
the old history from the old repository.

**Traps**: a hard-linked pack file in a worktree must be replaced by writing a new file and renaming it over, never
written through (it would change the main checkout's); `store.sh check` in the main checkout names such a file and
`pull` mends it. A worktree whose Godot import rewrote `.import` files may push them (the packs track them for their
uids): a push proves every digest it records from the bytes (FIX.346; the sums cache is only for `check` and `pull`) and
stops naming the paths when a file's bytes are not the digest it computed.

## The library and the release set (assets.py)

**For**: which files a release holds ([ADR 0457](../adr/0457-the-library-keeps-every-asset-a-list-in-git-says-what-ships-closed-fil.md), [0457](../adr/0457-the-library-keeps-every-asset-a-list-in-git-says-what-ships-closed-fil.md); where assets live:
[asset stores](../current/asset-stores.md); the lifecycle: skill indemma-manage-assets).

- Which kind of checkout: `python3 tools/release_set.py mode`. Play, tests and integrating sessions work in a release
  checkout (the default: only the release set is on disk). A model maker or a census over everything: `tools/store.sh
  pull --local --library` first, `--release` to turn back. Never switch the shared checkout; only your worktree.
- Into the release: a Meshy kit through `tools/assets.py install CATALOGUE` (items with a `target` go in; `{"none": ...}`
  stays library only); any other library file `tools/assets.py add PATH|FOLDER`. A new file must be pushed to the store
  first (`tools/store.sh push --only=PACK`). Commit `data/release/` on the same branch as the change that uses it.
- The gate's `tests/test_release_closure.py` (`tools/asset_census.py check`) names a used file the release set lacks:
  `python3 tools/asset_census.py why PATH` says which code reaches it; if that use is meant, `check --add-missing`; if
  not, fix the code. "Library files in this release checkout": `tools/store.sh pull --local`.
- Keep for a use nothing draws yet: `tools/assets.py reserve PATH|FOLDER --for="PURPOSE (TICKET)"` (the line in
  `data/release/` carries `# reserved:`); `unreserve`, `reserved` lists them. Standing: the troll kit for the warrens
  reshaping, FEAT.242 (the user, 2026-11-30).
- Retire: `tools/assets.py retire PATH|FOLDER` takes files out of the release only (they stay in the library and
  `keep/`); it refuses a used or reserved file. Ask the user first, one list at a time; `tools/asset_census.py check`
  notes the retire candidates (released, nothing reaches them), the user curates. Nothing is ever deleted from the
  library by a tool.
- What the release holds: `tools/assets.py release` (per pack against the library, MB by licence, and the closed files:
  `redistribution_allowed: false` in `data/asset-provenance.json`, shipped only inside our packs: EmacEArt, Kevin
  Iglesias, the Quaternius bestiary). A new pack gets its provenance row, with `redistribution_allowed`, before it is
  pushed; a released file under no row is a gap to fix before the repository goes public.

## machine.sh and machine.conf

**For**: this machine's limits, in one untracked file `<git common dir>/machine.conf` (shell `KEY=value` lines). Never
hard-code a number, `nice`, `--jobs` or `/tmp`.

```
tools/machine.sh --show              # each setting, its value and where it came from
source tools/machine.sh              # in a script: sets NICE, SCRATCH, TMPDIR, GATE_JOBS, BAKE_WORKERS ...
```

| Key | Meaning (default) |
|---|---|
| `GODOT_SLOTS` | most Godots at once, for all sessions together (default 2); the environment may only lower it |
| `GATE_JOBS` | tests a quick gate or `land --gate` runs at once (min(GODOT_SLOTS, 6)) |
| `PYTHON_JOBS` | Python test modules at once, a process each, in `tools/py_tests.sh` (python_unittests and the gate's Python step; no slot) (6) |
| `VERIFY_TIMEOUT` | seconds the one Godot of `tools/verify_capture.sh` may run (600; a slow laptop uses 1500) |
| `STAGGER` | seconds between two Godot starts, a heat guard (0; a laptop that runs hot uses 20) |
| `NICE` | niceness of tests, probes, builds, bakes (0) |
| `SCRATCH` | base folder for temporary files (`<storage>/tmp`, never `/tmp`); `tools/machine.sh` scopes `$SCRATCH` and `$TMPDIR` to `<base>/<agent>/<session>/<ticket>` using `INDEMMA_AGENT`/`INDEMMA_HARNESS`, `INDEMMA_SESSION_NAME`/`INDEMMA_SESSION_ID` (fallback: worktree name), and `INDEMMA_TICKET` (fallback: branch ticket/name or `general`). Setting `SCRATCH` in the environment uses that exact path unchanged. Inspect and sweep with `python3 tools/sweep_scratch.py`. |
| `BAKE_WORKERS`, `BAKE_JOBS` | processes of the surface bake, of the one-core passes (all cores) |
| `BAKE_STEPS` | release steps at once, each started when what it reads is made, the far levels also only after the room tiles (1) |
| `DEV_MODE` | 1: the game starts with the developer options on (0; never in a script run) |
| `GODOT_SLOT_GB` | the charge of a command with no measured peak, and the unit of the memory budget of commands side by side: min(GODOT_SLOTS, MemTotal / this) x this GB (4.5; 0 for no memory budget); [memory](#godot-slots-and-memory) |
| `GODOT_SLOT_LOAD` | no new Godot while the 1-minute load average is over this (12, the laptop's heat guard; 0 = off; PERF.51 rule A) |
| `GODOT_SLOT_PACKAGE_RESERVE` | slots a running landing package keeps for its own jobs; other sessions may take the rest (2; PERF.51 rule C) |
| `PLAYER_RESERVE_GB` | GB kept free for the user's game, only while it runs (FIX.827, FIX.1310): the work slice's MemoryHigh is then MemTotal less this, and a Godot starts only while MemAvailable less this holds its charge, alone or beside others (8) |
| `PRESSURE_MAX` | no new Godot while `/proc/pressure/memory` `some avg10` is over this percent (10; 0 turns it off) |
| `WORK_SLICE` | 1: `godot_slot.sh` and `job.sh` run their commands in the systemd user slice `indemma-work.slice` (`systemctl --user status indemma-work.slice`); 0: outside it (1; without user systemd it runs outside and says so) |
| `WORK_CPU_WEIGHT`, `WORK_IO_WEIGHT` | the slice's CPUWeight and IOWeight, the desktop's being 100 (20 each; IOWeight only where the user manager has the io controller) |
| `PLAYER_NICE` | niceness, with the idle I/O class, of tests and jobs started while the user's game runs (a Godot neither headless nor a slot's); never below NICE (15) |
| `GODOT_BIN` | the Godot 4.7.2 executable (run.sh, `tools/headless_gpu_run.sh`) (under the home folder's `.local/share`) |
| `BLENDER_BIN` | the Blender executable (the `tools/blender` scripts, skill indemma-blender) (`~/opt/blender/blender`) |
| `SCREEN` | `ask`\|`ok`: may an agent open a window, browser or viewer on the user's screen (`ask`: ask first and wait) |
| `CAPTURES` | `ask`\|`ok`: may an agent take off-screen pictures (xvfb, a GPU run) unasked (`ask`: only when requested) |
| `DISK_FLOOR_GB` | free GB a landing keeps: below it `land.sh` and `land_package.sh` make no new worktree and start no bake, and say so (40; 0 turns it off) |
| `FAR_TILES` | `on`\|`off`: may the bake's far step (`bake/far/far_levels.py`) draw far tiles here, on a capture-class GPU (`off`); `bake/release.sh --run` refuses at its start where it is `off` |
| `REHEARSAL_KEEPS` | most kept rehearsal folders in one `--out` folder, for all sessions together (4); at the limit folders without a maker, then those of ended sessions, give way; never the new folder or a red run of a live session, and when nothing may give way the rehearsal is not run, naming the folders |
| `ROLE` | `integrator`\|`worker`: whether sessions on this machine land and push main (`worker`; no landing script reads it yet, FEAT.449) |
| `TEST_HOST` | the test machine's ssh name when it is not this one (empty: here) |

**See** (`--show`): `GODOT_SLOTS   12   <path>/machine.conf`, one row per key, `default` where unset. An environment
variable of the same name beats the file (except `GODOT_SLOTS`). **Traps**: the verifier's own settings are in
`<git common dir>/verifier/config`.

## godot_slot.sh and run.sh

**For**: one limit for the machine's Godots, first come first served, with a temperature gate, load and memory checks. One
exception to the order (FEAT.591): a waiter the memory rule refuses is passed by later ordinary waiters with a smaller
charge, which start if the same rule admits them; after `GODOT_SLOT_PASS_S` seconds (300) of being passed it holds the
line again. An `--exclusive` waiter, a yielding one and a package's own are never passed, except that whoever waits for memory
no slot's command holds has no place in the line (below).
`run.sh` goes through it for scripts and imports; call it yourself only for other Godot launchers.

```
tools/godot_slot.sh --limit                                         # the limit that holds for this caller now
tools/godot_slot.sh ./run.sh --headless --script tools/perf_probe.gd -- --load --fps=60
tools/perf_quick.sh --room=117089             # a short fps/GPU measurement off screen (profiling.md)
tools/godot_slot.sh --exclusive ./run.sh --headless --import        # waits for every slot (a burst on all cores)
```

### Godot slots and memory

`GODOT_SLOTS` caps how many commands run at once; memory is a separate budget of min(`GODOT_SLOTS`, MemTotal / `GODOT_SLOT_GB`)
x `GODOT_SLOT_GB` GB (24 GB on a 30 GB machine with 8). Each command is charged its own measured peak: the largest `peak=` of
its last five passed runs (the script a Godot ran, else the command's first words, as runs.log's `cmd=`), plus 5 %, kept in
`<git common dir>/godot-slots/peaks.json` by `bake/shared/slot_charge.py` (godot_slot.sh notes each passed run). A failed or
cut run never lowers a charge. One that held more than the charge of the passed runs raises it for the command's next five tries
(`peaks-failed.json` beside it); a try is a run, or a start given up for memory, so the charge falls again even where it lets
nothing start. A command never measured is charged `GODOT_SLOT_GB`. A start waits
while others run and their charges plus its own exceed the budget, and always while its charge does not fit in what is really left:
MemAvailable now (it holds every other program's use: bakes, Python, other sessions) less `PLAYER_RESERVE_GB` while the user's game runs, less the growth the
running commands still owe (each one's charge less the resident set of the largest process of its command now) and less the growth
the bake's live pools still owe. The same holds with every slot empty
(FIX.1310), so a map run charged 10 GB needs 10 GB available, and 18 GB while the game runs with the default reserve of 8 GB, or ends with 75 after `GODOT_SLOT_WAIT`.
The reserve counts only while the user plays (the user, 2026-12-22: "only when play"): a game started in the middle of a test can lag until that
test ends, the next start is held back, and it goes on once the game has ended. An open launcher or editor counts as the game, and so does a
game that hangs, until its process is gone (`tools/lib/machine.sh` player_playing).
A charge above MemTotal can never fit: the command stops at once with 75 and names the peak it was charged
for. Smaller commands pass one refused for memory until `GODOT_SLOT_PASS_S` seconds have gone by with others running; then it holds
the line until they end. Holding the line helps only where ending slot runs would free the memory. A start that would not fit even with
every slot empty (other programs or a bake pool hold the memory) gives up its place: exclusive, small and outside jobs run past it, a
package's included, and it takes its old place again once slot runs hold what it lacks. A package's own job waits `GODOT_SLOT_PACKAGE_MEM_WAIT`
(600 s, counted over the package's jobs; not while a bake pool lives) for such memory, then ends with 75, its reason in `runs.log` and a
notice: a landing holds everyone up, and nothing promises that memory back. The ledger is the one record
of memory promises for both sides (PERF.2): a bake pool, once sized, writes `godot-slots/pool.PID.N` (its workers times their charge)
until it ends, and sizes itself by the same owed growth of Godots and other pools (`bake/shared/pool_size.py`). The rule is `slot_charge.py admit` (2026-12-06: the budget alone let 10.7 + 8.6 GB of tests run beside 8 GB of
other programs, 3 GB left). Each holder
writes its charge to `godot-slots/charge.N`; a slot held by an older copy of the script, or whose writer is gone, counts
`GODOT_SLOT_GB`. `python3 bake/shared/slot_charge.py seed <git common dir>/godot-slots/peaks.json <git common dir>/godot-slots/runs.log`
fills the record from the log's history once; `tools/slot_peaks.py` prints the peaks per command.
Why (2026-12-06, Fable's package-time study): every map test was charged 8 GB, so seven tests that peak at 8.9-11.2 GB ran three
at once past the machine's memory, while twenty under 5 GB queued behind an 8 GB charge.

The player's game comes first (FIX.827): the reserve above, and nothing starts while `/proc/pressure/memory` `some avg10` is over `PRESSURE_MAX` (`GODOT_SLOT_PRESSURE` names another
file, for tests). Commands run in the work slice `indemma-work.slice` (MemoryHigh = MemTotal, less `PLAYER_RESERVE_GB` while the game runs, set anew at each start; CPU and IO
weights `WORK_CPU_WEIGHT`, `WORK_IO_WEIGHT`; `WORK_SLICE=0` or no user systemd runs them outside), and at `PLAYER_NICE` in the
idle I/O class while the user's game runs.

Exit: the command's own; 124 timed out (`GODOT_SLOT_TIMEOUT`, capped at `GODOT_SLOT_TIMEOUT_MAX` 900 s except for a package's jobs and `GODOT_SLOT_UNCAPPED=1`); 75 no slot within `GODOT_SLOT_WAIT`,
or no memory. The reason of each 75 is a line of `godot-slots/refused.log` (the last 50); `tools/godot_slot.sh --refusal=SINCE` prints this worktree's
largest since that second as `KEY<tab>REASON` (exit 1: none). `--room=KEY` takes nothing and says whether KEY could start once the slots'
own commands have ended (0 yes, 1 not now, 3 never, 2 no answer); the held landing queue asks it ([landing](landing.md)).
Never bypass it, and never take another session's lock.

`run.sh` flags used most:

| Run | Does |
|---|---|
| `./run.sh --headless --script tests/NAME.gd -- --map=PATH` | one test; engine args before `--`, the script's after; a `--script` run is given no map, name it (`--map=$(tools/store_paths.py map)`); the game gets `map.conf`'s |
| `./run.sh --quiet --headless --script ...` | the engine log to a file; prints only the verdict lines and the log path (the exit is the script's) |
| `./run.sh --headless --import` | import assets and refresh the class cache (after a merge that added assets or a `class_name`) |
| `./run.sh` (no engine flag) | **the game, in a window on the user's screen**: ask first. Its link is the WebSocket to a separate MMapper (`-- --mmapper=ws://127.0.0.1:4243`, the default) |
| `./run_core.sh` | the game with MMapper's core built in (`./run.sh -- --link=embedded`, other arguments passed on): connects to MUME itself, `mume.org` 4242 with TLS; `-- --mume-host=H --mume-port=P [--mume-insecure]` for another; stops with a message where `native/bin/libmumecore_godot.so` is missing ([two transports](../current/session-and-protocol.md#two-transports)) |
| `./run.sh -- --link=embedded\|websocket` | the link's transport for this run; without it the setting `"link"` in `user://map-loader.json`, else the WebSocket |
| `./run.sh --room-budget-gb=4` | cap the game's room buffer |
| `./run.sh --display-driver x11 --rendering-method mobile --script ...` | with `tools/xvfb.sh`, an off-screen run on a chosen renderer |

Scripts and imports are killed after `INDEMMA_TIMEOUT` seconds (900, 0 for none; exit 124). A tool's log goes to
`INDEMMA_TOOL_LOGS` (kept a week). Without `--headless`, `DISPLAY` stays set: a window can open.

A drawn `--script` run sees the player's `user://` through links under `INDEMMA_TOOL_DATA`
(`~/.local/share/indemma-tools/data`), with its own pipeline cache (`vulkan/`), warm-up stamp and start record, so a tool
never costs the player's next start its compiled shaders. `INDEMMA_PLAYERS_ROOT` names that folder, so ScriptRun still
keeps a tool from writing the player's rules and profiles. `XDG_DATA_HOME` given by the caller wins. Everything but the
game runs without the player's frame cap (`--max-fps 0`).
A `--script` run and every `tools/headless_gpu_run.sh` run are silent (`--audio-driver Dummy`) unless the caller
names an audio driver or asks the game for sound (`-- --sound`).

## Jobs: job.sh and wait_for.sh

A long job is recorded (`tools/job.sh start NAME -- CMD`, its log `<storage>/jobs/NAME.log`) and waited for on its record
(`tools/wait_for.sh NAME`; a job that ended 75 is `NO SLOT`, neither pass nor failure, exit 75 unless another job failed). To start one when the machine is free, put it in the one queue:
`tools/job.sh start --when-free NAME -- CMD`. It starts when it is the first live waiter (first come, first served by its
queue record, not by its name), no package runs and memory pressure is low; `tools/job.sh list` shows a waiter as
`WAITING place/total`, and a waiter whose process died drops out. A hand-written until/grep loop over `job.sh list` is
refused (FIX.967: two such loops each counted the other's name as noise and waited 91 and 64 minutes).

## Probes

Always headless or off screen (never the user's display), through `run.sh` so the slot helper applies. Output goes to
`--out` or the console; keep results in `../storage/`.

**frame_cost_probe**: where a frame goes at fixed rooms and the play camera; a table of wall, CPU and GPU time and
draw calls, then the same with one class of thing off at a time. Needs a real GPU off screen:

```
tools/godot_slot.sh tools/headless_gpu_run.sh --out=$SCRATCH/fc --method=mobile --size=1920x1080 --expect=Intel \
    --done='^FC done' -- --script res://tools/frame_cost_probe.gd -- --map=$(tools/store_paths.py map) \
    --rooms=117089,118141 --settle=4 --measure=3 --only=base,sun_shadow_off
```

**See**: `FC project` (scale and mode) then one row per `--only` name, ending `FC done`. Options: `--census=N` heaviest
groups, `--zoom`, `--fps`, `--render-scale=S`, `--alt-shader=...`. **Trap**: `--expect=Intel` makes it fail when the
renderer is not the GPU you meant.

**long_frames_probe**: the long frames when walking up to, round and out of the bigger places, each frame over
`--frame-ms` named by its owners:

```
INDEMMA_ROOM_BUDGET_GB=0.5 ./run.sh --headless --script tools/long_frames_probe.gd -- \
    --map=$(tools/store_paths.py map) --places=bree,fornost --frame-ms=50 --rounds=1
```

**See**: a table per place and phase, and the frames over the limit with their owners. `--route=a>b>c` walks given
rooms; `--live`, `--discovery`, `--crowd=N` change the load; for the renderer's part wrap it in
`tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 --rendering-method mobile ...`.
Headless numbers say nothing about the GPU. **Trap**: a timing taken on a busy machine is not a measurement; see the
idle rule in [tests-and-gates.md](tests-and-gates.md#timing-checks-warn).

**transcript_flood_probe**: walls of fast text (FEAT.481): a PK-like flood of MUME's coloured lines through the game's
own terminal path into the Main transcript, at today's size and stretched over the window, then a per-handler split of
a package's cost:

```
tools/godot_slot.sh tools/headless_gpu_run.sh --out=$SCRATCH/flood --method=forward_plus --gpu=auto --size=1920x1080 \
    --timeout=1500 --done='^FLOOD done' -- --script res://tools/transcript_flood_probe.gd -- \
    --map=$(tools/store_paths.py map) [--rate=200] [--seconds=60] [--sizes=today,full] [--breakdown=1500]
```

**See**: `FLOOD <size>_<idle|flood>_<key>` (frame p50/p95/p99/max, frames over 16.7 ms and over the long frame,
feed_ms, layout_ms, memory start and end), then `FLOOD handler <part>_ms_per_package`. Compare flood with idle on the
same run; a busy machine raises both.
