---
id: "T.2"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.2"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5867-5871"
closed: "2026-10-29"
---

# T.2 Shader errors in the tiers

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5867–5871

- **T.2 Shader errors in the tiers**: `tests/shader_compile_smoke.gd` (2026-09-30) checks the language headless and
  compiles every shader under xvfb in each renderer (its header has both commands). Done 2026-10-01 (CHANGELOG "A
  cold-cache run and the GPU shader compile in the capture tier"): `tests/run_all.sh --tier=capture` makes both xvfb
  runs (`shader_compile_smoke@forward_plus`, `@gl_compatibility` in `tests/tiers.txt`). Left: nothing runs the capture
  tier by itself (tools/land.sh runs the fast tier only), so a shader change still wants it run by hand.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
