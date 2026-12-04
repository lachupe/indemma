---
id: "FIX.823"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1b2807aedcd8 2026-12-04"
stage: "shots"
branch: "fix/native-guards-823"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.823 on a main checkout with a Godot slot"
prove_by: "core_guard_smoke,link_transports_smoke,mumecore_godot_smoke,position_sync_smoke,protocol_decoder_smoke,test_native_guards.py"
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

## Answer 2026-12-04 (MMapper's copy)

The user, on MMapper's half: "Please, remove warnings, this suffix thing and zlib exception should return." So MMapper
(fork and the upstream pull request) carries only the three crash fixes (telnet: TTABLE-IS ignored, a corrupt MCCP2
stream stops compression, subnegotiation length checks and a 4 MiB cap; proxy: empty go-ahead text; sanitizer:
control characters to '?'), with no log lines, no IgnoredInput counting, no ZBLAM matcher, and zlib's reset() throwing
as before. Upstream branch: lachupe/MMapper upstream/net-crash-guards-2 (the pull request is the user's to open).

## Answer 2026-12-04 (the sanitizer's asserts)

The user: "Why are we removing this assertions? assert(!needsSanitizer_wordwrapped(str, width));". They are the
sanitizer's self-checks on its own output; with control characters turned into '?' they hold for any server text, so
they stay (MMapper fix/sanitizer-asserts-823; upstream branch upstream/net-crash-guards-4).

## Review of the upstream pull request (2026-12-04)

The user: "Send one agent to address comments in https://github.com/MUME/MMapper/pull/575". Three review findings were
real and are fixed in MMapper (fork: fix/pr575-review; the PR branch upstream/net-crash-guards-3): escaped IAC bytes
bypassed the 4 MiB subnegotiation cap; a nested IAC SB left the overflow flag set and skipped the next valid
subnegotiation; abandoning compression kept a half-read telnet command. One reset of the telnet reader now owns all
three; telnetRobustTest proves the cap and each case. The rest were answered on the PR (control bytes do become '?',
tabs are whitespace, no warning by the user's choice).

## Handoff / resume

Updated: 2026-12-03 CET
MMapper: https://github.com/lachupe/MMapper.git fix/pr575-review 6a7d09010d4d9a4e3b75225f61ab043cd8c7b937
Commit: indemma-libs main c1952498ac78 (the libs fix, already on libs main; the sibling libs checkout the native build
reads is there); this branch fix/native-guards-823 (merged with main 2026-12-03 evening).
Implemented: libs: TTABLE-IS ignored, corrupt MCCP2 ends compression (IAC DONT COMPRESS2, refused for the connection),
empty/short subnegotiations, a 4 MiB subnegotiation cap, proxy go-ahead asserts and an empty s.back(), sanitizer
control characters, the ZBLAM std::regex -> a prefix/suffix test; all counted (global/IgnoredInput.h). Binding: one
guard helper, native/mumecore_godot/src/guard.h guarded_call() (the binding's only catch), reached through guarded() by
every bound MumeCoreGodot method and TtLanguage's statics (version() exempt: a literal); a fault closes the link with
its reason (CoreTransport.pump, take_fault). tests/test_native_guards.py forbids a bound method not starting with
guarded() and a catch outside guard.h. Site list: <storage>/fix823/NOTES.md.
Validation: indemma-libs ctest 31/31 (Debug, asserts and sanitizers on; TestNetRobust 58 checks, aborts on the old
AbstractTelnet); core_guard_smoke, mumecore_godot_smoke, link_transports_smoke, position_sync_smoke,
protocol_decoder_smoke; quick_gate on the final HEAD.
Next action: land this branch (the libs half is on libs main already). MMapper is apart, not a land.sh line here:
lachupe/MMapper branch fix/net-crash-823-on-mume3d carries the same patch on MMapper's own copies of
AbstractTelnet/proxy/sanitizer/Action plus the libs submodule bump, rebased onto mume3d (no FEAT.466); its ctest
passed 23/23. It lands on its own, after this branch.
Blockers / unverified: none for this branch; the MMapper half lands separately.
