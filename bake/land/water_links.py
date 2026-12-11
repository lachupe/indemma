import collections
import math

from bake.land.water_rules import BRIDGE_GAP, WATER_GAP
from bake.shared.grid import side_touch
from bake.shared.rect_index import RectIndex


def gap_touch(ra, rb):
    """Two rooms of water joined by a way, a little apart along a side (WATER_GAP): one water (FIX.271). The one owner of the rule: the water
    stage's water_links() and the planes stage's channel (planes_faces.carve_and_fill()) both ask it."""
    return side_touch(ra, rb, WATER_GAP)


def water_links(rooms, bridges):
    """The rooms of water side by side ({id: {rect, cx, cy}}) and the joins under the bridges ({id: {rect, cx, cy}}): (links, bridge_links
    {link: bridge}, bridge_nodes {bridge: [rooms]}). Under a bridge the river runs on: rooms of water on opposite sides of a bridge's cell
    (else on two of its sides) are joined through it (184 Old Sturdy Bridge between 284 and 285, the river's own room under the deck placed off
    the grid), a room of water BRIDGE_GAP off the bridge's side still beside it (FIX.271: A Bridge over the Tributary 875, its rooms of water
    104453 and 104347 each 5 units off its cell; the user: "the river actually does connect under the bridge ... So we just need a river
    connection under the bridge"); with no water across the deck the river's line runs under its middle to the rooms of water beside it (or
    on its diagonals). `links` is a list sorted by the two rooms' ids (as numbers): its order never follows the hash seed (FEAT.517 water:
    a set's order set each river room's meander side, so two runs of one map differed over the whole map)."""
    index = RectIndex(rooms)
    links = set()
    for i in sorted(rooms, key=int):
        r = rooms[i]
        for j in index.near(r["cx"], r["cy"], 1):
            if j != i and side_touch(r["rect"], rooms[j]["rect"]):
                links.add(tuple(sorted((i, j), key=int)))
        for direction, targets, _flags in r.get("exits") or ():
            if direction not in ("north", "east", "south", "west"):
                continue
            for j in targets:
                j = str(j)
                if j != i and j in rooms and gap_touch(r["rect"], rooms[j]["rect"]):
                    links.add(tuple(sorted((i, j), key=int)))
    bridge_nodes = {}
    bridge_links = {}
    for bid in sorted(bridges, key=int):
        br = bridges[bid]
        sides = collections.defaultdict(list)
        for j in index.near(br["cx"], br["cy"], 1):
            if side_touch(br["rect"], rooms[j]["rect"], BRIDGE_GAP):
                dx, dy = rooms[j]["cx"] - br["cx"], rooms[j]["cy"] - br["cy"]
                sides[("e" if dx > 0 else "w") if abs(dx) >= abs(dy) else ("n" if dy > 0 else "s")].append(j)
        pairs = [(sides[u], sides[v]) for u, v in (("w", "e"), ("s", "n")) if sides.get(u) and sides.get(v)]
        if not pairs:
            near = [j for js_ in sides.values() for j in js_] or [j for j in index.near(br["cx"], br["cy"], 1)
                                                                 if abs(abs(rooms[j]["cx"] - br["cx"]) - 1) < 0.3 and abs(abs(rooms[j]["cy"] - br["cy"]) - 1) < 0.3]
            if near:
                bridge_nodes[bid] = sorted(set(near), key=int)
        for us, vs in pairs:
            a = min(us, key=lambda q: math.hypot(rooms[q]["cx"] - br["cx"], rooms[q]["cy"] - br["cy"]))
            b = min(vs, key=lambda q: math.hypot(rooms[q]["cx"] - br["cx"], rooms[q]["cy"] - br["cy"]))
            if a != b:
                links.add(tuple(sorted((a, b), key=int)))
                bridge_links[tuple(sorted((a, b), key=int))] = bid
    return sorted(links, key=lambda ab: (int(ab[0]), int(ab[1]))), bridge_links, bridge_nodes
