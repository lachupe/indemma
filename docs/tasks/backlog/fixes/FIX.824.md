---
id: "FIX.824"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "acdd4bccd32d 2026-12-03"
stage: "shots"
branch: "fix/net-decoder-824-825"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.824 on a main checkout with a Godot slot"
prove_by: "link_frame_size_smoke,link_transports_smoke,offline_link_smoke,protocol_decoder_smoke,protocol_smoke,session_smoke"
---

# FIX.824 — ADR 0223 slice 3: a frame budget and size caps on the WebSocket and core transports
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

Frame budget and size caps on the two transports (audit path A/B): websocket_transport.gd:46 reads every frame's
messages without a limit; core_transport.gd:212 and :278 take packages and bytes without one. Cap bytes and packages
handled per frame (the rest waits for the next frame), cap one message's size (a huge one is dropped, counted, one log
line), and cap the queue (a flood drops the oldest non-essential with a count).

## Acceptance

- A flood or one huge message never stalls a frame past the budget nor grows memory without bound.

## Validation

a smoke feeding a flood and a huge message through both transports.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET (branch fix/net-decoder-824-825)
Commit: none
Implemented: LinkLimits (src/runtime/session/link_limits.gd) owns every number; WebSocketTransport.take_frames() and CoreTransport._deliver() hand at most 256 packages / 1 MiB a frame (at least one), in order; message cap 8 MiB (socket buffer 16 MiB: between the two dropped and counted); core reads at most 64 KiB from MUME a frame and none while more than 256 wait; core queue cap 4096 drops the oldest non-essential (LinkLimits.ESSENTIAL: the state packages MMapper replays) and counts. Binary WebSocket frames dropped and counted.
Validation: tests/protocol_decoder_smoke.gd (32 checks: unknown names, wrong types, bad JSON, huge and deep bodies, floods through both transports, no engine error); protocol_smoke, link_transports_smoke, link_frame_size_smoke, session_smoke, offline_link_smoke green
Next action: after slices 1-2
Blockers / unverified: none
