---
id: "T.17e"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.17e"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5861-5865"
closed: "2026-10-29"
---

# T.17e The twelve slowest map tests

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5861–5865

  - **T.17e The twelve slowest map tests** (measure 7, M, one at a time): a sample per landing, the full sweep under a
    tiers.txt variant for the nightly run. `instance_cache_smoke` is fixed (7b3c6f8f; 513-529 s on the desktop, its
    own limit of 1200 s).
  - Question for the user: under the `balanced` profile three Godots at once ran at 67 °C; whether to try 4 in the
    limit file.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
