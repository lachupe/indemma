"""The ground records' two way keys (GroundChoice.records gw and pc, bake/ground/ground_choice.gd) over the ways' LandLayout `laid`:
the sides a room's ways up and down are laid over the ground toward (GroundWays.side_toward), and the climbs of its ledge courses
(PathClimbPieces, with their looks). The layout library asks them through this object, given by the step that writes the records."""
from __future__ import annotations

from bake.layout_py import map_layout
from bake.room_rules.room_facts import presentation, words
from bake.ways import ground_look, ground_reach, ledge_courses


class GroundAsks:
    def __init__(self, laid):
        self.laid = laid

    def way_sides(self, w, layout, rid):
        sides = {}
        for direction in map_layout.VERTICAL:
            far = presentation.far_end(w, rid, direction)
            if ground_reach.applies(self.laid, rid, far):
                sides[direction] = ground_reach.side_toward(self.laid, rid, far)
        return sides

    def climbs(self, w, rid):
        found = []
        for record, way in ledge_courses.climbs(self.laid, rid):
            climb = record["climb"]
            side = int(climb["side"])
            ground_look.look_of(way, "", words.joined(w.catalogue, rid), "%s#%d" % (rid, side))
            found.append({"side": side, "direction": "up" if float(climb["rise"]) >= 0.0 else "down", "way": way,
                          "from": record.get("from", ""), "to": record.get("to", ""), "dir": record.get("dir", "")})
        return found
