---
id: "PERF.158"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Switch VSync independently and match retained samples to their launch and shader evidence"}
topic_plan: "self"
fast_check: "Graphics and launcher settings round trip, frame history and shader cache smokes"
deep_check: "Compare same view before and after restart with cap off and VSync toggled on a graphical device"
implementers: ["01a290c2-06ff-7c60-91dc-9acfb5a0ec71", "Performance track"]
landed: "336e453d7047 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## First interval and units checked, 2026-12-22

Read on main (render_history.gd, held_meter.gd, the call in frame_budget.gd): every time is ticks in microseconds, every written figure is ms; the first frame sets the clock and the drawn count and is not counted; frame_budget_smoke holds that case. No fault. Open is only the live proof on a screen (cap off, VSync toggled, reported mode, restart).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
