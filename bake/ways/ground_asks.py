"""The ground records' two way keys (GroundChoice.records gw and pc, tools/found_gd/ground/ground_choice.gd) over the ways' LandLayout `laid`:
the sides a room's ways up and down are laid over the ground toward (GroundWays.side_toward), and the climbs of its ledge courses
(PathClimbPieces, with their looks). The layout library asks them through this object, given by the step that writes the records."""
from __future__ import annotations

from bake.layout_py import godot_values as gv
from bake.layout_py import map_layout
from bake.room_rules.room_facts import presentation, words
from bake.shared import ground_reach
from bake.ways import deck_ends, ground_look, ledge_courses


class GroundAsks:
    def __init__(self, laid):
        self.laid = laid

    def way_sides(self, w, layout, rid):
        sides = {}
        for direction in map_layout.VERTICAL:
            far = presentation.far_end(w, rid, direction)
            if ground_reach.applies(self.laid, rid, far, False, deck_ends.deck_of(w, self.laid, rid, far, direction)):
                sides[direction] = ground_reach.side_toward(self.laid, rid, far)
        return sides

    def climbs(self, w, rid):
        found = []
        for record, way in ledge_courses.climbs(self.laid, rid):
            climb = record["climb"]
            side = int(climb["side"])
            ground_look.look_of(way, "", words.joined(w.catalogue, rid), "%s#%d" % (rid, side))
            found.append({"side": side, "direction": "up" if float(climb["rise"]) >= 0.0 else "down", "way": as_godot(way),
                          "from": record.get("from", ""), "to": record.get("to", ""), "dir": record.get("dir", "")})
        return found


POINTS = ("a", "b")
SECTIONS = ("profile", "course")


def as_godot(way):
    """A climb's way as GroundWays.between holds it in the ground record: its ends Vector3, its profile, course and legs PackedVector3Array, each
    stage an Array of Vector3."""
    out = dict(way)
    for name in POINTS:
        if name in out:
            out[name] = gv.Vector3(*out[name])
    for name in SECTIONS:
        if name in out:
            out[name] = gv.PackedVector3Array(gv.Vector3(*p) for p in out[name])
    if "legs" in out:
        out["legs"] = [gv.PackedVector3Array(gv.Vector3(*p) for p in leg) for leg in out["legs"]]
    if "stages" in out:
        out["stages"] = [[gv.Vector3(*p) for p in stage] for stage in out["stages"]]
    return out
