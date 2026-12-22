---
id: "FIX.1493"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Shaders track"
verification: {"test": "capture_console_smoke: after #hide cover no clutter piece of either layer is drawn in the shot's frame, #hide none brings both back, and each shot reply carries the clutter layers' totals and caps"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/capture_console_smoke.gd"
deep_check: "PERF.179's proof runs on the test machine with @hide figure,particles,boats,cover; the first view 5939 with the clutter shown reports its totals"
review: {"reviewer": "agent ab52acda (fresh, second look)", "model": "opus xhigh", "day": "2026-12-22", "sha": "debd285f46", "verdict": "land", "check": ["capture_console_smoke"], "remaining": "capture_console_smoke not yet run (no Godot during the bake freeze; its new step: #hide cover hides both clutter layers through shown, #hide none brings them back, the shot reply carries clutter); PERF.179's pinC proof runs on the GPU use it next", "source": "<storage>/topics/shaders-1221/1493-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2"}
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
stage: "handed-over"
branch: "fix/1493-capture-cover-1222@debd285f46"
worktree: "mume3d-capture-cover-1493"
stage_note: "r1 (Opus high) and r2 (Opus xhigh, fresh) LAND @ debd285f46 after two fix rounds; quick.sh clean; tools only, no bake; merge onto prep/afterbake-1222 6bdcb25ae7: one conflict at tests/capture_console_smoke.gd header (keep prep's #goto 7 COMMANDS line, add the CoverClutter const above it); gate: capture_console_smoke by name (new step unrun, bake freeze)"
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-capture-cover-1493", "branch": "fix/1493-capture-cover-1222@debd285f46", "started": "2026-12-22T10:46:21Z"}
---

# FIX.1493 — Captures draw the ground clutter, whose chunks fill a shared budget in thread order, and cannot leave it out
## Goal and scope

Request: the Shader session (2026-12-22 11:13, board message 921c79515d91), after PERF.179's pinA/pinB comparison: "(3) Proof I ask for: leave the clutter out of the comparison, both layers (cover and grass). It is not PERF.179's subject and it hides ground. A new #hide layer "cover" in capture_looks.gd, beside FIX.1478's. Trap: CoverClutter sets its own visible every frame, so switch its `shown` as is done for SideDraw, and put it back in show_all(). Tools only, own small ticket, your two reviews before the run. FIX.1484 stays in both copies." And: "Please check first that a budget is reached at 5939; if it is not, this cause is wrong and I want to know." The user (2026-12-21): "Be tripple careful with teh screenshots."
Outcome: a capture list can leave the ground clutter of both layers (cover and grass) out of its pictures with `#hide cover` (`@hide cover` in a verify_capture list), switched through CoverClutter's own `shown` and put back by show_all(); and each shot reply names, per clutter layer, its totals and the caps in force, so a run tells whether a cap was reached at a view. Nothing under src/ changes.
Depends on: FIX.1478 (the #hide layers; this branch starts from its tip 9625fb7040).
Constraints: FEAT.381 (shots aligned to 240 frames); FIX.1478's layer rules (a layer hides whole systems, show_all() restores each); tools only.

Fact and owner: none (a capture tool's switch; the clutter's budget stays CoverClutter's).

## Acceptance

- After `#hide cover`, no clutter piece of either layer (cover, grass) is drawn in the shot's frame; `#hide none`, or a hide list without cover, brings both layers back.
- The layer is switched through CoverClutter.shown, which its frame step reads, never through `visible`, which that step overwrites every frame; show_all() puts `shown` back.
- Each shot reply carries, per clutter layer, its totals (CoverClutter.totals()) and the caps in force for its tier (full and fill share), so a list can tell whether a cap was reached at a view.
- Nothing under src/ changes.

## Validation

Fast: tests/capture_console_smoke.gd (a `#hide cover` step: both layers' `shown` false and no clutter chunk drawn in the shot's frame; `#hide none`: `shown` true again; the reply's clutter entry present). Deep: PERF.179's proof runs on the test machine (main, branch, and the control only if they differ) with `@hide figure,particles,boats,cover`, the first view 5939 with the clutter shown for its totals.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from Shader's message 921c79515d91. PERF.179's pinA (main with FIX.1474, FIX.1475, FIX.1478) against pinB (the branch with the same): 17 of 23 views equal. At 5939 a leaf pile in pinA (box 654,25-686,41) is missing from pinB, and grass tufts in pinB (1139,315-1152,333 and 1109,395-1120,414) are missing from pinA (<storage>/topics/shaders-1221/179-shots/cmp-pinA-pinB.txt and diff-pinA-pinB/). Shader's reading of the cause, not proven: in src/runtime/world/cover_clutter.gd, build_chunk() leaves a piece out once _totals reaches the budget (within()); _totals grows in the order chunks are built; settle() builds whichever wanted chunk's worker plan is ready. So thread timing decides which chunk gets the last places, and a built chunk stays so: a longer settle (FIX.1484) does not change it. Unchecked: the runs' logs hold no clutter totals. The lead's reading adds a second timing path that needs no budget (read, not checked): CoverSettle.settle_row() drops a piece where open_cell() finds its cell claimed or under a foot, as known when that chunk's rows are settled. If the order-dependent budget holds, it is its own low-priority ticket (Shader, item 7), not this one.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: none yet
Implemented: nothing yet
Validation: none
Next action: a worker builds it on fix/1493-capture-cover-1222 from 9625fb7040 (worktree mume3d-capture-cover-1493); two reviews before the proof runs.
Blockers / unverified: none

## Independent review 2026-12-22 · debd285f46 · agent ab52acda (fresh, second look)

- reviewer: agent ab52acda (fresh, second look)
- model: opus xhigh
- day: 2026-12-22
- sha: debd285f46
- verdict: land
- check: capture_console_smoke
- remaining: capture_console_smoke not yet run (no Godot during the bake freeze; its new step: #hide cover hides both clutter layers through shown, #hide none brings them back, the shot reply carries clutter); PERF.179's pinC proof runs on the GPU use it next
- source: <storage>/topics/shaders-1221/1493-review-r2.md
- recorded_by: 6046e22c-8cfd-419c-b4c0-1a2dccc455f2
