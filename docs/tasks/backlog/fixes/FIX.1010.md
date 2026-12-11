---
id: "FIX.1010"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0aa777e74a0a 2026-12-09"
stage: "shots"
stage_note: "landed 2026-12-09; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1010 — Music stutters while shaders compile, and still after loading
## Goal and scope

The user, 2026-12-09 ~00:35, verbatim: "music lags a lot while shaders compile" and "actually music lags even after
loading shaders" (same fresh install as [FIX.1009](FIX.1009.md)).

The music (FEAT.528 sound engine) stutters during the first shader compile and keeps stuttering in play after it. Find
what starves the audio: the mix thread short of CPU while every core compiles or builds rooms (worker priority, thread
count), streams decoded or started on the main thread during long frames (room builds of several hundred ms were
measured in play on 2026-12-08), or the audio buffer too small for those frames. Fix that cause; the music never waits
on the game's frames.

## Acceptance

- Music plays without dropouts while shaders compile and while rooms are built in play.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (0aa777e74a 2026-12-09 A worker's pause goes through Threads.pause_usec, which refuses the ma); not re-verified by picture.
