---
id: "FIX.824"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Release build"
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

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after slices 1-2
Blockers / unverified: none
