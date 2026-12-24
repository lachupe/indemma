# Bake and development in one Docker image: plan (2026-12-24)

Planning only: no code changed, no image built, no bake, Godot or test run. Facts were read on arch (light queries only:
`pacman -Q`, `docker images`, `docker info`, `numpy.show_config()`, one `docker run --rm` of the existing builder to read
its versions). **[unverified]** marks what was not checked against code or a run.

## 0. Answers to the user's questions, short

- **How to set it up:** one image `indemma-dev`, built once from a Dockerfile in the repo with every version pinned (base by
  digest, apt from a dated snapshot, Python, numpy, Pillow, Godot by sha256), pushed to the private registry and also saved
  as a tarball in `keep/`. Never rebuilt "to refresh"; a new version is a new image with a new digest. A wrapper
  (`tools/in_image.sh CMD`, proposed) starts any command in it; `machine.conf` names the image digest per machine.
- **In the container:** Ubuntu and its system libraries (glibc/libm, zlib, reference BLAS/LAPACK, bwrap, xvfb, git,
  compilers), Python 3.14.10 with numpy 2.5.5, Pillow 13.0.0 and the few other Python packages, Qt 6.12.0 Core (static, for
  the native library), Godot 4.7.2. Nothing else: no code, no data, no keys.
- **Outside:** the kernel, the NVIDIA driver (injected from the host at start, it cannot be frozen in an image), all
  repositories and worktrees, `mume3d-store`, `storage/` (scratch, the piece store, kept bakes, caches), `keep/` (read-only),
  keys and logins (`~/.config/gh`, `~/.ssh`, `~/.config/indemma`), the status board service. `~aza/mume` is mounted at
  the same path, so worktree `.git` files (absolute `gitdir:` paths) keep working. The host stays Arch.
- **Where the bake lands:** exactly where it lands today, since it writes only to mounted folders: the work folder
  `<scratch>/release-bake.XXXX/` (kept as `<scratch>/bake-kept/` or `bake-failed/`), the piece store
  `<storage>/bake-store/<checkout>/pieces.sqlite`, and step 11 places the release into `<checkout>/data/world/`. Store push
  (step 12), the commit, the gate and the landing push run on the host, where the keys are.
- **Temp files after stop:** what is written inside the container but outside the mounts (its `/tmp`, its own `$HOME` if
  not mounted, apt caches) is gone after `docker rm`; run it always with `--rm`, so stop means gone. The bake's own
  scratch is on the mounted `storage/` by design, so a stopped bake keeps its kept run and resumes
  (`release.sh --resume`), as today. A step's `tmp/` is removed by the runner after the step anyway.
- **Layers:** yes, split, but for caching and for swapping one part, not for "refreshing": a Godot upgrade rebuilds only the
  Godot layer and above, the Python stack stays byte-identical below. Since packages are never refreshed, the order hardly
  matters for cost; keep the agreed order (Ubuntu+libs, Python stack, Qt, Godot), with Qt copied from the existing builder
  image (seconds, no hour-long compile) and the often-changing developer tools (ruff, gdtoolkit) last.

## 1. Main findings (most important first)

1. **The interpreter unit sees only `sys.version` and numpy's version, not BLAS, libm or zlib.** `bake/shared/manifest.py:611`
   `versions()` returns `"%s %s" % (sys.version, numpy.__version__)`; `code_ran.interpreter()` uses it, and every step's record
   holds it (ADR 0459 points 12 and 15). So today an Arch update of `blas`/`lapack`/`cblas` (3.12.1), `glibc` (2.44) or
   `zlib`/`zlib-ng` changes bake bytes **without waking any step**: kept results of the old libraries mix with new ones. This is
   the strongest reason for the image, and it should be closed in code too (stage 3: add the sums of the loaded native
   libraries to the unit).
2. **The rented difference is most likely BLAS, not CPU dispatch (inference).** Both machines are Zen 5 (Ryzen 5 9600X, Ryzen 9
   9950X), so numpy's own SIMD dispatch picks the same AVX-512 kernels (arch's numpy reports AVX512*/X86_V4 active). What
   differs: arch's numpy uses reference cblas/lapack 3.12 (generic `-march=x86-64`, no CPU dispatch), the rented PyPI wheel
   uses scipy-openblas 0.3.34 (DYNAMIC_ARCH: per-CPU kernels, other summation order). The land's CG (`bake/surface/
   surface_solve.py`, `bake/planes/room_planes.py` `_cg`, numpy only) uses dot products that go to BLAS `ddot`; 4364 vs 4347
   iterations fits that. glibc 2.39 vs 2.44 libm is the second suspect. Not proven; stage 1 tests it.
3. **The laptop will differ by CPU unless the image freezes the kernels.** numpy dispatches AVX-512 on Zen 5 and something
   else on the laptop's CPU [unverified which]; glibc's libm also picks FMA variants by CPU (ifunc). So the image must build
   numpy with CPU dispatch off and a fixed baseline, link reference BLAS, and pin threads (`OPENBLAS_NUM_THREADS=1`,
   `OMP_NUM_THREADS=1`), or arch, rented and laptop do not give one result even from one image.
4. **zlib is a byte input nobody keys.** The bake writes many `.gz` outputs (88 bake modules import zlib/gzip); Python runs
   against zlib 1.4 (built against 1.3.2), and Arch also has zlib-ng installed. Compressed bytes depend on the zlib version.
   The image pins it.
5. **`--pid=host` is required, not optional.** `tools/godot_slot.sh` keeps a ledger of pids and reads `/proc/$pid/cmdline`,
   `environ`, `pgrep -P`, `ps`; `tools/job.sh`, `status_run_records.py`, `status_service.py`, `status_wake.py` check pids too.
   In its own PID namespace a container would see the host's Godots as dead (slots stolen) and the host would see the
   container's as dead. With `--pid=host` the shared files in `.git/godot-slots` and the `flock` locks (`<storage>/bake.lock`,
   git.lock) work across host and container (same kernel, same files).
6. **`docker stop` must not kill a step mid-commit.** Docker sends SIGTERM to PID 1 and SIGKILLs after 10 s. `release.sh` hands
   SIGTERM to the step, which commits finished units (`bake/shared/dirty.py`) and needs time. Run with `--init` (signal
   forwarding) and `--stop-timeout` of several minutes [the needed time unverified; 600 s proposed].
7. **bwrap inside Docker needs two run options.** `bake/step_folders.py:1055` `isolated()` wraps the three Godot steps (8g, 8f,
   8t) in `bwrap --ro-bind / / --proc /proc --dev /dev --tmpfs ...`, and `run()` refuses a Godot step without bwrap
   (`:1176`). Inside Docker, `--proc /proc` fails on the masked `/proc` paths and user namespaces may be filtered: run with
   `--security-opt systempaths=unconfined --security-opt seccomp=unconfined` [unverified on this Docker; `docker info` on arch
   lists only `cgroupns` under security options, no seccomp profile]. Python steps are not wrapped; their reads are recorded
   by the audit hook in `bake/shared/code_ran.py`, so bwrap matters only for 8g, 8f, 8t.
8. **NVIDIA: only 8f needs the card.** 8g (`far_rasters.py`) and 8t (`room_tiles/produce.py`) start `./run.sh --headless`
   (no GPU). 8f starts `tools/headless_gpu_run.sh --gpu=auto` (cage, else xvfb, with Vulkan; NVIDIA ICD
   `/usr/share/vulkan/icd.d/nvidia_icd.json`) and keys its tiles by the driver Godot names (`bake/far/far_levels.py` DRIVER).
   nvidia-container-toolkit is not installed on arch (needs sudo and a Docker restart). The driver (nvidia-open 620.70.06,
   RTX 3060 Ti) comes from the host: an Arch driver update still redraws the far tiles, as today.
9. **Native libraries flip between host and container in a shared worktree.** `native/bin/libmumecore_godot.so` on arch links
   the host's `libQt6Core.so.6` (Arch qt6-base 6.12.0) and glibc 2.44; it cannot load in an Ubuntu image. `tools/native_libs.py`
   keys builds by compiler version and Qt version, so host and image builds have different keys but write the same
   `native/bin/` of the worktree: whichever ran last wins. Fix: build them only in the image, with the static Qt Core the
   release builder already has (as the rented machine does with `CMAKE_PREFIX_PATH=/workspace/qt`); they also load on the host
   (old glibc, Qt inside). The bake itself does not key the binaries (`manifest.godot_sums`: "All c++ libs are not bake code").
10. **The existing builder images are a good Qt source, not a base.** `ghcr.io/lachupe/indemma-builder:linux-qt6.12.0`
    (`sha256:7e91016a9bc29da636f14267e273c8631f7a733690003a3523c234a7bb79ef4f`, built 2026-11-30 from
    `tools/release/linux/Dockerfile` by `tools/release/native.sh`, pushed by `tools/release/push_builders.sh`): Ubuntu 22.04.5,
    glibc 2.35, gcc-12, static Qt 6.12.0 Core in `/opt/qt` (no GUI), godot-cpp 10.0.0-stable in `/opt/godot-cpp`, Python 3.10,
    git 2.34. Its apt layer was not pinned (`apt-get update` at build time), so it is not reproducible from its Dockerfile; the
    registry copy is the record. `COPY --from=<that digest> /opt/qt /opt/godot-cpp` gives the Qt layer for free.
11. **The Python string makes the first image bake a full rebake.** `sys.version` (with its compiler string) is in every step's
    record, so the first bake in the image reruns every step: about 85 min cold on arch (5099 s in the last arch run), with
    world bytes that differ slightly from today's (like rented: 19 of 78 files), so a new world pack (~420 MB) goes to
    players once.
12. **Recorded reads differ on the rented run (open).** Its manifest lacks reads arch has (step 5: 1536 files under
    `data/world/readings`; 7s, 8c, 8tp). Python reads come from the audit hook, not bwrap, so the missing bwrap is probably not
    the cause. A guess to test: the rented store had kept results, and "a run that took kept results opens less"
    (docs/current/bake-steps.md). The image does not fix this by itself; stage 1 compares the read lists too.
13. **Docker defaults that would break the bake silently:** `/dev/shm` is 64 MB (forked pools; use `--ipc=host`); the locale
    (host `en_US.UTF-8`; shell `sort` order differs under `C.UTF-8`, so the image generates `en_US.UTF-8`); timezone
    (Europe/Berlin, logs); a `--memory` limit would make `bake/shared/pool_size.py` overcommit, since it reads
    `/proc/meminfo` (host memory), so set no memory limit; `powerprofilesctl` is absent inside (laptop guard in
    `godot_slot.sh`): pass the host's profile in, or mount the system D-Bus socket read-only.
14. **The rented machine is itself a container (vast.ai).** No Docker inside it. It can use the image only as the instance's
    own image (pulled from a registry, which needs a read token on the rented side, a key the user has not allowed there), or,
    for a test, by running the exported image root with `proot` (no privileges, slower syscalls) [unverified there].

## 2. Stages, each with its check (the byte compare first)

Price of the whole track: one Opus medium subsession for stages 0-3 (Dockerfile, wrapper, code), Sonnet for lookups and
waits, two reviews (second at higher effort) before any machine run; machine time: one image build (~20-40 min on arch,
mostly numpy from source; Qt is copied), stage 1 about 30 min of arch CPU plus ~20 min on rented, one full rebake at a batch
landing that runs anyway. Nothing starts while arch's current bake runs.

**Stage 0: write, no machine time.** On a branch: `tools/image/Dockerfile` (no comments, per AGENTS.md; the why in
`docs/current/bake-image.md`), `tools/image/python.lock` (pip `--require-hashes`), `tools/image/apt.list` (exact versions,
snapshot date), `tools/in_image.sh`, `machine.conf` keys `IMAGE` (digest) and `IMAGE_GPU` (none|cdi). Check: two reviews
(the second a fresh context at higher effort), a dry `docker build --check` lint only.

**Stage 1: the byte compare of step 5 (the land) in the image, arch against rented.** Steps:
1. After the running bake ends: build the image on arch, `docker save | zstd` into `keep/images/` [path to decide] and
   record its digest.
2. Fixture: from the newest kept run (`storage/tmp/claude/mume3d/general/bake-kept/20261224-142603-world`, or the one the
   coordinator names) copy the work folder up to and with 5h, plus a copy of that checkout's piece store
   (`storage/bake-store/indemma-landing/pieces.sqlite`, 11 GB) into `storage/docker-plan-1224/fixture/`, and note the commit.
   The kept run's own `5/out` is the host result (H) for free. Code: a detached scratch worktree at that run's commit on
   both machines (the rented one has `main` checkouts; fetch the SHA). Workers do not bake: this one-step run needs the
   coordinator's explicit scope (AGENTS.md, ADR 0515).
3. Arch, in the image: run step 5 alone on copies (`MUME_BAKE_STORE` pointing at the store copy; kept tiles off, so nothing is
   read back from host-made tiles: `MUME_BAKE_CALL_CACHE=off` / `step_folders try ... --cold` [exact switch unverified]) -> A1.
4. Rented, in the image via `proot` of the exported root (or a new instance from the image, decision D4): the same fixture,
   the same command, twice -> R1, R2 (8 min each there; gives the two-run determinism check cheaply).
5. Compare per file with the existing `storage/rented/bake-compare-1223/cmp.py`/`num.py`, and compare the recorded reads.
Check: **R1 == R2** (one machine repeats itself), **A1 == R1** byte for byte (the image freezes the numbers across CPUs), and
A1 vs H says how much the libraries alone move (informative). A1 != R1: look at BLAS threads, numpy dispatch, glibc ifunc
(`GLIBC_TUNABLES`), before anything else.

**Stage 2: the image on arch, piece by piece (light runs, one at a time).** bwrap probe (`bwrap --ro-bind / / --proc /proc
--dev /dev true` inside); GPU probe after the toolkit is installed (`headless_gpu_run.sh` writes `driver.json` naming NVIDIA;
cage or xvfb); native libs built in the image with static Qt, then loaded by the host's Godot too; `./run.sh --headless
--import` in a scratch worktree; a slot taken inside is seen by `godot_slot.sh` outside and the reverse. Check: each probe
green, and `godot_slot.sh --show` agrees inside and outside.

**Stage 3: code, contract first (one branch, one gate).** (a) the bake rules on the interpreter unit and ADR 0459 points 12 and 15 (new ADR): the
interpreter unit adds the sums of the native libraries the process loaded (from `/proc/self/maps` after numpy, zlib, math
imports: libm, libz, libblas, liblapack, numpy's `.so`), so any library change wakes the steps on host or image alike. (b)
`release.sh` refuses on an integrator whose `machine.conf` names `IMAGE` unless it runs inside that image. (c) Step 12 store
push, `land.sh`'s commit and push, `records.py sync` stay on the host: `land.sh` runs `tools/in_image.sh bake/release.sh
--run --no-push ...`, then `tools/store.sh push` itself. (d) `tools/quick_gate.sh`, `tests/run_all.sh`, `run.sh`, bake tools
re-exec through the wrapper when `IMAGE` is set; the gate record (`.git/gate-results/<sha>.json`) names the image digest and
`handover_check.sh` takes only an in-image gate once switched. Check: `tools/quick_gate.sh --landing` in the image, a
contract test that the interpreter unit holds the library sums, and the review of ADR 0511.

**Stage 4: gates in the image.** One full gate of main in the image on arch beside one on the host (same tip). Check: the same
greens and reds, or each difference explained (timing tests, user:// caches).

**Stage 5: the switch bake.** At the next batch landing bake that runs anyway (bake rules: a named batch), bake in the image
cold. Check: all steps green, verify 10 green, `tools/quick_gate.sh --landing` after, the land/surface comparison with
`land/surface.json` (memory: release surfaces), the user's look in the game if a first visible change is expected (expected:
none visible; numbers move at the 0.001 level).

**Stage 6: rented machine and laptop.** Rented: tests, gates and trial bakes in the image (D4); its trial bake of one commit
must then equal arch's byte for byte, which is what landing a rented bake needs (still owed apart from this: a way for
`land_package` to take a foreign bake, FINDINGS item 4). Laptop: pictures in the image if Docker is there [unverified];
its far tiles differ by GPU driver by design. Check: one rented trial bake equals arch's last bake (`cmp.py`).

## 3. Open decisions, recommendation first

Asked of the user (they change a key, sudo, or what players download); the rest Fable or the coordinator decides and records.

| # | Decision | Recommendation | Other options | Who |
|---|---|---|---|---|
| D1 | The first image bake changes the world's bytes slightly (full rebake, ~85 min, one new world pack for players) | accept, at the next batch landing bake | keep host Python bakes forever (no freeze) | user |
| D2 | NVIDIA in Docker | install `nvidia-container-toolkit` on arch (sudo, Docker restart, not during a bake), CDI mode (`--device nvidia.com/gpu=all`) | 8f alone on the host (breaks the one-image rule for one step) | user (sudo) |
| D3 | How the rented machine gets the image for production | private ghcr image plus a read-only `read:packages` token in the vast instance setup, revoked when the machine goes (2026-12-31) | public image (holds nothing private: Ubuntu, Python, Qt Core static, Godot; still "public", so the user's word); stay at `proot` | user (key there) |
| D4 | Rented for stage 1 | `proot` of the exported image root, no key | new instance from the image | Fable |
| D5 | Base | Ubuntu 22.04 by digest, the same as the release builder (one toolchain: gcc-12, glibc 2.35) | Ubuntu 24.04 (newer git 2.43, cage 0.1.5, glibc 2.39) | Fable |
| D6 | BLAS and kernels | numpy 2.5.5 built from source in the image against Ubuntu's reference BLAS/LAPACK, `cpu-dispatch=none`, fixed baseline (x86-64-v3 if the laptop has AVX2 [unverified], else v2), threads 1 | PyPI wheel (scipy-openblas) with `OPENBLAS_CORETYPE` pinned and threads 1 | Fable, after stage 1 |
| D7 | Python | python-build-standalone 3.14.10 by sha256 (what rented runs; no compile) | CPython compiled in the image with its gcc | Fable |
| D8 | bwrap in Docker | `--security-opt systempaths=unconfined --security-opt seccomp=unconfined` (the container is a freezer, not a security boundary) | Docker-level isolation per Godot step (a bigger rework of `isolated()`) | Fable |
| D9 | Where agents run | on the host; heavy commands (bake, tests, gates, Godot, native build) go through `tools/in_image.sh` | whole sessions inside a container | Fable |
| D10 | Keys | stay on the host: store push, commit, landing push, `records.py sync`, `gh` on the host | forward `gh` token and ssh agent into the container | Fable |
| D11 | Native libraries | always built in the image with static Qt; the host uses the same files | per-machine builds as today | Fable |
| D12 | Interpreter unit | add the loaded native libraries' sums (the bake rules on the interpreter unit, new ADR) | image digest only (misses host runs) | Fable, contract first |
| D13 | Image archive | ghcr private plus `docker save` tarball in `keep/` (the user backs `keep/` up) | registry only | Fable |
| D14 | MMapper and Blender | stay on the host for now (MMapper needs Qt GUI and a display; Blender is not in the bake) | later layers | Fable |

## 4. The image: contents and layers, versions as found

Today's host versions (arch, `pacman -Q`, 2026-12-24) and what the image takes. "Pin" means exact version, by digest or sha256.

| Layer | Contents | Host today | Image |
|---|---|---|---|
| 0 base | Ubuntu | Arch, rolling | `ubuntu:22.04@sha256:<to pin>` (D5) |
| 1 system | glibc/libm, zlib, reference libblas3/liblapack3, bubblewrap, git, rsync, util-linux (flock), procps, strace, xvfb, xauth, cage + wlr-randr (if they work on 22.04 [unverified]), vulkan loader, mesa (lavapipe fallback), sqlite3, p7zip, gcc/g++ (the bake's C kernels via `tools/native_cache.py`, the native build), cmake, ninja, pkg-config, locale en_US.UTF-8, tzdata | glibc 2.44, zlib 1.4 + zlib-ng 2.3.3, blas/lapack/cblas 3.12.1, bubblewrap 0.13.1, git 2.56.1, strace 7.3, xvfb 21.1.26, cage 0.3.1, vulkan-icd-loader 1.4.363 | Ubuntu's versions from `snapshot.ubuntu.com` at one fixed date, listed in `apt.list` (glibc 2.35, git 2.34, bwrap 0.6.x [check `--perms`, `--remount-ro` used by `isolated()`]) |
| 2 Python | Python, numpy, Pillow, psutil, PyYAML, matplotlib (tools and tests only) | python 3.14.10 (GCC 16.2.1), numpy 2.5.5, Pillow 13.0.0, psutil 7.2.2, PyYAML 6.0.3, matplotlib 3.11.2 | python-build-standalone 3.14.10 (D7); numpy 2.5.5 from source (D6); Pillow 13.0.0 wheel; the rest by `python.lock` with hashes; `python3` first on PATH (Ubuntu's 3.10 must not be the one found: `bake/recipe.py` `PYTHON = "python3"`) |
| 3 Qt | static Qt 6.12.0 Core `/opt/qt`, godot-cpp `/opt/godot-cpp`, immer 0.8.1, glm | Arch qt6-base 6.12.0 (dynamic) | `COPY --from=ghcr.io/lachupe/indemma-builder@sha256:7e91016a...` |
| 4 Godot | Godot 4.7.2 stable linux.x86_64 | `~/.local/share/godot-4.7.2/` | `/opt/godot/Godot_v4.7.2-stable_linux.x86_64` by sha256; `ENV GODOT_BIN` (the environment beats `machine.conf`: `bake/shared/paths.py` `machine_settings()`); the engine key is its `--version` text, so the path change wakes nothing |
| 5 dev tools | ruff 0.17.8, gdtoolkit 4.5.0 and the rest of `tools/requirements-dev.txt` | `<storage>/tools/dev-venv` (built with the host Python) | in the image; the host's dev-venv is not used inside (its python link would be wrong) |
| env | `PYTHONHASHSEED=0` (release.sh sets it too), `OMP_NUM_THREADS=1`, `OPENBLAS_NUM_THREADS=1`, `LANG=en_US.UTF-8`, `TZ=Europe/Berlin`, `INDEMMA_IN_IMAGE=<digest>` (set by the wrapper) | | |

Not in the image: the NVIDIA user-space driver (the toolkit injects the host's), keys, code, data.

## 5. How it runs: mounts and options

`tools/in_image.sh` (proposed) runs, with `$MUME` the machine's workspace (`~aza/mume` on arch, `~db/mume` on the
laptop):

```
docker run --rm --init --stop-timeout=600 \
  --user "$(id -u):$(id -g)" --group-add video --group-add render \
  --network=host --pid=host --ipc=host \
  --security-opt systempaths=unconfined --security-opt seccomp=unconfined \
  [--device nvidia.com/gpu=all -e NVIDIA_DRIVER_CAPABILITIES=graphics,compute,utility,display] [--device /dev/dri] \
  -v "$MUME:$MUME" -v "$MUME/keep:$MUME/keep:ro" \
  -v "$MUME/storage/container-home/$(hostname):$HOME" \
  -v "$HOME/.local/share/indemma-tools:$HOME/.local/share/indemma-tools" \
  -e HOME -e SCRATCH -e NICE -e GODOT_SLOTS ... -w "$PWD" "$IMAGE" "$@"
```

| Path | Mode | Why |
|---|---|---|
| `$MUME` (all repos, worktrees, `mume3d-store`, `storage/`, `MMapper/`) | rw, same path | worktree `.git` files hold absolute `gitdir:` paths (`~aza/mume/mume3d/.git/worktrees/...`); `machine.conf`, slot ledger, gate records live in `.git`; the bake writes `storage/` and `data/world` |
| `$MUME/keep` | ro (over the rw mount) | durable sources; nothing in the bake writes it |
| container `$HOME` = `storage/container-home/<host>` | rw | Godot's `user://` (`~/.local/share/godot/app_userdata`), `~/.local/share/indemma-tests`, shader caches: kept between runs, apart from the host's (other Mesa/driver libraries) |
| `~/.local/share/indemma-tools` | rw | tool logs and data the host tools also read (`godot_slot.sh`, `tools/lib/tool_user.sh`) |
| not mounted | | `~/.ssh`, `~/.config/gh`, `~/.config/indemma` (keys), `~/.claude*`; the host's Godot and Python |

uid: the container runs as the caller's uid/gid (1000:1000 for `aza`), so every file written is the user's; the image needs no
user of its own (a `passwd` line for uid 1000 avoids "I have no name" in git [check]). `docker` group membership
(aza is in it) is root-equivalent: acceptable on these machines.
`machine.conf` is shared by host and container (it lives in `.git`); keys that must differ inside (GODOT_BIN, SCRATCH if
any) come from the environment, which wins.

## 6. Every bake step: where its input comes from, what runs it, where its output goes

Order from `bake/release.sh` and `bake/recipe.py` (`stamps()`, `inputs()`), times arch / rented from
`storage/rented/bake-compare-1223/step-times.tsv` where measured. "Box": runs inside the image. Inputs that are "store" are
pieces in `<storage>/bake-store/<checkout>/pieces.sqlite` (mounted); "work" is `<scratch>/release-bake.X/<tag>/in` (read-only
links to earlier steps' `out/`); "git" is the checkout (map `data/map`, `data/overlays`, `data/` tables, code); "arda" is
`mume3d-store/arda` (via `tools/store_paths.py arda`).

| Step | Input from | Runs | GPU / Godot | Output to |
|---|---|---|---|---|
| preflight `map-lineage`, `map-bound`, `far_levels --machine` (GPU probe), `found_fresh` | git | box, Python | 8f's probe needs the card | refusal or nothing |
| begin (`bake_store_driver begin`): ingest | git map, overlays, readings | box | no | store (`room`, `room.pm`, `room.rr`, `exit`, `cell`, `entry`, `reading`) |
| 1m area masks, 1r relief | store; `data/world/relief.json` | box | no | store |
| 2 facts, 2p people, props, 3l rooms layout, 1t terrain facts, 3 edges (560/93 s), 3r rooms (98/44 s) | store, git tables | box, transformer driver | no | store; `people.json`, `front_stairs.json`, `rooms.json.gz` into work `out/` |
| 3y verify doors | store | box | no | verdict pieces |
| 5h heights (379/151 s) | store, arda | box | no | work `5h/out` |
| 5 the land (1757/466 s) | store, arda, work | box, forked tiles, numpy CG (BLAS) | no | 40 land files in work `5/out`, store kinds |
| 6e, 6c, 6w (167/52 s) | store | box | no | store |
| 7 answered edges | store | box | no | `edges.json.gz`, `sides.json` |
| 7p paint, 7v gates, 7c cover, 7y verify | work, store | box | no | `paint.bin`, `cover.bin`, final `world.json` ... |
| 7s side pieces (207/95 s), 7sy | work, store | box | no | `side_pieces.bin` ..., store |
| 7k cave shell (642/83 s), 7ky | store | box, forked, threads 1 | no | `cave_shell.bin`, `play_zones*` |
| 8s, 8w, 8, 8o, 8i, 8x, 8y | work, store | box | no | `ways.json.gz`, `overlay.var`, `layout.var`, `land_inputs.bin` ..., store |
| 8g far rasters | work, store | box: Python + `./run.sh --headless` Godot in **bwrap** | Godot, no GPU | store `far_rasters.*` |
| 8f far levels (106/129 s; cold up to 1055 s) | work, store | box: Python + `headless_gpu_run.sh` (cage/xvfb, Vulkan) Godot in **bwrap** | **Godot and GPU**; tiles keyed by the driver | `far_levels.0-3.bin` |
| 8t room tiles (348/281 s), 8tp, 8te | work, store | box: Godot shards `--headless` in **bwrap**, then Python | Godot, no GPU | store; `room_tiles.bin` |
| 8c, 8ce side chunks | store | box | no | `side_chunks.bin` |
| 9 manifest | work (every release file) | box | no | `manifest.json` (holds every step's code record, with the interpreter unit) |
| 10 verify | work, store | box | no | `verified.json` |
| 11 place | work 9, 10 | box (`bake/place.py`) | no | `<checkout>/data/world/` (mounted: the bake lands here) |
| kept run | | box (`step_folders keep-good`) | | `<scratch>/bake-kept/` (newest), failed: `<scratch>/bake-failed/` |
| 12 store push (77 s) | `data/world/` | **host** (`tools/store.sh push`, git over https with the `gh` login) | no | GitHub `lachupe/indemma-store` world branch; `data/store.json` rewritten |
| commit | `python3 -m bake.bake_inputs commits` list | **host** (`tools/land.sh`) | no | the landing branch, then `main` on GitHub |
| gate after the bake | the landed tree | box (`tools/quick_gate.sh --landing`) | Godot tests, some GPU | `.git/gate-results/<sha>.json` |
| release to players | `main`, the world pack | GitHub CI (`.github/workflows/release.yml`, its own builder images), host tools in `tools/release/` | no | the game's packages |

## 7. What is temporary, what survives

| Where | Stop (`docker stop`) | Remove (`--rm`, always) | Holds |
|---|---|---|---|
| container's own layer: `/tmp`, `/var`, anything outside mounts | survives until removed | **gone** | nothing the bake needs (steps get `TMPDIR=<work>/<tag>/tmp` on the mount) |
| `<scratch>/release-bake.X/` work folder | survives | survives | the running bake; on stop it becomes the kept failed run, resumable |
| `<scratch>/bake-kept`, `bake-failed`, `<storage>/bake-logs` | survives | survives | resume and logs, as today |
| `<storage>/bake-store/`, `<storage>/cache` (C kernels, call caches) | survives | survives | pieces and caches; the image's compiler gets its own kernel cache entries (the compiler version is in the key) |
| `data/world/` of the checkout | survives | survives | the placed release |
| `storage/container-home/<host>` | survives | survives | Godot user data and shader caches of the image |
| the image | | survives (`docker rmi` only) | the frozen tools; plus the tarball in `keep/` |

## 8. Three technical points in detail

**bwrap inside Docker.** `isolated()` needs: a user namespace (unprivileged bwrap), mounting a fresh `/proc`, tmpfs mounts,
`--dev-bind` of `/dev/dri` and `/dev/nvidia*`. Docker blocks the first two by default (seccomp filters `unshare`/`clone` with
`CLONE_NEWUSER` without CAP_SYS_ADMIN; masked `/proc` paths make a new proc mount "too revealing"). D8's two options lift
both. Check in stage 2 with a bare `bwrap` call, then one Godot step through `step_folders try`. The rented run had no bwrap
(it is a container without these options): the same fix applies only to a container we start.

**NVIDIA passthrough.** With the toolkit in CDI mode the host's driver libraries, `/dev/nvidia*` and the Vulkan/EGL ICD
files are mounted at start. `headless_gpu_run.sh` looks for `/usr/share/vulkan/icd.d/nvidia_icd.json`; the toolkit may put it
under `/etc/vulkan/icd.d/` [unverified]: the probe in stage 2 tells. The driver is the host's (620.70.06 now); 8f keys its
tiles by the driver name Godot reports, so a driver update redraws them, in the image as on the host. If `cage` on Ubuntu 22.04
does not start on NVIDIA, xvfb is the script's own fallback.

**CPU-dependent kernels.** Three places choose code by CPU at run time: OpenBLAS (DYNAMIC_ARCH, in the PyPI numpy wheel),
numpy's own SIMD dispatch (`__cpu_features__`; AVX-512 on both Zen 5 machines), glibc libm (FMA variants by ifunc). An image
freezes the libraries but not the CPU, so: reference BLAS (no dispatch) or OpenBLAS with `OPENBLAS_CORETYPE` fixed;
numpy built with `-Csetup-args=-Dcpu-dispatch=none` and one baseline; threads 1 for BLAS (already set for 7k and several
steps in code: `cave_shell/step.py`, `planes_faces_stage.py`, `heights_step.py`, `world_bake.py`); glibc's choice pinned
with `GLIBC_TUNABLES=glibc.cpu.hwcaps=...` only if stage 1 shows a difference. The bake's own C kernels are built with parity
flags (no FMA, no fast math: `bake/shared/native.py`), so their compiler matters little.

## 9. Development, tests and gates

- Agents stay on the host (D9). `tools/in_image.sh` wraps: `tests/run_all.sh`, `tools/quick_gate.sh` (and `--landing`),
  `./run.sh`, `tools/godot_slot.sh` users, `bake/release.sh`, `python3 -m bake.*`, `tools/native_libs.py`, `tools/build_native.sh`.
  With `IMAGE` set in `machine.conf`, these re-exec themselves inside when `INDEMMA_IN_IMAGE` is unset (one rule, no second
  path). Light text tools (`status.py`, `records.py`, `task_index.py`, git) run on the host.
- The test result cache already separates them: the coarse key has the engine path, size and time, and the Python version
  for Python tests (`tools/test_cache.py`), so host and image passes do not mix. The gate record should name the image digest.
- Slots: one ledger (`.git/godot-slots`) for both, through `--pid=host`. Thermal (`/sys/class/thermal`) and pressure
  (`/proc/pressure`) are visible inside.
- Screenshots and captures: `headless_gpu_run.sh` inside works like 8f; `--display=window` (the user's screen) stays on the
  host.
- The user's own play and MMapper stay on the host.

## 10. Laptop and rented machine

- **Laptop** (user `db`, `~db/mume`): the same image by digest; `$MUME` differs, which is fine since paths come from
  `store_paths.py` and the mount keeps them equal inside and outside. Docker installed? [unverified]. SentinelOne may slow
  or kill container files [unverified]. Its GPU (Intel ICD is the script's default) differs, so its far tiles never equal
  arch's: its bakes stay looks, as now, but every other step can then equal arch's bytes, if D6 freezes the CPU paths.
  Balanced power profile: pass `powerprofilesctl get` from the host into the container (or mount `/run/dbus/system_bus_socket`
  read-only and add the client to the image).
- **Rented** (vast 9950X, offer ends 2026-12-31): itself a container, no Docker inside. Stage 1 via `proot` (D4); production
  only as the instance's image (D3), which means recreating the instance (its `/workspace` packs and checkouts copied or
  fetched again [unverified how vast keeps volumes]). With the image there, the Python string, BLAS and libm match arch, which
  removes FINDINGS items 1 and 2 of "still missing to land a rented bake"; items 3 (reads) and 4 (taking a foreign bake) stay.

## 11. Migration cost

- Image build ~20-40 min on arch once [estimate], ~3 GB on `/var/lib/docker` (98 GB free on `/`).
- Native libraries and C kernels rebuilt once in the image (minutes).
- One full rebake: every step reruns (interpreter unit). ~85 min on arch cold (5099 s last time); 8f may redraw all tiles if
  its tile keys hold the interpreter [unverified]: up to ~18 min more.
- One new world pack (~420 MB) pushed and downloaded by players; numbers move at the 0.001 level, nothing visible expected.
- Godot `.godot/` import cache: same engine version, so no reimport expected [unverified].
- Agents' habits: the wrapper is transparent once the tools re-exec themselves.

## 12. Risks

| Risk | Effect | Guard |
|---|---|---|
| Stage 1 shows A1 != R1 inside one image | the image alone does not freeze numbers | D6 options in turn, then GLIBC_TUNABLES; decide whether differences of 0.001 are accepted (FINDINGS item 1) |
| bwrap will not run inside Docker even with D8 | Godot steps refuse | `--cap-add SYS_ADMIN`, or a setuid bwrap in the image, or Docker-level isolation (rework) |
| NVIDIA toolkit install or Docker restart during a bake or landing | breaks the running job | install only between packages, coordinator's word |
| `docker stop` with a short timeout | a step killed mid-transaction | `--init --stop-timeout=600`; SQLite transactions still keep the store consistent |
| Host and image write the same `native/bin` | flip-flop, a lib that does not load | D11: image builds only |
| Old git 2.34 in the image against a repo touched by git 2.56 | an unknown extension or index format refused | stage 2 runs `git status`/`worktree list` inside; else a newer git (24.04 or a pinned PPA build) |
| pip or apt sources vanish | the Dockerfile cannot be rebuilt | tarball in `keep/`, registry copy; the image, not the Dockerfile, is the record |
| A host library update still reaches host-side runs | unkeyed byte drift on the host | D12 makes it wake the steps; after the switch only the image bakes |
| Laptop security software | container files removed | test once with a small run; laptop is pictures-only now anyway |
| Recorded reads still incomplete | a later bake keeps a stale step | separate ticket; stage 1 compares the read lists |
| Docker's `/dev/shm` 64 MB, memory limits, locale | silent failures or other sort order | `--ipc=host`, no `--memory`, `en_US.UTF-8` in the image |

## 13. Data flow (draft for the later diagram)

```mermaid
flowchart LR
  subgraph HOST["Host (Arch; laptop; rented = its own container)"]
    GIT["git checkout / worktree<br/>map, overlays, data tables, code"]
    STOREREPO["mume3d-store<br/>arda, packs"]
    KEEP["keep/ (ro)"]
    STORAGE["storage/<br/>bake-store pieces.sqlite<br/>scratch work folder, bake-kept<br/>cache, container-home"]
    WORLD["checkout data/world/"]
    KEYS["keys: gh, ssh, meshy"]
    GPU["NVIDIA driver + card"]
    LEDGER[".git: machine.conf, godot-slots,<br/>gate-results, bake.lock"]
    PUSH["store.sh push (step 12)"]
    LAND["land.sh: commit, push main"]
  end
  subgraph IMG["indemma-dev image (frozen by digest)"]
    L0["Ubuntu 22.04 + glibc, zlib, ref BLAS, bwrap, xvfb, gcc"]
    L1["Python 3.14.10, numpy 2.5.5, Pillow 13.0.0"]
    L2["Qt 6.12.0 Core static, godot-cpp"]
    L3["Godot 4.7.2"]
    RUN["release.sh steps:<br/>begin, 1m..3y, 5h, 5, 6e..7ky,<br/>8s..8y, 8g/8t (Godot headless, bwrap),<br/>8f (Godot + GPU, bwrap), 9, 10, 11"]
    TESTS["tests, gates, native build"]
  end
  GIT -->|mounted rw, same path| RUN
  STOREREPO -->|arda, packs| RUN
  KEEP -.->|ro| TESTS
  LEDGER <-->|slots, locks, pid=host| RUN
  GPU -->|toolkit CDI| RUN
  RUN <-->|pieces| STORAGE
  RUN -->|step 11 place| WORLD
  WORLD --> PUSH
  KEYS --> PUSH
  PUSH -->|world pack| GH[("GitHub indemma-store")]
  PUSH -->|data/store.json| LAND
  KEYS --> LAND
  LAND -->|main| GHG[("GitHub indemma")]
  GHG --> CI["release CI -> players"]
  GIT --> TESTS
  TESTS -->|gate record| LEDGER
```

## Sources read

`storage/rented/bake-compare-1223/FINDINGS.md`, `storage/rented/HANDOVER.md`, `storage/rented/remote.sh`; in `mume3d`
(8cbc59f499): `AGENTS.md`, `bake/release.sh`, `bake/recipe.py` (stamps, inputs), `bake/step_folders.py` (`isolated`, `run`),
`bake/shared/manifest.py` (`versions`, `godot_engine`), `bake/shared/code_ran.py` (`interpreter`), `bake/shared/native.py`,
`bake/far/far_levels.py`, `bake/far/far_rasters.py`, `bake/room_tiles/produce.py`, `tools/headless_gpu_run.sh`,
`tools/godot_slot.sh`, `tools/native_libs.py`, `tools/test_cache.py`, `tools/store_check.py`, `tools/release/native.sh`,
`tools/release/push_builders.sh`, `tools/release/linux/Dockerfile`, `.github/workflows/release.yml`,
`docs/current/bake-steps.md`, `docs/contracts/bake-rules.md`, ADR 0459, ADR 0472, `docs/setup.md`, `tools/requirements-dev.txt`.
Not read in full: `docs/current/bake-pipeline.md` (headings only; `bake-steps.md` covers the steps).
