---
id: "BAKE.212"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Performance height reduction"
verification: {"measurement": "Reduce cave outline search CPU and temporary memory without changing any geometry or packed bytes"}
topic_plan: "self"
fast_check: "tests/test_cave_shell.py and tests/test_cave_shell_closed.py with tie, zero, signed zero, empty and distant samples"
deep_check: "Compare real unquantized positions, closed shells and complete cave_shell.bin bytes and measure step 7k and peak worker memory."
review: {"reviewer": "reviewcaves", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "9ad118704c09", "verdict": "land", "check": ["test_cave_shell.py", "test_cave_shell_closed.py"], "measured": "5 storeys, coordinate bytes equal, CPU 30.264 to 0.105 s, peak RSS 1233616 to 47460 KiB", "remaining": "Package comparison of complete shell bytes, openings, step 7k time and worker memory.", "source": "<storage>/topics/performance-laptop-1226/build/review-cave.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance height reduction"]
stage: "handed-over"
branch: "perf/213-1226@9ad118704c"
worktree: "mume3d-perf213-1226"
stage_note: "Both cave changes on one reviewed and pushed tip. Landing gate passed 34 modules in 47 s. Package to check step 7k output and timing."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance height reduction", "machine": "archalpha", "worktree": "mume3d-perf213-1226", "branch": "perf/213-1226@9ad118704c", "started": "2026-12-26T09:56:01Z"}
---

# BAKE.212 — Share and spatially limit nearest outline searches for cave floors and ceilings in step 7k
## Goal and scope

The user asked “Go on, study 1 and 2” in Performance on 2026-12-26. Item 2 was cave shells,
including spatial indexing and triangle grouping. This is the proposed outline search follow-up.

`bake/cave_shell/mesh.py:hollow` calls `drag` for floor and ceiling with identical plan points
and outline order. Share the nearest outline index and distance. Bound candidate work for large
storeys with bins covering the larger of the two displacement reaches. Coordinate with FEAT.754
(cave openings) and the cave geometry fixes before editing. Keep the existing geometry rules.

## Acceptance

- Preserve original outline order for equal distances, coordinates including signed zero, displacement
  arithmetic for each target, and empty and remote inputs. Preserve the effective reach of each target.
- Keep a simple direct path for small inputs. Check coincident points, clustered outlines, bin boundaries,
  negative coordinates and ties. Bound temporary arrays even with densely populated bins.
- Compare floor, ceiling, openings, seams, holes and folds, ordered triangles, packed file and cache
  dependencies. Report search CPU, per-worker peak memory and step 7k elapsed on matching inputs.

## Validation

Use tests/test_cave_shell.py and tests/test_cave_shell_closed.py. Include a direct reference
comparison and a boundary tie. Use tools/cave_shell_identity.py for the deep comparison.
Check a resumed run and a local edit.

## Decisions and evidence

The scratch prototype used the original distance formula with smaller dense batches of 256
instead of 4,096. Five unquantized inputs matched coordinate bytes at all tested bin widths.
The two searches took 6.73 CPU s, a shared dense search 3.24 s, and shared spatial search 0.103 s.
Goblin-town alone dropped from 659,136,156 to 3,856,107 distance evaluations. A small bear cave
was faster on the shared dense path. See `~/mume/storage/topics/performance-laptop-1226/study/cave/README.md`
on Arch for reproduction and the 251 additional cases. These are isolated timings.

## Handoff / resume

Study only. Confirm the direct path threshold and largest temporary array. Stable triangle
grouping saved only 4–5 CPU s over all reconstructed storeys and can wait. No full bake yet.

## Default dense batch and isolated memory measurement, 2026-12-26

In study/drag-real.py and drag-real.log the original production chunk of 4096 took 30.264 CPU s for five storeys in a fresh process, peak RSS 1,233,616 KiB. A separate process using shared bins and chunk 256 took 0.094 s and peaked at 46,808 KiB. Concatenated coordinate SHA-256 matched. The earlier smaller dense batch took 6.73 s so sizing alone is worth considering. One pair on a loaded machine, not a whole-worker RSS prediction or step wall time.

## Independent review 2026-12-26 · 9ad118704c09 · reviewcaves

- reviewer: reviewcaves
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: 9ad118704c09
- verdict: land
- check: test_cave_shell.py, test_cave_shell_closed.py
- measured: 5 storeys, coordinate bytes equal, CPU 30.264 to 0.105 s, peak RSS 1233616 to 47460 KiB
- remaining: Package comparison of complete shell bytes, openings, step 7k time and worker memory.
- source: <storage>/topics/performance-laptop-1226/build/review-cave.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Packed replay on the combined branch, 2026-12-26

On 9ad118704c, reran tiles_task with five saved real storeys (bear cave, Goblin-town, Moria, Old-mine and Troll Caves). All 49 packed tiles matched the reference cave_shell.bin and cached task results exactly, including triangle counts, folds and loose edges. Five resume and per-room tests also passed. Arch evidence in ~/mume/storage/topics/performance-laptop-1226/build/{cave-replay.run,resume.log,checkrim.log,outline.log}. Coordinator request 6c9d4393c446. The complete file, openings and whole-step time and memory remain package checks.
