---
id: "PERF.44"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.44 — impostors for the forest band and far trees, only if still needed (HLOD study, package 5)
Depends on: PERF.37-40 measured. Study: docs/perf/hlod-lod-study.md. Refines PERF.8.
## Goal and scope

Fangorn's instances hold 121 M triangles, 117 M of them over 60 units from the camera (the band 82 M, room trees 28.5 M);
mesh levels bring it to 2.8-7.3 M drawn. If after packages 1-4 the tour still shows trees past 120 units as the cost,
draw them as impostors (octahedral pictures baked per model). Otherwise close this.

## Acceptance

- A decision from the tour's numbers; if built, Fangorn map view primitives halved with the look unchanged at 120+ units.

## Validation

The tour on both machines.

## Handoff / resume

Updated: 2026-11-27
Implemented: nothing (study)
Next action: wait for PERF.37-40's numbers
