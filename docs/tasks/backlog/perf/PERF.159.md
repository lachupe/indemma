---
id: "PERF.159"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.159 — Shader warm-up at start floods the log with ~125k render errors (mip 5 out of bounds, null framebuffer)
## Goal and scope

Request: found while reading the user's laptop run of 2026-12-20 11:25 (the user: "check if C++ libs report something
or if the game crash was obvious").
Outcome: the start-up shader warm-up draws without engine errors.
Evidence: godot.log of that run holds about 125,000 engine errors, all from 11:25:34 to 11:30:35 (the warm-up, before
login): 27836 `Condition "!draw_list.active"`, 13918 each of `Parameter "framebuffer" is null`, `Index p_mipmap = 5 is out
of bounds (named_texture.format.mipmaps = 5)` and `Condition "rid.is_null()"`, 6959 each of a pipeline/uniform-set/
attachment group (`Mismatch fragment shader output mask (1) and framebuffer color output mask (0)`, `All attachments
unused`). They point at a downsampled pass (glow or a mip chain) drawn at a mip level the small hidden warm-up view does
not have. Printing them also costs time: the warm-up took 302.9 s for 320 pipelines that run.
Not the cause of the 12:09 stop (PERF.157) and no C++ library (mumecore, band_body) logged anything.

## Acceptance

- A warm-up run (laptop or test machine, Mobile) logs no engine ERROR line.
- The warm-up's time a pipeline is reported before and after.

## Validation

perf_tour or the warm-up probe on the test machine: count of ERROR lines in godot.log, warm-up set_ms.

## Note 2026-12-22

2026-12-22 (Shaders track, from FIX.1415's review r2, Q7): on the laptop log of FIX.1415 (2026-12-21) the warm-up's low-priority marker took at most 8,168 ms (marker_ms) against quiet_ms of 111,856 and 184,386 ms. So the low marker held the warm-up at most about 8 s; the minutes came after both markers had run, from the warm-up's whole-pool quiet rule (ShaderWarmup's compiled()): the engine's background specialization compiles keep the pool busy. The bigger change for this ticket: move the warm-up's wait to marker rounds of WorkerClock.through(), as FIX.1415 does for the land through CompileWait.begin_rounds().

## Note 2026-12-23

2026-12-23 (Shaders track, reading at main 53801977dd; storage/topics/shaders-1221/159-findings.md): Mobile only. 115 Forward+ logs of real GPU starts hold none of the six errors; the one Mobile log (laptop, d8f41ebc0a, 2026-12-22 00:02) holds 11117 frames of them. Cause: the Mobile raster glow reads one mip level more than a hidden warm-up view of 128 or 64 pixels has, with glow levels up to 5. FIX.1416 (ac53c1d6ff, on main) makes both views 256 pixels; the 2x2 Mobile views of PERF.18 draw without glow (warm_first.gd, Environment.new()). Expected cured, not run: no Mobile log after ac53c1d6ff exists. Proof owed: one cold Mobile start on the test machine, in PERF.18's GPU batch after bake2: 0 lines of the six errors, with pipelines, set_ms, quiet_ms and marker_ms noted. The wait by marker rounds (note of 2026-12-22) stays open under this ticket.

## Note 2026-12-23

2026-12-23: a control exists on the test machine's own card: <storage>/topics/vegetation-1221/fix1414-shots/run/godot.log (Mobile, glow on, 0fd216aff3, before FIX.1416) holds 32116 p_mipmap errors and the other five messages. The path does not depend on the card (render_forward_mobile.cpp:464-467). So 0 errors in PERF.18's cold Mobile run (18b-run.md) proves the main warm-up view, if that log also shows SHADER phase=start with renderer=mobile and atmosphere_enhanced. FeatureWarm's view (the same glow_fit) is not covered by that run.

## Note 2026-12-30

Proof run, main 6ae8089e0b, rented machine, GeForce RTX 5070 Ti: perf_tour.sh --mode=gpu --method=mobile --preset=balanced --cold, one leg. The log shows renderer=mobile, atmosphere_enhanced (glow on), a cold start, 603 of 603 kinds, 2776 pipelines, set_ms 94460. It holds 0 engine ERROR lines, none of the six messages; the control before FIX.1416 (same renderer, glow on) held 32116. Log: <storage>/perf/warm-159-1230/godot.log. The laptop starts of 2026-12-28 and 29 are also free of the six messages but prove nothing here: all ran atmosphere_classic, without glow. Time, laptop: 302.9 s for the 320 pipelines counted in the first log; on 2026-12-28 cold 388.2 s, and 214.9 s with two-round waits (PERF.298, ADR 0576, now the default there), for 1914 pipelines. The two counts are not of the same thing, so no gain per pipeline is claimed across them; between the two runs of 2026-12-28 it is 203 to 112 ms a pipeline, one pair. The wait by marker rounds, left open here on 2026-12-22, landed with PERF.298.

## Closing reason 2026-12-31

Proven 2026-12-30: a cold Mobile start with glow, 0 engine errors (storage/perf/warm-159-1230).

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
