---
id: "FEAT.418"
kind: "feature"
status: "done"
priority: "P2"
area: "release"
renamed_from: []
owner: "unassigned"
closed: "2026-12-09"
---

# FEAT.418 — Release build for Linux, Windows and macOS with an update-ready data split
## Goal and scope

A release of Indemma for Linux, Windows and macOS. It is split into small versioned packs listed in one manifest: an
engine pack per platform (executable and native libraries), plus code, playdata (items, mobs, exits), world, and one
pack per store asset pack. A later updater can replace one pack alone. The plan, the pack table, the manifest, the
build hosts and the questions:
[plan-release-build-2026-11](../../../current/plan-release-build-2026-11.md). Owner: the Release build session; the
Coordinator lands. Play data shape agreed with FEAT.417 (UI fixes, ADR 0175): a top-level `"version"` written by the
packer, `"base_version"` in overlays and update records.

## Acceptance

- `tools/release/build.sh` writes a Linux, a Windows and a macOS build from one checkout, each with the packs and one
  `packs/manifest.json`. No bake runs; it packs the world the last package baked.
- Every shipped file is in exactly one pack (a check); nothing a non-code pack owns is `preload()`ed (a contract test).
- The exported game loads its packs through PackLoader and writes one start-log line naming the packs. A repo checkout
  (no manifest) behaves as today.
- Rebuilding only `playdata` changes only its manifest entry, and the installed game picks the new pack up from
  `user://packs/` with the other packs untouched.
- The three builds start and draw a room: Linux on arch and the laptop, Windows and macOS on the user's machines (or CI).

## Validation

Per step, as in the plan (R1-R7): quick gate, the PackLoader smoke, one off-screen start of the exported Linux build,
then the user's starts on Windows and macOS.

## Decisions and evidence

- 2026-11-29, measured on origin/main 5d179f32a: the export templates for all three platforms are installed (4.7.2).
  Only linux.x86_64 native libraries exist. Models load as imported resources (`.godot/imported` 5.1 GB). The store
  has 13 asset packs (3.5 GB raw) and the world pack (142 MB). `assets/emaceart` is read at run time but is in neither
  git nor the store.
- ADR numbers reserved by the Coordinator: 0177 (packs, versions, manifest), 0178 (native libraries per platform,
  build hosts), 0179 (updates in `user://packs`, the install is never written). Written with R2/R3, after the user's
  answers.

- 2026-11-30, decided by the Release build session (the user asleep; the Coordinator: "decide simple calls yourself, log
  them in FEAT.418"):
  - One full export split by the files' sources (tools/release/packer.py) instead of per-pack exports or PCKPacker
    from a tool script: the packs together are byte for byte the export that starts, and only `code` holds the caches.
  - The builder is Ubuntu 22.04 (glibc 2.35) with gcc 12, CMake from PyPI (Qt 6.12 needs 3.25+), Qt 6.12.0 static
    Core (ADR 0182). libstdc++ and libgcc are linked in.
  - A release keeps its user data in its own folder `indemma` (`config/custom_user_dir_name`), apart from a checkout's
    "MUME · Room Playground", so tester builds never share settings or caches with the developer's runs.
  - The autoload is called `ReleasePacks` (PackLoader is the class; Godot refuses an autoload with its class name).
  - A release defaults to the embedded core through the project setting `indemma/link/default` in its override.cfg;
    the player's setting and `--link=` still win.
  - tools/make_release.sh is deleted; tools/release/build.sh replaces it.
  - 2026-11-30 (R5a): the Windows builder is Ubuntu 24.04, not 22.04: a DLL does not depend on the builder's C
    library, and 22.04's MinGW is gcc 10 (not tried; likely too old for Qt 6.12 and the core's C++20). MinGW-w64
    gcc 13, posix threads; libgcc, libstdc++ and winpthread static (`-static`), Qt Core static for MinGW built
    against a host qtbase (`-qt-host-path`), zlib MinGW's static libz.a. No MinGW runtime DLL, Qt6Core.dll or
    zlib1.dll ships (ADR 0182's static idea, over ADR 0178's "Qt6Core.dll beside the executable").

## Handoff / resume

Updated: 2026-11-30 CET
Commit: feat/release-linux-r4 (R4)
Implemented: R0-R3 landed. R4: tools/release/build.sh (export, split, manifest, override.cfg, play.sh, MAP-MODEL.md),
tools/release/packer.py (pack format 3/4 reader and writer, files to packs by source, versions kept when the bytes
are the same, playdata's "version" stamp), tools/release/native.sh and tools/release/linux/Dockerfile (ADR 0182),
the shipped map res://data/world/map.xml as the default map (map_explorer.gd), LinkChoice's release default.
tests/test_release_packer.py; pack_loader_smoke names the code version; link_transports_smoke the release default.
The core library builds from MMapper's exp/core-backend as today (no commit of it is needed by this branch).
Validation: a headless start of the split build loaded every pack and the shipped map with no error (plan, "R4
results"); quick gate.
Next action: ADR 0183 / DataRoot is done (feat/dataroot-retire-0183); then FIX.720, FIX.723, R5 Windows (MinGW,
static Qt Core), R7 one pack alone.
Blockers / unverified: a start on a screen; the runtime-read census that trims bake-only data from `code` and `world`.
2026-11-30 R5a (feat/release-windows-native-r5, stacked on feat/dataroot-retire-0183): tools/release/windows/Dockerfile
(+ MinGW toolchain file, loadcheck.c), `tools/release/native.sh --platform=windows`, the windows.x86_64 lines of the
three .gdextension files. All three DLLs build, import Windows' own DLLs only and load under Wine (plan, "R5a
results"); MMapper's core needed no change. Next: R5b, the Windows export preset and its packs (build.sh), a start on
Windows.
2026-12-01 release set (feat/release-set-packer-418): the packer ships only the release set (FEAT.440, ADR 0196:
store_check.release_set_files over the library's manifests), so a release comes out the same from a release or a
library checkout; a store file outside it is left out and counted; a release-set file the export lacks stops the
packer (documents and a .gltf's .bin buffer are never exported and not counted); the closed files (tools/assets.py
release "closed") are counted per pack, and build.sh refuses any loose file besides the engine, the code pack and its
own files. Fixed: build.sh copied native.sh's scratch folder into the release as an engine file (the packer then
failed). Validation: a full Linux export on arch, packed: 17 packs, 3.8 GB, 0 outside the release set (a release
checkout), 0 missing, closed files 10 in creatures and 84 in emaceart; unit tests; quick gate. Unverified: the
filter on a library checkout (unit-tested only). Open: licence texts (.txt) of CC-BY packs are in the release set but
Godot never exports them, so no release carries them; an attribution file is owed before a public release.
2026-12-01 22:00 R5b (the Release build session): a Windows build from build.sh (fix/launcher-leftovers 0e49b9910,
signed manifest with serial and kind) starts under Wine headless with every pack and the three DLLs, and on a virtual
screen draws the start screen and a room (Kizdin Crafts) on Mesa's software OpenGL; details and pictures in
docs/current/plan-release-build-2026-11.md "R5b results". Next: the user's start on real Windows (the build folder
~/mume/storage/tmp/release-win-1201/out, 3.9 GB, can be copied as it is); macOS needs a Mac or CI (FEAT.425).


## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/release-windows-r5b
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Closed 2026-12-09

The user, 2026-12-09, looking at the release track on the status page: "It seems lots of release tickets are actually
done. Launcher, releases on windows, linux and mac etc. Clean up". Releases v0.0.1 (2026-12-05) and v0.1.0 (2026-12-06) on lachupe/indemma ship the Linux, Windows and macOS builds with their packs and one signed manifest.
