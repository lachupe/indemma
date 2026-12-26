"""The props decisions (FEAT.126 stage 2, bake/props/decide.py) on synthetic rooms: the precedence of the reading over the
word rules, the closed outcome set, a doorway resolved once, an exit archway becoming the side's opening, and the ported
rules of the old readings layer (where a prop stands, the Y.13 looks, frontage). Rules any correct data meets, not today's map."""
import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
import json  # noqa: E402
from bake.props import decide as pb  # noqa: E402
from bake.props import registry as pr  # noqa: E402
from bake.props import flag_sets as pfs  # noqa: E402
import props_reread as rr7  # noqa: E402

REG = pr.load()
SETS = pr.flag_sets()
ON = copy.deepcopy(REG)
for _row in ON.values():
    if _row.get('words_fill') is False:
        _row['words_fill'] = True
with open(pb.RULES, encoding='utf-8') as _f:
    RULES = json.load(_f)
DESC = 'A natural archway of living rock stands to the east. Pale flowers grow here. A big stone has been set in the road.'


def prop(kind, e, **more):
    p = {'kind': kind, 'what': more.pop('what', kind), 'where': more.pop('where', 'here'), 'e': e}
    p.update(more)
    return p


def word(kind, side='', rule='r', evidence='x', appearance=''):
    return {'kind': kind, 'side': side, 'rule': rule, 'evidence': evidence, 'appearance': appearance, 'source': 'description'}


def bake(props=(), features=(), exits=None, words=(), doors=(), open_=('east',), desc=DESC, read=True, reg=None,
         hand=None, terrain='FIELD', variant=-1, room=None, rr7_items=None, contents=None, sets=None, rules=None):
    mm = {1: dict({'name': 'Room', 'desc': desc, 'contents': '', 'terrain': terrain}, **(room or {}))}
    reading = {'props': list(props), 'features': list(features), 'exits': exits or {}}
    dump = {1: {'words': list(words), 'tally': {}, 'variant': variant, 'today': [], 'doors': list(doors), 'open': list(open_)}}
    rooms, report, baked = pb.plan(mm, {1: 'mume:1'}, {'mume:1': reading} if read else {}, dump, reg or REG, rules or RULES, hand,
                                   sets=SETS if sets is None else sets,
                                   rr7={'mume:1': rr7_items} if rr7_items else None, contents=contents)
    return rooms['mume:1'], report, baked[1]


def names(entry):
    return [i['prop'] for i in entry['baked_props']]


class Regions(unittest.TestCase):
    """A kind its rules keep to regions (`regions`) is never baked anywhere else (the user, 2026-11-07: Durin's Chimney "may only
    show up in moria"; a Dunlending house's chimney stood as its tower)."""

    def baked(self, region):
        mm = {1: {'name': 'A Simple House', 'desc': 'An ash-covered chimney made of stone rises here.', 'contents': '', 'terrain': 'INDOORS'}}
        reading = {'props': [prop('chimney_tower', 'ash-covered chimney made of stone')], 'features': [], 'exits': {}}
        dump = {1: {'words': [], 'tally': {}, 'variant': -1, 'today': [], 'doors': [], 'open': []}}
        rooms, _, _ = pb.plan(mm, {1: 'mume:1'}, {'mume:1': reading}, dump, REG, RULES, regions={1: region}, sets=SETS)
        return [pb.kind_of(n) for n in names(rooms['mume:1'])]

    def test_every_region_kept_kind_names_its_regions(self):
        for kind, spec in RULES['kinds'].items():
            if 'regions' in spec:
                self.assertTrue(spec['regions'] and all(isinstance(r, str) and r for r in spec['regions']), kind)

    def test_durins_chimney_stands_only_in_moria(self):
        self.assertIn('moria', RULES['kinds']['chimney_tower']['regions'])
        self.assertIn('chimney_tower', self.baked('moria'))
        self.assertNotIn('chimney_tower', self.baked('dunland'))
        self.assertNotIn('chimney_tower', self.baked(''))


class NoTrees(unittest.TestCase):
    """A vegetation row whose words say there is no tree, or barely one, bakes no tree row (FIX.1546); the game reads the same
    words from data/props/named_trees.json."""

    def trees(self, said, tree='trees'):
        return [n for n in names(bake(features=[['vegetation', 'trees', said, 'stated', tree]], terrain='FOREST')[0])
                if pb.kind_of(n) == 'tree']

    def test_none_and_barely_a_tree_bake_no_tree(self):
        for said in ('none', 'no trees', 'no tree', 'barely a tree or bush'):
            self.assertEqual(self.trees(said), [], said)

    def test_the_pattern_is_the_games(self):
        with open(os.path.join(ROOT, 'data', 'props', 'named_trees.json'), encoding='utf-8') as f:
            self.assertEqual(pb.NO_TREES.pattern, json.load(f)['states']['none'])

    def test_a_real_tree_row_still_bakes(self):
        self.assertTrue(self.trees('a few oaks'))


class Precedence(unittest.TestCase):
    def test_the_reading_wins_and_carries_what_it_says(self):
        entry, _, _ = bake(props=[prop('archway', 'natural archway of living rock stands to the east',
                                       what='massive natural archway of living rock', where='to the east')],
                           words=[word('archway', 'east', 'archway-desc', 'natural archway')])
        self.assertEqual(names(entry), ['archway@east'])
        item = entry['baked_props'][0]
        self.assertEqual((item['origin'], item['builder']), ('reading', 'opening'))
        self.assertEqual((item['material'], item['make'], item['size']), ('living_rock', 'natural', 'massive'))
        self.assertTrue(any('archway-desc' in a for a in item['also']), 'the words\' record rides on the reading\'s item')
        self.assertIn('natural archway', item['evidence'])

    def test_cave_mushrooms_take_their_own_look_from_the_reading(self):
        for what, look in [('glowing fungi', 'glowing'), ('luminous fungi', 'glowing'), ('bioluminescent fungus', 'glowing'),
                           ('phosphorescent mushrooms', 'glowing'), ('black sickly fungi', 'black'), ('red toadstool', 'red'),
                           ('giant fungus', 'giant'), ('huge mushroom clusters', 'huge'), ('green mushrooms', 'green')]:
            entry, _, _ = bake(props=[prop('mushrooms', what, what=what)], terrain='CAVERN', desc=what)
            self.assertIn(look, RULES['kinds']['mushrooms']['appearances'])
            self.assertEqual(names(entry), ['mushrooms:' + look])
        row = ['vegetation', 'fungi', 'glowing fungi', 'stated', 'fungi']
        self.assertEqual(names(bake(features=[row], terrain='TUNNEL')[0]), ['mushrooms:glowing'])
        self.assertEqual(names(bake(features=[row], terrain='FIELD')[0]), ['mushrooms'])
        self.assertEqual(names(bake(features=[row], terrain='TUNNEL', hand={'mume:1': {'suppress': {'mushrooms'}}})[0]), [])
        ordinary = prop('mushrooms', 'mushrooms', what='mushrooms on a black shelf', where='beside glowing stones')
        self.assertEqual(names(bake(props=[ordinary], terrain='TUNNEL', desc='mushrooms')[0]), ['mushrooms'])

    def test_wooden_supports_under_rock_or_beams_are_timber(self):
        def drawn(what, terrain='TUNNEL', sky='underground', kind='column', desc=None, n=0):
            row = prop(kind, what, what=what, where='along the walls', n=n)
            return bake(props=[row], terrain=terrain, desc=desc or 'Here stand %s.' % what, room={'sky': sky})[0]['baked_props']
        for what in ('a few wooden support pillars', 'stout wooden props', 'wooden ceiling supports', 'log columns',
                     'pillars made of solid wood', 'eight large timbers'):
            self.assertEqual([i['prop'] for i in drawn(what)], ['timber_supports'], what)
        for what in ('stone pillars', 'columns crafted like wooden posts', 'columns carved as large oak trees'):
            self.assertEqual([i['prop'] for i in drawn(what)], ['column'], what)
        for kind in ('wooden_pillars', 'timber_support', 'timber_shoring'):
            self.assertEqual([i['prop'] for i in drawn('rotten wooden shores', kind=kind)], ['timber_supports'], kind)
        hall = 'Varnished wooden columns flank the hallway.'
        self.assertEqual([i['prop'] for i in drawn('wooden columns', 'INDOORS', 'roofed', desc=hall)], ['column'])
        ruin = 'Carvings are visible on wooden beams lying on the floor.'
        self.assertEqual([i['prop'] for i in drawn('wooden beams', 'INDOORS', 'roofed', desc=ruin, kind='pillar')], [])
        crypt = 'The walls are held by wooden columns, and the roof by beams secured to them.'
        self.assertEqual([i['prop'] for i in drawn('wooden columns', 'INDOORS', 'roofed', desc=crypt)], ['timber_supports'])

    def test_a_timber_frame_counts_for_two_posts(self):
        for posts, frames in ((8, 4), (3, 2), (2, 1)):
            row = prop('column', 'wooden pillars', what='wooden pillars', n=posts)
            entry = bake(props=[row], terrain='TUNNEL', desc='Here stand wooden pillars.')[0]
            self.assertEqual(entry['baked_props'][0]['n'], frames)

    def test_hanging_roots_use_the_reading_and_keep_hand_items(self):
        def roots(where, terrain='TUNNEL', hand=None):
            return names(bake(props=[prop('roots', 'roots', where=where)], desc='Twisted roots', terrain=terrain, hand=hand)[0])
        self.assertEqual(roots('ceiling and walls'), ['hanging_roots'])
        self.assertEqual(roots('dangling overhead', 'CAVERN'), ['hanging_roots'])
        self.assertEqual(roots('floor and ceiling'), ['roots'])
        self.assertEqual(roots('overhead', 'FIELD'), ['roots'])
        self.assertEqual(roots('ceiling', hand={'mume:1': {'suppress': {'roots'}}}), [])
        hand = pb.hand_rooms({'data/overlays/readings.json#rooms#mume:1': {'hand': [{'prop': 'hanging_roots'}]}})
        self.assertEqual(roots('ceiling', hand=hand), [])

    def test_one_item_a_kind_from_the_reading(self):
        entry, report, _ = bake(props=[prop('flowers', 'Pale flowers grow here'), prop('flower', 'Pale flowers')])
        self.assertEqual(names(entry), ['flowers'])
        self.assertEqual(report['outcomes, reading props'], {'drawn:props': 1, 'decided:merged': 1})

    def test_a_read_room_takes_no_word_items_since_q1(self):
        self.assertEqual([kind for kind, r in REG.items() if r.get('words_fill')], ['roof_timbers'])
        entry, report, _ = bake(words=[word('flowers', evidence='Pale flowers'), word('crate'), word('chair')])
        self.assertEqual(names(entry), [])
        self.assertEqual(report['words: items kept in read rooms (words_fill), by kind'], {})
        self.assertEqual(sum(report['words: records dropped, by kind and reason'].values()), 3)

    def test_a_broken_roof_leaves_one_heap_in_a_read_room_and_nothing_else_does(self):
        fallen = dict(word('roof_timbers', rule='roof-timbers', evidence='its own roof is holed'), source='roof')
        for sky, want in (('roofed', ['roof_timbers']), ('underground', []), ('open', [])):
            entry, report, _ = bake(words=[fallen, word('crate')], room={'sky': sky})
            self.assertEqual(names(entry), want, sky)
        self.assertEqual(names(bake(words=[word('crate')], room={'sky': 'roofed'})[0]), [])
        self.assertEqual(names(bake(words=[fallen], room={'sky': 'roofed'}, read=False)[0]), [])
        self.assertEqual(RULES['kinds']['roof_timbers']['max'], 1)
        self.assertEqual(RULES['kinds']['roof_timbers']['place'], 'corner')

    def test_no_timber_falls_where_the_reading_has_its_own_debris(self):
        fallen = dict(word('roof_timbers', rule='roof-timbers', evidence='its own roof is half'), source='roof')
        self.assertIn('rubble', REG['roof_timbers']['words_fill_unless'])
        for kind in REG['roof_timbers']['words_fill_unless']:
            self.assertEqual(REG[kind]['decision'], 'draw', kind)
        entry, _, _ = bake(props=[prop('rubble', 'a heap of rubble')], words=[fallen], desc='A heap of rubble lies here.', room={'sky': 'roofed'})
        self.assertEqual(names(entry), ['rubble'])

    def test_words_fill_is_still_the_registrys_switch(self):
        entry, report, _ = bake(words=[word('flowers', evidence='Pale flowers')], reg=ON)
        self.assertEqual([(i['prop'], i['origin']) for i in entry['baked_props']], [('flowers', 'words')])
        self.assertEqual(report['words: items kept in read rooms (words_fill), by kind'], {'flowers': 1})

    def test_the_herb_flag_still_places_herbs(self):
        flag = dict(word('herbs', rule='herbs', evidence='HERB'), source='loadflag')
        entry, _, _ = bake(words=[flag])
        self.assertEqual(names(entry), [])
        entry, report, _ = bake(words=[word('herbs', evidence='herbs grow here'), flag], room={'load': ['HERB']})
        self.assertEqual([(i['prop'], i['origin'], i['rule']) for i in entry['baked_props']], [('herbs', 'flag', 'load:HERB')])
        self.assertEqual(report['flag sets: items added, by flag and kind'], {'load:HERB herbs': 1})


class FlagSets(unittest.TestCase):
    """The game's flags add the registry's furniture set (the user, 2026-10-31), beside the reading, which wins."""

    def test_the_registrys_sets_are_drawn_props_kinds(self):
        self.assertTrue(SETS)
        self.assertEqual(pr.set_problems(SETS, REG, pr.client_kinds()), [])
        self.assertTrue(pr.set_problems({'mob:SHOP': {'kinds': ['dragon'], 'why': 'x'}}, REG, pr.client_kinds()))
        self.assertTrue(pr.set_problems({'mob:SHOP': {'kinds': ['counter'] * 5, 'why': 'x'}}, REG, pr.client_kinds()))

    def test_a_shop_gets_its_set_with_the_flag_as_provenance(self):
        entry, report, _ = bake(room={'mob': ['SHOP']}, terrain='INDOORS', desc='A small shop.')
        items = entry['baked_props']
        kinds = [pb.kind_of(i['prop']) for i in items]
        self.assertEqual(kinds[:2], ['counter', 'shelf'])
        self.assertIn(kinds[2], ('crate', 'barrel', 'chest'))
        for i in items:
            self.assertEqual((i['origin'], i['source'], i['rule']), ('flag', 'flag', 'mob:SHOP'))
            self.assertIn('SHOP', i['evidence'])
        self.assertEqual(report['flag sets: rooms given items, by flag'], {'mob:SHOP': 1})

    def test_the_reading_wins_where_it_names_the_kind(self):
        entry, _, _ = bake(props=[prop('counter', 'A long counter stands here')], room={'mob': ['SHOP']},
                           terrain='INDOORS', desc='A long counter stands here.')
        counters = [i for i in entry['baked_props'] if pb.kind_of(i['prop']) == 'counter']
        self.assertEqual([i['origin'] for i in counters], ['reading'])
        self.assertIn('shelf', names(entry))

    def test_outdoors_a_shop_is_a_stall_not_a_counter(self):
        entry, _, _ = bake(room={'mob': ['SHOP']}, terrain='FIELD', desc='A market.')
        self.assertEqual(names(entry), ['stall', 'crate'])

    def test_shop_flag_uses_the_rooms_sky_for_its_furniture(self):
        for terrain, sky, expected in (('CITY', 'open', 'stall'), ('INDOORS', 'open', 'stall'),
                                       ('FIELD', 'roofed', 'counter'), ('ROAD', 'underground', 'counter')):
            with self.subTest(terrain=terrain, sky=sky):
                entry, _, _ = bake(room={'mob': ['SHOP'], 'sky': sky}, terrain=terrain, desc='A market.')
                self.assertEqual(names(entry)[0], expected)

    def test_a_hand_layers_roof_takes_the_indoor_set(self):
        sets = {'mob:SHOP': {'indoor': ['counter'], 'outdoor': ['stall']}}
        entry, _, _ = bake(room={'mob': ['SHOP'], 'sky': 'open'}, desc='A market.', sets=sets)
        self.assertEqual(names(entry), ['stall'])
        entry, _, _ = bake(room={'mob': ['SHOP'], 'sky': 'open'}, desc='A market.', sets=sets, hand={'mume:1': {'roofed': True}})
        self.assertEqual(names(entry), ['counter'])

    def test_the_choice_is_stable_per_room(self):
        spec = {'indoor': [['a', 'b', 'c', 'd']]}
        self.assertEqual(pfs.set_kinds(spec, True, 'mume:1', 'mob:X'), pfs.set_kinds(spec, True, 'mume:1', 'mob:X'))
        self.assertEqual(len({pfs.set_kinds(spec, True, 'mume:%d' % n, 'mob:X')[0] for n in range(40)}), 4)
        self.assertEqual(pfs.set_kinds(spec, False, 'mume:1', 'mob:X'), [])

    def test_a_kind_two_flags_name_is_added_once(self):
        entry, _, _ = bake(room={'load': ['STABLE', 'HORSE']}, desc='A stable.')
        self.assertEqual(names(entry), ['trough', 'hay'])

    def test_unless_skips_the_set(self):
        entry, _, _ = bake(props=[prop('smithy', 'A forge glows here')], room={'mob': ['WEAPON_SHOP']}, terrain='INDOORS',
                           desc='A forge glows here.')
        self.assertNotIn('weapon_rack', names(entry))
        self.assertIn('smithy', names(entry))

    def test_herbs_grow_beside_a_readings_flowers_and_bush(self):
        self.assertNotIn('unless', SETS['load:HERB'])
        entry, _, _ = bake(props=[prop('flowers', 'Pale flowers grow here'), prop('bush', 'A thorny bush grows')],
                           room={'load': ['HERB']}, desc='Pale flowers grow here. A thorny bush grows by the path.')
        self.assertEqual(sorted(names(entry)), ['bush', 'flowers', 'herbs'])

    def test_a_hand_layer_and_q3_still_win(self):
        entry, report, _ = bake(room={'mob': ['RENT']}, terrain='INDOORS',
                                hand={'mume:1': {'props': 'readings.json', 'suppress': set()}})
        self.assertEqual(names(entry), [])
        entry, _, _ = bake(room={'mob': ['RENT']}, terrain='INDOORS', hand={'mume:1': {'suppress': {'barrel'}}})
        self.assertNotIn('barrel', [pb.kind_of(n) for n in names(entry)])
        self.assertIn('table', names(entry))
        entry, _, _ = bake(room={'mob': ['RENT']}, terrain='INDOORS', read=False)
        self.assertEqual(names(entry), [])

    def test_a_guild_banner_keeps_its_look(self):
        entry, _, _ = bake(room={'mob': ['GUILD', 'MAGE_GUILD'], 'sky': 'roofed'}, terrain='CITY', desc='A guild.')
        self.assertEqual(names(entry), ['guild_banner:mage', 'shelf', 'lectern'])

    def test_a_room_no_reading_covers_gets_no_props(self):
        entry, report, _ = bake(words=[word('archway', 'east'), word('flowers')], read=False, reg=ON)
        self.assertEqual(names(entry), [])

    def test_the_reading_re_kinding_the_words_quote_stops_the_words(self):
        entry, report, _ = bake(props=[prop('boulder', 'A big stone has been set in the road')],
                                words=[word('rubble', evidence='A big stone has been set')], reg=ON)
        self.assertEqual(names(entry), ['boulder'])
        self.assertEqual(report['words: records re-kinded by the reading, by kind'], {'rubble': 1})

    def test_the_variant_is_baked_where_the_words_say(self):
        self.assertEqual(bake(variant=2)[0]['variant'], 2)
        self.assertNotIn('variant', bake(variant=-1)[0])

    def test_max_props_counts_after_the_merge_and_not_an_opening(self):
        kinds = ['table', 'chair', 'bench', 'bed', 'chest', 'shelf', 'lamp']
        words = [word(k) for k in kinds]
        entry, _, _ = bake(words=words, reg=ON, exits={'east': {'kind': ['archway', 'stated', 'x']}})
        self.assertEqual(len([i for i in entry['baked_props'] if i['builder'] != 'opening']), int(RULES['limits']['max_props']))
        self.assertIn('archway@east', names(entry))

    def test_the_reading_goes_before_the_words_at_the_limit(self):
        words = [word(k) for k in ('table', 'chair', 'bench', 'bed', 'chest', 'shelf')]
        entry, report, _ = bake(words=words, reg=ON, props=[prop('flowers', 'Pale flowers grow here')])
        self.assertEqual(names(entry)[0], 'flowers')
        self.assertEqual(len(entry['baked_props']), int(RULES['limits']['max_props']))
        self.assertEqual(sum(report['words: records dropped, by kind and reason'].values()), 1)


class ClosedOutcomes(unittest.TestCase):
    def test_every_reading_prop_ends_in_one_declared_outcome(self):
        _, report, room = bake(props=[
            prop('flowers', 'Pale flowers grow here'), prop('rabbit', 'x'), prop('wall', 'x'), prop('flowers', 'nothing like it'),
            prop('table', 'A big stone', fixed=False), prop('bridge', 'x')])
        self.assertEqual(len(room.records), 6)
        for _, _, name in room.records:
            self.assertIn(name, pb.OUTCOMES)
        self.assertEqual(sum(report['outcomes, reading props'].values()), 6)
        self.assertEqual(set(report['outcomes, reading props']) - pb.OUTCOMES, set())

    def test_the_decisions_come_from_the_registry(self):
        crowd = next(k for k, r in REG.items() if r['decision'] == 'crowd' and ':' not in k)
        system = next(k for k, r in REG.items() if r['decision'] == 'system' and ':' not in k)
        none = next(k for k, r in REG.items() if r['decision'] == 'none' and ':' not in k)
        _, report, _ = bake(props=[prop(crowd, 'x'), prop(system, 'x'), prop(none, 'x')])
        self.assertEqual(report['outcomes, reading props'], {'decided:crowd': 1, 'decided:system': 1, 'decided:none': 1})

    def test_a_kind_with_no_row_draws_nothing_and_is_counted(self):
        for kw, name in ((dict(props=[prop('a-kind-nobody-decided', 'x')]), 'outcomes, reading props'),
                         (dict(features=[['vegetation', 'a-row-nobody-decided', 'x', 'stated', 'x']]), 'outcomes, feature rows'),
                         (dict(exits={'east': {'kind': ['an-exit-nobody-decided', 'stated', 'x']}}), 'outcomes, exit kinds')):
            entry, report, _ = bake(**kw)
            self.assertEqual(report[name], {'decided:unregistered': 1}, kw)
            self.assertEqual(entry['baked_props'], [])
            self.assertEqual(sum(report['reading kinds with no registry row (drawn nothing)'].values()), 1)
        with self.assertRaises(pb.BakeError):
            pb.unregistered({'kind-%d' % n: 1 for n in range(1000)})

    def test_an_undecided_row_stops_the_bake(self):
        reg = copy.deepcopy(REG)
        reg['plough'] = {'decision': 'undecided'}
        with self.assertRaises(pb.BakeError):
            bake(props=[prop('plough', 'x')], reg=reg)

    def test_an_outcome_outside_the_set_is_refused(self):
        with self.assertRaises(pb.BakeError):
            pb.outcome('decided:forgotten')
        self.assertEqual(pb.outcome('drawn:opening'), 'drawn:opening')

    def test_the_guard_leaves_a_mismap_unverified_until_the_reread(self):
        desc = 'Steel vats stand here. ' + 'x ' * 80 + 'A rusty cauldron-like thing is in the north.'
        entry, report, _ = bake(props=[prop('ruins', 'Steel vats stand here')], desc=desc)
        self.assertEqual(names(entry), [])
        self.assertEqual(report['outcomes, reading props'], {'decided:unverified': 1})
        self.assertEqual(report['unverified (Y.4b guard) by kind'], {'ruins': 1})

    def test_a_quote_not_in_the_words_is_unquoted(self):
        _, report, _ = bake(props=[prop('flowers', 'words nobody wrote'), prop('flowers', '')])
        self.assertEqual(report['outcomes, reading props'], {'decided:unquoted': 2})

    def test_a_hand_layer_owns_the_room(self):
        entry, report, _ = bake(props=[prop('flowers', 'Pale flowers grow here')], hand={'mume:1': {'props': 'readings.json', 'suppress': set()}})
        self.assertEqual(names(entry), [])
        self.assertEqual(report['outcomes, reading props'], {'decided:hand': 1})

    def test_feature_rows_name_kinds_too(self):
        entry, report, _ = bake(features=[['vegetation', 'flowers', 'pale flowers', 'stated', 'Pale flowers grow here'],
                                          ['vegetation', 'density', 'thick', 'stated', 'x'],
                                          ['built', 'decoration', 'banners', 'stated', 'x']])
        self.assertEqual(names(entry), ['flowers'])
        self.assertEqual(entry['baked_props'][0]['source'], 'row')
        self.assertEqual(report['outcomes, feature rows'], {'drawn:props': 1, 'decided:skip': 1, 'decided:reread': 1})

    def test_every_room_gets_an_entry_even_an_empty_one(self):
        entry, _, _ = bake()
        self.assertEqual(entry, {'baked_props': []})


class Doorways(unittest.TestCase):
    def test_an_exit_archway_with_no_prop_is_the_sides_opening(self):
        entry, report, _ = bake(exits={'east': {'kind': ['archway', 'stated', 'an archway to the east']}})
        item = entry['baked_props'][0]
        self.assertEqual((item['prop'], item['builder'], item['source']), ('archway@east', 'opening', 'exit'))
        self.assertEqual(report['outcomes, exit kinds'], {'drawn:opening': 1})

    def test_a_doorway_resolves_once(self):
        entry, report, _ = bake(
            props=[prop('archway', 'A natural archway of living rock stands to the east', where='to the east')],
            exits={'east': {'kind': ['archway', 'stated', 'x']}}, words=[word('archway', 'east')])
        self.assertEqual(names(entry), ['archway@east'])
        self.assertEqual(report['outcomes, exit kinds'], {'decided:merged': 1})
        self.assertEqual(len(entry['baked_props'][0]['also']), 2)

    def test_a_door_on_the_side_draws_it(self):
        entry, report, _ = bake(exits={'east': {'kind': ['archway', 'stated', 'x']}}, doors=['east'])
        self.assertEqual(names(entry), [])
        self.assertEqual(report['outcomes, exit kinds'], {'decided:doorway_elsewhere': 1})

    def test_a_doorway_kind_never_stands_alone(self):
        for where, open_ in (('end of the hall', ('east', 'west')), ('in the middle of the field', ()), ('', ('north',))):
            with self.subTest(where=where, open_=open_):
                entry, report, _ = bake(props=[prop('archway', 'ending with a low arch', where=where)], open_=open_,
                                        desc='A dark hallway ending with a low arch.')
                self.assertEqual(names(entry), [])
                self.assertEqual(report['outcomes, reading props'], {'decided:no_wall': 1})

    def test_an_arch_prop_is_never_placed_loose(self):
        for kind in ('opening_grown_arch_living', 'opening_grown_arch_dead', 'opening_root_arch'):
            with self.subTest(kind=kind):
                entry, report, _ = bake(props=[prop(kind, 'a living arch of trees', where='to the east')], rr7_items={'p0': {'kind': kind, 'n': 0}},
                                        desc='A trail runs under a living arch of trees.')
                self.assertEqual(names(entry), [])
                self.assertEqual(report['outcomes, reading props'], {'decided:no_wall': 1})

    def test_a_portcullis_with_no_side_hangs_in_its_gateway_or_nowhere(self):
        gate = 'A large iron gate hangs here halfway open. Grass.'
        entry, _, _ = bake(props=[prop('portcullis', 'A large iron gate hangs here', where='in the wall')], desc=gate,
                           exits={'south': {'kind': ['gate', 'stated', 'A large iron gate hangs here']}}, open_=('north', 'south'))
        self.assertEqual(names(entry), ['portcullis@south'])
        entry, _, _ = bake(props=[prop('portcullis', 'A large iron gate hangs here', where='in the wall')], desc=gate,
                           open_=('west',))
        self.assertEqual(names(entry), ['portcullis@west'], 'the single way out')
        entry, report, _ = bake(props=[prop('portcullis', 'A large iron gate hangs here', where='in the wall')], desc=gate,
                                open_=('north', 'south'))
        self.assertEqual(names(entry), [], 'no way named among several: no gateway, not loose')
        self.assertEqual(report['outcomes, reading props'], {'decided:placement': 1})
        entry, _, _ = bake(props=[prop('portcullis', 'A large iron gate hangs here', where='on the ground',
                                       what='old portcullis shattered in three pieces')], desc=gate, open_=('south',))
        self.assertEqual(names(entry), [], 'laid on the ground: hangs nowhere')
        entry, report, _ = bake(props=[prop('portcullis', 'A large iron gate hangs here', where='the ceiling')], desc=gate,
                                open_=('south',), room={'xf': {'u': {'DOOR'}}})
        self.assertEqual((names(entry), report['outcomes, reading props']), ([], {'decided:doorway_elsewhere': 1}))
        entry, _, _ = bake(props=[prop('portcullis', 'A large iron gate hangs here', where='to the east')], desc=gate,
                           open_=('south',))
        self.assertEqual(names(entry), [], 'a side its words name with no way out there: no gateway')

    def test_an_exit_that_is_a_wall_or_door_is_the_systems(self):
        _, report, _ = bake(exits={'east': {'kind': ['gate', 'stated', 'x']}, 'north': {'kind': ['tunnel', 'stated', 'x']}})
        self.assertEqual(set(report['outcomes, exit kinds']), {'decided:system'})


class Fields(unittest.TestCase):
    def test_the_first_pass_stays_in_the_closed_vocabulary(self):
        for text in ('a massive marble column', 'a small ruined wooden hut', 'old iron chains', 'nothing at all',
                     'a worn stone bench carved with runes', 'a bone-white skull'):
            f = pb.closed_fields({'what': text})
            self.assertTrue(set(f) <= {'material', 'make', 'size', 'state'})
            self.assertIn(f.get('material', 'unknown'), pb.MATERIALS)
            self.assertIn(f.get('make', 'unknown'), pb.MAKES)
            self.assertIn(f.get('size', 'normal'), pb.SIZES)
            self.assertIn(f.get('state', 'whole'), pb.STATES)
        self.assertEqual(pb.closed_fields({'what': 'nothing at all'}), {})
        self.assertEqual(pb.closed_fields({'what': 'a massive marble column'})['material'], 'marble')


class Ported(unittest.TestCase):
    """What the old readings layer's tests pinned and the bake still does."""

    def test_where_of(self):
        self.assertEqual(pb.where_of('against the northern wall', False), ('north', 'a side'))
        self.assertEqual(pb.where_of('to the west', False), ('west', 'a side'))
        self.assertEqual(pb.where_of('northeast', False), ('northeast', 'a corner'))
        self.assertEqual(pb.where_of('in the north-west corner', True), ('', 'not expressible: a corner of a way through'))
        self.assertEqual(pb.where_of('between the north and south walls', False), ('', 'not expressible: several sides'))
        self.assertEqual(pb.where_of('on the floor', False), ('', 'no particular place'))

    def test_a_side_rides_on_the_name(self):
        entry, _, _ = bake(props=[prop('flowers', 'Pale flowers grow here', where='in the south-eastern corner')])
        self.assertEqual(names(entry), ['flowers@southeast'])
        self.assertEqual(entry['baked_props'][0]['where'], 'in the south-eastern corner')

    def test_a_pool_in_water_and_a_nest_aloft_are_left_out(self):
        desc = 'A pool of water lies here. A nest sits high in a tree.'
        entry, report, _ = bake(props=[prop('pool', 'A pool of water lies here'), prop('nest', 'A nest sits high in a tree', where='in a tree')],
                                desc=desc, terrain='WATER')
        self.assertEqual(names(entry), [])
        self.assertEqual(report['outcomes, reading props'], {'decided:placement': 2})

    def test_a_tall_outdoor_kind_waits_out_of_a_roofed_room(self):
        desc = 'A great oak tree grows here.'
        entry, report, _ = bake(props=[prop('tree', 'A great oak tree grows here')], desc=desc, terrain='INDOORS')
        self.assertEqual(names(entry), [])
        self.assertEqual(report['outcomes, reading props'], {'decided:placement': 1})

    def test_a_hut_beside_the_room_is_frontage_on_the_named_side(self):
        desc = 'Bushes grow thick here. To the north, beside a small hut, a path winds away.'
        entry, report, _ = bake(props=[prop('hut', 'beside a small hut', what='a small hut', where='to the north')], desc=desc)
        self.assertEqual(names(entry), ['hut:timber@north'])
        self.assertEqual(entry['baked_props'][0]['builder'], 'frontage')
        self.assertEqual(report['outcomes, reading props'], {'drawn:frontage': 1})

    def test_no_hut_in_an_elven_region(self):
        desc = 'To the north, beside a small hut, a path winds away.'
        mm = {1: {'name': 'Room', 'desc': desc, 'contents': '', 'terrain': 'FIELD'}}
        reading = {'props': [prop('hut', 'beside a small hut', where='to the north')], 'features': [], 'exits': {}}
        dump = {1: {'words': [], 'tally': {}, 'variant': -1, 'today': [], 'doors': [], 'open': []}}
        rooms, report, _ = pb.plan(mm, {1: 'mume:1'}, {'mume:1': reading}, dump, REG, RULES, regions={1: 'rivendell'})
        self.assertEqual(rooms['mume:1']['baked_props'], [])
        self.assertIn('an elven region', report['frontage left out'][0]['reason'])

    def test_a_rack_is_the_rack_of_what_it_holds(self):
        entry, _, _ = bake(props=[prop('rack', 'A rack of spears stands here', what='a rack of spears'),
                                  prop('rack', 'A rack of saddles', what='a rack of saddles')],
                           desc='A rack of spears stands here. A rack of saddles.')
        self.assertEqual(names(entry), ['weapon_rack'])

    def test_a_room_keyed_by_map_id_is_baked(self):
        mm = {1: {'name': 'Room', 'desc': 'x', 'contents': '', 'terrain': 'FIELD'}}
        rooms, report, _ = pb.plan(mm, {1: 'mm:1'}, {}, {1: {'words': []}}, REG, RULES)
        self.assertIn('mm:1', rooms)


class RereadAnswerTests(unittest.TestCase):
    """The stage-4 reread's closed fields (tools/props_reread.py): every answer is validated against the vocabularies of
    DESIGN 3.2 and the client kinds of rules.json. Synthetic answers; the shipped layer is checked as a whole below."""

    GOOD = ['archway', 'dressed_stone', 'built', 'massive', 'whole', 3, 'west', 'fixed', 'right', '']

    def test_a_valid_answer_has_no_problems(self):
        self.assertEqual(rr7.problems(self.GOOD), [])

    def test_each_closed_field_rejects_a_word_outside_its_vocabulary(self):
        for index, bad in ((0, 'doorway'), (1, 'stone'), (2, 'forged'), (3, 'huge'), (4, 'rusty'), (6, 'by the door'),
                           (7, 'portable'), (8, 'maybe')):
            answer = list(self.GOOD)
            answer[index] = bad
            self.assertEqual(len(rr7.problems(answer)), 1, rr7.FIELDS[index])

    def test_count_and_shape(self):
        for bad in (-1, 'three', 2.5, True):
            answer = list(self.GOOD)
            answer[5] = bad
            self.assertTrue(rr7.problems(answer), bad)
        self.assertTrue(rr7.problems(self.GOOD[:9]))
        self.assertTrue(rr7.problems(self.GOOD + ['x']))

    def test_non_prop_kinds_are_allowed_and_normalise_maps_near_misses(self):
        for kind in ('crowd', 'loose', 'system', 'none'):
            self.assertEqual(rr7.problems([kind] + self.GOOD[1:]), [])
        self.assertEqual(rr7.normalise(['doorway'] + self.GOOD[1:])[0], 'archway')
        self.assertEqual(rr7.problems(rr7.normalise(['doorway'] + self.GOOD[1:5] + ['2'] + self.GOOD[6:])), [])

    def test_every_vocabulary_word_is_known_to_the_registry_or_rules(self):
        self.assertTrue({'archway', 'column', 'timber_outlook', 'bones'} <= rr7.kinds())

    def test_merge_writes_only_valid_items_and_lists_incomplete_rooms(self):
        import json as _json
        import tempfile
        scope = {'room_items': {'mume:1': [{'id': 'p0'}, {'id': 'x:west'}], 'mume:2': [{'id': 'p0'}]}}
        with tempfile.TemporaryDirectory() as tmp:
            os.makedirs(os.path.join(tmp, 'run', 'out'))
            with open(os.path.join(tmp, 'run', 'out', 'b00.txt'), 'w') as f:
                f.write(_json.dumps({'k': 'mume:1', 'i': {'p0': self.GOOD, 'x:west': ['doorway'] + self.GOOD[1:]}}) + '\n')
                f.write(_json.dumps({'k': 'mume:2', 'i': {'p0': ['bogus'] + self.GOOD[1:]}}) + '\n')
                f.write('not json\n{"k": broken\n')
            out = os.path.join(tmp, 'rr7.jsonl.gz')
            miss = os.path.join(tmp, 'missing.txt')
            rep = rr7.merge([os.path.join(tmp, 'run')], scope, 'm', 'd', out, miss)
            self.assertEqual((rep['rooms'], rep['items'], rep['rooms_incomplete'], rep['bad_lines']), (1, 2, 1, 1))
            self.assertEqual(open(miss).read().split(), ['mume:2'])
            self.assertEqual(rr7.check(out), [])

    def test_the_shipped_layer_is_valid_when_present(self):
        if os.path.exists(rr7.OUT):
            self.assertEqual(rr7.check(), [])


class InnBoards(unittest.TestCase):
    LINE = 'A brightly-painted signboard hangs from the street-lamp.'

    def board(self, name, desc, what='painted signboard'):
        entry, _, _ = bake([prop('signpost', 'hangs from the street-lamp', what=what)], desc=desc, terrain='CITY', room={'name': name},
                           rr7_items={'p0': {'kind': 'sign_trade', 'n': 1, 'place': 'here', 'verdict': 'right'}})
        return names(entry)

    def test_a_board_shows_the_inn_its_places_name_or_words_speak_of(self):
        for name, desc in (('Sign of the Prancing Pony Inn', 'A sign hangs from the street-lamp.'), ('Square', self.LINE + ' The Prancing Pony lies north.')):
            self.assertEqual([each.split('@')[0] for each in self.board(name, desc)], ['sign_trade:prancing_pony'], name)

    def test_another_houses_board_and_a_mere_mention_stay_plain(self):
        for name, desc in (('Fish Shop', self.LINE), ('Sign of the Green Dragon', self.LINE), ('Old Road', 'A sign hangs from the street-lamp near the Prancing Pony.')):
            self.assertEqual([each.split('@')[0] for each in self.board(name, desc)], ['sign_trade'], name)


class Houses(unittest.TestCase):
    """A house the words see (FEAT.126 stage 4b fixes, 2026-11-01): one the reread saw far off is neither in the room nor
    beside it; in the Shire it is a hobbit-hole whoever the words say built it, never a Man's cottage."""
    DESC = 'A field of barley. To the north lies a small farmhouse.'

    def bake_in(self, region, place='north', what='a small farmhouse', desc=DESC, key='mume:1', people=None):
        people = people or {key: 'hobbit' if region == 'shire' else 'mannish'}
        mm = {1: {'name': 'Field', 'desc': desc, 'contents': '', 'terrain': 'FIELD'}}
        reading = {'props': [prop('house', 'lies a small farmhouse', what=what, where='to the north')], 'features': [],
                   'exits': {}}
        dump = {1: {'words': [], 'tally': {}, 'variant': -1, 'today': [], 'doors': [], 'open': []}}
        said = {'p0': {'kind': 'house', 'n': 1, 'place': place, 'verdict': 'right'}}
        rooms, report, _ = pb.plan(mm, {1: key}, {key: reading}, dump, REG, RULES, regions={1: region}, sets=SETS,
                                   rr7={key: said}, people=people)
        return names(rooms[key]), report

    def test_the_people_reach_the_bake_through_plan_alone(self):
        self.assertFalse(hasattr(pb, 'PEOPLE'))
        hobbit, _ = self.bake_in('bree', people={'mume:1': 'hobbit'})
        mannish, _ = self.bake_in('bree', people={'mume:1': 'mannish'})
        self.assertNotEqual(hobbit, mannish)
        self.assertEqual(self.bake_in('bree', people={'mume:1': 'mannish'})[0], mannish)

    def test_a_house_seen_far_off_is_not_drawn_anywhere(self):
        for region in ('shire', 'eriador', ''):
            drawn, report = self.bake_in(region, place='far')
            self.assertEqual(drawn, [], region)
            self.assertEqual(report['outcomes, reading props'], {'decided:placement': 1})

    def test_a_house_in_the_shire_is_a_hobbit_hole(self):
        looks = set()
        for n in range(12):
            drawn, _ = self.bake_in('shire', key='mume:%d' % n)
            self.assertEqual(len(drawn), 1)
            looks.add(drawn[0].split(':')[1].split('@')[0])
        self.assertTrue(looks and looks <= set(pb.HOUSE_SHIRE), looks)
        appearances = RULES['kinds']['house']['appearances']
        self.assertTrue(all(appearances[look].get('smial') for look in pb.HOUSE_SHIRE + ('shire_stone',)))

    def test_a_shire_house_of_stone_is_the_shires_stone_house_and_men_build_none_there(self):
        self.assertEqual(pb.frontage_look('house', 'hobbit', 'a small stone building', 'k'), 'shire_stone')
        people = {'mume:1': 'mannish', 'mume:2': 'hobbit', 'mume:3': 'elven', 'mume:4': 'rohan', 'mume:5': 'silvan'}
        self.assertEqual(pb.hut_culture('mume:1', people)[0], 'mannish')
        self.assertEqual(pb.hut_culture('mume:2', people)[0], 'hobbit')
        self.assertIsNone(pb.hut_culture('mume:3', people)[0])
        self.assertEqual(pb.hut_culture('mume:4', people)[0], 'mannish', "a Rohan hut is Men's (its size_as row)")
        self.assertIsNone(pb.hut_culture('mume:5', people)[0])
        self.assertEqual(pb.hut_culture('mume:9', people)[0], 'mannish', "none known: Men's")
        self.assertEqual(pb.frontage_look('house', 'mannish', 'a small farmhouse', 'k') in pb.HOUSE_TIMBER, True)


class Amounts(unittest.TestCase):
    """FEAT.126 amounts: the amount reread's `amount` reaches the layer's item; a merge keeps a count (two statues stay
    two) and the larger amount."""
    BONES = 'The floor is littered with bones and corpses.'

    def test_the_amount_reaches_the_item(self):
        entry, _, _ = bake(props=[prop('bones', 'Scattered bones lie')], desc='Scattered bones lie about.',
                           rr7_items={'p0': {'kind': 'bones', 'n': 0, 'amount': 'many'}})
        self.assertEqual([(i['prop'], i.get('amount')) for i in entry['baked_props']], [('bones', 'many')])

    def test_littered_words_make_many_littered(self):
        entry, _, _ = bake(props=[prop('bones', 'littered with bones')], desc=self.BONES,
                           rr7_items={'p0': {'kind': 'bones', 'n': 0, 'amount': 'many'}})
        self.assertEqual([(i['prop'], i.get('amount')) for i in entry['baked_props']], [('bones', 'littered')])
        for words, said in (('piles of lumber lie', 'littered'), ('rocks are everywhere', 'littered'),
                            ('strewn with debris', 'many'), ('lichen-covered boulders', 'many')):
            self.assertEqual(pb.amount_word({'e': words}, {'amount': 'many'}), said, words)
        self.assertEqual(pb.amount_word({'e': 'tapestries'}, {'amount': 'covers'}), 'littered')
        self.assertEqual(pb.amount_word({'e': 'a few'}, {'amount': 'few'}), 'few')
        self.assertIsNone(pb.amount_word({'e': 'x'}, {'amount': 'lots'}))

    def test_a_littered_mass_keeps_no_count_the_reread_did_not_give(self):
        first = {'kind': 'corpse', 'what': 'decaying corpses', 'n': 4}
        self.assertNotIn('n', pb.with_reread(first, {'n': 0, 'amount': 'covers'}))
        self.assertEqual(pb.with_reread(first, {'n': 7, 'amount': 'covers'})['n'], 7)
        self.assertEqual(pb.with_reread(first, {'n': 0, 'amount': 'few'})['n'], 4)

    def test_corpses_of_animals_are_carcasses(self):
        for what, look in (('decaying corpses of deer and elk', 'carcass'), ('animal corpses', 'carcass'),
                           ('corpses of orcs and their wolves', 'body'), ('a corpse gnawed by rats', 'body')):
            self.assertEqual(pb.corpse_look('corpse', {'kind': 'corpse', 'what': what}, 'mume:1'), ('corpse', look), what)

    def test_one_and_no_amount_write_nothing(self):
        for said in ({'kind': 'bones', 'n': 0, 'amount': 'one'}, {'kind': 'bones', 'n': 1}, None):
            entry, _, _ = bake(props=[prop('bones', 'littered with bones')], desc=self.BONES,
                               rr7_items={'p0': said} if said else None)
            self.assertNotIn('amount', entry['baked_props'][0], said)

    def test_a_feature_row_is_matched_by_its_index(self):
        self.assertEqual(pb.with_amount({'kind': 'x'}, {'n': 0, 'amount': 'covers'})['amount'], 'littered')
        self.assertTrue(pb.with_amount({'kind': 'x'}, {'n': 0, 'note': 'same as p3'})['_same'])
        self.assertEqual(pb.with_amount({'kind': 'x'}, None), {'kind': 'x'})

    def test_two_statues_stay_two(self):
        desc = 'A statue of a king stands by the door. Another statue, of a queen, stands in the far corner.'
        entry, report, _ = bake(props=[prop('statue', 'A statue of a king'), prop('statue', 'Another statue, of a queen')],
                                desc=desc)
        self.assertEqual(report['outcomes, reading props'], {'drawn:props': 1, 'decided:merged': 1})
        self.assertEqual([(i['prop'], i.get('n')) for i in entry['baked_props']], [('statue', 2)])

    def test_the_same_thing_twice_stays_one(self):
        entry, _, _ = bake(props=[prop('flowers', 'Pale flowers grow here'), prop('flower', 'Pale flowers')])
        self.assertNotIn('n', entry['baked_props'][0])
        desc = 'A statue of a king stands by the door. The old king looks down.'
        entry, _, _ = bake(props=[prop('statue', 'A statue of a king'), prop('statue', 'The old king looks down')], desc=desc,
                           rr7_items={'p1': {'kind': 'statue', 'n': 1, 'note': 'same as p0'}})
        self.assertNotIn('n', entry['baked_props'][0])

    def test_a_merge_keeps_the_larger_amount(self):
        entry, _, _ = bake(props=[prop('bones', 'a bone'), prop('bones', 'littered with bones')], desc=self.BONES + ' a bone.',
                           rr7_items={'p0': {'kind': 'bones', 'n': 0, 'amount': 'few'},
                                      'p1': {'kind': 'bones', 'n': 0, 'amount': 'covers'}})
        self.assertEqual(entry['baked_props'][0].get('amount'), 'littered')

    def test_answers_are_read_in_either_order(self):
        self.assertEqual(rr7.amount_line('mume:5 p0 many'), (('mume:5', 'p0'), 'many'))
        self.assertEqual(rr7.amount_line('p1 fp:ab12 few'), (('fp:ab12', 'p1'), 'few'))
        self.assertEqual(rr7.amount_line('5 f3 covers'), (('mume:5', 'f3'), 'covers'))
        self.assertIsNone(rr7.amount_line('p0 many'))
        self.assertIsNone(rr7.amount_line('mume:5 p0 lots'))

    def test_write_amounts_and_the_check(self):
        import gzip
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            os.makedirs(os.path.join(tmp, 'run', 'out'))
            with open(os.path.join(tmp, 'run', 'out', 'a.txt'), 'w') as f:
                f.write('mume:1 p0 many\nmume:1 p1 few\n')
            good = {'kind': 'bones', 'material': 'bone', 'make': 'natural', 'size': 'small', 'state': 'broken', 'n': 0,
                    'place': 'around', 'fixed': 'loose', 'verdict': 'right', 'note': ''}
            out = os.path.join(tmp, 'rr7.jsonl.gz')
            with gzip.open(out, 'wt') as f:
                f.write(json.dumps({'key': 'mume:1', 'reader': {}, 'items': {'p0': good, 'p1': dict(good, n=2)}}) + '\n')
            rep = rr7.write_amounts([os.path.join(tmp, 'run')], 'm', 'd', out)
            self.assertEqual((rep['many'], rep.get('few', 0), rep['rooms']), (1, 0, 1), 'a counted item keeps its n, no amount')
            self.assertEqual(rr7.check(out), [])
            with gzip.open(out, 'rt') as f:
                d = json.loads(f.read())
            self.assertEqual((d['items']['p0']['amount'], d['reader']['amount']['prompt']), ('many', 'rr-7-amount'))
            d['items']['p1']['amount'] = 'many'
            with gzip.open(out, 'wt') as f:
                f.write(json.dumps(d) + '\n')
            self.assertEqual(len(rr7.check(out)), 1)


class Reread(unittest.TestCase):
    """FEAT.126 stage 4b: the props reread decides what it answered -- its kind through the registry and its verdict --
    and its closed fields ride on the drawn item; a hand layer still wins; what it did not answer keeps the old path."""
    STONE = 'A big stone has been set in the road.'

    @staticmethod
    def said(kind, verdict='right', **more):
        out = {'kind': kind, 'material': 'unknown', 'make': 'unknown', 'size': 'normal', 'state': 'whole', 'n': 1,
               'place': 'unknown', 'fixed': 'fixed', 'verdict': verdict, 'note': ''}
        out.update(more)
        return out

    def outcomes(self, report):
        return report['outcomes, reading props']

    def test_unanswered_keeps_the_guard(self):
        entry, report, _ = bake(props=[prop('statue', self.STONE)], desc=self.STONE)
        self.assertEqual((names(entry), self.outcomes(report)), ([], {'decided:unverified': 1}))

    def test_roots_identified_by_reread_hang_from_the_ceiling(self):
        quote = 'Tangled roots dangle from the ceiling'
        entry, _, _ = bake(props=[prop('vine', quote)], desc=quote, terrain='TUNNEL',
                           rr7_items={'p0': self.said('roots')})
        self.assertEqual(names(entry), ['hanging_roots'])

    def test_verdict_right_draws_with_the_rereads_kind(self):
        entry, report, _ = bake(props=[prop('statue', self.STONE)], desc=self.STONE,
                                rr7_items={'p0': self.said('standing_stone')})
        self.assertEqual(names(entry), ['standing_stone'])
        self.assertEqual(self.outcomes(report), {'drawn:props': 1})
        self.assertTrue(entry['baked_props'][0]['evidence'].endswith('[rr-7: standing_stone]'))
        self.assertEqual(report['reread: re-kinded (reading key -> reread kind)'], {'statue -> standing_stone': 1})

    def test_verdict_right_on_the_same_kind_passes_the_guard(self):
        entry, _, _ = bake(props=[prop('statue', self.STONE)], desc=self.STONE, rr7_items={'p0': self.said('statue')})
        self.assertEqual(names(entry), ['statue'])
        self.assertTrue(entry['baked_props'][0]['evidence'].endswith('[rr-7]'))

    def test_rubble_is_stone_and_a_mess_of_refuse_is_not(self):
        for what, drawn in (('garbage and bones', ['bones']), ('piles of garbage', []),
                            ('old rags and rubble', ['rubble'])):
            quote = 'The floor is covered with ' + what
            entry, _, _ = bake(props=[prop('rubble', quote, what=what)], desc=quote,
                               rr7_items={'p0': self.said('rubble')})
            self.assertEqual(names(entry), drawn, what)

    def test_mismap_is_not_drawn(self):
        entry, report, _ = bake(props=[prop('statue', self.STONE)], desc=self.STONE,
                                rr7_items={'p0': self.said('statue', 'mismap')})
        self.assertEqual((names(entry), self.outcomes(report)), ([], {'decided:mismap': 1}))
        self.assertIn('decided:mismap', pb.OUTCOMES)

    def test_a_catch_all_is_rekinded(self):
        entry, report, _ = bake(props=[prop('other', self.STONE, what='a big stone')], desc=self.STONE)
        self.assertEqual(self.outcomes(report), {'decided:reread': 1}, 'unanswered: waits as before')
        entry, report, _ = bake(props=[prop('other', self.STONE, what='a big stone')], desc=self.STONE,
                                rr7_items={'p0': self.said('boulder')})
        self.assertEqual(names(entry), ['boulder'])

    def test_a_rekind_to_a_non_prop_takes_its_outcome(self):
        for kind in ('crowd', 'loose', 'system', 'none'):
            entry, report, _ = bake(props=[prop('statue', self.STONE)], desc=self.STONE, rr7_items={'p0': self.said(kind)})
            self.assertEqual((names(entry), self.outcomes(report)), ([], {'decided:' + kind: 1}), kind)

    def test_a_feature_row_is_decided_by_its_index(self):
        row = ['vegetation', 'flowers', 'pale', '', 'Pale flowers grow here']
        entry, report, _ = bake(features=[row], rr7_items={'f0': self.said('flowers', 'mismap')})
        self.assertEqual((names(entry), report['outcomes, feature rows']), ([], {'decided:mismap': 1}))

    def test_the_hand_still_wins(self):
        for hand in ({'suppress': ['standing_stone']}, {'props': [{'prop': 'well'}]}):
            entry, report, _ = bake(props=[prop('statue', self.STONE)], desc=self.STONE, hand={'mume:1': hand},
                                    rr7_items={'p0': self.said('standing_stone')})
            self.assertEqual((names(entry), self.outcomes(report)), ([], {'decided:hand': 1}), hand)

    def test_the_closed_fields_are_carried(self):
        entry, _, _ = bake(props=[prop('statue', self.STONE, where='')], desc=self.STONE,
                           rr7_items={'p0': self.said('standing_stone', material='rough_stone', size='massive',
                                                      state='worn', make='natural', n=3, place='walls')})
        item = entry['baked_props'][0]
        self.assertEqual({k: item.get(k) for k in ('material', 'make', 'size', 'state', 'n', 'where')},
                         {'material': 'rough_stone', 'make': 'natural', 'size': 'massive', 'state': 'worn', 'n': 3,
                          'where': 'walls'})

    def test_a_default_field_from_the_reread_clears_the_first_pass(self):
        entry, _, _ = bake(props=[prop('standing_stone', self.STONE, what='big stone')], desc=self.STONE,
                           rr7_items={'p0': self.said('standing_stone', size='normal')})
        self.assertNotIn('size', entry['baked_props'][0], 'the first pass read "big" as large; the reread says normal')

    def test_where_keeps_the_readings_side(self):
        self.assertEqual(pb.with_reread({'where': 'against the east wall'}, self.said('x', place='west'))['where'],
                         'against the east wall')
        self.assertEqual(pb.with_reread({'where': 'by the road'}, self.said('x', place='west'))['where'], 'by the road, west')
        self.assertEqual(pb.with_reread({'where': 'here'}, self.said('x', place='far'))['where'], 'here')

    def test_an_exit_keeps_its_kind_and_takes_the_fields(self):
        exits = {'east': {'kind': ['archway', '', 'A natural archway of living rock stands to the east']}}
        entry, report, _ = bake(exits=exits, rr7_items={'x:east': self.said('none', 'mismap', material='living_rock')})
        self.assertEqual(report['outcomes, exit kinds'], {'drawn:opening': 1})
        self.assertEqual(entry['baked_props'][0].get('material'), 'living_rock')

    def test_platform_is_a_timber_outlook(self):
        self.assertEqual(pr.final(REG, 'platform').get('kind'), 'timber_outlook')


GOODS = {'kind': 'produce', 'n': 10, 'amount': 'many', 'size': 'small', 'state': 'worn', 'place': 'west', 'verdict': 'right'}


class Harvest(unittest.TestCase):
    """FIX.1386: the fruit, berries and roots the reread reads off a growing plant are the plant's; goods stand where they are sold or stored."""

    def drawn(self, sub, what, quote, more=(), **room):
        row = ['forage', sub, what, 'stated', quote]
        return bake(features=[*more, row], desc=quote, rr7_items={'f%d' % len(more): dict(GOODS)}, **room)[0]['baked_props']

    def test_gathered_berries_draw_one_bush_not_ten(self):
        items = self.drawn('berries', 'blackberries', 'ten piles of blackberries')
        self.assertEqual([i['prop'].split('@')[0] for i in items], ['bush'])
        self.assertFalse({'n', 'amount', 'size', 'state'} & set(items[0]))
        self.assertEqual(items[0]['where'], 'west')

    def test_a_bush_the_reading_names_carries_its_own_berries(self):
        items = self.drawn('berries', 'blackberries', 'ten piles of blackberries', [['vegetation', 'bushes', 'thorny shrub', 'stated', 'thorny shrub']])
        self.assertEqual(len(items), 1)
        self.assertNotIn('n', items[0])

    def test_the_words_choose_the_plant(self):
        for sub, what, kind in (('fruit', 'plums', 'tree'), ('fruit', 'wild strawberries', 'herbs'), ('berries', 'wild strawberries', 'herbs'),
                                ('fruit', 'juicy grapes', 'vine'), ('berries', 'rowan berries', 'tree'), ('crop', 'turnips', 'crops'),
                                ('fruit', 'cherry shrubs', 'bush')):
            self.assertEqual([i['prop'].split('@')[0] for i in self.drawn(sub, what, what)], [kind], what)

    def test_grapes_named_as_a_crop_are_vines(self):
        quote = 'three piles of juicy grapes'
        for said in (GOODS, dict(GOODS, kind='crops')):
            items = bake(features=[['vegetation', 'crops', 'grapes', 'stated', quote]], desc=quote, rr7_items={'f0': said})[0]['baked_props']
            self.assertEqual([i['prop'].split('@')[0] for i in items], ['vine'])

    def test_goods_sold_or_stored_stay_goods(self):
        self.assertIn('produce', [i['prop'].split('@')[0] for i in self.drawn('fruit', 'apples', 'apples', room={'mob': ['FOOD_SHOP']})])
        self.assertIn('produce', [i['prop'].split('@')[0] for i in self.drawn('fruit', 'apples', 'apples', terrain='INDOORS',
                                                                             room={'sky': 'roofed'})])


LAMP_LINE = 'A street-lamp of black iron stands at the corner.'
CONTENTS = {'lines': {LAMP_LINE: ['fixture', 'street-lamp', 'other'], 'A grassy mound rises here.': ['fixture', 'mound', 'other'],
                      'A pale ghost glides by.': ['mob', 'ghost', '']},
            'also_props': {'A skeleton lies in the dust.': ['skeleton', 'bones']},
            'kinds': {'street-lamp': 'lamp'}}


class ContentsSource(unittest.TestCase):
    """FEAT.126 / FIX.349: the fixture lines of a room's contents are one more reading source."""

    def test_a_fixture_line_draws_its_kind_with_the_line_as_evidence(self):
        entry, _, _ = bake(room={'contents': LAMP_LINE + '\n'}, contents=CONTENTS)
        lamp = [i for i in entry['baked_props'] if i['prop'] == 'lamp']
        self.assertEqual(len(lamp), 1)
        self.assertEqual((lamp[0]['origin'], lamp[0]['rule']), ('words', 'contents'))
        self.assertIn(LAMP_LINE, lamp[0]['evidence'])

    def test_a_thing_that_can_be_taken_but_is_worth_drawing_is_drawn_too(self):
        entry, _, _ = bake(room={'contents': 'A skeleton lies in the dust.\n'}, contents=CONTENTS)
        self.assertIn('corpse:skeleton', names(entry))

    def test_only_fixture_evidence_survives_frozen_contents(self):
        loose = (
            '  A canoe has been   left here.',
            'A reed boat is here.',
            'A spear lies here.',
            'A short sword is lying here.',
            'A dropped axe rests beside the wall.',
            'A corpse rests in the shade.',
            'A skeleton lies in the dust.',
            'A silver cask has been carelessly left here.',
        )
        fixtures = (
            'A marble fountain bubbles in the middle of the square.',
            'A deep well stands beside the road.',
            'A ferry is moored at the quay.',
            'A ferry lies here, moored to a pier.',
            'The remains of some stairs lie here in a pile.',
            'A small pool lies here.',
            'A stone bed lies here beside a slab.',
        )
        catalogue = {fixtures[-1]: ['fixture', 'bed', 'bed'], fixtures[-2]: ['feature', 'pool', ''],
                     loose[-1]: ['fixture', 'cask', 'barrel']}
        self.assertEqual(list(pb.pc.eligible_lines('\n'.join(loose + fixtures), catalogue)), list(fixtures))

    def test_loose_contents_never_enter_the_candidates_and_also_props_are_drawn(self):
        loose = 'A bronze barrel has been left here.'
        skeleton = 'A bleached skeleton is here.'
        well = 'A granite well stands by the gate.'
        catalogue = {'lines': {loose: ['fixture', 'barrel', 'barrel'], well: ['fixture', 'well', 'well']},
                     'also_props': {skeleton: ['skeleton', 'bones']}, 'kinds': {}}
        room = {'contents': '\n'.join((loose, skeleton, well))}
        props = [prop('barrel', 'bronze barrel'), prop('bones', 'bleached skeleton')]
        entry, _, _ = bake(props=props, room=room, contents=catalogue)
        self.assertEqual(names(entry), ['corpse:skeleton', 'well'])
        entry, _, _ = bake(props=props, room=room, contents=catalogue, desc='A bronze barrel stands against the wall.')
        self.assertEqual(names(entry), ['barrel', 'corpse:skeleton', 'well'])

    def test_a_kind_the_room_has_is_not_drawn_twice(self):
        entry, _, _ = bake(props=[prop('lamp', 'a street lamp')], room={'contents': LAMP_LINE + '\n'}, contents=CONTENTS)
        self.assertEqual(names(entry).count('lamp'), 1)

    def test_a_kind_the_registry_does_not_draw_is_left_out(self):
        entry, _, _ = bake(room={'contents': 'A grassy mound rises here.\n'}, contents=CONTENTS)
        self.assertEqual([n for n in names(entry) if n.startswith('mound')], [])

    def test_a_creature_line_draws_nothing_and_an_unread_room_gets_nothing(self):
        entry, _, _ = bake(room={'contents': 'A pale ghost glides by.\n'}, contents=CONTENTS)
        self.assertEqual(names(entry), [])
        entry, _, _ = bake(read=False, room={'contents': LAMP_LINE + '\n'}, contents=CONTENTS)
        self.assertEqual(names(entry), [])

    def test_a_hand_layer_that_suppresses_the_kind_wins(self):
        entry, _, _ = bake(room={'contents': LAMP_LINE + '\n'}, contents=CONTENTS, hand={'mume:1': {'suppress': ['lamp']}})
        self.assertNotIn('lamp', names(entry))

    def test_no_frontage_no_bridge_no_roofed_tree_and_no_excluded_area(self):
        c = {'lines': {'A hut stands here.': ['fixture', 'hut', 'other'], 'A rope bridge stretches east.': ['fixture', 'bridge', 'other'],
                       'An apple tree grows here.': ['fixture', 'tree', 'other'], LAMP_LINE: ['fixture', 'street-lamp', 'other']},
             'also': {}, 'kinds': {'street-lamp': 'lamp'}}
        for line in ('A hut stands here.', 'A rope bridge stretches east.'):
            entry, _, _ = bake(room={'contents': line + '\n'}, contents=c)
            self.assertEqual(names(entry), [], line)
        entry, _, _ = bake(room={'contents': 'An apple tree grows here.\n'}, terrain='INDOORS', contents=c)
        self.assertNotIn('tree', names(entry))
        entry, _, _ = bake(room={'contents': LAMP_LINE + '\n', 'area': 'Valinor'}, contents=c)
        self.assertEqual(names(entry), [])
        entry, _, _ = bake(room={'contents': LAMP_LINE + '\n', 'area': 'Eregion'}, contents=c)
        self.assertIn('lamp', names(entry))

    def test_the_shipped_contents_kinds_are_drawn_registry_kinds(self):
        data = __import__("bake.props.contents", fromlist=["load_contents"]).load_contents()
        self.assertTrue(data['lines'])
        for noun, key in data['kinds'].items():
            self.assertIn(key, REG, 'contents_kinds.json maps %r to %r: no such registry row' % (noun, key))

    def test_hanging_formations_have_no_floor_prop(self):
        for kind in ('stalactite', 'stalactites', 'icicles', 'stalagmites'):
            with self.subTest(kind=kind):
                desc = 'Stalactites and icicles hang from the ceiling.'
                entry, _, _ = bake(props=[prop(kind, desc)], desc=desc, terrain='CAVERN')
                self.assertEqual(names(entry), [])


if __name__ == '__main__':
    unittest.main()


class UnderItsSky(unittest.TestCase):
    DESC = 'Small colourless crystals glitter inside the broken rocks.'
    SMALL = {'kind': 'crystals', 'material': 'crystal', 'make': 'natural', 'size': 'small', 'state': 'whole', 'n': 0,
             'place': 'unknown', 'fixed': 'fixed', 'verdict': 'right', 'note': ''}

    def crystals(self, **room):
        terrain = room.pop('terrain', 'HILLS')
        rr7 = room.pop('rr7', self.SMALL)
        return bake(props=[prop('crystals', 'Small colourless crystals')], desc=self.DESC, terrain=terrain, room=room,
                    rr7_items={'p0': rr7})

    def test_crystals_under_an_open_sky_are_left_out(self):
        for terrain in ('HILLS', 'CAVERN', 'TUNNEL', 'CITY'):
            entry, report, _ = self.crystals(terrain=terrain, sky='open')
            self.assertEqual(names(entry), [], terrain)
            self.assertEqual(report['outcomes, reading props'], {'decided:placement': 1}, terrain)
            self.assertEqual(report[pb.SKY_REPORT], {'crystals': 1}, terrain)

    def test_crystals_stand_only_in_covered_caves_and_tunnels(self):
        for terrain in ('CAVERN', 'TUNNEL'):
            for sky in ('underground', 'roofed'):
                entry, _, _ = self.crystals(terrain=terrain, sky=sky)
                self.assertEqual([pb.kind_of(n) for n in names(entry)], ['crystals'], (terrain, sky))
        for terrain in ('CITY', 'ROAD', 'INDOORS', 'SHALLOW', 'UNDERWATER', 'HILLS', 'FIELD'):
            for sky in ('underground', 'roofed'):
                for size in ('small', 'normal', 'large'):
                    entry, report, _ = self.crystals(terrain=terrain, sky=sky, rr7=dict(self.SMALL, size=size))
                    self.assertEqual(names(entry), [], (terrain, sky, size))
                    self.assertEqual(report[pb.SKY_REPORT], {'crystals': 1}, (terrain, sky, size))

    def test_crystals_under_a_hand_layers_roof_stand_in_a_cave(self):
        entry, _, _ = bake(props=[prop('crystals', 'Small colourless crystals')], desc=self.DESC, terrain='CAVERN',
                           rr7_items={'p0': self.SMALL}, hand={'mume:1': {'roofed': True}})
        self.assertEqual([pb.kind_of(n) for n in names(entry)], ['crystals'])

    def test_built_hall_rubies_row_does_not_place_crystals(self):
        desc = 'The great hall extends before you, an avenue lined by bright rubies. By the light of the glittering gems, Dwarves sit.'
        rr7 = {'kind': 'crystals', 'material': 'crystal', 'make': 'natural', 'size': 'normal', 'state': 'whole',
               'n': 0, 'amount': 'many', 'place': 'around', 'fixed': 'fixed', 'verdict': 'right', 'note': 'rubies'}
        entry, report, _ = bake(features=[['built', 'decoration', 'gems and rubies', 'stated', 'the glittering gems']],
                                desc=desc, terrain='CITY', room={'sky': 'underground'}, rr7_items={'f0': rr7})
        self.assertEqual(names(entry), [])
        self.assertEqual(report['outcomes, feature rows'], {'decided:placement': 1})
        self.assertEqual(report[pb.SKY_REPORT], {'crystals': 1})

    def test_a_hand_roof_keeps_a_tree_out(self):
        desc = 'A great oak tree grows here.'
        entry, report, _ = bake(props=[prop('tree', desc)], desc=desc, hand={'mume:1': {'roofed': True}})
        self.assertEqual(names(entry), [])
        self.assertEqual(report[pb.SKY_REPORT], {'tree': 1})


class PlacementAtEveryPath(unittest.TestCase):
    """Every path that places an item (reading prop, feature row, exit kind, flag set, word rule, contents line) asks the one gate,
    Baker.placement_allowed, before the item can merge with or suppress another."""

    def test_each_path_applies_sky_and_water_placement(self):
        cases = (
            ('tree', 'An oak tree grows here.', {'sky': 'open'}, {'sky': 'roofed'}, pb.SKY_REPORT),
            ('boat_afloat', 'A small boat is here.', {'terrain': 'WATER'}, {'terrain': 'WATER', 'sky': 'roofed'},
             pb.SKY_REPORT),
            ('crystals', 'Glittering crystals grow here.', {'terrain': 'CAVERN', 'sky': 'underground'},
             {'terrain': 'CITY', 'sky': 'underground'}, pb.SKY_REPORT),
            ('boat_afloat', 'A small boat is here.', {'terrain': 'WATER'}, {'terrain': 'UNDERWATER', 'sky': 'open'},
             pb.WATER_GUARD[0]),
            ('tree', 'An oak tree grows here.', {'terrain': 'WATER'}, {'terrain': 'UNDERWATER'}, pb.WATER_GUARD[0]),
        )
        for kind, desc, allowed, refused, report_key in cases:
            reading = RowsReread.said(kind)
            reg = dict(ON, **{'exit:test': {'decision': 'alias', 'to': kind}})
            paths = {
                'reading prop': ({'props': [prop(kind, desc)], 'rr7_items': {'p0': reading}}, 'reading props'),
                'feature row': ({'features': [['built', 'structures', kind, 'stated', desc]],
                                 'rr7_items': {'f0': reading}}, 'feature rows'),
                'exit kind': ({'exits': {'east': {'kind': ['test', 'stated', desc]}}, 'reg': reg}, 'exit kinds'),
                'flag': ({'sets': {'mob:TEST': {'kinds': [kind]}}}, ''),
                'words': ({'words': [word(kind)], 'reg': ON}, ''),
                'contents': ({'contents': {'lines': {desc: ['fixture', kind, kind]}, 'kinds': {}}}, ''),
            }
            for path, (options, category) in paths.items():
                with self.subTest(kind=kind, path=path, report=report_key):
                    entry, _, _ = bake(desc=desc, room={'contents': desc, 'mob': ['TEST'], **allowed}, **options)
                    self.assertEqual([pb.kind_of(n) for n in names(entry)], [kind])
                    entry, report, _ = bake(desc=desc, room={'contents': desc, 'mob': ['TEST'], **refused}, **options)
                    self.assertEqual(names(entry), [])
                    self.assertEqual(report[report_key], {kind: 1})
                    if category:
                        self.assertEqual(report['outcomes, ' + category], {'decided:placement': 1})
                    self.assertEqual(report['flag sets: rooms given items, by flag'], {})
                    self.assertEqual(report['flag sets: items added, by flag and kind'], {})
                    self.assertEqual(report['contents source: items added by fill_contents, by kind'], {})
                    self.assertEqual(report['words: items kept in read rooms (words_fill), by kind'], {})

    def test_a_refused_flag_item_does_not_suppress_a_later_set(self):
        sets = {'mob:TEST': {'kinds': ['tree']},
                'mob:OTHER': {'kinds': ['stall'], 'unless': ['tree']}}
        entry, _, _ = bake(sets=sets, room={'mob': ['TEST', 'OTHER'], 'sky': 'roofed'})
        self.assertEqual(names(entry), ['stall'])

    def test_only_items_that_survive_placement_and_the_cap_count_on_the_bank(self):
        tree = 'An oak tree grows here.'
        for terrain in ('WATER', 'RAPIDS'):
            for roofed, limit, expected in ((False, 1, {'tree': 1}), (True, 1, {}), (False, 0, {})):
                with self.subTest(terrain=terrain, roofed=roofed, limit=limit):
                    rules = dict(RULES, limits=dict(RULES['limits'], max_props=limit))
                    hand = {'mume:1': {'roofed': roofed}}
                    _, report, _ = bake(props=[prop('tree', tree)], desc=tree, terrain=terrain, hand=hand, rules=rules)
                    self.assertEqual(report[pb.WATER_GUARD[1]], expected)


class RowsReread(unittest.TestCase):
    """The rows reread (2026-11-01): a feature row the bake draws is decided by its rr-7 answer like a reading prop, and
    the water guard keeps what grows on land off the water."""
    FOREST = 'The water lies undisturbed by the foliage from the deep forest running eastwards.'
    TREES = ['vegetation', 'trees', 'a deep forest to the east', 'stated', 'foliage from the deep forest running']

    @staticmethod
    def said(kind, place='unknown', verdict='right'):
        return {'kind': kind, 'material': 'living_wood', 'make': 'grown', 'size': 'large', 'state': 'whole', 'n': 0,
                'place': place, 'fixed': 'fixed', 'verdict': verdict, 'note': ''}

    def test_an_unanswered_row_is_drawn(self):
        entry, report, _ = bake(features=[self.TREES], desc=self.FOREST)
        self.assertEqual(names(entry), ['tree'])
        self.assertEqual(report['outcomes, feature rows'], {'drawn:props': 1})
        self.assertNotIn('[rr-7', entry['baked_props'][0]['evidence'])

    def test_a_row_seen_far_off_is_not_drawn(self):
        entry, report, _ = bake(features=[self.TREES], desc=self.FOREST, rr7_items={'f0': self.said('tree', 'far')})
        self.assertEqual((names(entry), report['outcomes, feature rows']), ([], {'decided:placement': 1}))
        self.assertEqual(report['reread: seen far off (its place far), by kind'], {'tree': 1})

    def test_a_mismapped_row_is_not_drawn(self):
        entry, report, _ = bake(features=[self.TREES], desc=self.FOREST, rr7_items={'f0': self.said('tree', verdict='mismap')})
        self.assertEqual((names(entry), report['outcomes, feature rows']), ([], {'decided:mismap': 1}))

    def test_an_answered_row_in_the_room_is_drawn_with_its_side(self):
        entry, _, _ = bake(features=[self.TREES], desc=self.FOREST, rr7_items={'f0': self.said('tree', 'east')})
        self.assertEqual(names(entry), ['tree@east'])
        self.assertIn('[rr-7', entry['baked_props'][0]['evidence'])

    def test_the_water_guard_kinds_grow_and_water_plants_are_not_among_them(self):
        on_land = {k for k, v in RULES['kinds'].items() if v.get('on_land')}
        self.assertTrue({'tree', 'bush', 'crops', 'hedge', 'flowers', 'bracken'} <= on_land)
        self.assertFalse({'reeds', 'lilies', 'boat_afloat'} & on_land)

    def test_the_water_guard_under_water_and_on_a_river(self):
        entry, report, _ = bake(features=[self.TREES], desc=self.FOREST, terrain='UNDERWATER')
        self.assertEqual((names(entry), report['outcomes, feature rows']), ([], {'decided:placement': 1}))
        self.assertEqual(report[pb.WATER_GUARD[0]], {'tree': 1})
        reeds = 'Reeds grow thick along the bank.'
        entry, report, _ = bake(features=[self.TREES, ['vegetation', 'water plants', 'reeds', 'stated', 'Reeds grow thick']],
                                desc=self.FOREST + ' ' + reeds, terrain='WATER')
        self.assertEqual(sorted(names(entry)), ['reeds', 'tree'])
        self.assertEqual(report[pb.WATER_GUARD[1]], {'tree': 1})

    def test_add_puts_new_items_into_the_layer_and_stamps_the_room(self):
        import gzip
        import tempfile
        good = ['tree', 'living_wood', 'grown', 'large', 'whole', 0, 'far', 'fixed', 'right', '']
        with tempfile.TemporaryDirectory() as tmp:
            out = os.path.join(tmp, 'rr7.jsonl.gz')
            old = {'key': 'mume:1', 'reader': {'model': 'm', 'prompt': 'rr-7', 'date': 'd'},
                   'items': {'p0': dict(zip(rr7.FIELDS, ['statue'] + good[1:]))}}
            with gzip.open(out, 'wt') as f:
                f.write(json.dumps(old) + '\n')
            os.makedirs(os.path.join(tmp, 'run', 'out'))
            with open(os.path.join(tmp, 'run', 'out', 'r000.txt'), 'w') as f:
                f.write(json.dumps({'k': 'mume:1', 'i': {'f3': good, 'p0': ['bush'] + good[1:]}}) + '\n')
                f.write(json.dumps({'k': 'mume:2', 'i': {'f1': good}}) + '\n')
            scope = {'room_items': {'mume:1': [{'id': 'f3'}], 'mume:2': [{'id': 'f1'}, {'id': 'f2'}]}}
            rep = rr7.add([os.path.join(tmp, 'run')], scope, 'm2', 'd2', out, None)
            self.assertEqual((rep['rooms_added_to'], rep['rooms_new'], rep['rooms_incomplete']), (1, 1, 1))
            got = {d['key']: d for d in map(json.loads, gzip.open(out, 'rt'))}
            self.assertEqual(got['mume:1']['items']['p0']['kind'], 'statue')
            self.assertEqual(got['mume:1']['items']['f3']['place'], 'far')
            self.assertEqual(got['mume:1']['reader']['rows'], {'model': 'm2', 'prompt': 'rr-7', 'date': 'd2'})
            self.assertEqual(rr7.check(out), [])


class StandOn(unittest.TestCase):
    """FIX.786: a thing the words put on a piece of furniture the room holds stands on it (`on`), never hung or along the walls."""
    def setUp(self):
        reg = pr.load()
        self.tops, self.aliases = pb.tops_of(reg), pb.aliases_of(reg)

    def on(self, items):
        return {it['prop']: it.get('on') for it in pb.stand_on(copy.deepcopy(items), self.tops, self.aliases)}

    def test_the_lantern_on_the_cart(self):
        got = self.on([{'prop': 'mine_cart'}, {'prop': 'lamp', 'where': 'on the cart'}, {'prop': 'rubble', 'where': 'entrance'}])
        self.assertEqual(got, {'mine_cart': None, 'lamp': 'mine_cart', 'rubble': None})

    def test_only_the_first_phrase_names_the_host(self):
        got = self.on([{'prop': 'shelf'}, {'prop': 'wall_painting', 'where': 'on the wall before the bookshelves'}])
        self.assertIsNone(got['wall_painting'])

    def test_an_alias_names_the_host_and_its_look_stays(self):
        got = self.on([{'prop': 'counter'}, {'prop': 'notice', 'where': 'on the bar'}, {'prop': 'table:marble'},
                       {'prop': 'lectern', 'where': 'on the desk'}])
        self.assertEqual((got['notice'], got['lectern']), ('counter', 'table:marble'))

    def test_no_host_in_the_room_no_furniture_on_furniture(self):
        got = self.on([{'prop': 'lamp', 'where': 'on the table'}, {'prop': 'table'}, {'prop': 'barrel', 'where': 'on the table'}])
        self.assertEqual((got['lamp'], got['barrel']), ('table', None))
        self.assertIsNone(self.on([{'prop': 'lamp', 'where': 'on the table'}])['lamp'])

    def test_every_top_is_a_drawn_kind(self):
        reg = pr.load()
        for kind in self.tops:
            self.assertEqual(reg[kind]['decision'], 'draw', kind)


class SeenBeyond(unittest.TestCase):
    """A thing the words see on a side, where the way on that side leads to a room whose own reading has it, is that room's,
    drawn there only (FIX.465: Market Square's "between it and you there is a well", south, stood a second well beside the
    well of At the Well). Two rooms each seeing the other's keep theirs; a side with no way, or a room beyond without it, keeps it."""

    SQUARE = 'The Inn is south of the square, and between it and you there is a well.'
    WELL = 'A circular stone well has been built here.'

    def baked(self, beyond_where='here', way=True, beyond_has=True, kind='well', square=None, quotes=('there is a well', 'circular stone well')):
        mm = {1: {'name': 'Market Square', 'desc': square or self.SQUARE, 'contents': '', 'terrain': 'CITY', 'exs': {'s': [2]} if way else {}},
              2: {'name': 'At the Well', 'desc': self.WELL, 'contents': '', 'terrain': 'CITY', 'exs': {'n': [1]} if way else {}}}
        readings = {'mume:1': {'props': [prop(kind, quotes[0], where='south')], 'features': [], 'exits': {}},
                    'mume:2': {'props': [prop(kind, quotes[1], where=beyond_where)] if beyond_has else [],
                               'features': [], 'exits': {}}}
        dump = {i: {'words': [], 'tally': {}, 'variant': -1, 'today': [], 'doors': [], 'open': []} for i in (1, 2)}
        mm[2]['desc'] = mm[2]['desc'] if kind == 'well' else square
        rooms, report, _ = pb.plan(mm, {1: 'mume:1', 2: 'mume:2'}, readings, dump, REG, RULES, sets=SETS)
        return ([pb.kind_of(n) for n in names(rooms['mume:1'])], [pb.kind_of(n) for n in names(rooms['mume:2'])], report)

    def test_the_well_seen_through_the_way_stands_only_beyond(self):
        square, well, report = self.baked()
        self.assertNotIn('well', square)
        self.assertIn('well', well)
        self.assertEqual([b['there'] for b in report['seen through a way, drawn in the room beyond']], ['mume:2'])

    def test_each_seeing_the_other_keeps_both(self):
        square, well, _ = self.baked(beyond_where='north')
        self.assertIn('well', square)
        self.assertIn('well', well)

    def test_no_way_there_or_no_well_beyond_keeps_it(self):
        self.assertIn('well', self.baked(way=False)[0])
        self.assertIn('well', self.baked(beyond_has=False)[0])

    def test_the_ford_seen_through_the_way_is_only_beyond(self):
        ford = 'You can ford the river here.'
        square, beyond, _ = self.baked(kind='ford', square=ford, quotes=('ford the river', 'ford the river'))
        self.assertNotIn('ford', square)
        self.assertIn('ford', beyond)

    def test_a_fence_running_on_stands_in_both(self):
        fence = 'An old wooden fence runs along the road to the south.'
        square, beyond, _ = self.baked(kind='fence', square=fence, quotes=('old wooden fence', 'old wooden fence'))
        self.assertIn('fence_run', square)
        self.assertIn('fence_run', beyond)


class WagonLook(unittest.TestCase):
    def test_wrecked_wain_reading_and_contents_become_one_wrecked_cart(self):
        line = 'A wain lies wrecked and in pieces on the side of the road.'
        contents = {'lines': {line: ['fixture', 'wain', 'cart']}, 'also_props': {}, 'kinds': {}}
        entry, _, _ = bake(
            props=[prop('wagon', 'wain lies wrecked and in pieces', what='wrecked wain in pieces', where='at the side of the road')],
            desc='Soft green grass covers the ancient road.',
            terrain='ROAD',
            room={'contents': line + '\n'},
            contents=contents,
        )
        self.assertEqual(names(entry), ['cart:wrecked'])

    def test_unhitched_wagon_reading_becomes_cart_without_horse(self):
        desc = 'A hay wagon stands close to the barn.'
        entry, _, _ = bake(
            props=[prop('wagon', 'A hay wagon stands close', what='hay wagon', where='close to the barn')],
            desc=desc,
            terrain='FIELD',
        )
        self.assertEqual(names(entry), ['cart'])

    def test_horse_drawn_wagon_and_coach_keep_wagon_without_duplicate_cart(self):
        desc = 'Old saddles are here and a horse and cart is standing near the east wall.'
        entry, _, _ = bake(
            props=[prop('wagon', 'a horse and cart is standing', what='a horse and cart', where='near the east wall')],
            desc=desc,
            terrain='INDOORS',
        )
        self.assertEqual(names(entry), ['wagon@east'])

        coach = 'The coach to Bree and Tharbad is here.'
        contents = {'lines': {coach: ['fixture', 'coach', 'cart']}, 'also_props': {}, 'kinds': {}}
        entry, _, _ = bake(
            props=[prop('wagon', 'coach to Bree and Tharbad', what='coach to Bree and Tharbad', where='on the road')],
            desc='A quiet wood follows the road.',
            terrain='ROAD',
            room={'contents': coach + '\n'},
            contents=contents,
        )
        self.assertEqual(names(entry), ['wagon'])
        self.assertEqual(entry['baked_props'][0]['origin'], 'reading')

    def test_abandoned_wagon_contents_line_becomes_wrecked_cart(self):
        line = 'An old wagon, ravaged by time and the elements, lies here abandoned.'
        contents = {'lines': {line: ['fixture', 'wagon', 'cart']}, 'also_props': {}, 'kinds': {}}
        entry, _, _ = bake(
            desc='Scattered rocks freckle the landscape.',
            terrain='FIELD',
            room={'contents': line + '\n'},
            contents=contents,
        )
        self.assertEqual(names(entry), ['cart:wrecked'])


class WallArt(unittest.TestCase):
    def test_faded_and_few_follow_the_words(self):
        desc = 'The walls of this cave are cracked and there are some old and now almost completely faded paintings on them.'
        entry, _, _ = bake(
            props=[prop('wall_painting', 'completely faded paintings on them', what='faded wall paintings', where='on the walls')],
            desc=desc,
            terrain='CAVERN',
        )
        item = entry['baked_props'][0]
        self.assertEqual((item['prop'], item.get('faded'), item.get('few')), ('wall_painting', True, True))

    def test_a_few_faint_carvings_bake_faded_and_few(self):
        desc = 'There are a few faint carvings on the wall of the cavern, showing goblins worshipping their leaders.'
        entry, _, _ = bake(
            props=[prop('wall_relief', 'a few faint carvings on the wall', what='faint carvings', where='on the wall')],
            desc=desc,
            terrain='CAVERN',
        )
        item = entry['baked_props'][0]
        self.assertEqual((item['prop'], item.get('faded'), item.get('few')), ('wall_relief', True, True))

    def test_blurred_and_peeling_bake_faded_without_forcing_few(self):
        blurred = 'Painted images line the walls, though many are blurred with age and even more have been defaced by the orcs.'
        entry, _, _ = bake(
            props=[prop('wall_painting', 'Painted images line the walls', what='blurred painted images', where='along the walls')],
            desc=blurred,
            terrain='INDOORS',
            rr7_items={'p0': {'kind': 'wall_painting', 'n': 0, 'amount': 'many'}},
        )
        item = entry['baked_props'][0]
        self.assertEqual((item.get('faded'), item.get('amount')), (True, 'many'))

        peeling = 'The walls have been painted, but the plaster is crumbling and the paint peeling.'
        entry, _, _ = bake(
            props=[prop('wall_painting', 'the plaster is crumbling and the paint peeling', what='painted walls', where='on the walls')],
            desc=peeling,
            terrain='INDOORS',
        )
        item = entry['baked_props'][0]
        self.assertEqual((item.get('faded'), item.get('amount')), (True, None))

    def test_unrelated_few_or_faded_words_leave_normal_art_alone(self):
        desc = 'A few torches line the way. Glory long since faded. Intricate carvings cover the walls.'
        entry, _, _ = bake(
            props=[prop('wall_relief', 'Intricate carvings cover the walls', what='carvings', where='on the walls')],
            desc=desc,
            terrain='INDOORS',
        )
        item = entry['baked_props'][0]
        self.assertNotIn('faded', item)
        self.assertNotIn('few', item)

    def test_the_rereads_amount_of_several_is_not_the_words_few(self):
        desc = 'Large murals cover the north and south walls.'
        entry, _, _ = bake(
            props=[prop('wall_painting', 'Large murals cover the', what='large murals', where='north and south walls')],
            desc=desc,
            terrain='INDOORS',
            rr7_items={'p0': {'kind': 'wall_painting', 'n': 2, 'amount': 'few'}},
        )
        item = entry['baked_props'][0]
        self.assertEqual(item.get('amount'), 'few')
        self.assertNotIn('few', item)

    def test_few_things_beside_one_tapestry_are_not_few_tapestries(self):
        desc = 'This room has few decorative items, with a large tapestry hanging on the eastern wall.'
        entry, _, _ = bake(
            props=[prop('wall_painting', 'large tapestry hanging on the', what='large tapestry', where='eastern wall')],
            desc=desc,
            terrain='INDOORS',
        )
        self.assertNotIn('few', entry['baked_props'][0])

    def test_merged_faded_mention_marks_the_kept_item(self):
        desc = 'Carvings cover the walls. Faint carvings can be seen on each wall.'
        entry, _, _ = bake(
            props=[
                prop('wall_relief', 'Carvings cover the walls', what='carvings', where='on the walls'),
                prop('wall_relief', 'Faint carvings can be seen', what='faint carvings', where='on each wall'),
            ],
            desc=desc,
            terrain='INDOORS',
        )
        item = entry['baked_props'][0]
        self.assertEqual(item.get('faded'), True)

    def test_existing_reread_amount_is_kept(self):
        desc = 'The walls are decorated with paintings, a few portraits and one landscape.'
        entry, _, _ = bake(
            props=[prop('wall_painting', 'paintings, a few portraits', what='paintings', where='on the walls')],
            desc=desc,
            terrain='INDOORS',
            rr7_items={'p0': {'kind': 'wall_painting', 'n': 0, 'amount': 'many'}},
        )
        item = entry['baked_props'][0]
        self.assertEqual(item.get('amount'), 'many')


class MooredBoats(unittest.TestCase):
    DESC = 'A small wooden boat is tied beside the edge.'

    def bake_boat(self, hand=None, terrain='CITY', exs=None, extra_mm=None, words=None, reading_props=None, contents_text='', contents_cfg=None):
        mm = {1: {'name': 'Dock', 'desc': self.DESC, 'contents': contents_text, 'terrain': terrain, 'exs': exs or {}}}
        if extra_mm:
            mm.update(extra_mm)
        props = [prop('boat', 'small wooden boat', what='a small wooden boat')] if reading_props is None else reading_props
        reading = {'props': props, 'features': [], 'exits': {}}
        dump = {rid: {'words': list(words or ()) if rid == 1 else [], 'tally': {}, 'variant': -1, 'today': [], 'doors': [], 'open': []} for rid in mm}
        rooms, _, _ = pb.plan(mm, {1: 'mume:1'}, {'mume:1': reading}, dump, REG, RULES, hand=hand or {}, sets=SETS, contents=contents_cfg)
        return names(rooms['mume:1'])

    def test_waterfront_with_water_sides_becomes_boat_afloat_and_no_mooring_stays_boat(self):
        for kind in ('dock', 'pier', 'jetty', 'quay', 'landing'):
            hand = {'mume:1': {'waterfront': {'kind': kind, 'deck': 'planks', 'water_sides': ['north']}}}
            self.assertEqual(self.bake_boat(hand=hand), ['boat_afloat'], kind)
        no_mooring = {'mume:1': {'waterfront': {'kind': 'quay', 'deck': 'stone', 'water_sides': []}}}
        self.assertEqual(self.bake_boat(hand=no_mooring), ['boat'])
        ashore = {'mume:1': {'waterfront': {'kind': 'dock', 'deck': 'planks', 'water_sides': ['east']}, 'boat_ashore': 'readings.json'}}
        self.assertEqual(self.bake_boat(hand=ashore), ['boat'])
        vessel = {'mume:1': {'waterfront': {'kind': 'vessel', 'deck': 'planks', 'water_sides': ['north']}}}
        self.assertEqual(self.bake_boat(hand=vessel), ['boat'])
        roofed = {'mume:1': {'waterfront': {'kind': 'dock', 'deck': 'planks', 'water_sides': ['north']}, 'roofed': 'layout_hand.json'}}
        self.assertEqual(self.bake_boat(hand=roofed), ['boat'])

    def test_non_waterfront_room_with_water_exit_keeps_boat_on_land(self):
        got = self.bake_boat(
            exs={'north': [2]},
            extra_mm={2: {'name': 'River', 'desc': 'Water flows.', 'contents': '', 'terrain': 'WATER', 'exs': {'south': [1]}}},
        )
        self.assertEqual(got, ['boat'])

    def test_word_rule_and_contents_boats_follow_the_same_moored_decision(self):
        hand = {'mume:1': {'waterfront': {'kind': 'quay', 'deck': 'stone', 'water_sides': ['south']}}}
        got_words = self.bake_boat(hand=hand, reading_props=[], words=[{'kind': 'boat', 'rule': 'test', 'evidence': 'boat', 'fill': True}])
        self.assertEqual(got_words, ['boat_afloat'])
        self.assertEqual(self.bake_boat(hand={}, reading_props=[], words=[{'kind': 'boat', 'rule': 'test', 'evidence': 'boat', 'fill': True}]), ['boat'])
        cfg = {'lines': {'A small boat rests here.': ['fixture', 'boat', 'boat']}, 'kinds': {'boat': 'boat'}}
        got_contents = self.bake_boat(hand=hand, reading_props=[], contents_text='A small boat rests here.', contents_cfg=cfg)
        self.assertEqual(got_contents, ['boat_afloat'])
        self.assertEqual(self.bake_boat(hand={}, reading_props=[], contents_text='A small boat rests here.', contents_cfg=cfg), ['boat'])
