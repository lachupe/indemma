---
id: "FEAT.425"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-09"
---

# FEAT.425 — Release pipeline on GitHub CI: executable, native libraries and launcher for Linux, Windows and macOS; packs from the desktop
## Goal and scope

Part of FEAT.418. The user, 2026-11-30: a GitHub release pipeline for three platforms deploying the executables and
the launcher.

- CI builds what needs each system: the export template executable, the native libraries (tools/release/native.sh,
  `--platform=windows`; macOS FEAT.426) and the launcher (FEAT.424), for Linux, Windows and macOS.
- The code and data packs stay built on the desktop (they need the store and the bake, which CI does not have); they
  are the same for the three desktop platforms. The desktop uploads them with the manifest; CI attaches the
  per-platform files to the same release.
- macOS: one universal build on a Mac runner; unsigned for testers (right-click Open) until the user decides on an
  Apple developer account.

## Acceptance

- A tag runs CI and publishes the three platforms' executables, libraries and launcher beside the desktop's packs and
  manifest, in one release.

## Validation

A dry run on a branch tag; the release started on Linux, Windows (Wine and the user's machine) and a Mac.

## Decisions and evidence

- 2026-11-30, the user: yes (this record). Executables and launcher on GitHub Releases, packs on Cloudflare R2. All
  sources become public before the release; until then the private repository's CI publishes to a public
  releases-only repository. GitHub's own runners, Mac included, are free for public repositories; on a private one
  macOS minutes cost about ten times Linux's, so the macOS job waits for public sources (FEAT.426).
- Architectures: Linux and Windows x86_64 (Windows 11 on ARM runs it through its emulator); macOS one universal build
  (arm64 and x86_64). Native ARM builds for Linux and Windows only if players ask.
- 2026-11-30, the user: the asset packs are built by a self-hosted runner on arch ("Self-hosted runner is fine"),
  attached to the private store repository only (never a public repo: a fork's pull request would run code on arch).
  The engine, the code and playdata packs, the native libraries and the launcher build on GitHub-hosted runners from
  the public repositories.
- 2026-11-30, the user: releases go on the game repository itself ("I'd place releases in the indemma repo"), not a
  separate releases repository. Only `v*` tags make releases. A base release holds the launchers, one engine per
  system, every pack as .pck.zst, manifest.json and SHA256SUMS; patch releases go to the one R2 delta (ADR 0193).

- 2026-12-04, the user: "We probably need system specific shader packages then" (with PERF.39's shader-baker trial).
  Noted, not built (the Release build session): today no release step bakes shaders; `.gdshader` sources travel in the
  code pack and each machine compiles them, so the packs are the same on every platform. What assumes that: packs.json
  has no platform field, build.sh exports every pack per platform but packer.py gives them one name each, and
  merge.py refuses a non-engine pack whose version, size or sha256 differ between the platforms' builds. Baked shaders
  (Vulkan SPIR-V on Linux, D3D12/Vulkan on Windows, Metal on macOS) differ per platform, so turning the shader baker
  on in the export presets would make merge.py refuse the base. When built: a per-platform shader pack named like
  the engine (`shaders-<platform>`, merged like `engine-<platform>`, the launcher fetching its own platform's only),
  not the code pack.

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: the plan (this record)
Validation: none
Next action: after the launcher's first part, the Linux and Windows jobs
Blockers / unverified: none for Linux and Windows; macOS waits (FEAT.426)

### Slice 1 (2026-12-04, branch ci/release-pipeline): the Linux and Windows CI runs and the native store

- What runs: `.github/workflows/release.yml` on a `v*` tag and by hand (`gh workflow run release.yml --ref BRANCH
  [-f libs_ref=REF]`). Per platform: key (builder registry digest + indemma-libs commit + tracked native sources + flags,
  `tools/release/native_store.py key`), fetch from the store or pull the builder and build (`native.sh --no-fetch`; Windows
  with wine's load check), the checks (x86_64 ELF/PE, entry symbols, COFF stamp 0, no Qt/libstdc++/MinGW runtime), a
  30-day artifact; the `store` job adds missing tarballs to the draft `ci-native`; on a tag, `draft` attaches the libraries.
- Where results live: the draft release `ci-native` of lachupe/indemma (assets `native-<platform>-<key16>.tar.gz` and
  `.sha256`, newest 20 per platform), and each run's artifact. A draft, not a prerelease and not the registry: every
  reader already has access (GITHUB_TOKEN contents: write; gh on the test machine), no tag, never seen by players or the
  launcher; actions/cache is branch-scoped and unreadable outside Actions, and the build is minutes (Qt is in the image).
- `tools/release/native.sh` (so build.sh) fetches the stored libraries for its key, sums and key checked, else builds;
  on the test machine a fetch takes about 3 s per platform.
- Runs: 47381993256 (build + store, 6 min 23 s: linux 3 min 35 s, windows 5 min 57 s incl. wine); 47383246769 (the same
  key, store hit, no pull and no build: 37 s); tag path with the throwaway v0.0.0-ci.1, run 47383431151 (58 s, store
  hit, draft created with the six libraries and SHA256SUMS.native; the draft and the tag deleted afterwards).
- Same bytes: CI's six libraries and loadcheck.exe equal the test machine's native.sh builds at indemma-libs c1952498ac78
  (linux cbf841d1/8292d9c7/74a6f4ae, windows aff7ebb1/3f3b985b/d298a34b).
- Fixed on the way: the builder packages were private and not granted to the repository (every CI pull "denied"): one
  package `ghcr.io/lachupe/indemma-builder:<platform>-qt6.12.0`, connected to the repository, Actions read access
  granted by the user; push_builders.sh pushes there, native.sh pulls it before compiling Qt. Qt's rcc wrote resource
  files' mtimes into libmumecore_godot (Linux and Windows bytes changed with each checkout; QT_RCC_SOURCE_DATE_OVERRIDE=1).
  The runner's wine (symlinked wine64 could not find its loader), objdump (no PE export table: exports now read in
  Python), Python 3.12's argparse (positional after an option), the store job needing indemma-libs.
- The startup failure of run 47237192025 (2026-12-04 00:33) was not the workflow file: a `create` event the workflow does
  not listen to, filed by GitHub under a placeholder "BuildFailed" workflow; the same file runs by hand.
- Open: indemma-libs is not pinned (CI builds `main` or `libs_ref`); four unused packages (indemma-linux-builder,
  indemma-windows-builder, indemma/linux-builder, indemma/windows-builder) for the user to delete. Next: macOS (FEAT.426).

### Slice 2 (2026-12-05, v0.0.1 through the documented path)

- promote.py 976cdc6f7 v0.0.1 with the map tier's 15 reds named (recorded by quick_gate --record-main, 142 of 157,
  119 min with shared slots); the tag run (47455431030, 7 min) built nothing new (store hit) and made the draft; the
  desktop's publish_base.py filled it; the user's go through the Coordinator; published as latest.
- Fixed: promote.py --apply refused on the integrator (ROLE never exported by machine.sh); a branch release/test-1204
  kept refs/heads/release from being made (now named before pushing; a failed push drops its tag); publish_base.py
  could not attach to the workflow's draft (gh release create on an existing release); the workflow's draft job put
  loose .so/.dll/.dylib on the release page (the user: "Why are there .so files in release area?"): removed, with a
  test that the workflow writes no release.

### Slice 2026-12-06 (branch ci/macos-release)
The launcher on macOS (process checks without /proc, macos.universal platform, the app as a starter) passes install,
second start and a one-pack update on the CI Mac (run 47669328362, release_check.sh), arm64 and x86_64.

## Closed 2026-12-09

The user, 2026-12-09, looking at the release track on the status page: "It seems lots of release tickets are actually
done. Launcher, releases on windows, linux and mac etc. Clean up". A tag runs .github/workflows/release.yml and publishes the three platforms; v0.0.1 and v0.1.0 went through it (slice 2 and the 2026-12-06 slice below).
