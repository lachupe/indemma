#!/usr/bin/env python3
"""The dry fit of the gems (FEAT.287; docs/tasks/sockets/design.md section 2.5, `gem_fit.py --dry`): what the bake's socket stage would do
with each row of data/overlays/gems_hand.json, found in seconds on the last baked world instead of by a landing bake.

    python3 tools/gem_fit.py                  every row
    python3 tools/gem_fit.py --id gem.x       one row (repeat --id for more)
    python3 tools/gem_fit.py --world DIR --map FILE --gems FILE    other inputs than the checkout's (data/world, the store's map, the hand layer)

Per row it prints LAID or REFUSED with the rule and detail, the bed's centre (cells), its size (the bed's two sides, units), the share and what
the share allows, the level the bed would be laid at (its source: the rooms on it, the hand, the solve's bed node read from the last bake's
heights.json, or the fallback that "needs the bake"), and (sockets S3) the solved size, scale and turn and each part's place. Exit 1 when any row is refused, 0 when every row lays.

It runs the bake's own functions, none copied: socket_bed.resolve() (the refusals of a row that names a room off the map, an unknown piece, no
size), then socket_bed.lay() on stub plates, which runs socket_fit.pre() (R1-R5, R7 and the exit table R8) and chooses the level (the median of
the ways in; for an away gem its bed node's solved floor, else its lowest walked way in). Not checked: R6 (the ways' walk: it needs the solved corridors and the final land).

The rooms pre() and lay() read exist only inside a bake (surface_bake.make_rooms()), so they are rebuilt from the last baked world and the
map, and these fields are APPROXIMATIONS of the bake's:
  rect, cx, cy   from the plates of data/world/surface.json (`middle` or `c`, and `part`, units): a plate's size is its room's rect except
                 where the bake gave a room a smaller rect than its plate part says (a squeezed room, heights.json `squeezed`, is taken from
                 there); a room moved by a gem in the last bake keeps its old middle (the plate's `middle` is the unmoved one)
  cls            the plate's `class`
  f              the floor of heights.json `rooms` (the floor stage's), not the surface spec's `f`, which a miniature's land room may change
  realised       always False (the miniature stage's list is not saved): R1's "a miniature's room, drawn small" is therefore not found here
  exits, terrain from the map (bake/shared/mapxml.py)
  rivers         surface.json `rivers` have no points saved: R3's river test is skipped, a room of water under the bed is still found
Rooms that are deathtraps or bridges have no entry, as in the bake. A result can differ from the bake's only where one of the above matters.

The bed node (R13, after landing s1122e crashed on 2026-11-22: a dry fit that passes must not crash the bake): an AWAY gem's bed is a room of
the height solve (bake/sockets/gem_nodes.py). Its node is made here as the solve makes it, gem_nodes.nodes() on the map's rooms and found.json's
spaces, and held to what the solve's later stages need of it: every exit of the node leads to a room of the map, none is the water's (a
river's FLOW, or a way from a room of water: the node would join the rivers, which the land stage walks after the node is gone). The ways
the node takes and the water's ways it leaves out are printed. A node fault refuses the row.
"""
from __future__ import annotations

import argparse
import copy
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.shared.common import PROJECT as ROOT  # noqa: E402
from bake.shared import found_layer  # noqa: E402
from bake.sockets import gem_nodes, socket_bed, socket_fit
from bake.inputs import hand_layers
from bake.shared import mapxml  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.surface_recipe import CLASS_OF  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")
CELL = socket_bed.CELL


def _json(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def world_ready(world=WORLD):
    """Whether the last baked world's surface.json and heights.json are in `world` (a fresh checkout has none until the store is pulled)."""
    return all(os.path.isfile(os.path.join(world, name)) for name in ("surface.json", "heights.json"))


def load_rooms(world=WORLD, map_path=None):
    """(rooms, id_of): the rooms of the last baked world as surface_bake.make_rooms() holds them (the approximations: the module's docstring), and
    {overlay key "mume:SERVER": bake room id}. Slow (the map is parsed): a caller keeps the result."""
    mp = map_rooms(map_path)
    plates = _json(os.path.join(world, "surface.json"))["plates"]
    heights = _json(os.path.join(world, "heights.json"))
    floors = heights.get("rooms") or {}
    squeezed = {str(e["room"]): tuple(e["rect"]) for e in heights.get("squeezed") or ()}
    rooms = {}
    for i, p in plates.items():
        m = mp.get(i)
        if m is None or p.get("kind") in ("bridge", "deck") or "class" not in p or "part" not in p:
            continue
        mx, my = p.get("middle") or p["c"]
        w, h = p["part"]
        rect = squeezed.get(i) or (mx - w / (2 * CELL), my - h / (2 * CELL), w / CELL, h / CELL)
        rooms[i] = {"id": i, "name": m["name"], "terrain": m["terrain"] or "FIELD", "cls": p["class"], "rect": tuple(rect),
                    "f": float((floors.get(i) or {}).get("floor", p["f"])), "cx": rect[0] + rect[2] / 2.0, "cy": rect[1] + rect[3] / 2.0,
                    "exits": m["exits"], "realised": False}
    id_of = {"mume:%s" % m["server"]: i for i, m in mp.items() if m.get("server")}
    return rooms, id_of


FOUND = found_layer.PATH
_MAPS = {}


def map_rooms(map_path=None):
    """The map's rooms (bake/shared/mapxml.py), read once per path."""
    key = map_path or store_paths.map_path()
    if key not in _MAPS:
        _MAPS[key] = mapxml.read_map(key)
    return _MAPS[key]


def found_spaces(path=FOUND):
    """{space id: {"rooms", "portals"}} of found.json's bake spaces (bake/inputs/spaces.py spaces_of()'s shape for the nodes)."""
    spaces = (found_layer.load(path).get("bake") or {}).get("spaces") or {}
    return {k: {"rooms": {str(r) for r in v.get("rooms") or ()}, "portals": [{"room": str(p["room"]), "dir": p["dir"], "to": str(p.get("to", ""))}
                                                                            for p in v.get("portals") or () if "room" in p and "dir" in p]}
            for k, v in spaces.items()}


def node_check(rows, id_of, mp, spaces):
    """{row id: {"ways": [(room, direction into the space)], "dropped": [(room, direction)], "fails": [fault]}} of the AWAY gems among
    gems_hand.json `rows`: each one's bed node made as the solve makes it (gem_nodes.nodes()) and held to R13: every node exit leads to a
    room of the map and none is the water's (gem_nodes.WATER_FLAGS, or from a room of water)."""
    sockets, _refused = socket_bed.resolve(rows, id_of, socket_bed.gem_pieces())
    left_out = set().union(*(sp["rooms"] for sp in spaces.values())) if spaces else set()
    body = {i: r for i, r in mp.items() if r.get("z", 0) == 0 and i not in left_out}
    out = {}
    for s in gem_nodes.away_rows(sockets):
        space = gem_nodes.merged_space(s, spaces) or {}
        found, _ = gem_nodes.nodes([s], spaces, body)
        fails = []
        for b, node in found.items():
            for direction, targets, flags in node["exits"]:
                for t in targets:
                    if t not in mp:
                        fails.append({"rule": "R13", "room": t, "detail": "the bed node's exit %s leads to no room of the map" % direction})
                    elif gem_nodes.watery_way(mp, t, gem_nodes.REVERSE[direction]):
                        fails.append({"rule": "R13", "room": t, "detail": "the bed node's way to %s is the water's: it would join the rivers" % t})
                if gem_nodes.WATER_FLAGS & set(flags):
                    fails.append({"rule": "R13", "room": targets[0], "detail": "the bed node's exit %s flows (%s)" % (direction, ",".join(flags))})
        out[s["id"]] = {"ways": [(r, d) for r, d, _t, _f in gem_nodes.ways_into(s, space, body)] if space else [],
                        "dropped": gem_nodes.dropped_ways(s, space, body) if space else [], "fails": fails}
    return out


def bed_floors(world=WORLD):
    """{bed id: floor} of the AWAY gems' bed nodes the last bake's solve placed (heights.json `rooms` rows with `bed`; bake/sockets/gem_nodes.py)."""
    return gem_nodes.floors_of(_json(os.path.join(world, "heights.json")))


def dry_fit(rows, rooms, id_of, pieces=None, beds=None, nodes=None, map_rooms=None):
    """The dry fit of gems_hand.json `rows` on `rooms` and `id_of` (load_rooms()): [{"id", "laid" bool, "rule", "detail", "reason", "fails"
    [{rule, room, detail}], "centre", "bed" (the bed's two sides, units), "share", "allows" (what the share allows, units), "level"}], one per
    row in the rows' order. `rooms` is not changed. Rows are laid together as the bake lays them (a room on two gems' rows meets both).
    `beds` ({bed id: floor}, bed_floors()): an AWAY gem whose bed node the last bake solved stands there (level source "solve"); one the
    last bake had no node for is at the fallback and "needs the bake". `nodes` (node_check()): each AWAY gem's bed node ways and R13 faults; a
    fault refuses the row. `map_rooms` (map_rooms(), default `rooms`): the whole map, for the HIDDEN ways and a floor socket's room (a cave's or
    an instance's has no plate, so it is not in `rooms`)."""
    pieces = socket_bed.gem_pieces() if pieces is None else pieces
    rooms = copy.deepcopy(rooms)
    sockets, refused = socket_bed.resolve(rows, id_of, pieces)
    gem_nodes.give_levels(sockets, beds or {})
    whole = rooms if map_rooms is None else map_rooms
    socket_fit.give_hidden(sockets, whole)
    out = {ident: {"id": ident, "laid": False, "rule": "resolve", "detail": why, "reason": why, "fails": []} for ident, why in refused}
    for row in socket_bed.floor_rows(rows, id_of, pieces, whole):
        res = dict(row, level_source="floor", rule=row["fails"][0]["rule"] if row["fails"] else "",
                   detail=row["fails"][0]["detail"] if row["fails"] else "")
        out[row["id"]] = res
    plates = {i: {"reach": 0.0} for i in rooms}
    for row in socket_bed.lay(rooms, plates, sockets, rivers=(), undo={}, beds={}, pt_of=None):
        res = {"id": row["id"], "laid": bool(row["laid"]), "rule": "", "detail": "", "reason": row.get("reason", ""), "fails": row.get("fails") or []}
        for key in ("centre", "share", "level", "level_source", "scale", "turn", "size", "parts", "dropped"):
            if key in row:
                res[key] = row[key]
        if "half" in row:
            span = next(s["span"] for s in sockets if s["id"] == row["id"])
            box = next(b for b in (socket_bed.bed_half((s["size"][0] * s.get("scale", 1.0), s["size"][1] * s.get("scale", 1.0)), s["turn"])[1]
                                   for s in sockets if s["id"] == row["id"]))
            res["bed"] = [round(2.0 * row["half"][0], 3), round(2.0 * row["half"][1], 3)]
            res["allows"] = [round(row["share"] * span[0] * CELL, 3), round(row["share"] * span[1] * CELL, 3)]
            res["box"] = [round(2.0 * box[0], 3), round(2.0 * box[1], 3)]
        check = (nodes or {}).get(row["id"])
        if check:
            res["node_ways"], res["node_dropped"] = check["ways"], check["dropped"]
            if check["fails"]:
                res["laid"] = False
                res["fails"] = list(res["fails"]) + check["fails"]
        if res["fails"]:
            res["rule"], res["detail"] = res["fails"][0]["rule"], res["fails"][0]["detail"]
        elif not row["laid"]:
            res["rule"], res["detail"] = "lay", row.get("reason") or "not laid"
        out[row["id"]] = res
    return [out[str(r.get("id"))] for r in rows if str(r.get("id")) in out]


def refusals(results):
    """[(row id, rule, detail)] of the rows not laid, every fault (a row may fail several rules)."""
    found = []
    for r in results:
        if r["laid"]:
            continue
        for f in r["fails"] or [{"rule": r["rule"], "room": "", "detail": r["detail"]}]:
            found.append((r["id"], f["rule"], ("room %s: " % f["room"] if f.get("room") else "") + f["detail"]))
    return found


def render(r):
    head = "%s: %s" % (r["id"], "LAID" if r["laid"] else "REFUSED")
    lines = []
    if r["laid"] and r.get("level_source") == "floor":
        head += " on the floor of room %s at %s (no bed)" % (next(iter(r["rooms"])), r["at"])
    elif r["laid"]:
        source = r.get("level_source", "fallback")
        head += " at level %.3f (%s)" % (r["level"], "fallback: the lowest way in; the solve's place needs the bake"
                                         if source == "fallback" else "solve: the last bake's bed node" if source == "solve" else source)
    for rule, detail in [(f["rule"], ("room %s: " % f["room"] if f.get("room") else "") + f["detail"]) for f in r["fails"]] or (
            [(r["rule"], r["detail"])] if not r["laid"] else []):
        lines.append("    %s  %s" % (rule, detail))
    if "bed" in r:
        lines.append("    centre %s cells, bed %.1f x %.1f units, share %.2f allows %.1f x %.1f" % (
            r["centre"], r["bed"][0], r["bed"][1], r["share"], r["allows"][0], r["allows"][1]))
    if r["laid"] and "scale" in r:
        lines.append("    size %.2f x %.2f, scale %.4f (%.2f x %.2f drawn), turn %.0f" % (
            r["size"][0], r["size"][1], r["scale"], r["size"][0] * r["scale"], r["size"][1] * r["scale"], r["turn"]))
    for p in r.get("parts") or () if r["laid"] else ():     # (a floor row has none)
        lines.append("    part %-36s at %s turn %s%s" % (p["piece"], p["at"], p.get("turn", 0), " scale %s" % p["scale"] if "scale" in p else ""))
    for name in r.get("dropped") or ():
        lines.append("    part %-36s left out: no place" % name)
    if r.get("node_ways") is not None:
        lines.append("    bed node: ways %s" % (", ".join("%s %s" % w for w in r["node_ways"]) or "none (no node: the fallback level)"))
    for room, direction in r.get("node_dropped") or ():
        lines.append("    bed node: way %s %s left out (the water's: a river into the space)" % (room, direction))
    return "\n".join([head] + lines)


def main(argv=None):
    ap = argparse.ArgumentParser(description="dry fit of the gems_hand.json rows on the last baked world (no bake)")
    ap.add_argument("--id", action="append", help="only this row (repeatable)")
    ap.add_argument("--world", default=WORLD, help="the baked world folder (surface.json, heights.json)")
    ap.add_argument("--map", default=None, help="the MMapper map (default: the store's current map)")
    ap.add_argument("--gems", default=None, help="the gems hand layer (default: data/overlays/gems_hand.json)")
    ap.add_argument("--json", action="store_true", help="print the results as JSON")
    args = ap.parse_args(argv)
    if not world_ready(args.world):
        print("gem_fit: no baked world in %s (surface.json, heights.json): tools/store.sh pull, or --world DIR" % args.world, file=sys.stderr)
        return 2
    rows = hand_layers.gems(args.gems)
    if args.id:
        unknown = sorted(set(args.id) - {str(r["id"]) for r in rows})
        if unknown:
            print("gem_fit: no such row: %s" % ", ".join(unknown), file=sys.stderr)
            return 2
        rows = [r for r in rows if str(r["id"]) in args.id]
    rooms, id_of = load_rooms(args.world, args.map)
    nodes = node_check(rows, id_of, map_rooms(args.map), found_spaces())
    results = dry_fit(rows, rooms, id_of, beds=bed_floors(args.world), nodes=nodes, map_rooms=map_rooms(args.map))
    if args.json:
        print(json.dumps(results, indent=1))
    else:
        print("\n".join(render(r) for r in results))
    refused = [r for r in results if not r["laid"]]
    print("gem_fit: %d rows, %d laid, %d refused" % (len(results), len(results) - len(refused), len(refused)), file=sys.stderr)
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main())
