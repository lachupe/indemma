---
id: "PERF.42"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.42 — every drawn mesh has levels of detail (HLOD study, package 3)
Depends on: PERF.40. Study: docs/perf/hlod-lod-study.md.
## Goal and scope

Import levels are on for every model (generate_lods=true) and FarLevels makes levels where the kits copy meshes, yet
only 584 of 2,601 prop nodes at Bree and 527 of 994 in Fangorn have meshes with levels (scatter 1,094 of 1,966). Find
which paths draw meshes without levels (copies that skip FarLevels.with_levels(), pieces under TRIANGLES_LEAST, the
importer's early stop on Meshy meshes) and route them through it. A census line "drawn meshes over 200 triangles
without levels" as a ratchet to 0. Source models stay untouched (levels are index data only; mesh buffers are ~0.1 GB in all).

## Acceptance

- The census at 0; primitives in the map view down by the measured share; pictures at play distance unchanged.

## Validation

The study probe before and after; quick gate. No bake. Lands with PERF.41 as one code package.

## Handoff / resume

Updated: 2026-11-27
Implemented: nothing (study)
Next action: a per-path census of meshes without levels
