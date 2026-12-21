# 0410 — The Minimum preset warms the minimal shader set
Status: superseded by 0478
Date: 2026-12-17   Decided by: the user
Tags: perf, shaders, start-up, graphics   Tickets: PERF.132, FEAT.556, FIX.996

## Evidence
The user, 2026-12-16 (PERF.132): "If its minimal setting startup - do just minimal, and keep it this way."
Asked on 2026-12-17 with the load test below, the user chose "Warm the minimal set": the Minimum preset runs the
warm-up on the minimal set, while the adapter rule for listed crashing cards and the safe start keep it off.

## Context
FEAT.556 (2026-12-08) made Minimum "everything off" for the Mac that died at start (FIX.996), the shader warm-up
included. A cold full-map start on the test machine (perf_tour, Forward+, 2026-12-17) showed the cost: on Minimum
the warm-up did not run and the first frames in play held one frame for 12.4 s; Laptop and Full, warmed, had no frame
in play over 0.16 s.

## Decision
- The Minimum preset does not set the warm-up row; choosing it leaves the warm-up to the machine (its default, `auto`).
  The warm-up's scope on Minimum is `minimum`: no screen-wide lighting features (PERF.132).
- An adapter-rule row may name `warm_up`; the rows for the card that failed (Radeon Pro 5300M on macOS), a software
  renderer and a processor device say `"warm_up": "off"`, written after their preset.
- The safe start's Minimum rung writes the warm-up off as well, unless a command-line flag forced it on.

## Why
A start on Minimum is the weakest machines' start; skipping the warm-up there moves every compile into play, where
it freezes the game longest. The machines where the warm-up itself is the danger are named by the adapter rule and
caught by the safe start, so they keep it off.

## Consequences
Refines FEAT.556's Minimum preset (warm-up row no longer part of it). The Mac's start is unchanged: its rule writes
the warm-up off. The launcher shows Minimum with the warm-up as the rule or the player left it.

## Sources
PERF.132; data/render/adapter_rules.json; src/runtime/render/start_pick.gd; src/runtime/render/start_ladder.gd;
docs/renderer-choice.md; load test runs in <storage>/perf/warmscope-1217/.
