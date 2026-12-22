---
id: "PERF.179"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "instructions and compile time of each land pipeline before and after; identical land pictures"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "land bake smoke; offline compile counts"
deep_check: "the laptop batch of FIX.1415 on this branch"
---

# PERF.179 — Land shaders write ring 0's snapping out 48 times in every pipeline; in the bake it is dead code
## Goal and scope

Request: the user, 2026-12-21: "Make sure shader code does what it has, is ultra lean, optimized and at the same time optimal for
compilation." and "wasted work"; 2026-12-22 on the land (FIX.1415): "Many terrains look rather weak and bleak", called a performance
issue the same day. Found by the session "Shader code audit" (first report <storage>/topics/shader-audit-1222/first-report.md,
numbers and commands in findings.md there), handed to the Shaders track 2026-12-22.
Outcome: every land pipeline (bake, sampled, sampled lit; colour and depth) compiles without code it cannot run, and ring 0's snapping is
one loop instead of 48 written-out copies, with the same pictures.
Evidence: land_vertex.gdshaderinc: ring0_snap -> snap_quad (4 places) -> snap_line (6) -> split_height (2) = 48 copies, 87 % of the
vertex stage (77,000 of the bake's 91,000 vertex SPIR-V instructions). `split_on` is a uniform (land_vertex.gdshaderinc:179), so no
compiler removes it; the bake sets it false and can never run it (land_table.gd:7 BAKE_SET; land_bind.gd:151). One Forward+ colour
pipeline on the desktop's NVIDIA driver, cache off, machine busy, one try: land bake 110 s (vertex 18), sampled lit 27 s, sampled
14-23 s; a lit shader with no code of ours 0.4 s. Intel and the laptop: not measured.
Excluded: the floors' doubled size since 17 December (FIX.575, step 6 of the plan); the fill's pace and the stand-in (FIX.1415).
Depends on: FIX.1415 (same land variants; its wait fix lands first). The land bake reads these shaders: check `tools/bake/stale.py` and
ask the coordinator before a change that makes the bake stale.
Constraints: no look change (the bake's code is dead: no picture can change; the sampled lands' loop must give the same heights);
ADR 0465 (16 texture inputs); one noise and hash (topic acceptance).

Fact and owner: `tools/facts.py who land_vertex` (src/shared/world/shaders/land_vertex.gdshaderinc and its land owners).

## Acceptance

- The bake variant holds no split code (preprocessor, never a uniform or `if (false)`), checked by the audit's scripts
  (<storage>/topics/shader-audit-1222/scripts/: copies.py, optone.sh, pipestat.c) before and after.
- The sampled variants' ring 0 snapping is written once as a loop; instructions and compile time of each land pipeline before and after,
  on the desktop, then on the laptop with the next laptop batch.
- The same pictures: the land at 5702 and 1882 at play distance, before and after, identical by pixel difference (the user's look only
  if any pixel differs).

## Validation

Fast: land bake smoke and the land height tests that cover ring 0 (find them); the audit's offline compile counts. Deep: the laptop
batch of FIX.1415 run on this branch as well.

## Decisions and evidence

- 2026-12-22, Shaders track: filed from the audit's first report; to start after FIX.1415's code round, with the audit's scripts as the
  before-and-after tool.
