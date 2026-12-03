---
id: "FIX.823"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.823 — ADR 0223 slice 1: native crash guards: a catch-all on every MumeCoreGodot method, MCCP's throw and the TTABLE-IS abort made safe in the libs
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

The only crashes the audit found (path B, G; confirmed by the coordinator in code):
- indemma-libs mumecore/src/proxy/AbstractTelnet.cpp:776 calls abort() on an unasked IAC SB CHARSET TTABLE-IS;
- :1062 throws std::runtime_error on a corrupt MCCP2 stream;
- native/mumecore_godot/src/mumecore_godot_node.cpp catches nothing, so either ends the game; with an external MMapper
  the same libs code ends MMapper.
Fix: the MCCP throw turns compression off for the connection (MUME resends plain) and says so once; TTABLE-IS and every
other wire-reachable abort/assert is ignored with one counted log line; std::regex on network text replaced by a plain
test (B3, stack overflow on a long line). In the binding a catch-all guard in every MumeCoreGodot method (and IcmpProbe's,
done on feat/link-probe-466): an exception closes the link with a reason, never the game. Same libs fix reaches MMapper by
its submodule.

## Acceptance

- A fed TTABLE-IS and a corrupt MCCP stream close nothing but compression/the option; the game and MMapper keep running.
- No MumeCoreGodot method lets an exception out.

## Validation

indemma-libs ctest with the two inputs; the embedded-core smokes; MMapper ctest.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: indemma-libs fix/net-crash-823 c1952498ac78; this branch fix/native-guards-823
MMapper: https://github.com/lachupe/MMapper.git fix/net-crash-823 e8e9d879a7c2ecd76386b008773277c9886057db
Implemented: libs: TTABLE-IS ignored, corrupt MCCP2 ends compression (IAC DONT COMPRESS2, refused for the connection),
empty/short subnegotiations, a 4 MiB subnegotiation cap, proxy go-ahead asserts and an empty s.back(), sanitizer
control characters, the ZBLAM std::regex -> a prefix/suffix test; all counted (global/IgnoredInput.h). Binding: one
guarded() around every MumeCoreGodot method and TtLanguage's statics; a fault closes the link with its reason
(CoreTransport.pump, take_fault). Site list: <storage>/fix823/NOTES.md.
Validation: indemma-libs ctest 31/31 (Debug, asserts and sanitizers on; TestNetRobust 58 checks, aborts on the old
AbstractTelnet); tests/core_guard_smoke.gd 16 checks.
Next action: land the libs branch first, then this one (built with INDEMMA_LIBS_DIR at the libs branch); MMapper needs
the same patch on its own copies of AbstractTelnet/proxy/sanitizer/Action (<storage>/fix823/mmapper-fix823.patch) and
the submodule bump.
Blockers / unverified: MMapper ctest not run (MMapper not patched here).
