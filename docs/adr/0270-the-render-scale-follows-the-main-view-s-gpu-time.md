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
- One sample is one drawn frame (`RenderingServer.frame_post_draw`): a frame the render loop does not draw (a covered or
  dimmed window, UnseenWindow) gives none, and the lag and the windows count drawn frames.
- Down when the median GPU time of 30 drawn frames is over 0.85 of the budget (the frame cap's period, else the
  screen's refresh); up when the median of 120 drawn frames times the pixel ratio of the step above is under 0.8 of
  that. Pixels over-predict GPU time, so a still view has a fixed point: no pumping by construction.
- No sample, no decision: a frame not drawn, a GPU time of 0, 3D off, the start not settled (the samples dropped). At
  least 3 s between two changes (provisional, below).
- The warm stamp does not read the live scale or mode.

## Why
GPU time is what a lower resolution changes; a frame held by a build or a compile must not lower the picture
(Fable's review, PERF.24). The steps are the dialog's own, so there is one list of shares.

The numbers (Fable, 2026-12-06):
- GPU_SHARE 0.85: the GPU's share of the frame's period; the rest is left for the present and the frame-to-frame
  spread, so a view at the aim still keeps the cap.
- HEADROOM 0.8 on the way up: wider than the synthetic loads' +-7 % noise, so a step up cannot be followed by a step
  down in a still view.
- 30 drawn frames to go down (about half a second at 60 fps: a sustained load, not one long frame); 120 to go up
  (four times as long: going up is the step that costs the look if wrong).
- LAG_FRAMES 3: the GPU time arrives a frame or two late, so the frames right after a change are not read.
- LEAST_GAP_MSEC 3000 is provisional (D-GAP): at most 3 x 10 ms of held time per change at one change per 3 s is at
  most 1 % more held time. Its limits: the user's bar is per frame, and a gap bounds how often a change happens,
  never how long one holds (whether one change holds over the bar on the iGPU is M-c's first number, told to the user
  before the switch is offered there); the +10 ms is the noise floor of an Xvfb run on a discrete GPU at 1080p, no
  measure of the laptop or of 4K; in a still view the changes are bounded by the ladder (four at most) whatever the
  gap. It is re-derived from M-c, never tuned by eye.

## Consequences
- On the test machine and the user's Windows machine the main thread, not the GPU, is the limit: the switch changes
  little there. It is for fill-bound integrated GPUs; it stays off until measured on the laptop and seen by the user.
- Where GPU time is mostly not fill, the up rule over-predicts and the scale may stay lower than needed (never pumps).
  Before the switch enters a preset or is on by default, the rule learns the fill share from its own steps (D-RULE,
  a later slice of PERF.24).
- No FSR frame is warmed behind the logo screen (D-FSR): the first change into FSR asked no pipeline on a cold run.

## Sources
PERF.24; the design review before implementation (Fable, 2026-12-06), section 2; docs/contracts/facts.json `render.scale`.
