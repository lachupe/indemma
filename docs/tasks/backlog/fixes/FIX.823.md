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
Commit: none
Implemented: none
Validation: none
Next action: one medium slice: indemma-libs branch + Indemma binding branch (price ~1 day per the audit)
Blockers / unverified: none
