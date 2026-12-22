---
id: "P.6"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.6"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4760-4762"
closed: "2026-10-29"
---

# P.6 Hill relief on the GPU, or cached (B4)

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4760–4762

- **P.6 Hill relief on the GPU, or cached (B4)** (F M · U L · I M · C M). It is 2.3-4.1 ms of a
  hill room's roughly 9 ms. `MapTerrain.ground_at` walks every shaped room per lookup and must still
  agree with the result. The terrain shader is shared with the weather session.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
