---
id: "R.6"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "R.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5101-5107"
---

# R.6 Path rules

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5101–5107

- **R.6 Path rules** **SWITCHED ON 2026-10-03, 31b59145** (with the land re-baked; revert: `git revert 31b59145`; owed: the
  user's pictures on the laptop, archive: handovers/handover-2026-10-03/architecture.md (git tag docs-archive-2026-10-21)) (F H · U H · I H · C L) *user, 2026-10-02, through the coordinator*: exits to a room beside on
  another side, across 1-3 free cells, across a corner, or a river under a bridge are drawn as trodden paths or a
  channel, not lines. Design docs/path-rules.md. P1, the classifier, landed e60d9108 (behind ExitLines.use_paths, off).
  P2 floors, P3 land and P4 walker are under way; then P5 bake, P6 under-bridge, P8 steep paths and sideways climbs,
  then the switch with captures. P7, the placer, is done (the performance session). Owner: Architecture; the handover
  is archive: handovers/handover-2026-10-03/architecture.md (git tag docs-archive-2026-10-21).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17); P.16 decided 10-11
