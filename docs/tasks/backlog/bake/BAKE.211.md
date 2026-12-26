---
id: "BAKE.211"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Performance height reduction"
verification: {"measurement": "Less time and fewer bytes per land window with identical plane and surface output"}
topic_plan: "self"
fast_check: "tests/test_planes_tiles.py, tests/test_constraint_pieces.py and tests/test_planes_keep.py for direct, ahead and cold fallback paths"
deep_check: "Compare all tiles, metadata, read dependencies and a local edit against the same input and store. Measure step 5 elapsed and peak memory."
stage: "in-progress"
branch: "perf/211-1226"
worktree: "mume3d-perf211-1226"
stage_note: "User 2026-12-26 \u201cOh boy, go on\u201d on implementing BAKE.211 and BAKE.212 concurrently then BAKE.213. Focused Arch tests then package verification."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance height reduction", "machine": "archalpha", "worktree": "mume3d-perf211-1226", "branch": "perf/211-1226", "started": "2026-12-26T09:43:38Z"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance height reduction"]
review: {"reviewer": "reviewland", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "3c1ff469adc0", "verdict": "land", "check": ["test_constraint_pieces.py", "test_planes_tiles.py", "test_planes_keep.py", "test_planes_tile_keys.py"], "measured": "193 window builds CPU 80.951 to 45.627 s cold and 27.391 s preloaded. Mean serialized 5.35 to 2.07 MB. All 193 replay outcomes equal.", "remaining": "Package check complete files, reads, local dirty sets, cold and resumed step 5 timing, actual transfer volume and peak worker memory.", "source": "<storage>/topics/performance-laptop-1226/build/review211.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
---

# BAKE.211 — Prepare only the surface constraints the planes windows consume in step 5
## Goal and scope

The user asked “Go on, study 1 and 2” in Performance on 2026-12-26. Item 1 was land generation,
including preparing river geometry and room selections once. The study found a larger opportunity in
the surface calculations performed for each of the 193 planes windows. This is a proposed follow-up.

Keep the one constraint builder in `bake/surface/surface_bake.py`. Let
`bake/planes/planes_faces_stage.py:build_window` ask for just the fields consumed by
`planes_region.run`. Preserve the full surface solve, downstream outputs, tile reach and dependencies
(ADR 0467). Check coordination with BAKE.153 (land stages), BAKE.164 (joins) and BAKE.199 (workers).

## Acceptance

- Avoid constructing or sending the full tension grid for planes. Check whether final cut coverage,
  joins, lip cuts and their index entries can also be omitted. Keep room cuts through pair deduplication,
  portal faces, door areas and reports. Retain the ridge areas. Surface tiles still need the grid and cuts.
- Direct builds and windows made ahead must produce identical plane outputs, including portal geometry,
  water, cut edges, ordering and recorded reads. Preserve fallback for missing or stale data.
- Compare step 5 wall time and peak worker memory on the same cold and resumed inputs. Report the
  window bytes sent between processes and separate window work from whole-stage time.

## Validation

Use tests/test_planes_tiles.py, tests/test_constraint_pieces.py and tests/test_planes_keep.py.
Cover a portal, a ridge crossing the window edge, an overlapping neighbour and a local edit.
Replay all 193 tiles with and without ahead workers and check file bytes and the dirty set.

## Decisions and evidence

Arch evidence in `~/mume/storage/topics/performance-laptop-1226/study/land/study.md` and adjacent scripts.
At 9183736409 the original room and river idea matched 60,748 ordered selections and reduced sampled
window CPU by about 2.5%. In a separate comparison, omitting unused surface work reduced mean CPU
from 555.7 to 282.0 ms and mean serialized size from 5.62 to 2.27 MB on 14 windows. Retained fields
matched before and after transfer. Cropping the tension calculation alone matched every grid byte
for all 193 windows. Neither proves final tile parity.

## Handoff / resume

Study only. First prove the reduced set of fields through a real planes consumer. Compare any
reuse of the surface owner's cached constraints separately. No production change or package run yet.

## Additional experiment with surface pieces

`study/all-windows.py` and `study/all-summary.log` compare the existing constraint reader against
normal window construction on 193 real windows. The read-only snapshot was fresh and its SQLite
connection closed before use. The summed CPU for builds fell from 72.35 to 52.41 s, plus 0.58 s
one-time read. 182 of 193 improved. Each matching stamp reused one piece, including 80,452 of
92,108 corridors. Per-field hashes of all window-local state except timing matched. This measures
one process. The kept bytes total about 56 MB before dictionary overhead. Recheck peak and
copy-on-write memory, the owner's code freshness, input dependencies, and benefit on top of the
reduced path. Never inherit a live database connection into a worker.

## All 193 windows with both changes, 2026-12-26

Rotating order in study/combined-all.py, input af0d8d0028b4e3a7. Summed CPU 87.92 s original, 50.33 s planes only, 29.77 s planes only with fresh readback plus 0.81 s to preload. Combined was faster on all 193. Mean serialized sizes 5.35, 2.02 and 2.07 MB. Retained window fields and non-cut lookups matched directly and separately through pickle round trips against the corresponding baseline. The old local assignments (152 or 95 windows) account for 48.57 or 36.02 CPU seconds of savings. Dividing by six suggests 8 or 6 s as a scale, before preload, scheduling and changing the share made ahead. Never use as measured elapsed savings. See study/combined-summary.log and study/README.md. Prove through planes_region.run before landing.

## Implementation and real consumer comparison, 2026-12-26

At de424ffb12, Arch input af0d8d0028b4e3a7 and 20,956 planes (91fc995374e654e1). All 193 reports and results from planes_region.run matched by outcome_bytes hashes, old direct versus new through pickle transfer, 21,527,155 bytes. Used shipped terrain and water with default optional side facts in this harness. Across 193 windows retained fields and non-cut lookups matched the corresponding baseline directly and after transfer. Summed preparation CPU 80.951 s original, 45.627 s reduced, 27.391 s with preloaded pieces. Mean serialized 5.35 MB to 2.07 MB. The store was stale, so the full owner supplied fresh scratch pieces before timing. No preload or worker scheduling included. 95 focused and 104 contract tests passed including direct and forced ahead builds. Arch evidence under ~/mume/storage/topics/performance-laptop-1226/build/ in consumer-summary.log and land-summary.log. Package still to check full files, read dependencies and local invalidation, step 5 cold and resumed time and worker memory.

## Independent review 2026-12-26 · de424ffb129e · reviewland

- reviewer: reviewland
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: de424ffb129e
- verdict: land
- check: test_constraint_pieces.py, test_planes_tiles.py, test_planes_keep.py, test_planes_tile_keys.py
- measured: 193 window builds CPU 80.951 to 45.627 s cold and 27.391 s preloaded. Mean serialized 5.35 to 2.07 MB. All 193 replay outcomes equal.
- remaining: Package check complete files, reads, local dirty sets, cold and resumed step 5 timing, actual transfer volume and peak worker memory.
- source: <storage>/topics/performance-laptop-1226/build/review211.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Independent review 2026-12-26 · 3c1ff469adc0 · reviewland

- reviewer: reviewland
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: 3c1ff469adc0
- verdict: land
- check: test_constraint_pieces.py, test_planes_tiles.py, test_planes_keep.py, test_planes_tile_keys.py
- measured: 193 window builds CPU 80.951 to 45.627 s cold and 27.391 s preloaded. Mean serialized 5.35 to 2.07 MB. All 193 replay outcomes equal.
- remaining: Package check complete files, reads, local dirty sets, cold and resumed step 5 timing, actual transfer volume and peak worker memory.
- source: <storage>/topics/performance-laptop-1226/build/review211.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
