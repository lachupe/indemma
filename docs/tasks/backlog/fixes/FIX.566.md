---
id: "FIX.566"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.566 — The land under a portal piece standing between two rooms goes transparent (the farm by Fallow Fields 117421/117432)
## Goal and scope

The user, 2026-11-17, at the farm by Fallow Fields 117432 (MAPEDIT.836): "the ground is failing - goes transparent in the world hosting the instance icon". The farm's one piece (Village_Hamlet_Two_Entrances, a cell across) stands on the line between Farm Track 117421 (216,-64) and Fallow Fields 117432 (217,-64), half in each room's cell; the land under or round it reads see-through. The same piece position was kept by MAPEDIT.836's 2026-11-19 merge, so the defect is expected to remain.

## Acceptance

- The land round and under a portal piece that straddles two world rooms is solid ground, seen from both rooms and from above.

## Validation

A preview capture of 117432 and 117421 (play and wide views) after the next bake; quick gate.

## Decisions and evidence

Filed 2026-11-19 by pack-1119 helper C3 from MAPEDIT.836; no existing FIX found (task_index find: transparent, ground under, see-through: FIX.507 is a water reach's sheet, a different case).

## Handoff / resume

Updated: 2026-11-19 (filed by pack-1119 helper C3)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: a picture of the place to see which layer is missing (land cut for the piece's footprint, or a ground plate)
Blockers / unverified: none

## Fix 2026-11-22 (branch fix/broken-ground, hand-over; the user's look pending)

Cause: an entrance set between two rooms of the world (a portal piece on the line between two cells) has a footprint the land
owns (GroundEdges.land_owns_foot(): the land draws its cells, the rooms there too), so GroundDiscovery.foot_rule() cuts nothing
for it; but GroundTextures.update_detail() marked every cell of a hidden space in the detail mask regardless, and the land's
shader gave way there (built_in_detail()), with nothing else drawing a floor: the sky showed as a flat dark square. 13 such
footprints, 26 cells on adra (space:ruins-under-the-bluff over 12216, space:farm-track over 117432, space:hidden-path-2 over 104782, space:lorien, space:the-troll-caves, ...). Fix: update_detail() skips a footprint the land owns. Test: horizon_smoke
check_owned_footprint_no_hole() (every such footprint, seen from each room of its cells; red without the fix at
space:the-troll-caves). Pictures (off screen, arch): before `storage/tmp/brokenground/a5/f117432.png`, after
`storage/tmp/brokenground/dark2/e117432.png` (117432 draws its ground whole). Runtime only, no bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The land round the farm piece by Fallow Fields is solid now (no see-through hole), but grass blades grow up through the piece's tiled floor: the ground scatter is not cut from its footprint.

Look at: 117421-close, the farm piece east of the player

Pictures:
- <storage>/tmp/shots-ef78-b1/FIX.566/117421-play-north.png
- <storage>/tmp/shots-ef78-b1/FIX.566/117421-play-south.png
- <storage>/tmp/shots-ef78-b1/FIX.566/117421-overview.png
- <storage>/tmp/shots-ef78-b1/FIX.566/117421-close.png

## Fix 2026-11-22 (branch fix/ground-2, hand-over; the user's look pending)

The hole is gone since fix/broken-ground; the grass through the farm piece's floor was the land's cover (CoverClutter): a cell holding
rooms the land draws counted as open, so the cover grew under the portal piece standing between 117421 and 117432. Fix: no cover
piece within a portal piece's fitted rectangle (GroundEdges.footprint_rect(), FOOT_MARGIN 0.5) in a cell a footprint claims
(CoverClutter.cell_open()/ground_for()). Test: horizon_smoke (every footprint the land owns: no cover on its piece). Picture (arch):
storage/tmp/brokenground/g2c/d117421.png (floor clear; the fit is a cell, so the bare ground round the piece is a little wider than
the model). Runtime only.
