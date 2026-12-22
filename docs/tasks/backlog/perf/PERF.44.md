---
id: "PERF.44"
kind: "perf"
status: "superseded"
priority: "P3"
area: "perf"
renamed_from: []
closed: "2026-12-17"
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

Updated: 2026-12-10
Implemented: nothing (study)
Next action: proposed: close, answered by PERF.43 (`far.bias`: the far ring's meshes draw a coarser level outside the
window's square; a picture cannot be a mesh level and would be a second system; reopen only if M2 shows far trees over
about 0.3 M primitives at 8 pixels; design `<storage>/perf/hlod-1210/DESIGN.md` section 10)

## Decisions and evidence

Verdict 2026-12-06: parked; forest impostors not needed (laptop forest frames fine). The user, 2026-12-06 (verbatim): "The ones deemed or measured not to bring any performance boost maked as such and closed or marked as cancelled or so"

## Closed 2026-12-17 (oldest-ticket audit)

Superseded by PERF.43 (done; the far ring draws a coarser mesh level, `far.bias`), as the Handoff proposed; no tour shows far trees as the cost, and the user's 2026-12-06 rule closes measured-no-gain tickets. Reopen only on the Handoff's M2 condition.
