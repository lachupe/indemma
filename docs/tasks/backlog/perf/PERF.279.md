---
id: "PERF.279"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "Equivalent palette outputs with one cover read and no new requests from omitted layouts"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke"
deep_check: "Compare old and new palette outputs, and test remaining draws against same-material controls on both Vulkan renderers"
review: {"reviewer": "Codex GPT-6 /root/review279", "model": "Codex GPT-6 high", "day": "2026-12-27", "sha": "7b4d27008b01", "verdict": "land", "check": ["shader_warmup_smoke"], "measured": "24/24 control groups active and all 31 additional draws quiet on Mobile and Forward+. Compatibility retained full set. 162/162 exact weather comparisons, 216/216 exact combined comparisons, gates passed.", "source": "storage/perf/palette-cover-1227/review.md and storage/perf/palette-noise-1227/results.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/palette-noise-1227@166db691656c96cc32945ab100faf9d8553504cb"
worktree: "mume3d-palette-cover-1227"
stage_note: "Joint branch includes PERF.276. 7/7 plus 12 modules, all three GPU draws, 216 exact comparisons, 124 omissions quiet. storage/perf/palette-noise-1227/results.md"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-palette-cover-1227", "branch": "perf/palette-noise-1227@166db691656c96cc32945ab100faf9d8553504cb", "started": "2026-12-27T20:18:42Z"}
---

# PERF.279 — Share palette snow and rain inputs and verify remaining replay candidates
## Goal and scope

Request from the user on 2026-12-27

Keep going. Simplify the palette shaders without changing how they look too much. Can we verify those remaining 31 combinations too? And look for the next most expensive shaders. Build, test, land.

Also explain to me - how are you simplifying the pipelines?

Outcome: Compute exposure once for palette shading and measure replay omissions against isolated controls.
Depends on: PERF.276.
Constraints: ADR 0478, 0561. Keep cold proof, feature filtering and independent rendering paths intact.
Fact and owner: render.palette_pbr (Palette.shade), start.held_kinds (ShaderWarmup.pick).

## Acceptance

- Preserve snow colour before luminance and rain on bare surfaces, including roof, indoor and out-of-map boundaries. Compare actual shader calculations.
- Challenge the 31 cases using the same material for potential representatives. Only share proven layouts in stamp-matched Vulkan replay.
- Rank the next candidates using the revised source.

## Validation

Shader compile and warmup smoke tests, numeric comparisons, Mobile and Forward+ probe, Compatibility coverage, landing gate.

## Independent review 2026-12-27 · 7b4d27008b01 · Codex GPT-6 /root/review279

- reviewer: Codex GPT-6 /root/review279
- model: Codex GPT-6 high
- day: 2026-12-27
- sha: 7b4d27008b01
- verdict: land
- check: shader_warmup_smoke
- measured: 24/24 control groups active and all 31 additional draws quiet on Mobile and Forward+. Compatibility retained full set. 162/162 exact weather comparisons, 216/216 exact combined comparisons, gates passed.
- source: storage/perf/palette-cover-1227/review.md and storage/perf/palette-noise-1227/results.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
