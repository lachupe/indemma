---
id: "FEAT.466"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The branch's own tests and proof named in this record pass on current main"}
topic_plan: "self"
fast_check: "the tests named in this record"
deep_check: "one bake or live check named in this record"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.466 — Link quality from GMCP Core.Ping (through MMapper) and a native ICMP probe for loss; the system ping removed
## Goal and scope

Follows FEAT.465 (the link mark "Connected 28ms and 3%"). The user, 2026-12-02/03 (exact words):
> Please, study mume documentation, there is internal link or ping command or gmcp message
> Are there no available statically linkable ping libraries? C++?
> Ok, do it this way then

MUME's help (keep/mume-help gmcp_core): the client sends `Core.Ping` (optional body: its average ping, e.g.
`Core.Ping 120`), the server answers `Core.Ping` (no body). MUME's `link` command (help: link, ping, lag, netlag) shows
its round-trip estimate and the connection's TCP options as game text.

- **Ping and jitter: GMCP Core.Ping**, sent by MMapper (our fork) on the frontend's request, timed by MMapper, answered
  to the frontend as a package. Contract (both sides build to it):
  - frontend -> MMapper: `MMapper.Input.Ping` `{}`; MMapper sends `Core.Ping <avg>` to MUME (avg: its running average,
    omitted before the first) unless one is already out;
  - MMapper -> frontend: `MMapper.Link.Ping` `{"rttMs": <number>}` on MUME's answer, or `{"lost": true}` after 8 s;
  - MUME's Core.Ping answer is never forwarded to the player's own client (it did not ask).
- **Packet loss: a native ICMP probe** in the GDExtension (native/mumecore_godot): Windows IcmpSendEcho2 (iphlpapi),
  Linux and macOS an ICMP datagram socket (unprivileged "ping sockets"; Linux needs net.ipv4.ping_group_range to
  include the user, the default on systemd distributions); on its own thread, never blocking the game; probe results
  read each frame. Where ICMP is not allowed: loss "n/a" (the mark: "Connected 28ms", the tooltip says why).
- **Removed:** FEAT.465's system ping (OS.execute_with_pipe of ping, the output parser, INDEMMA_NO_PING): one way only.
- The mark's text stays "Connected 28ms and 3%" (the user: "i'd add packetloss always to the text"); the tooltip
  gives MUME's Core.Ping ms ± jitter, ICMP rtt, loss, host and TLS.

Fact and owner: link.quality (FEAT.465's row): owner LinkQuality, now fed by the MMapper.Link.Ping package and the
native probe.

## Acceptance

- With MUME connected (embedded or an external MMapper of our fork), ping comes from Core.Ping; loss from ICMP or n/a.
- No external program runs; nothing blocks a frame.
- The player's own client never sees a Core.Ping it did not send.

## Validation

Tests in MMapper: a test that a frontend Ping sends Core.Ping and the answer becomes MMapper.Link.Ping, and is not forwarded to
the user side. Indemma: link_quality_smoke with fed packages and a fake probe; the native probe against 127.0.0.1 in a
native test (Linux), and under Wine for the Windows path.

## Decisions and evidence

- 2026-12-03: Core.Ping for the number shown (it is MUME's own answer over the game connection); ICMP only for loss,
  since TCP hides loss as delay.
- 2026-12-03 (the coordinator's review): where the ICMP socket is refused (EACCES/EPERM: ping_group_range not covering the
  user; macOS rules) the probe falls back quietly: state "not_allowed", loss n/a, never an error; tested in
  link_quality_smoke (fake probe) and natively in icmp_probe_smoke through `IcmpProbe.refuse_for_test()`, which takes the
  same C++ path as a refused socket.
- 2026-12-03 (worker): the probe echoes once a second and keeps 60 (a minute; 12 echoes would give loss in 8 % steps);
  it is made only for a real link (not OfflineLink), which replaces INDEMMA_NO_PING: tests and tools send no echo.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch feat/link-probe-466 (Indemma slice); MMapper slice lachupe/MMapper feat/core-ping, indemma-libs feat/core-ping
MMapper half: branch feat/core-ping in lachupe/MMapper, tip 506397 (full SHA on that branch; the field is left out here so landing this record does not push MMapper, put it back with the landing of the MMapper side)
Implemented: IcmpProbe (native/mumecore_godot, Linux/macOS datagram socket, Windows IcmpSendEcho2); LinkQuality on
MMapper.Link.Ping (subscribes MMapper.Link 1, sends MMapper.Input.Ping every 5 s) and the probe's loss; the probe's round
trip until MMapper answers; system ping, its parser and INDEMMA_NO_PING removed; spec section; facts row.
Validation: link_quality_smoke and icmp_probe_smoke (127.0.0.1, forced refusal, unresolved) pass on the test machine;
the Windows DLL builds with tools/release/native.sh --platform=windows (imports IPHLPAPI, WS2_32) and loads under wine.
Next action: land; then the embedded core built from indemma-libs with feat/core-ping answers Core.Ping; drop the three
proposed.json lines when MMapper's vocabulary has them.
Blockers / unverified: the Windows echo path is compiled, not run (no Windows or Wine ping run); macOS not built.

## Branch review 2026-12-16

Branch origin/feat/link-probe-466 (reviewed 2026-12-16): whole slice: native ICMP probe (icmp_echo/icmp_probe.cpp), LinkQuality on MMapper.Link.Ping, system ping removed, spec, facts, smokes (this record came with the branch). Main still has the system-ping path (src/runtime/session/link_quality.gd start_ping, INDEMMA_NO_PING) and no icmp files. Left: rebase (conflicts small, in protocol.gd, link_quality_smoke.gd, test_support.gd and link_quality.gd, which changed on main), gate, land together with the MMapper/libs core-ping bump (lachupe/MMapper feat/core-ping); the Windows echo path is unrun. Worth landing.

## Note 2026-12-25

The link probe's answer (rttMs, lost) must be read through one typed reader at its edge and be added to tests/net_fuzz_smoke.gd: the open half of FIX.840.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
