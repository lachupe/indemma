---
id: "PERF.195"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
---

# PERF.195 — The deep sea's fully transparent sheet pays the whole water shader: leave those squares out of the mesh
## Goal and scope

Request: the user, 2026-12-22, verbatim, relayed by the session "Shader": "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." Source: <storage>/topics/shader-audit-1222/findings.md ("Small ones", same picture by reading, not timed).
Outcome: squares of the water sheet that are fully transparent over the deep sea are not in the mesh; the same picture.
Evidence: src/runtime/world/water_reaches.gd:361 builds the sheet over the deep sea; water_reach_body:186-187 makes it fully transparent there, and every such pixel still pays the whole water shader.
Depends on: none.
Constraints: no look change (pixel difference 0 at a deep sea view and its shore).

Fact and owner: find the water sheet's owner with `tools/facts.py who water_reaches`.

## Acceptance

- Pixel difference 0 at a deep sea view and its shore.
- The sheet's triangle count over the deep sea, before and after.

## Validation

Fast: the water reaches' own tests. Deep: one deep sea view pair.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: read water_reaches.gd:361 and where alpha 0 is decided.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.
