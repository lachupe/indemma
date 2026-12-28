---
id: "PERF.288"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Equivalent terrain within float tolerance and fewer redundant samples, with paired compile timings"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke"
deep_check: "Compare GPU outputs, run Intel instruction gate and time cold shader compilation before and after"
landed: "a820698e925e 2026-12-28"
landed_work: "a820698e925e"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Performance neighbours"]
review: {"reviewer": "Codex GPT-6 /root/review288", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "a820698e925e", "verdict": "land", "check": ["shader_compile_smoke"], "measured": "Full far coverage 10 to 3 samples, 4 with atlas. 86 GPU comparisons max delta 0.000002608. Intel Mobile 5806/6000. Terrain paired compiler CPU +2.9% Mesa, +0.1% NVIDIA GL, +0.54% NVIDIA Vulkan. Saved Vulkan cache 18/18 hits. All three renderer draw tests passed.", "source": "storage/perf/land-reads-1227/review.md and results.md, preflight 2026-12-27, evidence hold lifted 2026-12-28. Forward+ 12 views reported within noise. Compatibility scene capture blocked on both revisions.", "landed": "a820698e925e 2026-12-28", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
closed: "2026-12-28"
---

# PERF.288 — Skip hidden land texture work and measure terrain shader compilation
## Goal and scope

User request 2026-12-27

Keep going. Do we really need all 65 texture reads for land? Simplify land and terrain floor without changing how they look too much. And can we measure how much faster shaders compile now? Build, test, land.

Outcome: Reduce unnecessary terrain reads and arithmetic. Measure compilation on matched inputs, distinguishing static sites, runtime samples and warm replay.
Depends on: da3e28cd31. Compare the earlier palette work separately.
Constraints: Preserve terrain transitions, weather, the atlas marsh mask and Compatibility. Keep the 6000 instruction gate.
Fact and owner: land shader contract PERF.216, LandMaterials.

## Acceptance

- Compare representative near and far, wet and dry and boundary inputs against the existing calculations on GPU.
- Report paired compiler timings with cache treatment, renderer limits and regressions.

## Validation

Intel instruction ceiling, shader_compile_smoke across renderers, paired GPU calculations, landing gate.

## Independent review 2026-12-27 · a820698e925e · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-27
- sha: a820698e925e
- verdict: land
- check: test_land_shader.py, shader_compile_smoke
- remaining: Paired compile timings; the Compatibility pictures
- source: <storage>/topics/performance-split-1227/review-small-four.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

Checks at a820698e92, 2026-12-27. Pictures on Forward+: 12 views (Bree 21 m, 150 m and eyes, Misty Mountains, meadow 13860, far 97570; dry and rain), all within the noise of two runs of main da3e28cd31. Instruction gate, run on arch because the rented machine has Mesa 25.2.8 and skips it: land Mobile 5806, land_lit Mobile 5606, land Compatibility 5626, limit 6000, Mesa 26.2.7, passed. Not compared: Compatibility pictures; the capture gets stuck at rooms_ready with the hook SideDraw on main as well as on the branch. Open: paired compile timings.

## Independent review 2026-12-28 · a820698e925e · Codex GPT-6 /root/review288

- reviewer: Codex GPT-6 /root/review288
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: a820698e925e
- verdict: land
- check: shader_compile_smoke
- measured: Full far coverage 10 to 3 samples, 4 with atlas. 86 GPU comparisons max delta 0.000002608. Intel Mobile 5806/6000. Terrain paired compiler CPU +2.9% Mesa, +0.1% NVIDIA GL, +0.54% NVIDIA Vulkan. Saved Vulkan cache 18/18 hits. All three renderer draw tests passed.
- source: storage/perf/land-reads-1227/review.md and results.md, preflight 2026-12-27, evidence hold lifted 2026-12-28. Forward+ 12 views reported within noise. Compatibility scene capture blocked on both revisions.
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac

## Note 2026-12-28

Compile time on arch 2026-12-28, Mesa 26.2.7, one core, 5 turns, da3e28cd31 against a820698e92, median cpu: land Mobile 0.59 to 0.60 s, land_lit Mobile 0.56 to 0.57 s, Compatibility 0.55 to 0.56 s. Instructions 5783 to 5806, 5569 to 5606, 5577 to 5626 (limit 6000). No compile-time gain; the cost is at the size of the spread. storage/topics/performance-split-1227/land-compile-pair.log
