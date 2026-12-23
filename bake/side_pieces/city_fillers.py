from __future__ import annotations

import json
import os

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import city_ring
from bake.side_pieces import side_kits as sk
from bake.shared.grid import FINE

FILE = "fillers_hand.json"
INSET = 1.5
CLIMB_BACK = 4.5
BESIDE = {"south": (0, -1), "east": (1, 0), "north": (0, 1), "west": (-1, 0)}
OPEN_DOORS = ("gate", "gate_open")
SIDES = (("south", (0, 0), (1, 0)), ("east", (1, 0), (1, 1)), ("north", (1, 1), (0, 1)), ("west", (0, 1), (0, 0)))


def load(overlays_dir, table):
    path = os.path.join(overlays_dir, FILE)
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        rows = json.load(handle)["fillers"]
    frames = [f["rooms"] for f in (table.get("frames") or {}).values()]
    out = []
    for row in rows:
        anchor, like = str(row["anchor"]), str(row["like"])
        rooms = next((rooms for rooms in frames if anchor in rooms), None)
        face = next((e["kit_" + k] for e in table["edges"] for k in ("a", "b") if e.get(k) == like and (e.get("kit_" + k) or {}).get("face_kit")), None)
        if rooms is None or face is None:
            raise ValueError("%s: anchor %s is in no frame, or room %s has no kit wall" % (FILE, anchor, like))
        kit = face["face_kit"]
        doorway = next((e["doorway"] for e in table["edges"] if (e.get("doorway") or {}).get("kit") == kit and e["doorway"].get("file")
                        and e["doorway"].get("piece") in OPEN_DOORS and not e.get("door")), None)
        if doorway is None:
            raise ValueError("%s: kit %s has no open doorway piece" % (FILE, kit))
        x, y, storey = rooms[anchor][0], rooms[anchor][1], rooms[anchor][4]
        for east, north in row["cells"]:
            x0, y0 = x + east, y + north
            on = [rid for rid, r in rooms.items() if r[4] == storey and r[0] < x0 + 1 and r[0] + r[2] > x0 and r[1] < y0 + 1 and r[1] + r[3] > y0]
            if on:
                raise ValueError("%s: the cell %s from %s holds room %s" % (FILE, (east, north), anchor, on[0]))
            shut = climbed_sides(table, rooms, x0, y0, storey)
            out.append({"anchor": anchor, "at": (east, north), "face": face, "doorway": doorway,
                        "door": street_side(rooms, anchor, (east, north), storey, shut), "inset": {s: CLIMB_BACK if s in shut else INSET for s in BESIDE}})
    return out


def holding(rooms, x, y, storey):
    return {rid for rid, r in rooms.items() if r[4] == storey and r[0] <= x < r[0] + r[2] and r[1] <= y < r[1] + r[3]}


def climbed_sides(table, rooms, x, y, storey):
    above = holding(rooms, x, y, storey + 1)
    ends = [{str(e["a"]), str(e.get("b"))} for e in table["edges"] if e.get("kind") == "vertical"]
    return {side for side, (east, north) in BESIDE.items() if any(end & above and end & holding(rooms, x + east, y + north, storey) for end in ends)}


def street_side(rooms, anchor, at, storey, shut):
    x, y = rooms[anchor][0] + at[0], rooms[anchor][1] + at[1]
    found = [(abs(at[0] + east) + abs(at[1] + north), i, side) for i, (side, (east, north)) in enumerate(BESIDE.items())
             if side not in shut and any(rooms[rid][8] == "open" for rid in holding(rooms, x + east, y + north, storey))]
    return min(found)[2] if found else None


def cells(world):
    for n, filler in enumerate(world.get("fillers") or ()):
        room = world["rooms"].get(filler["anchor"])
        if room is not None:
            yield n, filler, room["rect"][0] + filler["at"][0], room["rect"][1] + filler["at"][1]


def footprints(world, ground):
    out = {}
    for n, _filler, x0, y0 in cells(world):
        west, north = int(x0 - ground.west) * FINE, int(ground.north - y0) * FINE
        out[("fill:%d" % n, "")] = {(north + j, west + i) for j in range(FINE) for i in range(FINE)}
    return out


def lay(P, world, ground, index, counts, pieces, geos):
    for n, filler, x0, y0 in cells(world):
        inset = {side: units / P.CELL for side, units in filler["inset"].items()}
        xs, ys = (x0 + inset["west"], x0 + 1.0 - inset["east"]), (y0 + inset["south"], y0 + 1.0 - inset["north"])
        for i, (side, start, end) in enumerate(SIDES):
            key = city_ring.ring_key(filler["anchor"], n * len(SIDES) + i, "fill")
            p, q = (P.plan_to_world((xs[at[0]], ys[at[1]])) for at in (start, end))
            edge = {"key": key, "a": "fill:%d" % n, "dir_a": side, "kind": "closed", "kit_a": filler["face"], "outside_kit": filler["face"]["face_kit"]}
            g = P.Geo(key, p, q, pw.SIDES[side], -P.ENCLOSURE_BAND / 2.0, P.ENCLOSURE_BAND / 2.0, P.sc.run_course(key, 1, P.ENCLOSURE_BAND))
            rec = sk.record(world, edge)
            if side == filler["door"]:
                edge["doorway"] = filler["doorway"]
                rec["doorway"] = sk.doorless(edge)
            laid = sk.lay(P, g, rec, ground, index)
            if laid:
                pieces[key], geos[key] = laid, g
                counts["filler_pieces"] += len(laid)
