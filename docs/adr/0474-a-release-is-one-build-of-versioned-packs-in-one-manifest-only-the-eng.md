# 0474 — A release is one build of versioned packs in one manifest; only the engine is per platform
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-11-29 to 2026-12-06; the macOS form by its worker, on the user's task)
Tags: release, architecture, native, tooling   Tickets: FEAT.418, FEAT.425, FEAT.426

Note: Accepted (merges six accepted decisions; no new rule).

## Evidence
- 2026-11-29: Linux and Windows first, macOS later, no signing (relayed, not verbatim); "lets build using older ubuntu docker
  container or so". (0178, 0182)
- 2026-12-06: "But why each platform holds full files? Platform specifuc should be just binaries" (0284); "Send one agent to
  work on getting macos release to work" (0278)

## Decision
**Packs** (from 0177)
1. A pack owns files, and every shipped file is in exactly one pack. `tools/release/packs.json` lists the packs: `engine`
   (per platform), `code`, `playdata` (`data/items/items.json`, `data/mobs/mobs.json`, `data/world/exits.json`), `world`
   (the bake's output, its map, the overlays), one per store asset pack, `emaceart`. `code` takes what no other pack names;
   `never` lists what no release ships. `tools/release/packs.py check` holds the rules.
2. Non-code packs hold no scripts, and no script `preload()`s a file another pack owns. Only `code` carries `project.binary` and
   the uid and class caches.
3. A pack's version is `"<pack>-YYYY.MM.DD-n"`, opaque: only the manifest says which is current. Its integer `format` rises only
   when the code that reads it changes incompatibly. `code.accepts` lists the formats read and always names `world` and `playdata`.
4. `packs/manifest.json` lists every pack with version, format, file, size and sha256.
5. The packer stamps `"version"` into the three play files. On main they carry none and the client reads "dev". Overlays and
   update records carry `"base_version"`.
6. No smaller texture set for now; one could be added as one more pack.

**One build**
7. One `build.sh` run makes the release for every platform, from one checkout, without a bake: it packs the world the last bake package
   made. The project and the launcher are exported from the "Linux release" preset (a second export only bakes the Mobile shaders:
   ADR 0477); `packer.py` splits the export once and writes one manifest (kind `base`, platform "") with an `engine-<platform>`
   entry per platform. `compress.py` and `sign.py` run once. (from 0284, 0178)
8. An engine is Godot's release template, its launcher copy, the native libraries from the store, `override.cfg`, `CREDITS.md`
   and `LICENSE.txt`, flat in the one folder beside the packs. An unchanged engine keeps its version. (from 0284)
9. The build folder `<storage>/releases/<version>` is the next build's `--previous` and `publish_base.py`'s one `--dir`. (from 0284)
10. A release starts on the embedded core (`--link=embedded`), so a tester needs no separate MMapper. (from 0178)

**Native libraries**
11. Linux libraries are built by `tools/release/native.sh` in the image of `tools/release/linux/Dockerfile`: Ubuntu 22.04, gcc
    12, godot-cpp 10.0.0-stable, Qt 6 Core built static without GUI, widgets, ICU, glib, D-Bus, OpenGL or OpenSSL. libstdc++
    and libgcc are linked statically. A player needs glibc 2.35 or newer. Desktop services such as saved
    passwords belong to the game, not the core. (from 0182)
12. Windows DLLs are cross-compiled with MinGW-w64 in the image of `tools/release/windows/Dockerfile`, with static Qt 6 Core,
    libgcc, libstdc++ and winpthread. (from 0189)
13. No Qt or compiler runtime file ships. `native.sh` refuses a library that names a shared Qt or libstdc++, or a DLL that
    imports anything but Windows system DLLs. A new dependency is linked statically. (from 0182, 0189)
14. A checkout keeps the host's libraries (`native/bin`, `tools/build_native.sh`); only a release uses the container's. A Qt
    change is a `QT_VERSION` change and a new image tag. (from 0182)
15. No code signing: Windows' "unknown publisher" warning is accepted. (from 0178)

**macOS** (from 0278)
16. macOS ships the shared packs. There is no Metal bake for now: under Metal Godot compiles at first use; an
    Intel Mac on Vulkan (MoltenVK) can use the shared baked set.
17. `engine-macos.universal` is unbundled: `indemma` (the universal template), `launcher` (its copy), the universal dylibs
    from the ci-native store (signed ad hoc on the CI Mac), `override.cfg`, `CREDITS.md`, `LICENSE.txt`.
18. The install root is `~/Library/Application Support/indemma-game` (the game's user folder is
    `.../indemma`; the file system ignores case, so not `Indemma`). The launcher
    platform is `macos.universal`.
19. A player downloads `indemma-launcher-macos.zip` with `Indemma.app`, made and signed ad hoc by the workflow's
    `macos-launcher` job, stored on the `ci-native` draft as `launcher-macos-<key16>.zip` under a key of its sources, fetched
    by `build.sh` and attached as it is by `publish_base.py`. A macOS release therefore needs that workflow run.
20. The app is a starter: it copies its `launcher.cfg` into the install root and starts the launcher installed there, or
    installs the release first. The launcher never writes a signed bundle.
21. Ad hoc only, no notarization (the Apple account is the user's call): a tester opens it once through Privacy & Security,
    "Open Anyway".

## Why
An updater fetches one small pack without the rest and refuses one the code cannot read. One set of packs cannot come out
different between platforms. One file per library leaves nothing to find on the player's system.

## Consequences
- Who may get a release and how it is published: ADR 0475. The launcher: ADR 0468.
- The baked shaders in the code pack: ADR 0477.
- Open: real Macs must still show rendering, BC textures, window and keyboard. (from 0278)

## Replaces
- 0177: carried in 1-6. Dropped: one manifest per platform (0284: one manifest); retiring `make_release.sh` and `DataRoot`
  (done, 0183).
- 0178: carried in 7, 10, 15; its audience and licence lines go to ADR 0475. Dropped: Qt6Core.dll beside the
  executable (0189); "macOS waits until the user asks" (0278); `gdextension` line notes (done).
- 0182: carried in 11, 13, 14. Dropped: the library names `gag_index` and `mume_core` (now `mumecore_godot`; `gag_index` is gone).
- 0189: carried in 12, 13.
- 0278: carried in 16-21. Dropped: `--platform=macos` as a run of its own and merge.py's check (0284).
- 0284: carried in 7-9. Dropped: rearranging v0.1.0's folders, the deletion of merge.py (done).

## Sources
ADRs 0177, 0178, 0182, 0189, 0278, 0284; `tools/release/`; `.github/workflows/release.yml`; docs/manual/releasing.md.
