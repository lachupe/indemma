"""The cave shell's split tasks (PERF.78, bake/cave_shell/step.py): a storey's rooms baked a few at a time (rooms_part()) and joined give what the
storey's rooms made in one go give.

    python3 -m pytest tests/test_cave_shell_split.py
"""
# reads: world
import os
import pickle
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tests.test_cave_shell_identity import EDGES, SMALL  # noqa: E402


def whole_rooms(step, place_bytes, spots, storey, plans, aprons):
    from bake.cave_shell import formations, mesh, packing, zones
    from bake.cave_shell.field import StoreyField
    from bake.tiles import pack
    f = StoreyField(step.placed(place_bytes, spots), storey)
    f.aprons = aprons
    out = {"standing": zones.rows_of(f), "maps": [(r.id, *mesh.room_field(f, r), plans[r.id]) for r in f.members if not r.wet], "grown": []}
    sections = packing.pack_formations([(r.id, r.centre[0], -r.centre[1], r.floor, plans[r.id]) for r in f.members if plans[r.id]], formations.INDEX)
    for (tx, tz), raw in sorted(sections.items()):
        out["grown"].append(("%d,%d" % (tx, tz), pack.compress(raw), len(raw)))
    return out


@unittest.skipUnless(os.path.exists(EDGES), "no baked edge table (data/world/edges.json.gz)")
class Split(unittest.TestCase):
    def test_a_storeys_rooms_in_parts_give_the_rooms_made_whole(self):
        from bake.cave_shell import step
        from bake.cave_shell import rooms
        prep = step.frame_prep(rooms.frame_inputs(SMALL, EDGES, None, step.PILOT))
        for storey, spots in prep["spots"]:
            plans, aprons = step.plan_task(prep["place"], spots, storey)
            whole = whole_rooms(step, prep["place"], spots, storey, plans, aprons)
            with mock.patch.object(step, "ROOMS_PART", 1):
                parts = step.rooms_task(prep["place"], spots, storey, plans, aprons)
            self.assertEqual(pickle.dumps(whole, protocol=4), pickle.dumps(parts, protocol=4), "storey %s" % storey)


if __name__ == "__main__":
    unittest.main()
