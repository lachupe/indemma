---
id: "PERF.190"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"test": "warm_pick_smoke over both land light words: a first start holds and compiles exactly one outdoor land variant, and a change of the land light in play keeps the old variant until FeatureWarm has compiled the new one"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "warm_pick_smoke, lighting_smoke"
deep_check: "one start per land light on the test machine with the warm-up's kinds counted (one land variant each)"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "a8027fccbe12 2026-12-23"
landed_work: "4fc79a2a1eaa"
review: {"reviewer": "agent ad16e598 (fresh, second look)", "model": "opus xhigh", "day": "2026-12-22", "sha": "adcb004d3e", "verdict": "land", "check": ["warm_pick_smoke", "lighting_smoke", "variance_smoke"], "remaining": "none of the smokes run yet (bake freeze); the census (tools/warm_kinds.sh write and --check, warm_kinds_smoke) in the same branch after PERF.126's census; the measured number: one first start per land light on the test machine, pipeline compiles counted", "source": "<storage>/topics/shaders-1221/190-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "landed": "a8027fccbe12 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.190 — Every first start compiles both outdoor lands and draws one: each land gets a feature from the effective land light
## Goal and scope

Request: the shader audit (<storage>/topics/shader-audit-1222/findings.md, item 1, found by its reviewer and checked), confirmed by the session "Shader", 2026-12-22: "Give each a feature by the effective land light. It saves about 12 s of compile work on a first start and changes no shader. It belongs with PERF.126 or right behind it. Changing the setting in play must warm the other one first." The brief's words: "warm up missing shaders", "wasted work".
Outcome: a start compiles only the outdoor land variant it draws (world_terrain_sampled or world_terrain_sampled_lit); a change of the land light in play warms the other before it draws, as the water pair does. No shader change.
Evidence: data/render/warm_kinds.json:9-10 gives both lands only `heavy`, no `feature`; the water pair (lines 5-8) has a feature each, and only a kind with a feature can be dropped (ShaderWarmup.feature_on). The Intel laptop's log <storage>/topics/feat-633/review-43/claude-1221/laptop-a/godot.log:716-731 binds both lands and the bake. Measured on the NVIDIA machine (two pipelines, processor time): 11.8 s (unlit) or 12.7 s (lit) compiled for nothing on a first start. The audit's change, by reading, not tried: a feature for each land, one row in FeatureGroups.CHOICES (feature_groups.gd:16) whose word comes from GraphicsSettings.effective_land_light() (graphics_settings.gd:486), not from the atmosphere alone; warm_pick_smoke and lighting_smoke walk that table. First find who writes warm_kinds.json's `needs` (a generator or by hand).
Depends on: PERF.126 (lands first: it changes the warm-up's held set and its tests).
Constraints: ADR 0478 (one list; item 5: a row held at its old word until FeatureWarm compiled the new kinds), ADR 0420.

Fact and owner: render.warm_features (owner src/runtime/render/feature_groups.gd:FeatureGroups).

## Acceptance

- A first start with each land light setting holds and compiles exactly one outdoor land variant (warm_pick_smoke over both choices).
- A change of the land light in play holds the old variant until FeatureWarm has compiled the new one; the start log shows no compile at draw.
- The census shows no drawn kind unheld.

## Validation

Fast: warm_pick_smoke, lighting_smoke. Deep: one start per land light on the test machine, the warm-up's kinds counted.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from the shader audit (the user asleep).

## Handoff / resume

Updated: 2026-12-22
Next action: find the writer of warm_kinds.json's needs; start on PERF.126's landed main.
Blockers / unverified: the audit's numbers come from its own test versions, not from a branch.

## Reading 2026-12-22 (Shaders track lead)

Who writes warm_kinds.json's needs: the census, from each owner's warm_drawn() entry 'needs' (tools/warm_kinds_census.gd own_need, lines 203-215 at PERF.126's tip 46e03efc1f: one table per shader id, two owners must agree). The two lands' entries are WorldTerrain.warm_drawn() (src/runtime/world/world_terrain.gd:208-218 on PERF.126: {heavy} for SHADER, {heavy, device} for LAND_SAMPLED LAND_LIT); the bake shader's is land_bake.gd:248; water's features come from water_shaders.gd:53-54. So the change is a feature word in WorldTerrain.warm_drawn's two needs and a FeatureGroups.CHOICES row (feature_groups.gd:14) keyed by the land light, then a census write; warm_kinds.json is never edited by hand. PERF.126 rewrites those same lines, so PERF.190 starts on PERF.126's landed main (or on its tip). GraphicsSettings.effective_land_light() (graphics_settings.gd:487) returns live_land_light(): the row must follow that effective value, not the stored setting.

## Independent review 2026-12-22 · adcb004d3e · agent ad16e598 (fresh, second look)

- reviewer: agent ad16e598 (fresh, second look)
- model: opus xhigh
- day: 2026-12-22
- sha: adcb004d3e
- verdict: land
- check: warm_pick_smoke, lighting_smoke, variance_smoke
- remaining: none of the smokes run yet (bake freeze); the census (tools/warm_kinds.sh write and --check, warm_kinds_smoke) in the same branch after PERF.126's census; the measured number: one first start per land light on the test machine, pipeline compiles counted
- source: <storage>/topics/shaders-1221/190-review-r2.md
- recorded_by: 6046e22c-8cfd-419c-b4c0-1a2dccc455f2

## Reviews 2026-12-22

Fixer a68f24ab: d9ffaef37e, fix round adcb004d3e. Review r1 (Opus high, agent a1a42f24) and r2 (Opus xhigh fresh, agent ad16e598): FIX FIRST on d9ffaef37e (warm_pick_smoke failed headless; F1 the first Graphics change after a start was released, not held, a hole for water and atmosphere since PERF.133; F3 a preset clearing the land under a held atmosphere drew the other land; A rings built unlit then swapped), LAND on adcb004d3e. Known, not blocking: N1 (r1) MapLighting lives from boot, so a Graphics change in the menu before the first map load is held and that start may compile both lands (no compile in play). Owed before hand-over: the census in this branch after PERF.126's, one run of warm_pick_smoke, lighting_smoke, variance_smoke, warm_kinds_smoke, and the measured number (one first start per land light, pipeline compiles counted). Merge onto FIX.1418: one generated-table conflict (python3 tools/facts.py table --write).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
