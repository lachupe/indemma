---
id: "FIX.311"
kind: "fix"
status: "done"
priority: "P1"
area: "performance/link"
legacy_id: "FIX.311"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.311 — PERF L1: the link's largest frame is a named constant set on the socket (no 1009 drop over 64 KiB)

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: laptop: cheap, specified, no dependency. (planner, mume3d-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Type: task. Depends on: none. From FEAT.136, item L1 of `mume3d-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md` (the review's PERF.19, mume3d side).

`MumeLink`'s `WebSocketPeer` (`src/runtime/session/mume_link.gd`) keeps Godot's default 65535-byte inbound buffer, so a frame
from MMapper over 64 KiB closes the link with code 1009 (a hard failure). Name the largest frame and queue as
`Protocol.MAX_FRAME_BYTES` (8 MiB) and `Protocol.MAX_QUEUED_FRAMES` in `src/runtime/session/protocol.gd` and set them on the
socket before any connect. About 2 hours. The size of Room.Known.List is unmeasured (spec L.0).

## Acceptance

- The socket's inbound buffer and queue come from the two `Protocol` constants, set before `connect_to_url`.
- A test that a frame over 64 KiB is received whole (spec "How to measure").

## Validation

The link smoke with the large-frame case; `tools/quick_gate.sh`.

## Decisions and evidence

Spec: `mume3d-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md` §L1. The MMapper side of PERF.19 is not in this ticket.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: branch perf/m2-l1 (not landed)
Implemented: `Protocol.MAX_FRAME_BYTES` (8 MiB) and `MAX_QUEUED_FRAMES` (4096), set in `MumeLink._init()` before any connect; `tests/link_frame_size_smoke.gd` (fast tier; local WebSocket server; 70,000-byte frame, one of MAX_FRAME_BYTES - 1024, 40 x 10 KB); `protocol_smoke` skips the two numeric constants in its "all Strings" check.
Validation: the test failed without the socket settings (0 of 42 frames) and passed 3 of 3 with them; `tools/quick_gate.sh link_frame_size_smoke protocol_smoke` passed.
Next action: the integrator lands. MMapper's sendTo cap and the Room.Known subscription stay out (PERF.12/PERF.29).
Blockers / unverified: no live MMapper run
Proposed TODO / changelog text: none

Reconciled 2026-10-31 (arch agent): landed on main in a4e25f31b (Protocol.MAX_FRAME_BYTES set in MumeLink); status set to done.
Still unverified: a live run against the real mapper.
