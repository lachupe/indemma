---
id: "LEGACY-map-areas-from-far-out-branch-map-areas-2026-10-11-not-seen-on-screen"
kind: "feature"
status: "done"
priority: "P2"
area: "interface"
legacy_id: "LEGACY-map-areas-from-far-out-branch-map-areas-2026-10-11-not-seen-on-screen"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4236-4239"
---

# Map areas from far out (branch map-areas, 2026-10-11, not seen on screen):

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4236–4239

- **Map areas from far out (branch map-areas, 2026-10-11, not seen on screen):** tint and outline of the cells near rooms
  from a third of the whole-map size out (CameraController.AREA_START_SHARE). Open: the tint's strength and line width
  wait for the user's eye; automatic model picks are not noted in the log yet (they are not the mob database's).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
