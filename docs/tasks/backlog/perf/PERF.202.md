---
id: "PERF.202"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tools/facts.py check; tests/test_fact_owners.py; tests/material_kinds_smoke.gd"
deep_check: "one start and walk past every label and sprite kind with a cold cache: no pipeline compile after the warm-up (the PERF.18 counter once it exists)"
---

# PERF.202 — Label3D and Sprite3D draw flags come from one owner whose looks the warm-up compiles
## Goal and scope

Request: the user, 2026-12-21 (brief of the Shaders track, <storage>/topics/shaders-1221/BRIEF.md): "warm up missing shaders and how to fix this once and for all. How to make sure this NEVER happens?". Found by PERF.176's fresh review (<storage>/topics/shaders-1221/176-review-r1.md, F4): SpriteBase3D and Label3D take their material from StandardMaterial3D.get_material_for_2d, keyed by shaded, transparency, double_sided, billboard, billboard_y, msdf, no_depth_test, fixed_size, texture_filter, alpha_antialiasing and texture_repeat, so each combination of these node properties picks its own pipeline. Today the files that write them (steady_label.gd, nameplate.gd, social_billboard.gd, creature_gallery.gd, place_label_view.gd, third_person_keys.gd, ground_items_view.gd and others the row lists) each choose their own combination; the warm-up keys only the combinations it meets (material kinds by properties).
Outcome: one owner names the label and sprite looks the game uses (each a fixed combination of those properties); every Label3D and Sprite3D takes a named look from it; the warm-up compiles every look before Play; the contract row render.base_materials lists none of these files as `known` any more.
Depends on: PERF.176 (the row and its `known` entries for these files), PERF.126 (the held set).
Constraints: ADR 0478 (nothing compiles in play), ADR 0212 (one fact, one writer; `known` lists only shrink). No change of looks: each named look is today's combination.

Fact and owner: render.base_materials (owner src/runtime/render/material_library.gd until a separate row for 2D-material looks is justified).

## Acceptance

- Every Label3D and Sprite3D draw-flag combination in the game comes from the owner's named looks; no other file writes those properties.
- The warm-up compiles each named look before Play (Forward+, Mobile, Compatibility).
- render.base_materials has no `known` entry left for a label or sprite file.
- Labels and sprites look as before.

## Validation

Fast: tools/facts.py check; tests/test_fact_owners.py; tests/material_kinds_smoke.gd. Deep: one start and a walk past every label and sprite kind with a cold cache: no pipeline compile after the warm-up (the PERF.18 counter once it exists).

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from PERF.176's review F4, option (a) taken: the row catches the node draw flags (the text cannot tell a node's property from a material's), and today's writers wait here.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: none
Validation: none
Next action: one worker after PERF.176 and PERF.126 land.
Blockers / unverified: the list of files comes from PERF.176's fix round.
