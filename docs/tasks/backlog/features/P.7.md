---
id: "P.7"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.7"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4763-4765"
closed: "2026-10-29"
---

# P.7 A smaller radius while running (B7)

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4763–4765

- **P.7 A smaller radius while running (B7)** (F H · U L · I M · C S) *user*. Radius 4 makes a step
  about 2.4 times cheaper and streaming about 3 times (54-70 ms against 170-217 ms per step), but
  shows less of the map.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
