---
id: "PERF.200"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Switching the sun's shadows on Mobile and Forward+ compiles no surface pipeline; on Compatibility graphics_settings_smoke shows the notice before the switch"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "test_fact_owners.py"
deep_check: "graphics_settings_smoke"
landed: "eca043cb2fcb 2026-12-26"
landed_work: "eca043cb2fcb"
implementers: ["Shader", "fbdd83b1-4529-51e6-b165-46e239402316"]
review: {"reviewer": "independent reviewer (fresh context)", "model": "opus", "day": "2026-12-26", "sha": "eca043cb2fcb", "verdict": "land", "check": ["graphics_settings_smoke"], "measured": "surface pipelines when the shadow is switched on: 0 before, 0 after; worst frame 7.3 ms Mobile, 13.6 ms Forward+", "source": "storage/topics/shaders-1221/200-207-review.md", "landed": "eca043cb2fcb 2026-12-26", "topic": {}, "recorded_by": "fbdd83b1-4529-51e6-b165-46e239402316"}
closed: "2026-12-26"
---

# PERF.200 — The sun's shadow switch moves into GraphicsSettings, as a FeatureGroups group that FeatureWarm compiles before it shows
## Goal and scope

Request: the user, 2026-12-21 (brief of the Shaders track, <storage>/topics/shaders-1221/BRIEF.md): "warm up missing shaders and how to fix this once and for all. How to make sure this NEVER happens?". Found by PERF.176 (contract row render.global_features): src/runtime/render/map_lighting.gd switches the sun's shadow itself (MapLighting.set_sun_shadows, live_shadows at start), outside the global features' owners; the row lists it as `known` with this ticket as its remover.
Outcome: the sun's shadow switch belongs to GraphicsSettings (the setting) and FeatureGroups (the group FeatureWarm compiles before the switch shows); MapLighting asks the owner instead of writing shadow_enabled itself, and the `known` entry is removed.
Depends on: PERF.176 (the row), PERF.126 (the held set) landed.
Constraints: ADR 0478 (a global feature is compiled before it shows), ADR 0212 (one fact, one writer; `known` lists only shrink). No change of looks.

Fact and owner: render.global_features (owner src/runtime/render/feature_groups.gd).

## Acceptance

- MapLighting no longer writes a light's shadow switch; the switch goes through GraphicsSettings and a FeatureGroups group that FeatureWarm compiles before it shows.
- render.global_features has no `known` entry for map_lighting.gd.
- The sun's shadows look as before in a start with shadows on and with shadows off (Forward+, Mobile, Compatibility).

## Validation

Fast: tools/facts.py check; tests/test_fact_owners.py; the feature probe (tools/feature_probe.gd --at=feature_warm). Deep: one start with shadows switched in play shows no new pipeline compile (the PERF.18 counter once it exists).

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the PERF.176 worker's report (<storage>/topics/shaders-1221/176-notes.md).

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker after PERF.126 and PERF.176 land.
Blockers / unverified: none

## The user asked for this 2026-12-24

The user: "Would it be possible to reapply shader warm-up after graphics settings change? When user actively changes them. Warn, run warmup." FeatureWarm does it for water, atmosphere, terrain lighting, ambient occlusion and reflections; this row is one of the two known gaps. Do PERF.200 and PERF.207 together, after PERF.216's land shader.

## Dependency taken from this record's own text, after the land shader, together with PERF.207 (2026-12-25)

Depends on: PERF.216

## Note 2026-12-26

Acceptance line 1 replaced 2026-12-26 by the Shaders track lead, after measuring (tools/feature_probe.gd, Mobile and Forward+, each way; logs storage/topics/shaders-1221/probe-200.log, probe-200b.log): the shadow switch asks only for background specialisations (100 on Mobile, 37 on Forward+; worst frame 7 and 14 ms), so it is not held by FeatureWarm and stays with MapLighting as an allowed owner. Compatibility compiles inside the frame: the game must say so before it switches. Its length is measured only on a software renderer (15 to 19 s), not on a real card.

## Independent review 2026-12-26 · e4ee93581431 · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: e4ee93581431
- verdict: land
- check: graphics_settings_smoke
- measured: switch on: 0 surface pipelines, 100 / 37 background specialisations, worst frame 7.3 / 13.6 ms (Mobile / Forward+)
- source: storage/topics/shaders-1221/200-207-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Independent review 2026-12-26 · e4ee93581431 · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: e4ee93581431
- verdict: land
- check: graphics_settings_smoke
- measured: surface pipelines when the shadow is switched on: 0 before, 0 after; worst frame 7.3 ms Mobile, 13.6 ms Forward+
- source: storage/topics/shaders-1221/200-207-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Independent review 2026-12-26 · eca043cb2fcb · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- model: opus
- day: 2026-12-26
- sha: eca043cb2fcb
- verdict: land
- check: graphics_settings_smoke
- measured: surface pipelines when the shadow is switched on: 0 before, 0 after; worst frame 7.3 ms Mobile, 13.6 ms Forward+
- source: storage/topics/shaders-1221/200-207-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316
