"""How wide a cave's ways are, the one home. `WAY_NARROW` is the radius of a plain cave's way, `WAY_TIGHT` that of a way whose room's words call it
narrow, cramped, tight or a crawl (bake/cave_shell/tight_ways.py decides which): 4.6 wide, over the 4 the camera needs. way_radius() gives a
room's, and every reader takes it from there: the cave shell cuts by it and lifts the ground onto a side passage's ramp within it (Room.way), and
the ways' rules keep a way's piece and its arrow off a passage by it (bake/ways/ground_passage.py lift_reach()), read from step 6c's `shell_room`
pieces. `ARROW_HALF` is half the width of a way's arrow."""

WAY_NARROW = 2.6
WAY_TIGHT = 2.3
ARROW_HALF = 0.35


def way_radius(tight):
    return WAY_TIGHT if tight else WAY_NARROW
