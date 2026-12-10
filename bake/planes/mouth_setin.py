"""Whether a cave mouth's frame model stands set into the land round its pocket (the user, 2026-11-16: "a way-in piece is never drawn
without solid land or rock behind it"; MAPEDIT.887: "the back side of the entrance does not touch the actual wall"; FIX.511: "like a
portal almost standing in front of the mountain"): the land at its back's plane no more than PROUD under its top, the land just outside
each side plane SIDE_SHARE of its top or more. The bake's graded seat choice prefers a seat whose frame stands so (bake/planes/mouth_choice.py
grade()); tools/entrance_report.py --census counts the laid frames that do not, on the land as the game draws it. Pure."""
from __future__ import annotations

PROUD = 0.5                                         # units a frame's top may stand over the land at its back's plane
SIDE_SHARE = 2.0 / 3.0                              # the least share of a frame's height the land stands at its sides' planes
SIDE_OUT = 0.1                                      # units outside a frame's side plane the land beside it is read
SIDE_STEP = 0.1                                     # units between those reads along the frame's depth
BACK_IN = "back not in rock"                        # open_of()'s classes
SIDES_OPEN = "sides open"


def frame_box(row, scale):
    """(left, right, top, depth) of a frame model (data/props/mouth_frames.json's row) at `scale`, as MouthFrame.build() draws it: units
    beside the opening's middle, over the sill, and from its front back into the hill."""
    o, b = row["opening"], row["bounds"]
    mid = (float(o["x"][0]) + float(o["x"][1])) / 2.0
    return ((float(b["x"][0]) - mid) * scale[0], (float(b["x"][1]) - mid) * scale[0], (float(b["y"][1]) - float(o["sill"])) * scale[1],
            (float(b["z"][1]) - float(b["z"][0])) * scale[2])


def profile(over, mask, coord, at):
    """The land (`over`) at `at` along `coord`, linear between the medians of `mask`'s points per value of `coord` (the grid's rows or
    columns, as the drawn land's triangles); None where fewer than two."""
    import numpy as np
    keys = np.round(coord[mask], 2)
    values = sorted(set(keys.tolist()))
    if len(values) < 2:
        return None
    return float(np.interp(at, values, [float(np.median(over[mask][keys == v])) for v in values]))


def grid_land(over, out, along):
    """land(outs, at): the land (`over` on points `out`, `along`) at units `outs` past the side and `at` along it, linear between the
    grid's points (along each row, then across the rows): the drawn land without its cuts (the bake's own read; the census reads the land
    as the game draws it, tools/entrance_report.py drawn_land())."""
    import numpy as np
    keys = np.round(out, 2)
    values = sorted(set(keys.ravel().tolist()))

    def land(outs, at):
        known = [(v, p) for v, p in ((v, profile(over, (keys == v) & (np.abs(along - at) <= 4.0), along, at)) for v in values)
                 if p is not None]
        return np.interp(outs, [v for v, _ in known], [p for _, p in known]) if len(known) > 1 else None
    return land


def measure(out, along, over, seat, box, depth=None, land=None):
    """{back, sides}: a frame of `box` (frame_box(); `depth` in place of its own) laid at `seat` ([out, along]: its front
    mouth_frames.FRAME_AHEAD before it) on the land `over` (the land minus the door's floor, on points `out`, `along`): the land at its
    back's plane over the pocket's width (the medians of the grid's rows, linear between them), and the median of the land just outside
    each side plane (SIDE_OUT) read every SIDE_STEP from its front to its back (`land`: grid_land() of `over` by default). None where no
    point is there."""
    import numpy as np
    from bake.planes import mouth_frames, mouth_land as ml
    left, right, _top, own = box
    depth = own if depth is None else depth
    s_out, s_at = float(seat[0]), float(seat[1]) if len(seat) > 1 else 0.0
    front = s_out - mouth_frames.FRAME_AHEAD
    back = front + depth
    middle = np.abs(along - s_at) < ml.POCKET_HALF
    behind = profile(over, middle & (out >= front - 2.0) & (out <= back + 4.0), out, back)
    land = land or grid_land(over, out, along)
    reads = front + np.arange(0.0, depth + 1e-6, SIDE_STEP)
    sides = [land(reads, s_at + x + sign * SIDE_OUT) for x, sign in ((left, -1.0), (right, 1.0))]
    if behind is None or any(v is None for v in sides):
        return None
    return {"back": behind, "sides": [float(np.median(v)) for v in sides]}


def open_of(got, top):
    """The ways a frame `top` units high with measure() `got` is not set in: BACK_IN (its back over open land, PROUD under its top),
    SIDES_OPEN (a side's land under SIDE_SHARE of its top); [] where it stands set in."""
    return [c for c, hit in ((BACK_IN, got["back"] < top - PROUD), (SIDES_OPEN, min(got["sides"]) < top * SIDE_SHARE)) if hit]
