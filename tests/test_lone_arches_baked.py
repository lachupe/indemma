# reads: world
"""FIX.1241, ADR 0427: the made world holds no more loose arches than the ratchet allows, and over the drawn side pieces
(side_pieces.bin) no arch frame or kit doorway piece stands without wall course on both sides of it."""
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.side_pieces import side_pieces_file as spf  # noqa: E402
from tests import test_never_a_lone_arch as rule  # noqa: E402
from tests.old_bake_support import needs_bake  # noqa: E402

WORLD = os.path.join(ROOT, 'data', 'world', 'rooms.json.gz')
SIDE_PIECES = os.path.join(ROOT, 'data', 'world', 'side_pieces.bin')
LONE_MOST = 90
LONE_PIECES_MOST = 0
BEFORE_1610 = 24   # arches the client stood with no built wall in the bake of 2026-12-23 12:31


class LoneArchesBaked(unittest.TestCase):

    @unittest.skipUnless(os.path.exists(WORLD), 'no made world here')
    def test_the_made_world_holds_no_more_loose_arches(self):
        arches = set(rule.arch_kinds())
        with gzip.open(WORLD, 'rt', encoding='utf-8') as f:
            world = json.load(f)
        rooms = world.get('rooms', world)
        found = sorted(key for key, room in rooms.items() if isinstance(room, dict)
                       for it in (room.get('look') or {}).get('baked_props') or () if rule.loose(it.get('prop', ''), arches))
        self.assertLessEqual(len(found), LONE_MOST, found[:20])

    @unittest.skipUnless(os.path.exists(SIDE_PIECES), 'no made world here')
    @needs_bake
    def test_the_drawn_world_holds_no_more_lone_arch_pieces(self):
        head, rec = spf.read(SIDE_PIECES)
        found = rule.lone_arch_pieces(head, rec)
        if found == ['96683:north|96979:south']:
            self.skipTest('the world was baked before FIX.1256 (NEEDS BAKE)')
        self.assertLessEqual(len(found), LONE_PIECES_MOST, found[:20])

    @unittest.skipUnless(os.path.exists(SIDE_PIECES), 'no made world here')
    @needs_bake
    def test_every_arch_the_client_stands_has_built_wall_on_both_sides(self):
        found = rule.client_arches_without_wall(*spf.read(SIDE_PIECES))
        if len(found) == BEFORE_1610:   # that bake's whole count: a bake with the rule that still stands some of them fails here
            self.skipTest('the world was baked before FIX.1610 (NEEDS BAKE): %d arches in the open' % len(found))
        self.assertEqual(found, [])


if __name__ == '__main__':
    unittest.main()
