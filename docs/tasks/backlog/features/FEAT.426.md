---
id: "FEAT.426"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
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
