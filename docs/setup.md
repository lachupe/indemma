---
status: current
checked: 2026-12-21
---
# Setting up Indemma on another machine

Start with [the setup steps](#setting-up-the-second-machine). See the
[repository and storage guide](manual/store-and-machine.md#where-a-file-goes) for the owners and verification commands.

## Packs kept out of git

The client repository tracks the release lists and provenance. The private library holds large files,
including EmacEArt. A store pull supplies the installed versions. Original vendor kits and old library
archives are only needed for authoring.

## The shared store: map, Arda inputs, packs (FEAT.47)

The [map seed](current/map-seed.md) lives in this repository at `data/map/`. Both the game and bake use it.
`python3 tools/store_paths.py map` shows the selected folder. `MUME_MAP` can override it with another seed.
The private [store](https://github.com/lachupe/indemma-store) holds the original XML exports used by
[map intake](manual/new-map-intake.md), the Arda inputs, bake inputs and packs. `data/store.json` pins the inputs.

- `tools/store.sh check` reports missing or differing files. Use `--full` for the complete listing and `--json` for a report.
- `tools/store.sh pull` fetches the store and world, places the selected inputs and packs, then checks them.
  `tools/store.sh restore` lists the last three saved sets. `restore NAME` restores one.
- `python3 tools/store_paths.py repo` locates the store. `MUME_STORE_REPO` can select another checkout.
  `python3 tools/store_paths.py arda` finds Arda inputs, preferring the store's own `arda/` directory.
- To publish a pack follow [store commands](manual/store-and-machine.md#storesh) and commit the updated manifest.

### keep/: what the store does not hold (2026-10-22, widened 2026-10-29)

Use `python3 tools/store_paths.py keep` to locate the private sources. Preserve all originals. Model jobs,
picture inboxes, raw readings, purchased kits and play logs are backed up separately. A catalogue source absent
here produces a note in the store check. A source with a different digest fails it.

### The packs (S1, 2026-10-21)

See `data/store.json` for the installed pack names, folders, sizes and manifest digests.
Each library pack has a manifest in the store under `packs/`. The world pack supplies baked outputs in
`data/world/`. The coordinator replaces the store's `world` branch at release and keeps the previous
version on `world-prev` for one round. Each landed bake is also kept as a release file of its own (ADR 0614), and a pull takes
it from there when neither branch holds the world the game record names. Bakes from before 2026-12-31 may have no such file:
merge main. Keep the tracked recipe, hand layers and readings in Git.

- After a pack change use `tools/store.sh push --only=PACK` and commit the updated `data/store.json`.
  Only the coordinator publishes a world bake. If another branch updated the pack, resolve the conflict
  against that branch and verify the intended version before publishing.
- **Release and library checkouts** (FEAT.440, ADR 0196): a checkout holds only the release set, `data/release/<pack>.txt`,
  and `pull` takes the library's other files away, so a file the game needs but nobody released fails in tests;
  `tools/asset_census.py check` names it (`--add-missing` lists it). `tools/store.sh pull --library` makes a checkout hold
  every file (model makers, the census), `--release` turns it back; `tools/release_set.py mode` says which it is. A push
  from a release checkout never removes a library file. Where each asset lives: [asset stores](current/asset-stores.md).
- **A worktree**: `tools/worktree_setup.sh` runs `tools/store.sh pull --local`; a pack's files of 64 KB and more are
  hard links to the main checkout's copies where those are the pack's version (about 1.1 GB not copied again); the
  world pack, `.import` and `.uid` files and small files are copies. A file is always replaced by renaming a new one
  over it, never written in place, so a link never changes the main checkout's file. A tool that rewrites a pack's
  file in a worktree must do the same (write a new file, rename it over) or it changes the main checkout's too;
  `tools/store.sh check` in the main checkout then names it and `tools/store.sh pull` there mends it.
- **Readiness**: `tools/worktree_setup.sh --check` (exit 0 ready, 3 not, one line why) counts instead of hashing: the
  import cache must hold 90% of the main checkout's `.godot/imported` files, each pack 95% of its recorded files, and
  every `native/bin/*.so` of the main checkout must be there. A worktree whose first Godot run made its own nearly
  empty `.godot` is mended by running `tools/worktree_setup.sh` again (it fills, never overwrites). The quick gate and
  `land.sh` do both steps themselves and stop with exit 5 if the worktree is still not ready.
- **The native libraries** (`native/bin/lib*.so`) are not in git either: `tools/native_libs.py` (run by
  `tools/worktree_setup.sh`; in the main checkout run it yourself) puts the build for the current sources in place from
  a cache in the git common dir (`.git/indemma-native/`, keyed by the sha256 of `native/<src>/` and the godot-cpp tag),
  else from the git history when the sources match the last tracked build, else builds with `tools/build_native.sh`
  when g++ and cmake are there; without any the game and the tests use the GDScript fallback (native/README.md).

## Machine settings (`machine.conf`)

What differs from one machine to the next is ONE untracked file, `<git common dir>/machine.conf` (the main checkout's
`.git/machine.conf`; every worktree reads it), shell `KEY=value` lines. Missing file or key: the laptop-safe default.
`tools/machine.sh --show` prints the effective settings and where each comes from; shell tools `source tools/machine.sh`,
Python tools call `store_paths.machine(KEY)`. An environment variable of the same name wins (GODOT_SLOTS there only lowers).

| Key | Meaning | Default |
|---|---|---|
| `GODOT_SLOTS` | most Godots at once, all sessions together (`tools/godot_slot.sh`) | 2 |
| `GATE_JOBS` | tests a quick gate / `land.sh --gate` runs at once | min(GODOT_SLOTS, 6) |
| `GATE_TOKENS` | worker quick gates that run at once on the machine, the others wait in a first-come queue (`tools/lib/gate_tokens.sh`); 1 while a package runs; a landing tool's gate takes none (FIX.899) | 3 |
| `VERIFY_TIMEOUT` | seconds the one Godot of `tools/verify_capture.sh` may run (a slow laptop: 1500) | 600 |
| `STAGGER` | seconds between two Godot starts (heat guard) | 0 |
| `NICE` | niceness of tests, probes, builds, bakes (PLAYER_NICE takes over while the user's game runs) | 0 |
| `PLAYER_RESERVE_GB` | GB kept free for the user's game, only while it runs: the work slice's MemoryHigh is then MemTotal less this, and a Godot starts only while MemAvailable less this holds its charge; a test already running when the game starts goes on to its end (FIX.827, FIX.1310) | 8 |
| `PRESSURE_MAX` | no new Godot while `/proc/pressure/memory` `some avg10` is over this percent (0: off) | 10 |
| `WORK_SLICE` | 1: tests, gates and jobs run in the systemd user slice `indemma-work.slice` (`tools/godot_slot.sh`, `tools/job.sh`) | 1 |
| `WORK_CPU_WEIGHT`, `WORK_IO_WEIGHT` | the slice's CPUWeight and IOWeight (the desktop's: 100) | 20 |
| `PLAYER_NICE` | niceness, with the idle I/O class, of work started while the user's game runs | 15 |
| `SCRATCH` | base folder for temporary files (`TMPDIR` is set to `<base>/<agent>/<session>/<ticket>`); never `/tmp`, a RAM tmpfs that fills | `<storage>/tmp/<agent>/<session>/<ticket>` beside the checkout |
| `BAKE_WORKERS` | surface-bake processes (`bake/baseline.sh` keeps its own fixed 8) | all cores |
| `BAKE_JOBS` | the bake's one-core passes side by side: the planes stage's tiles (FEAT.107; the same bytes for any count) | all cores (a laptop that runs hot: fewer); every bake pool takes at most what memory allows beside it (`bake/shared/pool_size.py`: MemAvailable less the pool's reserve (3 GB) and less the growth still owed in the Godot slot ledger, where running Godots and live pools both write their promises, over the step's charge or, where larger, its worker peak in `<git common dir>/bake-pools/worker-peaks.json`, which only release bakes read and write: the largest of the last three full runs for a pool of real items, the largest ever for the others; a pool of real items without a run near its size gets at most two workers, PERF.2, BAKE.106) |
| `BAKE_STEPS` | release steps at once (`bake/step_schedule.py`: a step starts when all it reads is made; the same bytes for any count). 2 needs memory for the pools of two steps, which share the free memory (`bake/shared/pool_size.py`); 3 gains nothing more | 1 |
| `REHEARSAL_KEEPS` | most kept rehearsal folders in one `--out` folder, for all sessions together (`tools/rehearsal.py`); at the limit folders without a maker, then those of ended sessions, give way; never the new folder or a red run of a live session, and when nothing may give way the rehearsal is not run, naming the folders | 4 |
| `DEV_MODE` | 1: a game started by `run.sh` starts with the developer options on (the Settings window's Developer page, FEAT.77); never passed to a `--script` run, never read by an exported release | 0 |

The desktop: `GODOT_SLOTS=12`, `NICE=0`, `STAGGER=0`, `SCRATCH=<storage>/tmp`. The thermal and power-profile guards of
`godot_slot.sh` stay whatever the file says.

## Setting up the second machine

1. From the parent directory clone the game, shared libraries and private asset store as siblings.
   Existing checkouts with the earlier `mume3d` names also work.

   ```sh
   git clone https://github.com/lachupe/indemma.git
   git clone https://github.com/lachupe/indemma-libs.git
   git clone https://github.com/lachupe/indemma-store.git
   cd indemma
   ```

2. Install Godot 4.7.2. Check `tools/machine.sh --show` and set `GODOT_BIN` if needed.
3. Run `tools/store.sh pull`, then `python3 tools/native_libs.py`. Check the resolved core source
   with `python3 tools/native_libs.py libs-dir`. See [native builds](../native/README.md).
4. For project coordination set up the [status board](manual/status-board.md) with `tools/status.py setup`.
   For game and lore research clone `https://github.com/lachupe/indemma-knowledge.git` beside the game.
5. Import with `./run.sh --headless --import`. Check `./run.sh --headless --script tests/animation_smoke.gd`.
6. The embedded core uses the shared libraries. For the separate mapper or map-import work, clone
   [the MMapper fork](https://github.com/lachupe/MMapper/tree/mume3d) beside the game using
   `git clone --recurse-submodules --branch mume3d https://github.com/lachupe/MMapper.git ../MMapper`.
   Check the remote URL before working there. The shared checkout uses `lachupe` for the fork
   and `origin` for upstream. A direct clone of the fork calls the fork `origin`.
   Check the pinned library with `git -C ../MMapper submodule status external/indemma-libs`.
   Read the mapper's own build instructions.
7. For the Blender tools (docs/current/assets-and-models.md, tools/blender/): Blender 5.2.2 LTS
   tarball from https://download.blender.org/release/Blender5.2/blender-5.2.2-linux-x64.tar.xz
   (sha256 84098912789dc450e95697c4184fb8a90acbe5111c2ba4aede3fecb57806a168) unpacked to
   `~/opt/blender`.
8. p7zip for the .7z archives: `sudo apt install p7zip-full`.
9. For making models with Meshy or Tripo, or importing a kit: the key, the source folders (`keep/meshy`, `keep/images`,
   `keep/tripo` beside the main checkout, and `manual_downloads`: `tools/store_paths.py` prints
   them; `MESHY_STORE`, `IMAGES_STORE`, `TRIPO_STORE` name others), Blender as in step 7, and what cannot be done
   without them are in docs/current/assets-and-models.md, "Where the files live" and "Meshy". After making or
   downloading something, the user syncs `keep/` to the other machine by hand. The game and the tests need none of
   it. The installed models are in the packs (`tools/store.sh pull`).
10. For `tools/verifier.sh` to record what each test reads (the result cache's fine key, `tests/run_all.sh
   --record-deps`), install `strace`.

Licences: each pack's licence text is beside it under `packs/`; `indemma/data/asset-provenance.json`
records every pack the project uses and what may be redistributed.
