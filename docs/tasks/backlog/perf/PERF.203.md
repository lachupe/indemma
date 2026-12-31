---
id: "PERF.203"
kind: "perf"
status: "done"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke on the three renderers; tests/rock_floor_detail_smoke.gd"
deep_check: "weak-chip and RTX ns per pixel of the rock floor before and after (glbench, the audit's scripts); the 5615 picture pair for the user's look"
user_word: {"quote": "Close all, then", "day": "2026-12-31", "source": "session Performance tickets, answer to the question whether these fourteen may be closed", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# PERF.203 — Rock floor plates: the 3x3 Voronoi search is the rock's next cost on weak chips; measure, then make it cheaper
## Goal and scope

Request: the user, 2026-12-22, verbatim, relayed by the session "Shader": "55 noise calculations per pixel. Mmmm, may this be simplified or pre-calculated somehow?" and "make sure you eradicate silly, stupid, unnecessary and slow things out of our shaders. Make sure to analyse them from two perspectives - slow, minimal settings laptops and normal big desktops." Found by PERF.181's second review (<storage>/topics/shaders-1221/181-review-r2.md, L7): once PERF.181 reads the rock's noise from one prepared tile, the 3x3 Voronoi search for the rock plates (about 19 hashes a pixel, terrain_body.gdshaderinc rock_floor) is the largest rock cost. Weak chip, near/far: PERF.181 4.27/4.31 ns per pixel, grass 2.87, the same rock without the Voronoi 2.67 (<storage>/topics/shaders-1221/181-design.md). On a big desktop this is noise; on a weak laptop it is the next cut.
Outcome: measure the plates' share first, on the weak chip and the RTX. If it is worth it, make the plates cheaper without changing how they look, for example a smaller search where the jitter allows it or plate cells read from a prepared tile like PERF.181's.
Depends on: PERF.181 landed.
Constraints: the user's look at the 5615 pair for any visible change; one noise and hash (topic acceptance); ADR 0465 (at most 16 texture inputs).

Fact and owner: ground.rock_floor (tools/facts.py who rock_floor).

## Acceptance

- The plates' cost on the weak chip and the RTX is measured before any change, and the decision to change them or not is recorded with the numbers.
- If changed: the rock floor's ns per pixel on the weak chip drops, measured before and after; the 5615 pair goes to the user's look.

## Validation

Fast: shader_compile_smoke on the three renderers; tests/rock_floor_detail_smoke.gd. Deep: weak-chip and RTX ns per pixel of the rock floor before and after (glbench, the audit's scripts); the 5615 picture pair for the user's look.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from PERF.181's second review (L7). Measure first.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: measure after PERF.181 lands.
Blockers / unverified: none

## Closing reason 2026-12-31

Overtaken: 57efbfa3a1 removed the shader of the rock floor plates.

## Closed by the user, 2026-12-31

> Close all, then

Source: session Performance tickets, answer to the question whether these fourteen may be closed. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
