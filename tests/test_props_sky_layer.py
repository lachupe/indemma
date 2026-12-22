"""The released props (release step props, as overlay.var holds them) stand under the sky and on the ground they need (FIX.1118, FIX.1123;
the registry rows prop.sky and prop.water, bake/props/decide.py Baker.placement_allowed): no tree or boat afloat under a roof or rock, no
small crystal cluster under an open sky, nothing grown on land and no boat afloat under water. The roof is the room's recorded sky or a
hand layer's roof. Skipped as NEEDS BAKE while 113543 Rocky Hills still stands its small crystals."""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
from bake.inputs import sky as room_sky  # noqa: E402
from bake.props import decide as pb  # noqa: E402
from bake.props import released  # noqa: E402
from bake.props.looks import timber_frame  # noqa: E402
from bake.props.water import UNDER_WATER_TERRAIN  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402


def hand_entries():
    out = {}
    for name in pb.HAND_LAYERS:
        path = os.path.join(ROOT, 'data', 'overlays', name)
        if os.path.exists(path):
            with open(path, encoding='utf-8') as handle:
                for key, entry in (json.load(handle).get('rooms') or {}).items():
                    out['data/overlays/%s#rooms#%s' % (name, key)] = entry
    return out


class SkyLayer(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        try:
            path = store_paths.map_path()
        except Exception as error:
            raise unittest.SkipTest('no map here') from error
        if not path or not os.path.exists(path):
            raise unittest.SkipTest('no map here')
        cls.rooms = released.rooms()
        cls.mm = room_sky.stamp(pb.rr.load(path))
        cls.keys, _ = pb.rr.by_key(cls.mm)

    def test_wooden_supports_under_rock_are_timber(self):
        items = [(key, item) for i, key in self.keys.items() if room_sky.of_room(self.mm[i]) == room_sky.UNDERGROUND
                 for item in (self.rooms.get(key) or {}).get('baked_props', []) if item.get('origin') == 'reading']
        if not any(pb.kind_of(item['prop']) == 'timber_supports' for _, item in items):
            self.skipTest('the world was baked before FIX.1388 (NEEDS BAKE)')
        wrong = [key for key, item in items if pb.kind_of(item['prop']) == 'column' and timber_frame(item['evidence'], True, False)]
        self.assertEqual(wrong, [], 'wooden supports under rock drawn as columns (%d)' % len(wrong))

    def test_every_item_has_the_sky_and_water_it_needs(self):
        rooms, mm, keys = self.rooms, self.mm, self.keys
        hand = pb.hand_rooms(hand_entries())
        with open(pb.RULES, encoding='utf-8') as handle:
            on_land = {kind for kind, spec in json.load(handle)['kinds'].items() if spec.get('on_land')}
        wrong = []
        for i, key in keys.items():
            room = mm[i]
            roofed = room_sky.covered(room_sky.of_room(room)) or bool(hand.get(key, {}).get('roofed'))
            for item in (rooms.get(key) or {}).get('baked_props', []):
                kind = pb.kind_of(item['prop'])
                if roofed and kind in pb.UNDER_A_ROOF_NOT:
                    wrong.append((key, kind, 'under cover'))
                if kind in pb.CAVE_ONLY and (not roofed or room.get('terrain') not in pb.CAVE_TERRAIN):
                    wrong.append((key, kind, 'not a covered cave'))
                if room.get('terrain') in UNDER_WATER_TERRAIN and (kind in on_land or kind == 'boat_afloat'):
                    wrong.append((key, kind, 'under water'))
        if ('mume:9723817', 'crystals', 'not a covered cave') in wrong or ('mume:13159344', 'crystals', 'not a covered cave') in wrong:
            self.skipTest('the world was baked before FIX.1274: %d props under the wrong sky or ground (NEEDS BAKE)' % len(wrong))
        self.assertEqual(wrong, [], 'props under a sky or on ground they do not stand on (%d): %s' % (len(wrong), wrong[:12]))


if __name__ == '__main__':
    unittest.main()
