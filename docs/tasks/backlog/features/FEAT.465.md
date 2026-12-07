---
id: "FEAT.465"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "ae4a59978ed1 2026-12-03"
stage: "shots"
branch: "feat/link-quality-465"
stage_note: "landed 2026-12-03; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.465 — Link mark: with the built-in MMapper show MUME's link quality (ping, loss, jitter) instead of MMapper's states
## Goal and scope

The user, 2026-12-02 (exact words), on the link mark beside capture at the top (src/runtime/hud/link_status.gd):
> In case of internal mmapper, may be we should add link to mume quality instead.
> I mean on top, next to capture
> ping, packetloss std dev - what is usually printed as link qwuiality
> i'd add packetloss always to the text. Connected 28ms and 3%

- With the built-in MMapper (embedded link) the mark speaks of MUME, not MMapper: "● MUME connecting", "● MUME
  disconnected", and once connected "● Connected 28ms and 3%" (ping average and packet loss, always both), coloured by
  delay and loss. The tooltip: "ping 28 ms ±3 (min 25, max 32) · loss 3% · mume.org (TLS)" over the last minute.
- With an external MMapper the mark keeps MMapper's states; the same quality line goes in its tooltip.
- Measured with the system's own ping (Linux `ping`, Windows `ping -n`) to MUME's server every few seconds while
  connected, never otherwise; nothing extra goes to MUME's game port. Checked 2026-12-02 from the test machine:
  mume.org answers ICMP (4 sent, 4 received, rtt 24.8/27.6/32.5 ms, mdev 2.9 ms).
- Where ping is blocked or missing, the mark says so ("ping blocked"), never 100% loss.

Fact and owner: "the link's quality": one owner (a small LinkQuality reader fed by the ping runs); LinkStatus only shows
it.

## Acceptance

- Embedded: the four states and "Connected <ms>ms and <loss>%" with its tooltip; external: MMapper's states, quality
  in the tooltip.
- No ping runs while not connected; a blocked ping is said as blocked.

## Validation

A smoke feeding canned ping outputs (Linux and Windows formats, a lost reply, blocked) to the reader and the mark.

## Decisions and evidence

- Packet loss always in the text (the user).
- Optional later: MUME's own answer time (a sent command to its prompt) beside ping in the tooltip.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: branch feat/link-quality-465
Implemented: LinkQuality (src/runtime/session/link_quality.gd, the fact link.quality): the system ping every 5 s while
the link to MUME is connected (OS.execute_with_pipe, not blocking), 12 samples, avg/std dev/min/max/loss, blocked when
every sample says ping cannot reach the host. LinkStatus.use(transport) aims it; with the built-in core the mark reads
"MUME connecting", "MUME disconnected", "Connected 28ms and 3%", "Connected · ping blocked"; the tooltip has the quality
line with either side. Tests never ping (test_support sets INDEMMA_NO_PING).
Validation: tests/link_quality_smoke.gd (fast); the pipe tried by hand against localhost and an unknown host.
Next action: land; a look at the mark in a live session with the built-in core
Blockers / unverified: not seen live against MUME; Windows and macOS ping run only from their documented formats
Commit: none
Implemented: none
Validation: none
Next action: build after FEAT.463 (a client slice)
Blockers / unverified: none

## Retake 2026-12-03

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No pictures: a UI feature with no room; nothing shows the link mark beside capture on the top bar.
Missing view: no room: live UI capture of the top bar with the built-in MMapper connected to MUME, the link mark reading 'Connected NNms and N%' and its tooltip open; also the 'MUME connecting' state

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: the link mark beside capture ('Connected NNms and N%', 'MUME connecting', 'ping blocked') and its tooltip are not shown
Missing view: not a room picture: live UI capture of the top bar with the built-in MMapper connected to MUME, the mark reading 'Connected NNms and N%' with its tooltip open; also 'MUME connecting' / 'MUME disconnected'
