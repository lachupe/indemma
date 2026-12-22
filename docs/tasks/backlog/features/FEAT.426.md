---
id: "FEAT.426"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-09"
---

# FEAT.426 — Static Qt Core for macOS (one universal build on a Mac CI runner), and the Linux and Windows builder images in the GitHub container registry
## Goal and scope

Part of FEAT.418 and FEAT.425: static Qt 6 Core for all three platforms, built once per Qt version.

- Linux: the Ubuntu 22.04 image (tools/release/linux/Dockerfile, ADR 0182). Windows: the MinGW cross image
  (tools/release/windows/). Both pushed to the GitHub container registry, so CI pulls them instead of compiling Qt.
- macOS: Qt Core built from source on a Mac runner, arm64 and x86_64 in one build (CMAKE_OSX_ARCHITECTURES), kept in
  the CI cache under the Qt version and its configure options.
- Not taken: Qt's prebuilt downloads (shared only), vcpkg (a second build system, MSVC on Windows for no gain),
  cross-compiling for macOS from Linux (Apple's SDK outside a Mac).

- macOS waits (the user, 2026-11-30: nobody can test on a Mac yet). When it comes: one universal build on GitHub's
  Apple Silicon runner (its Intel images are being retired), the x86_64 half checked under Rosetta 2; Godot renders
  through its Metal driver on Apple Silicon and MoltenVK on Intel; the libraries ad-hoc signed, the app unsigned for
  testers (an Apple developer account is the user's call).

## Acceptance

- libmume_core for each platform links Qt Core statically and needs only system libraries; a release build reuses
  the cached Qt and takes minutes.

## Validation

native.sh's own checks (NEEDED, GLIBC); otool -L on macOS; the Windows load check.

## Decisions and evidence

- 2026-11-30, the user asked how best to build static Qt for three platforms; this is the recommendation sent. ADR
  0182 holds Linux; its macOS and registry lines with this landing.
- 2026-12-02: lachupe/indemma is public, so Mac runners are free. The user, asked whether to build macOS now, untested,
  queued behind the first Linux/Windows release: "Yes, i am worried about the c++ libs and static qt though".
  So the macOS work starts with a probe, not the release job: a workflow_dispatch job on macos-14 that (1) builds
  static Qt Core universal (arm64;x86_64) and caches it, (2) builds libmume_core and the GDExtension against it,
  (3) checks otool -L (system frameworks only), lipo -archs (both halves), exported symbols (no Qt symbols leak:
  -fvisibility=hidden, an exported-symbols list), (4) loads the GDExtension in a headless Godot on the runner and runs
  the core smokes (arm64 natively, x86_64 under Rosetta). Every failure is written down as found.
  (5) The user, 2026-12-02: "I'll get someone with mac hardware, no worries. Just thought a quick test if the launcher
  starts and applocation starts wouldn't hurt". So the probe also exports the app bundle and on the runner: starts the
  launcher headless against a local test server (install and switch, as the Wine runs did), then starts the game
  headless for a few seconds (--quit-after); best effort, a windowed start with a screencapture picture (the runner may
  have no Metal: a failure there is noted, not a blocker). Real-screen testing: a person with a Mac (the user finds one). The probe's price
  and result go to the user before the release job is built.
  Known risks to look at first: Apple clang vs GCC-isms; libc++ availability against the deployment target
  (std::format, std::filesystem); Qt Core's static frameworks (CoreFoundation, Foundation, IOKit, Security); Qt
  symbols clashing with Godot's own; ad-hoc signing of the arm64 dylib.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: the plan (this record)
Validation: none
Next action: Linux and Windows builder images are in the registry (2026-12-02). macOS: the probe above, after the first
Linux/Windows release (R2, FIX.760, the first tag)
Blockers / unverified: none

### Slice 1 (2026-12-04, branch ci/macos-native): the macOS native libraries on CI, the builder cached and stored

- Runner: `macos-15` (Apple Silicon, 3 cores). macos-14, the one asked for, is retired from GitHub's images; Xcode 16.4
  pinned (`native_store.py` XCODE, with QT 6.12.0 and MACOS_MIN 13.3, mumecore's own deployment target).
- The builder (`tools/release/macos/builder.sh`): qtbase 6.12.0 static, ONE universal build (arm64;x86_64), Core
  only (no GUI, network, SQL, XML, test, concurrent; the Linux image's other options), prefix /opt/qt, plus godot-cpp
  10.0.0-stable, glm 0.9.9.8, immer 0.8.1. Key `qt-key`: Qt version, Xcode pin, deployment target, builder.sh's bytes.
  Kept in actions/cache (`qt-macos-<key>`, 59 MB; branch-scoped) and on the draft `ci-native` as
  `qt-macos-<key16>.tar.gz` (61 MB, newest 3) for tag runs and other branches. Order: cache, store, build.
- The libraries: `native.sh --platform=macos` (one owner of the build) makes `libband_body.dylib`, `libgag_index.dylib`,
  `libmumecore_godot.dylib` (905 KB, 455 KB, 9.9 MB), universal, stripped, ad-hoc signed; stored as
  `native-macos-<key16>.tar.gz` (key: the builder key in the image digest's place, libs commit, sources, flags). On the
  test machine (Linux) `native.sh --platform=macos` fetches and checks them in 3 s.
- Checks: `native_store.py check --platform=macos` reads Mach-O in Python (runs anywhere): both arm64 and x86_64, only
  /usr/lib and /System/Library loaded (libc++, libSystem, libz, libobjc; Qt Core's CoreFoundation, Foundation, IOKit,
  DiskArbitration, AppKit, ApplicationServices, CoreServices, Security, UniformTypeIdentifiers), no rpath, the entry
  symbol alone exported (Apple's ld has no --exclude-libs: `-exported_symbol` in each CMakeLists), signed, no build
  folder in the bytes. On the runner also `lipo -archs`, `otool -L`, `nm -gU` per half, `codesign --verify --strict`.
- Loads: the official Godot 4.7.2 macOS editor, headless, a throwaway project with the game's .gdextension files
  (`macos =` lines added): NativeBands, NativeGagIndex, MumeCoreGodot and TtLanguage exist and are made, natively
  (arm64) and under Rosetta 2 (`arch -x86_64`), `tools/release/macos/loadcheck.sh`.
- Runs: 47387915735 (cold libraries, builder from the store 7 s, libraries 5 min 18 s, load check 60 s; job 7 min);
  the first, 47385766277, built Qt Core cold in 6 min 29 s (builder.sh incl. godot-cpp/glm/immer) and stored it, then
  failed the build-folder check on Qt's own temp-folder string; 47390667529 (store hit: macOS job 1 min 15 s, of it the
  load check 44 s; linux 19 s, windows 35 s); 47390686061 (`-f rebuild=true`: builder from actions/cache 3 s,
  libraries 4 min 30 s, the same bytes as the stored build for all three, on another runner).
  SHA-256: band_body 5fd61219, gag_index 36f53d33, mumecore_godot 08fdf3d0 (indemma-libs c1952498ac78).
- Fixed on the way: the build-folder pattern held the temp folder (Qt Core keeps it as a string); actions/cache refused the builder's
  path ("..": only a warning, so nothing was ever cached); a store fetch died when SCRATCH was not made yet (every run
  built again). Each in its commit.
- Left for a macOS release: the Godot export for macOS (a preset, the 4.7.2 macOS template, the dylibs into
  Contents/Frameworks; can run on this runner), the launcher for macOS (FEAT.424), build.sh/merge for a third platform,
  a test on a real Mac (rendering: Metal/MoltenVK), pinning qtbase's sha256 in builder.sh (printed by each cold build:
  a951bd16...). Signing: the app ad-hoc only; testers must allow it in System Settings > Privacy & Security ("Open
  Anyway"; macOS 15 dropped right-click Open). Notarization needs an Apple Developer Program membership, which is paid
  (99 USD a year): the user's call, nothing here needs it.

### Slice 2026-12-06 (branch ci/macos-release)
Built: the macOS release (ADR 0278): universal dylibs on the CI Mac, the launcher app (ad-hoc signed) stored by key,
build.sh --platform=macos (the same packs as Linux; engine-macos.universal unbundled), the install root
~/Library/Application Support/indemma-game, the app handing over to the installed launcher, NativeLoader allowing macOS.
Proven: run 47669328362 (GitHub macos-15): release_check.sh installs, starts again without fetching, updates fetching only
the changed pack, and the installed game reads its map (30035 rooms) on arm64 (23 s) and x86_64 under Rosetta 2 (63 s);
the test app likewise. The runner's store is the CC0 part only, so the start after the map stops on edits naming paid
packs' models (house_census, meshy-houses); appcheck reports that and passes on the map stage.
Not proven (needs a real Mac): drawing on Metal, windows, keys, "Open Anyway", first-start shader time; the full
content: next, a check that installs the real published release (full packs) with the launcher on the CI Mac, once a
release carries engine-macos.universal (the user, 2026-12-06: the Mac should download the full packs from the real
manifest). ProcessMemory reads /proc only: "Start-up memory: ?" on macOS and Windows.

## Closed 2026-12-09

The user, 2026-12-09, looking at the release track on the status page: "It seems lots of release tickets are actually
done. Launcher, releases on windows, linux and mac etc. Clean up". The macOS native libraries are built on CI and ship in v0.1.0 (the .dylib files of the release; slices below).
