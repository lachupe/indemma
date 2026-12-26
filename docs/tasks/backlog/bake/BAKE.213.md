---
id: "BAKE.213"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Performance height reduction"
verification: {"measurement": "Less wall construction CPU with identical ordered surfaces, folds and packed geometry"}
topic_plan: "self"
fast_check: "tests/test_cave_shell.py and tests/test_cave_shell_ways.py including sharp bends, jambs and alternating directions"
deep_check: "Compare all wall and rim arrays, feet and heads on real inputs. Check cave_shell.bin identity, openings and elapsed time."
review: {"reviewer": "reviewcaves", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "9ad118704c09", "verdict": "land", "check": ["test_cave_shell.py", "test_cave_shell_ways.py"], "measured": "Goblin-town wall CPU 22.912 to 18.756 s, identical arrays", "remaining": "Package comparison of complete shell bytes, openings, step 7k time and worker memory.", "source": "<storage>/topics/performance-laptop-1226/build/review-cave.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance height reduction"]
stage: "handed-over"
branch: "perf/213-1226@9ad118704c"
worktree: "mume3d-perf213-1226"
stage_note: "Both cave changes on one reviewed and pushed tip. Landing gate passed 34 modules in 47 s. Package to check step 7k output and timing."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance height reduction", "machine": "archalpha", "worktree": "mume3d-perf213-1226", "branch": "perf/213-1226@9ad118704c", "started": "2026-12-26T09:56:01Z"}
---

# BAKE.213 — Reuse the two cave rim measurements when choosing mixed wall normals in step 7k
## Goal and scope

The user asked “Go on, study 1 and 2” in Performance on 2026-12-26. Item 2 was cave shells.
Profiling the Goblin-town storey found three rim measurements per loop in
`bake/cave_shell/mesh.py:walls`. The third repeats work already done for the two possible
directions. This ticket proposes eliminating that extra search while preserving the original
corner and opening rules. Coordinate with FEAT.754 (cave openings), other cave fixes and
BAKE.212 (outline search in the same file).

## Acceptance

- Keep both original and smoothed raw widths. Compare the separately unfolded widths using
  the existing tolerance. Mix the raw widths according to the chosen normals, then unfold
  again with the actual neighbours. Choosing between the already unfolded widths alone can fold
  a corner. Share the first field sample at the wall across directions.
- Preserve built edges, rock limits, openings, seams and the order and bytes of vertices and
  indices. Include an alternating choice at a sharp bend and a loop beside a built room.
- Report wall construction CPU and peak memory, then 7k time and cave output parity on a matching run.

## Validation

Use tests/test_cave_shell.py and tests/test_cave_shell_ways.py. Compare the three meshes, feet
and heads before packing. Compare the complete cave_shell.bin with tools/cave_shell_identity.py
and check seams, holes and folds.

## Decisions and evidence

On Arch see `~/mume/storage/topics/performance-laptop-1226/study/rims.py`, `rims.log` and
`cave/walls.log`. The 20 Goblin-town loops made 60 width calls. In a separate single unprofiled
pair the wall calculation went from 25.33 to 18.88 CPU seconds. Walls, upper walls, rim, feet and
heads had the same shapes, dtypes and bytes in Goblin-town and a one-room bear cave.
The prototype ran second on the same field. Repeat in both orders before relying on the magnitude.

## Handoff / resume

Study only. Replay other shapes, including modified cave openings, before proposing a package.

## Prototype first, 2026-12-26

Reverse order on the same Goblin-town input gave 23.08 CPU s with reuse and 29.60 s for the original, saving 6.52 s compared with 6.45 s saved in the first order. On Moria 0 the pair was 4.41 versus 5.26 s and on Old-mine -1 it was 4.20 versus 4.74 s. All wall, upper wall, rim, foot and head arrays matched shape, dtype and bytes. Evidence in study/rims-reversed.py and study/rims-reversed.log. The proposed change has no production implementation yet.

## Independent review 2026-12-26 · 9ad118704c09 · reviewcaves

- reviewer: reviewcaves
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: 9ad118704c09
- verdict: land
- check: test_cave_shell.py, test_cave_shell_ways.py
- measured: Goblin-town wall CPU 22.912 to 18.756 s, identical arrays
- remaining: Package comparison of complete shell bytes, openings, step 7k time and worker memory.
- source: <storage>/topics/performance-laptop-1226/build/review-cave.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Packed replay on the combined branch, 2026-12-26

On 9ad118704c, reran tiles_task with five saved real storeys (bear cave, Goblin-town, Moria, Old-mine and Troll Caves). All 49 packed tiles matched the reference cave_shell.bin and cached task results exactly, including triangle counts, folds and loose edges. Five resume and per-room tests also passed. Arch evidence in ~/mume/storage/topics/performance-laptop-1226/build/{cave-replay.run,resume.log,checkrim.log,outline.log}. Coordinator request 6c9d4393c446. The complete file, openings and whole-step time and memory remain package checks.
