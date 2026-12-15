"""Step 5 of land_compile (FEAT.226): `fall` objects (waterfalls).

A room is a fall when its quoted `water.feature` reading says waterfall (or a falls word) or its name does (name_facts
form `fall`). The partner is found by up/down first (a room above or below: the pool at the foot, the lip at the top),
then by a horizontal neighbour the room reads `--` toward that has water, else there is none and the fall keeps the side
the water runs to (`partner: null`, `side`). Fall rooms joined by a partner are one object.
"""
from bake.surface.land_world import LETTER_OF, feature_value, features, verdict

FALL_WORDS = ('waterfall', 'falls', 'cascade', 'cataract', 'chute')
SIDES = {'north': 'n', 'east': 'e', 'south': 's', 'west': 'w'}


def is_fall(room, facts):
    if 'fall' in (facts.get(room.id) or {}).get('forms', ()):
        return True
    return any(any(w in str(row[2]).lower() for w in FALL_WORDS) for row in features(room, 'water', 'feature'))


def has_water(room):
    return verdict(room, 'ground') == 'water' or bool(features(room, 'water', 'kind') or features(room, 'water', 'feature'))


def _minus_neighbours(rooms, room):
    """Horizontal neighbours the room reads `--` toward (down a drop), with water there."""
    out = []
    for row in (room.reading or {}).get('rises') or ():
        letter = LETTER_OF.get(row[0])
        if letter in ('n', 'e', 's', 'w') and row[1] == '--':
            out += [b for b in room.exs.get(letter, ()) if b in rooms and has_water(rooms[b])]
    return out


def _side(room):
    flow = feature_value(room, 'water', 'flow')
    if flow in SIDES:
        return flow
    for row in (room.reading or {}).get('rises') or ():
        if row[0] in SIDES and row[1] == '--':
            return row[0]
    return None


def falls(rooms, facts, h_rel):
    """The fall objects: [{"rooms", "top", "bottom", "partner": "ud"|"rise"|None, "side", "kind"}] ordered by first room.
    top and bottom are the highest and lowest room by h_rel (a partner above or below when the h_rel is a tie); a fall with no
    partner has no top or bottom (`top` null, `bottom` the room itself) and the `side` the water leaves by."""
    mine = sorted(i for i, r in rooms.items() if is_fall(r, facts))
    parent = {i: i for i in mine}
    partners = {}

    def root(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    def union(a, b):
        parent.setdefault(b, b)
        lo, hi = sorted((root(a), root(b)))
        parent[hi] = lo

    for i in mine:
        room = rooms[i]
        above = [b for b in room.exs.get('u', ()) if b in rooms]
        below = [b for b in room.exs.get('d', ()) if b in rooms]
        if above or below:
            partners[i] = ('ud', above, below)
            for b in above + below:
                union(i, b)
            continue
        near = _minus_neighbours(rooms, room)
        if near:
            partners[i] = ('rise', [], near)
            for b in near:
                union(i, b)
    groups = {}
    for i in sorted(parent):
        groups.setdefault(root(i), []).append(i)
    out = []
    for members in sorted(groups.values(), key=lambda g: g[0]):
        named = [i for i in members if i in mine]
        if not named:
            continue
        kinds = [partners[i][0] for i in named if i in partners]
        partner = None if len(members) == 1 else ('ud' if 'ud' in kinds else 'rise')
        if partner == 'ud':
            top = max(members, key=lambda i: (h_rel.get(i, 0.0), -i))
            bottom = min(members, key=lambda i: (h_rel.get(i, 0.0), i))
        elif partner == 'rise':
            top = named[0]
            bottom = next(i for i in members if i != top)
        else:
            top, bottom = None, members[0]
        out.append({'rooms': members, 'top': top, 'bottom': bottom, 'partner': partner,
                    'side': _side(rooms[named[0]]) if partner is None else None,
                    'kind': feature_value(rooms[named[0]], 'water', 'kind')})
    return out
