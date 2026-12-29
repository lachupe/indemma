"""The readings' relief rows and landform verdicts as height hints (landform audit 2026-10-31, fixes C1 and F2).

Two readers take what is here, so the rules live once:
  - bake/facts/terrain_facts.py reading_facts(): a `relief` cliff or drop row on a compass side WITH a way that side is a
    rise across that exit (side_rows()); a room's `verdicts.landform` (ravine, valley floor, ridge...) or, without one,
    its low or high `elevation`, is a rise from the room to each compass neighbour on the land (ring_of(), ring_rows()).
  - tools/readings_sides.py plan(): a `relief` cliff or drop row on a compass side with NO way that side is read as a
    `blocked` cliff row (rock side): blocked_rows().
A relief row whose text names no compass side waits for a sides reading and is only counted (no_side()).

Sizes (world units; GRADE_UNITS' `++` is 4.6): a cliff or drop is 4.6 unless the room's `cliff_height` row says
otherwise (CLIFF_HEIGHT, or feet at 0.46 a foot, 10 ft a storey); a ravine, gorge, chasm or canyon stands 2.4 under
its ring, a valley floor, hollow or gully 1.0, a ridge or crest 1.5 over it, a summit 2.4; a hillside or slope takes a
gentle 1.0 grade only toward the side its `rises_toward` / `falls_toward` row names.
"""
import re

from bake.shared import vocab, words
from bake.shared.grid import STEP_MAX

COMPASS = re.compile(r'\b(north|south|east|west)(?:ern)?\b', re.I)
# A capitalised compass word before a capitalised word is part of a name ('the South Downs', 'the East Road'): no side.
NAMED = re.compile(r'\s+[A-Z]')
SIDE_WORD = {letter: word for word, letter in vocab.letters(4).items()}   # n, e, s, w -> north, ...
CLIFF_KINDS = ('cliff', 'drop')
QUOTED = ('stated', 'implied')
CLIFF_UNITS = 4.6
CLIFF_HEIGHT = {'low': STEP_MAX, 'a_storey': 4.6, 'high': 4.6, 'immense': 6.9}
FEET = re.compile(r'\b(\d+|ten|fifteen|twenty|thirty|forty|fifty|hundred)\s+(?:feet|foot|ft)\b', re.I)
NUMBER = {'ten': 10, 'fifteen': 15, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50, 'hundred': 100}
FOOT_UNITS = 0.46
# landform -> (how far the ring of compass neighbours stands over the room (+) or under it (-), its group).
LANDFORM_RING = {'ravine': (STEP_MAX, 'low'), 'gorge': (STEP_MAX, 'low'), 'chasm': (STEP_MAX, 'low'), 'canyon': (STEP_MAX, 'low'),
                 'valley_floor': (1.0, 'low'), 'hollow': (1.0, 'low'), 'gully': (1.0, 'low'),
                 'ridge': (-1.5, 'high'), 'crest': (-1.5, 'high'), 'summit': (-STEP_MAX, 'high')}
# `elevation` where the room has no landform of LANDFORM_RING (it replaces the old peak 0.5 / valley 0.0 margins).
ELEVATION_RING = {'peak': (-1.5, 'high'), 'high': (-1.0, 'high'), 'low': (1.0, 'low'), 'sunken': (1.0, 'low'),
                  'pit': (STEP_MAX, 'low')}
GENTLE = 1.0
LOOKS_DOWN = ('cliff_top', 'ledge', 'ridge', 'crest', 'summit', 'plateau')
HIGH_ELEVATION = ('peak', 'high')
OWN_BASES = ('stated', 'compared', 'implied')    # a room's own rises row that may say which way its cliff goes
GRADE_SIGN = {'++': 1, '+': 1, '+~': 1, '=': 0, '-~': -1, '-': -1, '--': -1}
GENTLE_FORMS = ('hillside', 'slope')
TOWARD = {'rises_toward': 1.0, 'falls_toward': -1.0}
SAYS_LOW = re.compile(r'\b(drops?|dropping|falls?|falling|below|beneath|plunges?|down(?:wards?)?|descends?|bottom|'
                      r'edge|over the)\b', re.I)
SAYS_HIGH = re.compile(r'\b(rises?|rising|towers?|towering|looms?|above|up|overhead|climb|reaching up|blocks?)\b', re.I)


def quote_of(row, start=4):
    return ([e for e in row[start:] if isinstance(e, str)] or [''])[0]


def is_relief_cliff(row):
    return (isinstance(row, list) and len(row) >= 4 and row[0] == 'relief' and row[1] in CLIFF_KINDS
            and isinstance(row[2], str))


def sides_of(text):
    """The four compass sides a relief row's text names, as letters ('northeast' names none, nor a name such as 'the
    South Downs': a capitalised compass word before a capitalised word)."""
    text = text or ''
    return sorted({m.group(1)[0].lower() for m in COMPASS.finditer(text)
                   if not (m.group(0)[0].isupper() and NAMED.match(text, m.end()))
                   and not words.excepts(text, m.group(1))})


def excepted_sides(reading, basis_ok):
    """The compass sides, as letters, that a relief cliff or drop row of the room excepts ("all sides but south")."""
    return {letter for row in (reading or {}).get('features') or [] if is_relief_cliff(row) and basis_ok(row[3])
            for letter, word in SIDE_WORD.items() if words.excepts(row[2], word)}


def verdict(reading, name):
    v = (reading or {}).get('verdicts', {}).get(name)
    return v if isinstance(v, list) and len(v) >= 2 and isinstance(v[0], str) else None


def cliff_units(reading):
    """The room's cliff height in world units: its `cliff_height` row, else CLIFF_UNITS."""
    for row in (reading or {}).get('features') or []:
        if isinstance(row, list) and len(row) >= 3 and row[:2] == ['relief', 'cliff_height']:
            text = str(row[2]).strip().lower()
            m = FEET.search(text)
            if m:
                feet = int(m.group(1)) if m.group(1).isdigit() else NUMBER[m.group(1).lower()]
                return max(STEP_MAX, min(9.2, feet * FOOT_UNITS))
            for word, units in CLIFF_HEIGHT.items():
                if text.startswith(word):
                    return units
    return CLIFF_UNITS


def own_sign(reading, side):
    """The sign of the room's own rises rows toward the compass side `side` (a letter) of a quoted basis: +1 or -1
    when they agree on one, else 0."""
    signs = {GRADE_SIGN[r[1]] for r in (reading or {}).get('rises') or []
             if isinstance(r, list) and len(r) >= 3 and r[0] == SIDE_WORD.get(side) and r[1] in GRADE_SIGN
             and r[2] in OWN_BASES} - {0}
    return signs.pop() if len(signs) == 1 else 0


def stands_high(reading):
    """The room says it is the high ground: a cliff top, a ledge, a ridge, a crest, a summit or a plateau, or a high
    or peak elevation."""
    form = (verdict(reading, 'landform') or [''])[0]
    return form in LOOKS_DOWN or (verdict(reading, 'elevation') or [''])[0] in HIGH_ELEVATION


def cliff_sense(row, reading, side=None):
    """+1 the land rises beyond the side, -1 it falls away. A drop falls; a cliff by its words, else by the room's own
    rises row toward that side, else by where the room stands: on high ground (stands_high()) it falls away, from
    anywhere else (a valley floor, a ravine, a hillside, a plain) it is a face rising beyond the side, as the words
    mostly read ("sheer cliffs border the valley", "the tall crag to the west")."""
    if row[1] == 'drop':
        return -1
    words = '%s %s' % (row[2], quote_of(row))
    low, high = bool(SAYS_LOW.search(words)), bool(SAYS_HIGH.search(words))
    if low != high:
        return -1 if low else 1
    own = own_sign(reading, side) if side else 0
    if own:
        return own
    return -1 if stands_high(reading) else 1


def side_rows(reading, basis_ok):
    """{side letter: [(units toward that side, basis, evidence)]} of the room's relief cliff and drop rows, and a
    list of (why, row) of the rows not taken. `basis_ok(basis)` says which bases count."""
    out, skipped = {}, []
    for row in (reading or {}).get('features') or []:
        if not is_relief_cliff(row):
            continue
        if not basis_ok(row[3]):
            skipped.append(('relief cliff/drop of basis %s (not used)' % row[3], row))
            continue
        sides = sides_of(row[2])
        if not sides:
            skipped.append(('relief cliff/drop with no compass side (waits for a sides reading)', row))
            continue
        text = 'relief %s %s (%s) "%s"' % (row[1], row[2], row[3], quote_of(row))
        for side in sides:
            out.setdefault(side, []).append((cliff_sense(row, reading, side) * cliff_units(reading), row[3], text))
    return out, skipped


def ring_of(reading):
    """(units the ring of neighbours stands over the room, group, basis, evidence) from its landform, else its
    elevation; None for neither."""
    v = verdict(reading, 'landform')
    if v and v[0] in LANDFORM_RING:
        units, group = LANDFORM_RING[v[0]]
        return units, group, v[1], 'landform %s (%s) "%s"' % (v[0], v[1], quote_of(v, 2))
    e = verdict(reading, 'elevation')
    if e and e[0] in ELEVATION_RING:
        units, group = ELEVATION_RING[e[0]]
        return units, group, e[1], 'elevation %s (%s) "%s"' % (e[0], e[1], quote_of(e, 2))
    return None


def gentle_rows(reading):
    """{side letter: [(units, basis, evidence)]} of a hillside's or slope's rises_toward / falls_toward rows."""
    v = verdict(reading, 'landform')
    if not v or v[0] not in GENTLE_FORMS:
        return {}
    out = {}
    for row in (reading or {}).get('features') or []:
        if isinstance(row, list) and len(row) >= 4 and row[0] == 'relief' and row[1] in TOWARD:
            for side in sides_of(str(row[2])):
                out.setdefault(side, []).append((TOWARD[row[1]] * GENTLE, row[3], '%s %s %s (%s) "%s"' % (
                    v[0], row[1], row[2], row[3], quote_of(row))))
    return out


def blocked_rows(reading):
    """The room's quoted relief cliff and drop rows as `blocked` rows, one a compass side named, for the sides layer
    (readings_sides.plan() drops those with a way through the side, as it does any blocked row). A side the reading
    already closes with its own `blocked` row is left to that row."""
    features = (reading or {}).get('features') or []
    own = {str(r[1]).lower() for r in features if isinstance(r, list) and len(r) >= 4 and r[0] == 'blocked'}
    out = []
    for row in features:
        if not is_relief_cliff(row) or row[3] not in QUOTED:
            continue
        for side in sides_of(row[2]):
            if SIDE_WORD[side] not in own:
                out.append(['blocked', SIDE_WORD[side], 'cliff', row[3], 'relief %s %s: %s' % (row[1], row[2], quote_of(row))])
    return out


def no_side(reading):
    """How many of the room's quoted relief cliff and drop rows name no compass side."""
    return sum(1 for row in (reading or {}).get('features') or []
               if is_relief_cliff(row) and row[3] in QUOTED and not sides_of(row[2]))


def way_rows(rows, soft, rank, counts, open_from=frozenset()):
    """reading_facts()'s rows of one exit pair, (value, basis, text, room, source 'rises'/'relief'), and its landform
    rows `soft`, before the better basis is chosen: (rows, soft) less what does not speak of this way. A way quoted
    level (stated or compared) beside a cliff row of that side keeps the cliff off it: the cliff runs along the side.
    A room of `open_from` excepts from its cliffs the side this way leaves it by, so the other room's cliff row is
    not about this way.
    A ring speaks of the room's whole round, the way's own rows (even context ones) of this way: where they say the
    other way, the ring is not this way's statement. `rank(rows)`: the best basis' place in the order."""
    shut = [r for r in rows if r[4] == 'relief' and open_from - {r[3]}]
    if shut:
        rows = [r for r in rows if r not in shut]
        counts["a neighbour's cliff rows on a side the room excepts (that way is open)"] += 1
    reliefs = [r for r in rows if r[4] == 'relief']
    level = [r for r in rows if r[4] == 'rises' and r[0] == 0 and r[1] in ('stated', 'compared')]
    if reliefs and level and rank(level) <= rank(reliefs):
        rows = [r for r in rows if r[4] != 'relief']
        counts['relief rows on a way quoted level (the cliff runs beside it)'] += 1
    signs = lambda got: {(r[0] > 0) - (r[0] < 0) for r in got} - {0}
    if soft and signs(rows) and signs(rows).isdisjoint(signs(soft)):
        soft = []
        counts["landform rings the way's own rows contradict (not used)"] += 1
    return rows, soft


class Hints:
    """The relief and landform rows of the rooms `ids` for reading_facts()'s exit pairs: relief(i, letter) the cliff
    rows on that way (tier of the way's own rows), ring(i, letter, t) the landform ring and a hillside's gentle grade
    toward t (taken where the way's own rows are of a worse basis). Not used rows are counted in `counts`."""

    def __init__(self, readings, ids, mm, basis_ok, counts, enclosed, water, aloft):
        self.mm, self.enclosed, self.water, self.aloft = mm, enclosed, water, aloft
        self.reliefs, self.rings, self.gentles, self.excepted = {}, {}, {}, {}
        for i in sorted(ids):
            r = readings.get(i)
            if r is None:
                continue
            self.reliefs[i], skipped = side_rows(r, basis_ok)
            self.excepted[i] = excepted_sides(r, basis_ok)
            for why, _row in skipped:
                counts[why] += 1
            ring = ring_of(r)
            if ring and basis_ok(ring[2]) and mm[i]['terrain'] not in enclosed:
                self.rings[i] = ring
            self.gentles[i] = {side: [x for x in got if basis_ok(x[1])] for side, got in gentle_rows(r).items()}

    def excepts(self, i, letter):
        return letter in self.excepted.get(i, ())

    def relief(self, i, letter):
        return self.reliefs.get(i, {}).get(letter, [])

    def ring(self, i, letter, t):
        """Room i's ring toward its neighbour t, and its gentle grade that way: none on a way up or down, to or from
        a room built, dug or aloft, to a neighbour of the same group (a ravine's next ravine room), from a low room
        to water. A summit still stands over a plateau or a high plain beside it."""
        out = list(self.gentles.get(i, {}).get(letter, []))
        ring = self.rings.get(i)
        if (not ring or letter not in SIDE_WORD or self.mm[t]['terrain'] in self.enclosed or self.aloft(i)
                or self.aloft(t) or self.rings.get(t, (0, None))[1] == ring[1]
                or (ring[1] == 'low' and self.mm[t]['terrain'] in self.water)):
            return out
        return [(ring[0], ring[2], ring[3])] + out
