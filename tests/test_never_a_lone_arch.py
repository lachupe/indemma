"""FIX.1241, ADR 0427 (the user, 2026-12-17: "Never put a single archway anywhere. Never"; 2026-12-18: "thats archway with a
wall, not without it"): an arch stands only inside a wall on both its sides. The rules that keep it, over every arch kind, and the data that must meet them: the bake's decision never places an
arch kind with no side (bake/props/decide.py, `no_wall`), the hand layers stand none loose, a way's frame with no course of its own
never stands (bake/side_pieces/side_frame.py frame_stands()), no hand gem stands an arch model outside its curtain, no kind
draws a ring of free arches. tests/test_lone_arches_baked.py judges the made world by the same rule."""
import json
import math
import os
import re
import sys
import unittest
from collections import defaultdict

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tests'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
from bake.edges import kit_face as kf  # noqa: E402
from bake.planes import building_fronts as bf, front_rules  # noqa: E402
from bake.props import decide as pb  # noqa: E402
from bake.props import registry as pr  # noqa: E402
from bake.side_pieces import side_frame as fr  # noqa: E402
from bake.side_pieces import side_pieces_file as spf  # noqa: E402
from bake.side_pieces import side_kits as sk  # noqa: E402
import test_edges_doors as td  # noqa: E402
import test_props_bake as tb  # noqa: E402
import test_side_kits as tk  # noqa: E402

RULES = os.path.join(ROOT, 'data', 'props', 'rules.json')
GEMS = os.path.join(ROOT, 'data', 'overlays', 'gems_hand.json')
ARCH_MODEL = re.compile(r'(?:^|[_:-])arch(?:$|[_-])')
CURTAIN_SLACK = 1.0
COURSE_CELL = 16.0


def arch_kinds():
    reg = pr.load()
    with open(RULES, encoding='utf-8') as f:
        kinds = json.load(f)['kinds']
    opening = {k for k, row in reg.items() if row.get('builder') == 'opening' and ':' not in k}
    return sorted(opening | {k for k, spec in kinds.items() if spec.get('along_way')})


def loose(name, arches):
    return pb.kind_of(name) in arches and '@' not in str(name)


def floor_span_arch(gem):
    """Whether a gem whose piece name contains `arch` is a structural floor/bridge span carrying a walkable road between approaches,
    not a freestanding doorway archway (ADR 0427): it sits on `socket: "floor"`, supplies `floor_of` for at least two rooms, and
    reaches `over` at least one approach room beyond its own `floor_of`."""
    if gem.get('socket') != 'floor':
        return False
    floors = set(gem.get('floor_of') or ())
    approaches = set(gem.get('over') or ()) - floors
    return len(floors) >= 2 and bool(approaches)


def arch_framed(row):
    look = row[4] if len(row) > 4 and isinstance(row[4], dict) else {}
    frame = look.get('frame', 'none')
    return frame in fr.WALLED_FRAMES or row[2] in fr.ARCH_TYPES and frame != 'none'


def drawn_depths(head, rec):
    across = rec['w'] / 100.0
    meshes = (head.get('kits') or {}).get('meshes') or {}
    for i, name in enumerate(head.get('meshes') or ()):
        row = meshes.get(name)
        if row:
            across[rec['mesh'] == i] = sk.depth_of(name[4:].partition(':')[0]) * row['depth'] * row.get('flat', 1.0)
    return across


def drawn_spans(at, rec, depths, i, x, y, yaw):
    dx, dy = at['x'][i] - x, at['y'][i] - y
    turn = rec['yaw'][i] / 65535.0 * math.tau - yaw
    co, sn = np.abs(np.cos(turn)), np.abs(np.sin(turn))
    wide, deep = rec['w'][i] / 100.0, depths[i]
    return (dx * math.cos(yaw) + dy * math.sin(yaw), (co * wide + sn * deep) / 2.0,
            dy * math.cos(yaw) - dx * math.sin(yaw), (sn * wide + co * deep) / 2.0)


def arch_judgements(head, rec):
    at = spf.placed(head, rec)
    roles = [head['roles'][r & 0x7f] for r in rec['role']]
    depths = drawn_depths(head, rec)
    rounding = float(head['tile']) / 65535.0 + 0.005
    by_edge = defaultdict(list)
    for i, e in enumerate(rec['edge']):
        by_edge[int(e)].append(i)
    course = np.flatnonzero([role not in fr.OPENING_ROLES for role in roles])
    cells = defaultdict(list)
    for i, frame, storey, x, y in zip(course.tolist(), at['frame'][course].tolist(), at['storey'][course].tolist(),
                                      (at['x'][course] // COURSE_CELL).tolist(), (at['y'][course] // COURSE_CELL).tolist(), strict=False):
        cells[frame, storey, x, y].append(i)
    course_reach = float(np.hypot(rec['w'][course] / 100.0, depths[course]).max(initial=0.0)) / 2.0
    framed = {k for k, row in (head.get('entrances') or {}).items() if arch_framed(row)}
    walled = {}
    for e, ii in sorted(by_edge.items()):
        key = head['edges'][e]
        arch = [i for i in ii if roles[i] == 'kit_door' or key in framed and roles[i] in fr.FRAME_ROLES]
        if not arch:
            continue
        xs, ys = at['x'][ii], at['y'][ii]
        axis, heading = (at['x'], 0.0) if np.ptp(xs) >= np.ptp(ys) else (at['y'], math.pi / 2.0)
        uc = float(np.mean([axis[i] for i in arch]))
        lead = max(arch, key=lambda i: rec['w'][i])
        x, y, yaw = at['x'][lead], at['y'][lead], rec['yaw'][lead] / 65535.0 * math.tau
        if math.cos(yaw - heading) < 0.0:
            yaw += math.pi
        s, half, v, thick = drawn_spans(at, rec, depths, np.array(arch), x, y, yaw)
        lo, hi, back, front = (s - half).min(), (s + half).max(), (v - thick).min(), (v + thick).max()
        mid = (lo + hi) / 2.0
        reach = math.hypot(max(-lo, hi), max(-back, front)) + course_reach
        near = [i for cx in range(int((x - reach) // COURSE_CELL), int((x + reach) // COURSE_CELL) + 1)
                for cy in range(int((y - reach) // COURSE_CELL), int((y + reach) // COURSE_CELL) + 1)
                for i in cells.get((int(at['frame'][lead]), int(at['storey'][lead]), cx, cy), ()) if rec['edge'][i] != e]
        s, half, v, thick = drawn_spans(at, rec, depths, np.array(near, int), x, y, yaw)
        touching = ((v + thick >= back - rounding) & (v - thick <= front + rounding)
                    & (s + half >= lo - rounding) & (s - half <= hi + rounding))
        own = [(float(axis[i]), roles[i]) for i in ii]
        other = [(uc + float(u) - mid, roles[near[n]]) for n, u in enumerate(s) if touching[n]]
        walled[key] = fr.walled_both_sides([type('P', (), {'u': u, 'role': role}) for u, role in own + other], uc)
    return walled


def lone_arch_pieces(head, rec):
    return [key for key, walled in arch_judgements(head, rec).items() if not walled]


def client_arches_without_wall(head, rec):
    """The ways of side_pieces.bin's `arches` (the client stands each one's arch, RoomArches) with no built wall on both sides of the middle."""
    at = spf.placed(head, rec)
    roles = [head['roles'][r & 0x7f] for r in rec['role']]
    asked = set(head.get('arches') or ())
    of = {e: key for e, key in enumerate(head['edges']) if key in asked}
    by_edge = defaultdict(list)
    for i, e in enumerate(rec['edge']):
        if int(e) in of:
            by_edge[int(e)].append(i)
    bare = []
    for e, key in of.items():
        ii = by_edge.get(e, [])
        axis = at['x'] if ii and np.ptp(at['x'][ii]) >= np.ptp(at['y'][ii]) else at['y']
        us = [float(axis[i]) for i in ii]
        course = [type('P', (), {'u': u, 'role': roles[i], 'mesh': head['meshes'][int(rec['mesh'][i])]}) for u, i in zip(us, ii, strict=True)]
        if not us or not fr.built_both_sides(course, (min(us) + max(us)) / 2.0):
            bare.append(key)
    return sorted(bare)


def side_file(pieces, entrances):
    roles = ['core', 'frame', 'lintel', 'kit_wall', 'kit_door', 'kit_post']
    edges = sorted({p[0] for p in pieces})
    rec = np.zeros(len(pieces), spf.RECORD)
    for n, (key, role, x, y, *yaw) in enumerate(pieces):
        rec[n]['role'], rec[n]['x'], rec[n]['y'], rec[n]['edge'] = roles.index(role), round(x / 64.0 * 65535), round(y / 64.0 * 65535), edges.index(key)
        rec[n]['w'], rec[n]['yaw'] = 200, round(sum(yaw) / 360.0 * 65535)
    head = {'tile': 64.0, 'tiles': [[0, 0, 0, len(pieces), 0, 0]], 'roles': roles, 'edges': edges, 'entrances': entrances}
    return head, rec


class NeverALoneArch(unittest.TestCase):

    def test_the_census_finds_an_arch_piece_without_wall_on_both_sides(self):
        arch = [1.0, 3.0, 'archway', '', {'frame': 'arch'}]
        head, rec = side_file([('a', 'core', 10.0, 5.0), ('a', 'frame', 12.0, 5.0), ('a', 'lintel', 12.5, 5.0), ('a', 'core', 15.0, 5.0),
                               ('b', 'frame', 12.0, 20.0), ('b', 'core', 15.0, 20.0),
                               ('c', 'kit_wall', 30.0, 10.0), ('c', 'kit_door', 30.0, 12.0), ('c', 'kit_wall', 30.0, 14.0),
                               ('d', 'kit_door', 40.0, 12.0), ('d', 'kit_post', 40.0, 14.0)],
                              {'a': arch, 'b': arch})
        self.assertEqual(lone_arch_pieces(head, rec), ['b', 'd'])

    def test_wall_under_the_arch_key_counts_on_either_side_of_it_however_far(self):
        for name, west, east in (('far along the line', (5.0, 5.0), (20.0, 5.0)), ('off the line', (10.0, 8.0), (14.0, 8.0))):
            with self.subTest(name):
                head, rec = side_file([('arch', 'kit_door', 12.0, 5.0), ('arch', 'kit_wall', *west), ('arch', 'kit_wall', *east)], {})
                self.assertEqual(lone_arch_pieces(head, rec), [])
        head, rec = side_file([('arch', 'kit_door', 12.0, 5.0), ('arch', 'kit_wall', 8.0, 5.0), ('arch', 'kit_wall', 10.0, 5.0)], {})
        self.assertEqual(lone_arch_pieces(head, rec), ['arch'])

    def test_own_wall_on_one_side_and_touching_wall_of_another_key_on_the_other_count_together(self):
        for turn in (0, 180):
            for own, other, lone in ((5.0, 14.0, []), (20.0, 10.0, []), (5.0, 15.0, ['arch']), (20.0, 14.0, ['arch'])):
                with self.subTest(turn=turn, own=own, other=other):
                    head, rec = side_file([('arch', 'kit_door', 12.0, 5.0, turn), ('arch', 'kit_wall', own, 5.0),
                                           ('next', 'kit_wall', other, 5.0)], {})
                    self.assertEqual(lone_arch_pieces(head, rec), lone)

    def test_wall_on_the_arch_line_counts_whichever_key_holds_it(self):
        head, rec = side_file([('arch', 'kit_door', 12.0, 5.0), ('west', 'kit_wall', 10.0, 5.0), ('east', 'kit_wall', 14.0, 5.0)], {})
        self.assertEqual(lone_arch_pieces(head, rec), [])

    def test_an_arch_without_wall_touching_both_sides_on_its_line_is_lone(self):
        for name, east in (('no wall on one side', []), ('wall one unit short', [('east', 'kit_wall', 15.0, 5.0)]),
                           ('wall on a parallel line', [('east', 'kit_wall', 14.0, 8.0)]),
                           ('wall running across', [('east', 'kit_wall', 14.0, 8.0, 90)])):
            with self.subTest(name):
                head, rec = side_file([('arch', 'kit_door', 12.0, 5.0), ('west', 'kit_wall', 10.0, 5.0), *east], {})
                self.assertEqual(lone_arch_pieces(head, rec), ['arch'])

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

    def test_an_archway_on_a_side_with_no_way_out_keeps_its_side(self):
        entry, _, _ = tb.bake(props=[tb.prop('archway', 'a stone arch stands here', where='to the east')], open_=(),
                              desc='A stone arch stands here.', rr7_items={'p0': {'kind': 'archway', 'n': 0}})
        self.assertIn('archway@east', tb.names(entry))

    def test_a_closed_side_with_a_standing_arch_gets_the_kits_gate_as_a_blind_arch(self):
        house = dict(tk.stone('building', 'dwarven_hall'), roofed=True)
        rec = tk.closed('h', 'north', kit_a=house, side_kit='dwarven_hall', doorway_prop={'kind': 'archway', 'dropped': False})
        arch = kf.blind(rec)
        self.assertEqual(arch['piece'], 'gate')
        self.assertTrue(arch['file'])
        self.assertEqual(kf.blind(dict(rec, doorway_prop={'kind': 'archway', 'dropped': True})), {})
        self.assertEqual(kf.blind(dict(rec, doorway_prop={})), {})
        self.assertEqual(kf.blind(dict(rec, kind='opening')), {})

    def test_a_blind_arch_stands_in_its_wall_with_wall_across_its_gap(self):
        sk.use({'edges': [], 'kit_table': tk.KIT_TABLE})
        self.addCleanup(sk.use, {'edges': []})
        rooms, edges = tk.house_map()
        key = 'h:north|'
        blind = {'piece': 'gate', 'file': 'dungeonkit/gate', 'family': 'worked', 'opening': dict(tk.OPENING)}
        edges = [dict(e, blind=blind) if e['key'] == key else e for e in edges]
        _, result = tk.laid(rooms, edges, tk.ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        ps, g = result['pieces'][key], result['geos'][key]
        doors = [q for q in ps if q.role == 'kit_door']
        self.assertEqual(len(doors), 1)
        self.assertAlmostEqual(doors[0].u, g.L / 2.0)
        course = [q for q in ps if q.role not in fr.OPENING_ROLES]
        self.assertTrue(fr.walled_both_sides(course, doors[0].u))
        self.assertTrue([q for q in course if abs(q.u - g.L / 2.0) < 1e-6])
        self.assertNotIn(key, result['entrances'])

    def test_a_reading_archway_over_an_open_indoor_way_gets_wall_and_arch(self):
        step = td.world({'1': {'south': td.way(['2'])}, '2': {'north': td.way(['1'])}},
                        beside=[('1', 'south', '2')], terrain='INDOORS',
                        hand={'mm:1': {'wall_kit': 'bree_stone_blind', 'add': [{'prop': 'archway@south', 'origin': 'hand'}]},
                              'mm:2': {'wall_kit': 'bree_stone_blind'}})
        bare = {'key': '1:south|2:north', 'a': '1', 'b': '2', 'dir_a': 'south', 'dir_b': 'north',
                'kind': 'open', 'passage': 'level', 'exit_a': True, 'exit_b': True,
                'closure_a': {'kind': 'none', 'opening': True}, 'closure_b': {'kind': 'none', 'opening': True}}
        kf.annotate(step, bare)
        self.assertNotIn('kit_a', bare)
        self.assertNotIn('doorway', bare)
        arched = {'key': '1:south|2:north', 'a': '1', 'b': '2', 'dir_a': 'south', 'dir_b': 'north',
                  'kind': 'opening', 'passage': 'level', 'way_kind': 'arch', 'exit_a': True, 'exit_b': True,
                  'closure_a': {'kind': 'none', 'opening': True}, 'closure_b': {'kind': 'none', 'opening': True},
                  'doorway_prop': {'kind': 'archway', 'dropped': False, 'loose_arch': True, 'room': '1', 'with_door': False},
                  'arch': {'kind': 'kit', 'kit': 'bree_stone_blind', 'bars': False}}
        kf.annotate(step, arched)
        self.assertEqual(arched['kit_a']['kit'], 'bree_stone_blind')
        self.assertEqual(arched['kit_b']['kit'], 'bree_stone_blind')
        self.assertEqual(arched['doorway']['piece'], 'gate')
        self.assertTrue(arched['doorway']['file'])
        sk.use({'edges': [], 'kit_table': tk.KIT_TABLE})
        self.addCleanup(sk.use, {'edges': []})
        hall_rooms = {'1': tk.room(0, 1), '2': tk.room(0, 0)}
        way_edge = dict(arched, doorway={'piece': 'gate', 'file': 'dungeonkit/gate', 'family': 'worked', 'opening': dict(tk.OPENING)})
        edges = [way_edge] + [tk.closed('1', s) for s in ('north', 'east', 'west')] + [tk.closed('2', s) for s in ('south', 'east', 'west')]
        _, result = tk.laid(hall_rooms, edges, tk.ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        ps, g = result['pieces'][arched['key']], result['geos'][arched['key']]
        doors = [q for q in ps if q.role == 'kit_door']
        self.assertEqual(len(doors), 1)
        self.assertAlmostEqual(doors[0].u, g.L / 2.0)
        course = [q for q in ps if q.role not in fr.OPENING_ROLES]
        self.assertTrue(fr.walled_both_sides(course, doors[0].u))
        self.assertFalse([q for q in course if abs(q.u - g.L / 2.0) < 1e-6])

    def test_a_kit_gate_never_stands_without_wall_on_both_sides(self):
        sk.use({'edges': [], 'kit_table': tk.KIT_TABLE})
        self.addCleanup(sk.use, {'edges': []})
        house = dict(tk.stone('building', 'dwarven_hall'), roofed=True)
        gate = {'piece': 'gate', 'file': 'house_parts/dwarven/gate', 'drawn': 'house_parts/dwarven/gate', 'family': 'worked', 'opening': dict(tk.OPENING)}
        rooms = {'a': tk.room(0, 0, 'INDOORS'), 'b': dict(tk.room(0.75, 1, 'INDOORS'), w=0.5, h=1.0)}
        key = 'a:north|b:south'
        edges = [{'a': 'a', 'b': 'b', 'dir_a': 'north', 'dir_b': 'south', 'kind': 'open', 'key': key,
                  'kit_a': house, 'kit_b': house, 'side_kit': 'dwarven_hall', 'doorway': gate,
                  'closure_a': {'kind': 'stone', 'opening': True}, 'closure_b': {'kind': 'stone', 'opening': True}}]
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        _, result = tk.laid(rooms, edges, ground)
        self.assertEqual([p for p in result['pieces'].get(key, ()) if p.role == 'kit_door'], [])
        self.assertEqual(result['pieces'].get(key, []), [])
        self.assertEqual(result['entrances'][key][3], '')
        self.assertEqual(result['entrances'][key][4]['frame'], 'none')

        full_rooms = {'a': tk.room(0, 0, 'INDOORS'), 'b': tk.room(0, 1, 'INDOORS')}
        _, full = tk.laid(full_rooms, edges, ground)
        self.assertEqual(len([p for p in full['pieces'][key] if p.role == 'kit_door']), 1)
        self.assertEqual(full['entrances'][key][4]['frame'], 'kit_doorway')
        one_side = sk.modules(tk.sp, full['geos'][key], full['sides'][key], ground, ceded=[(3.0, 3.0)])
        self.assertTrue([p for p in one_side if p.role == sk.KIT])
        self.assertEqual([p for p in one_side if p.role == 'kit_door'], [])

        narrow_blind = tk.closed('a', 'north', 'b', 'south', kit_a=house, kit_b=house, side_kit='dwarven_hall', blind=gate)
        _, blind_res = tk.laid(rooms, [narrow_blind], ground)
        self.assertTrue([p for p in blind_res['pieces'][key] if p.role == sk.KIT])
        self.assertEqual([p for p in blind_res['pieces'][key] if p.role == 'kit_door'], [])

    def test_a_town_seen_from_outside_has_no_arch_before_it(self):
        towns = [{'key': '1:%s|2:x' % side, 'room': str(n), 'side': side, 'piece': front_rules.CITY} for n, side in enumerate('nesw')]
        rows = bf.lay_all(towns, {}, np.zeros((8, 8), np.float32), {'west': 0, 'north': 1}, np.zeros((8, 8), bool), [], [], np.zeros((8, 8), bool))
        self.assertEqual(len(rows), len(towns))
        for row in map(bf.written, rows):
            self.assertFalse(row['laid'])
            self.assertNotIn('gate', row)
            self.assertEqual([v for v in row.values() if ARCH_MODEL.search(str(v))], [])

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
            if (ARCH_MODEL.search(str(gem.get('piece', ''))) or ARCH_MODEL.search(str(gem.get('model', '')))) and not floor_span_arch(gem):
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

    def test_floor_span_arch_guard_keeps_lone_arches_refused(self):
        self.assertFalse(floor_span_arch({'id': 'g1', 'socket': 'ground', 'piece': 'stone_arch', 'floor_of': ['a', 'b'], 'over': ['c']}))
        self.assertFalse(floor_span_arch({'id': 'g2', 'socket': 'floor', 'piece': 'stone_arch'}))
        self.assertFalse(floor_span_arch({'id': 'g3', 'socket': 'floor', 'piece': 'stone_arch', 'floor_of': ['a'], 'over': ['b']}))
        self.assertFalse(floor_span_arch({'id': 'g4', 'socket': 'floor', 'piece': 'stone_arch', 'floor_of': ['a', 'b'], 'over': ['a', 'b']}))
        self.assertTrue(floor_span_arch({'id': 'g5', 'socket': 'floor', 'piece': 'stone_arch', 'floor_of': ['a', 'b'], 'over': ['b', 'c']}))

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


if __name__ == '__main__':
    unittest.main()
