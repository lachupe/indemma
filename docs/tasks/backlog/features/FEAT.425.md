---
id: "FEAT.425"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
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

## Handoff / resume

Updated: 2026-11-30 CET
Commit: none
Implemented: the plan (this record)
Validation: none
Next action: after the launcher's first part, the Linux and Windows jobs
Blockers / unverified: none for Linux and Windows; macOS waits (FEAT.426)
