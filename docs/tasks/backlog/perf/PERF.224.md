---
id: "PERF.224"
kind: "perf"
status: "open"
priority: "P1"
track: "Hardening"
area: "perf"
renamed_from: []
owner: "prclaude fixer PERF.224"
verification: {"measurement": "Zero unowned drawable recipes, zero general pipeline misses or waits during play with trace coverage, separate specialization counts, startup time and peak memory"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "warm_kinds_smoke and census reject the missing second surface layout with and without walk data"
deep_check: "Serial cold and repeat-start route on Mobile and Forward+, GL first draws separately, settings and shared include change"
implementers: ["0b22ec7b-5b21-4fbe-b553-293dd3d0e1cc", "fd3f8700-6983-4595-add7-f464663f8830", "prclaude fixer PERF.224", "worker-fixer-PERF.224-0a5f1d81", "worker-fixer-PERF.224-ec1196e4"]
stage: "in-progress"
branch: "perf/shader-224-1226"
worktree: "mume3d-shader-224-1226"
assignment: {"session": "worker-fixer-PERF.224-0a5f1d81", "name": "prclaude fixer PERF.224", "machine": "archalpha", "worktree": "mume3d-shader-224-1226", "branch": "perf/shader-224-1226", "started": "2026-12-26T12:44:15Z"}
---

# PERF.224 — Prove warm-up coverage for each drawable surface recipe before play

## Goal and scope

The user, 2026-12-26, “We cannot find all shader combinations or shader receipies.” and “How to SECURELY find out the list of shaders to compile.” Priority one, aligned with Performance.

Make the shipped warm set reproducible from the actual producers. The player can enter a new place without waiting for its first pipeline. Preserve renderer selection, graphics features, the picture and the connection rules in ADRs 0477, 0478, 0536 and 0539. Performance owns cache writes and incremental stamps separately.

Fact and owner proposed for implementation · new: render.warm_recipe, the existing warm kinds census and ShaderWarmup. Recheck the registry before implementation.

## Acceptance

- With no walk input, enumerate reachable layouts from each catalogue and procedural producer. Record producer, generated material or shader, vertex layout, primitive, deformation, instance type, pass and relevant target/feature conditions. Include runtime replacements, next passes, overlays, fading, labels, particles and direct RenderingServer instances. Deduplicate after resolving the relevant renderer state.
- A fixture with two layouts of one material fails if the owner supplies only one. A walk cannot mask the failure. No unexplained wildcard formats or dropped dynamic shaders. Trace material-only observations to actual uses or show they never draw. Keep the fast check independent of today's map.
- On both Vulkan renderers compare real first-use general pipeline keys with completed warm keys in the same process. Zero unexplained misses and zero blocking waits in play. Report specialization requests, actual driver compilation where observable, canvas and mesh separately. Preserve the stricter track goal. Compatibility needs first-draw validation on real GL, separately.

## Validation

Extend warm_kinds_smoke and the census check with the two-layout negative case, runtime material swaps and a code-generated shader. After independent reviews, one serial cold and repeat-start batch with the same route and settings. Cover first view, Bree, caves, figures, loot, water, weather, lights, shadow and AA transitions. Report loading time and peak memory alongside misses. Repeat after changing a shared include. No live character needed.

## Decisions and evidence

At 9183736409 and b39b2e307a, data/render/warm_kinds.json has 361 rows. All 12 walk rows share materials with declared rows. tools/warm_kinds_census.gd:443 checks material alone. Eleven walk rows have format zero and shader_warmup.gd:706-728 guesses three common layouts. The remaining opening_dark row has format 17. MouthFrame.dark builds vertex + UV at mouth_frame.gd:235-241. OpeningDark.warm_drawn covers formats 9, 15 and 23. Three missed walks can expire the row. This proves an ownership gap. Whether a distinct GPU pipeline results depends on the shader input mask.

## Handoff / resume

2026-12-26 UTC · Investigation only. Start with the two-layout regression and owner generation. Source findings and measurement design are in the [shader plan](../../../plan/shader-track.md#priority-one-on-2026-12-26--compiling-during-play). No GPU run or player-facing change.

## Note 2026-12-26

7e1073d8ec (main merged): catalogue regenerated (361 to 362 kinds), an unowned material no longer leaves by age, the refused write is tested. Landing gate passed on this content, warm_kinds_smoke included. Open: a review of this last commit, producer enumeration, 11 material-only observations, the faded panel's arch uniforms, measurement.

## Note 2026-12-27

Claude coverage slice reviewed at f0662dc94a (fix/terrain-loop-1227) and sent to coordinator with FIX.1996. Generator on f735e44a6e, no walk, recorded 475 rows. 9 added and 1 removed versus earlier slice, 11 material-only rows retained, zero unmatched concrete walk layouts. All spatial shader files have a layout. warm_kinds_smoke passed 237 checks. See storage/perf/shader-resume-1227/coverage-resolution.md. Appearance change to faded arches excluded, preserved separately at 795304d2ac. Offline probe shader-material-route-1227 queued. Remains open for actual uses, renderer keys, GL, start and memory.

## Note 2026-12-27

At fede6dc596 both offline probes reached 11 targets. storage/perf/shader-resume-1227/review.md records Bree, Fornost, Moria plus three stale names replaced with room pairs in Havens, Rivendell and Weathertop. 1/4/5/6/8 attached on known layouts only. 7/9/10 retained, 2/3/11 unseen. 870 pieces disappeared before inspection. No observed use of a guessed layout. No removal or GPU claim. Check producers of the three unseen IDs and renderer keys.

## Note 2026-12-27

Coverage slice landed in c7a5ea6b09 via f0662dc94a. Final catalogue 479 rows including other branches. Gate warm_kinds_smoke passed 237 checks, existing dummy renderer null material during census piece.free at line 262. Still open for real renderer keys and fallback proof.
