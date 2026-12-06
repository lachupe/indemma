# 0270 — The render scale follows the main view's GPU time, in the menu's steps, floor 50 %
Status: accepted
Date: 2026-12-06   Decided by: Fable (the design adviser, decision D3; the user may object)
Tags: perf, rendering   Tickets: PERF.24

## The user's words
> Could do, as togglable feature too.

(2026-11-21, filing PERF.24.) And 2026-12-04: "Frame time may be high, but blocked frame time must be below 15ms or so."

## Context
The render scale was one fixed share (Game > Graphics > Render scale; 0.7 on an integrated GPU). One share cannot suit an
empty road and Bree on a fill-bound GPU. Frame time holds room builds, loads and compiles, which a lower resolution does
not shorten. Fable's review before implementation (PERF.24 record, section "2026-12-06") set the design.

## Decision
- Fact `render.scale` has one owner, `RenderScale` (src/runtime/render/render_scale.gd): only `RenderScale.choose()` and
  the governor set the root viewport's `scaling_3d_scale` and `scaling_3d_mode` (facts.json forbids it elsewhere).
- Graphics > Dynamic resolution, off as shipped and in no preset, stored as [indemma] `dynamic_scale`;
  `--dynamic-scale=on|off` for one run. When on, Render scale is the ceiling.
- The signal is the main view's GPU time (`FrameBudget.gpu_usec()`), never the frame time or fps.
- The governor moves one step at a time between `RendererChoice.SCALE_CHOICES` under the ceiling, floor 0.5.
- Down when the median GPU time of 30 drawn frames is over 0.85 of the budget (the frame cap's period, else the
  screen's refresh); up when the median of 120 frames times the pixel ratio of the step above is under 0.8 of that.
  Pixels over-predict GPU time, so a still view has a fixed point: no pumping by construction.
- No sample, no decision: nothing drawn, 3D off, minimised, the start not settled. At least 3 s between two changes
  (PERF.24 record: one change costs 0-5 ms of the renderer's CPU on one frame, more held time over 2-3 frames).
- The warm stamp does not read the live scale or mode.

## Why
GPU time is what a lower resolution changes; a frame held by a build or a compile must not lower the picture
(Fable's review, PERF.24). The steps are the dialog's own, so there is one list of shares.

## Consequences
- On the test machine and the user's Windows machine the main thread, not the GPU, is the limit: the switch changes
  little there. It is for fill-bound integrated GPUs; it stays off until measured on the laptop and seen by the user.
- Where GPU time is mostly not fill, the up rule over-predicts and the scale may stay lower than needed (never pumps).

## Sources
PERF.24; the design review before implementation (Fable, 2026-12-06), section 2; docs/contracts/facts.json `render.scale`.
