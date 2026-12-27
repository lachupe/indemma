---
id: "PERF.276"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "No extra requests for coalesced cases on Forward+ or Mobile"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "Retained-first renderer challenge across the original 121 candidates and actual omissions"
review: {"reviewer": "Codex GPT-6 /root/review276", "model": "Codex GPT-6 high", "day": "2026-12-27", "sha": "de0672178916", "verdict": "land", "check": ["shader_warmup_smoke"], "measured": "514 to 424 warm draws. All 121 old candidates and 3 additional omissions gave zero requests on both Vulkan renderers, 393 positive controls each. Compatibility kept all 517, zero skips. Arch 6/6 uncached plus 12 Python modules.", "source": "storage/perf/replay-keys-1227/review.md and storage/perf/replay-keys-1227/results.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/replay-keys-1227@de067217891638e75406887d156c98db83e910c0"
worktree: "mume3d-replay-keys-1227"
stage_note: "Vulkan replay 514 to 424. Arch 6/6 uncached plus 12 Python modules, 517 cases on each of three renderers. storage/perf/replay-keys-1227/results.md"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-replay-keys-1227", "branch": "perf/replay-keys-1227@de067217891638e75406887d156c98db83e910c0", "started": "2026-12-27T18:25:25Z"}
---

# PERF.276 — Verify and coalesce redundant overlay pipeline replay by renderer
## Goal and scope

Request: User 2026-12-27 “Keep going. Verify those 121 combinations across renderers and remove what we don't need. Start with hover outlines and ice overlays. And look for the next most expensive shaders to simplify. Build, test, land.”
Outcome: Reduce verified equivalent material and vertex layout combinations in background replay. Check next shader candidates.
Depends on: PERF.272 and PERF.273 timing evidence. No requirement to merge their code.
Constraints: ADR 0478, 0536, 0539, 0561. Preserve exact catalogue, cold and partial proof. Compatibility has no pipeline replay.
Fact and owner: start.held_kinds, ShaderWarmup.pick. Preserve full selected set before warm verdict.

## Acceptance

- Draw the retained cases first, challenge with all omitted layouts on both RenderingDevice renderers including both opacity stages. Report Compatibility separately.
- Unknown shaders, absent representatives and different primitive types stay covered. Cold proof does not credit undrawn cases.

## Validation

shader_warmup_smoke, shader_compile_smoke, GPU challenge of prior 121 and final omissions, landing gate.

## Decisions and evidence

The previous Mobile experiment counted quiet windows, not proof of equivalence. Start with the hover and ice family. Keep unverified paths.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: base e741f3eda2
Implemented: pending
Validation: pending
Next action: measure challenges
Blockers / unverified: release has slot priority

## Independent review 2026-12-27 · de0672178916 · Codex GPT-6 /root/review276

- reviewer: Codex GPT-6 /root/review276
- model: Codex GPT-6 high
- day: 2026-12-27
- sha: de0672178916
- verdict: land
- check: shader_warmup_smoke
- measured: 514 to 424 warm draws. All 121 old candidates and 3 additional omissions gave zero requests on both Vulkan renderers, 393 positive controls each. Compatibility kept all 517, zero skips. Arch 6/6 uncached plus 12 Python modules.
- source: storage/perf/replay-keys-1227/review.md and storage/perf/replay-keys-1227/results.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
