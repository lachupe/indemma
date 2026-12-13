"""Rule over the whole props layer: no house or hut frontage in a room that has a drawn building (an INDOORS room or one
named a building, hall, tower ...) within reach by the ways out. The building the words name is that room, drawn already."""
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.props import decide as pb  # noqa: E402
from bake.props import pieces  # noqa: E402
from bake.props import drawn as props_drawn  # noqa: E402
from bake.props.drawn import drawn_building  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402


def reach(mm, room):
    seen, frontier = {id(room)}, [room]
    for _ in range(pb.NEAR_STEPS):
        nxt = []
        for here in frontier:
            for targets in (here.get('exs') or {}).values():
                for t in targets:
                    there = mm.get(t)
                    if there is not None and id(there) not in seen:
                        seen.add(id(there))
                        nxt.append(there)
                        yield there
        frontier = nxt


class FrontageNeedsNoDrawnBuilding(unittest.TestCase):
    def test_what_counts_as_drawn(self):
        self.assertTrue(drawn_building({'terrain': 'INDOORS', 'name': 'x'}, 'house'))
        self.assertTrue(drawn_building({'terrain': 'FIELD', 'name': 'The Huge Wooden Building'}, 'house'))
        self.assertFalse(drawn_building({'terrain': 'FIELD', 'name': 'Path to the Hall'}, 'house'))
        self.assertFalse(drawn_building({'terrain': 'INDOORS', 'name': 'x'}, 'barn'))

    def test_no_frontage_beside_a_drawn_building(self):
        try:
            path = store_paths.map_path()
        except Exception:
            self.skipTest('no map here')
        if not path or not os.path.exists(path):
            self.skipTest('no map here')
        mm = rr.load(path)
        keys, _ = rr.by_key(mm)
        index = {k: i for i, k in keys.items()}
        rooms = pieces.load()
        if not rooms:
            self.skipTest('the store holds no props pieces here (release step props)')
        bad = []
        for key, entry in rooms.items():
            room = mm.get(index.get(key))
            # Words that see several buildings (a village) leave the others to be drawn: that is the bake's rule.
            if (room is None or pb.SEVERAL.search((room.get('desc', '') + ' ' + room.get('contents', '')).lower())
                    or not any(p.get('builder') == 'frontage' and p.get('prop', '').split(':')[0] in props_drawn.KINDS
                               for p in entry.get('baked_props', ()))):
                continue
            near = [r.get('name') for r in reach(mm, room) if drawn_building(r, 'house')] if room else []
            if near:
                bad.append((key, near[0]))
        self.assertEqual(bad[:10], [], '%d rooms have a frontage beside a drawn building' % len(bad))


if __name__ == '__main__':
    unittest.main()
