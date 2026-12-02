#!/usr/bin/env python3
"""The envelopes of the vast places as a shipped overlay layer (TODO FEAT.29, phase 2: "bigger than the room").

Writes data/overlays/places_envelopes.json from the reread of the indoor vast places
(data/world/special_places_briefs.jsonl, tools/special_places.py --bundles) and the hand entries below (HAND): for
every room of a chosen place its `envelope` (OverlaySchema "envelope": the place it is one with, the preset, how far
past the room's rectangle the place reaches, its edge, the dressing in it, a glow, its origin and a quote), the
`ceiling_unseen` flag where the brief says the ceiling is out of sight, and a `note`, its provenance: the brief, the
hand entry and the room's own words. The walkable rooms are untouched: PlaceEnvelope (src/runtime/world/place_envelope.gd)
draws the floor, the dark and the dressing past them, MapRoomView.open_wide() opens the sides between drawn rooms of
one place, and the instance surround's rock stands at the reach (InstanceSurround, a hole's "reach").

Presets (the design decision of 2026-10-14 in docs/tasks/backlog/features/FEAT.29.md): a cavern reaches about two and
a half rooms, its edge dark, its outline wandering; a hall about two, a straight outline, rows of pillars; a chasm drops
away. A brief whose preset is "custom" is left for a hand. Only the places in CHOSEN are written unless --places=all:
the prototype is Mithnaur's Vast Cavern alone.

Each room's outer sides (no room of the place across) get a `sides` entry (OverlaySchema ENVELOPE_SIDE_EDGES: wall,
rim, drop, open), general for every vast place: the rule names a near wall where the room's words name one on that side
("the western wall": origin reading, the words its quote), else the preset's own (a cavern's and a hall's open, a
chasm's drop) on a side with no way out; a hand's side entry (origin hand, its quote from the place's words) overrides,
and may give a wall `recesses` (blocked passage mouths) or a `door` ("boulder", with the room's `door_leaves`). Where the
place's words name mist, fog or veils, `mist` puts veils along its rims.

Every quote is checked against the room texts of the map (whitespace folded): a hand's against its room's words, the
brief's against the words of any room of its place; a quote not found is refused, and so is a room with no server id
(its fp: key needs the Godot probe, tools/place_by_hand_probe.gd --keys).

  python3 tools/place_envelopes.py [--map=$(tools/store_paths.py map)] [--places=chosen|all|KEY,KEY] [--out=<layer>]
                                   [--dry-run]
"""
import argparse
import collections
import html
import json
import math
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake import overlay_layer  # noqa: E402
from bake import paths as store_paths  # noqa: E402  (the default map, S1)

ROOT = store_paths.ROOT
BRIEFS = os.path.join(ROOT, 'data', 'world', 'special_places_briefs.jsonl')
LAYER = os.path.join(ROOT, 'data', 'overlays', 'places_envelopes.json')
MAP = store_paths.map_path()
NOTE = 'envelope (tools/place_envelopes.py, FEAT.29)'
from bake.grid import CELL_UNITS as ROOM  # noqa: E402  (FIX.800: the one home; Grid.SIZE: a room's side in world units)

# OverlaySchema's vocabulary of the field `envelope` (ENVELOPE_*); kept the same there.
PRESETS = ('cavern', 'hall', 'chasm')
EDGES = ('dark', 'rock', 'drop')
DRESSING = ('stalagmite', 'boulder', 'rubble', 'pillar_row', 'water')
ORIGINS = ('reading', 'hand')
GLOW_AT = ('middle', 'north', 'east', 'south', 'west', 'northeast', 'northwest', 'southeast', 'southwest', 'below')
SIDES = ('west', 'north', 'east', 'south')
SIDE_EDGES = ('wall', 'rim', 'drop', 'open')
DOORS = ('boulder',)
RECESSES_MOST = 6
OFFSETS = {'west': (-1, 0), 'north': (0, 1), 'east': (1, 0), 'south': (0, -1)}
REACH = (4.0, 96.0)
PITCH = (4.0, 32.0)
STRENGTH = (0.0, 2.0)

# The side edge a preset gives an outer side its words say nothing of (the rule; a hand overrides).
SIDE_DEFAULT = {'cavern': 'open', 'hall': 'open', 'chasm': 'drop'}
# A near wall named in a room's words: "the western wall", "the north wall" (its side), as the quote.
WALL_RE = re.compile(r'[^.;]*\b(west|western|north|northern|east|eastern|south|southern)\s+wall\b[^.;,]*', re.I)
# Words of mist that put veils along a place's rims.
MIST_RE = re.compile(r'[^.;]*\b(mist|mists|fog|veils?)\b[^.;]*', re.I)

# What a preset gives every room of its place unless a hand says otherwise.
DEFAULTS = {
    'cavern': {'reach': 2.5 * ROOM, 'edge': 'dark', 'dressing': ['stalagmite', 'boulder']},
    'hall': {'reach': 2.0 * ROOM, 'edge': 'dark', 'dressing': ['pillar_row'], 'pitch': 8.0},
    'chasm': {'reach': 2.5 * ROOM, 'edge': 'drop', 'dressing': []},
}

# The places written by default: the prototype.
CHOSEN = ['mume:13206174', 'mume:6928159']

# Hand entries by the brief's key. A room's own entry (by its map id) says its dressing and glow; anything unsaid is
# the preset's. `evidence` is the room's own words for what it gets.
HAND = {
    'mume:13206174': {
        'who': 'FEAT.29 phase 2 prototype, 2026-10-14: Mithnaur\'s Vast Cavern (the brief; the adviser\'s design)',
        'why': 'no stalagmites or boulders are named in the rooms; the blocked passage mouths are recesses with rubble in '
               'the near walls of the two north rooms; past the lair\'s rim (south and east, where the space goes on) '
               'broken ground of rubble and stalagmites (the user, 2026-10-15); the only light is the red glow of the '
               'dragon\'s lair, the south-east room',
        'sides_who': 'the user, 2026-10-15, after a look in the game ("already nice"; near walls where the text gives '
                     'them, curved and broken; a ragged rim and broken ground where the space goes on; the boulder '
                     'closing the passage, "I also like the boulder as exit closing the passage")',
        'rooms': {
            8147: {'dressing': [], 'evidence': 'many passages open up along the walls. All are blocked now',
                   'sides': {'west': {'edge': 'wall', 'recesses': 2,
                                      'evidence': 'many passages open up along the walls. All are blocked now'},
                             'north': {'edge': 'wall', 'evidence': 'carved deep into the living rock'}}},
            8148: {'dressing': [], 'evidence': 'The western wall of this cavern slowly curves around to the east',
                   'sides': {'south': {'edge': 'wall',
                                       'evidence': 'The western wall of this cavern slowly curves around to the east'}}},
            8149: {'dressing': ['rubble', 'stalagmite'], 'glow': {'color': 'b8381c', 'strength': 1.0, 'at': 'middle'},
                   'evidence': 'This seems to be the source of the heat, and the fog, and the muck which fouls these caves',
                   'sides': {'south': {'edge': 'rim', 'evidence': 'The cavern extends beyond the limits of your sight'},
                             'east': {'edge': 'rim', 'evidence': 'The cavern extends beyond the limits of your sight'}}},
            8150: {'dressing': [], 'evidence': 'all are collapsed, rubble-filled',
                   'door_leaves': {'east': 'boulder'},
                   'sides': {'north': {'edge': 'wall', 'recesses': 3, 'evidence': 'all are collapsed, rubble-filled'},
                             'east': {'edge': 'wall', 'door': 'boulder',
                                      'evidence': 'A huge boulder to the east seems to be blocking some kind of entrance'}}},
        },
    },
    'mume:6928159': {
        'who': 'FEAT.285, 2026-12-01: Gabil Felak, the Blue Mountains cavern (hand brief)',
        'why': 'the user, 2026-11-30: "it has to be one and the same floor and one and the same ceiling. High one."; the '
               'floor is perfectly smooth, so no dressing; the towers (119449, 71, 72) stay outside the place',
        'sides_who': 'the room words: rough walls and named corners',
        'rooms': {
            60: {'dressing': [], 'evidence': 'the floor is perfectly smooth',
                 'sides': {'south': {'edge': 'wall', 'evidence': 'the walls are rough, filled with small niches'}}},
            61: {'dressing': [], 'evidence': 'the floor is perfectly smooth',
                 'sides': {'south': {'edge': 'wall', 'evidence': 'the walls are rough, filled with small niches'}}},
            62: {'dressing': [], 'evidence': 'the floor is perfectly smooth',
                 'sides': {'south': {'edge': 'wall', 'evidence': 'the walls are rough, filled with small niches'}}},
            63: {'dressing': [], 'evidence': 'You stand at the corner of an enormous cavern. It opens to the west and north',
                 'sides': {'south': {'edge': 'wall', 'evidence': 'there is a large opening in the south wall'},
                           'east': {'edge': 'wall', 'evidence': 'You stand at the corner of an enormous cavern'}}},
            64: {'dressing': [], 'evidence': 'the floor is perfectly smooth',
                 'sides': {'west': {'edge': 'wall', 'evidence': 'the walls are rough, filled with small niches and rocky knobs'}}},
            66: {'dressing': [], 'evidence': 'The ground slopes gently down to a wide clear pool'},
            67: {'dressing': [], 'evidence': 'You are at the eastern edge of huge cavern deep within the earth',
                 'sides': {'east': {'edge': 'wall', 'evidence': 'You are at the eastern edge of huge cavern'}}},
            68: {'dressing': [], 'evidence': 'at the northeastern corner of a gigantic opening',
                 'sides': {'north': {'edge': 'wall', 'evidence': 'at the northeastern corner of a gigantic opening'},
                           'east': {'edge': 'wall', 'evidence': 'at the northeastern corner of a gigantic opening'}}},
            73: {'dressing': [], 'evidence': 'You stand at the curved corner of an enormous cavern',
                 'sides': {'north': {'edge': 'wall', 'evidence': 'With your back to the cavern\'s wall'},
                           'west': {'edge': 'wall', 'evidence': 'You stand at the curved corner of an enormous cavern'}}},
        },
    },
}

COORD_RE = re.compile(r'<coord x="(-?\d+)" y="(-?\d+)" z="(-?\d+)"')
EXIT_RE = re.compile(r'<exit dir="(\w+)">(.*?)</exit>', re.S)
ROOM_RE = re.compile(r'<room id="(\d+)"([^>]*)>(.*?)</room>', re.S)
SERVER_RE = re.compile(r'server_id="(\d+)"')
DESC_RE = re.compile(r'<description>(.*?)</description>', re.S)


def fold(text):
    return ' '.join(html.unescape(text).split())


def load_map(path, wanted=None):
    """{map id: {"key": overlay key or "", "text": the room's words folded, "cell": (x, y, z), "exits": {direction:
    (to, door)}}} for the rooms wanted (all when None)."""
    rooms = {}
    with open(path, encoding='utf-8') as handle:
        data = handle.read()
    for match in ROOM_RE.finditer(data):
        id = int(match.group(1))
        if wanted is not None and id not in wanted:
            continue
        server = SERVER_RE.search(match.group(2))
        desc = DESC_RE.search(match.group(3))
        coord = COORD_RE.search(match.group(3))
        exits = {}
        for way in EXIT_RE.finditer(match.group(3)):
            to = re.search(r'<to>(\d+)</to>', way.group(2))
            exits[way.group(1)] = (int(to.group(1)) if to else None, 'DOOR' in way.group(2))
        rooms[id] = {'key': 'mume:%s' % server.group(1) if server else '', 'text': fold(desc.group(1)) if desc else '',
                     'cell': tuple(int(v) for v in coord.groups()) if coord else None, 'exits': exits}
    return rooms


def treated_elsewhere(key, id, brief):
    """The ticket that treats a room of a brief's place by hand (tools/special_places.py's ELSEWHERE), or None."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import special_places
    return special_places.elsewhere(key, id, brief.get('name', ''), brief.get('area', ''))


def load_briefs(path=BRIEFS):
    with open(path, encoding='utf-8') as handle:
        return [json.loads(line) for line in handle if line.strip()]


def valid_envelope(value):
    """The Python mirror of OverlaySchema.valid_value("envelope", ...): '' when valid, else what is wrong."""
    if not isinstance(value, dict):
        return 'not an object'
    allowed = {'place', 'preset', 'reach', 'edge', 'dressing', 'glow', 'pitch', 'mist', 'sides', 'origin', 'evidence'}
    for part in value:
        if part not in allowed:
            return 'unknown part %s' % part
    if not isinstance(value.get('place'), str) or not value['place']:
        return 'no place'
    if value.get('preset') not in PRESETS:
        return 'preset %r' % value.get('preset')
    reach = value.get('reach')
    if isinstance(reach, bool) or not isinstance(reach, (int, float)) or not REACH[0] <= reach <= REACH[1]:
        return 'reach %r' % reach
    if value.get('edge') not in EDGES:
        return 'edge %r' % value.get('edge')
    dressing = value.get('dressing', [])
    if not isinstance(dressing, list) or any(item not in DRESSING for item in dressing):
        return 'dressing %r' % dressing
    if 'glow' in value:
        glow = value['glow']
        if not isinstance(glow, dict) or set(glow) - {'color', 'strength', 'at'}:
            return 'glow %r' % glow
        if not isinstance(glow.get('color'), str) or not re.fullmatch(r'[0-9a-fA-F]{6}', glow['color']):
            return 'glow colour %r' % glow.get('color')
        strength = glow.get('strength', 1.0)
        if isinstance(strength, bool) or not isinstance(strength, (int, float)) or not STRENGTH[0] < strength <= STRENGTH[1]:
            return 'glow strength %r' % strength
        if glow.get('at', 'middle') not in GLOW_AT:
            return 'glow at %r' % glow.get('at')
    if 'pitch' in value:
        pitch = value['pitch']
        if isinstance(pitch, bool) or not isinstance(pitch, (int, float)) or not PITCH[0] <= pitch <= PITCH[1]:
            return 'pitch %r' % pitch
    if 'mist' in value and not isinstance(value['mist'], bool):
        return 'mist %r' % value['mist']
    if 'sides' in value:
        if not isinstance(value['sides'], dict):
            return 'sides %r' % value['sides']
        for side, entry in value['sides'].items():
            wrong = valid_side(side, entry)
            if wrong:
                return wrong
    if value.get('origin') not in ORIGINS:
        return 'origin %r' % value.get('origin')
    if not isinstance(value.get('evidence'), str) or not value['evidence']:
        return 'no evidence'
    return ''


def valid_side(side, entry):
    """The Python mirror of OverlaySchema.valid_envelope_side(): '' when valid."""
    if side not in SIDES or not isinstance(entry, dict) or entry.get('edge') not in SIDE_EDGES:
        return 'side %s %r' % (side, entry)
    for part, value in entry.items():
        if part == 'edge':
            continue
        if part == 'recesses':
            # a whole number, as OverlaySchema reads it (JSON's 2.0 is 2; FIX.800 step 6 found this copy refusing it)
            if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value) or value != int(value) or not 0 <= value <= RECESSES_MOST:
                return 'side %s recesses %r' % (side, value)
        elif part == 'door':
            if value not in DOORS:
                return 'side %s door %r' % (side, value)
        elif part == 'origin':
            if value not in ORIGINS:
                return 'side %s origin %r' % (side, value)
        elif part == 'evidence':
            if not isinstance(value, str) or not value:
                return 'side %s evidence' % side
        else:
            return 'side %s part %s' % (side, part)
    return ''


def sides_of(preset, id, room, group, rooms, own, place_words):
    """(sides, refused): per compass side of a room its envelope side: the outer sides (no room of the place across)
    from the rule -- a near wall where the room's words name one on that side ("the western wall"), else the preset's
    default -- with an exit's side kept only where a hand or the words give it a wall; a hand's entry overrides."""
    sides = {}
    refused = []
    cell = room.get('cell')
    if cell is None:
        return sides, refused
    at = {rooms[other]['cell'][:2]: other for other in group if other in rooms and rooms[other].get('cell')}
    named = {}
    for match in WALL_RE.finditer(room['text']):
        word = match.group(1).lower()
        side = next(s for s in SIDES if word.startswith(s))
        named.setdefault(side, match.group(0).strip())
    for side in SIDES:
        dx, dy = OFFSETS[side]
        if (cell[0] + dx, cell[1] + dy) in at:
            continue
        exit_there = side in room.get('exits', {})
        if side in named:
            sides[side] = {'edge': 'wall', 'origin': 'reading', 'evidence': named[side]}
        elif not exit_there:
            sides[side] = {'edge': SIDE_DEFAULT[preset], 'origin': 'reading',
                           'evidence': 'the preset\'s own: no wall named on this side'}
    for side, entry in own.get('sides', {}).items():
        quote = entry.get('evidence', '')
        if not quote or fold(quote) not in place_words:
            refused.append('room %s side %s: the quote %r is not in the words' % (id, side, quote))
            continue
        sides[side] = dict(entry, origin='hand')
    return sides, refused


def plan(briefs, rooms, places):
    """({key: entry}, counts, refused) for the places asked for: `places` is a list of brief keys."""
    out = {}
    counts = collections.Counter()
    refused = []
    by_key = {brief['key']: brief for brief in briefs}
    for place in places:
        brief = by_key.get(place)
        if brief is None:
            refused.append('%s: no brief' % place)
            continue
        preset = brief.get('preset')
        if preset not in PRESETS:
            counts['left out, preset %s' % preset] += 1
            continue
        # A place another ticket treats by hand keeps it (special_places.ELSEWHERE): FEAT.29 never treats it twice.
        tickets = sorted({t for t in (treated_elsewhere(rooms.get(id, {}).get('key', ''), id, brief) for id in brief['rooms'])
                          if t})
        if tickets:
            counts['left out, treated elsewhere: %s' % ', '.join(tickets)] += 1
            continue
        hand = HAND.get(place, {})
        defaults = dict(DEFAULTS[preset])
        if 'reach' in hand:
            defaults['reach'] = hand['reach']
        unseen = brief.get('ceiling', {}).get('seen') is False and preset in ('cavern', 'chasm', 'hall')
        written = []
        for id in brief['rooms']:
            room = rooms.get(id)
            if room is None or not room['key']:
                refused.append('%s: room %s %s' % (place, id, 'not on the map' if room is None else 'has no server id'))
                continue
            own = hand.get('rooms', {}).get(id, {})
            # A hand's quote is the room's own words; the brief's is the place's, found in any of its rooms.
            quote = own.get('evidence') or brief.get('ceiling', {}).get('quote') or ''
            words = room['text'] if own.get('evidence') else ' | '.join(
                rooms[other]['text'] for other in brief['rooms'] if other in rooms)
            if not quote or fold(quote) not in words:
                refused.append('%s: room %s: the quote %r is not in the words' % (place, id, quote))
                continue
            envelope = {
                'place': place,
                'preset': preset,
                'reach': float(defaults['reach']),
                'edge': own.get('edge', defaults['edge']),
                'dressing': list(own.get('dressing', defaults['dressing'])),
                'origin': 'hand' if own else 'reading',
                'evidence': quote,
            }
            if 'pitch' in defaults:
                envelope['pitch'] = float(own.get('pitch', defaults['pitch']))
            if 'glow' in own:
                envelope['glow'] = dict(own['glow'])
            place_words = ' | '.join(rooms[other]['text'] for other in brief['rooms'] if other in rooms)
            sides, side_refused = sides_of(preset, id, room, brief['rooms'], rooms, own, place_words)
            refused.extend('%s: %s' % (place, line) for line in side_refused)
            if sides:
                envelope['sides'] = sides
            mist = MIST_RE.search(place_words)
            if mist:
                envelope['mist'] = True
            wrong = valid_envelope(envelope)
            if wrong:
                refused.append('%s: room %s: %s' % (place, id, wrong))
                continue
            entry = {'envelope': envelope}
            if unseen:
                entry['ceiling_unseen'] = True
            if 'door_leaves' in own:
                entry['door_leaves'] = dict(own['door_leaves'])
            entry['note'] = '%s: %s (%s, %s), room %d of %d, map id %d; %s%s%s' % (
                NOTE, brief.get('name', '?'), brief.get('area', '?'), place, len(written) + 1, len(brief['rooms']), id,
                'brief %s %s, ceiling %s ("%s")' % (brief.get('scale', '?'), preset,
                                                    'out of sight' if unseen else 'seen or unsaid',
                                                    brief.get('ceiling', {}).get('quote', '')),
                '; hand: %s: %s' % (hand['who'], hand['why']) if own else '; from the brief alone',
                '; its words: "%s"' % quote) + (
                '; sides: %s' % ', '.join('%s %s (%s%s: "%s")' % (side, sides[side]['edge'], sides[side]['origin'],
                                                                ', ' + hand['sides_who'] if sides[side]['origin'] == 'hand' else '',
                                                                sides[side]['evidence'])
                                          for side in SIDES if side in sides) if sides else '') + (
                '; mist veils along its rims: "%s"' % mist.group(0).strip() if mist else '') + (
                '; its door east hung as a boulder (door_leaves): "%s"' % own['sides']['east']['evidence']
                if 'door_leaves' in own else '')
            out[room['key']] = entry
            written.append(id)
            counts['written: %s' % preset] += 1
    return out, counts, refused


def layer_of(rooms, counts):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/place_envelopes.py (TODO FEAT.29, phase 2) from data/world/special_places_briefs.jsonl '
            'and its hand entries: per room of a vast place its `envelope` (PlaceEnvelope draws it) and, where the '
            'brief says so, `ceiling_unseen`. A SHIPPED layer (MapOverlay.DEFAULTS) over readings_ceilings.json and '
            'under readings.json, so a hand wins. Never edit by hand: run the tool again. Each room\'s `note` is its '
            'provenance.',
            'Rooms written: %d. %s.' % (len(rooms), '; '.join('%s %d' % (k, counts[k]) for k in sorted(counts))),
        ],
        rooms=rooms,
    )


def chosen_places(briefs, which):
    if which == 'chosen':
        return list(CHOSEN)
    if which == 'all':
        return [brief['key'] for brief in briefs if brief.get('preset') in PRESETS]
    return [key for key in which.split(',') if key]


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--map', default=MAP)
    parser.add_argument('--places', default='chosen')
    parser.add_argument('--out', default=LAYER)
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args(argv)
    briefs = load_briefs()
    places = chosen_places(briefs, args.places)
    wanted = set()
    for brief in briefs:
        if brief['key'] in places:
            wanted.update(brief['rooms'])
    rooms, counts, refused = plan(briefs, load_map(args.map, wanted), places)
    for key in sorted(counts):
        print('%5d  %s' % (counts[key], key))
    for line in refused:
        print('refused: %s' % line)
    print('%5d  rooms written' % len(rooms))
    if not args.dry_run:
        overlay_layer.write_layer(args.out, layer_of(rooms, counts))
    return 1 if refused else 0


if __name__ == '__main__':
    sys.exit(main())
