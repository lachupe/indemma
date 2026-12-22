---
id: "T.5"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5876-5877"
closed: "2026-10-29"
---

# T.5 `tests/session_live_smoke.gd` has never run

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5876–5877

- **T.5 `tests/session_live_smoke.gd` has never run** *live, screen*. It needs a live MMapper, a
  window and `--no-profile`.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
