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
review: {"reviewer": "Claude Opus 5.6 f21a9b06 and 13095996 (test delta)", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "73460477fd", "verdict": "land", "check": ["weather_smoke", "shader_compile_smoke"], "measured": "Clear day integrated 2.1350 to 1.7439 ns/pixel, RTX 0.1055 to 0.0879. 44 pixels shifted one 8-bit step of 5242880.", "source": "storage/perf/sky-reuse-1227/review-exit.md carries 25ec32cbba to this tip. storage/perf/sky-reuse-1227/review.md, storage/perf/sky-reuse-1227/delta.md, storage/perf/sky-reuse-1227/results.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/sky-reuse-1227@73460477fd"
worktree: "mume3d-sky-reuse-1227"
stage_note: "Official PLEASE LAND request 6bebfc013c36 from Shaders, 7/7 gate, 23 Python modules, all three drawn renderer checks, simulated save shutdown clean isolated and shared. No holds. See storage/perf/sky-reuse-1227/results.md."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-sky-reuse-1227", "branch": "perf/sky-reuse-1227@73460477fd", "started": "2026-12-27T14:18:08Z"}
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

## Independent review 2026-12-27 · 73460477fd · Claude Opus 5.6 f21a9b06 and 13095996 (test delta)

- reviewer: Claude Opus 5.6 f21a9b06 and 13095996 (test delta)
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 73460477fd
- verdict: land
- check: weather_smoke, shader_compile_smoke
- measured: Clear day integrated 2.1350 to 1.7439 ns/pixel, RTX 0.1055 to 0.0879. 44 pixels shifted one 8-bit step of 5242880.
- source: storage/perf/sky-reuse-1227/review-exit.md carries 25ec32cbba to this tip. storage/perf/sky-reuse-1227/review.md, storage/perf/sky-reuse-1227/delta.md, storage/perf/sky-reuse-1227/results.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
