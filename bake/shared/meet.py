"""Whether two rooms meet: the one limit and the one question (docs/contracts/facts.json, rooms.meet). Standard library only, so the layout
editor's exporter reads it without numpy."""
RECT_EPSILON = 0.001
FLOAT_NOISE = 1e-9
MEET_WITHIN = RECT_EPSILON + FLOAT_NOISE


def on_one_line(a, b):
    """Whether two rooms' sides at `a` and `b` (cells) lie on one line: at most the game's RECT_EPSILON apart. Whether two rooms meet is asked
    here and in the predicates of bake/shared/grid.py, never with a limit of the asker's own. Numbers or arrays of them."""
    return abs(a - b) <= MEET_WITHIN
