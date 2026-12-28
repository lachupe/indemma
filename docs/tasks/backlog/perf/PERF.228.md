---
id: "PERF.228"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Report first visible frame wall, draw, fill, sampled waits and request deltas without double counting. Zero misjoined frames in fixtures."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Synthetic first-frame attribution and disabled-path tests"
deep_check: "Serial isolated warm Mobile first-view trace with valid frame boundaries"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "661c8757-02fd-5bae-ba6c-b85cffa4a597", "Performance", "Shader Performance Implementation", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
landed: "2d99d81ce1b4 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "cb7f6a2c0bcb", "verdict": "land", "check": ["fan_out_smoke", "fill_facts_wait_smoke", "workers_smoke"], "remaining": "Gate + fan_out_smoke/fill_facts_wait_smoke/workers_smoke not yet run (arch frozen); follow-ups unchanged from d8fe168568: CaveWebSeats 1-item task off low-prio, CompileWait._marker_low overlap risk, strengthen fan_out_smoke, measure total tile arrival time and second freeze", "source": "<storage>/reviews-1227/review-perf-228-cb7f.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "2d99d81ce1b4 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Gate + fan_out_smoke/fill_facts_wait_smoke/workers_smoke not yet run (arch frozen); follow-ups unchanged from d8fe168568: CaveWebSeats 1-item task off low-prio, CompileWait._marker_low overlap risk, strengthen fan_out_smoke, measure total tile arrival time and second freeze; the measured number \u00b7 planned: measurement \u00b7 Report first visible frame wall, draw, fill, sampled waits and request deltas without double counting. Zero misjoined frames in fixtures."
---

# PERF.228 — Attribute the first visible frame freeze before changing shader or tile scheduling

## Goal and scope

User on 2026-12-26 · “Ok, go ahead. Write down exact implementation details. Spread the tickets amongst claude sessions. You control, they implement”. Isolate the first visible frame freeze before changing scheduling. Preserve ADR 0539 and all rendering choices.

## Acceptance

- Diagnostic opt-in only. Arm before first visible work, include the first few frames and stop automatically. Match process frame, render boundaries, existing FrameBudget timing, tile fill and all five pipeline request deltas. Buffer observations until the measurement window closes. No per-piece logging, forced sync, readback or changes to the work order.
- Distinguish wall time, nested scopes and sampled main-thread waits. Preserve unknown when signals or platform measurements are absent. A futex sample is not a pipeline timer. Do not equate requests to driver misses. Distinguish previous-frame data from the frame being built. Do not attribute a stall from adjacency alone.
- No cost beyond a disabled guard on normal runs. No new overlay, setting, user data or changes to startup pacing. No changes to the in-flight cache or frame-budget branches.

## Validation

Synthetic traces with a delayed post-draw, overlapping scopes, missing samples, counter resets and disabled mode. After both reviews, one serial diagnostic start on the same renderer and isolated cache. Check frame coverage, worst-frame split and remaining uncertainty. Preserve the existing tour proof.

## Decisions and evidence

Laptop Performance board 95b681834b07, four warm runs. One 15,439 ms frame includes 8,177 ms draw, 1,999 ms room tiles, 1,899 ms cover and 1,710 ms side fill. The 9,074 ms futex observation overlaps that accounting. Eighteen surface requests across neighbouring frames. Inspect map_window.gd:480–504, side_draw.gd:136 and frame_budget.gd:629–636. Use tools/first_view_probe.gd extending the tour with tools/lib/first_view_trace.gd and tests/first_view_trace_smoke.gd. Both original hook files are claimed. No shipped hook. Submit local SHA to shader lead before any Godot run.

## Note 2026-12-26

Reviewed at f5376ce0bb (main merged): the laptop diagnostic run is released for one run, landing HOLD. Smoke green at that SHA, 53 checks. Missing for landing: a VALID warm Mobile trace with its number, coverage of the live signal handlers, removal of the dead label default and watching().

## Note 2026-12-27

Two repeat starts point to the same early phase. Intel Mobile @ 50ca7aceb0 in storage/topics/performance-check-1226/prove-225/run-1227-022625/A/godot.log frame 417 took 20321.5 ms before the 514-kind replay. Intel Forward+ @ 7f443584cd, 01:28 frame 250 took 11780.9 ms. Both recorded 4 SURFACE requests and arrivals terrain_floor#7, frame_soil#31, horizon_relief#63, all known. No causal inference from shared arrivals. In A all 18 logged SURFACE requests preceded replay despite no in-play writes. Match frame IDs in the one diagnostic before attributing time.

## Note 2026-12-27

VALID Mobile stamp match at f5376ce0bb. storage/topics/perf-228-1226/runs/2026-12-27-031340-first-view-mobile-f5376ce0bb/first-view.txt. 11 joined frames, all post_draw matched. FIRST_VIEW frame 381 wall 16711 ms, work 7089 including fill 2050, draw and after 9621 including blocked 9612. Overlapping futex 10267 ms, 4 surface and 1 specialization in draw. No cause from adjacency. Board correction 91b7cb43eab4. Cover signal handlers and clean unused code before landing.

## Independent review 2026-12-27 · b03281b719 · Independent Claude Opus 36c39b00

- reviewer: Independent Claude Opus 36c39b00
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: b03281b719
- verdict: land
- check: first_view_trace_smoke
- measured: First visible frame 1450 ms, next frame 16711 ms including work 7089 (tile fill 2050) and draw 9621 (blocked 9612), requests 4 surface and 1 specialization. 11 of 11 frames joined. Gate passed 4/4 with 73 trace checks and architecture green.
- source: storage/perf/shader-resume-1227/first-view-recheck.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac

## Note 2026-12-27

Diagnostic landed in c7a5ea6b09 via 8d18ed3e0d. Package passed 21/21 including first_view_trace_smoke. No Fixes trailer on the tools branch. 11 joined frames, 16.711 s worst, 9.612 s blocked in draw. Further work needs thread attribution. Storage report storage/perf/shader-resume-1227/review.md.

## Note 2026-12-27

Cause of the blocked draw (<storage>/topics/perf-228-1226/cause.md): FanOut.start posts urgent groups on every worker thread; the draw queues its cull group and ubershader pipelines behind them. Mechanism proven headless (1951 ms wait of a 2001 ms group, 0 ms when not urgent). In 8 warm starts the first freeze falls in the frame that starts RoomFill.read (+1.62 GB); a second one 200 to 240 frames later (4.0 to 12.3 s, 7 of 8 starts) has no pipeline request, likely RoomFill.faces. Missing: one changed laptop run (trial.sh). Proposed: background groups never urgent, plus the low priority thread ratio.

## Note 2026-12-27

Laptop trial 2026-12-27 16:54, warm Mobile @ f5376ce0bb, VALID: background groups not urgent plus low_priority_thread_ratio 0.7 took the draw's wait from 9612 to 6 ms and the worst first-view frame from 16711 to 6417 ms (one run each). <storage>/topics/perf-228-1226/cause.md. Fix to be built on the second bake's version; open: total tile arrival time, the second freeze.

## Independent review 2026-12-27 · d8fe168568a7 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: d8fe168568a7
- verdict: land
- check: fan_out_smoke, fill_facts_wait_smoke, workers_smoke
- remaining: Gate + fan_out_smoke/fill_facts_wait_smoke/workers_smoke not yet run (arch frozen); architecture.md:196 contradicts :197; follow-ups: CaveWebSeats 1-item task off low-prio, CompileWait._marker_low overlap risk, 0.7+0.5>1.0 with queued_most(), strengthen fan_out_smoke with urgent group task and low_priority_threads() barrier, measure total tile arrival time and second freeze
- source: <storage>/reviews-1227/review-perf-228.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · d8fe168568a7 · Independent Claude reviewer, fresh context

- reviewer: Independent Claude reviewer, fresh context
- model: Claude Opus
- day: 2026-12-27
- sha: d8fe168568a7
- verdict: land
- check: fan_out_smoke
- measured: Warm laptop start, Mobile: worst first-view frame 16711 to 6417 ms, draw blocked in it 9612 to 6 ms (one run each)
- remaining: Total tile arrival time not measured; no cold run with the change; remaining 6.4 s is main-thread work (PERF.236, PERF.239)
- source: <storage>/topics/perf-228-1226/review-2.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Independent review 2026-12-27 · cb7f6a2c0bcb · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: cb7f6a2c0bcb
- verdict: land
- check: fan_out_smoke, fill_facts_wait_smoke, workers_smoke
- remaining: Gate + fan_out_smoke/fill_facts_wait_smoke/workers_smoke not yet run (arch frozen); follow-ups unchanged from d8fe168568: CaveWebSeats 1-item task off low-prio, CompileWait._marker_low overlap risk, strengthen fan_out_smoke, measure total tile arrival time and second freeze
- source: <storage>/reviews-1227/review-perf-228-cb7f.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-28

Laptop 2026-12-28, main ed06893ce5, 3 warm Mobile starts: second freeze gone (longest frame after frame 400: 0.5, 0.7, 2.0 s; was 19.2-23.8 s), first view 5.8, 5.4, 5.2 s (was 15.6-16.7 s), blocked about 0.2 s in it. What is left is side_draw.fill, fill.room_tiles, place_cover on the main thread. storage/topics/laptop-1228/RESULTS.md
