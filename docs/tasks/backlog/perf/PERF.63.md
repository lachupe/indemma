---
id: "PERF.63"
kind: "perf"
status: "done"
priority: "P0"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "0aa777e74a0a 2026-12-09"
closed: "2026-12-16"
---

# PERF.63 — Link quality ping stutters the game every 5 s (250-390 ms frames from session.link_quality)
## Goal and scope

The user, 2026-12-09: "Add highest prio ticket about stutters due to link command."

Release 0.1.0 (code-2026.12.06-1, Mobile renderer, the edit machine: Intel ARL integrated GPU, 30 GB RAM), session 2026-12-09 00:30-00:39:
while connected to MUME the game hitches about every 4-5 s, and the long-frame log names `session.link_quality` as the
work each time. 48 long frames logged in that session, link_quality 256-389 ms (median 316 ms); the stall grew over the
session (256 ms at frame 5540, 350-389 ms from frame 9000 on), while the game's memory grew (start-up memory 8.2 GB).
The game stutters even when nothing else happens.

Owner: src/runtime/session/link_quality.gd (LinkQuality, FEAT.465). Every INTERVAL (5 s) start_ping() calls
`OS.execute_with_pipe("ping", ["-c", "1", "-W", "2", host], false)` on the main thread, then _poll()/_drain() read the
pipes each frame (`FileAccess.get_buffer(4096)`).

Fact and owner: link.quality -> src/runtime/session/link_quality.gd:LinkQuality (settled).

## Acceptance

- With the link connected, no frame is held by the link-quality measurement: `session.link_quality` never appears in a
  long-frame line, on a big-memory session (full map, several GB) on Linux, and on Windows.
- The link mark keeps FEAT.465's reading (ping average, loss, jitter, min, max; "ping blocked" where blocked).
- Root cause removed, not hidden: no longer interval, no skipping pings under load, no budget clamp.

## Validation

- A measurement on arch: the game connected (or a stand-in that keeps LinkQuality live) with the full map loaded,
  5 minutes, no `session.link_quality` long frame; the frames log before and after.
- tests/link_quality_smoke.gd stays green.

## Decisions and evidence

- Evidence: the rotated log of that session in the edit machine's Indemma user folder, `logs/godot2026-12-09T01.02.22.log`
  (grep `session.link_quality`), and its frames.jsonl.
- Likely cause, to be proved first: Godot's `OS.execute_with_pipe` on Linux forks the game process; fork copies the
  page tables of the whole process, so its cost grows with the game's memory (several GB here), which matches the stall
  growing over the session. Second suspect: `get_buffer()` on the pipes blocking until data or EOF. Measure which (time
  the execute call alone versus the drain) before changing anything.
- Whatever the cause, the fix must keep any process start and blocking read off the main thread, and never fork the
  big game process per sample. Options to weigh: one long-lived ping started once (e.g. `ping -i 5`, read line by line
  off the main thread), a worker thread, or measuring the round trip on the existing MUME connection. Not decided.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none yet
Implemented: nothing
Validation: none
Next action: measure which call holds the frame, then fix at the source.
Blockers / unverified: the fork cause is a hypothesis from the growth with memory.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
