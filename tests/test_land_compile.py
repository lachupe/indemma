"""bake/surface/land_compile.py steps 1 to 4 (FEAT.226): h_rel, the name lexicon, hill objects and perches, on made-up maps; the
real-map checks skip when the store's map or the readings are absent. They assert rules (and sanity bounds), not today's
exact counts."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.surface import land_compile  # noqa: E402
import land_calib  # noqa: E402
from bake.surface import land_edges  # noqa: E402
from bake.surface import land_falls  # noqa: E402
from bake.surface import land_heights  # noqa: E402
from bake.surface import land_hills  # noqa: E402
from bake.surface import land_names  # noqa: E402
from bake.shared import lexicon  # noqa: E402
from bake.surface import land_patch  # noqa: E402
import land_report  # noqa: E402
from bake.surface import land_sides  # noqa: E402
from bake.surface import land_trench  # noqa: E402
from bake.surface import land_world  # noqa: E402
from bake.surface.land_world import Room  # noqa: E402

OPP = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e', 'u': 'd', 'd': 'u'}



def land_of(landform, sides=None):
    """The land reading entry of a made-up room: its landform (an rr-6 word is taken through the merge's map) as the lc-3 form."""
    from bake.surface import land_fields
    word = land_fields.EARLIER_FORM.get(landform, landform)
    return {'form': [word if word in land_fields.FORM else 'unknown', 0.7, None], 'sides': sides or {}}

def world(spec, links, z=None, extra=None):
    """spec {id: (name, landform, rises, ceiling_m)}; links [(a, letter, b)] both ways. All rooms outdoors.
    extra {id: {'features': rows, 'terrain': word, 'deathtrap': bool, 'oneway': [(letter, target)]}}."""
    exits = {i: {} for i in spec}
    for a, letter, b in links:
        exits[a].setdefault(letter, []).append(b)
        exits[b].setdefault(OPP[letter], []).append(a)
    out = {}
    for i, (name, landform, rises, ceiling) in spec.items():
        more = (extra or {}).get(i, {})
        reading = {'verdicts': {'indoors': [False, 'x'], 'landform': [landform, 'x'], 'up_a_tree': [False, 'x'],
                                'deathtrap': [more.get('deathtrap', False), 'x']},
                   'rises': rises, 'features': more.get('features', [])}
        for letter, target in more.get('oneway', ()):
            exits[i].setdefault(letter, []).append(target)
        out[i] = Room(i, 'k%d' % i, name, 'A', (z or {}).get(i, 0), {d: tuple(sorted(t)) for d, t in exits[i].items()},
                      reading, None, ceiling, more.get('terrain'), land=land_of(landform, more.get('land_sides')))
    return out


class Heights(unittest.TestCase):
    def test_three_room_stair(self):
        rooms = world({1: ('Stair', 'plain', [], None), 2: ('Stair', 'plain', [], None), 3: ('Stair', 'plain', [], None)},
                      [(1, 'u', 2), (2, 'u', 3)])
        h, residual, _ = land_heights.solve(rooms)
        self.assertEqual([h[1], h[2], h[3]], [0, 4.6, 9.2])
        self.assertEqual(residual, [])

    def test_own_ceiling_gives_the_gap(self):
        rooms = world({1: ('Low', 'plain', [], 3.0), 2: ('Up', 'plain', [], None)}, [(1, 'u', 2)])
        self.assertEqual(land_heights.solve(rooms)[0][2], 3.0)
        rooms = world({1: ('Low', 'plain', [], 3.0), 2: ('Up', 'plain', [], None)}, [(2, 'd', 1)])
        self.assertEqual(land_heights.solve(rooms)[0][2], 3.0)

    def test_stated_rise_and_residual(self):
        rises = lambda side: [[side, '+', 's', 'e']]
        up = world({1: ('A', 'plain', rises('east'), None), 2: ('B', 'plain', [], None)}, [(1, 'e', 2)])
        h, residual, _ = land_heights.solve(up)
        self.assertGreater(h[2], h[1])
        self.assertEqual(residual, [])
        ring = world({1: ('A', 'plain', rises('east'), None), 2: ('B', 'plain', rises('south'), None),
                      3: ('C', 'plain', rises('west'), None), 4: ('D', 'plain', rises('north'), None)},
                     [(1, 'e', 2), (2, 's', 3), (3, 'w', 4), (4, 'n', 1)])
        self.assertTrue(land_heights.solve(ring)[1])      # every side rises round a ring: a contradiction is listed

    def test_perch_is_a_deck_above_its_parent(self):
        rooms = world({1: ('Ground', 'plain', [], None), 2: ('Deck', 'plain', [], None)}, [(1, 'u', 2)])
        self.assertEqual(land_heights.perches(rooms), {2: {'parent': 1, 'gap_m': 4.6, 'kind': 'deck'}})

    def test_perch_uses_the_recorded_tree_verdict(self):
        rooms = world({1: ('Ground', 'plain', [], None), 2: ('Crown', 'plain', [], None)}, [(1, 'u', 2)])
        rooms[2].reading["verdicts"]["up_a_tree"] = [True, "high in a tree"]
        self.assertEqual(land_heights.perches(rooms)[2]["kind"], "crown")

    def test_flat_gap_pairs_count_equal_z(self):
        rooms = world({1: ('a', 'plain', [], None), 2: ('b', 'plain', [], None)}, [(1, 'u', 2)], z={1: 0, 2: 0})
        self.assertEqual(land_heights.flat_gap_pairs(rooms), (1, 1))
        rooms = world({1: ('a', 'plain', [], None), 2: ('b', 'plain', [], None)}, [(1, 'u', 2)], z={1: 0, 2: 1})
        self.assertEqual(land_heights.flat_gap_pairs(rooms), (0, 0))


class Names(unittest.TestCase):
    def test_whole_words_only(self):
        self.assertIsNone(land_names.name_facts('A Stone Bridge'))
        self.assertEqual(land_names.name_facts('The Ridge Path')['forms'], ['ridge'])
        self.assertEqual(land_names.name_facts('Hill-top Trench')['forms'], ['hill', 'trench'])

    def test_lexicon_is_hand_editable_json(self):
        self.assertTrue({'hill', 'ridge', 'tor', 'knoll', 'vale', 'canyon', 'gorge', 'ravine', 'trench'} <= set(lexicon.forms()))


class Hills(unittest.TestCase):
    def test_eight_room_chain_is_one_ridge(self):
        spec = {i: ('Ridge Path', 'ridge', [], None) for i in range(1, 9)}
        rooms = world(spec, [(i, 'e', i + 1) for i in range(1, 8)])
        found = land_compile.compile_world(rooms)['hill']
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]['ridge'], list(range(1, 9)))

    def test_only_touching_hills_or_a_plateau_between_make_one_hill(self):
        # the user's cases, 2026-11-12: Hill Plain Field Plain Hill is two hills; Hill Plateau Hill is one
        apart = world({1: ('Hill', 'plain', [], None), 2: ('Plain', 'plain', [], None), 3: ('Field', 'plain', [], None),
                       4: ('Plain', 'plain', [], None), 5: ('Hill', 'plain', [], None)}, [(i, 'e', i + 1) for i in range(1, 5)])
        self.assertEqual(len(land_compile.compile_world(apart)['hill']), 2)
        one_plain = world({1: ('Hill', 'plain', [], None), 2: ('Plain', 'plain', [], None), 3: ('Hill', 'plain', [], None)},
                          [(1, 'e', 2), (2, 'e', 3)])
        self.assertEqual(len(land_compile.compile_world(one_plain)['hill']), 2)
        plateau = world({1: ('Hill', 'plain', [], None), 2: ('High Ground', 'plateau', [], None), 3: ('Hill', 'plain', [], None)},
                        [(1, 'e', 2), (2, 'e', 3)])
        self.assertEqual(len(land_compile.compile_world(plateau)['hill']), 1)
        touching = world({1: ('Hill', 'plain', [], None), 2: ('Hill', 'plain', [], None)}, [(1, 'e', 2)])
        self.assertEqual(len(land_compile.compile_world(touching)['hill']), 1)

    def test_summit_with_a_flank_and_no_exit_there(self):
        rooms = world({1: ('Small Hill', 'hilltop', [['west', '-', 's', 'look down']], None), 2: ('Trail', 'plain', [], None)},
                      [(1, 's', 2)])
        found = land_compile.compile_world(rooms)['hill'][0]
        self.assertEqual(found['summits'], [1])
        self.assertEqual(found['flanks'], [{'room': 1, 'side': 'west'}])


def wf(kind='waterfall'):
    return [['water', 'feature', kind, 'stated', 'q']]


class Falls(unittest.TestCase):
    def found(self, rooms):
        return land_compile.compile_world(rooms)['fall']

    def test_up_down_partner_top_above_bottom(self):
        rooms = world({1: ('Foot', 'plain', [], None), 2: ('Lip', 'plain', [], None)}, [(1, 'u', 2)],
                      extra={1: {'features': wf()}})
        f = self.found(rooms)
        self.assertEqual([(x['rooms'], x['top'], x['bottom'], x['partner']) for x in f], [([1, 2], 2, 1, 'ud')])

    def test_minus_neighbour_with_water_then_none(self):
        down = [['east', '--', 's', 'q']]
        rooms = world({1: ('Waterfall', 'plain', down, None), 2: ('Pool', 'plain', [], None)}, [(1, 'e', 2)],
                      extra={2: {'features': [['water', 'kind', 'pool', 'stated', 'q']]}})
        f = self.found(rooms)[0]
        self.assertEqual((f['partner'], f['top'], f['bottom']), ('rise', 1, 2))
        alone = world({1: ('Cave Falls', 'plain', [], None), 2: ('Cave', 'plain', [], None)}, [(1, 'e', 2)],
                      extra={1: {'features': [['water', 'flow', 'south', 'stated', 'q']]}})
        f = self.found(alone)[0]
        self.assertEqual((f['partner'], f['side'], f['top']), (None, 'south', None))

    def test_a_name_alone_makes_a_fall_and_a_bridge_is_none(self):
        self.assertEqual(len(self.found(world({1: ('Waterfall Path', 'plain', [], None)}, []))), 1)
        self.assertEqual(self.found(world({1: ('Bridge', 'plain', [], None)}, [])), [])


class Trenches(unittest.TestCase):
    def test_chain_is_one_trench_with_open_ends(self):
        spec = {i: ('Canyon Floor', 'ravine', [], None) for i in (5, 9, 2, 7)} | {1: ('Road', 'plain', [], None)}
        t = land_compile.compile_world(world(spec, [(1, 'w', 5), (5, 'e', 9), (9, 'e', 2), (2, 'e', 7)]))['trench']
        self.assertEqual(len(t), 1)
        self.assertEqual(t[0]['members'], [2, 5, 7, 9])
        self.assertEqual({(e['room'], e['open']) for e in t[0]['ends']}, {(5, True), (7, False)})

    def test_rim_and_deathtrap_floor_marked_by_double_minus(self):
        rim = [['north', '--', 'c', 'q']]
        spec = {1: ('Canyon Trail', 'cliff_top', rim, None), 2: ('Canyon Trail', 'cliff_top', [], None),
                3: ('Canyon', 'ravine', [], None), 4: ('Trail', 'cliff_top', [], None), 5: ('Canyon', 'ravine', [], None)}
        rooms = world(spec, [(1, 'e', 2), (2, 'e', 4), (5, 'w', 3)], extra={3: {'deathtrap': True}, 1: {'oneway': [('n', 3)]}})
        t = land_compile.compile_world(rooms)['trench']
        self.assertEqual((t[0]['members'], t[0]['floors'], t[0]['rims']), ([3, 5], [3], [1, 2]))
        self.assertGreater(t[0]['depth_m'], 0)
        # the deathtrap alone is no body (FIX.493): its rims have none to go to
        rooms = world(spec, [(1, 'e', 2), (2, 'e', 4)], extra={3: {'deathtrap': True}, 1: {'oneway': [('n', 3)]}})
        self.assertFalse(any(3 in b['members'] for b in land_compile.compile_world(rooms)['trench']))

    def test_bridge_is_not_a_ravine_and_a_cliff_top_name_is_not_a_member(self):
        rooms = world({1: ('Canyon Trail', 'cliff_top', [], None), 2: ('Stone Bridge', 'plain', [], None)}, [(1, 'e', 2)])
        self.assertEqual(land_compile.compile_world(rooms)['trench'], [])


class Patches(unittest.TestCase):
    def test_forest_component_edges_and_density(self):
        def veg(word):
            return [['vegetation', 'density', word, 'stated', 'q']]
        spec = {i: ('Forest', 'plain', [], None) for i in (1, 2, 3, 4)} | {5: ('Field', 'plain', [], None)}
        extra = {i: {'terrain': 'FOREST', 'features': veg('impenetrable')} for i in (1, 2, 3, 4)}
        extra[3]['features'] = veg('thick to the north')
        rooms = world(spec, [(1, 'e', 2), (2, 'e', 3), (3, 'e', 4), (2, 'n', 1), (4, 'e', 5)], extra=extra)
        p = land_compile.compile_world(rooms)['patch']
        self.assertEqual(len(p), 1)
        self.assertEqual(p[0]['members'], [1, 2, 3, 4])
        self.assertIn({'room': 4, 'why': ['opens']}, p[0]['edge'])
        self.assertEqual(p[0]['density'], {'impenetrable': 3, 'thick': 1})
        self.assertEqual(land_patch.density_class(rooms[3]), 'thick')

    def test_dead_end_with_a_blocked_side_is_an_edge(self):
        row = [['blocked', 'north', 'forest', 'stated', 'q']]
        rooms = world({1: ('Glade', 'plain', [], None), 2: ('Forest', 'plain', [], None)}, [(1, 's', 2)],
                      extra={1: {'terrain': 'FOREST', 'features': row}, 2: {'terrain': 'ROAD'}})
        why = land_patch.edge_reasons(rooms, rooms[1])
        self.assertEqual(why, ['opens', 'blocked', 'dead_end'])


class Edges(unittest.TestCase):
    def rows(self, spec, links, extra=None, cells=None):
        rooms = world(spec, links, extra=extra)
        for i, (x, y) in (cells or {}).items():
            rooms[i] = rooms[i]._replace(x=x, y=y)
        doc = land_compile.compile_world(rooms)
        return land_sides.room_rows(rooms, doc)

    def test_exit_is_walk(self):
        rows = self.rows({1: ('A', 'plain', [], None), 2: ('B', 'plain', [], None)}, [(1, 'e', 2)])
        self.assertEqual(rows['1']['edges']['e'], {'edge': 'walk', 'to': [2]})
        self.assertEqual(rows['1']['edges']['n'], {'edge': 'open', 'why': 'no neighbour'})

    def test_hill_beside_plain_is_a_face_by_words(self):
        rows = self.rows({1: ('Hill', 'hilltop', [], None), 2: ('Path', 'plain', [], None)}, [], cells={1: (0, 0), 2: (1, 0)})
        edge = rows['1']['edges']['e']
        self.assertEqual((edge['edge'], edge['by'], edge['nb']), ('face', 'words', 2))
        self.assertIn('hill', edge['why'])

    def test_one_hill_body_is_smooth(self):
        rows = self.rows({1: ('Hill', 'hilltop', [], None), 2: ('Hill', 'hillside', [], None)}, [], cells={1: (0, 0), 2: (0, 1)})
        self.assertEqual(rows['1']['edges']['n'], {'edge': 'smooth', 'by': 'words', 'nb': 2})
        self.assertEqual(rows['2']['edges']['s']['edge'], 'smooth')

    def test_terrain_only_difference_is_a_face_by_terrain(self):
        rows = self.rows({1: ('A', None, [], None), 2: ('B', None, [], None)}, [], cells={1: (0, 0), 2: (1, 0)},
                         extra={1: {'terrain': 'FIELD'}, 2: {'terrain': 'ROAD'}})
        self.assertEqual(rows['1']['edges']['e']['by'], 'terrain')
        self.assertEqual(rows['1']['edges']['e']['edge'], 'face')

    def test_words_outrank_terrain(self):
        rows = self.rows({1: ('A', 'plain', [], None), 2: ('B', 'plain', [], None)}, [], cells={1: (0, 0), 2: (1, 0)},
                         extra={1: {'terrain': 'FIELD'}, 2: {'terrain': 'HILLS'}})
        self.assertEqual(rows['1']['edges']['e'], {'edge': 'smooth', 'by': 'words', 'nb': 2})

    def test_counts_and_review_rows(self):
        rooms = world({1: ('Hill', 'hilltop', [], None), 2: ('Path', 'plain', [], None)}, [])
        rooms = {1: rooms[1]._replace(x=0, y=0, sides=[{'side': 'east', 'kind': 'open'}]), 2: rooms[2]._replace(x=1, y=0)}
        rows = land_sides.room_rows(rooms, land_compile.compile_world(rooms))
        self.assertEqual(land_edges.counts(rows)['face:words'], 2)
        self.assertEqual(len(land_edges.disagreements(rooms, rows)), 1)


class Looks(Edges):
    """One test per row of the land_looks table (made-up maps): walks via an exit, closed sides via neighbouring cells."""
    def pair(self, here, there, walk, names=('A', 'B'), extra=None):
        spec = {1: (names[0], here, [], None), 2: (names[1], there, [], None)}
        rows = self.rows(spec, [(1, 'e', 2)] if walk else [], extra=extra, cells=None if walk else {1: (0, 0), 2: (1, 0)})
        return rows['1']['edges']['e']

    def test_hill_plain_walk_is_slope_path(self):
        self.assertEqual(self.pair('hilltop', 'plain', True)['look'], 'slope_path')
        self.assertEqual(self.pair('plain', 'hilltop', True)['edge'], 'walk')

    def test_hill_plain_closed_is_steep_bank_or_rock_step_never_slope(self):
        self.assertEqual(self.pair('hilltop', 'plain', False)['look'], 'steep_bank')
        self.assertEqual(self.pair('hilltop', 'plain', False, names=('Gentle Hillside', 'B'))['look'], 'steep_bank')
        edge = self.pair('hilltop', 'plain', False, names=('Cliff Edge', 'B'))
        self.assertEqual((edge['edge'], edge['look']), ('face', 'rock_step'))

    def test_same_family_has_no_look(self):
        self.assertNotIn('look', self.pair('hilltop', 'hillside', False))
        self.assertNotIn('look', self.pair('plain', 'plain', True))

    def test_built_rows(self):
        built = {1: {'terrain': 'INDOORS'}, 2: {'terrain': 'FIELD'}}
        self.assertEqual(self.pair(None, 'plain', True, extra=built)['look'], 'opening')
        edge = self.pair(None, 'plain', False, extra=built)
        self.assertEqual((edge['look'], edge['owner']), ('building_side', 'sides'))

    def test_under_rows(self):
        cave = {1: {'terrain': 'CAVERN'}, 2: {'terrain': 'FIELD'}}
        self.assertEqual(self.pair(None, 'plain', True, extra=cave)['look'], 'cave_mouth')
        self.assertEqual(self.pair('plain', None, False, extra={1: {'terrain': 'FIELD'}, 2: {'terrain': 'TUNNEL'}})['look'], 'rock_wall')
        self.assertEqual(self.pair(None, None, True, extra={1: {'terrain': 'CAVERN'}, 2: {'terrain': 'INDOORS'}})['look'], 'hewn_doorway')
        self.assertEqual(self.pair(None, None, False, extra={1: {'terrain': 'INDOORS'}, 2: {'terrain': 'CAVERN'}})['look'], 'hewn_wall')

    def test_cut_rows(self):
        self.assertEqual(self.pair('plain', 'gully', True)['look'], 'path_down')
        self.assertEqual(self.pair('gully', 'hilltop', True)['look'], 'path_up')
        self.assertEqual(self.pair('gully', 'plain', False)['look'], 'canyon_wall')
        self.assertEqual(self.pair('plain', 'gully', False)['look'], 'rim_edge')

    def test_water_rows(self):
        water = {2: {'terrain': 'WATER'}}
        self.assertEqual(self.pair('plain', 'plain', True, extra=water)['look'], 'ford_or_bank')
        self.assertEqual(self.pair('plain', 'plain', True, names=('A', 'The Ford'), extra=water)['look'], 'ford')
        closed = self.pair('plain', None, False, extra={1: {'terrain': 'FIELD'}, 2: {'terrain': 'WATER'}})
        self.assertEqual(closed['look'], 'bank')

    def test_unknown_family_closed_is_change_with_families(self):
        edge = self.pair('gully', None, False, extra={1: {'terrain': 'FIELD'}, 2: {'terrain': 'CAVERN'}})
        self.assertEqual(edge['look'], 'rock_wall')
        edge = self.pair(None, 'plain', False, extra={1: {'terrain': 'FIELD'}, 2: {'terrain': 'ROAD'}})
        self.assertEqual((edge['look'], edge['families']), ('change', ['unknown', 'low']))


class Writer(unittest.TestCase):
    def test_sides_merge_lc_over_sd2_over_rr6(self):
        rooms = world({1: ('A', 'plain', [['north', '+', 's', 'q']], None)}, [], extra={1: {'features': [['blocked', 'north', 'rocks', 's', 'q']]}})
        room = rooms[1]
        self.assertEqual(land_sides.merge(room)['n'], {'src': 'rr-6', 'v': {'rise': '+', 'blocked': 'rocks'}})
        room = room._replace(sides=[{'side': 'north', 'kind': 'wall'}, {'side': 'up', 'kind': 'roof'}])
        merged = land_sides.merge(room)
        self.assertEqual((merged['n']['src'], merged['u']['src']), ('sd-2', 'sd-2'))
        merged = land_sides.merge(room._replace(land={'sides': {'n': ['wall', 'cliff', 'high', 0.9, 'q']}}))
        self.assertEqual(merged['n'], {'src': 'lc', 'v': ['wall', 'cliff', 'high', 0.9, 'q']})

    def test_room_rows_roles_and_determinism(self):
        rooms = world({1: ('Hill', 'hilltop', [], None), 2: ('Path', 'plain', [], None)}, [(1, 'e', 2)])
        doc = land_compile.compile_world(rooms)
        rows = land_sides.room_rows(rooms, doc)
        self.assertIn('hill:summit', rows['1']['roles'])
        self.assertEqual(rows['1']['name_facts']['forms'], ['hill'])
        self.assertEqual(rows, land_sides.room_rows(rooms, land_compile.compile_world(rooms)))
        self.assertEqual(doc['status'], 'computed')

    def test_contradictions_name_and_calibration_file(self):
        import json
        import tempfile
        rooms = world({1: ('Hill Gully', 'gully', [], None)}, [])
        doc = land_compile.compile_world(rooms)
        found = land_report.contradictions(rooms, doc)
        self.assertEqual(len(found['name']), 1)
        self.assertIn('name', land_report.render(found))
        rows = {'rows': [{'id': 'fall', 'check': 'fall_pair', 'rooms': [1, 2]}, {'id': 'x', 'check': 'skip', 'note': 'n'},
                         {'id': 'gone', 'check': 'perch', 'room': 99, 'min_gap_m': 1}]}
        with tempfile.NamedTemporaryFile('w', suffix='.json', delete=False) as handle:
            json.dump(rows, handle)
        try:
            result = land_calib.calibrate(doc, rooms, handle.name)
        finally:
            os.unlink(handle.name)
        self.assertEqual([r['ok'] for r in result], [None, None, None])


class RealMap(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        try:
            cls.rooms = land_world.load()
        except (OSError, ImportError, KeyError, StopIteration):
            raise unittest.SkipTest('no map in the store')
        if not any(r.reading for r in cls.rooms.values()):
            raise unittest.SkipTest('no readings')
        cls.doc = land_compile.compile_world(cls.rooms)

    def test_ud_pairs_get_gaps_and_trench_names_are_tagged(self):
        counts = self.doc['counts']
        self.assertGreater(counts['ud_pairs'], 500)
        self.assertGreater(counts['ud_pairs_z0_outdoor'], 500)
        trench = [i for i, f in self.doc['name_facts'].items() if set(lexicon.CANYON_FORMS) & set(f['forms'])]
        self.assertGreater(len(trench), 50)

    def test_hill_named_rooms_fall_into_few_bodies(self):
        named = {int(i) for i, f in self.doc['name_facts'].items() if 'hill' in f['forms']
                 and self.rooms[int(i)].area in ('the Road to Tharbad', 'the Road to Fornost', 'the Old East Road')}
        bodies = [h for h in self.doc['hill'] if named & set(h['members'])]
        self.assertGreater(len(named), 300)
        self.assertLess(len(bodies), len(named))     # touching rooms join; the plan's "under 60" assumed bridging, which the user ruled out
        self.counts_seen = len(bodies)

    def test_small_hill_and_the_deck(self):
        if 11781 not in self.rooms or self.rooms[11781].name != 'Small Hill':
            self.skipTest('another map')
        body = next(h for h in self.doc['hill'] if 11781 in h['members'])
        self.assertIn(11781, body['summits'])
        self.assertIn({'room': 11781, 'side': 'west'}, body['flanks'])
        self.assertNotIn('w', self.rooms[11781].exs)
        self.assertEqual(self.doc['perch']['110653']['parent'], 110643)

    def test_objects_against_the_spec_rooms(self):
        d = self.doc
        if 8210 not in self.rooms or self.rooms[8210].name != 'Bottom of a Waterfall':
            self.skipTest('another map')
        pair = next(f for f in d['fall'] if 8210 in f['rooms'])
        self.assertEqual((pair['rooms'], pair['top'], pair['partner']), ([8210, 8211], 8211, 'ud'))
        alone = next(f for f in d['fall'] if 17396 in f['rooms'])
        self.assertEqual((alone['partner'], alone['side']), (None, 'south'))
        trench = next(t for t in d['trench'] if 113034 in t['members'])
        self.assertIn(112730, trench['members'])
        floor = next(t for t in d['trench'] if 6587 in t['members'])
        # FEAT.227: the four deathtrap cells touch, one chasm with the Canyon Floor below it; the trail is its rim
        self.assertTrue({6584, 6587, 119702, 119703} <= set(floor['floors']) and 6790 in floor['members'])
        self.assertTrue({6572, 6573, 6574, 6575, 6576, 6577} <= set(floor['rims']))
        patch = next(p for p in d['patch'] if 118365 in p['members'])
        self.assertIn(118365, [e['room'] for e in patch['edge']])
        self.assertEqual(land_patch.density_class(self.rooms[118365]), 'impenetrable')

    def test_writer_is_deterministic_and_calibration_runs(self):
        import json
        rows = land_sides.room_rows(self.rooms, self.doc)
        again = land_compile.compile_world(self.rooms)
        self.assertEqual(json.dumps(self.doc, sort_keys=True), json.dumps(again, sort_keys=True))
        self.assertGreater(len(rows), 20000)
        calibration = os.path.join(ROOT, 'data', 'vocab', 'land_calibration.json')
        done = land_calib.calibrate(self.doc, self.rooms, calibration)
        self.assertTrue(any(r['ok'] for r in done))


if __name__ == '__main__':
    unittest.main()
