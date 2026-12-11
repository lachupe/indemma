"""Step 3 of land_compile (FEAT.226): `hill` objects.

A member is a room whose name names a hill form (name_facts: hill, ridge, tor, knoll) or whose land shape (land_world.form(): the
land reading lc-3, FEAT.289) is a hill form: hilltop, hillside, ridge or downs. A body is a set of touching members (one plateau or pass room may sit between two). Per body: `summits` (members the landform or name calls a top;
else the member with the highest h_rel), `ridge` (the longest exit path through crest members: found by two sweeps, exact
on a tree of crest rooms), and `flanks` (rooms of the body that read '-' toward a side with no exit: the hill falls away
there with no room to show it, as 11781 Small Hill falls west).
"""
import collections

from land_world import LETTER_OF, form
from bake.shared import lexicon  # noqa: E402 (land_world puts the project on the path)

NAME_FORMS = lexicon.HILL_FORMS
HILL_LANDFORMS = ('hilltop', 'hillside', 'ridge', 'downs')     # land_world.form() words (land_fields.FORM)
CREST_LANDFORMS = ('ridge', 'hilltop')
TOP_LANDFORMS = ('hilltop',)
TOP_WORDS = ('summit', 'peak', 'tor', 'hilltop', 'hilltops', 'knoll', 'knolls')
CREST_FORMS = ('ridge', 'tor')
# TRIAL rule, to be judged on a render (the user, 2026-11-12: "probably needs more thought, or more trial and error
# passes"). Only touching hill rooms are one hill. "Hill Plain Field Plain Hill" is two hills; a single
# high flat between two hill rooms ("Hill Plateau Hill", or a pass between them) still joins them. Nothing else bridges.
BRIDGE_LANDFORMS = ('plateau', 'pass')
BRIDGE_NAMES = ('plateau', 'saddle', 'pass')


def members_of(rooms, facts):
    """Sorted ids of the hill members (see the module text)."""
    out = []
    for i, room in sorted(rooms.items()):
        named = facts.get(i)
        if (named and any(f in NAME_FORMS for f in named['forms'])) or form(room) in HILL_LANDFORMS:
            out.append(i)
    return out


def is_bridge(room):
    name = (getattr(room, 'name', '') or '').lower().split()
    return form(room) in BRIDGE_LANDFORMS or any(w.strip(',.') in BRIDGE_NAMES for w in name)


def bodies_of(rooms, members):
    """Bodies: members joined by an exit between them, or through one bridge room (a plateau or pass) that touches
    both; each a sorted list of members, the bodies sorted by their first id."""
    inside = set(members)
    parent = {m: m for m in members}

    def root(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    def join(a, b):
        low, high = sorted((root(a), root(b)))
        parent[high] = low

    def neighbours(a):
        return [b for letter in sorted(rooms[a].exs) for b in rooms[a].exs[letter] if b in rooms]

    for a in members:
        for b in neighbours(a):
            if b in inside:
                join(a, b)
            elif is_bridge(rooms[b]):
                for c in neighbours(b):
                    if c in inside and c != a:
                        join(a, c)
    groups = collections.defaultdict(list)
    for m in members:
        groups[root(m)].append(m)
    return sorted((sorted(g) for g in groups.values()), key=lambda g: g[0])


def _sweep(start, adjacent):
    """(farthest id, its path from start) by breadth-first search; ties to the lowest id."""
    parent, queue, last = {start: None}, collections.deque([start]), start
    while queue:
        last = queue.popleft()
        for b in sorted(adjacent[last]):
            if b not in parent:
                parent[b] = last
                queue.append(b)
    far, path = last, []
    while last is not None:
        path.append(last)
        last = parent[last]
    return far, path[::-1]


def ridge_line(rooms, body, facts):
    """The longest exit path through the body's crest members (list of ids, at least 2), else []."""
    crest = {i for i in body if form(rooms[i]) in CREST_LANDFORMS
             or any(f in CREST_FORMS for f in (facts.get(i) or {}).get('forms', ()))}
    adjacent = {i: [b for ts in rooms[i].exs.values() for b in ts if b in crest] for i in crest}
    best = []
    seen = set()
    for start in sorted(crest):
        if start in seen:
            continue
        far, _ = _sweep(start, adjacent)
        end, path = _sweep(far, adjacent)
        component = {start}
        stack = [start]
        while stack:
            for b in adjacent[stack.pop()]:
                if b not in component:
                    component.add(b)
                    stack.append(b)
        seen |= component
        if len(path) > len(best):
            best = path
    best = best[::-1] if best[:1] > best[-1:] else best
    return best if len(best) >= 2 else []


def summits_of(rooms, body, facts, h_rel):
    tops = [i for i in body if form(rooms[i]) in TOP_LANDFORMS
            or any(w in TOP_WORDS for w in (facts.get(i) or {}).get('words', {}).values())]
    if tops:
        return tops
    return [max(body, key=lambda i: (h_rel.get(i, 0.0), -i))]


def flanks_of(rooms, body):
    """[{"room", "side"}] for each member reading '-' or '--' toward a side with no exit."""
    out = []
    for i in body:
        for row in (rooms[i].reading or {}).get('rises') or ():
            letter = LETTER_OF.get(row[0])
            if letter and row[1] in ('-', '--') and letter in 'nesw' and letter not in rooms[i].exs:
                out.append({'room': i, 'side': row[0]})
    return out


def hills(rooms, facts, h_rel):
    """The hill objects, one per body, ordered by their first member."""
    out = []
    for body in bodies_of(rooms, members_of(rooms, facts)):
        out.append({'members': body, 'summits': summits_of(rooms, body, facts, h_rel),
                    'ridge': ridge_line(rooms, body, facts), 'flanks': flanks_of(rooms, body)})
    return out
