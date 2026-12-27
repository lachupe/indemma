#!/usr/bin/env python3
"""The readings' light looks as a generated overlay layer, first step (TODO Y.5; docs/readings-proposals/ambience.md).

The user (2026-10-03): the light a room's words describe is "a hint, though a strong one", and it depends on the time
of day and the situation: indoors it stays the same, outdoors it follows the day. The Fable adviser's reading of the
lighting code (the same day) settled the first step: no change to the lighting, only data for the hooks it already
reads. MapLighting reads a room's `gloom` under the open sky alone (gloom_of(), DarkWood.under_trees()) and scales it by the
sun, so it is gone at night and eased over its 3.4 s response as the character walks; `saturation` is the room's own
colour nudge (Palette). So this step writes, for the rooms whose light is a *filter* of the daylight:

  dim       gloom 0.20, saturation 0.95      ("almost permanent shadow", "a faint diffused glow")
  gloomy    gloom 0.30, saturation 0.92      ("even at the height of noon")
  dappled   gloom 0.15                       ("rays of sunlight pass through cracks")

Only quoted rows (`stated`, `implied`) of `["light", "look", {quality, source, tint, from}, basis, quote]`; a look that
names a source of its own (torches, a fire, lamps, glowing fungus, lava, the mellyrn) is a *source*, not a filter,
and waits for the lamp step; `glowing` and `bright` wait too (light_tint and the lamp, Y.5's second step). The level
never goes below today's: gloom only darkens the open sky's light by at most 0.3 of the way MapLighting's full gloom
does (Mirkwood's region is 0.85), and SkyModel's ambient floor stays.

Places, not rooms: the rooms with a qualifying look are joined through their exits (and across a gap of one room)
within one MMapper area; the commonest quality wins a place. A place of one room is dropped outdoors as noise. The
rooms one exit away from a place, outdoors and not in another place, get half its gloom: a rim, so that walking in
eases rather than steps. Left out, and counted: a room whose region already sets gloom (Mirkwood, Dol Guldur), a room
the map or its reading puts under a roof or rock (gloom applies under the open sky only), a reading not current.

Second step (2026-10-04) and third (2026-10-05): the light a room's words say is *lit* there, and its colour.

  lamps     a quoted source becomes the room's `lamp` {kind, from, dark, evidence}, which MapRoomView.build_lamp()
            (RoomLamps) hangs as the room's one RoomLamp: torch, fire, campfire, lamp (warm), fungus (a faint cold
            glow), lava (a low red). Sources that are no light of the room's own (carried lights, the moon, gems,
            runes, ghosts, a glow from elsewhere) are left out. One lamp a room at most, so the lamp budget
            (MapLighting.LAMP_NEAR / LAMP_FAR, a floor lit by its own and its four side neighbours' lamps) holds.
  DARK      MMapper's DARK flag comes from the game and is taken as it is, never overridden from the words (the
            user's standing rule; room_reading.py's guard sets the reading's light verdict dark by it). A DARK room's
            source is written only when its words themselves name it (basis `stated` and the source's word in the
            room's name, description or contents), and written `dark` (the room is DARK). Since step 3 (the user,
            2026-10-04: "DARK flag means that there is no sunlight ... But if the description says lamp or lantern or
            fireplace - add them, with light source") the client draws it as any lamp: the room keeps no daylight
            (the flag stands, its sky is untouched) and its own named fire lights it. Not a fixed light of the room,
            and so not written: a fire someone lit there when it was mapped (MUME's small campfire, in the contents
            alone, PLAYER_CAMPFIRE) and the rooms of DARK_NOT_LIT, whose words put the light in the next room, in the
            player's hand, or out.
  tints     a quoted tint nudges the room's `palette` (its region's, regions.json) TINT_SHARE of the way toward a
            muted colour of it, its brightness never below the region's: golden, green, red (step 2) and, since step
            3 (the user: "add the silver, white, blue, grey and pale tints, muted"), silver, white, blue, grey and
            pale at COOL_SHARE; a bright or glowing look lifts the palette a little (not in a DARK room); the
            saturation stays within the region's, 0.12 to 0.22. Other tints (rainbow, ghostly...) are counted and
            left out.

Saturation is written as the absolute value Palette.for_room() reads: the region's saturation times the filter's
factor (0.95 dim, 0.92 gloomy), never below SATURATION_FLOOR. The first step wrote the factor itself (0.92, 0.95: nearly
five times the default 0.2, the asset packs' own loud colours), which this step corrects.

  daylight  a covered room's words say how much day reaches it (the reading's light verdict, `stated` or `implied`):
            `daylight` true for daylight, false for dim, dappled or dark. MapLighting reads it for a roofed room, which
            otherwise had the sky only through a way the character knows. A DARK room has none (the flag stands), and a
            fire's, lamp's or glow's verdict says nothing of the sun.

Each room's `note` is its provenance (the place's look, its basis and quote). The layer loads in MapOverlay.DEFAULTS
under readings.json and every hand layer, so a hand's gloom, saturation, palette or lamp wins.

  python3 tools/readings_light.py [--map=$MUME_MAP] [--out=data/overlays/readings_light.json]
      [--report=<file.json>] [--dry-run]
"""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_light.json')
REGIONS = os.path.join(rr.ROOT, 'data', 'overlays', 'regions.json')

# What a filter quality writes: (gloom, saturation or None).
FILTERS = {'dim': (0.20, 0.95), 'gloomy': (0.30, 0.92), 'dappled': (0.15, None)}
QUOTED = ('stated', 'implied')
DAYLIGHT = {'daylight': True, 'dim': False, 'dappled': False, 'dark': False}
# A room under a roof or rock (its sky, bake/inputs/sky.py, stamped on the map in main()): gloom does nothing there (MapLighting reads it under the open sky).
# The reading's skies under which the daylight still falls.
OPEN_SKIES = {'open', 'canopy', 'mixed', 'shaded'}
RIM = 0.5
# The palette and saturation of ordinary country (Palette.COUNTRY, Palette.SATURATION) and the range a room's may take.
COUNTRY = 'b0ac98'
SATURATION = 0.2
SATURATION_FLOOR = 0.12
SATURATION_CEILING = 0.22

# A source's words -> the lamp's kind, first match wins (lava before fire, fungus before moss's glow...). A source
# with a word of NOT_A_LAMP is no light of the room's own and gets none.
LAMP_KINDS = (
    ('lava', r'lava|magma|fire vents?'),
    ('fungus', r'fung|moss|phosphoresc|luminesc|lichen|algae'),
    ('campfire', r'campfire|camp fire|firepit|fire pit'),
    ('torch', r'torch|sconce|brackets?'),
    ('fire', r'fire|hearth|bonfire|brazier|forge|furnace|kiln|stove|embers|flames?'),
    ('lamp', r'lamps?|lanterns?|lanthorn|candles?|tapers?|chandelier|glass globes'),
)
NOT_A_LAMP = r'carried|ghost|spirit|afterglow|distant|painted|moon|sun|sky|star|unseen|unknown|beneath|under the|' \
             r'through|from (?:the |below|above)|reflect|wisp|magic|eldritch|crystal|gem|rub(?:y|ies)|diamond|rune'
# The words a DARK room's name, description or contents must hold for its lamp: the source named in the room's own text.
NAMED = {
    'lava': r'lava|magma|molten|vent|red (?:light|glow)|glow of red', 'fungus': r'fung|moss|phosphoresc|luminesc|lichen|algae|mushroom',
    'campfire': r'camp ?fire|fire ?pit|fire', 'torch': r'torch|sconce|bracket',
    'fire': r'fire|hearth|blaze|brazier|forge|furnace|kiln|stove|ember|flame',
    'lamp': r'lamp|lantern|lanthorn|candle|taper|chandelier|globe',
}
# A DARK room's source that is no fixed light of the room, though its words name it (Y.5 step 3, read one by one over
# the 261 DARK rooms' sources): the light is in the next room, carried, or out. Keyed as the readings are.
DARK_NOT_LIT = {
    # The light comes from another room.
    'mm:20787': ('Dim Mines 20787', 'elsewhere: "light from the torches arrives from the northern and southern parts"'),
    'mm:20793': ('Mines 20793', 'elsewhere: "the flickering torchlight reaches this section of the tunnel from afar"'),
    'mume:3281220': ('Game Room 119282', 'elsewhere: "torch-light spilling in from the east"'),
    'mume:1334904': ('Cavern 9237', 'elsewhere: "the light of torches comes from an opening in the west wall"'),
    'mume:16748377': ('A Little, Rocky Stairway 6914', 'elsewhere: "the light of a torch to the east shows a little, empty room"'),
    'mume:7548357': ('A Little, Rocky Stairway 6309', 'elsewhere: "the light of a torch to the south shows a small cavern"'),
    'mume:11608981': ('Sloping Passage 38185', 'elsewhere: "a torchlit chamber" at the southern end'),
    'mume:4733859': ('A Descending Passage 119804', 'elsewhere: "to the south, a flickering torch can be seen"'),
    'mume:8041985': ('In a Long, Dark Corridor 93648', 'elsewhere: "empty brackets ... further along the passageway a faint, '
                                                       'flickering torchlight can be seen"'),
    'mm:20789': ('Mines 20789', 'elsewhere: "the light that flickers from the bonfire in the north"'),
    'mm:20791': ('Mines 20791', 'elsewhere: "the light glows brightly to the south where tongues of a bonfire can be seen"'),
    'mume:12899769': ('Filthy Hall 37948', 'elsewhere: "west, where a small fire dissipates the gloom"'),
    'mume:3742334': ('Dark Road 37952', 'elsewhere: "faint light, coming from a small fire in the hall beyond"'),
    'mume:568552': ('Filthy Hall 37950', 'elsewhere: "flickering rays of light from a small fire to the south"'),
    'mume:665283': ('A Cavern 9390', 'elsewhere: "to the south, a bright fire casts light into this room"'),
    'mume:3131269': ('Dark Tunnel 37339', 'elsewhere: "the eerie red-orange glow of a large fire barely penetrates this passage"'),
    # Carried by the player.
    'mume:686528': ('Entrance Hall 7919', 'carried: "your torch paints strange pictures on the plain walls"'),
    'mume:2995711': ('Pine-Forest 7971', 'carried: "the tiny light of your little lantern"'),
    # Out, or no light.
    'mume:1231098': ('End of a Gallery 38101', 'out: "red embers glow dully, and their light does nothing to brighten the room"'),
    'mume:786863': ('Bedroom 78448', 'unlit: "a candle has been placed there to give light when needed"'),
    'mume:12349247': ('Alders 9876', 'no light: "almost glowing, pale-green mosses"'),
    'mume:3559414': ('Wailing Woods 9817', 'no light: "almost glowing, pale-green mosses"'),
}
# MUME's small campfire, which a player builds and which burns down: in a DARK room's contents alone (its name and
# description naming no fire) it was someone's fire when the room was mapped, no fixed light of the room.
PLAYER_CAMPFIRE = r'a small campfire burns here, its low flames giving off only a little light'
FIXED_FIRE = r'camp ?fire|fire ?pit|fireplace|hearth|bonfire|kiln|aglow|blaz|burn|flame|lit by|' \
             r'(?:small|large|big|huge|cooking|roaring|smoking) fire'
SIDES = ('north', 'east', 'south', 'west', 'northeast', 'northwest', 'southeast', 'southwest', 'above', 'below')
FROM_WORDS = {'up': 'above', 'down': 'below'}

# A tint's family -> the muted colour (sRGB hex) a room's palette is nudged toward. The cool ones (step 3) are kept
# near the stone-and-grey of the world (no flashy blue): a cool slate, a light silver-grey, an off-white, a grey and a
# pale wash, each nudged COOL_SHARE of the way, and never darker (nudged()).
TINTS = {'golden': 'c8a868', 'green': '93aa80', 'red': 'bd7c62',
         'silver': 'b9bdc0', 'white': 'd9d7cf', 'blue': '8f9db0', 'grey': 'a9a9a5', 'pale': 'd2cec0'}
TINT_WORDS = (('red', r'red|orange|crimson|scarlet'), ('golden', r'gold|yellow|amber|warm'), ('green', r'green'))
# Step 3's families, read only when none of step 2's names the room's tint (so its 233 tinted rooms stay as they are).
COOL_TINT_WORDS = (('silver', r'silver|metallic'), ('blue', r'blue|cobalt'), ('white', r'white|opalescent'),
                   ('grey', r'gr[ae]y|ashen'), ('pale', r'pale|sallow|wan\b'))
TINT_SHARE = 0.15
COOL_SHARE = 0.12
# How much a bright or a glowing look lifts the palette's brightness.
LIFTS = {'bright': 1.04, 'glowing': 1.03}


def filter_look(reading):
    """(quality, basis, quote) of the room's first quoted light look that is a filter of the daylight, or None."""
    for row in reading.get('features') or []:
        if not (isinstance(row, list) and len(row) >= 4 and row[0] == 'light' and row[1] == 'look'):
            continue
        value, basis = row[2], row[3]
        if basis not in QUOTED or not isinstance(value, dict):
            continue
        quality = str(value.get('quality', ''))
        if quality in FILTERS and not value.get('source'):
            return quality, basis, str(row[4]) if len(row) > 4 else ''
    return None


def lamp_kind(source):
    """The lamp a source's words call for, or '' when it is no light of the room's own."""
    words = str(source or '').lower().replace('_', ' ')
    if not words or re.search(NOT_A_LAMP, words):
        return ''
    for kind, pattern in LAMP_KINDS:
        if re.search(pattern, words):
            return kind
    return ''


def tint_family(tint, cool=False):
    """golden, green or red for a tint's words, else '' (with `cool`, step 3's: silver, blue, white, grey or pale)."""
    words = str(tint or '').lower()
    for family, pattern in COOL_TINT_WORDS if cool else TINT_WORDS:
        if re.search(pattern, words):
            return family
    return ''


def light_rows(reading):
    """(value, basis, quote) of every quoted light look of the reading."""
    out = []
    for row in reading.get('features') or []:
        if isinstance(row, list) and len(row) >= 4 and row[0] == 'light' and row[1] == 'look' \
                and isinstance(row[2], dict) and row[3] in QUOTED:
            out.append((row[2], row[3], str(row[4]) if len(row) > 4 else ''))
    return out


def words_of(room):
    """The room's own text, as the lamp's DARK guard reads it: its name, description and contents (where MUME's fixed
    fires and fireplaces stand: "A large stone fireplace with a roaring fire warms the room.")."""
    return ' '.join(str(room.get(part, '')) for part in ('name', 'desc', 'contents')).lower()


def player_campfire(room):
    """Whether the room's only fire is MUME's small campfire in its contents (PLAYER_CAMPFIRE): its name and
    description name no fire of their own."""
    own = ' '.join(str(room.get(part, '')) for part in ('name', 'desc')).lower()
    return bool(re.search(PLAYER_CAMPFIRE, str(room.get('contents', '')).lower())) and not re.search(FIXED_FIRE, own)


def lamp_of(room, reading, key=''):
    """(lamp entry, None) for the room's first quoted source that is a lamp, (None, why) when there is none, under
    the DARK guard: a DARK room's lamp only where its own words name the source as a fixed light of the room, and
    written `dark` (drawn since step 3; the room keeps no daylight)."""
    dark = room['flags'].get('light') == 'DARK'
    if dark and key in DARK_NOT_LIT:
        return None, 'DARK, no fixed light: ' + DARK_NOT_LIT[key][1].split(':')[0]
    why = None
    for value, basis, quote in light_rows(reading):
        kind = lamp_kind(value.get('source'))
        if not value.get('source'):
            continue
        if not kind:
            why = why or 'a source that is no lamp of the room\'s own'
            continue
        if dark and (basis != 'stated' or not re.search(NAMED[kind], words_of(room))):
            why = 'DARK, the source not named in its words'
            continue
        if dark and kind in ('campfire', 'fire') and player_campfire(room):
            why = 'DARK, no fixed light: a player\'s campfire'
            continue
        entry = {'kind': kind, 'evidence': '%s "%s" (%s)' % (basis, quote, value.get('source'))}
        side = FROM_WORDS.get(str(value.get('from', '')), str(value.get('from', '')))
        if side in SIDES:
            entry['from'] = side
        if dark:
            entry['dark'] = True
        return entry, None
    return None, why


def hex_rgb(text):
    text = text.lstrip('#')
    return [int(text[k:k + 2], 16) / 255.0 for k in (0, 2, 4)]


def luminance(rgb):
    return rgb[0] * 0.2126 + rgb[1] * 0.7152 + rgb[2] * 0.0722


def nudged(palette, tint=None, lift=1.0, share=TINT_SHARE):
    """The palette `palette` (hex) `share` of the way toward `tint` (hex) and its brightness times `lift`, never
    below its own brightness."""
    base = hex_rgb(palette)
    rgb = base
    if tint:
        rgb = [b + (t - b) * share for b, t in zip(base, hex_rgb(tint))]
    wanted = luminance(base) * max(lift, 1.0)
    have = luminance(rgb)
    if have < wanted and have > 0.0:
        rgb = [min(1.0, c * wanted / have) for c in rgb]
    return ''.join('%02x' % int(round(max(0.0, min(1.0, c)) * 255)) for c in rgb)


def under_open_sky(room, reading):
    if room_sky.covered(room_sky.of_room(room)):
        return False
    if room['terrain'] == 'CITY' and room['flags'].get('sundeath') != 'SUNDEATH':
        return False
    sky = (reading.get('verdicts') or {}).get('sky')
    return not (isinstance(sky, list) and sky and sky[0] not in OPEN_SKIES)


def neighbours(room):
    out = []
    for targets in (room.get('exs') or {}).values():
        for t in targets if isinstance(targets, list) else [targets]:
            try:
                out.append(int(t))
            except (TypeError, ValueError):
                pass
    return out


def daylight_of(room, reading):
    """(by day, why) of a roofed room whose words say how much daylight it has, or None. A room under rock or under
    the sky is not asked (MapLighting reads it for a roofed one only), a DARK room has no daylight whatever its words,
    and a fire's or a lamp's light says nothing of the sun."""
    if room_sky.of_room(room) != room_sky.ROOFED or room['flags'].get('light') == 'DARK':
        return None
    verdict = (reading.get('verdicts') or {}).get('light') or []
    if len(verdict) < 2 or verdict[1] not in QUOTED or verdict[0] not in DAYLIGHT:
        return None
    return DAYLIGHT[verdict[0]], '%s "%s"' % (verdict[1], verdict[2] if len(verdict) > 2 else verdict[0])


def plan(mm, index, readings, gloomy_regions, area_region, region_looks=None):
    """(rooms, report): the layer's rooms by overlay key and what was left out. `region_looks` is each region's
    (palette, saturation) as regions.json sets them."""
    region_looks = region_looks or {}
    key_of = {i: k for k, i in index.items()}

    def look_of(i):
        palette, saturation = region_looks.get(area_region.get(mm[i].get('area', ''), ''), (None, None))
        return palette or COUNTRY, float(saturation if saturation is not None else SATURATION)

    def stepped(i, factor):
        """The region's saturation lowered by `factor`, never below SATURATION_FLOOR (nor above the region's)."""
        own = look_of(i)[1]
        return round(min(own, max(SATURATION_FLOOR, own * factor)), 3)

    count = collections.Counter()
    looks = {}      # room id -> (quality, basis, quote)
    open_room = {}  # room id -> bool
    for key, r in readings.items():
        i = index.get(key)
        if i is None:
            continue
        room = mm[i]
        open_room[i] = under_open_sky(room, r)
        look = filter_look(r)
        if look is None:
            continue
        if r.get('text_hash') != rr.text_hash(mm, i):
            count['reading not current'] += 1
            continue
        if area_region.get(room.get('area', '')) in gloomy_regions:
            count['its region sets gloom already'] += 1
            continue
        if not open_room[i]:
            count['under a roof or rock (gloom does nothing there)'] += 1
            continue
        looks[i] = look
    # Places: rooms with a look joined through their exits, or across one room between them, within one area.
    place_of, places = {}, []
    for start in sorted(looks):
        if start in place_of:
            continue
        group, queue = [], [start]
        place_of[start] = len(places)
        while queue:
            at = queue.pop()
            group.append(at)
            reach = set(neighbours(mm[at]))
            for n in list(reach):
                reach.update(neighbours(mm[n]) if n in mm else [])
            for n in sorted(reach):
                if n in looks and n not in place_of and mm[n].get('area') == mm[start].get('area'):
                    place_of[n] = len(places)
                    queue.append(n)
        places.append(group)
    rooms = {}
    sizes = collections.Counter()
    for number, group in enumerate(places):
        if len(group) < 2:
            count['a place of one room (noise outdoors)'] += 1
            continue
        quality = collections.Counter(looks[i][0] for i in group).most_common(1)[0][0]
        gloom, saturation = FILTERS[quality]
        sample = next(looks[i] for i in group if looks[i][0] == quality)
        sizes[quality] += 1
        note = 'reading (tools/readings_light.py, Y.5): a %s place of %d rooms, %s "%s"' % (quality, len(group),
                                                                                            sample[1], sample[2])
        for i in group:
            entry = {'gloom': gloom, 'note': note}
            if saturation is not None:
                entry['saturation'] = stepped(i, saturation)
            rooms[key_of[i]] = entry
            count['in a place, ' + quality] += 1
        for i in group:
            for n in neighbours(mm[i]):
                k = key_of.get(n)
                if k is None or k in rooms or n in place_of or not open_room.get(n, False):
                    continue
                rooms[k] = {'gloom': round(gloom * RIM, 3), 'note': note + '; its rim'}
                count['rim'] += 1
    # The second step: lamps and tints, room by room (a lamp is the room's own; a tint is a nudge of a few per cent).
    lamps, tints = collections.Counter(), collections.Counter()
    for key, r in sorted(readings.items()):
        i = index.get(key)
        if i is None or not light_rows(r):
            continue
        if r.get('text_hash') != rr.text_hash(mm, i):
            continue
        room = mm[i]
        dark = room['flags'].get('light') == 'DARK'
        lamp, why = lamp_of(room, r, key)
        if why:
            count['no lamp: ' + why] += 1
        tint, lift, quoted = None, 1.0, ''
        for cool in (False, True):   # step 2's families first, so a room they tint stays as it was
            for value, basis, quote in light_rows(r):
                family = tint_family(value.get('tint'), cool)
                if family and tint is None:
                    tint, quoted = family, '%s "%s"' % (basis, quote)
        for value, basis, quote in light_rows(r):
            if not dark and value.get('quality') in LIFTS:
                lift = max(lift, LIFTS[value['quality']])
                quoted = quoted or '%s "%s"' % (basis, quote)
        if tint is None and any(v.get('tint') for v, _, _ in light_rows(r)):
            count['a tint left out (not golden, green, red, silver, white, blue, grey or pale)'] += 1
        if lamp is None and tint is None and lift == 1.0:
            continue
        entry = rooms.setdefault(key, {})
        notes = [entry['note']] if 'note' in entry else []
        if lamp is not None:
            entry['lamp'] = lamp
            lamps[lamp['kind'] + (' (DARK)' if dark else '')] += 1
            notes.append('reading (tools/readings_light.py, Y.5): a lamp (%s%s), %s' % (
                lamp['kind'], ', DARK: drawn, the room keeps no daylight' if dark else '', lamp['evidence']))
        if tint is not None or lift > 1.0:
            palette = look_of(i)[0]
            entry['palette'] = nudged(palette, TINTS.get(tint), lift,
                                      COOL_SHARE if tint in dict(COOL_TINT_WORDS) else TINT_SHARE)
            if 'saturation' in entry:   # a place's step down stays; a tint leaves the region's own as it is
                entry['saturation'] = round(min(SATURATION_CEILING, max(SATURATION_FLOOR, entry['saturation'])), 3)
            tints[tint or ('lift, ' + ('bright' if lift >= LIFTS['bright'] else 'glowing'))] += 1
            notes.append('reading (tools/readings_light.py, Y.5): %s, %s' % (
                ('a %s tint' % tint) if tint else 'a bright look', quoted))
        entry['note'] = '; '.join(notes)
    daylight = collections.Counter()
    for key, r in sorted(readings.items()):
        i = index.get(key)
        told = daylight_of(mm[i], r) if i is not None else None
        if told is None or r.get('text_hash') != rr.text_hash(mm, i):
            continue
        by_day, why = told
        entry = rooms.setdefault(key, {})
        entry['daylight'] = by_day
        entry['note'] = '; '.join([entry['note']] if 'note' in entry else [
            'reading (tools/readings_light.py, Y.5)']) + ', its own daylight: %s' % why
        daylight['told' if by_day else 'told there is none to speak of'] += 1
    report = collections.OrderedDict()
    report['counts'] = dict(sorted(count.items()))
    report['places by quality'] = dict(sorted(sizes.items()))
    report['lamps by kind'] = dict(sorted(lamps.items()))
    report['palettes by tint'] = dict(sorted(tints.items()))
    report['daylight under a roof'] = dict(sorted(daylight.items()))
    report['rooms written'] = len(rooms)
    return rooms, report


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_light.py (TODO Y.5, steps 1 to 3) from the room readings\' quoted light looks '
            'that filter the daylight (dim, gloomy, dappled), joined into places: `gloom` (MapLighting reads it under '
            'the open sky only, scaled by the sun, so gone at night) and a slight `saturation`. A SHIPPED layer '
            '(MapOverlay.DEFAULTS) under readings.json and every hand layer, so a hand wins. Never edit by hand: run '
            'the tool again. Each room\'s `note` is its provenance.',
            'Second step: a quoted light source as the room\'s `lamp` {kind, from, dark, evidence} (RoomLamps; in a DARK '
            'room only where its words name a fixed light of the room, written dark), and a golden, green or red tint or a '
            'bright look as a `palette` nudge within the region\'s saturation, never darker.',
            'Third step: a DARK room\'s lamp is drawn as any (the room keeps no daylight: the flag stands); silver, white, '
            'blue, grey and pale tints as muted palette nudges.',
            'A covered room\'s `daylight`: true where its words quote daylight, false where they call it dim, dappled or '
            'dark (MapLighting: a roofed room\'s own light, whatever ways are known; never in a DARK room).',
            'Lamps: %s. Palettes: %s. Daylight: %s.' % (json.dumps(report['lamps by kind']),
                                                     json.dumps(report['palettes by tint']),
                                                     json.dumps(report['daylight under a roof'])),
            'Rooms written: %d.' % report['rooms written'],
        ],
        rooms=rooms,
    )


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    a = ap.parse_args()
    mm = room_sky.stamp(rr.load(a.map))
    _, index = rr.by_key(mm)
    readings = rr.stored_readings([a.readings])
    regions = json.load(open(REGIONS, encoding='utf-8'))
    gloomy = {name for name, patch in regions.get('regions', {}).items() if isinstance(patch, dict) and 'gloom' in patch}
    area_region = {area: str(p.get('region', '')) for area, p in regions.get('areas', {}).items() if isinstance(p, dict)}
    looks = {name: (patch.get('palette'), patch.get('saturation')) for name, patch in regions.get('regions', {}).items()
             if isinstance(patch, dict)}
    rooms, report = plan(mm, index, readings, gloomy, area_region, looks)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    if a.report:
        with open(a.report, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
    if a.dry_run:
        return
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
