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

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: the plan (this record)
Validation: none
Next action: push the Linux and Windows builder images to the registry with FEAT.425; macOS when someone can test
Blockers / unverified: none
