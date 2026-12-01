# 0178 — Releases are built for Linux and Windows first, on arch, unsigned, for friends and testers; macOS later
Status: accepted; the line "Qt6Core.dll and the compiler runtime ship beside the executable" superseded by 0189
Date: 2026-11-29   Decided by: the user via the coordinator
Tags: release, native, tooling   Tickets: FEAT.418

## The user's words
Relayed by the coordinator on 2026-11-29, not verbatim: friends and testers first, by a private link; the licence
check and the GPL source offer come before any public release. Skip macOS for now: Linux and Windows first. The
first-start warnings are fine: no signing.

## Context
Godot 4.7.2's export templates for all three platforms are installed on arch. Only Linux x86_64 native libraries
exist (`band_body`, `gag_index`, and `mume_core`, which links Qt6 Core). A macOS library needs Apple's SDK, which arch
and the laptop do not have.

## Decision
- R4 builds Linux and R5 builds Windows, both on arch, from one checkout, without a bake (the release packs the world
  the last package baked).
- Windows native libraries are cross-compiled on arch with MinGW, godot-cpp and Qt6 Core for MinGW. Qt6Core.dll and
  the compiler runtime ship beside the executable in the engine pack.
- No code signing: Windows shows "unknown publisher" and that is accepted.
- The build goes to friends and testers by a private link. A public release first needs the licence check of every
  shipped pack (paid packs such as emaceart and Kevin Iglesias, Meshy and Tripo models) and the GPL source offer
  (ADR 0170: the game links MMapper).
- macOS (R6: a universal library against Qt Core's framework, an `.app` with ad-hoc signing) waits until the user asks.

## Why
Not recorded beyond the answers above.

## Consequences
- `native/*.gdextension` gains its `windows.x86_64` lines with R5, and the macOS lines stay commented out.
- The release starts on the embedded core (`--link=embedded`, ADR 0172), so testers need no separate MMapper.

## Sources
FEAT.418; docs/current/plan-release-build-2026-11.md; native/mume_core.gdextension; the coordinator's notes, 2026-11-29.
