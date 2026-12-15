"""Step 7 of land_compile (FEAT.226): `patch` objects: a forest as one body.

A patch is a component of FOREST-terrain rooms joined over exits. Per patch: `edge` (rooms with a way out to a non-forest room,
a side the reading says is blocked by forest or trees, or at most one way on: the forest's boundary, with the reasons) and
`density` (counts of the rr-6 `vegetation.density` classes over the members, impenetrable / thick / sparse / open, a
word the reading gave beyond those is read by its first class word; no word: not counted).
"""
import collections

from bake.surface.land_world import feature_value

CLASSES = ('impenetrable', 'dense', 'thick', 'sparse', 'thin', 'open', 'none')
TREE_WORDS = ('forest', 'trees', 'tree', 'wood', 'woods', 'thicket', 'undergrowth')


def density_class(room):
    """The class of the room's vegetation.density text (first class word found, else None)."""
    text = str(feature_value(room, 'vegetation', 'density') or '').lower()
    first = None
    for c in CLASSES:
        at = text.find(c)
        if at >= 0 and (first is None or at < first[0]):
            first = (at, c)
    return first[1] if first else None


def edge_reasons(rooms, room):
    out = []
    if any(b in rooms and rooms[b].terrain != 'FOREST' for ts in room.exs.values() for b in ts):
        out.append('opens')
    letters = [l for l in room.exs if l in 'nesw']
    for row in (room.reading or {}).get('features') or ():
        if row[0] == 'blocked' and row[1] in ('north', 'east', 'south', 'west') and row[1][0] not in room.exs \
                and str(row[2]) in TREE_WORDS:
            out.append('blocked')
            break
    if len(letters) <= 1:
        out.append('dead_end')
    return out


def patches(rooms):
    """[{"members", "edge": [{"room","why"}], "density": {class: count}, "dominant"}] ordered by first member."""
    forest = {i for i, r in rooms.items() if r.terrain == 'FOREST'}
    seen, out = set(), []
    for start in sorted(forest):
        if start in seen:
            continue
        comp, stack = [], [start]
        seen.add(start)
        while stack:
            a = stack.pop()
            comp.append(a)
            for ts in rooms[a].exs.values():
                for b in ts:
                    if b in forest and b not in seen:
                        seen.add(b)
                        stack.append(b)
        comp.sort()
        edge = [{'room': i, 'why': w} for i in comp for w in [edge_reasons(rooms, rooms[i])] if w]
        counts = collections.Counter(c for c in (density_class(rooms[i]) for i in comp) if c)
        out.append({'members': comp, 'edge': edge, 'density': dict(sorted(counts.items())),
                    'dominant': min(counts, key=lambda c: (-counts[c], c)) if counts else None})
    return out
