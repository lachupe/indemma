"""FIX.1241, ADR 0427 (the user, 2026-12-17: "Never put a single archway anywhere. Never"; 2026-12-18: "thats archway with a
wall, not without it"): an arch stands only inside a wall on both its sides. The rules that keep it, over every arch kind, and the data that must meet them: the bake's decision never places an
arch kind with no side (bake/props/decide.py, `no_wall`), the hand layers stand none loose, a way's frame with no course of its own
never stands (bake/side_pieces/side_frame.py frame_stands()), no hand gem stands an arch model outside its curtain, no kind
draws a ring of free arches, and the made world holds no more loose arches than the last bake left."""
import gzip
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tests'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
from bake.props import decide as pb  # noqa: E402
from bake.props import registry as pr  # noqa: E402
from bake.side_pieces import side_frame as fr  # noqa: E402
import test_props_bake as tb  # noqa: E402

RULES = os.path.join(ROOT, 'data', 'props', 'rules.json')
WORLD = os.path.join(ROOT, 'data', 'world', 'rooms.json.gz')
LONE_MOST = 90
GEMS = os.path.join(ROOT, 'data', 'overlays', 'gems_hand.json')
ARCH_MODEL = re.compile(r'(?:^|[_:-])arch(?:$|[_-])')
CURTAIN_SLACK = 1.0


def arch_kinds():
    reg = pr.load()
    with open(RULES, encoding='utf-8') as f:
        kinds = json.load(f)['kinds']
    opening = {k for k, row in reg.items() if row.get('builder') == 'opening' and ':' not in k}
    return sorted(opening | {k for k, spec in kinds.items() if spec.get('along_way')})


def loose(name, arches):
    return pb.kind_of(name) in arches and '@' not in str(name)


class NeverALoneArch(unittest.TestCase):

    def test_there_are_arch_kinds_to_guard(self):
        self.assertTrue({'archway', 'portcullis', 'opening_grown_arch_living'} <= set(arch_kinds()))

    def test_no_wall_is_a_decided_outcome(self):
        self.assertIn('decided:no_wall', pb.OUTCOMES)

    def test_the_bake_places_no_arch_kind_without_a_side(self):
        for kind in arch_kinds():
            for where, open_ in (('in the middle of the field', ()), ('to the east', ()), ('', ('north',))):
                with self.subTest(kind=kind, where=where, open_=open_):
                    entry, _, _ = tb.bake(props=[tb.prop(kind, 'a stone arch stands here', where=where)], open_=open_,
                                          desc='A stone arch stands here.', rr7_items={'p0': {'kind': kind, 'n': 0}})
                    self.assertEqual([n for n in tb.names(entry) if loose(n, arch_kinds())], [])

    def test_no_hand_layer_stands_an_arch_loose(self):
        arches = set(arch_kinds())
        bad = []
        for name in pb.HAND_LAYERS:
            with open(os.path.join(ROOT, 'data', 'overlays', name), encoding='utf-8') as f:
                rooms = json.load(f).get('rooms') or {}
            for key, entry in rooms.items():
                for field in ('hand', 'add', 'props'):
                    items = entry.get(field) if isinstance(entry, dict) else None
                    for it in items if isinstance(items, list) else ():
                        prop = it.get('prop', '') if isinstance(it, dict) else it
                        if loose(prop, arches):
                            bad.append((name, key, field, prop))
        self.assertEqual(bad, [])

    def test_a_way_frame_with_no_course_never_stands(self):
        for etype, frame in (('archway', 'arch'), ('archway', 'arch_open'), ('gate', 'posts')):
            for free in (False, True):
                rec = {'entrance': {'type': etype, 'frame': frame}, 'enclosure': {'run': {'to_corner': not free}}}
                with self.subTest(etype=etype, free=free):
                    self.assertFalse(fr.frame_stands(rec, [], 0.0))

    def test_no_gem_stands_an_arch_model_outside_its_curtain(self):
        with open(GEMS, encoding='utf-8') as f:
            gems = json.load(f)['gems']
        bad = []
        for gem in gems:
            if ARCH_MODEL.search(str(gem.get('piece', ''))) or ARCH_MODEL.search(str(gem.get('model', ''))):
                bad.append((gem['id'], gem.get('piece') or gem.get('model')))
            size = gem.get('size')
            half = [v / 2 for v in size] if isinstance(size, list) else (0.0, 0.0)
            for part in gem.get('parts') or ():
                if not ARCH_MODEL.search(str(part.get('piece', ''))):
                    continue
                x, z = part.get('at') or (0.0, 0.0)
                on_curtain = bool(gem.get('curtain')) and (abs(abs(x) - half[0]) <= CURTAIN_SLACK
                                                           or abs(abs(z) - half[1]) <= CURTAIN_SLACK)
                if not on_curtain:
                    bad.append((gem['id'], part['piece']))
        self.assertEqual(bad, [])

    def test_the_arch_model_names_are_matched(self):
        for name in ('urgent_stone_arch_elven', 'amonsul_arch_fragment', 'p1_gate_arch', 'prop:urgent-stone-arch-mannish'):
            self.assertTrue(ARCH_MODEL.search(name), name)
        self.assertIsNone(ARCH_MODEL.search('mapedit_models_dwarven_guard_tower_arched'))

    def test_no_kind_draws_a_ring_of_free_arches(self):
        with open(RULES, encoding='utf-8') as f:
            rules = json.load(f)
        self.assertNotIn('arch_ring', rules['kinds'])
        self.assertEqual([r['id'] for r in rules['rules'] if 'arch_ring' in (r.get('props') or ())], [])
        self.assertEqual(pr.final(pr.load(), 'arch_ring').get('kind'), 'archway')
        for kind, spec in rules['kinds'].items():
            pieces = [p.get('piece') for p in spec.get('pieces') or ()]
            with self.subTest(kind=kind):
                self.assertLess(pieces.count('arch'), 2)

    @unittest.skipUnless(os.path.exists(WORLD), 'no made world here')
    def test_the_made_world_holds_no_more_loose_arches(self):
        arches = set(arch_kinds())
        with gzip.open(WORLD, 'rt', encoding='utf-8') as f:
            world = json.load(f)
        rooms = world.get('rooms', world)
        found = sorted(key for key, room in rooms.items() if isinstance(room, dict)
                       for it in (room.get('look') or {}).get('baked_props') or () if loose(it.get('prop', ''), arches))
        self.assertLessEqual(len(found), LONE_MOST, found[:20])


if __name__ == '__main__':
    unittest.main()
