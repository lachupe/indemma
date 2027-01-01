"""The canyon bodies (FEAT.227 round R1): land_compile's canyon compiler (bake/surface/land_trench.py) and the solve's sink
(bake/land/landform_field.py canyon_sinks()), on made-up maps. Rules only: a canyon goes down into the land and the plain stays, its walls
stand its depth, the inside is smooth, exits stay walkable, a deathtrap's drop is deep, water is never under the bed."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.surface import land_compile  # noqa: E402
from bake.surface import land_sides  # noqa: E402
from bake.surface import land_trench  # noqa: E402
from bake.surface.land_world import Room  # noqa: E402
from bake.land import landform_field as lf  # noqa: E402
from bake.shared import solver  # noqa: E402
from bake.shared.grid import STEP_MAX  # noqa: E402

OPP = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e', 'u': 'd', 'd': 'u'}



def land_of(landform, sides=None):
    """The land reading entry of a made-up room: its landform (an rr-6 word is taken through the merge's map) as the lc-3 form."""
    from bake.surface import land_fields
    word = land_fields.EARLIER_FORM.get(landform, landform)
    return {'form': [word if word in land_fields.FORM else 'unknown', 0.7, None], 'sides': sides or {}}

def world(spec, links, extra=None):
    """spec {id: (name, landform, x, y)}; links [(a, letter, b)] both ways; extra {id: {'features', 'deathtrap', 'terrain', 'summary'}}."""
    exits = {i: {} for i in spec}
    for a, letter, b in links:
        exits[a].setdefault(letter, []).append(b)
        exits[b].setdefault(OPP[letter], []).append(a)
    out = {}
    for i, (name, landform, x, y) in spec.items():
        more = (extra or {}).get(i, {})
        reading = {'verdicts': {'indoors': [False, 'x'], 'landform': [landform, 'x'], 'deathtrap': [more.get('deathtrap', False), 'x']},
                   'rises': more.get('rises', []), 'features': more.get('features', []), 'summary': more.get('summary', '')}
        out[i] = Room(i, 'k%d' % i, name, 'A', 0, {d: tuple(sorted(t)) for d, t in exits[i].items()}, reading, None, None,
                      more.get('terrain', 'FIELD'), x, y, land=land_of(landform, more.get('land_sides')))
    return out


def body_of(doc, room):
    return next(t for t in doc['trench'] if room in t['members'])


class Compile(unittest.TestCase):
    def crevice(self, extra=None):
        # plain 1 | crevice 2 - 3 - 4 (east-west), a field north and south of each, a grassland "near a Crevice" at the west end
        spec = {1: ('Grasslands near a Crevice', 'plain', 0, 0), 2: ('Shallow Crevice', 'ravine', 1, 0),
                3: ('A Deep, Narrow Crevice', 'ravine', 2, 0), 4: ('Crevice', 'ravine', 3, 0)}
        spec |= {10 + i: ('Rye Fields', 'plain', i, 1) for i in (1, 2, 3)}
        return world(spec, [(1, 'e', 2), (2, 'e', 3), (3, 'e', 4)], extra)

    def test_a_chain_is_one_body_and_the_room_near_it_is_its_rim(self):
        doc = land_compile.compile_world(self.crevice())
        t = body_of(doc, 3)
        self.assertEqual(t['members'], [2, 3, 4])
        self.assertIn(1, t['rims'])
        self.assertEqual([a for a in t['axis']], [[2, 3], [3, 4]])

    def test_depth_and_width_come_from_the_words(self):
        rows = [['relief', 'cliff_height', 'high', 'stated', 'rising sixty feet above you']]
        t = body_of(land_compile.compile_world(self.crevice({4: {'features': rows}})), 3)['rooms']
        self.assertAlmostEqual(t['4']['depth'], 60 * land_trench.FOOT)          # a number of feet wins
        self.assertGreater(t['3']['depth'], t['2']['depth'])                       # deep over shallow
        self.assertLess(t['3']['bed_half'], land_trench.HALF_CLASS['crevice'])     # narrow
        self.assertEqual(t['3']['walls']['n'], 'wall')                              # a closed side to the fields: walled
        self.assertEqual(t['3']['walls']['e'], 'along')
        many = [['relief', 'cliff_height', 'high', 'stated', 'a thousand feet']]
        t = body_of(land_compile.compile_world(self.crevice({4: {'features': [['relief', 'drop', 'x', 'stated', 'nine hundred feet']] + many}})), 3)
        self.assertLessEqual(max(r['depth'] for r in t['rooms'].values()), land_trench.DEPTH_MOST)

    def test_touching_deathtraps_are_one_chasm_and_deep(self):
        # a trail 1-2 over two deathtrap cells 3, 4 (touching at a corner) beside the canyon floor 5
        spec = {1: ('Canyon Trail', 'cliff_top', 0, 0), 2: ('Canyon Trail', 'cliff_top', 1, 0), 3: ('Canyon', 'ravine', 0, 1),
                4: ('Canyon', 'ravine', 1, 2), 5: ('Canyon Floor', 'ravine', 2, 2)}
        rooms = world(spec, [(1, 'e', 2)], {3: {'deathtrap': True}, 4: {'deathtrap': True},
                                            1: {'rises': [['north', '--', 'c', 'q']]}})
        rooms[1] = rooms[1]._replace(exs={**rooms[1].exs, 'n': (3,)})
        for i in (3, 4):
            rooms[i] = rooms[i]._replace(desc='You fall into the canyon.')
        t = body_of(land_compile.compile_world(rooms), 3)
        self.assertEqual((t['members'], t['floors'], t['rims']), ([3, 4, 5], [3, 4], [1, 2]))
        self.assertTrue(all(t['rooms'][str(i)]['depth'] >= land_trench.FALL_LEAST for i in (3, 4)))

    def test_rim_is_the_land_above_and_a_free_side_is_a_wall(self):
        rooms = world({1: ('Canyon Trail', 'cliff_top', 0, 0), 2: ('Canyon Floor', 'ravine', 0, 1)}, [(1, 'n', 2)])
        doc = land_compile.compile_world(rooms)
        rows = land_sides.room_rows(rooms, doc)
        self.assertEqual(rows['2']['edges']['n']['edge'], 'wall')                  # no room across: the canyon's wall, not open land
        self.assertNotEqual(rows['1']['edges']['s'].get('look'), 'canyon_wall')     # the trail's side away from the cut is no canyon wall
        self.assertEqual(rows['1']['edges']['n']['edge'], 'walk')

    def test_a_bridge_spans_its_canyon_and_never_sinks_in_it(self):
        # a deck over the crevice (a room drawn as a bridge, the settle's): never a member whatever its words, listed on the body it spans
        rooms = self.crevice()
        rooms[5] = rooms[3]._replace(id=5, name='A Rope Bridge over the Crevice', x=2, y=-1)
        doc = land_compile.compile_world(rooms, bridges={'5'})
        self.assertFalse(any(5 in t['members'] for t in doc['trench']))
        self.assertIn('5', body_of(doc, 3)['bridges'])

    def test_a_deck_over_a_member_spans_it_from_its_banks(self):
        # a deck a storey over the crevice's middle (its own cell), walking onto the fields 11 and 13 beside: it spans member 3
        rooms = self.crevice()
        rooms[11] = rooms[11]._replace(exs={'e': (5,)})
        rooms[13] = rooms[13]._replace(exs={'w': (5,)})
        rooms[5] = rooms[3]._replace(id=5, name='Rope Bridge', z=1, exs={'w': (11,), 'e': (13,)}, desc='It spans a deep ravine.')
        doc = land_compile.compile_world(rooms, bridges={'5'})
        t = body_of(doc, 3)
        self.assertEqual((t['spans'], t['banks']), ({'5': [3]}, {'5': [11, 13]}))
        self.assertFalse(any(t.get('gorge') for t in doc['trench']))          # a deck over a body makes no gorge of its own

    def test_a_deck_in_a_members_cell_on_its_storey_spans_it(self):
        # a hand stands the deck and the canyon floor under it in one cell on one storey (MAPEDIT.73 H, 115363 over 115326): it spans
        # that member, and makes no gorge of its own across the canyon
        rooms = self.crevice()
        rooms[11] = rooms[11]._replace(exs={'e': (5,)})
        rooms[13] = rooms[13]._replace(exs={'w': (5,)})
        rooms[5] = rooms[3]._replace(id=5, name='Stone Bridge', exs={'w': (11,), 'e': (13,)}, desc='The bridge spans the deep canyon below.')
        doc = land_compile.compile_world(rooms, bridges={'5'})
        t = body_of(doc, 3)
        self.assertEqual(t['spans'], {'5': [3]})
        self.assertFalse(any(t.get('gorge') for t in doc['trench']))

    def test_a_deck_over_no_member_is_a_gorge_of_its_own(self):
        # a bridge over a ravine its words name, no canyon member under it: a body with no members, its axis across the span
        rooms = world({1: ('A Field', 'plain', 0, 0), 2: ('A Field', 'plain', 2, 0)}, [])
        rooms[3] = rooms[1]._replace(id=3, name='Rope Bridge', x=1, exs={'w': (1,), 'e': (2,)},
                                     desc='A rope bridge spans a deep ravine. North the ravine narrows and is lost to the mountain.')
        gorges = [t for t in land_compile.compile_world(rooms, bridges={'3'})['trench'] if t.get('gorge')]
        self.assertEqual(len(gorges), 1)
        g = gorges[0]['gorge']
        self.assertEqual((gorges[0]['members'], g['deck'], g['along'], g['river']), ([], '3', 'x', False))
        self.assertLess(g['reach'][0], g['reach'][1])                           # short to the north, as its words say
        rooms[3] = rooms[3]._replace(desc='A stout bridge.')
        self.assertFalse(any(t.get('gorge') for t in land_compile.compile_world(rooms, bridges={'3'})['trench']))

    def test_a_deathtrap_alone_is_no_body(self):
        # FIX.493 (the user, at Zirakzigil's peak: "The death trap is just an EXIT"): a fall in no canyon, and a chain of deathtraps
        # alone (a lone "Crevice" deathtrap), is no body: no bed, no walls, no plate; the room stepping in owns the drop (side_facts)
        rooms = world({1: ('Redhorn Pass', 'plain', 0, 0), 2: ('Rocky Drop', 'plain', 1, 0), 3: ('Below the Rocky Hill', 'plain', 2, 0)},
                      [(1, 'e', 2)], {2: {'deathtrap': True}})
        rooms[2] = rooms[2]._replace(exs={}, desc='You fall to your death.')
        self.assertFalse(any(2 in t['members'] for t in land_compile.compile_world(rooms)['trench']))
        rooms[2] = rooms[2]._replace(name='Bottom of a Crevice')
        self.assertFalse(any(2 in t['members'] for t in land_compile.compile_world(rooms)['trench']))

    def test_only_a_room_on_the_land_is_a_bed(self):
        # a room the bake lays off the land (not in the settle's surface_ids: a cave behind a ravine's mouth, read outdoors) has no
        # plate, so it is never a member nor a fall cell; the body is the rooms on the land
        rooms = self.crevice()
        doc = land_compile.compile_world(rooms, surface={str(i) for i in rooms if i != 3})
        self.assertFalse(any(3 in t['members'] for t in doc['trench']))
        self.assertTrue(doc['trench'])

    def test_indoors_never(self):
        rooms = world({1: ('Crevice', 'ravine', 0, 0)}, [])
        rooms[1] = rooms[1]._replace(reading={**rooms[1].reading, 'verdicts': {**rooms[1].reading['verdicts'], 'indoors': [True, 'x']}})
        self.assertEqual(land_compile.compile_world(rooms)['trench'], [])


def land(bodies, edges):
    """A Land from bodies [{members, floors, rooms: {id: {depth, walls}}}] and edges {room: {letter: entry}}."""
    return lf.from_docs({'trench': bodies}, {'rooms': {i: {'edges': e} for i, e in edges.items()}})


class Solve(unittest.TestCase):
    # the plain p1 | c1 - c2 - c3 | the fields f1, f2, f3 north of each member; c1 walks west to p1 (an exit), c3's east side is free
    def made(self, depth=4.6):
        members = ['c1', 'c2', 'c3']
        rooms = {c: {'depth': depth, 'walls': {'n': 'wall', 's': 'wall', 'e': 'along', 'w': 'along'}} for c in members}
        rooms['c1']['walls']['w'] = 'exit'
        rooms['c3']['walls']['e'] = 'wall'
        edges = {'c1': {'w': {'edge': 'walk', 'to': ['p1']}, 'e': {'edge': 'walk', 'to': ['c2']}, 'n': {'edge': 'face', 'nb': 'f1'}},
                 'c2': {'w': {'edge': 'walk', 'to': ['c1']}, 'e': {'edge': 'walk', 'to': ['c3']}, 'n': {'edge': 'face', 'nb': 'f2'}},
                 'c3': {'w': {'edge': 'walk', 'to': ['c2']}, 'e': {'edge': 'wall'}, 'n': {'edge': 'face', 'nb': 'f3'}}}
        height = {'p1': 10.0, 'c1': 10.0, 'c2': 10.0, 'c3': 10.0, 'f1': 10.0, 'f2': 10.0, 'f3': 10.0}
        limits = [('p1', 'c1', STEP_MAX), ('c1', 'c2', STEP_MAX), ('c2', 'c3', STEP_MAX)]
        return land([{'members': members, 'floors': [], 'rooms': rooms}], edges), height, limits

    def sink(self, the_land, height, limits, least=None):
        def clamp(_more):
            solver.clamp_steps(height, lf.canyon_clamps(limits, the_land, lambda a, b: (False, False)))
        return lf.sink_canyons(height, the_land, set(height), set(), clamp, least)

    def test_walls_stand_and_the_plain_stays(self):
        the_land, height, limits = self.made()
        before = dict(height)
        self.sink(the_land, height, limits)
        for c, f in (('c2', 'f2'), ('c3', 'f3')):
            self.assertGreaterEqual(height[f] - height[c], 4.6 - lf.CANYON_TOLERANCE)
        for outside in ('p1', 'f1', 'f2', 'f3'):
            self.assertEqual(height[outside], before[outside])                     # byte-identical outside the body

    def test_the_canyon_wins_over_an_exit(self):
        # the user, 2026-11-12: a canyon is as deep as its words; a walk out of a walled member becomes a notch or steps, never a ramp
        the_land, height, limits = self.made(depth=10.0)
        self.sink(the_land, height, limits)
        self.assertEqual(height['p1'], 10.0)                                     # the plain stays
        for c, f in (('c1', 'f1'), ('c2', 'f2'), ('c3', 'f3')):
            self.assertGreaterEqual(height[f] - height[c], 10.0 - lf.CANYON_TOLERANCE)
        self.assertEqual([s[:2] for s in lf.canyon_steps(height, the_land, limits)], [('c1', 'p1')])   # the exit to cut: counted
        for a, b, limit in limits[1:]:                                           # along the bed every walk keeps its limit
            self.assertLessEqual(abs(height[a] - height[b]), limit + 1e-6)

    def test_a_member_with_no_wall_ramps_to_its_exit(self):
        the_land, height, limits = self.made(depth=10.0)
        for row in the_land.canyons[0]['rooms'].values():
            row['walls'] = {k: ('along' if v == 'wall' else v) for k, v in row['walls'].items()}
        height['c1'] = 0.0
        solver.clamp_steps(height, lf.canyon_clamps(limits, the_land, lambda a, b: (False, False)))
        self.assertEqual(height['p1'], 10.0)
        self.assertAlmostEqual(height['c1'], 10.0 - STEP_MAX)                     # the member rises to the walk, the plain held
        self.assertEqual(lf.canyon_steps(height, the_land, limits), [])

    def test_a_step_outside_every_body_is_never_clamped_again(self):
        # a walk between two rooms of no canyon is the solve's, not the sink's: a hill's face the solve let stand over its limit stays
        # (a re-clamp of every walk let the hills' lifts go: a whole massif fell 20)
        the_land, height, limits = self.made(depth=10.0)
        height['f1'] = 30.0
        limits = limits + [('f1', 'f2', STEP_MAX)]
        self.assertNotIn(('f1', 'f2'), [c[:2] for c in lf.canyon_clamps(limits, the_land, lambda a, b: (False, False))])
        self.sink(the_land, height, limits)
        self.assertEqual((height['f1'], height['f2']), (30.0, 10.0))

    def test_the_floor_slopes_the_way_its_words_say(self):
        # each member sinks to its own depth under its rim; the words of the line (a lower member, an upper one) still hold after the
        # sink: c3's rim stands high, its depth would leave it over c2, but the words say c3 lies lower (115325: "slopes up to the
        # north and down to the south" while the rims rose south)
        the_land, height, limits = self.made(depth=4.0)
        height.update({'f1': 30.0, 'f2': 20.0, 'f3': 40.0})
        rises = lf.slope_rises({'c2': [('c3', -2.0, 1.0), ('c1', 2.0, 1.0)]}, {'c1', 'c2', 'c3'})
        self.assertEqual(rises, [('c2', 'c1'), ('c3', 'c2')])
        sinks = lf.canyon_sinks(height, the_land, rises=rises)
        h = {i: height[i] - sinks.get(i, 0.0) for i in height}
        self.assertLessEqual(h['c3'], h['c2'] - lf.SLOPE_LEAST + 1e-9)
        self.assertLessEqual(h['c2'], h['c1'] - lf.SLOPE_LEAST + 1e-9)
        for i in ('p1', 'f1', 'f2', 'f3'):
            self.assertEqual(sinks.get(i, 0.0), 0.0)                              # only members sink

    def test_words_both_ways_say_nothing(self):
        the_land, height, _ = self.made(depth=1.0)
        a = lf.canyon_sinks(dict(height), the_land)
        b = lf.canyon_sinks(dict(height), the_land, rises=[('c2', 'c3'), ('c3', 'c2')])
        self.assertEqual(a, b)

    def test_never_under_the_water_beside_it(self):
        the_land, height, limits = self.made(depth=10.0)
        self.sink(the_land, height, limits, least={'c2': 8.0})
        self.assertGreaterEqual(height['c2'], 8.0)

    def test_inside_is_smooth(self):
        the_land, height, _ = self.made(depth=10.0)
        sinks = lf.canyon_sinks(height, the_land)
        h = {i: height[i] - sinks.get(i, 0.0) for i in height}
        self.assertLessEqual(abs(h['c2'] - h['c3']), STEP_MAX + 1e-9)
        self.assertLessEqual(abs(h['c1'] - h['c2']), STEP_MAX + 1e-9)

    def test_a_step_into_a_fall_is_no_walk(self):
        the_land = land([{'members': ['t'], 'floors': ['t'], 'rooms': {'t': {'depth': 13.8, 'walls': {'s': 'wall'}}}}],
                        {'t': {'s': {'edge': 'face', 'nb': 'r'}}})
        self.assertEqual(lf.canyon_clamps([('r', 't', STEP_MAX)], the_land, lambda a, b: (False, False)), [])
        height = {'r': 20.0, 't': 20.0}
        self.sink(the_land, height, [('r', 't', STEP_MAX)])
        self.assertGreaterEqual(height['r'] - height['t'], 13.8 - lf.CANYON_TOLERANCE)

    def test_a_deck_clears_the_member_under_it(self):
        # a deck over c2 standing at its banks f1, f3 (not solved itself): c2 at least settle.BRIDGE_CLEARANCE under the lower bank,
        # the banks and the deck never moved for it
        from bake.land.settle import BRIDGE_CLEARANCE
        the_land, height, limits = self.made(depth=1.0)
        the_land.canyons[0].update(spans={'d': ['c2']}, banks={'d': ['f1', 'f3']})
        height['f1'] = 12.0
        self.sink(the_land, height, limits)
        self.assertLessEqual(height['c2'], 10.0 - BRIDGE_CLEARANCE + 1e-6)
        self.assertEqual((height['f1'], height['f3']), (12.0, 10.0))
        for a, b, limit in limits[1:]:                                           # the bed stays smooth round it
            self.assertLessEqual(abs(height[a] - height[b]), limit + 1e-6)

    def test_story_rows_keep_only_standing_walls(self):
        the_land, height, limits = self.made()
        pairs = lf.canyon_pairs(the_land)
        self.assertIn(('f2', 'c2', 4.6), pairs)
        self.assertEqual(lf.canyon_rows(pairs, height), [])                       # nothing stands yet
        self.sink(the_land, height, limits)
        self.assertIn(('f2', 'c2', 4.6, lf.FACE_WEIGHT), lf.canyon_rows(pairs, height))


class CrossingWays(unittest.TestCase):
    def rows(self, rooms, member, **settings):
        return {i: row.get('crossing') for i, row in body_of(land_compile.compile_world(rooms, **settings), member)['rooms'].items()}

    def path(self, extra=None, links=((1, 'n', 2), (2, 'n', 3))):
        return world({1: ('Greenway', 'plain', 0, 0), 2: ('Greenway in a Gorge', 'ravine', 0, 1), 3: ('Greenway', 'plain', 0, 2)}, list(links), extra)

    def test_a_path_in_and_out_is_a_crossing(self):
        self.assertEqual(self.rows(self.path(), 2), {'2': [1, 3]})

    def test_one_way_in_is_a_destination(self):
        self.assertEqual(self.rows(self.path(links=[(1, 'n', 2)]), 2), {'2': None})

    def test_a_one_way_drop_and_a_climb_are_no_way(self):
        rooms = self.path()
        rooms[2] = rooms[2]._replace(exs={'s': (1,)})
        self.assertEqual(self.rows(rooms, 2), {'2': None})
        for climbing, letter in ((2, 'n'), (3, 's')):
            rooms = self.path()
            rooms[climbing] = rooms[climbing]._replace(climbs=frozenset(letter))
            self.assertEqual(self.rows(rooms, 2), {'2': None})

    def test_water_and_rooms_off_the_land_are_no_way(self):
        self.assertEqual(self.rows(self.path({3: {'terrain': 'WATER'}}), 2), {'2': None})
        self.assertEqual(self.rows(self.path({3: {'deathtrap': True}}), 2), {'2': None})
        self.assertEqual(self.rows(self.path(), 2, surface={'1', '2'}), {'2': None})

    def test_a_river_member_is_no_crossing_and_a_stated_dry_one_is(self):
        rooms = self.path({2: {'terrain': 'SHALLOW'}})
        self.assertEqual(self.rows(rooms, 2), {'2': None})
        laid, record = land_compile.dry_laid(rooms, {'natural': {'2': 'FIELD'}, 'dry': {'2': 'bed'}})
        self.assertIn('2', record)
        self.assertEqual(self.rows(laid, 2), {'2': [1, 3]})

    def test_two_rooms_with_a_way_each_are_crossed_together(self):
        rooms = world({1: ('Road', 'plain', 0, 0), 2: ('Road in a Gully', 'ravine', 1, 0), 3: ('Road in a Gully', 'ravine', 2, 0),
                       4: ('Road', 'plain', 3, 0)}, [(1, 'e', 2), (2, 'e', 3), (3, 'e', 4)])
        self.assertEqual(self.rows(rooms, 2), {'2': [1], '3': [4]})

    def test_a_path_along_a_longer_canyon_is_no_crossing(self):
        rooms = world({i: ('Road' if i in (1, 5) else 'Road in a Canyon', 'plain' if i in (1, 5) else 'ravine', i, 0) for i in range(1, 6)},
                      [(i, 'e', i + 1) for i in range(1, 5)])
        self.assertEqual(self.rows(rooms, 3), {'2': None, '3': None, '4': None})


class CrossingDip(unittest.TestCase):
    def made(self, count, ways, depth=10.0, rim=10.0):
        members = ['%d' % (100 + k) for k in range(count)]
        rooms, edges, height, limits = {}, {}, {}, []
        for k, c in enumerate(members):
            rooms[c] = {'depth': depth, 'walls': {'n': 'wall', 's': 'wall'}}
            edges[c] = {'n': {'edge': 'face', 'nb': '2' + c}, 's': {'edge': 'face', 'nb': '3' + c}}
            for letter, step in (('w', -1), ('e', 1)):
                if 0 <= k + step < count:
                    edges[c][letter] = {'edge': 'walk', 'to': [members[k + step]]}
            height.update({c: rim, '2' + c: rim, '3' + c: rim})
            if k:
                limits.append((members[k - 1], c, STEP_MAX))
        for c, outside in ways.items():
            if outside:
                rooms[c]['crossing'] = sorted(outside)
            for j, level in outside.items():
                height[j] = level
                limits.append((c, j, STEP_MAX))
        return land([{'members': members, 'floors': [], 'rooms': rooms}], edges), height, limits

    def sunk(self, the_land, height, limits, least=None, rises=()):
        before = dict(height)

        def clamp(_more):
            solver.clamp_steps(height, lf.canyon_clamps(limits, the_land, lambda a, b: (False, False)))
        lf.sink_canyons(height, the_land, set(height), set(), clamp, least, rises=rises, limits=limits)
        for i in set(height) - set(lf.canyon_rooms(the_land)):
            self.assertEqual(height[i], before[i])
        self.assertEqual(lf.walks_broken(before, height, the_land, limits), [])
        self.assertEqual(lf.crossings_deepest(height, the_land), [])
        return height

    def test_one_room_dips_by_the_set_amount(self):
        height = self.sunk(*self.made(1, {'100': {'8': 10.0, '9': 10.0}}))
        self.assertAlmostEqual(height['100'], 10.0 - lf.CROSSING_DIP)

    def test_two_rooms_dip_together(self):
        height = self.sunk(*self.made(2, {'100': {'8': 10.0}, '101': {'9': 10.0}}))
        self.assertAlmostEqual(height['100'], 10.0 - lf.CROSSING_DIP)
        self.assertAlmostEqual(height['101'], 10.0 - lf.CROSSING_DIP)

    def test_a_longer_canyon_ramps_down_from_its_crossing_to_its_depth(self):
        the_land, height, limits = self.made(6, {'100': {'8': 10.0, '9': 10.0}})
        self.sunk(the_land, height, limits)
        self.assertAlmostEqual(height['100'], 10.0 - lf.CROSSING_DIP)
        self.assertLessEqual(height['105'], 0.0 + lf.CANYON_TOLERANCE)
        for a, b, limit in limits:
            self.assertLessEqual(abs(height[a] - height[b]), limit + 0.01)

    def test_both_walks_keep_their_limit_where_the_path_climbs_through(self):
        height = self.sunk(*self.made(1, {'100': {'8': 12.2, '9': 8.0}}))
        self.assertAlmostEqual(height['100'], 12.2 - STEP_MAX)

    def test_ways_further_apart_than_two_walks_never_lift_the_path(self):
        the_land, height, limits = self.made(1, {'100': {'8': 20.0, '9': 8.0}})
        self.sunk(the_land, height, limits)
        self.assertAlmostEqual(height['100'], 8.0 - lf.CROSSING_DIP)

    def test_two_crossed_rooms_keep_the_walk_between_them(self):
        height = self.sunk(*self.made(2, {'100': {'8': 12.4}, '101': {'9': 8.0}}))
        self.assertLessEqual(abs(height['100'] - height['101']), STEP_MAX + 1e-6)
        self.assertAlmostEqual(height['100'], 10.0)

    def test_two_paths_over_one_canyon_leave_the_room_between_them_the_deepest(self):
        height = self.sunk(*self.made(3, {'100': {'8': 10.5, '9': 10.5}, '102': {'6': 7.6, '7': 7.6}}))
        self.assertAlmostEqual(height['100'], 10.5 - lf.CROSSING_DIP)
        self.assertAlmostEqual(height['101'], height['100'] - STEP_MAX)
        self.assertGreaterEqual(height['102'], height['101'] - 1e-6)

    def test_a_quarry_with_one_way_in_keeps_its_depth(self):
        the_land, height, limits = self.made(1, {'100': {}})
        height['8'] = 10.0
        self.sunk(the_land, height, limits + [('100', '8', STEP_MAX)])
        self.assertAlmostEqual(height['100'], 0.0)

    def test_a_shallow_canyon_is_never_shallower_than_its_crossing(self):
        height = self.sunk(*self.made(3, {'100': {'8': 10.0, '9': 10.0}}, depth=0.5))
        self.assertGreaterEqual(height['100'], min(height['101'], height['102']) - 1e-6)

    def test_words_of_a_lower_room_do_not_pull_the_crossing_under_it(self):
        the_land, height, limits = self.made(3, {'100': {'8': 10.0, '9': 10.0}})
        self.sunk(the_land, height, limits, rises=[('100', '101')])
        self.assertAlmostEqual(height['100'], 10.0 - lf.CROSSING_DIP)

    def test_it_never_sinks_under_the_water_beside_it(self):
        height = self.sunk(*self.made(1, {'100': {'8': 10.0, '9': 10.0}}), least={'100': 9.6})
        self.assertAlmostEqual(height['100'], 9.6)

    def test_a_deck_over_it_wins_over_the_dip(self):
        from bake.land.settle import BRIDGE_CLEARANCE
        the_land, height, limits = self.made(1, {'100': {'8': 10.0, '9': 10.0}})
        the_land.canyons[0].update(spans={'7': ['100']}, banks={'7': ['2100', '3100']})
        height['7'] = 10.0
        self.sunk(the_land, height, limits)
        self.assertLessEqual(height['100'], 10.0 - BRIDGE_CLEARANCE + 1e-6)

    def test_a_body_with_no_wall_sinks_nothing(self):
        the_land, height, limits = self.made(1, {'100': {'8': 10.0, '9': 10.0}})
        the_land.canyons[0]['rooms']['100']['walls'] = {'n': 'none', 's': 'none'}
        self.sunk(the_land, height, limits)
        self.assertEqual(height['100'], 10.0)

    def test_a_walk_pushed_over_its_limit_is_reported(self):
        from bake.verification.checks import verify_canyon_walks
        the_land, height, limits = self.made(1, {'100': {'8': 10.0, '9': 10.0}})
        before = dict(height)
        height['100'] = 5.0
        broken = lf.walks_broken(before, height, the_land, limits)
        self.assertEqual({(a, b) for a, b, *_ in broken}, {('100', '8'), ('100', '9')})
        verdicts = []

        def expect(ok, line, check, count=None):
            self.fail(line)
        expect.note = lambda check, line, walks: verdicts.append((check, walks))
        for rows in ([], broken):
            verify_canyon_walks({'heights': {'canyons': {'by_window': {'a': {'walks_broken': rows, 'crossings_deepest': []}}}}}, expect)
        self.assertEqual(verdicts, [('canyon_walks', 0), ('canyon_walks', 2)])


class SlopeWords(unittest.TestCase):
    # bake/land/room_heights.py slope_cues(): a sentence naming one direction says its slope; one naming more under a slope's verb is read
    # clause by clause; a view (SEEN) says nothing of the ground
    def cues(self, text):
        from bake.shared.slope_words import slope_cues
        return slope_cues({'desc': text})

    def test_one_direction(self):
        self.assertEqual(self.cues('The path climbs steeply to the north.'), [('north', 1)])

    def test_two_directions_clause_by_clause(self):
        self.assertEqual(self.cues('This rocky canyon slopes up to the north and down to the south, while thick rock walls block '
                                   'passage to the east and west.'), [('north', 1), ('south', -1)])

    def test_no_slope_verb_no_cue(self):
        self.assertEqual(self.cues('Walls block the way to the east and west.'), [])

    def test_a_view_says_nothing(self):
        self.assertEqual(self.cues('Far to the north you see mountains rising high, and to the south the land is lower.'), [])


if __name__ == '__main__':
    unittest.main()


class StoryOwnsNoCanyonFloor(unittest.TestCase):
    """A canyon body owns its members' floors: the hand's `share` or `level` over two members of one body is not held (it made Deep
    Canyon one flat floor); one over rooms of no body still is."""

    def test_a_share_over_a_body_is_not_held(self):
        import json
        import tempfile
        from bake.land import story
        room = lambda x: {'x': x, 'y': 0, 'z': 0, 'name': 'A Canyon', 'desc': '', 'terrain': 'HILLS', 'exits': []}
        rooms = {str(i): room(i) for i in range(1, 5)}
        rows = [{'id': 'HS.1', 'kind': 'share', 'rooms': ['1', '2'], 'reason': 'one floor', 'author': 'the user', 'made': '2026-10-18'},
                {'id': 'HS.2', 'kind': 'share', 'rooms': ['3', '4'], 'reason': 'one floor', 'author': 'the user', 'made': '2026-10-18'}]
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, 'heights_hand.json')
            with open(path, 'w') as handle:
                json.dump({'statements': rows}, handle)
            begun = story.story_begin(rooms, set(rooms), set(), hand_path=path, canyons=[['1', '2']])
        why = {row['id']: (row['held'], row['why']) for row in begun['statements']}
        self.assertEqual(why['HS.1'], (False, 'canyon_body'))
        self.assertEqual(begun['unions'], [['3', '4']])
