---
id: "PERF.176"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A plant of each forbidden pattern turns the contract check red naming file, line and row"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tools/facts.py check; tests/test_fact_owners.py"
deep_check: "none: static rows; the release tour of PERF.18 catches what slips"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "9c9ab8682a92 2026-12-22"
landed_work: "6f7f8e80c692"
review: {"reviewer": "fresh reviewer aee8a0e7 (Claude Opus, xhigh, clean context, not the builder)", "model": "opus", "day": "2026-12-22", "sha": "6d45eed82bf9", "verdict": "land", "check": ["test_fact_owners.py"], "measured": "new makers caught before landing: 0 of 22 plants before (no rows on main), 22 of 22 after; main and set-up checkouts with store packs: 0 red (466 rows); facts check 48 s, as main's", "source": "<storage>/topics/shaders-1221/176-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "landed": "9c9ab8682a92 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.176 — Contracts keep shader compiles out of play: base materials only from MaterialLibrary, global pipeline features only from their owners
## Goal and scope

Request: the user, 2026-12-21 (brief of the Shaders track, <storage>/topics/shaders-1221/BRIEF.md): "warm up missing shaders and how to fix this once and for all. How to make sure this NEVER happens?"; the answer must hold for "a shader file, a material made in code, a mesh format and a feature nobody declared", proposal c "only MaterialLibrary and declared owners make materials (PERF.143)". Plan: <storage>/topics/shaders-1221/step1-plan.md, hand-over 1c; the adviser's attack step1-advice.md (A1, A3, A4, A7, Q5, section 6).
Outcome: two contract rows that go red on anything new that would compile a shader or re-queue every pipeline in play. (1) A base material (StandardMaterial3D, ORMMaterial3D) is made, and its feature flags written, only in MaterialLibrary: a new BaseMaterial3D combination compiles its shader on the render thread when first updated, drawn or not (Godot 4.7.2 material_storage.cpp:2423-2440, shader_rd.cpp:865-884), which no run-time guard can hide. Today's other sites are `known` and only shrink (PERF.143 empties them). (2) The switches of a global pipeline feature (MSAA, TAA and motion vectors, normal-roughness effects, SDFGI, glow and scaling on Mobile, probes and GI nodes, omni and spot shadows, subsurface scattering, the RenderingServer calls that clear every pipeline: soft shadow filter quality, decal and light projector filters, lightmap bicubic, material debanding; visibility_parent and FADE_DEPENDENCIES; instance_set_ignore_culling; PointMesh, trail meshes and TextMesh, which the warm-up never keys) only in their owners (GraphicsSettings, RenderScale, FeatureWarm, FeatureGroups), each switch mapped to a group FeatureWarm compiles before it shows (ADR 0478).
Exclusions: no change of looks; the per-node material copies themselves (PERF.143); the run-time counter and guard (PERF.18); the held set (PERF.126).
Depends on: none (parallel with PERF.126; docs/contracts/facts.json rows differ).
Constraints: ADR 0212 (one fact, one writer; `known` lists only shrink), ADR 0478, ADR 0271. No ratchet rises.

Fact and owner: new: render.base_materials (owner src/runtime/render/material_library.gd); new: render.global_features (owner src/runtime/render/feature_groups.gd); new: render.shader_sources (owner src/runtime/render/warm_materials.gd until PERF.126 lands; a second row for render.shader_files' fact, kept apart only so the two branches merge cleanly: whichever of PERF.126 and PERF.176 lands second folds its forbids into render.shader_files and deletes it; review r1 F7).

## Acceptance

- A plant of each forbidden pattern in a runtime script makes the contract check fail naming the file, line and row; removing it makes it pass.
- Today's sites outside the owners are listed as `known`, each with the ticket that removes it.
- The coverage table of the plan says plainly that new base material combinations are stopped only for new makers until PERF.143 ends.

## Validation

Fast: the facts contract check (tools/facts.py check, tests/test_fact_owners.py) with the two new rows; a plant per pattern shown red in the ticket. No Godot run needed.

## Decisions and evidence

- 2026-12-22, the lead (Shaders track) on the adviser's word: L3 as "MaterialLibrary's closed set", not "the maker declares warm_drawn()": an owner can declare and still build a combination it never declared. Global features: the full list of section 6 of step1-advice.md, read in the engine with file:line.

## Added scope 2026-12-22 (from PERF.126's review, F11)

The shader catalogue covers res://src only. Add forbid rows for: a .gdshader outside src/ and tools/ that the game loads; a Shader embedded as a sub-resource in a .tres/.tscn (no file the catalogue can see); and ShaderMaterial resources whose shader is not a catalogue file. tools/ shaders (house lab) stay allowed.

## Note 2026-12-22

2026-12-22 06:20, lead: worker READY @ 8d137a736e, then the lead's 6649d17f76 names the follow-ups PERF.200 (the sun's shadow switch) and PERF.201 (SubViewport MSAA, adviser A7) in the known entries. Three rows: render.base_materials, render.global_features, render.shader_sources (the F11 scope; its owner is warm_materials.gd until PERF.126 lands, then shader_catalogue.gd:files or folded into render.shader_files). tools/facts.py: a forbid may name files patterns over the tree, and allow patterns. The facts check takes 82 s on the busy test machine (main's checker 90 s on the same tree). Plants: 16 of 16 red, green once removed (<storage>/topics/shaders-1221/176-notes.md). The plan's coverage table names the three rows. Fresh review next.

## Evidence 2026-12-22 (branch perf/176-forbid-rows-1222 @ 6d45eed82b)

- Reviews: r1 fresh, high (<storage>/topics/shaders-1221/176-review-r1.md): LAND AFTER FIXES, F1-F10. r2 fresh, xhigh (<storage>/topics/shaders-1221/176-review-r2.md): HOLD until C1 (the scene forbid read gitignored store packs: 47 red in every set-up checkout), M1 (Sprite3D transparent), M2 (Light3D set_shadow, Viewport set_use_own_world_3d). All fixed in 6d45eed82b: `files` forbids read what git would commit (`git ls-files -co --exclude-standard`, a walk only outside a git work tree); on a set-up checkout of main with the packs, 47 red before, 0 after.
- Known: render.base_materials 15 files until PERF.143 and 9 label/sprite draw-flag writers until PERF.202; render.global_features figure_stage.gd and land_bind.gd until PERF.201 (MSAA, own world and environment), map_lighting.gd until PERF.200; render.shader_sources none.
- Plant tree (a clone of 6d45eed82b in a temporary folder, 23 plants): 22 red, each naming file, line and row; a plant in the gitignored assets/murals stays green; all green once removed:

```
render.base_materials: src/runtime/world/plant_a.gd line 4  (and plant_b, _t, _u, _c, _q; assets/plant_w.tscn line 3)
render.global_features: src/runtime/world/plant_d.gd line 4  (and plant_e, _s, _f, _g, _h, _r, _i, _j, _k, _l)
render.shader_sources: assets/plant_m.gdshader line 2; data/plant_n.tres line 3; src/runtime/world/plant_o.tscn line 3; src/runtime/world/plant_p.gd line 3
removed: no problem
```

- What text cannot stop is listed in the step-1 coverage table (<storage>/topics/shaders-1221/step1-plan.md, "Coverage"); the 1b tour (PERF.18) is the net for those.

## Independent review 2026-12-22 · 6d45eed82bf9 · fresh reviewer aee8a0e7 (Claude Opus, xhigh, clean context, not the builder)

- reviewer: fresh reviewer aee8a0e7 (Claude Opus, xhigh, clean context, not the builder)
- model: opus
- day: 2026-12-22
- sha: 6d45eed82bf9
- verdict: land
- check: test_fact_owners.py
- measured: new makers caught before landing: 0 of 22 plants before (no rows on main), 22 of 22 after; main and set-up checkouts with store packs: 0 red (466 rows); facts check 48 s, as main's
- source: <storage>/topics/shaders-1221/176-review-r2.md
- recorded_by: 6046e22c-8cfd-419c-b4c0-1a2dccc455f2

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
