#!/usr/bin/env python3
"""The readings' particles and ground cover as a generated overlay layer, first step: data only, nothing drawn
(TODO Y.12; docs/readings-proposals/ambience.md).

From the quoted (`stated`, `implied`) rows of the stored readings (data/world/readings):

  ["ambience", "particles", kind, basis, quote]   drips, spray, falling leaves, embers, pollen, snow, ash ... -> `particles`
  ["ground", "cover", kind or {kind, amount}, ...] fallen leaves, mud, puddles, snow, ash, ice, frost, blood ...  -> `ground_cover`

per room, each with its origin and evidence (the basis and the quote), so a drawing step can read what the room's
words say lies on its ground and moves in its air. Per room for now (a room's cover is its own words); joining them
into places, as the mist and light layers do, comes with the drawing. Smoke and steam (the mist layer leaves them
here, Y.11) are not in these rows: they wait for a source model. The layer loads in MapOverlay.DEFAULTS under
readings.json and every hand layer.

Each entry's `family` is the drawn family its kind names (ARCH.26: the tool maps the readers' free words to a closed
vocabulary, the client reads it): data/vocab/ground_families.json's words, sorted as family_in() says; an entry whose
kind names none (a wall, a mark, the weather) has no `family` and is not drawn; nor has a `ground_cover` that is the ice itself (ice_itself()) where the cave shell draws the room's floor as ice (bake/cave_shell/shell_members.ice_floors() over the edge table of data/world, an input); nor has a `drips` entry in a room drawn under the open sky or whose words have no water dripping from overhead (overhead()), which says why at the end of its `evidence` (a kind that names a family and an entry with none: withheld; a kind that names none: unknown). Nothing is drawn overhead to drip from; the drawn sky is the bake's rule, Sky.look_sky (bake/room_rules/room_facts/sky.py, the Python reading of SkyRule.look_sky), asked with the map's own layers and no layout, which gives the found run's sky in every drips room, so a change of the skies asks for this tool again. src/runtime/world/place_cover.gd and
place_particles.gd read `family` and nothing else of the words.

  python3 tools/readings_ground.py [--map=$MUME_MAP] [--edges=data/world/edges.json.gz] [--out=data/overlays/readings_ground.json]
"""
import argparse
import collections
import json
import re
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import shell_members  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.sky import Sky  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import world_io  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_ground.json')
FAMILIES = os.path.join(rr.ROOT, 'data', 'vocab', 'ground_families.json')
EDGES = os.path.join(rr.ROOT, 'data', 'world', 'edges.json.gz')
QUOTED = ('stated', 'implied')
ON_THE_GROUND = ('moss', 'mud', 'puddle', 'snow', 'frost', 'ash')
WITHHELD_OPEN_SKY = ' -- not drawn: nothing is overhead under the open sky'
WITHHELD_WORDS = ' -- not drawn: the words name no water dripping from overhead'
WITHHELD_ICE_FLOOR = ' -- not drawn: it is the ice itself, and the cave shell draws the floor of this room as ice'
ROWS = {('ambience', 'particles'): 'particles', ('ground', 'cover'): 'ground_cover'}


def families(path=FAMILIES):
    """{field: (words by family, in the table's order; excluded words)} of data/vocab/ground_families.json."""
    table = json.load(open(path, encoding='utf-8'))
    return {field: (table[field]['words'], table[field]['not']) for field in ('ground_cover', 'particles')}


def words_of(kind):
    """The words of a kind: split at "_", ",", "'" and spaces, lower case."""
    return [w for w in kind.lower().replace(',', '_').replace(' ', '_').replace("'", '_').split('_') if w]


def family_in(kind, table, excluded):
    """The family of `table` the first of a kind's words names, by the longest word of a family it begins with (of two
    the same length, the earlier family); "" where a word of `excluded` stands in it or none names one."""
    words = words_of(kind)
    if any(w in excluded for w in words):
        return ''
    for word in words:
        best, longest = '', 0
        for family, keys in table.items():
            for key in keys:
                if word.startswith(key) and len(key) > longest:
                    best, longest = family, len(key)
        if best:
            return best
    return ''


def withheld(entry, table):
    """Whether a kind that names a family of `table` = (words, excluded) has no family in its entry: the family is withheld,
    where a kind that names none is a word the vocabulary does not know."""
    return not entry.get('family') and bool(family_in(entry['kind'], *table))


def ice_itself(kind, table, excluded):
    """Whether a cover's word is the ice itself: a frost family kind whose every word that names a family is ice. Frost,
    rime and snow lie on ice; ice does not."""
    named = [w for w in words_of(kind) if family_in(w, table, excluded)]
    return family_in(kind, table, excluded) == 'frost' and all(w.startswith('ice') for w in named)


def entry_of(value, basis, quote):
    kind = value.get('kind') if isinstance(value, dict) else value
    if not isinstance(kind, str) or not kind.strip():
        return None
    out = {'kind': kind.strip().lower().replace(' ', '_'), 'origin': 'reading',
           'evidence': 'reading (tools/readings_ground.py, Y.12): %s "%s"' % (basis, quote)}
    if isinstance(value, dict) and isinstance(value.get('amount'), str):
        out['amount'] = value['amount']
    return out


WET = r"\b(?:water|rain(?:water)?|moisture|droplets?|waterdrops?|drops?)\b"
TOP = r"\b(?:ceilings?|roofs?|overhead|above|stalactites?|vault(?:ing)?|dome)\b"
TOP_WORD = re.compile(TOP, re.I)
DRIP = re.compile(r"\bdrip(?!stone)\w*", re.I)
DOWN_A_WALL = re.compile(r"\bdrip\w*\b[^;]*\b(?:down|along|over|on)\b[^;]{0,40}\b(?:walls?|faces?)\b", re.I)
DRIPPING = re.compile(r"\b(?:water|rain(?:water)?|moisture)\b.*\b(?:drip(?!stone)|trickl|seep|leak)"
                      r"|\b(?:drip(?!stone)|trickl)\w*\b.*\b(?:water|roof|ceiling)\b", re.I)
FALLING = re.compile('|'.join((
    r"\bwater\b[^;]*\bdrop(?:s|ping)?\b[^;]*\b(?:from|on|onto|down)\b",
    r"\b(?:drops?|droplets?|waterdrops?)\b[^;]*\b(?:fall|drop|com(?:e|ing)|hit|land|splash)\w*",
    r"\bfall\w*\b[^;]*\b(?:drops?|droplets?)\b",
    WET + r"[^;]*\b(?:trickl|seep|leak|fall|com(?:e|ing)|pour|stream|weep|drizzl|break|ooz)\w*\b[^;]*?"
    r"\b(?:from|through|down)\b[^;]{0,45}?" + TOP,
    r"\b(?:trickl|drizzl)\w*\b[^;]*" + WET + r"[^;]*\b(?:from|through)\b[^;]{0,45}?" + TOP,
    TOP + r"[^;]*\b(?:let in|leaking|allow)\b[^;]*" + WET,
    r"\b(?:ceilings?|roofs?|stalactites?)\b[^;]*\bwater\b[^;]*\bseeps? (?:in|through)\b",
    r"\b(?:from|through)\b[^;]{0,45}?" + TOP + r"[^;]*" + WET + r"[^;]*\b(?:trickl|seep|leak|fall|com(?:e|ing)|pour|stream|ooz)\w*\b[^;]*\bdown\b",
    r"\b(?:water|moisture)\b[^;]*\bfall(?:s|ing)?\b[^;]*\b(?:to|on|onto) the floor\b|\bmoisture falls all around\b",
)), re.I)


def sentences(text):
    return [s for s in re.split(r'(?<=[.!?])\s+', ' '.join((text or '').split())) if s]


def overhead(text):
    """Whether a sentence has water dripping or falling from overhead: it says "drip", or drops fall, or water comes from
    or through a roof, a ceiling or a stalactite. Water that trickles along a floor or down a wall does not."""
    drips = DRIP.search(text) and (TOP_WORD.search(text) or not DOWN_A_WALL.search(text))
    return bool(drips or FALLING.search(text))


def dripping(desc):
    """The sentence of a room's description that has water dripping from overhead, '' for none."""
    return next((s.rstrip('.!? ') for s in sentences(desc) if DRIPPING.search(s) and overhead(s)), '')


def stated_ground(r, table):
    """A room's ground cover where no cover row names one: its stated `ground` verdict when that lies on the ground
    (ON_THE_GROUND; grass, stones and earth are the ground itself, the land's), else the still water a `water` `kind` row names in the room (a puddle, a pool); None for neither."""
    verdict = (r.get('verdicts') or {}).get('ground')
    found = []
    if isinstance(verdict, list) and len(verdict) >= 2 and verdict[1] == 'stated':
        found.append((verdict[0], 'ground verdict ' + verdict[1], str(verdict[2]) if len(verdict) > 2 else ''))
    for row in r.get('features') or []:
        if isinstance(row, list) and len(row) >= 4 and row[0] == 'water' and row[1] == 'kind' and row[3] in QUOTED:
            found.append((row[2], 'water ' + row[3], str(row[4]) if len(row) > 4 else ''))
    for value, basis, quote in found:
        entry = entry_of(value, basis, quote)
        if entry is None:
            continue
        family = family_in(entry['kind'], *table)
        if family in ON_THE_GROUND:
            entry['family'] = family
            return entry
    return None


def drawn_sky_of(catalogue, overlay):
    return Sky(catalogue, overlay, Layout({})).look_sky


def drawn_skies(map_path):
    catalogue = Catalogue.read(map_path)
    look = drawn_sky_of(catalogue, Overlay.load(catalogue, rr.ROOT))
    return lambda i: look(str(i))


def plan(mm, index, readings, drawn, table=None, ice=frozenset()):
    table = table or families()
    count = collections.Counter()
    rooms = {}
    for key, r in readings.items():
        i = index.get(key)
        if i is None:
            continue
        for row in r.get('features') or []:
            if not (isinstance(row, list) and len(row) >= 4):
                continue
            field = ROWS.get((row[0], row[1]))
            if field is None:
                continue
            if row[3] not in QUOTED:
                count['%s: not quoted' % field] += 1
                continue
            if r.get('text_hash') != rr.text_hash(mm, i):
                count['reading not current'] += 1
                continue
            entry = entry_of(row[2], row[3], str(row[4]) if len(row) > 4 else '')
            if entry is None:
                count['%s: no kind' % field] += 1
                continue
            room = rooms.setdefault(key, {})
            if field in room:
                count['%s: a second row in the room (the first kept)' % field] += 1
                continue
            family = family_in(entry['kind'], *table[field])
            if family:
                entry['family'] = family
            else:
                count['%s: no family (not drawn)' % field] += 1
            room[field] = entry
            count['%s written' % field] += 1
        room = rooms.get(key, {})
        covered = drawn(i) != 'open'
        if 'particles' not in room and r.get('text_hash') == rr.text_hash(mm, i):
            quote = dripping(mm[i].get('desc') or '')
            if quote:
                rooms.setdefault(key, {})['particles'] = {'kind': 'drips', 'family': 'drips', 'origin': 'reading',
                                                          'evidence': 'reading (tools/readings_ground.py, Y.12): the words "%s"' % quote}
                count['particles written from the words: water dripping'] += 1
                room = rooms[key]
        drips = room.get('particles')
        if drips and drips.get('family') == 'drips':
            told = sentences(mm[i].get('desc'))
            quote = ' '.join(drips['evidence'].partition('"')[2].rstrip('"').split())
            said = [mm[i].get('name') or ''] + told + ([] if quote.lower() in ' '.join(told).lower() else [quote])
            why = WITHHELD_OPEN_SKY if not covered else '' if any(overhead(s) for s in said) else WITHHELD_WORDS
            if why:
                del drips['family']
                drips['evidence'] += why
                count['particles: drips' + why] += 1
        if 'ground_cover' not in room and r.get('text_hash') == rr.text_hash(mm, i):
            entry = stated_ground(r, table['ground_cover'])
            if entry is not None:
                rooms.setdefault(key, {})['ground_cover'] = entry
                count['ground_cover written from the ground verdict or still water'] += 1
        cover = rooms.get(key, {}).get('ground_cover')
        if cover and str(i) in ice and cover.get('family') and ice_itself(cover['kind'], *table['ground_cover']):
            del cover['family']
            cover['evidence'] += WITHHELD_ICE_FLOOR
            count['ground_cover: ice' + WITHHELD_ICE_FLOOR] += 1
    report = collections.OrderedDict()
    report['counts'] = dict(sorted(count.items()))
    report['rooms written'] = len(rooms)
    return rooms, report


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_ground.py (TODO Y.12, first step: data only) from the room readings\' quoted '
            'particle and ground-cover rows: per room `particles` and `ground_cover` {kind, amount, family, origin, '
            'evidence}, `family` the drawn family data/vocab/ground_families.json sorts the kind into (ARCH.26; none where '
            'the kind is not drawn, nor an ice cover on a floor the cave shell draws as ice, nor a drips kind whose words have no water dripping from overhead or in a room drawn under the open sky: the look_sky of the room, Sky.look_sky over the overlay layers, is an input, as is the edge table of the baked world). A SHIPPED layer (MapOverlay.DEFAULTS) under readings.json and every hand layer. '
            'Never edit by hand: run the tool again.',
            'Rooms written: %d.' % report['rooms written'],
        ],
        rooms=rooms,
    )


def build(map_path, readings, edges=EDGES):
    mm = rr.load(map_path)
    _, index = rr.by_key(mm)
    ice = shell_members.ice_floors(world_io.edge_table(edges), map_path)
    return plan(mm, index, rr.stored_readings([readings]), drawn_skies(map_path), ice=ice)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--edges', default=EDGES)
    ap.add_argument('--out', default=LAYER)
    a = ap.parse_args()
    rooms, report = build(a.map, a.readings, a.edges)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
