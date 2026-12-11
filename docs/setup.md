---
status: current
checked: 2026-10-30
---
# Setting up Indemma on another machine

Written 2026-09-29. The repository holds the code, the data and the redistributable packs;
an asset library archive (built on the first machine, its README is this page) holds what is
not in git. Both together make a working development machine.


## Packs kept out of git

None any more. The EmacEArt town pack left this list on 2026-11-29: it is the private store's `emaceart` pack (FEAT.418).
The Low World Forest Animals Kit (bought) was dropped from play on 2026-11-19 and its installer removed on 2026-11-30.
Every other pack under `assets/` is committed or in the store; each pack's terms are in `data/asset-provenance.json`.

## What the library archive holds

- `packs/` — every asset pack, extracted, by vendor: `standout7/` (the LOWPO free tiers; no longer in the repository since 2026-10-10),
  `quaternius/` (UAL 1 and 2, Universal Base Characters, Modular Outfits, Bestiary Standard,
  Easy Enemy, Farm Animals, Stylized Nature MegaKit, RPG Items, Ultimate Monsters),
  `lowworld/` (Forest Animals Kit, purchased, no longer used), `tennessippi/` (Treant), `openmoji/`.
  The repository already carries the files it uses from the redistributable packs; the
  ignored ones (see below) are installed from here.
- `emaceart/` — the EmacEArt town pack. Licensed for use in a project, not for redistribution
  as files, so it is gitignored and installed by script.
- `maps/adra.xml` — an old copy of the MMapper XML export; the explorer reads the store's (`map.conf`).
- `downloads/` — the original archives, for the record.

## The shared store: map, Arda inputs, packs (FEAT.47)

What Indemma needs, to bake the release and to play, but keeps out of its own git (the MMapper map `adra.xml`, the Arda bake inputs, the fine height
grid `data/world/height_fine.bin`, the asset packs) is in a second, private git
repository, https://github.com/lachupe/indemma-store, checked out **beside** the Indemma checkout, the way `adra.xml`
is: `<beside>/indemma/` and `<beside>/indemma-store/` (`<beside>` the folder that holds the main checkout;
`MUME_STORE_REPO` names another place). Its README lists the folders. The record in Indemma's git is
`data/store.json`: every file of the store by path, sha256 and size. One command keeps them in step,
`tools/store.sh` (run from a Indemma checkout or worktree):

- `tools/store.sh check`: what the records name against this machine, missing, differing, or here and not recorded
  (exit 1 if anything named is missing or differs; `--full`, `--json`).
- `tools/store.sh pull`: `git pull` in the store checkout and a fetch of its `world` branch, then the Arda inputs to
  bake.json's `default_root` beside the checkout, the packs into their folders (below; the grid is a file of the world
  pack); then `check`. What a pull replaces is kept first, one dated set under `storage/store-kept/` (the last three;
  `tools/store.sh restore` lists them, `tools/store.sh restore NAME` puts one back whole). The maps,
  maps are read inside the store checkout itself (`tools/store_paths.py`), nothing is copied:
  `map.conf` and `tools/store_paths.py map` name the store's current map, `<beside>/indemma-store/maps/<the name
  maps/current.txt holds>` (MUME_MAP overrides; without a store checkout, `<beside>/adra.xml`), and
  `tools/store_paths.py pandora` the Pandora map, `maps/pandora-mume-8d2c37dc-2026-10-21-c992f9f4.xml` (PANDORA_MAP overrides).
- `tools/store.sh push`: copies this machine's new files in (a map export not yet in the store, saved by MMapper as
  `<beside>/adra.xml` or named by MUME_MAP, which becomes `maps/current.txt`; `--add-map=FILE[:NAME]` keeps another map
  without making it current, as the Pandora map and MMapper's `.mm2` were; changed Arda inputs and the packs), commits, pushes (never forced, but the
  `world` branch, below), and writes into `data/store.json` the packs it sent (the others' entries as the file had
  them): **commit that file on your branch.** On a file that differs from the store's copy, or that the other machine pushed at the same time, it
  names the file and stops; `--keep-store` / `--take-mine` decide. It stops on a file over 95 MB (GitHub's limit is
  100) and on more than 1 GB at once (`--big`).
- **Sources are not in the store** (2026-10-29): Meshy and Tripo jobs, the picture library, the readings runs
  (`keep/readings-runs`, `keep/readings-sides`) and the fine grids (`keep/height-field`) live in `keep/` beside the
  checkouts and are read from there (`tools/store_paths.py meshy|images|tripo|readings-runs|readings-sides|height-field`;
  `MESHY_STORE`, ... `HEIGHT_FIELD_STORE` override). `push` never sends them (`--all` and `--only=meshy` etc. are
  refused). keep/ is per machine: `tools/store.sh check` notes a catalogue source that is not in this machine's
  `keep/` and fails only for one that is there and differs.

### keep/: what the store does not hold (2026-10-22, widened 2026-10-29)

Sources and anything over 95 MB live in `keep/` beside the checkouts, never in the store: `keep/meshy/<job>/`,
`keep/meshy/rejected/<stem>/`, `keep/tripo/<job>/`, `keep/images/`, the readings runs and fine grids (above), rejects,
shortlists, split models. It also holds the development resources `keep/mume-help/` (a copy of MUME's
help pages, read by tools/skill_help_build.py), `keep/mume-logs/` and `keep/info/` (play logs and notes, read by
tools/gag_fixture.py and tools/research/log_windows.py). `tools/store_paths.py keep` prints the folder. The user syncs it by
hand as tar.zst archives on Google Drive (never over ssh); nobody deletes anything there. The store gets only what
the release bake and the game need (`packs/`, `maps/`, `arda/`, the `world` branch).

### The packs (S1, 2026-10-21)

Since S1 the big binaries are not in Indemma's git either: they are **packs**, folders of the checkout moved to the
store whole, each with everything in it (models, pictures, `.import` and `.uid` files, READMEs, licences), at
`packs/<name>/` in the store and its manifest `packs/<name>.json` (every file by path, sha256, bytes). The packs:
`assets/items`, `assets/animations`, `assets/creatures` (but the installed `lowworld/`), `assets/creatures_stock`,
`assets/murals`, `assets/nature`, `assets/props`, `assets/texture_variants`, `assets/town`, `assets/wallkits`,
`assets/weapons`, the **mountain** pack (the pictures and `.import` files of `assets/mountain`, its README in git;
without it the land draws its old rock and snow), and the **world pack**: the bake's outputs in `data/world` (`height.bin`, `ground.bin`,
`heights.json`, `surface.json`, `water.json` ... `bake/shared/manifest.py` OUTPUTS) and the fine grid
`height_fine.bin`, one store folder a bake, `packs/world-<id8>`, on the store's own branch **`world`**: one commit with
no parent, replaced and force-pushed by each release (the user, 2026-10-29: old land does not pile up in the store's
history). The release a push replaces moves to the branch **`world-prev`** in the same push and stays one more round:
`release.sh` pushes before landing, so a release whose branch never lands leaves main's land there (a fresh `pull` reads
a record's world from either branch; main's next release then needs `--take-mine`, which the push says). At most two
bakes are on GitHub. `data/store.json`'s world entry names its commit; a checkout whose record names a release two later
ones replaced is told so by `pull` and `check` (merge Indemma's main), and its push of another bake stops. The rest of `data/world` (`world.json`, `bake.json`, the
`*_hand.json`, `pandora_*.json`, the readings) stays in git. `.gitignore` names the folders (`tools/store.sh gitignore`
prints the block). No scene or script names a pack's file by `uid://`, only by path, so Godot's uids travel with the
`.import` files. `data/store.json` "packs" names the version of each pack a commit uses (manifest sha256, file count,
bytes); `tools/store.sh pull` puts exactly that version in place, from the store's tree or its history, and
`tools/store.sh check` lists a pack's missing, differing and new files.

- **After a bake** (or after changing a model, a picture, an item record in a pack folder): `tools/store.sh push`
  sends the changed packs (a whole pack, its manifest, a new `packs/world-<id8>` for a new bake), then commit
  `data/store.json` with `data/world/world.json` (and whatever else the bake changed in git) on your branch. Nothing of
  a pack is `git add`ed. `push --only=world` sends one pack. A pack another branch pushed since your branch's record
  stops the push: merge that branch first (or `--take-mine` / `--keep-store`).
- **On a merge conflict in data/store.json**: take either side, in "packs" the newer pack (for the world pack the one
  the `world` branch holds, which `tools/store.sh check` names), run `tools/store.sh pull`, then `tools/store.sh record`.
- **Pulling a commit that moves files into a pack** (S1 itself, or a later new pack) deletes them from the working
  tree, as git does with every file a commit stops tracking: run `tools/store.sh pull` right after (with the game
  closed). `docs/tasks/optimize/S1.md` has the landing steps.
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
  `land.sh` do both steps themselves and stop with exit 75 if the worktree is still not ready.
- **The native libraries** (`native/bin/lib*.so`) are not in git either: `tools/native_libs.py` (run by
  `tools/worktree_setup.sh`; in the main checkout run it yourself) puts the build for the current sources in place from
  a cache in the git common dir (`.git/indemma-native/`, keyed by the sha256 of `native/<src>/` and the godot-cpp tag),
  else from the git history when the sources match the last tracked build, else builds with `tools/build_native.sh`
  when g++ and cmake are there; without any the game and the tests use the GDScript fallback (native/README.md).

On a new machine: clone Indemma (below), then beside it

    git clone https://github.com/lachupe/indemma-store indemma-store
    cd Indemma && tools/store.sh pull

`./run.sh` warns, naming both sha256, when it is given an `adra.xml` (or a map of the store's `maps/`) other than the map the bake in `data/world`
was made from (`INDEMMA_MAP_CHECK=0` skips it). The branch `world-data` and `tools/world_data.sh` did this job until
2026-10-18; `world_data.sh` now runs `tools/store.sh`, and the branch is deleted once both machines have pulled from
the store.

## Machine settings (`machine.conf`)

What differs from one machine to the next is ONE untracked file, `<git common dir>/machine.conf` (the main checkout's
`.git/machine.conf`; every worktree reads it), shell `KEY=value` lines. Missing file or key: the laptop-safe default.
`tools/machine.sh --show` prints the effective settings and where each comes from; shell tools `source tools/machine.sh`,
Python tools call `store_paths.machine(KEY)`. An environment variable of the same name wins (GODOT_SLOTS there only lowers).

| Key | Meaning | Default |
|---|---|---|
| `GODOT_SLOTS` | most Godots at once, all sessions together (`tools/godot_slot.sh`) | 2 |
| `GATE_JOBS` | tests a quick gate / `land.sh --gate` runs at once | min(GODOT_SLOTS, 6) |
| `VERIFY_TIMEOUT` | seconds the one Godot of `tools/verify_capture.sh` may run (a slow laptop: 1500) | 600 |
| `STAGGER` | seconds between two Godot starts (heat guard) | 0 |
| `NICE` | niceness of tests, probes, builds, bakes (PLAYER_NICE takes over while the user's game runs) | 0 |
| `PLAYER_RESERVE_GB` | GB kept for the user's game and desktop: the work slice's MemoryHigh is MemTotal less this, and beside a busy slot another Godot starts only while MemAvailable less this holds one (FIX.827) | 8 |
| `PRESSURE_MAX` | no new Godot while `/proc/pressure/memory` `some avg10` is over this percent (0: off) | 10 |
| `WORK_SLICE` | 1: tests, gates and jobs run in the systemd user slice `indemma-work.slice` (`tools/godot_slot.sh`, `tools/job.sh`) | 1 |
| `WORK_CPU_WEIGHT`, `WORK_IO_WEIGHT` | the slice's CPUWeight and IOWeight (the desktop's: 100) | 20 |
| `PLAYER_NICE` | niceness, with the idle I/O class, of work started while the user's game runs | 15 |
| `SCRATCH` | temporary files (`TMPDIR` is set to it); never `/tmp`, a RAM tmpfs that fills | `<storage>/tmp` beside the checkout |
| `BAKE_WORKERS` | surface-bake processes (`bake/baseline.sh` keeps its own fixed 8) | all cores |
| `BAKE_JOBS` | the bake's one-core passes side by side: the planes stage's tiles (FEAT.107; the same bytes for any count) | all cores (a laptop that runs hot: fewer) |
| `DEV_MODE` | 1: a game started by `run.sh` starts in developer mode (the Developer menu and the map editor's commands, FEAT.77); never passed to a `--script` run, never read by an exported release | 0 |

The desktop: `GODOT_SLOTS=12`, `NICE=0`, `STAGGER=0`, `SCRATCH=<storage>/tmp`. The thermal and power-profile guards of
`godot_slot.sh` stay whatever the file says.

## Setting up the second machine

1. `git clone git@github.com:lachupe/indemma.git` into a folder, say `mume/`, then make
   `mume/assets/` and unpack the archive INSIDE it (`cd mume/assets && zstd -dc
   ../../indemma-library-*.tar.zst | tar -x`), so that `mume/assets/packs`, `mume/assets/emaceart`
   and `mume/assets/maps` exist. The install scripts and the provenance notes assume
   `indemma/../assets`; unpacked straight into `mume/` the folders have to be moved.
2. Install Godot 4.7.2. `run.sh` looks for
   `~/.local/share/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64`, then `godot` on PATH, or
   set `GODOT_BIN=/path/to/godot`.
3. The map, the Arda inputs, the height grid and the packs (models, pictures, the bake): clone the store beside the checkout and pull (above, "The shared
   store"): `git clone https://github.com/lachupe/indemma-store ../indemma-store && tools/store.sh pull`; then `python3 tools/native_libs.py` (the native libraries, built when not cached).
4. The EmacEArt town pack comes with the store pull (its `emaceart` pack, private like the store).
5. Import once, headless: `<godot> --path Indemma --headless --import`. Then a smoke test:
   `./run.sh --headless --script tests/animation_smoke.gd` (the map is map.conf's) and grep the
   output for FAIL, SCRIPT ERROR and ERROR:.
6. For live play, clone and build the MMapper fork, branch `mume3d`
   (github.com/lachupe/MMapper); the client only needs it for a live session, not for the
   explorer. `land.sh` finds the fork's remote by URL (`MMAPPER_REPO`, default `../MMapper`; `MMAPPER_REMOTE` names it when
   no remote has the URL) and, after every landing, fast-forwards that checkout's `mume3d` and prints
   "rebuild needed" when the head moved.
   The fork's branches (2026-11-02): `mume3d` is the line the client talks to and the default branch; `master` mirrors
   MUME's master (github.com/MUME/MMapper, the checkout's `origin`: never push there) and is merged into `mume3d` now and
   then; `exp/*` are the user's experiments; work branches are cut from `mume3d` and pushed to the fork; merged ones
   are deleted and kept as `archive/*` tags. Anything worth giving back to MUME goes as a small branch cut from `master`.
   Its build also fetches Freyja's area paintings (`build-release/assets/areas`), which the Zone card shows
   (FEAT.6): `run.sh` points `MUME_AREA_IMAGES` at `../MMapper/build-release/assets` (or `build/assets`) when the
   variable is unset; set it yourself for another place. Without them the card shows its text alone.
7. For the Blender body builder (docs/current/assets-and-models.md, tools/blender/): Blender 5.2.2 LTS
   tarball from https://download.blender.org/release/Blender5.2/blender-5.2.2-linux-x64.tar.xz
   (sha256 84098912789dc450e95697c4184fb8a90acbe5111c2ba4aede3fecb57806a168) unpacked to
   `~/opt/blender`; then `~/opt/blender/blender -b --online-mode --command extension install
   -s -e mpfb`; the MakeHuman system assets (CC0, 281 MB) from
   https://files2.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip
   installed with `tools/blender/install_assets.py`. See tools/blender/PROOF-2026-09-29.md.
8. p7zip for the .7z archives: `sudo apt install p7zip-full`.
9. For making models with Meshy or Tripo, or importing a kit: the key, the source folders (`keep/meshy`, `keep/images`,
   `keep/tripo` beside the main checkout, and `manual_downloads`: `tools/store_paths.py` prints
   them; `MESHY_STORE`, `IMAGES_STORE`, `TRIPO_STORE` name others), Blender as in step 7, and what cannot be done
   without them are in docs/current/assets-and-models.md, "Where the files live" and "Meshy". After making or
   downloading something, the user syncs `keep/` to the other machine by hand. The gameThe game and the tests need none of
   it: the installed models are in the packs (`tools/store.sh pull`).
10. For `tools/verifier.sh` to record what each test reads (the result cache's fine key, `tests/run_all.sh
   --record-deps`): `strace`. On the test machine it was not installed on 2026-10-08 and every recording failed
   (TODO T.18).

Licences: each pack's licence text is beside it under `packs/`; `indemma/data/asset-provenance.json`
records every pack the project uses and what may be redistributed.
