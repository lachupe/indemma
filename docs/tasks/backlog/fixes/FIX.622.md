---
id: "FIX.622"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "fix/ui-batch-1129"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.622 — HUD corner grounds make about 1,000 draw calls: one batch per ground
## Goal and scope

The HUD's corner grounds (`src/runtime/hud/hud_corners.gd`) sent every square of their 16 x 16 grid to the renderer as its
own polygon: 256 draw calls a ground, 1,024 for the usual four, in every room of the game. Each ground becomes one
triangle array with the same points and colours, so one draw call, and the picture stays the same.

## Acceptance

- One draw call per ground.
- The grounds look exactly as before, at any window size and after a resize.

## Validation

Old and new drawing compared pixel by pixel over a flat background in one run, at 1280x800, 1920x1080, 1000x700,
2560x1080 and back to 1280x800: no pixel differs. `tests/hud_corners_smoke.gd`; quick gate.

## Decisions and evidence

Found 2026-11-23 while measuring the cave shell (FEAT.212, PERF.36): about 1,250 draw calls a frame in a small cave, of
which the 3D world made 14 to 72 and these grounds 1,024. The saving is in the count and a little render CPU: hiding the
whole HUD saved about 0.1 to 1 ms of render CPU and no clear GPU time. The tour's `draws` column drops by about 1,000 in
every row after this lands, so rows before and after it are not comparable on draws.

## Handoff / resume

Updated: 2026-11-23
Commit: branch fix/hud-corner-draws
Implemented: one triangle array per ground
Validation: pixel comparison above; gate on the branch
Next action: land
Blockers / unverified: none

### 2026-11-29: covered on main, measured (ui-batch-1129)

The one-triangle-array drawing landed in b96f61b31. Measured on arch with tools/perf_quick.sh --room=117089
--seconds=10 (Bree, Old East Road, Xvfb, Mobile), the same worktree with only hud_corners.gd's _draw() put back to
the per-square polygons for the "before" run: draw calls a frame 1,520 before, 500 after at the start view
(render_start_draws_median), 1,518 / 498 with no surround: about 1,020 fewer, the four grounds' 1,024 less one call
each. Runs: storage/perf/quick/2026-11-29-*-fix622-before-archalpha and *-fix622-after-archalpha. No code change.
Closed 2026-11-29 on the user's word ("Close the records"). Landed 89ffa12cb (fix/ui-batch-1129); evidence in this record's handoff and storage/ui-batch-1129/; its named smokes pass on main 751b0fca4.
