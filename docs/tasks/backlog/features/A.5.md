---
id: "A.5"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.5"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6483-6484"
closed: "2026-10-29"
---

# A.5 Model coverage and the smobs

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6483–6484

- **A.5 Model coverage and the smobs** (`docs/model-coverage.md`, rerun `tools/model_coverage.gd`): of 928 mobs and notables, 514 draw a model of their own kind, 174 a stand-in, 71 the townsfolk, 169 a silhouette; 35 of 50 models (all library bodies) play every main action, the 15 animals lack sleep, get up and a real knockdown; of the 35 smobs 7 are acceptable, 21 on stand-ins, 7 with nothing, each with a proposed body, size, tint and prop, and 21 mobs.json hand entries listed.
  **User, 2026-09-30:** use the proposed models (docs/model-coverage.md §3); see them in a demo mode (7.14).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
