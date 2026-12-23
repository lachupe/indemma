"""How wide a cave's ways are: `WAY_NARROW`, the radius of a plain cave's narrow way, within which the cave shell also lifts the ground onto a
side passage's ramp (StoreyField.way_radius(), mesh.out_of_water()), and `ARROW_HALF`, half the width of a way's arrow. The shell cuts by
them and the ways' rules keep a way's piece and its arrow off a passage by them (bake/ways/ground_passage.py lift_reach())."""

WAY_NARROW = 2.6
ARROW_HALF = 0.35
