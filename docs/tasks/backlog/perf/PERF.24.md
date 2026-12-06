---
id: "PERF.24"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "Release train"
---

# PERF.24 — dynamic resolution: the render scale follows the frame time (a switch)
Depends on: PERF.1 (the load test tour)
## Goal and scope

The render scale is fixed (the laptop preset 0.67). It drops by itself when frames run long and rises again when
there is room, between a floor and the setting. A Graphics switch, off by default until measured.

## Acceptance

- The tour's frame times with the switch on and off; no visible pumping in still views.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Release train, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


The user, 2026-11-21: "Could do, as togglable feature too."
Filed 2026-11-21 from what large engines do that the first PERF list missed.

## 2026-12-06: the owner, the rule, the switch, and M-a

Design: Fable's review before implementation (D3, ADR 0270): the scale follows the main view's GPU time, in the steps
of the dialog's shares, floor 50 %, off by default. Built on branch perf/24-render-scale:
- `RenderScale` (src/runtime/render/render_scale.gd) owns fact `render.scale`; RendererChoice keeps the file (the
  setting is the ceiling), its `apply_scale()`/`scale_mode()` deleted; ShaderWarmup's `--warm-scale` deleted; the start,
  the dialog, the tour, render_probe and frame_cost_probe go through `RenderScale.choose()`.
- The pure rule `RenderScale.next_step()`, tested headless on a synthetic load (tests/render_scale_smoke.gd).
- Graphics > Dynamic resolution (off), `--dynamic-scale=on|off`, `scale` in frames.jsonl lines, the tour's
  `scale_median`/`scale_changes`/`stay_changes` and `perf_tour.sh --dynamic=on|off`.
- The warm stamp no longer reads the live scale or mode.

**M-a, the cost of one change** (test machine, Forward+, RTX 3060 Ti, 1920x1080 under Xvfb, `render_probe
--mode=scale_steps`, job perf24-ma2, raw: `<storage>/perf24/runs/ma-1080-{cold,warm}-xvfb/rp/events.txt`). Under Xvfb about
37 ms of each frame is the driver's copy-back on the main thread, so the wall length is not read, and the held time
carries it too: read the change against the frames before it.

| step | held before (ms) | held on the 4 frames after | renderer CPU after | GPU before -> after |
|---|---|---|---|---|
| 1.0 -> 0.85 (into FSR) | 48.6 / 53.0 | 47.8-45.3 / 50.9-51.4 | 0.6-1.0 | 17.0 -> 15.6 / 17.5 -> 16.6 |
| 0.85 -> 0.75, 0.75 -> 0.7, 0.7 -> 0.5 | 45-51 | within 4 ms of before | 0.6-1.0 | falls 0-3.5 ms per step |
| 0.5 -> 0.7, 0.7 -> 0.75, 0.75 -> 0.85 | 45-50 | +3 to +10 on 1-3 frames | one frame up to 4.9 | 12-14 -> 12-17 |
| 0.85 -> 1.0 (out of FSR) | 47.6 / 49.6 | +2 to +6 | 0.6-0.9 | 15.7 -> 16.9 |
| 0.5 -> 1.0 (two-plus steps, not a governor move) | 47-50 | +15 to +20 on 3 frames | up to 5.1 | 14 -> 17.5 |

(turn 1 of the warm run / turn 1 of the cold run; every SCALE line in the raw file.) Read:
- the main thread already holds 45-50 ms a frame in this view under Xvfb; the 15 ms bar is broken without any change;
- one governor step costs 0-10 ms on 1-3 frames, the renderer's CPU at most 5 ms on one frame; LEAST_GAP_MSEC is set to
  3000 so that at the worst (3 x 10 ms per change) the changes add at most 1 % to the held time;
- GPU 17 ms at 1.0 against 13 ms at 0.5: a small lever on this machine, as the review said (the main thread is the limit);
- pipelines: after the first turn no change asked any. In the first turn the counters rose (cold: 4 at a "1.0 -> 1.0"
  step that changed nothing, 5 at 1.0 -> 0.85; warm: 35 at the no-change step, 27 at 1.0 -> 0.85): the warm-up's tail was
  still compiling, so those runs cannot say whether the first FSR frame asks a pipeline. The probe now waits until the
  counters are quiet for 120 frames before the first step; the next run decides whether `mode=` returns to the stamp
  (read from the setting) with one FSR frame drawn behind the logo screen.

**The first FSR change, cold** (job perf24-fsr2, fresh caches, 1080p, the probe waiting for 120 frames of quiet counters
first: 36.9 s, 670 pipelines asked by then; raw `<storage>/perf24/runs/fsr-first-cold/rp/events.txt`): 1.0 -> 0.85 asked
**0 pipelines** (and 1.0 -> 1.0 and 0.85 -> 0.75 none). So no FSR warm frame and `mode=` stays out of the stamp. The same
change cost the renderer's CPU 19.3 ms on its second frame (0.7 ms before and after; the wall 66.5 ms on the first): a
one-time cost of the first FSR frame of a run (likely FSR's own compute shader, which the five counters do not count),
seen once; later FSR changes in the warm runs cost at most 5 ms.

Not measured yet: 4K (the runs of the first window predate the probe fix), M-b (the tour off/on), M-c (the laptop's
iGPU, Mobile), the user's look for pumping.

## Later (the user, 2026-11-21)
Moved to the pre-release stage.

## Handoff / resume

Updated: 2026-12-06
Commit: branch perf/24-render-scale
Implemented: the owner, the rule, the switch (off), the stamp without the live scale, M-a at 1080p
Validation: M-a (above); smokes and quick gate pending
Next action: M-b on the test machine; M-c and the look on the laptop
Blockers / unverified: the first FSR frame's one-time 19 ms of renderer CPU (cold); 4K; the laptop
