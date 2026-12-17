---
id: "LEGACY-turn-on-the-land-aware-elevation-fixes"
kind: "feature"
status: "parked"
priority: "P3"
area: "Parked"
legacy_id: "LEGACY-turn-on-the-land-aware-elevation-fixes"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6909-6917"
---

# Turn on the land-aware elevation fixes

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6909–6917

- **Turn on the land-aware elevation fixes** (F H · C S) *user, 2026-09-30; after the user's map rework*. The fix for the
  29 rooms raised more than 7 and the 5 contradicted up/down pairs is in main behind
  `MapElevation.land_aware_fixes` (`src/world/map_elevation.gd`), off: the user reworks that area's map after
  the refactorings. Turn it on after that rework, together with a land pass lifting the cells under MUME's
  summits (the heightmap draws them in hollows, the root cause). On adra.xml, off/on: raised 773/793, raised
  more than 7 over their land 29/49, contradicted 5/0, wrong-way ways in groups left flat 34/0, pillars 1/1
  (Lofty Peak 119342); on, the chain 8668-8670 stands as a block with a face about 10 high on its low side.
  Details in the CHANGELOG entry "TODO 0.4" (section 0, "finish first", is otherwise done and gone).
