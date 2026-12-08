---
id: "PERF.53"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "84edf4d3dfb2 2026-12-05"
asked_user: "2026-12-08 84edf4d3dfb2 6f63551fce1eb4d3 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "perf/dim-setting-1205"
stage_note: "acceptance question (needs the user's Windows GPU load; 5060 is the GPU): is the GPU load low when the window is idle or unfocused (Dim when unused 10/30/Off)?"
---

# PERF.53 — The GPU works nonstop even when idle (50-60 % of an RTX 5060 Ti at a 60 fps cap): measure the frame's GPU passes and stop drawing what does not change

## User acceptance draft 2026-12-07

On the user's Windows machine with the RTX 5060 Ti, keep the 60 fps cap and record the build, resolution, display scaling and graphics preset.

- Compare GPU load for a still focused view, an unfocused window and a minimised window.
- Repeat the unfocused check with Dim when unused set to 10 fps, 30 fps and Off. Check that drawing returns to its normal rate when the window is used again.

These checks cover the landed idle/dimming slices. The full ticket also needs GPU time per pass for still town, outdoor and indoor views; that measurement remains open. A room picture's fps line is not evidence of GPU load, and this draft records no pass.

## Goal and scope

The user, 2026-12-05, on v0.0.1 on their second Windows machine (RTX 5060 Ti 16 GB, Ryzen 5 5600X, 32 GB RAM):
"The cpu stays at like 10%, GPU on the other hand is working nonstop. Even when idling. I limited the frames to 60 and it
still is busy, though up to 50-60%".

At a 60 fps cap a 5060 Ti at 50-60 % means roughly 8-10 ms of GPU work per frame for a still view: far more than the
scene needs. Find where it goes and remove the class, not a setting at a time:
1. Measure: the frame's GPU time per pass (RenderingServer viewport render info and GPU timestamps, or a
   RenderDoc / Nsight capture on Windows) for a still view in a town, outdoors and indoors, per preset.
2. Suspects to check by measurement, not to change blind: screen-space effects and fog (SSAO, SSIL, SDFGI, volumetric
   fog, glow) on by preset; shadow maps re-rendered every frame for lights that do not move; SubViewports still drawing
   (the warm-up's UPDATE_ALWAYS view after it is done, the figure previews, the minimap); full-resolution passes at a
   high DPI; MSAA or TAA cost; the HUD redrawing.
3. Idle: when nothing moves (no camera move, no animation in view, no input), draw less: a lower idle frame rate or
   Godot's low-processor mode while the window is unfocused or minimised.
Part of PERF.50 (frame budget, FrameBudget the one owner).

## Acceptance

- A still view in each place costs at most a stated GPU time per frame on the preset the adapter gets (numbers from
  the measurement, recorded in this ticket), and an unfocused or minimised window draws next to nothing.
- A check fails if any SubViewport keeps UPDATE_ALWAYS after its job (rule test).

## Validation

GPU timings before and after on arch (NVIDIA) and on the user's Windows machine; the Windows log for the preset chosen.

## Decisions and evidence

- The user, 2026-12-05: "Only like 20%  or gpu memory is used" (about 3 GB of 16): the load is GPU work per frame,
  not memory pressure.
- Missing: the user's resolution, display scaling and graphics preset (Settings > Graphics).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: measure the GPU passes of a still view on arch at the preset the 5060 Ti gets
Blockers / unverified: none

Slice idle (branch perf/53-idle, parts a and b), 2026-12-05:
- (a) UnseenWindow (fact window.unseen_draw, its one owner) dims a window out of use: once it had the keyboard and lost
  it, with the pointer outside, it draws DIM_FPS (10) frames a second in low-processor mode; the loop's process (the
  link, MUME's lines, the transcript) goes on every frame at the cap. The keyboard, the pointer, a key or a click: every
  frame drawn again at once. Minimised the engine draws nothing by itself. FrameBudget untouched. Guard:
  tests/unseen_window_smoke.gd.
- (b) Every SubViewport in src already follows its job (the warm-up views are freed at the pass's end, the minimap's
  cache and a request's picture UPDATE_ONCE, the land bake's DISABLED/ONCE, the figure previews WHEN_VISIBLE); the
  rule test tests/subviewport_jobs_smoke.gd walks the whole tree (any owner, any name) after the warm-up's pass and in
  the settled game scene and fails on any UPDATE_ALWAYS left. The warm-up's API untouched.
- Unverified: the GPU load of an unfocused window on the user's Windows machine.

Slice a2 (branch perf/dim-setting-1205), 2026-12-05: the user, verbatim: "Add dimming with setting". Graphics > Dim
when unused: Off / 30 fps / 10 fps, default 10 (GraphicsSettings DIM_KEY "dim_unused", dim_fps_in/live_dim_fps/
write_dim_fps). UnseenWindow keeps DIM_FPS = 10 only as the default and reads the running setting each frame, so a change
holds at once; Off leaves an out-of-use window drawing every frame (held presents still stop it, FIX.898). Fact
window.dim_rate (owner UnseenWindow.pace), drawn_check tests/graphics_settings_smoke.gd check_dim(). The row added
beside the frame cap the way the other rows are (add_row), no layout change (fix/ui-fit-918 reworks the layout). The
"Out of use" paragraph of unseen_window.gd's header removed by the no-comments rule; its content is in the fact rows
window.unseen_draw and window.dim_rate and in slice (a) above.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: '5060' in the words is the GPU (RTX 5060 Ti), not a room; the four pictures of room 5060 A Patch of Brush (play-north, play-south, overview, close) are capture-machine stills whose fps line (19-63 fps) says nothing about GPU load while idle or unfocused on the user's machine
Missing view: no room view answers it: GPU load of an idle and of an unfocused window (Dim when unused 10/30/Off) on the user's Windows machine with the RTX 5060 Ti at a 60 fps cap; per-pass GPU times of a still view by the profiling tools
