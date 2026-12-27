---
id: "PERF.261"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce terrain work on like inputs, keep Mobile below 6000 instructions and preserve near land appearance."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Mesa Intel land variants and test_land_shader.py"
deep_check: "Compare original and candidate colours and slopes, mixed terrain and road edges, and compile all renderers."
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
landed: "71c06ae5b612 2026-12-27"
landed_work: "007c9877583a"
checked: {"measurement": {"condition": "Reduce terrain work on like inputs, keep Mobile below 6000 instructions and preserve near land appearance.", "landed": "71c06ae5b612 2026-12-27", "evidence": "Landed c7a5ea6b09..049c22b380 source identical to tested 007c987758. RTX 3060 Ti isolated near pass Mobile 14.52 to 12.77 us across 37 tiles x 6 scales. Intel Mobile 5757 to 5724 instructions. No eight-bit colour difference in 49545216 comparisons. See storage/perf/near-terrain-1227/results.md, ab3.log, spread/ab3.log, rounded.log and spread/rounded.log."}}
review: {"reviewer": "worker-reviewer-PERF.261-4d98d8e7", "model": "Claude Opus 5.6", "day": "2026-12-27", "scope": "b1913bbe32d0fcbda18740577ac416aa32db4836a11877157000aaa9aa290452", "sha": "71c06ae5b612", "verdict": "land", "landed": "71c06ae5b612 2026-12-27", "check": ["shader_compile_smoke", "test_land_shader.py"], "topic": {"topic-1": "Preserve the approved land appearance across renderers, including roads, wet areas and rock faces.", "topic-2": "Measure equivalent inputs, preserve the 6000 instruction ceiling and keep startup rules unchanged."}, "recorded_by": "worker-reviewer-PERF.261-4d98d8e7", "checks": {"ticket-1": ["pass", "Judged the joint tip 007c987758 as landed in 049c22b380: git gives the same tree for src/runtime/world/shaders (68a39bfe06) and src/shared/world/shaders (6851ce630b) at both. land_near.gdshaderinc reads one spot quadrant per four weights, skips the ground blend at bare == 1.0 and shares the hills, crowns, grit and m1 reads. compile.log, Mesa 26.2.7: Mobile 5757 to 5724 instructions, 109 to 108 sends, 72 to 69 spills, 125 to 118 fills, under the 6000 gate. rounded.log and spread/rounded.log: 0 rounded 8-bit colour or wetness differences in 49545216 comparisons."], "ticket-2": ["pass", "Diff read line by line: spot palette order, early break and ground layer order are unchanged, shares holds the quadrant of k before every continue, moved reads keep explicit gradients or textureLod, and the fwidth in ways stands before its exits. The far exit applies only to marked ways, under the same 3.1 condition, and writes nothing. Isolated runs cover slopes 0 to 1.4 around elevation -4.6 and 211036 plus 360998 road pixels per renderer source. c7a5ea6b09..007c987758 changes two shader files only, and no bake, warm-up or startup file changed in the whole landed batch."], "topic-1": ["pass", "Slice boundary: the near land function and the Compatibility mip estimate of the distant tree. Near land outputs for all three renderer sources have no rounded 8-bit difference with road and wet pixels (18708 and 18367 per source) and steep rock present, largest float difference 4.47e-08 (rounded.log, spread/rounded.log). Run as isolated OpenGL on one RTX 3060 Ti. No whole-scene pictures were compared, and the rest of the topic's appearance work is outside this ticket."], "topic-2": ["pass", "Before and after ran on the same tiles, tables and generated inputs in alternating order. I expanded c7a5ea6b09 and 049c22b380 again: all six GLSL texts are byte-identical to the measured ones. Mobile is 5724 instructions, below 6000. No startup or warm-up file changed. Boundary: laptop, whole-frame and startup times were not measured here."], "fast_check": ["pass", "landtests.log: test_land_shader.py ran 6 tests OK with none skipped, Mesa 26.2.7, land Mobile 5724, land_lit Mobile 5495, land Compatibility 5482. The landing gate nr0935 did not select this module. The result still holds because land shader sources are the same in 71c06ae5b6, 007c987758 and 049c22b380."], "deep_check": ["pass", "Colours, slopes, bump, road and wetness outputs compared on 37 spread tiles and 5 road-heavy mixed tiles at 6 scales: 48 float differences, none after 8-bit rounding, while negative.log shows the comparison catches a wrong channel (80702 changed pixels). Drawn compiles: shader_compile_smoke@forward_plus and @mobile 182 checks on 81 shaders at 71c06ae5b6, @gl_compatibility 177 checks on 76 shaders with the 007c987758 tree fix (renderers/, fixed/). Compatibility failed at 71c06ae5b6 on the tree shader. The tree fix leaves the Forward+ and Mobile branch as it was. The landing gate's own smoke was headless and parsed only."], "measurement": ["pass", "Recomputed from the raw queries, RTX 3060 Ti isolated near pass, mean of 222 spread cases: Compatibility 14.13 to 12.47 us (-11.7%), Mobile 14.52 to 12.77 us (-12.1%), Forward+ lit 14.53 to 12.78 us (-12.1%). 30 road cases: 24.32 to 21.12, 22.48 to 19.45 and 22.48 to 19.45 us (-13.2 to -13.5%). Faster in 207, 218 and 218 of 222 spread cases and 30 of 30 road cases. Mobile 5724 instructions. No 8-bit output difference. Not a frame time or a laptop number."], "regression": ["pass", "Highest risks: a stale spot quadrant, a skipped ground value leaking into partial rock, a derivative after a divergent exit, and lost road joins. The code excludes each: the quadrant reloads at every fourth k, the skip needs bare exactly 1.0 where ground weight is 0, turn is computed before the exits, and both roads of a join use the same grit sample as before. Callers of land_near keep its signature. test_land_shader.py guards inputs, loops, implicit reads and size, and shader_compile_smoke guards compilation. No repository test would fail if the repeated reads returned, so the measured number is the proof. The tree estimate changed 5 of 2594328 cutoff samples against the native query (atlas.log). Known cost: one extra noise read on full cliffs away from roads."]}}
stage: "live"
stage_note: "Missing to close: a review of what landed (1 commit(s) with changes after the judged 71c06ae5b612)"
---

# PERF.261 — Simplify near terrain material and road work while preserving the approved land
## Goal and scope

User on 2026-12-27 · “Go ahead. Coordinate with Performance on the freeze. 
Work yourself on simplifying nearby terrain calculations without changing how it looks. Or at least not too much changing
Build, test, land.”

## Acceptance

- Reduce repeated samples or arithmetic on near terrain with a measured compiler comparison. Keep the approved picture and the 6000 instruction gate.
- Preserve layer order, gradient filtering, road joins, slopes, negative elevations and all renderer paths. No bake or startup pacing change.

## Validation

Compare Mesa Intel variants, test_land_shader.py and shader_compile_smoke. Compare original and candidate pixels across material blends, rocks and ways.

## Decisions and evidence

ADR 0553. Reference c7a5ea6b09. Performance owns the freeze investigation on board request 1164d16c6a9a.

## Handoff / resume

Measure alternatives on the same compiler.

## Note 2026-12-27

At 71c06ae5b6 isolated GPU spread 37 tiles, 6 scales and three source variants: -11.7% to -12.1%, five road tiles -13.2% to -13.5%, no 8-bit colour differences. Intel 5757 to 5724 instructions. Full timings and caveats storage/perf/near-terrain-1227/results.md. No claim for compile, laptop or whole frames.

## Independent review 2026-12-27 · 71c06ae5b6 · Independent Claude Opus 5b0332cf

- reviewer: Independent Claude Opus 5b0332cf
- model: Claude Opus 5.6 high
- day: 2026-12-27
- sha: 71c06ae5b6
- verdict: land
- check: test_land_shader.py, shader_compile_smoke
- measured: Near terrain RTX 3060 Ti isolated GPU mean Mobile 14.52 to 12.77 us across 37 tiles and 6 scales. No 8-bit colour changes. Intel 5757 to 5724 instructions. Draws passed all three renderer families including Compatibility after FIX.2032. Gate 2/2.
- source: storage/perf/near-terrain-1227/review.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac

## Independent review 2026-12-27 · 71c06ae5b612 2026-12-27 · Claude Opus 5.6 · worker-reviewer-PERF.261-4d98d8e7

- ticket-1 pass · Judged the joint tip 007c987758 as landed in 049c22b380: git gives the same tree for src/runtime/world/shaders (68a39bfe06) and src/shared/world/shaders (6851ce630b) at both. land_near.gdshaderinc reads one spot quadrant per four weights, skips the ground blend at bare == 1.0 and shares the hills, crowns, grit and m1 reads. compile.log, Mesa 26.2.7: Mobile 5757 to 5724 instructions, 109 to 108 sends, 72 to 69 spills, 125 to 118 fills, under the 6000 gate. rounded.log and spread/rounded.log: 0 rounded 8-bit colour or wetness differences in 49545216 comparisons.
- ticket-2 pass · Diff read line by line: spot palette order, early break and ground layer order are unchanged, shares holds the quadrant of k before every continue, moved reads keep explicit gradients or textureLod, and the fwidth in ways stands before its exits. The far exit applies only to marked ways, under the same 3.1 condition, and writes nothing. Isolated runs cover slopes 0 to 1.4 around elevation -4.6 and 211036 plus 360998 road pixels per renderer source. c7a5ea6b09..007c987758 changes two shader files only, and no bake, warm-up or startup file changed in the whole landed batch.
- topic-1 pass · Slice boundary: the near land function and the Compatibility mip estimate of the distant tree. Near land outputs for all three renderer sources have no rounded 8-bit difference with road and wet pixels (18708 and 18367 per source) and steep rock present, largest float difference 4.47e-08 (rounded.log, spread/rounded.log). Run as isolated OpenGL on one RTX 3060 Ti. No whole-scene pictures were compared, and the rest of the topic's appearance work is outside this ticket.
- topic-2 pass · Before and after ran on the same tiles, tables and generated inputs in alternating order. I expanded c7a5ea6b09 and 049c22b380 again: all six GLSL texts are byte-identical to the measured ones. Mobile is 5724 instructions, below 6000. No startup or warm-up file changed. Boundary: laptop, whole-frame and startup times were not measured here.
- fast_check pass · landtests.log: test_land_shader.py ran 6 tests OK with none skipped, Mesa 26.2.7, land Mobile 5724, land_lit Mobile 5495, land Compatibility 5482. The landing gate nr0935 did not select this module. The result still holds because land shader sources are the same in 71c06ae5b6, 007c987758 and 049c22b380.
- deep_check pass · Colours, slopes, bump, road and wetness outputs compared on 37 spread tiles and 5 road-heavy mixed tiles at 6 scales: 48 float differences, none after 8-bit rounding, while negative.log shows the comparison catches a wrong channel (80702 changed pixels). Drawn compiles: shader_compile_smoke@forward_plus and @mobile 182 checks on 81 shaders at 71c06ae5b6, @gl_compatibility 177 checks on 76 shaders with the 007c987758 tree fix (renderers/, fixed/). Compatibility failed at 71c06ae5b6 on the tree shader. The tree fix leaves the Forward+ and Mobile branch as it was. The landing gate's own smoke was headless and parsed only.
- measurement pass · Recomputed from the raw queries, RTX 3060 Ti isolated near pass, mean of 222 spread cases: Compatibility 14.13 to 12.47 us (-11.7%), Mobile 14.52 to 12.77 us (-12.1%), Forward+ lit 14.53 to 12.78 us (-12.1%). 30 road cases: 24.32 to 21.12, 22.48 to 19.45 and 22.48 to 19.45 us (-13.2 to -13.5%). Faster in 207, 218 and 218 of 222 spread cases and 30 of 30 road cases. Mobile 5724 instructions. No 8-bit output difference. Not a frame time or a laptop number.
- regression pass · Highest risks: a stale spot quadrant, a skipped ground value leaking into partial rock, a derivative after a divergent exit, and lost road joins. The code excludes each: the quadrant reloads at every fourth k, the skip needs bare exactly 1.0 where ground weight is 0, turn is computed before the exits, and both roads of a join use the same grit sample as before. Callers of land_near keep its signature. test_land_shader.py guards inputs, loops, implicit reads and size, and shader_compile_smoke guards compilation. No repository test would fail if the repeated reads returned, so the measured number is the proof. The tree estimate changed 5 of 2594328 cutoff samples against the native query (atlas.log). Known cost: one extra noise read on full cliffs away from roads.
