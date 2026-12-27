---
id: "PERF.273"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "Compare selected layers, road blends and rendering outputs against the original"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke"
deep_check: "Cave tie and road equivalence, landing gate"
review: {"reviewer": "Codex GPT-6 /root/review273", "model": "Codex GPT-6 high", "day": "2026-12-27", "sha": "66a4f41df422", "verdict": "land", "check": ["instance_surround_smoke"], "measured": "34/34 exact comparisons including ties, wet and oblique. RTX 5070 Ti selector 0.0716 to 0.0188 ns/pixel. Sixteen road strips mixed slope -28.6%, oblique +2.0% vs +37.6% rejected. All 3 renderer tests and 6/6 gate, 6 Python modules and 24 targeted assertions green.", "source": "storage/perf/soil-rock-1227/correction.md, final-times.txt, final-gate.log, python-final.log and results.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/soil-rock-1227@66a4f41df422fa981c7ad341903adb4bb5a3e4a8"
worktree: "mume3d-soil-rock-1227"
stage_note: "34/34 exact comparisons, landing gate 6/6 incl all renderers + 6 Python modules. Runtime only. Integration checkout must verify asset packs."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-soil-rock-1227", "branch": "perf/soil-rock-1227@66a4f41df422fa981c7ad341903adb4bb5a3e4a8", "started": "2026-12-27T17:20:33Z"}
---

# PERF.273 — Simplify road strips in frame soil and choose cave rock layers in one pass
## Goal and scope

Request: User 2026-12-27 “Keep going. Do we really need all 514 combinations? And work on simplifying frame soil and cave rock without changing how they look too much. Build, test, land.”
Outcome: Reduce fragment work without changing rock selection or soil blending. Audit actual replay tuple uniqueness.
Depends on: none. Independent of PERF.272.
Constraints: ADR 0465, 0478, 0536, 0539, 0561. Preserve coverage and texture budget.
Fact and owner: shell.surface (bake/cave_shell/tone.py:surface_of), render.palette_pbr (src/runtime/ground/palette.gd:shade). Readers only.

## Acceptance

- Cave picks identical layer IDs, weights and ties, including forced surfaces.
- Keep road order, boundaries, and sampling. Avoid work outside contributing pixels.
- Report distinct and potential redundant cases separately from proven renderer equivalence.

## Validation

shader_compile_smoke, test_shader_branch_sampling.py, test_shader_inputs.py, controlled equivalence measurements and landing gate.

## Decisions and evidence

Source ranking from storage/perf/replay-draw-1227/results.md. No visual redesign.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: base 049c22b380
Implemented: pending
Validation: pending
Next action: compare selections and samples
Blockers / unverified: Arch held for nb3, rented only

## Independent review 2026-12-27 · 66a4f41df422 · Codex GPT-6 /root/review273

- reviewer: Codex GPT-6 /root/review273
- model: Codex GPT-6 high
- day: 2026-12-27
- sha: 66a4f41df422
- verdict: land
- check: instance_surround_smoke
- measured: 34/34 exact comparisons including ties, wet and oblique. RTX 5070 Ti selector 0.0716 to 0.0188 ns/pixel. Sixteen road strips mixed slope -28.6%, oblique +2.0% vs +37.6% rejected. All 3 renderer tests and 6/6 gate, 6 Python modules and 24 targeted assertions green.
- source: storage/perf/soil-rock-1227/correction.md, final-times.txt, final-gate.log, python-final.log and results.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
