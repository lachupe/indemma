"""Steps 1 and 4 of land_compile (FEAT.226): L0 `h_rel` per outdoor component, and `perch`.

h_rel is a height in metres relative to the lowest room of the outdoor component (min 0), solved from the exits:
  hard  an up/down exit lifts the room above by the gap, the ceiling of the room below (STOREY_FALLBACK_M when unknown);
  soft  a horizontal exit the reading's `rises` marks + / ++ / - / -- (RISE_M) steps by that much;
  flat  any other horizontal exit joins the two rooms at the same height and is never checked.
Rooms are placed by a cheapest-first walk (hard before soft before flat); an edge the placed heights contradict is a
`residual` row. perch: an outdoor room whose only link to its parent is an up/down exit (a deck, a tree crown).
"""
import heapq

from bake.room_rules.room_facts import trees
from bake.surface.land_world import HORIZONTAL, LETTER_OF, is_outdoor

# The user's rule (2026-11-12): the storey height varies per room. A gap uses the room's own ceiling_m wherever one
# exists (data/overlays/readings_ceilings.json, or a pr-1 place `levels` metres figure) and falls back to this.
STOREY_FALLBACK_M = 4.6
# Rough metres a stated slope step rises over one room; a guess, the same for every area.
RISE_M = {'+': 1.5, '++': 4.0, '-': -1.5, '--': -4.0, '=': 0.0}
CHECK_TOLERANCE_M = 0.5
OPPOSITE = {'n': 's', 's': 'n', 'e': 'w', 'w': 'e', 'u': 'd', 'd': 'u'}
RANK = {'hard': 0, 'soft': 1, 'flat': 2}


def storey_m(room):
    """The gap an up/down exit lifts above `room`, when `room` is the lower one."""
    return room.ceiling_m if room.ceiling_m else STOREY_FALLBACK_M


def stated_rise(room, letter):
    """The rises mark ('+', '++', '-', '--', '=') the reading gives for leaving `room` by `letter`, or None."""
    for row in (room.reading or {}).get('rises') or ():
        if LETTER_OF.get(row[0]) == letter and row[1] in RISE_M:
            return row[1]
    return None


def edges(rooms):
    """[(a, b, kind, gap)] over outdoor rooms, a < b, h[b] - h[a] = gap; u/d once per pair (a's side or b's)."""
    out = {}
    for a in sorted(rooms):
        if not is_outdoor(rooms[a]):
            continue
        for letter, targets in sorted(rooms[a].exs.items()):
            for b in targets:
                if b not in rooms or not is_outdoor(rooms[b]) or a == b:
                    continue
                if letter in 'ud':
                    low = rooms[a] if letter == 'u' else rooms[b]
                    pair = (min(a, b), max(a, b))
                    gap = storey_m(low) * (1 if low.id == pair[0] else -1)
                    out[(pair, 'hard')] = (pair[0], pair[1], 'hard', gap)
                    continue
                if letter not in HORIZONTAL:
                    continue
                mark = stated_rise(rooms[a], letter)
                if mark is None:
                    other = stated_rise(rooms[b], OPPOSITE[letter])
                    mark = {'+': '-', '++': '--', '-': '+', '--': '++', '=': '=', None: None}[other]
                if mark is None:
                    kind, step = 'flat', 0.0
                else:
                    kind, step = 'soft', RISE_M[mark]
                pair = (min(a, b), max(a, b))
                if (pair, 'soft') in out and kind != 'soft':
                    continue
                out[(pair, kind if kind == 'soft' else 'flat')] = (pair[0], pair[1], kind, step if a == pair[0] else -step)
    return [out[k] for k in sorted(out)]


def solve(rooms):
    """(h_rel {id: metres}, residual [rows], gap_count): see the module text."""
    graph = {}
    for a, b, kind, gap in edges(rooms):
        graph.setdefault(a, []).append((b, kind, gap))
        graph.setdefault(b, []).append((a, kind, -gap))
    height, residual, seen_edges = {}, [], set()
    for root in sorted(graph):
        if root in height:
            continue
        height[root] = 0.0
        heap, members = [(0, root)], [root]
        done = set()
        while heap:
            cost, a = heapq.heappop(heap)
            if a in done:
                continue
            done.add(a)
            for b, kind, gap in sorted(graph[a], key=lambda e: (RANK[e[1]], e[0])):
                if b not in height:
                    height[b] = height[a] + gap
                    members.append(b)
                    heapq.heappush(heap, (cost + 1 + 100 * RANK[kind], b))
        low = min(height[m] for m in members)
        for m in members:
            height[m] = round(height[m] - low, 3)
    for a, b, kind, gap in edges(rooms):
        diff = height[b] - height[a]
        if kind == 'hard' and abs(diff - gap) > 0.01:
            residual.append({'a': a, 'b': b, 'kind': kind, 'wanted_m': round(gap, 3), 'got_m': round(diff, 3)})
        elif kind == 'soft' and gap * diff < 0 and abs(diff) > CHECK_TOLERANCE_M:
            residual.append({'a': a, 'b': b, 'kind': kind, 'wanted_m': round(gap, 3), 'got_m': round(diff, 3)})
    gaps = [e for e in edges(rooms) if e[2] == 'hard']
    return height, residual, gaps


def flat_gap_pairs(rooms):
    """Up/down pairs whose map z is the same on both ends (the map gives no height; h_rel does): (all, outdoor)."""
    both = outdoor = 0
    for a in sorted(rooms):
        for b in rooms[a].exs.get('u', ()):
            if b in rooms and rooms[b].z == rooms[a].z:
                both += 1
                outdoor += is_outdoor(rooms[a]) and is_outdoor(rooms[b])
    return both, outdoor


def perches(rooms):
    """{id: {"parent", "gap_m", "kind"}} for an outdoor room reached from an outdoor parent below only by its `d` exit.
    kind: crown (the reading says up a tree), deck (no other exit), else upper."""
    out = {}
    for a in sorted(rooms):
        room = rooms[a]
        down = room.exs.get('d', ())
        if not is_outdoor(room) or not down:
            continue
        parent = next((b for b in down if b in rooms and is_outdoor(rooms[b])), None)
        if parent is None:
            continue
        others = [l for l in room.exs if l != 'd']
        kind = 'crown' if trees.reading_says_tree(room.reading) else 'deck' if not others else 'upper'
        out[a] = {'parent': parent, 'gap_m': storey_m(rooms[parent]), 'kind': kind}
    return out
