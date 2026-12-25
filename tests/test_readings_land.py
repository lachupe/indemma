"""tools/readings_land.py: the checks of the land reading's answers (made-up rooms), the earlier-data fallback of merge,
and a prepare -> answers -> check -> merge round on a run folder written by hand. Rules only, no map."""
# reads: world
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_land as rl  # noqa: E402

TEXT = ('The walls of this canyon are steep and hang over. The canyon floor is littered with small rocks. '
        'A wide fissure leads into the hill to the north.')


def record(terrain='HILLS', exits=None, **extra):
    r = {'key': 'k:1', 'text_hash': 'h1', 'name': 'Deep Canyon', 'terrain': terrain, 'description': TEXT,
         'exits': exits if exits is not None else {}}
    r.update(extra)
    return r


def answer(**kw):
    a = {'cover': {'base': [], 'accents': [], 'state': 'unknown'}, 'form': ['unknown', 0.2, None], 'sides': {},
         'rock': ['unknown', None, 0.2, None], 'notice': ['nothing special', 'none', 'none', 0.2, None]}
    a.update(kw)
    return a


class Checks(unittest.TestCase):
    def run_check(self, rec, **kw):
        return rl.check_answer(rec, answer(**kw))

    def test_quote_not_in_text_is_discarded(self):
        out, room = self.run_check(record(), form=['trench_floor', 0.9, 'a quote that is not here'])
        self.assertNotIn('form', out)
        self.assertEqual(room.discards, ['form: quote_not_found'])

    def test_quote_at_0_2_is_dropped_and_answer_kept(self):
        out, room = self.run_check(record(), form=['flat', 0.2, 'canyon floor is littered'])
        self.assertEqual(out['form'], ['flat', 0.2, None])
        self.assertEqual(room.discards, [])

    def test_conf_normalised_and_bad_conf_discarded(self):
        out, _ = self.run_check(record(), form=['trench_floor', 0.8, 'The canyon floor is'])
        self.assertEqual(out['form'][1], 0.7)
        out, room = self.run_check(record(), form=['trench_floor', 0.6, 'The canyon floor is'])
        self.assertNotIn('form', out)

    def test_vocabulary(self):
        out, room = self.run_check(record(), form=['canyonish', 0.4, None])
        self.assertNotIn('form', out)
        self.assertIn('form: vocabulary', room.discards)

    def test_shares_normalised(self):
        base = [['gravel', 3, 0.7, 'littered with small rocks'], ['bare_earth', 1, 0.4, None]]
        out, _ = self.run_check(record(), cover={'base': base, 'accents': [], 'state': 'unknown'})
        self.assertAlmostEqual(sum(r[1] for r in out['cover']['base']), 1.0)

    def test_cover_on_water_discarded(self):
        base = [['gravel', 1.0, 0.7, 'littered with small rocks']]
        out, room = self.run_check(record('WATER'), cover={'base': base, 'accents': [], 'state': 'unknown'})
        self.assertEqual(out['cover']['base'], [])
        self.assertIn('cover: cover_on_water', room.discards)

    def test_base_word_cross_check(self):
        base = [['crop_grain', 1.0, 0.9, 'canyon floor is littered']]
        out, room = self.run_check(record(), cover={'base': base, 'accents': [], 'state': 'unknown'})
        self.assertEqual(out['cover']['base'][0][2], 0.4)
        self.assertEqual(room.counts['base_word_miss'], 1)

    def test_side_without_direction_word_keeps_its_row_and_is_counted(self):
        sides = {'e': ['wall', 'canyon', 'high', 0.9, 'steep and hang over']}
        out, room = self.run_check(record(), sides=sides)
        self.assertEqual(out['sides']['e'][3], 0.9)
        self.assertEqual(room.counts['side_no_direction_word'], 1)

    def test_none_kind_only_with_level(self):
        out, room = self.run_check(record(), sides={'n': ['wall', 'none', 'low', 0.4, None]})
        self.assertEqual(out['sides'], {})

    def test_way_in_required_for_cave_building_and_up_down_exits(self):
        rec = record(exits={'north': {'to_terrain': 'CAVERN'}, 'up': {'to_terrain': 'HILLS'}, 'east': {'to_terrain': 'FIELD'}})
        out, room = self.run_check(rec, way_in={'u': ['climb', 0.9, 'The canyon floor is'], 'e': ['walk', 0.2, None]})
        self.assertEqual(out['way_in']['n'], ['unknown', 0.2, None])
        self.assertEqual(out['way_in']['u'], ['climb', 0.9, 'The canyon floor is'])
        self.assertEqual(room.counts['missing_way_in'], 1)
        plain = dict(record(), description='Open grass.')
        out, room = rl.check_answer(plain, answer(way_in={'w': ['drop', 0.4, None]}))
        self.assertEqual(out['way_in'], {})
        self.assertIn('way_in.w: no_exit', room.discards)

    def test_095_only_in_name_facts_and_quote_from_the_name(self):
        out, room = self.run_check(record(), form=['trench_floor', 0.95, 'The canyon floor is'])
        self.assertEqual(out['form'], ['trench_floor', 0.9, 'The canyon floor is'])   # the text's top tier, not the name's
        self.assertEqual(room.discards, [])
        out, room = self.run_check(record(), name_facts={'form': ['trench_floor', 0.95, 'Canyon']})
        self.assertEqual(out['name_facts'], {'form': ['trench_floor', 0.95, 'Canyon']})
        out, room = self.run_check(record(), name_facts={'form': ['trench_floor', 0.95, 'The canyon floor']})
        self.assertEqual(out['name_facts'], {})
        self.assertEqual(room.discards, ['name_facts.form: quote_not_found'])
        out, room = self.run_check(record(), name_facts={'form': ['canyonish', 0.95, 'Canyon'], 'moon': ['x', 0.95, 'Canyon']})
        self.assertEqual(sorted(room.discards), ['name_facts.form: vocabulary', 'name_facts.moon: vocabulary'])

    def test_form_and_notice_are_required_and_long_quotes_kept(self):
        out, room = rl.check_answer(record(), {'cover': {'base': [], 'accents': [], 'state': 'unknown'}, 'sides': {},
                                               'rock': ['unknown', None, 0.2, None]})
        self.assertEqual(sorted(room.discards), ['form: required_missing', 'notice: required_missing'])
        self.assertEqual(room.counts['missing_notice'], 1)
        rec = dict(record(), description='The scarp to the north is cut with many small channels - too steep to climb.')
        out, room = self.run_check(rec, sides={'n': ['wall', 'scarp', 'high', 0.7,
                                                     'The scarp to the north is cut with many small channels']})
        self.assertIn('n', out['sides'])

    def test_notice_shape_and_worth(self):
        good = ['rocky canyon floor', 'canyon', 'kit', 0.9, 'The canyon floor is littered']
        out, _ = self.run_check(record(), notice=good)
        self.assertEqual(out['notice'][2], 'kit')
        for bad in (['one', 'canyon', 'kit', 0.9, 'The canyon floor'], ['rocky canyon floor', 'Canyon!', 'kit', 0.9, 'The canyon floor'],
                    ['rocky canyon floor', 'canyon', 'famous', 0.9, 'The canyon floor']):
            out, room = self.run_check(record(), notice=bad)
            self.assertNotIn('notice', out)
            self.assertEqual(len(room.discards), 1)

    def test_amount_and_look_are_verbatim(self):
        cover = {'base': [], 'accents': [['stones', 'small rocks', 'patches', 0.9, 'littered with small rocks'],
                                         ['boulders', 'many', 'patches', 0.9, 'littered with small rocks']], 'state': 'unknown'}
        out, room = self.run_check(record(), cover=cover,
                                   props=[['rocks', 'littered', 'small', 0.9, 'littered with small rocks'],
                                          ['rocks', 'three', 'Black Dragon', 0.9, 'littered with small rocks']])
        self.assertEqual([r[1] for r in out['cover']['accents']], ['small rocks', None])
        self.assertEqual([r[1:3] for r in out['props']], [['littered', ['small']], [None, None]])
        self.assertEqual(sorted(room.discards), ['cover.accents.amount: verbatim_not_found', 'props.amount: verbatim_not_found',
                                                 'props.look: verbatim_not_found'])

    def test_prop_look_keeps_every_phrase_and_the_whole_sentence(self):
        rec = dict(record(), description='A huge banner tops the small bluff to the east, showing a hideous black dragon as a warning to invaders.')
        out, room = rl.check_answer(rec, answer(props=[['banner', None, ['huge', 'hideous black dragon'], 0.9,
            'A huge banner tops the small bluff to the east, showing a hideous black dragon as a warning to invaders']]))
        self.assertEqual(out['props'][0][2], ['huge', 'hideous black dragon'])

    def test_trees_enclosure_ceiling_floor(self):
        rec = dict(record('FOREST'), description='Surrounded by densely packed pine trees, this glade is closed. The tall ceiling.')
        out, room = rl.check_answer(rec, answer(
            trees=['impenetrable', ['pine', 'oak'], 'old', 'closed', {'n': 'ends', 'x': 'ends'}, 0.9, 'densely packed pine trees'],
            enclosure=['trees', 'nes', 0.9, 'Surrounded by densely packed pine trees'],
            ceiling_m=[6, 0.4, 'The tall ceiling'], floor=['deck', 'unknown', 0.4, None]))
        self.assertEqual(out['trees'][:5], ['impenetrable', ['pine'], 'old', 'closed', {'n': 'ends'}])
        self.assertEqual(out['enclosure'][:2], ['trees', ['e', 'n', 's']])
        self.assertEqual(out['ceiling_m'][0], 6.0)
        self.assertEqual(out['floor'][0], 'deck')
        self.assertEqual(sorted(room.discards), ['trees.edge: vocabulary', 'trees.species: species_not_found'])
        for field, bad in (('trees', ['dense', [], 'old', 'closed', {}, 0.9, 'x']), ('enclosure', ['water', 'all', 0.4, None]),
                           ('ceiling_m', [-3, 0.4, None]), ('floor', ['ledge', 'unknown', 0.4, None])):
            out, room = rl.check_answer(rec, dict(answer(), **{field: bad}))
            self.assertNotIn(field, out)
            self.assertEqual(len(room.discards), 1)

    def test_indoors_answers_no_land(self):
        rec = dict(record('INDOORS'))
        out, room = rl.check_answer(rec, answer(
            form=['trench_floor', 0.9, 'The canyon floor is'], sides={'e': ['wall', 'canyon', 'high', 0.7, 'walls of this canyon']},
            cover={'base': [['gravel', 1.0, 0.7, 'littered with small rocks']], 'accents': [], 'state': 'unknown'},
            floor=['built_plane', 'unknown', 0.9, 'The canyon floor is'],
            road={'surface': ['dirt', 'unknown', 0.4, None], 'verge': []}))
        self.assertNotIn('form', out)
        self.assertNotIn('road', out)
        self.assertEqual((out['sides'], out['cover']['base']), ({}, []))
        self.assertEqual(out['floor'][0], 'built_plane')

    def test_a_deathtrap_indoors_keeps_its_land_form(self):
        rec = dict(record('INDOORS'), deathtrap=True)
        out, room = rl.check_answer(rec, answer(form=['trench_floor', 0.7, 'The canyon floor is']))
        self.assertEqual(out['form'], ['trench_floor', 0.7, 'The canyon floor is'])
        plain = dict(record('INDOORS'))
        out, room = rl.check_answer(plain, answer(form=['trench_floor', 0.7, 'The canyon floor is']))
        self.assertNotIn('form', out)

    def test_every_base_cover_has_words_for_its_quote(self):
        self.assertEqual([c for c in rl.COVER_BASE if c != 'unknown' and c not in rl.SIGNAL], [])

    def test_road_surface_needs_its_word(self):
        rec = dict(record('ROAD'), name='Worn Trail', description='The dusty trail runs on. Tall grass grows on either side of the way.')
        out, room = rl.check_answer(rec, answer(road={'surface': ['dirt', 'worn', 0.9, 'The dusty trail runs on'],
                                                      'verge': [['tall_grass', 'both', 0.9, 'Tall grass grows on either side']]}))
        self.assertEqual(out['road']['surface'][0], 'dirt')
        self.assertEqual(out['road']['verge'], [['tall_grass', 'both', 0.9, 'Tall grass grows on either side']])
        # the ROAD terrain is no evidence of dirt: a surface whose quote lacks its word is unknown, the condition stays
        out, room = rl.check_answer(rec, answer(road={'surface': ['dirt', 'worn', 0.4, 'Worn Trail'], 'verge': []}))
        self.assertEqual(out['road']['surface'], ['unknown', 'worn', 0.4, 'Worn Trail'])
        self.assertEqual(room.counts['road_surface_word_miss'], 1)
        out, room = rl.check_answer(rec, answer(road={'surface': ['cobbles', 'unknown', 0.2, None], 'verge': []}))
        self.assertEqual(out['road']['surface'][0], 'unknown')
        out, room = rl.check_answer(rec, answer(road={'surface': ['dirt', 'worn', 0.9, 'The dusty trail runs on'],
                                                      'verge': [['tall_grass', 'up', 0.9, 'Tall grass grows'], ['lava', 'both', 0.4, None]]}))
        self.assertEqual(out['road']['verge'], [])
        self.assertEqual(room.discards, ['road.verge: vocabulary', 'road.verge: vocabulary'])

    def test_floor_material_needs_its_word(self):
        rec = dict(record('INDOORS'), description='The floor is laid with worn flagstones. Two dwarves guard an orc prisoner.')
        out, room = rl.check_answer(rec, answer(floor=['built_plane', 'flagstones', 0.9, 'laid with worn flagstones']))
        self.assertEqual(out['floor'], ['built_plane', 'flagstones', 0.9, 'laid with worn flagstones'])
        out, room = rl.check_answer(rec, answer(floor=['built_plane', 'marble', 0.9, 'laid with worn flagstones']))
        self.assertEqual(out['floor'][:2], ['built_plane', 'unknown'])
        self.assertEqual(room.counts['floor_material_word_miss'], 1)

    def test_builder_needs_a_people_word(self):
        rec = dict(record('INDOORS'), description='This hall was hewn by dwarves long ago. An orc prisoner sits in chains.')
        out, room = rl.check_answer(rec, answer(builder=['dwarven', 0.9, 'hewn by dwarves long ago']))
        self.assertEqual(out['builder'], ['dwarven', 0.9, 'hewn by dwarves long ago'])
        out, room = rl.check_answer(rec, answer(builder=['orcish', 0.7, 'hewn by dwarves long ago']))
        self.assertNotIn('builder', out)
        self.assertEqual(room.discards, ['builder: people_word_missing'])
        out, room = rl.check_answer(rec, answer(builder=['natural', 0.4, None]))
        self.assertEqual(out['builder'], ['natural', 0.4, None])
        out, room = rl.check_answer(rec, answer(builder=None))
        self.assertNotIn('builder', out)
        self.assertEqual(room.discards, [])

    def test_accent_size_whole_needs_a_covering_word_or_the_name(self):
        rec = dict(record('FIELD'), name='Stinging Nettles',
                   description='The slope is covered in thistles. A rock covered with moss. Some nettles grow by a wall. '
                               'A few roses grow by the gate.')
        accents = [['thistles', None, 'whole', 0.9, 'The slope is covered in thistles'],
                   ['nettles', None, 'whole', 0.95, 'Stinging Nettles'],
                   ['roses', 'A few', 'whole', 0.9, 'A few roses grow by the gate'],
                   ['nettles', 'Some', 'few', 0.9, 'Some nettles grow by a wall'],
                   ['holly', None, 'few', 0.9, 'Some nettles grow by a wall'],
                   ['thistles', None, 'huge', 0.9, 'The slope is covered in thistles']]
        out, room = rl.check_answer(rec, answer(cover={'base': [], 'accents': accents, 'state': 'unknown'}))
        self.assertEqual([r[2] for r in out['cover']['accents']], ['whole', 'whole', 'patches', 'few'])
        self.assertEqual(room.counts['accent_whole_lowered'], 1)
        self.assertEqual(room.discards, ['cover.accents: vocabulary', 'cover.accents: vocabulary'])

    def test_accent_size_a_line_is_never_whole(self):
        rec = dict(record('FIELD'), name='The Great Hedge', description='The great hedge looms. Small bushes lining the road.')
        accents = [['hedge', None, 'whole', 0.9, 'The great hedge looms'],
                   ['bushes', None, 'whole', 0.9, 'Small bushes lining the road']]
        out, room = rl.check_answer(rec, answer(cover={'base': [], 'accents': accents, 'state': 'unknown'}))
        self.assertEqual([r[2] for r in out['cover']['accents']], ['patches', 'patches'])

    def test_parse_tolerates_fence_and_blank(self):
        rows, bad = rl.parse_text('```json\n{"key": "a"}\n\nnot json\n```\n')
        self.assertEqual((len(rows), bad), (1, 1))


class Scope(unittest.TestCase):
    def test_forest_and_indoors_in_cave_exit_in_city_out(self):
        def room(terrain, z=0, exs=None):
            return dict(name='a', desc='x', terrain=terrain, at=[0, 0, z], exs=exs or {}, xf={}, mob=[], load=[])
        mm = {1: room('FOREST'), 2: room('FIELD'), 3: room('FIELD', 1), 4: room('INDOORS', 2), 5: room('CITY'),
              6: room('CITY', 0, {'n': [7]}), 7: room('CAVERN'), 8: room('FIELD', 1, {'n': [7]})}
        self.assertEqual([i for i in mm if rl.in_scope(mm, i)], [1, 2, 4, 8])

    def test_earlier_carries_the_sides_reading(self):
        sd2 = {'sides': [{'side': 'north', 'kind': 'cliff', 'where': 'here', 'height': 'high', 'rock': None, 'quote': 'q'}],
               'self': {'on': 'valley_floor'}}
        out = rl.earlier_of(None, {}, 'k', sd2)
        self.assertEqual(out['sd2'], {'sides': [['north', 'cliff', 'here', 'high', None]], 'on': 'valley_floor'})


class Round(unittest.TestCase):
    def test_check_and_merge_with_earlier_fallback(self):
        with tempfile.TemporaryDirectory() as run:
            earlier = {'landform': ['ravine', 'stated', 'The canyon floor is'],
                       'rows': [['relief', 'cliff', 'north', 'stated', 'wide fissure leads into the']]}
            rec = record(earlier=earlier)
            with open(os.path.join(run, 'manifest.json'), 'w') as f:
                json.dump({'prompt': 'lc-2', 'requests': {'land-0001': {'keys': ['k:1', 'k:2']}}, 'inputs': {'k:1': rec}}, f)
            with open(os.path.join(run, 'job.json'), 'w') as f:
                json.dump({'model': 'claude-sonnet-5-5'}, f)
            os.makedirs(os.path.join(run, 'out'))
            line = dict(answer(), key='k:1')
            with open(os.path.join(run, 'out', 'land-0001.txt'), 'w') as f:
                f.write(json.dumps(line) + '\n')
            entries = rl.merge([run], '2026-11-11')
            e = entries['k:1']
            self.assertEqual(e['reader'], {'model': 'claude-sonnet-5-5', 'prompt': 'lc-2', 'date': '2026-11-11', 'input_hash': 'h1'})
            self.assertEqual(e['form'][0], 'trench_floor')
            self.assertEqual(e['source']['form'], 'earlier')
            self.assertEqual(e['sides']['n'][0], 'wall')
            self.assertEqual(e['source']['sides.n'], 'earlier')

    def test_merge_takes_the_date_from_the_runs_job_before_the_fallback(self):
        with tempfile.TemporaryDirectory() as run:
            rec = record()
            with open(os.path.join(run, 'manifest.json'), 'w') as f:
                json.dump({'prompt': 'lc-3', 'requests': {'land-0001': {'keys': ['k:1']}}, 'inputs': {'k:1': rec}}, f)
            with open(os.path.join(run, 'job.json'), 'w') as f:
                json.dump({'model': 'claude-sonnet-5-5', 'date': '2026-12-22'}, f)
            os.makedirs(os.path.join(run, 'out'))
            line = dict(answer(), key='k:1')
            with open(os.path.join(run, 'out', 'land-0001.txt'), 'w') as f:
                f.write(json.dumps(line) + '\n')
            entries = rl.merge([run], '2026-11-11')
            self.assertEqual(entries['k:1']['reader']['date'], '2026-12-22')


if __name__ == '__main__':
    unittest.main()
