"""Whose a side's wall is (B5 step 4): the two constants of the rule. Ownership is side_kits.tiers()'s (the one rule, for every kit wall, scaled
or full-scale); what a wall stands ON is the support surface (bake/side_pieces/support.py, FIX.792). courses(), floors_of() and courses_of(), a second copy
of the rule that laid a course at a room's floor NUMBER, are gone with Stood, stand(), lifted() and high_over().

  a drop         the rooms' floors differ by FACE_STEP or more: the HIGHER room owns the wall (the lower room's side is the face between);
  one floor      they agree within FLOOR_AGREE: one wall;
  a step         between the two: each room's own wall (side_kits.tiers())."""
from __future__ import annotations

FACE_STEP = 3.0             # a floor this much higher across a line stands as a face (bake/shape_checks.py, tools/side_closers_census.py read this one)
FLOOR_AGREE = 0.3           # the rooms of a shared side stand at one floor when their drawn floors are this close (units)
