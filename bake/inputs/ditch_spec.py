from __future__ import annotations

BEARING = {"east": 0.0, "north": 90.0, "west": 180.0, "south": 270.0}


def ditch_sides(ditch):
    """The sides of a row's `ditch` (`side` is one of them, or a list: Bree's dike runs round its west and south)."""
    side = ditch.get("side")
    return [side] if isinstance(side, str) else list(side) if isinstance(side, (list, tuple)) else []


def ditch_fault(ditch):
    """Why a row's `ditch` is refused ("" when sound): {"side": north, east, south or west of the gem's own frame (or a list of them; left out,
    the sides its space's own dike runs along, bake/inputs/earthworks_spec.py), "width",
    "depth": units over 0, optional "gaps": [[side, from, to]] where the land is left whole: a road crossing the dike, from and to units along
    that side, east for a north or south side, north for an east or west one}. The same rule as GemSchema.ditch_fault()."""
    sides = ditch_sides(ditch) if isinstance(ditch, dict) else []
    if not isinstance(ditch, dict) or ("side" in ditch and not sides) or any(side not in BEARING for side in sides):
        return "ditch is not {side, width, depth}"
    for key in ("width", "depth"):
        v = ditch.get(key)
        if not (isinstance(v, (int, float)) and not isinstance(v, bool) and v == v and 0 < v < 1e6):
            return "ditch %s is not a number of units over 0" % key
    for gap in ditch.get("gaps", ()):
        if not (isinstance(gap, (list, tuple)) and len(gap) == 3 and gap[0] in BEARING
                and all(isinstance(v, (int, float)) and not isinstance(v, bool) and v == v for v in gap[1:])):
            return "ditch gaps is not a list of [side, from, to]"
    return ""
