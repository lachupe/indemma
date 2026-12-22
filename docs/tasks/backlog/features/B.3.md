---
id: "B.3"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "B.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5255-5259"
closed: "2026-10-29"
---

# B.3 West first (second landing)

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5255–5259

- **B.3 West first (second landing)**: the block's outdoor rooms grown from the anchors along the exit graph
  (tools/pandora_grow.py, on main since 2026-10-07 with its drafts under data/overlays/drafts/ and archive: tasks/misty-block-outdoor/GROWN.md (git tag docs-archive-2026-10-21); the drafts are not shipped layers); needs
  R.6's path rules; open: the rock tower, the Small Crossing, two rooms stepped out of the trunk, the troll cave that
  turns into a portal; relief, bake and captures re-run on the final layout. The minimap keeps MMapper's grid (the
  user, 2026-10-03, as for NOC): only the 3D follows the grown layout.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the mountain block shipped (bakes 10-21..28)
