---
id: "PERF.187"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "Keep sky colours within rounding and reduce equivalent sky shading work."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Compare day, dusk and night sky response and shader compilation"
deep_check: "Measure full sky on integrated and discrete GPUs, run weather and renderer draws"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "in-progress"
branch: "perf/sky-reuse-1227"
worktree: "mume3d-sky-reuse-1227"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-sky-reuse-1227", "branch": "perf/sky-reuse-1227", "started": "2026-12-27T10:31:55Z"}
---

# PERF.187 — The sky works out the stars by day and its air twice a pixel for values the whole sky shares
## Goal and scope

Request: The user, 2026-12-22, verbatim, relayed by the session "Shader": "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." Found by the session "Shader code audit" (<storage>/topics/shader-audit-1222/findings.md, item 12).
Outcome: the sky shader skips the stars where their weight is 0 (by day, sky_dome.gdshaderinc:356 multiplies them by 0), and the
values of `air()` that are the same for the whole sky are worked out once (per frame, or as uniforms), not twice per pixel. The same
pictures.
Depends on: FEAT.723 (retires the volumetric clouds in the same include; start from main after it lands).
Constraints: no look change; a value moved to the CPU must give the same result within a pixel step (prove by pixel difference).

Fact and owner: SkyDome (src/runtime/render/sky_dome.gd) and its shader include.

## Acceptance

- Pixel difference 0 (or stated per channel if a CPU value rounds differently) of a day sky, a night sky with stars, and a dusk sky.
- Weak-chip and RTX ns per pixel of the sky before and after.

## Validation

Fast: shader_compile_smoke, weather_smoke. Deep: three sky pictures in the track's picture batch.

## Decisions and evidence

- 2026-12-22: filed from the audit by the Shaders track.

## Handoff / resume

Updated: 2026-12-22
Next action: a worker of the Shaders track.
Blockers / unverified: none
