---
id: "PERF.197"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.197 — The cave shell's top_two scans the 16 stone weights twice for every pixel
## Goal and scope

Request: the PERF.192 worker's report-only finding of 2026-12-22, judged real by the fresh review (`<storage>/topics/shaders-1221/192-review-r1.md`, F9: "real, a small P3 ticket, and can stay bit-identical"): top_two() in cave_shell_top.gdshader scans the 16 stone weights twice for every pixel, once for the largest and once for the second.
Outcome: one scan that keeps the two largest weights, with the same result bit for bit, ties included (the same index wins as today).
Depends on: none. Same shader as PERF.192, FIX.1436 and FIX.1445: take it with one of them.
Constraints: the same picture, bit for bit.

Fact and owner: the shader's own file.

## Acceptance

- top_two() reads the 16 weights in one pass; ties pick the same index as today.
- Pixel difference 0 against main at a wall where two stones meet (GPU kit and one view).
- ns per pixel on the weak stand-in before and after.

## Validation

Fast: shader_compile_smoke. Deep: the GPU kit's two-stone case and glbench.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the PERF.192 worker's report and its fresh review.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker with the next cave shell change.
Blockers / unverified: none

## Closing reason 2026-12-31

In the game since fdda8e7aea: one pass over the stone weights.
