---
id: "PERF.201"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
---

# PERF.201 — The figure and land SubViewports take MSAA from the anti-aliasing setting through GraphicsSettings, warmed under each value, and their own world and environment too
## Goal and scope

Request: the user, 2026-12-21 (brief of the Shaders track, <storage>/topics/shaders-1221/BRIEF.md): "warm up missing shaders and how to fix this once and for all. How to make sure this NEVER happens?". Found by PERF.176 (contract row render.global_features) and the step-1 adviser (<storage>/topics/shaders-1221/step1-advice.md, A7): src/runtime/render/figure_stage.gd and src/shared/map/land_bind.gd set `msaa_3d` on their own SubViewports, outside the global features' owners; a SubViewport's MSAA is part of every pipeline drawn into it, so a value nobody warmed compiles in play. Both also set `own_world_3d`: a SubViewport with another environment (or `use_hdr_2d`) than the root flips a Mobile global bit at its first render (adviser A4; PERF.176 review r1 F5, added to the row by its fix round). The row lists both as `known` with this ticket as their remover.
Outcome: the figure and land SubViewports take their MSAA from the project's anti-aliasing setting through GraphicsSettings, and FeatureWarm compiles their pipelines under each value the setting can take; their own world and environment are known to FeatureGroups and warmed before they first draw; both `known` entries are removed.
Depends on: PERF.176 (the row), PERF.126 (the held set) landed.
Constraints: ADR 0478, ADR 0212 (`known` lists only shrink). No change of looks at the default setting.

Fact and owner: render.global_features (owner src/runtime/render/feature_groups.gd).

## Acceptance

- figure_stage.gd and land_bind.gd no longer set msaa_3d themselves; the value comes from GraphicsSettings.
- Each anti-aliasing value the setting offers is warmed for these SubViewports before they draw.
- Their own world and environment (own_world_3d) compile nothing at their first render on Mobile: FeatureGroups holds the bits they flip and FeatureWarm sets them before Play.
- render.global_features has no `known` entry for the two files.

## Validation

Fast: tools/facts.py check; tests/test_fact_owners.py. Deep: a start under each anti-aliasing value shows no pipeline compile when a figure or the land bake first draws (the PERF.18 counter once it exists).

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the PERF.176 worker's report (<storage>/topics/shaders-1221/176-notes.md) and the adviser's A7.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker after PERF.126 and PERF.176 land.
Blockers / unverified: none
