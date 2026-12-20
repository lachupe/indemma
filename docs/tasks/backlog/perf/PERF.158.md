---
id: "PERF.158"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance track"
verification: {"scenario": "Switch VSync independently and match retained samples to their launch and shader evidence"}
topic_plan: "self"
fast_check: "Graphics and launcher settings round trip, frame history and shader cache smokes"
deep_check: "Compare same view before and after restart with cap off and VSync toggled on a graphical device"
implementers: ["01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "Performance track"]
stage: "handed-over"
branch: "perf/vsync-telemetry-1220"
worktree: "mume3d"
stage_note: "Arch packaged Full restart settled in 30.2 vs 174.2 seconds. Offline 1440p Balanced after Full, cap and VSync off, 15.51 before vs 15.16 after restart. No persistent mismatch observed. See docs/perf/restart-diagnostics/README.md."
assignment: {"session": "01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "name": "Performance track", "machine": "archalpha", "worktree": "mume3d", "branch": "perf/vsync-telemetry-1220", "started": "2026-12-20T12:36:50Z"}
---

# PERF.158 — VSync independent of the frame cap and persistent renderer diagnostics across restarts
## Goal and scope

Request from the user on 2026-12-20, Performance track

> Add the VSync option. Also improve the performance logging so we can figure out why FPS deteriorates over time and why restarting fixes it.
>
> What is cold start, why is first start different compared to the second start?
>
> Search for clues, like: shader cache not being in use on the very first start (compiled only)

The 0.2.3 RTX 4070 archive had a cold launch and two launcher logs. The frame log rotated away most of the session. See docs/perf/restart-diagnostics/README.md. Keep ADRs 0242 and 0429 and the start.warm_verdict decision in ShaderWarmup. RendererChoice owns display preferences, FrameBudget owns the frame counters.

## Acceptance

- Game and launcher expose VSync separately from the frame cap. Default on, retain a manual choice through presets and restart, apply in game, and distinguish requested from reported mode.
- Preserve a bounded, low-frequency history across slow-frame log rotation. Associate display, scene workload, memory, drawn frames and pipeline observations with the startup run and distinguish missing measurement from zero.
- Compare cold and subsequent starts using evidence of cache state without claiming driver cache hits from file presence. Preserve shader readiness and timing rules.

## Validation

Check the graphics and launcher settings, frame budget and shader warm-up smokes. Compare repeated starts and sustained rendering on a graphical device. The submitted archive alone cannot prove a second-run result.
