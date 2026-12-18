# 0429 — The LET ME IN button is hidden; every start waits for its warm-up
Status: accepted; revises [0419](0419-every-drawn-shader-kind-compiles-before-the-player-enters-let-me-in-le.md) in part
Date: 2026-12-17   Decided by: the user
Tags: perf, shaders, start-up   Tickets: PERF.132, PERF.126

## Evidence
The user, 2026-12-17, after reading why the land's shader variants on the test machine took 35 s (they waited behind
the warm-up's tail that LET ME IN had let run after the view, and the start was then closed during the land drawing):
"Disable the LET ME IN button, just hide it."

## Context
ADR 0419 compiles every drawn kind before the player enters and let LET ME IN (PERF.132) let the player in before the
warm-up finished, the rest compiling after the view. Pressed early, everything after the view queued behind that tail:
the land's two variants reported 35 359 ms on an RTX 3060 Ti, and the land drawn into its textures came last.

## Decision
1. The loading panel never shows the LET ME IN button. Every start waits for its warm-up before the player enters.
2. Only the button is hidden: the warm-up's let-in path stays as it is (the user: "just hide it"), so showing the
   button again is a one-line change and a new decision.
3. ADR 0419 item on LET ME IN no longer applies to players; its other items stand.

## Consequences
- A cold first start shows the warm-up's progress until it ends; no shader compiles behind the player's first view.
- The cold load test of the shaders track (docs/plan/shader-track.md) measures the full wait without the button.
