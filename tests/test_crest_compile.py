"""The crest lines, pass tops and vantages (FEAT.227 Ridges A): land_compile's crest compiler (bake/surface/land_crest.py) on made-up maps.
Rules only: a crest is one line per hill body along its ridge, its cross-section follows the words (a knife ridge is the walk tube with
steep faces, a broad one a wide strip), a face only where the words say the land falls, and a pass's top is seated by its own side words
(cut, crest, shelf) with the crossing where the road goes over a ridge. Nothing here moves land."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.surface import land_compile  # noqa: E402
from bake.surface import land_crest  # noqa: E402
from bake.surface.land_world import Room  # noqa: E402

OPP = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e'}



def land_of(landform, sides=None):
    """The land reading entry of a made-up room: its landform (an rr-6 word is taken through the merge's map) as the lc-3 form."""
    from bake.surface import land_fields
    word = land_fields.EARLIER_FORM.get(landform, landform)
    return {'form': [word if word in land_fields.FORM else 'unknown', 0.7, None], 'sides': sides or {}}

def world(spec, links, extra=None):
    """spec {id: (name, landform, x, y)}; links [(a, letter, b)] both ways; extra {id: {'summary', 'sides', 'features'}}."""
    exits = {i: {} for i in spec}
    for a, letter, b in links:
        exits[a].setdefault(letter, []).append(b)
        exits[b].setdefault(OPP[letter], []).append(a)
    out = {}
    for i, (name, landform, x, y) in spec.items():
        more = (extra or {}).get(i, {})
        reading = {'verdicts': {'indoors': [False, 'x'], 'landform': [landform, 'x']}, 'rises': [],
                   'features': more.get('features', []), 'summary': more.get('summary', '')}
        out[i] = Room(i, 'k%d' % i, name, 'A', 0, {d: tuple(sorted(t)) for d, t in exits[i].items()}, reading,
                      more.get('sides'), None, 'MOUNTAINS', x, y, land=land_of(landform))
    return out


def side(letter, sense):
    return {'side': {'n': 'north', 'e': 'east', 's': 'south', 'w': 'west'}[letter], 'kind': 'steep_slope', 'sense': sense, 'quote': ''}


def crest_of(doc, room):
    return next(c for c in doc['crest'] if room in c['line'] or room in c['lone'])


class Crests(unittest.TestCase):
    def ridge(self, extra=None):
        # Base of a Ridge 1 -> Broad Ridge 2 -> Narrow Ridge 3 -> High Ridge 4, south to north
        spec = {1: ('Base of a Ridge', 'hillside', 0, 0), 2: ('Broad Ridge', 'ridge', 0, 1), 3: ('Narrow Ridge', 'ridge', 0, 2),
                4: ('High Ridge', 'ridge', 0, 3)}
        return world(spec, [(1, 'n', 2), (2, 'n', 3), (3, 'n', 4)], extra)

    def test_one_crest_per_chain_along_its_axis(self):
        doc = land_compile.compile_world(self.ridge())
        crest = crest_of(doc, 3)
        self.assertEqual(sum(1 for c in doc['crest'] if c['line']), 1)
        self.assertEqual(crest['line'], [1, 2, 3, 4])              # "Base of a Ridge" names the ridge too
        self.assertEqual(crest['axis'], 90.0)                      # south to north
        self.assertEqual(crest['walked'], [[a, b] for a, b in zip(crest['line'], crest['line'][1:])])

    def test_the_words_set_the_cross_section(self):
        doc = land_compile.compile_world(self.ridge({3: {'summary': 'A knife-edged ridge, sheer drops on either side.'}}))
        rooms = crest_of(doc, 3)['rooms']
        self.assertEqual(rooms['3']['half'], 0.0)                  # the walk tube only
        self.assertEqual(rooms['3']['angle'], land_crest.SHEER)
        self.assertEqual((rooms['3']['sides']['e'], rooms['3']['sides']['w']), ('face', 'face'))
        self.assertEqual(rooms['2']['half'], land_crest.HALF_BROAD)
        self.assertLess(rooms['2']['angle'], 60.0)

    def test_a_face_only_where_the_land_falls(self):
        doc = land_compile.compile_world(self.ridge({3: {'sides': [side('e', 'down'), side('w', 'up')]}}))
        sides = crest_of(doc, 3)['rooms']['3']['sides']
        self.assertEqual((sides['e'], sides['w'], sides['n'], sides['s']), ('face', 'rise', 'along', 'along'))
        self.assertEqual(crest_of(doc, 4)['rooms']['4']['sides']['e'], 'open')      # the words say nothing: never forced

    def test_no_face_on_a_side_whose_words_say_gentle_slope(self):
        # "soil has formed on the shallower eastern face" (Barren Ridge 110321) falls east, but gently: never a crest face there; the
        # room across saying its side toward the crest slopes gently counts as well (the census: sides gentle_slope -> C)
        gentle = {'side': 'east', 'kind': 'gentle_slope', 'sense': 'down', 'quote': '', 'where': 'here'}
        across = {'side': 'east', 'kind': 'gentle_slope', 'sense': 'up', 'quote': '', 'where': 'here'}
        rooms = self.ridge({3: {'sides': [gentle, side('w', 'down')]}, 2: {'summary': 'Sheer drops on both hands.'}})
        rooms[5] = world({5: ('Grassy Slope', 'hillside', -1, 1)}, [], {5: {'sides': [across]}})[5]
        line = crest_of(land_compile.compile_world(rooms), 3)['rooms']
        self.assertEqual((line['3']['sides']['e'], line['3']['sides']['w']), ('gentle', 'face'))   # its own words
        self.assertEqual((line['2']['sides']['w'], line['2']['sides']['e']), ('gentle', 'face'))   # the words across

    def test_a_lone_crest_room_makes_no_line(self):
        rooms = world({1: ('A Narrow Ridge', 'ridge', 0, 0), 2: ('Rocky Slope', 'hillside', 1, 0)}, [(1, 'e', 2)])
        doc = land_compile.compile_world(rooms)
        self.assertEqual(crest_of(doc, 1)['line'], [])
        self.assertEqual(doc['counts']['crest']['lone'], 1)

    def test_a_bridge_named_room_is_no_crest(self):
        rooms = world({1: ('Stone Bridge', 'built', 0, 0), 2: ('Road', 'plain', 1, 0)}, [(1, 'e', 2)])
        self.assertEqual(land_compile.compile_world(rooms)['crest'], [])


class PassTops(unittest.TestCase):
    def road(self, top_sides, top_summary='This must be the highest point in the pass, the path descends both ways.'):
        # The Pass 1 -e- The Pass 2 (top) -s- The Pass 3 -e- The Pass 4 (over a ridge)
        spec = {i: ('The Pass', 'slope', x, y) for i, (x, y) in {1: (0, 0), 2: (1, 0), 3: (1, -1), 4: (2, -1)}.items()}
        extra = {2: {'summary': top_summary, 'sides': top_sides}, 4: {'summary': 'The path curves over a ridge trailing down the mountain.'}}
        return world(spec, [(1, 'e', 2), (2, 's', 3), (3, 'e', 4)], extra)

    def saddle(self, rooms):
        found = land_crest.saddles(rooms)
        self.assertEqual(len(found), 1)
        return found[0]

    def test_rock_rising_on_two_meeting_hands_is_a_shelf(self):
        s = self.saddle(self.road([side('n', 'up'), side('e', 'up')]))
        self.assertEqual((s['top'], s['seat'], s['crossing']), (2, 'shelf', 4))

    def test_rock_on_both_hands_is_a_cut_and_drops_on_both_a_crest(self):
        rooms = world({1: ('The Pass', 'slope', 0, 0), 2: ('The Pass', 'slope', 1, 0), 3: ('The Pass', 'slope', 2, 0)},
                      [(1, 'e', 2), (2, 'e', 3)], {2: {'summary': 'The highest point of the pass.', 'sides': [side('n', 'up'), side('s', 'up')]}})
        self.assertEqual(self.saddle(rooms)['seat'], 'cut')
        rooms[2] = rooms[2]._replace(sides=[side('n', 'down'), side('s', 'down')])
        self.assertEqual(self.saddle(rooms)['seat'], 'crest')

    def test_the_road_own_sides_seat_nothing(self):
        s = self.saddle(self.road([side('w', 'down'), side('s', 'down')]))      # both are the road's own ways
        self.assertEqual(s['seat'], 'open')

    def test_a_pass_with_no_top_words_has_no_saddle(self):
        self.assertEqual(land_crest.saddles(self.road([], top_summary='A windy stretch of road.')), [])


if __name__ == '__main__':
    unittest.main()
