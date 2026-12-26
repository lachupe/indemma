---
id: "BAKE.211"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Less time and fewer bytes per land window with identical plane and surface output"}
topic_plan: "self"
fast_check: "tests/test_planes_tiles.py, tests/test_constraint_pieces.py and tests/test_planes_keep.py for direct, ahead and cold fallback paths"
deep_check: "Compare all tiles, metadata, read dependencies and a local edit against the same input and store. Measure step 5 elapsed and peak memory."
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
