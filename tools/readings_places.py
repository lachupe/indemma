#!/usr/bin/env python3
"""The place readings' accepted lines as a generated overlay layer (docs/tasks/place-readings/APPLY-2026-10-08.md).

Writes data/overlays/readings_places.json from the stored place readings (data/world/readings/places/<place>.json)
and the accept list data/world/readings/places_accept.json: for every row of the list the room's `sky` as its place's
reading says it (tools/place_reading.py's SKY: under_rock underground, indoors roofed, the rest open), with what the
row adds (`with`: `building`, `masonry`), and a `note` that is its provenance: the place, the prompt's version, the
reading's setting and making, its basis and its quote. A row with `"line": "masonry"` writes no sky but the stone the
room's walls are (stone_of(): a natural room `natural`, a hewn one `hewn`, a built one `worked`; in a place of the
list's `dressed`, {"place", "batch", "why"}, a hewn room is its people's finished stonework, `worked` with `dressed`: true
(the rock under the stonework is hewn, so its ways keep the rock's width, bake/edges/kit_face.py), unless its own words say living rock), for a room the reading puts under rock: what a cave is drawn in, living rock, cut rock or laid stone.

The accept list is the decision, a row a room and a line: {"place", "key", "batch", "line"? (`sky`, the default, or
`masonry` or `look_sky`: the reading's sky for the look alone, LOOK_NOTE), "with"?, "over_skies"?, "over_materials"?,
"over_hand"? (a look_sky line only), "why"?}. Which rows may be written is
tools/place_readings_apply.py's tables and the coordinator's word; this tool only refuses what must never be written:
  - a room that is no room of the place's reading, or whose basis is not `stated` or `implied` (unless the row says
    `"any_basis": true`: the user's word on the uncertain lines, 2026-10-09, "Just apply it all");
  - a room a hand layer states a sky or an environment for (readings.json, spaces.json, pandora.json): the hand wins;
  - a room tools/readings_skies.py holds back (SKY_HELD);
  - a room the single-room readings' layer (readings_skies.json) gives another sky, unless the row says
    `"over_skies": true`: the place reading wins there (its reader had the neighbours, the ways and the single-room
    reading itself), but never silently;
  - a `masonry` line for a room the reading does not put under rock, for one a hand layer states a masonry for (but a
    hewn line stays under a hand's `worked`: the hand loads over it and says the walls were built), and
    for one whose single-room materials (readings_materials.json: its walls' family or its builders' culture,
    MaterialRule.masonry_of()) say the other stone, unless the row says `"over_materials": true`.

The layer loads in MapOverlay.DEFAULTS right after readings_skies.json and under readings.json, spaces.json and the
Pandora layers, so a hand wins. A stated sky is read by the rules that find the spaces (a masonry is not: it changes what
the walls are drawn in, and the wall's depth a way stands off); after regenerating, the found layer's writer runs
tools/found_refresh.sh (docs/current/map-knowledge.md, "The found layer"). Never edit the layer by hand.

    python3 tools/readings_places.py [--check] [--out=data/overlays/readings_places.json]

--check writes nothing and exits 1 where the shipped layer is not what the tool writes.
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import found_layer  # noqa: E402
import place_reading as pr  # noqa: E402
import readings_skies  # noqa: E402
import space_ids  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

ROOT = pr.ROOT
LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_places.json')
LAYER_OVER = os.path.join(ROOT, 'data', 'overlays', 'readings_places_over.json')
ACCEPT = os.path.join(pr.READINGS, 'places_accept.json')
HAND_LAYERS = ('readings.json', 'layout_hand.json')  # pandora.json: retired into layout_hand.json (FEAT.109)
# `gloom`: how much of the daylight is kept out under the open sky (MapLighting.gloom_of()): a ravine, a crevasse or a
# pit the sun does not reach (NO_SUNDEATH) is open above and dim, not under rock.
WITH = {'building': (True,), 'masonry': ('worked', 'natural'), 'gloom': (0.6,)}
STONE = {'natural': 'natural', 'hewn': 'hewn', 'built': 'worked'}
STONE_FAMILY = {'natural': 'natural', 'hewn': 'natural', 'worked': 'worked'}
BUILT_BY_HAND = 'masonry worked'
LINES = ('sky', 'masonry', 'look_sky')
# A `look_sky` line (the user, 2026-10-10, TODO B.6 P3b: "Look-only sky") writes the reading's sky as the room's
# `look_sky`: the light, the roof or ceiling and the dark of rock are drawn as the reading says, while the space rules,
# which read `sky`, `environment` and `building`, see nothing new, so no room leaves its frame or its reading's space.
# It takes no `with` `building` (a stated building is read by the space rules too).
LOOK_NOTE = ('; look only (`look_sky`, TODO B.6 P3b, the user, 2026-10-10: "Look-only sky"): its `sky` took rooms out of '
             'a hand or Pandora frame or its reading\'s space, so the reading sets the look alone; drop this row to undo')
FAMILY_OF_WALLS = {'dressed_stone': 'worked', 'rough_stone': 'worked', 'hewn_rock': 'worked', 'living_rock': 'natural',
                   'marble': 'worked', 'brick': 'worked'}
CULTURE_MASONRY = {'dwarven': 'worked', 'numenorean': 'worked', 'elven': 'worked', 'orcish': 'natural', 'trollish': 'natural'}


def stone_of(room, theirs, dressed):
    return 'worked' if room['made'] == 'hewn' and dressed and theirs != 'natural' else STONE[room['made']]


def hand_stated(overlays=os.path.join(ROOT, 'data', 'overlays')):
    """{key: 'layer field value'} for every room a hand layer states a sky or an environment for."""
    out = {}
    for name in HAND_LAYERS:
        for key, entry in store_paths.read_json(os.path.join(overlays, name)).get('rooms', {}).items():
            for field in ('sky', 'environment'):
                if field in entry:
                    out.setdefault(key, '%s %s %s' % (name, field, entry[field]))
    return out


def hand_masonry(overlays=os.path.join(ROOT, 'data', 'overlays')):
    """{key: 'layer masonry value'} for every room a hand layer states a masonry for."""
    out = {}
    for name in HAND_LAYERS:
        for key, entry in store_paths.read_json(os.path.join(overlays, name)).get('rooms', {}).items():
            if 'masonry' in entry:
                out.setdefault(key, '%s masonry %s' % (name, entry['masonry']))
    return out


def materials_masonry(materials):
    """The masonry a room's single-room `materials` gives it, or '' (MaterialRule.masonry_of(), in a cave)."""
    if not isinstance(materials, dict):
        return ''
    family = materials.get('family', FAMILY_OF_WALLS.get(materials.get('walls', ''), ''))
    return family if family in WITH['masonry'] else CULTURE_MASONRY.get(materials.get('culture', ''), '')


def note_of(row, place, reading, room, said=''):
    return 'place reading (tools/readings_places.py, batch %s): %s, %s %s: %s, %s; %s "%s"%s%s' % (
        row.get('batch', '?'), place, reading.get('prompt', ''), room['name'], room['setting'], room['made'], room['basis'],
        pr.fold(room.get('quote', '')), said, '; ' + row['why'] if row.get('why') else '')


def plan(accept, readings, hand, skies, held, stone=None, materials=None, dressed=frozenset()):
    """(the layer's rooms, the refusals). `readings` {place: its stored reading}, `hand` hand_stated(), `skies` the
    single-room layer's rooms, `held` SKY_HELD, `stone` hand_masonry(), `materials` the single-room materials layer's
    rooms, `dressed` the places whose hewn rooms are finished stonework."""
    rooms, refused, done = {}, [], set()
    stone, materials = stone or {}, materials or {}
    for row in accept:
        place, key = row.get('place', ''), row.get('key', '')
        where = '%s %s' % (place, key)
        reading = readings.get(place)
        room = next((r for r in (reading or {}).get('rooms', []) if r['key'] == key), None)
        if room is None:
            refused.append('%s: no such room of a stored reading' % where)
            continue
        line = row.get('line', 'sky')
        if line not in LINES:
            refused.append('%s: `line` is one of %s' % (where, ', '.join(LINES)))
            continue
        if (key, line) in done:
            refused.append('%s: accepted twice' % where)
            continue
        if line == 'masonry':
            theirs = materials_masonry(materials.get(key, {}).get('materials'))
            family = stone_of(room, theirs, place in dressed)
            if room['basis'] not in ('stated', 'implied') and not row.get('any_basis'):
                refused.append('%s: the basis is %s' % (where, room['basis']))
            elif room['setting'] != 'under_rock':
                refused.append('%s: a masonry line is for a room under rock, this one is %s' % (where, room['setting']))
            elif key in stone and not (family == 'hewn' and stone[key].endswith(BUILT_BY_HAND)):
                refused.append('%s: a hand states %s' % (where, stone[key]))
            elif 'masonry' in rooms.get(key, {}):
                refused.append('%s: its sky row states a masonry already' % where)
            elif theirs and theirs != STONE_FAMILY[family] and not row.get('over_materials'):
                refused.append('%s: readings_materials.json makes it %s; say "over_materials": true to write %s over it' % (where, theirs, family))
            elif row.get('with') or row.get('over_skies'):
                refused.append('%s: a masonry line takes no `with` and no `over_skies`' % where)
            else:
                entry = rooms.setdefault(key, {})
                entry['masonry'] = family
                if family != STONE[room['made']]:
                    entry['dressed'] = True
                said = note_of(row, place, reading, room, '; walls %s' % family)
                entry['note'] = '%s | %s' % (entry['note'], said) if entry.get('note') else said
                done.add((key, line))
            continue
        sky = pr.SKY[room['setting']]
        extra = row.get('with', {})
        if line == 'look_sky':
            theirs = skies.get(key, {})
            theirs = theirs.get('look_sky', theirs.get('sky', sky))
            if room['basis'] not in ('stated', 'implied') and not row.get('any_basis'):
                refused.append('%s: the basis is %s' % (where, room['basis']))
            elif key in hand and not row.get('over_hand'):
                refused.append('%s: a hand states %s; say "over_hand": true (with the user\'s word in `why`) to draw the reading' % (where, hand[key]))
            elif key in held and key not in readings_skies.LOOK_ONLY_KEYS:
                refused.append('%s: held (SKY_HELD)' % where)
            elif theirs != sky and not row.get('over_skies'):
                refused.append('%s: readings_skies.json states %s; say "over_skies": true to write %s over it' % (where, theirs, sky))
            elif 'building' in extra or any(field not in WITH or value not in WITH[field] for field, value in extra.items()):
                refused.append('%s: a look_sky line takes `with` %s, never `building`' % (where, ', '.join(sorted(f for f in WITH if f != 'building'))))
            elif 'sky' in rooms.get(key, {}) or (key, 'sky') in done:
                refused.append('%s: a sky row states its sky already' % where)
            elif 'masonry' in extra and 'masonry' in rooms.get(key, {}):
                refused.append('%s: its masonry row states a masonry already' % where)
            else:
                entry = rooms.setdefault(key, {})
                entry['look_sky'] = sky
                entry.update(extra)
                said = note_of(row, place, reading, room) + LOOK_NOTE
                entry['note'] = '%s | %s' % (said, entry['note']) if entry.get('note') else said
                done.add((key, line))
            continue
        if room['basis'] not in ('stated', 'implied') and not row.get('any_basis'):
            refused.append('%s: the basis is %s' % (where, room['basis']))
        elif key in hand:
            refused.append('%s: a hand states %s' % (where, hand[key]))
        elif key in held:
            refused.append('%s: held (SKY_HELD)' % where)
        elif skies.get(key, {}).get('sky', sky) != sky and not row.get('over_skies'):
            refused.append('%s: readings_skies.json states %s; say "over_skies": true to write %s over it' % (where, skies[key]['sky'], sky))
        elif any(field not in WITH or value not in WITH[field] for field, value in extra.items()):
            refused.append('%s: `with` takes %s' % (where, ', '.join(sorted(WITH))))
        elif 'masonry' in extra and 'masonry' in rooms.get(key, {}):
            refused.append('%s: its masonry row states a masonry already' % where)
        else:
            entry = rooms.setdefault(key, {})
            entry['sky'] = sky
            entry.update(extra)
            said = note_of(row, place, reading, room)
            entry['note'] = '%s | %s' % (said, entry['note']) if entry.get('note') else said
            done.add((key, line))
    return rooms, refused


def space_families(overlays=os.path.join(ROOT, 'data', 'overlays')):
    """{space id: its stored `family`} of the found layer's spaces and the hand layer's (FEAT.83), the hand's word over
    the rules'."""
    out = {}
    found = os.path.join(overlays, os.path.basename(found_layer.REL))
    for layer in (found_layer.load(found), store_paths.read_json(os.path.join(overlays, space_ids.HAND))):
        for id, entry in layer.get('spaces', {}).items():
            if entry.get('family'):
                out[id] = entry['family']
    return out


def dressed_places(rows, readings):
    refused = ['dressed %s: a row names a stored place once, with its `why`' % r.get('place') for i, r in enumerate(rows)
               if r.get('place') not in readings or not r.get('why') or r.get('place') in [x.get('place') for x in rows[:i]]]
    return frozenset(r.get('place') for r in rows), refused


def spaces_of(rows, readings, families):
    """(the layer's spaces, the refusals) from the accept list's `spaces` rows: {"place", "space", "batch", "layout":
    "over", "from": the lower room's key}. A perch (a space whose `family`, by `families`, is perch) a reading says is
    climbed straight up from its foot is laid out over it (OverlaySchema.LAYOUT_OVER; the user, 2026-10-09: "Over the
    foot"), with the way's basis and quote."""
    spaces, refused = {}, []
    for row in rows:
        place, space = row.get('place', ''), row.get('space', '')
        reading = readings.get(place) or {}
        way = next((w for w in reading.get('ways', []) if w['from'] == row.get('from') and w['exit'] in ('up', 'down')), None)
        where = '%s %s' % (place, space)
        if reading.get('space') != space:
            refused.append('%s: not the space of that reading' % where)
        elif row.get('layout') != 'over' or families.get(space) != 'perch':
            refused.append('%s: only a perch is laid `over` its foot' % where)
        elif way is None or way['run'] != 'over':
            refused.append('%s: the reading has no way straight over from %s' % (where, row.get('from')))
        elif way['basis'] not in ('stated', 'implied'):
            refused.append('%s: the basis is %s' % (where, way['basis']))
        elif space in spaces:
            refused.append('%s: accepted twice' % where)
        else:
            names = {r['key']: r['name'] for r in reading['rooms']}
            spaces[space] = {'layout': 'over', 'evidence': 'place reading (tools/readings_places.py, batch %s): %s, %s %s %s to %s: over; %s "%s"%s' % (
                row.get('batch', '?'), place, reading.get('prompt', ''), names.get(way['from'], ''), way['exit'], names.get(way['to'], ''),
                way['basis'], pr.fold(way.get('quote', '')), '; ' + row['why'] if row.get('why') else '')}
    return spaces, refused


def layer_of(rooms, spaces=None, over=False):
    if over:
        return overlay_layer.layer(comment=[
            'GENERATED by tools/readings_places.py: the accept list\'s rows that say `"over": true`, laid OVER the hand and Pandora '
            'layers (MapOverlay.DEFAULTS), for a room where a hand\'s entry and the place reading now say the same in other words. '
            'Never edit by hand.', 'Rooms written: %d.' % len(rooms)],
            rooms={k: rooms[k] for k in sorted(rooms)})
    spaces = spaces or {}
    return overlay_layer.layer(comment=[
        'GENERATED by tools/readings_places.py from the stored place readings (data/world/readings/places/) and the accept list '
        'data/world/readings/places_accept.json (docs/tasks/place-readings/APPLY-2026-10-08.md). A SHIPPED layer (MapOverlay.DEFAULTS) '
        'over readings_skies.json and under readings.json, spaces.json and every hand layer, so a hand wins. Never edit by hand: change '
        'the accept list and run the tool again. Each room\'s `note` is its provenance: the place, the reading\'s basis and quote.',
        'Rooms written: %d.' % len(rooms)] + (['Spaces written: %d.' % len(spaces)] if spaces else []),
        spaces={k: spaces[k] for k in sorted(spaces)}, rooms={k: rooms[k] for k in sorted(rooms)})


def text_of(layer):
    return json.dumps(layer, ensure_ascii=False, indent=1) + '\n'


def build(accept_path=ACCEPT):
    rooms, refused, spaces, over = build_all(accept_path)
    return rooms, refused


def build_all(accept_path=ACCEPT):
    """(the layer's rooms, the refusals, its spaces, the over layer's rooms)."""
    whole = store_paths.read_json(accept_path)
    accept = [row for row in whole['rooms'] if not row.get('over')]
    readings = dict(pr.stored_places())
    skies = store_paths.read_json(os.path.join(ROOT, 'data', 'overlays', 'readings_skies.json'))['rooms']
    materials = store_paths.read_json(os.path.join(ROOT, 'data', 'overlays', 'readings_materials.json'))['rooms']
    dressed, unknown = dressed_places(whole.get('dressed', []), readings)
    rooms, refused = plan(accept, readings, hand_stated(), skies, readings_skies.SKY_HELD, hand_masonry(), materials, dressed)
    # Over the hand layers: a masonry line only, and only where the row says why the hand's word and the reading agree.
    above = [row for row in whole['rooms'] if row.get('over')]
    bad = ['%s %s: an `over` row is a masonry line with its `why`' % (r.get('place'), r.get('key')) for r in above if r.get('line') != 'masonry' or not r.get('why')]
    over, refused_over = plan([r for r in above if r.get('line') == 'masonry' and r.get('why')], readings, {}, skies, {}, {}, materials)
    spaces, refused_spaces = spaces_of(whole.get('spaces', []), readings, space_families())
    return rooms, unknown + refused + bad + refused_over + refused_spaces, spaces, over


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--accept', default=ACCEPT)
    ap.add_argument('--check', action='store_true')
    a = ap.parse_args(argv)
    rooms, refused, spaces, over = build_all(a.accept)
    for line in refused:
        print('REFUSED ' + line)
    files = [(a.out, text_of(layer_of(rooms, spaces)), len(rooms), len(spaces)), (LAYER_OVER, text_of(layer_of(over, over=True)), len(over), 0)]
    if a.check:
        same = True
        for path, text, count, places in files:
            with open(path, encoding='utf-8') as handle:
                this = handle.read() == text
            same = same and this
            print('%s: %d rooms, %d spaces, %s' % (os.path.relpath(path, ROOT), count, places, 'as the tool writes it' if this else 'NOT what the tool writes'))
        return 0 if same and not refused else 1
    if refused:
        return 1
    for path, text, count, places in files:
        with open(path, 'w', encoding='utf-8') as handle:
            handle.write(text)
        print('%s: %d rooms, %d spaces written' % (os.path.relpath(path, ROOT), count, places))
    return 0


if __name__ == '__main__':
    sys.exit(main())
