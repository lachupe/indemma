---
id: "LEGACY-groundcover-never-reaches-the-world-surface-land"
kind: "feature"
status: "done"
priority: "P2"
area: "The weather session's open items"
legacy_id: "LEGACY-groundcover-never-reaches-the-world-surface-land"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6549-6552"
---

# GroundCover never reaches the world-surface land

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6549–6552

- **GroundCover never reaches the world-surface land** (`world_terrain.gdshader`). Snow, frost, ice
  and wet are laid on the rooms' floors (`terrain.gdshader`'s `cover`) and on props and roofs, but
  the land between and around the rooms reads no cover, so a snowed or rain-soaked room stands in
  dry, green land.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
