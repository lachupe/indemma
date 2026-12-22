---
id: "FIX.103"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.103"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1375-1383"
closed: "2026-10-12"
---

# FIX.103 A kit wall stretched to a cliff face's height; lids lifted by a wall beside them; the low wall under a roofed neighbour's eaves

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1375–1383

- **FIX.103 A kit wall stretched to a cliff face's height; lids lifted by a wall beside them; the low wall under a
  roofed neighbour's eaves** *the mountains worker, 2026-10-08, at the head of the climb to the chasm's floor (60219
  south: six pieces 4.1 wide and 16.8 tall), with FIX.101's three leftovers; fixed the same day (branch walls; seen
  off screen, /home/aza/mume/captures-2026-10-08/walls/FIX103-*)*. Three rules:
  Fixed 2026-10-08 (branch walls): the stretch, lifted lids, the low wall under eaves; history in docs/history/todo-done-2026-10.md
    the wall of the room above. Seen at the chasm: a thin dark line shows between the wall's foot and the face's top.
    The line: the wall's foot stood exactly on the higher floor's line, where the face ends; it goes WALL_SINK (0.35)
    under it now, so the two overlap. Whether the line is gone could not be seen: the chasm is near black since the
    shaft's darkness landed.
