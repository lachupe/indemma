#!/usr/bin/env python3
"""One record per room: what its words say, what the bake drew, what is missing (plan: fable-room-record-2026-11-12.md).

    python3 tools/room_record.py fallbacks [--lower]
    python3 tools/room_record.py build [--area=bree] [--out=data/world/room_records]
    python3 tools/room_record.py report [--area=X] [--date=YYYY-MM-DD]   # the review pages (tools/room_record_report.py)
    python3 tools/room_record.py notes      # the room card's Drawn / Missing lines -> data/world/room_notes.json.gz (tools/room_notes.py)

Joins the map, the readings (rr-6, sd-2, pr-1, special places), the overlay layers, the hand files and the bake outputs
(heights, edges, features, found, props) into data/world/room_records/<area>.jsonl.gz, one line a room keyed by the overlay key.
Deterministic (sorted keys, fixed gzip mtime); no model, no network; not shipped (gitignored). The checks are in
tools/room_record_checks.py. feat/224 files (sites, mouth_land, instances_hand, mouths_hand) are not read: not landed.
"""
import argparse
import collections
import datetime
import glob
import gzip
import io
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.inputs import hand_layers, room_materials
from bake.shared import found_layer
from bake.shared import paths as store_paths  # noqa: E402
from bake.props import released as props_released  # noqa: E402
from bake.shared.gzip_io import gzip_writer  # noqa: E402
ROOT = store_paths.ROOT
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import discover  # noqa: E402
import readings_ground as rg  # noqa: E402
import room_fallbacks
import room_record_checks as chk  # noqa: E402
from readings_materials import natural_cave  # noqa: E402

GROUPS = ('place', 'land', 'sides', 'ground', 'water', 'growth', 'objects', 'ambience', 'culture', 'entrances', 'story')
SCORE = {'disagree': 1.0, 'missing': 0.9, 'generic': 0.7, 'parked': 0.4, 'drawn': 0.1, 'n/a': 0.0}
STOP = set('this that with from have there their into over under which where while about above below around'.split())
LAYERS = ('ground', 'light', 'materials', 'water', 'mist', 'skies', 'place', 'ceilings', 'climbs', 'sides', 'places',
          'places_over', 'readings', 'layout_hand', 'places_envelopes')


def json_of(path, opener=open):
    with opener(path, 'rt', encoding='utf-8') as handle:
        return json.load(handle)


def read_lines(path):
    with gzip.open(path, 'rt', encoding='utf-8') as handle:
        return [json.loads(line) for line in handle if line.strip()]


def world_file(name):
    """data/world/<name> in this checkout, else the main checkout's (the baked outputs are pulled there, not into a worktree)."""
    fine = os.environ.get('MUME_WORLD_FINE')    # a preview bake's folder (BakeFolder), read as the client reads it
    if fine and os.path.exists(os.path.join(fine, name)):
        return os.path.join(fine, name)
    mine = os.path.join(ROOT, 'data', 'world', name)
    if os.path.exists(mine):
        return mine
    try:
        common = subprocess.run(['git', '-C', ROOT, 'rev-parse', '--path-format=absolute', '--git-common-dir'],
                                capture_output=True, text=True, check=True).stdout.strip()
        other = os.path.join(os.path.dirname(common), 'data', 'world', name)
        if os.path.exists(other):
            return other
    except (OSError, subprocess.CalledProcessError):
        pass
    sys.exit('room_record: %s is not under data/world here or in the main checkout (tools/store.sh pull)' % name)


def slug(area):
    return re.sub(r'[^a-z0-9]+', '-', (area or '').lower()).strip('-') or 'no-area'


def materials_layer():
    """{overlay key: {'materials': its row}} as the overlay lays the layers, every field of the row (bake/inputs/room_materials.py)."""
    return {key: {'materials': row} for key, row in room_materials.whole().items()}


class FallbackSources:
    """Read the map, words and baked edges without needing the full terrain or model store."""

    def __init__(self, map_path=None):
        from bake.inputs import pandora_survey
        from bake.shared import keys as room_keys, paths
        self.map_path = map_path or paths.map_path()
        self.mm = pandora_survey.load_mmapper(self.map_path)
        self.keys = room_keys.overlay_keys(self.mm)
        self.rr, self.sd = {}, {}
        for path in sorted(glob.glob(os.path.join(ROOT, 'data/world/readings/*.jsonl.gz'))):
            area = os.path.basename(path)[:-len('.jsonl.gz')]
            for row in read_lines(path):
                self.rr[row['key']] = (area, row)
        self.layers = {}
        for name in LAYERS:
            path = os.path.join(ROOT, 'data/overlays/%s%s.json' % ('' if name in ('readings', 'layout_hand', 'places_envelopes') else 'readings_', name))
            self.layers[name] = (json_of(path).get('rooms') or {}) if os.path.exists(path) else {}
        self.layers['materials'] = materials_layer()
        edges = json_of(world_file('edges.json.gz'), gzip.open)
        self.instances = json_of(os.path.join(ROOT, 'data/overlays/readings_instances.json'))['rows']
        self.doors = edges['doors']
        self.edges_by_room = collections.defaultdict(list)
        for edge in edges['edges']:
            for end in edge['key'].split('|'):
                rid, _, direction = end.partition(':')
                if rid:
                    self.edges_by_room[rid].append({'dir': direction, 'edge': edge})
        self.props, self.heights, self.features_by_id = {}, {}, {}


class Sources(FallbackSources):
    """Every file the record joins, loaded once."""

    def __init__(self, map_path=None):
        super().__init__(map_path)
        for path in sorted(glob.glob(os.path.join(ROOT, 'data/world/readings/sides/*.jsonl.gz'))):
            for row in read_lines(path):
                self.sd[row['key']] = row
        self.pr = {}
        for path in sorted(glob.glob(os.path.join(ROOT, 'data/world/readings/places/*.json'))):
            data = json_of(path)
            if isinstance(data, dict) and data.get('prompt') == 'pr-1':
                for room in data.get('rooms', []):
                    self.pr[room['key']] = dict(room, place=data['place'], place_kind=data.get('kind'))
        self.special = {}
        for name in ('special_places_read.jsonl', 'special_places_briefs.jsonl'):
            path = os.path.join(ROOT, 'data/world', name)
            with open(path, encoding='utf-8') as handle:
                for line in handle:
                    if line.strip():
                        row = json.loads(line)
                        self.special.setdefault(row['key'], []).append(row)
        self.props = props_released.rooms()
        heights = json_of(world_file('heights.json'))
        self.heights = heights['rooms']
        self.land_faces, self.beside_floors = land_faces(self.heights, os.path.dirname(world_file('world.json')),
                                                         {str(rid): row.get('z') for rid, row in self.mm.items()})
        # the river drawn under a bridge deck: heights.json `fixed` rows of kind bridge that name a river room
        self.bridge_water = {rid: row for rid, row in (heights.get('fixed') or {}).items() if row.get('kind') == 'bridge' and row.get('river')}
        bridges = os.path.join(ROOT, 'data/props/bridges.json')    # the hand reading of every bridge room, by overlay key
        self.bridges = json_of(bridges).get('rooms') or {} if os.path.exists(bridges) else {}
        self.features_by_id = {}
        for fkey, room in json_of(world_file('features.json.gz'), gzip.open)['rooms'].items():
            self.features_by_id[str(room['id'])] = room['features']
        found = found_layer.load()
        self.spaces = found['spaces']
        self.space_of, self.fronts = collections.defaultdict(list), collections.defaultdict(list)
        for sid, space in sorted(self.spaces.items()):
            for rk in space.get('rooms', []):
                self.space_of[rk].append((sid, space))
            front = space.get('front') or ''
            if front:
                self.fronts[front.split(' ')[0]].append((sid, space, front.split(' ')[-1]))
        self.landmarks = collections.defaultdict(list)
        for mark in hand_layers.landmarks():
            for rid in mark.get('rooms', []):
                self.landmarks[str(rid)].append(mark)
        mobs = json_of(os.path.join(ROOT, 'data/mobs/mobs.json'))['mobs']    # every mob's room line, for chk.is_mob() (FIX.498)
        self.mob_lines = sorted({chk.mob_text(line) for mob in mobs.values() for line in mob.get('room') or []} - {''})


def land_faces(rooms, folder, levels):
    """What the final land draws at every side of a room it holds (FIX.499: a C letter kept by the words alone stood on flat land while
    the card said the cliff was drawn): ({(room id, side letter): (points of 5 that step, the largest steep part)}, {room id: [floors
    of the rooms beside it on the land, same storey]}). The measurement is the bake's own (bake/closed_sides.face(), one owner)."""
    import numpy as np
    from bake.shared import land_samples
    from bake.side_plan import closed_sides
    from bake.shared.world_io import as_folder
    world = as_folder(folder)
    box = world.load('world.json')['box']
    blocks = closed_sides.blocks_of(rooms, box)
    sides = {(rid, side) for rid in blocks for side in closed_sides.sr.SIDE_ORDER}
    fine, cuts = np.asarray(land_samples.load_fine(world)), land_samples.load_cuts(world)
    faces = closed_sides.face(fine, cuts, box, blocks, sides)
    seats = world.load('mouth_seats.json').get('seats') or {} if world.exists('mouth_seats.json') else {}
    faces.update(closed_sides.face_seated(fine, cuts, box, blocks, closed_sides.seat_shifts(seats)))   # as the letters (apply())
    beside = closed_sides.Beside(blocks, box, levels)
    floors = {rid: [float(rooms[o]['floor']) for side in closed_sides.sr.SIDE_ORDER for o in beside.of(rid, side)
                    if rooms[o].get('floor') is not None] for rid in blocks}
    return faces, floors


def conf_of(basis):
    return chk.CONF.get(basis, 0.3)


def make_item(what, source, basis, quote, drawn, amount=None, also=None, raw=None):
    """`raw`: the reader's own strings the item names (a prop's `what`, a free feature value), for the kind join of the report."""
    item = {'what': what, 'source': source, 'conf': conf_of(basis), 'quote': quote or '', 'drawn': drawn}
    if raw:
        item['raw'] = raw
    if amount is not None:
        item['amount'] = amount
    if also:
        item['also'] = also
    size = chk.sizes(what, quote)    # gigantic, tiny ...: carried so the card can say it; the bake draws no size
    if size:
        item['size'] = size
    return item


def item_score(item):
    sig = {w for w in chk.words(item['what']) if len(w) > 3 and w not in STOP}
    return round(min(len(sig), 6) * item['conf'] * SCORE[item['drawn']['state']], 3)


class Record:
    """The items of one room, by group, merged by (thing, side)."""

    def __init__(self):
        self.groups = {g: [] for g in GROUPS}
        self.thing = {}

    def add(self, group, item, thing=None):
        if thing and thing in self.thing:
            self.thing[thing].setdefault('also', []).append(item['source'])
            return
        self.groups[group].append(item)
        if thing:
            self.thing[thing] = item


def side_of(text_):
    for name in chk.NAME_DIR:
        if re.search(r'\b%s' % name, text_ or ''):
            return name
    return ''


def feature_rows(ctx, rec, rr):
    for row in rr.get('features', []):
        category, field, value = row[0], row[1], row[2]
        basis = row[3] if len(row) > 3 else 'guess'
        quote = row[4] if len(row) > 4 else ''
        what = '%s.%s: %s' % (category, field, chk.text(value))
        src = 'rr-6:%s.%s' % (category, field)
        group, state = None, None
        if category == 'provenance':
            mat = ctx.overlay('materials')
            has, laid = mat and (mat.get('materials') or {}).get({'built_by': 'culture', 'state': 'state'}.get(field, '')), None
            if field == 'built_by':
                laid = chk.kit_laid(ctx, chk.text(value))
                if laid is not None:    # the wall kit the bake laid on the room's faces, not what the layer says: one decision
                    has = laid
            group, state = 'culture', (chk.d('drawn', 'edges.json.gz:kit' if laid else 'readings_materials.json:materials', has) if has else
                                       chk.d('parked', '', None) if field in ('age', 'used_by') else chk.d('missing', 'readings_materials.json', None))
        elif category == 'place':
            group, state = place_field(ctx, field, value)
            if field == 'enclosure':
                kind = chk.text(value)
                bound = (ctx.overlay('sides') or {}).get('boundaries') or {}
                wall = any(v in ('wall', 'hedge', 'fence', 'walled') for v in bound.values())
                state = chk.d('drawn', 'readings_sides.json:boundaries', bound) if wall else chk.d('missing', 'readings_sides.json:boundaries', None)
                if kind == 'fenced':
                    rec.add('sides', make_item(what, src, basis, quote, state, None), 'fence')
                    continue
                group = 'sides'
        elif category == 'built' and field == 'structures':
            prop = ctx.prop_for_row(category, field)
            group, state = 'objects', (chk.prop_state(ctx, prop, value) if prop else chk.d('missing', 'props.json.gz:baked_props', None))
            found = None
            if not prop:
                found = chk.bridge_drawn(ctx) if 'bridge' in chk.words(value) else None
                state = found or state
            # the building the room is the way into (a found space fronted by this room: 87's tower, its own model) draws the structure
            fronting = [sp for _sid, sp, _side in ctx.src.fronts.get(ctx.key, []) if {str(sp.get('kind')), str(sp.get('icon'))} & chk.words(value)]
            if not prop and not found and fronting:
                found = state = chk.d('drawn', 'found.json:front', '%s/%s' % (fronting[0].get('kind'), fronting[0].get('icon')))
            if not prop and not found and chk.words(value) <= {'gate', 'gates', 'wall', 'walls', 'city', 'in', 'the', 'of', 'town', 'gatehouse'} and chk.words(value) & {'gate', 'wall'}:
                state = chk.d('n/a', 'rule 11-05', 'a city draws its own walls and gates')
        elif category == 'built' and field == 'material':
            group, state = 'culture', chk.material_state(ctx, value, (ctx.overlay('materials') or {}).get('materials') or {})
        elif category == 'built':
            prop = ctx.prop_for_row(category, field)    # a decoration, floor or wall the props bake placed from this very row
            group, state = 'objects', (chk.prop_state(ctx, prop, value) if prop else chk.d('parked', '', None))
        elif category in chk.PARKED_CATEGORIES:
            group, state = chk.PARKED_CATEGORIES[category], chk.d('parked', '', None)
        elif category == 'vegetation' and field in ('trees', 'undergrowth'):
            prop = ctx.prop_for_row(category, field)
            if prop:
                state = chk.prop_state(ctx, prop, value)
                if field == 'trees' and state['state'] == 'drawn':   # species/age read, the kit tree has none
                    state = chk.d('generic', 'props.json.gz:baked_props', 'tree')
            else:
                state = chk.d('missing', 'props.json.gz:baked_props', None)
            group = 'growth'
        elif category == 'vegetation':
            group, state = 'growth', chk.d('parked', '', None)
        elif category == 'water':
            group = 'water'
            if field in ('named', 'kind', 'feature', 'crossing'):
                bank = any((e['edge'].get('closure_a') or {}).get('bank') or (e['edge'].get('closure_b') or {}).get('bank')
                           for e in ctx.edge_rows)
                layer = ctx.overlay('water')
                under = chk.water_under_bridge(ctx)
                if field == 'crossing' and 'bridge' in chk.words(value):     # the crossing is the bridge, not the water (FIX.495: 118738's ravine)
                    state = chk.bridge_drawn(ctx) or chk.d('missing', 'bridges.json', None)
                else:
                    state = under if under and not layer and not bank else chk.d('drawn', 'readings_water.json' if layer else 'edges.json.gz:closure.bank', layer or 'bank') if (layer or bank) else chk.d('missing', 'readings_water.json', None)
            else:
                state = chk.d('parked', '', None)
        elif category == 'ground':
            group = 'ground'
            if field == 'cover':
                cover = (ctx.overlay('ground') or {}).get('ground_cover')
                if cover and cover.get('family'):
                    state = chk.d('drawn', 'readings_ground.json:ground_cover', cover.get('family'))
                elif cover and rg.withheld(cover, rg.families()['ground_cover']):
                    state = chk.d('parked', 'readings_ground.json:ground_cover', 'withheld: the ice is the floor the cave shell draws')
                else:
                    state = chk.d('generic', 'readings_ground.json:ground_cover', None)
            elif field == 'floor_material':
                mat = (ctx.overlay('materials') or {}).get('materials') or {}
                state = chk.d('drawn', 'readings_materials.json:materials', mat.get('floor')) if mat.get('floor') else chk.d('missing', 'readings_materials.json', None)
            else:
                state = chk.d('parked', '', None)
        elif category == 'ambience':
            group = 'ambience'
            if field == 'fog':
                smoke = chk.words(value) & {'smoke', 'steam'}   # the mist layer leaves smoke and steam out (Y.11)
                mist = ctx.overlay('mist')
                state = chk.d('drawn', 'readings_mist.json', mist) if (mist and not smoke) else chk.d('missing', 'readings_mist.json', None)
            elif field == 'particles':
                part = (ctx.overlay('ground') or {}).get('particles')
                if part and part.get('family'):
                    state = chk.d('drawn', 'readings_ground.json:particles', part.get('family'))
                elif part and rg.withheld(part, rg.families()['particles']):
                    state = chk.d('parked', 'readings_ground.json:particles', 'withheld: under the open sky or no words of dripping from overhead')
                else:
                    state = chk.d('missing', 'readings_ground.json:particles', None)
            else:
                state = chk.d('parked', '', None)
        elif category == 'light':
            group = 'ambience'
            light = ctx.overlay('light')
            state = chk.d('drawn', 'readings_light.json', (light.get('lamp') or {}).get('kind') or light.get('tint')) if light else chk.d('missing', 'readings_light.json', None)
        elif category == 'relief':
            if field in ('cliff', 'cliff_height', 'cliff_material'):
                rec.add('sides', make_item(what, src, basis, quote, chk.d('n/a', 'sd-2 sides', 'merged into the side item')), None)
                continue
            group = 'land'
            letters = ctx.sides.replace('F', '')
            state = chk.d('drawn', 'heights.json:sides', ctx.sides) if (letters or ctx.side_facts) else chk.d('missing', 'heights.json:sides', ctx.sides or None)
            if field in ('slope', 'drop', 'rises_toward', 'falls_toward', 'hill_named', 'climb_needed'):
                pass
        elif category == 'blocked':
            side = field
            letter = ctx.letter(side)
            group, state = 'sides', chk.blocked_state(letter, value)
            rec.add(group, make_item(what, src, basis, quote, state), 'cliff:' + side if value == 'cliff' else None)
            continue
        else:
            group, state = chk.PARKED_CATEGORIES.get(category, 'story'), chk.d('parked', '', None)
        rec.add(group, make_item(what, src, basis, quote, state, raw=feature_strings(category, value)))


def feature_strings(category, value):
    """The free strings of a feature value the discovery tool reads (vegetation, built, life, senses, story)."""
    if category not in discover.CATEGORIES:
        return None
    return list(discover.value_strings(value)) or None


def place_field(ctx, field, value):
    if field == 'kind':
        if ctx.src.space_of.get(ctx.key):
            sid, space = ctx.src.space_of[ctx.key][0]
            lair = chk.text(value) in ('lair', 'den', 'camp', 'hideout') and space.get('kind') == 'cave'
            return 'place', chk.d('generic' if lair else 'drawn', 'found.json:spaces', space.get('kind'))
        return 'place', chk.d('n/a', 'found.json:spaces', 'no space: the terrain draws it')
    if field == 'enclosure':
        return 'sides', None
    return 'place', chk.d('parked', '', None)


def build_record(src, rid, key):
    mm = src.mm[rid]
    area, rr = src.rr.get(key, (None, None))
    area = area or slug(mm['area'])
    ctx = chk.Ctx(src, rid, key)
    ctx.life = chk.life_names(rr)
    rec = Record()
    if rr:
        # sd-2 first: cliffs, boulders and the like are one item however many files say them.
        sd = src.sd.get(key) or {}
        for row in sd.get('sides', []):
            group, state = chk.side_row(ctx, row)
            if state['state'] == 'n/a':
                rec.add(group, make_item('%s %s' % (row['kind'], row['side']), 'sd-2', row.get('basis'), row.get('quote'), state))
                continue
            thing = 'cliff:' + row['side'] if row['kind'] in chk.CLIFF else None
            rec.add(group, make_item('%s %s' % (row['kind'], row['side']), 'sd-2', row.get('basis'), row.get('quote'), state), thing)
            hi = chk.height_item(ctx, row)
            if hi:
                rec.add('sides', make_item('height %s %s' % (row.get('height'), row['side']), 'sd-2', row.get('basis'), row.get('quote'), hi))
        on = (sd.get('self') or {}).get('on')
        if on in ('cliff_foot', 'cliff_top'):
            ok = 'C' in ctx.sides
            state = chk.landform_state(ctx, on) or chk.d('drawn' if ok else 'missing', 'heights.json:sides', ctx.sides)
            rec.add('land', make_item('standing at %s' % on, 'sd-2', (sd['self'] or {}).get('basis'), (sd['self'] or {}).get('quote'), state))
        for feat in sd.get('features', []):
            kinds = {'boulders': ('boulder_field',), 'cleft': ('cleft',), 'scree': ('scree',)}.get(feat['kind'], (feat['kind'],))
            found = chk.feature_for(ctx, kinds)
            if found:
                detail = chk.words([feat.get('look'), feat.get('quote')]) & chk.DETAIL
                state = chk.d('generic' if detail and not detail <= chk.words(found.get('shape')) else 'drawn', 'features.json.gz:features', found['kind'])
            else:
                state = chk.d('missing', 'features.json.gz:features', None)
            rec.add('sides', make_item('%s %s' % (feat['kind'], feat.get('side') or ''), 'sd-2', feat.get('basis'), feat.get('quote'), state,
                                       feat.get('count')), chk.THING.get(feat['kind']) and '%s:%s' % (chk.THING[feat['kind']], feat.get('side')))
        # rr-6 props: objects
        for row in rr.get('props', []):
            group, state = chk.object_row(ctx, row)
            amount = row.get('amount', row.get('n'))
            side = side_of(row.get('where'))
            thing = '%s:%s' % (chk.THING[row['kind']], side) if row['kind'] in chk.THING and side else None
            rec.add(group, make_item('%s (%s)' % (row.get('what'), row.get('where')), 'rr-6:props', 'stated', row.get('e'), state, amount,
                                     raw=[row['what']] if isinstance(row.get('what'), str) else None), thing)
        feature_rows(ctx, rec, rr)
        verdicts = rr.get('verdicts') or {}
        rises = rr.get('rises') or []
        for name in ('landform', 'elevation'):
            v = verdicts.get(name)
            if v and len(v) > 1 and v[1] in ('stated', 'implied') and v[0] not in ('level', 'plain', 'built'):
                bad = [r[0] for r in rises if r[1] in ('+', '++') and r[0] in chk.NAME_DIR and ctx.letter(r[0]) in ('F', '')]
                state = chk.d('missing', 'heights.json:sides', '%s: sides %s' % (','.join(bad), ctx.sides)) if bad else \
                    chk.landform_state(ctx, v[0]) or chk.d('drawn', 'heights.json:sides', ctx.sides)
                rec.add('land', make_item('%s %s' % (name, v[0]), 'rr-6:verdicts.' + name, v[1], v[2] if len(v) > 2 else '', state))
        for exit_dir, exit_fields in sorted((rr.get('exits') or {}).items()):
            for field, val in sorted(exit_fields.items()):
                basis = val[1] if isinstance(val, list) and len(val) > 1 else 'guess'
                payload = val[0] if isinstance(val, list) else val
                quote = val[2] if isinstance(val, list) and len(val) > 2 else ''
                group, state = chk.exit_field(ctx, exit_dir, field, payload)
                rec.add(group, make_item('exit %s %s: %s' % (exit_dir, field, chk.text(payload)), 'rr-6:exits', basis, quote, state))
    # found spaces, mouths and the pr-1 / special readings
    for sid, space, side in src.fronts.get(key, []):
        rec.add('place', make_item('mouth %s: %s' % (side, space.get('name')), 'found.json', 'hand' if space.get('origin') == 'hand' else 'implied',
                                   space.get('evidence'), chk.d('drawn', 'found.json:spaces', '%s/%s' % (space.get('kind'), space.get('icon')))))
    pr = src.pr.get(key)
    if pr:
        masonry = ctx.overlay('places') or ctx.overlay('places_over')
        rec.add('place', make_item('%s: %s, %s' % (pr['place_kind'], pr.get('setting'), pr.get('made')), 'pr-1', pr.get('basis'), pr.get('quote'),
                                   chk.d('drawn', 'readings_places.json', masonry.get('masonry')) if masonry else chk.d('parked', '', None)))
    for row in src.special.get(key, []):
        env = ctx.overlay('places_envelopes')
        rec.add('place', make_item('special: %s' % (row.get('vision') or row.get('spirit') or '')[:80], 'special_places', 'implied', '',
                                   chk.d('drawn', 'places_envelopes.json', None) if env else chk.d('parked', '', None)))
    for hand in ('readings', 'layout_hand'):
        entry = ctx.overlay(hand)
        if entry:
            rec.add('place', make_item('hand: %s' % (entry.get('note') or entry.get('evidence') or hand)[:100], 'hand:%s.json' % hand, 'hand', '',
                                       chk.d('drawn', 'hand:%s.json' % hand, sorted(entry)[:4])))
    # A natural cave the map calls INDOORS is rock, never a building's dressed walls (FIX.482): the census counts one drawn built.
    cave = natural_cave(mm, rr)
    if cave:
        rec.add('place', make_item('natural cave: %s' % cave[1], 'FIX.482:natural_cave', cave[0], cave[1], chk.cave_state(ctx)))
    for mark in src.landmarks.get(str(rid), []):
        rec.add('place', make_item('landmark %s' % mark.get('name'), 'hand:landmarks', 'hand', '', chk.d('drawn', 'landmarks', mark.get('id'))))
    ceil = ctx.overlay('ceilings')
    out_groups = {g: v for g, v in rec.groups.items() if v}
    scored = [(item_score(i), g, i) for g, v in out_groups.items() for i in v]
    top = max(scored, key=lambda t: t[0], default=None)
    return {
        'key': key, 'id': rid, 'server_id': mm['server'] or None, 'name': mm['name'], 'area': area, 'terrain': mm['terrain'],
        'flags': sorted(mm.get('load') or []), 'text_hash': (rr or {}).get('text_hash'),
        'readings': 'none' if not rr else 'rr-6',
        'ceiling': ({k: ceil[k] for k in ('ceiling_rise', 'ceiling_hall') if k in ceil} if ceil else None),
        'groups': out_groups, 'fallbacks': room_fallbacks.placements(ctx, rr, cave),
        'notice': ({'what': top[2]['what'], 'source': top[2]['source'], 'group': top[1]} if top and top[0] > 0 else None),
        'score': round(sum(t[0] for t in scored), 3),
    }


def dump(path, lines):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    buf = io.BytesIO()
    with gzip_writer(buf, 'wt', compresslevel=6) as gz:
        for line in lines:
            gz.write(json.dumps(line, sort_keys=True, ensure_ascii=False, separators=(',', ':')) + '\n')
    payload = buf.getvalue()
    with open(path, 'wb') as handle:
        handle.write(payload)
    return len(payload)


def build(src, out, only=None):
    by_area = collections.defaultdict(list)
    for rid in sorted(src.mm):
        key = src.keys[rid]
        area = (src.rr.get(key) or (slug(src.mm[rid]['area']),))[0]
        if only and area != only:
            continue
        by_area[area].append((rid, key))
    total = 0
    for area, rooms in sorted(by_area.items()):
        rooms.sort(key=lambda t: t[1])
        total += dump(os.path.join(out, area + '.jsonl.gz'), (build_record(src, rid, key) for rid, key in rooms))
    if not only:   # the whole world: its disagree census beside the records
        with open(os.path.join(out, 'disagree_census.json'), 'w', encoding='utf-8') as handle:
            json.dump(census(out), handle, indent=1, sort_keys=True, ensure_ascii=False)
            handle.write('\n')
    return total, sum(len(v) for v in by_area.values())


def census(records):
    """{category: {"word→drawn": rooms' rows}} of every disagree row of the records in `records` (RC5: what is drawn contradicts what
    the words say)."""
    out = collections.defaultdict(collections.Counter)
    for path in sorted(glob.glob(os.path.join(records, '*.jsonl.gz'))):
        for line in read_lines(path):
            for items in line['groups'].values():
                for item in items:
                    drawn = item.get('drawn') or {}
                    if drawn.get('state') == 'disagree':   # (a census "category:key" counts under its own key, not the value)
                        category, _, key = str(drawn.get('census') or 'other').partition(':')
                        out[category][key or str(drawn.get('value'))] += 1
    return {category: dict(counts) for category, counts in out.items()}


def fallback_records(src):
    for rid in sorted(src.mm):
        key = src.keys[rid]
        ctx = chk.Ctx(src, rid, key)
        reading = src.rr.get(key, (None, None))[1]
        yield {'id': rid, 'fallbacks': room_fallbacks.placements(ctx, reading, natural_cave(src.mm[rid], reading))}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    f = sub.add_parser('fallbacks', help='count distinct substitute pieces from current baked edges and readings')
    f.add_argument('--lower', action='store_true')
    b = sub.add_parser('build')
    b.add_argument('--area')
    b.add_argument('--out', default=os.path.join(ROOT, 'data/world/room_records'))
    b.add_argument('--map')
    n = sub.add_parser('notes', help='the room card lines from the records')
    n.add_argument('--records', default=os.path.join(ROOT, 'data/world/room_records'))
    n.add_argument('--out', default=os.path.join(ROOT, 'data/world/room_notes.json.gz'))
    r = sub.add_parser('report', help='the per-area review pages and kinds.md (tools/room_record_report.py)')
    r.add_argument('--area')
    r.add_argument('--date', default=datetime.date.today().isoformat())
    r.add_argument('--records', default=os.path.join(ROOT, 'data/world/room_records'))
    r.add_argument('--out', help='default: <knowledge>/census/room-records-<date>')
    args = ap.parse_args(argv)
    if args.cmd == 'report':
        import room_record_report as report
        if not glob.glob(os.path.join(args.records, '*.jsonl.gz')):
            build(Sources(), args.records)
        out = args.out or os.path.join(discover.knowledge_dir(), 'census', 'room-records-%s' % args.date)
        counts = report.report(args.records, discover.DISCOVERY, os.path.join(ROOT, 'data/vocab/kind_decisions.json'), out, args.date, args.area)
        print('room_record: report for %d areas in %s' % (len(counts), out))
        return
    if args.cmd == 'notes':
        import room_notes
        count, size = room_notes.make(args.records, args.out)
        print('room_record: notes for %d rooms, %.2f MB gz in %s' % (count, size / 1e6, args.out))
        return
    if args.cmd == 'fallbacks':
        src = FallbackSources()
        if not src.instances or not src.edges_by_room or not src.rr:
            ap.error('missing instance, edge or reading data')
        print(json.dumps(room_fallbacks.report(fallback_records(src), src.mm, args.lower), indent=2))
        return
    total, rooms = build(Sources(args.map), args.out, args.area)
    print('room_record: %d rooms, %.1f MB gz in %s' % (rooms, total / 1e6, args.out))


if __name__ == '__main__':
    main()
