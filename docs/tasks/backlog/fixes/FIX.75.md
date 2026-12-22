---
id: "FIX.75"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.75"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1749-1758"
closed: "2026-10-12"
---

# FIX.75 Roofs drawn with an offset from their walls

## Current triage

Lid horizontal-offset cause fixed 2026-10-04; 2026-10-08 measurements report none off. Separate height fault is MAPEDIT.14.

Evidence: ["TODO.md:1749", "tests/roof_fit.gd cited by TODO"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1749–1758

- **FIX.75 Roofs drawn with an offset from their walls** (F H · U H · I M · C S) *the user, screenshot 2026-10-04 at the
  Fish Quay (#1723, Grey Havens)*: "The roof is drawn with a strange offset". Several house roofs round the quay stand
  shifted from the walls under them (overhanging one side, short of the other). Likely where the roof lid of a building
  (MapBuildings / MapRoof, the lid over a group of roofed rooms) is computed from rooms whose drawn rectangles differ from
  their cells (hand positions, half cells, squeezed rooms) or from a building's member list that includes a moved room.
  Measure headless, for every building with a lid in the towns, the lid's rectangle against the union of its rooms'
  drawn rectangles, list the misfits per town, and fix the cause (both ways).
  **Done 2026-10-04 (branch fix75-roofs, look unseen):** the window stood each lid at its anchor room's drawn middle
  while MapRoof lays it cell by cell from the anchor's cell, so a room a quarter cell off its cell took the lid with it.
  Now MapWindow.lid_transform() stands it on its cells; lids measured 2026-10-08 (roof_fit.gd), none off; the heights were the fault: MAPEDIT.14; history in docs/history/todo-done-2026-10.md
