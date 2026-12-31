"""The land reading first (FEAT.289): the lc-3 land reading's `form` (the land's shape) and `rock` (the rock of a room's faces) are
read in ONE place, bake/surface/land_world.py (form_row(), rock_row()), carried on the compiled room_land row with their source, and every
land compiler step and the face families read them from there. Rules on made-up rooms, and a lint that forbids the old ways:

  - no land compiler module but land_world.py reads the rr-6 `landform` verdict (the merge's `earlier` fill and, for a room the land
    reading never read, land_world's own fallback replace it);
  - no lc layer loader of its own (load_lc, LC_LAYER: the land reading is joined on the Room by land_world.load());
  - no face family from chalk or sandstone words (the land reading reads the rock; bake/planes/abrupt_face.py ROCK_FACE maps it);
  - no canyon material from the rr-6 relief cliff_material row.

    python3 -m unittest tests.test_land_reading_first
"""
import glob
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
from bake.surface import land_compile  # noqa: E402
from bake.surface import land_hills  # noqa: E402
from bake.surface import land_sides  # noqa: E402
from bake.surface import land_trench  # noqa: E402
from bake.surface import land_world  # noqa: E402
from bake.surface.land_world import Room  # noqa: E402
from bake.planes import abrupt_face as af  # noqa: E402

FORBIDDEN = {
    'tools/land_*.py': (re.compile(r"""['"]landform['"]"""), re.compile(r"""\bload_lc\b|\bLC_LAYER\b|readings_land\.json['"]""")),
    'bake/planes/face_kinds.py': (re.compile(r'\bwords\.(?:CHALK|SANDSTONE)\b|\b(?:CHALK|SANDSTONE)_WORDS\b'),),
    'bake/planes/abrupt_face.py': (re.compile(r'\bwords\.(?:CHALK|SANDSTONE)\b'),),
    'bake/surface/land_trench.py': (re.compile(r'cliff_material'),),
}
FORBIDDEN['bake/surface/land_*.py'] = FORBIDDEN['tools/land_*.py']
HOME = 'bake/surface/land_world.py'     # the one reader of the rr-6 landform verdict (the fallback for a room the land reading never read)


def room(i, form=None, rock=None, sides=None, reading=None, desc='', exs=None, read=True, terrain='FIELD', name='A', x=None, y=None):
    land = None
    if read:
        land = {'form': [form or 'unknown', 0.7, None], 'rock': [rock or 'unknown', None, 0.7, None], 'sides': sides or {}}
    return Room(i, 'k%d' % i, name, 'A', 0, exs or {}, reading or {'verdicts': {'indoors': [False, 'x']}}, None, None, terrain, x, y,
                desc, land)


class OldWaysGone(unittest.TestCase):
    def test_forbidden(self):
        found = []
        for pattern, rules in FORBIDDEN.items():
            for path in sorted(glob.glob(os.path.join(ROOT, pattern))):
                rel = os.path.relpath(path, ROOT).replace(os.sep, '/')
                if rel == HOME:
                    continue
                with open(path, encoding='utf-8') as handle:
                    for n, line in enumerate(handle, 1):
                        found += ['%s:%d %s' % (rel, n, line.strip()) for rule in rules if rule.search(line)]
        self.assertEqual(found, [])


class FormAndRock(unittest.TestCase):
    def test_form_is_the_land_reading_with_its_source(self):
        self.assertEqual(land_world.form_row(room(1, 'hilltop')), {'v': 'hilltop', 'conf': 0.7, 'src': 'lc-3'})
        filled = room(1, 'ridge')._replace(land={'form': ['ridge', 0.4, None], 'source': {'form': 'earlier'}})
        self.assertEqual(land_world.form_row(filled)['src'], 'earlier')
        self.assertIsNone(land_world.form(room(1, 'unknown')))

    def test_a_read_room_never_falls_back_to_rr6(self):
        rr6 = {'verdicts': {'landform': ['summit', 'stated', 'q']}}
        self.assertIsNone(land_world.form(room(1, 'unknown', reading=rr6)))         # the merge already took what it trusts
        self.assertEqual(land_world.form_row(room(1, reading=rr6, read=False)), {'v': 'hilltop', 'conf': 0.7, 'src': 'rr-6'})
        guessed = {'verdicts': {'landform': ['summit', 'guess', 'q']}}
        self.assertIsNone(land_world.form(room(1, reading=guessed, read=False)))

    def test_rock_is_the_land_reading_words_only_for_an_unread_room(self):
        self.assertEqual(land_world.rock_row(room(1, rock='granite')), {'v': 'granite', 'tint': None, 'conf': 0.7, 'src': 'lc-3'})
        self.assertIsNone(land_world.rock(room(1, desc='White limestone cliffs.')))      # read, none named: the reader decided
        self.assertEqual(land_world.rock_row(room(1, desc='White limestone cliffs.', read=False))['v'], 'chalk')
        self.assertEqual(land_world.rock_row(room(1, desc='Red sandstone.', read=False))['src'], 'words')

    def test_the_compiled_row_carries_form_and_rock(self):
        rooms = {1: room(1, 'hilltop', 'limestone'), 2: room(2, 'flat')}
        rows = land_sides.room_rows(rooms, land_compile.compile_world(rooms))
        self.assertEqual((rows['1']['form']['v'], rows['1']['rock']['v'], rows['1']['rock']['src']), ('hilltop', 'limestone', 'lc-3'))
        self.assertNotIn('rock', rows['2'])
        self.assertEqual(rows['2']['form']['v'], 'flat')


class Hints(unittest.TestCase):
    def test_hill_members_are_the_hill_forms_only(self):
        rooms = {i: room(i, f) for i, f in enumerate(('hilltop', 'hillside', 'ridge', 'downs', 'flat', 'slope', 'cliff_top', 'plateau'), 1)}
        self.assertEqual(land_hills.members_of(rooms, {}), [1, 2, 3, 4])

    def test_tops_and_crests_by_form(self):
        rooms = {1: room(1, 'ridge', exs={'e': (2,)}), 2: room(2, 'ridge', exs={'w': (1,), 'e': (3,)}), 3: room(3, 'hilltop', exs={'w': (2,)})}
        self.assertEqual(land_hills.summits_of(rooms, [1, 2, 3], {}), [3])
        self.assertEqual(land_hills.ridge_line(rooms, [1, 2, 3], {}), [1, 2, 3])

    def test_a_trench_floor_is_a_canyon_member_its_rim_is_not(self):
        rooms = {1: room(1, 'trench_floor', exs={'e': (2,), 'n': (3,)}, x=0, y=0), 2: room(2, 'trench_floor', exs={'w': (1,)}, x=1, y=0),
                 3: room(3, 'trench_rim', exs={'s': (1,)}, x=0, y=1)}
        bodies = land_trench.trenches(rooms, {}, {1: 0.0, 2: 0.0, 3: 0.0})
        self.assertEqual([b['members'] for b in bodies], [[1, 2]])
        self.assertEqual(bodies[0]['rims'], [3])

    def test_a_room_the_hand_lists_as_not_canyon_leaves_its_body(self):
        # MAPEDIT.1146: land_hand.json's not_canyon (15267, a cleft on the Redhorn ledge road): the listed room is no member and no
        # fall cell of any body; the rest of its body stays as it was, its side toward the listed room an exit instead of "along"
        rooms = {i: room(i, 'trench_floor', exs={k: v for k, v in (('w', (i - 1,)), ('e', (i + 1,))) if 1 <= v[0] <= 3}, x=i, y=0)
                 for i in (1, 2, 3)}
        whole = land_trench.trenches(rooms, {}, {1: 0.0, 2: 0.0, 3: 0.0})
        cut = land_trench.trenches(rooms, {}, {1: 0.0, 2: 0.0, 3: 0.0}, not_canyon=['3'])
        self.assertEqual([b['members'] for b in whole], [[1, 2, 3]])
        self.assertEqual([b['members'] for b in cut], [[1, 2]])
        self.assertNotIn('3', cut[0]['rooms'])
        self.assertEqual(cut[0]['rooms']['1'], whole[0]['rooms']['1'])
        self.assertEqual(cut[0]['rooms']['2']['walls'], dict(whole[0]['rooms']['2']['walls'], e='exit'))
        self.assertEqual({k: v for k, v in cut[0]['rooms']['2'].items() if k != 'walls'},
                         {k: v for k, v in whole[0]['rooms']['2'].items() if k != 'walls'})
        self.assertEqual(land_trench.trenches(rooms, {}, {1: 0.0, 2: 0.0, 3: 0.0}, not_canyon=['1', '2', '3']), [])

    def test_a_whole_body_the_hand_lists_goes_and_the_gorge_upstream_stays(self):
        gorge = {i: room(i, 'trench_floor', exs={k: (j,) for k, j in (('w', i - 1), ('e', i + 1)) if j in span}, x=i, y=0)
                 for span in ((1, 2), (4, 5, 6)) for i in span}
        gorge[3] = room(3, 'flat', exs={}, x=3, y=0)
        levels = dict.fromkeys(gorge, 0.0)
        whole = land_trench.trenches(gorge, {}, levels)
        self.assertEqual([b['members'] for b in whole], [[1, 2], [4, 5, 6]])
        self.assertEqual(land_trench.trenches(gorge, {}, levels, not_canyon=['1', '2']), whole[1:])

    def test_a_room_the_hand_lists_as_not_crest_gets_no_crest_faces(self):
        # MAPEDIT.1307: land_hand.json's not_crest (8549 On a Ridge, 8548 On the Edge, squeezed into 8546's cell): a listed room is no line
        # room and no lone crest, so no knife faces; the rest of the hill's crest stays as it was
        from bake.surface import land_crest
        knife = 'This is a narrow ridge. You see the ground far below you on both sides.'
        falls = {'verdicts': {'indoors': [False, 'x']}, 'rises': [['east', '--', 'stated'], ['west', '--', 'stated']]}
        rooms = {i: room(i, 'ridge', exs={k: v for k, v in (('s', (i - 1,)), ('n', (i + 1,))) if 1 <= v[0] <= 3}, x=0, y=i, desc=knife,
                         reading=falls) for i in (1, 2, 3)}
        hills = [{'members': [1, 2, 3], 'ridge': [1, 2, 3]}]
        h_rel = {1: 0.0, 2: 0.0, 3: 0.0}
        whole = land_crest.crests(rooms, hills, h_rel)
        self.assertEqual(whole[0]['line'], [1, 2, 3])
        self.assertIn('face', whole[0]['rooms']['3']['sides'].values(), 'the knife ridge has faces')
        cut = land_crest.crests(rooms, hills, h_rel, not_crest=['3'])
        self.assertEqual(cut[0]['line'], [1, 2])
        self.assertNotIn('3', cut[0]['rooms'])
        self.assertNotIn(3, cut[0]['lone'])
        self.assertEqual(land_crest.crests(rooms, hills, h_rel, not_crest=['1', '2', '3']), [], 'no crest room, no crest')

    def test_the_hand_not_crest_list_needs_its_provenance(self):
        import tempfile
        from bake.inputs.hand_readers import read_land_extras
        rows = [{'id': 'NR.1', 'room': '8549', 'reason': 'almost no place to stand', 'author': 'the user', 'made': '2026-11-29'},
                {'id': 'NR.2', 'room': '8548'}]
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, 'land_hand.json')
            with open(path, 'w') as handle:
                json.dump({'schema': 1, 'not_crest': rows}, handle)
            self.assertEqual(read_land_extras(path)['not_crest'], ['8549'])

    def test_the_hand_not_canyon_list_needs_its_provenance(self):
        import tempfile
        from bake.inputs.hand_readers import read_land_extras
        rows = [{'id': 'NC.1', 'room': '15267', 'reason': 'a cleft on the ledge road', 'author': 'the user', 'made': '2026-11-21'},
                {'id': 'NC.2', 'room': '1'}]
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, 'land_hand.json')
            with open(path, 'w') as handle:
                json.dump({'schema': 1, 'not_canyon': rows}, handle)
            self.assertEqual(read_land_extras(path)['not_canyon'], ['15267'])

    def test_the_hand_not_hill_list_needs_its_provenance(self):
        import tempfile

        from bake.inputs.hand_readers import read_land_extras

        rows = [{'id': 'NH.1', 'room': '120824', 'reason': 'a path beside the hills', 'author': 'the user', 'made': '2026-11-12'},
                {'id': 'NH.2', 'room': '1'}]
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, 'land_hand.json')
            with open(path, 'w') as handle:
                json.dump({'schema': 1, 'not_hill': rows}, handle)
            self.assertEqual(read_land_extras(path)['not_hill'], ['120824'])

    def test_the_hand_level_floor_list_needs_its_provenance(self):
        import tempfile

        from bake.inputs.hand_readers import read_land_extras

        rows = [{'id': 'LF.1', 'room': '8343', 'reason': 'a pen with an even floor', 'author': 'the user', 'made': '2026-12-27'},
                {'id': 'LF.2', 'room': '1'}]
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, 'land_hand.json')
            with open(path, 'w') as handle:
                json.dump({'schema': 1, 'level_floor': rows}, handle)
            self.assertEqual(read_land_extras(path)['level_floor'], ['8343'])

    def test_a_river_in_a_gorge_never_walls_its_open_water_side(self):
        # a river (water rooms read trench_floor) leaving its gorge through a side with no exit the hand lists as open water: that side is
        # "water", its other closed sides stay the gorge's walls; with no list every closed side is a wall
        gorge = {'verdicts': {'indoors': [False, 'x']}, 'features': [['relief', 'cliff', 'walls', 'stated', 'steep walls of the gorge']]}
        rooms = {1: room(1, 'trench_floor', terrain='RAPIDS', exs={'s': (2,)}, x=0, y=0, reading=gorge),
                 2: room(2, 'trench_floor', terrain='WATER', exs={'n': (1,)}, x=0, y=-1, reading=gorge)}
        bodies = land_trench.trenches(rooms, {}, {1: 0.0, 2: 0.0}, open_sides={'1': ['east']})
        self.assertEqual(bodies[0]['rooms']['1']['walls'], {'e': 'water', 'n': 'wall', 's': 'along', 'w': 'wall'})
        self.assertEqual(bodies[0]['rooms']['2']['walls']['e'], 'wall')
        plain = land_trench.trenches(rooms, {}, {1: 0.0, 2: 0.0})
        self.assertEqual(plain[0]['rooms']['1']['walls']['e'], 'wall')
        sea = land_trench.trenches(rooms, {}, {1: 0.0, 2: 0.0}, open_sides={'1': []})     # an open_sea row with no sides: every side
        self.assertEqual(sea[0]['rooms']['1']['walls'], {'e': 'water', 'n': 'water', 's': 'along', 'w': 'water'})

    def test_the_canyon_class_and_its_material_from_the_reading(self):
        walls = {'n': ['wall', 'canyon', 'high', 0.9, 'q']}
        self.assertEqual(land_trench._form({}, room(1, 'trench_floor', sides=walls)), 'canyon')
        self.assertEqual(land_trench._form({}, room(1, 'trench_floor')), 'ravine')
        self.assertEqual(land_trench._form({}, room(1, 'gully', sides=walls)), 'gully')

    def test_a_brook_bank_is_earth_or_rock_by_the_read_rock(self):
        brook = dict(terrain='WATER', exs={}, x=0, y=0)
        self.assertEqual(land_trench.bank_of(room(1, 'gully', 'earth_bank', **brook), 'gully', {}, {}), 'earth')
        self.assertEqual(land_trench.bank_of(room(1, 'gully', 'granite', **brook), 'gully', {}, {}), 'rock')

    def test_every_read_rock_names_a_face_family(self):
        from bake.surface import land_fields
        from bake.planes import face_kinds as fk
        for family in land_fields.ROCK_FAMILY:
            if family != 'unknown':
                self.assertIn(af.ROCK_FACE[family], fk.KINDS)


if __name__ == '__main__':
    unittest.main()
