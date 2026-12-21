# 0403 — One structural module a slot, the other room's side a lining of the same wall
Status: superseded by 0505
Date: 2026-12-16   Decided by: the coordinator on the user's report (the cause study's C2), reviewed
Tags: bake, sides, walls, kits   Tickets: FIX.793

## Evidence
The user, 2026-12-16: "The double walls and bree houses upper parts seem to be the biggest issue." Earlier, on the same class:
"Double walls. or actually quadrupple of walls" (116335), "Thick, double. whitish" (118095, Combe), "one wall white, the other gray"
(3919, Fornost). The cause study of 2026-12-16 (`<storage>/ticket-analysis-1216/double-walls-causes.md`, cause C2): a kit edge laid one
full module per face at every slot, back to back, each in its own room's kit or look, so a shared edge stood two walls, often in two
materials. FIX.793 S1 had cut only the whole-model ruin runs to one.

## Decision
- One structural module stands in each slot of a stretch: the owner face's (a whole file's, else the face the doorway's piece is built for),
  in its own half of the line (`bake/side_pieces/side_kits.py` modules(), owner_of()).
- The other room's side is the same wall's inner finish, a LINING: that face's own piece as a veneer flush on the line (role `kit_lining`,
  mesh `kit:<file>:lining`), never a second module. The game builds the lining mesh flat (SideKitDraw.flattened(), normals turned with it)
  and draws it at depth 1, so its pose squashes nothing. A whole file is finished all round and takes no lining.
- T10 (`side_pieces.verify()`) fails two structural modules at one slot of a line, of one key or of two keys drawn together
  (`side_stretches.slot_doubles()`).
- This is the wall's side of ADR 0402 (a facade is a finish of the wall that owns its stretch, never a separate layer): a room's finish on a
  wall another room owns is a finish of that one wall.

## Why
Two modules a slot are two walls by construction; one owner a stretch (ADR [0234](0234-one-owner-a-stretch-decided-before-laying.md))
holds only when one slot holds one module.

## Consequences
The wall is thinner on the lining's side (its owner's half plus the veneer); a doorway's centred arch stands proud of the lining face
(about 0.64 against 0.2 before), left for a follow-up. Linings decide no gap: `ways_hit()` reads none.
