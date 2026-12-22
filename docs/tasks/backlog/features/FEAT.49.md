---
id: "FEAT.49"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
legacy_id: "FEAT.49"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.49 — The bake's skirt: ease the land down to a miniature's footprint edge so no hillside rises over it
## Goal and scope

The user, 2026-10-16: "the miniature ... should respect the terrain when it's placed. Or reshape it". The world bake
(tools/world_bake.py) eases the land down to the edge of a miniature's footprint, one cell wide (a skirt), so that no hillside
rises over the miniature and its floor and the land meet at its edge. Not built: this record only keeps the ask.

Relevant: tools/world_bake.py (the areas and footprints it reads from found.json's `bake`), src/map/layout_land.gd (the land under
the rooms), FIX.217 (the found tool now searches way spots on the baked land: tools tools/found.gd, run again after the bake).

## Acceptance

- Around a miniature's footprint the baked land slopes to the footprint's floor height within one cell of its edge; no land stands
  higher than the miniature's floor over its footprint.
- Found pass 2 (the placement answers on the baked land) is run again after the bake and stays fresh.

## Validation

Not started.

## Decisions and evidence

The user's words above. The skirt changes the land the bake writes, so a found pass 2 follows it (tools/found_refresh.sh header).

## Handoff / resume

Updated: 2026-10-16 Europe/Madrid
Commit: see git log
Implemented: nothing (the record only)
Validation: none
Next action: design the skirt in the bake with the user's pictures of a miniature on a hillside
Blockers / unverified: none
Proposed TODO / changelog text: none
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; miniature rooms are rooms of the bake (FEAT.118 P2 landed)
