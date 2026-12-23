from __future__ import annotations

import json
import os

from bake.coarse_plan import plan_world as pw
from bake.side_pieces import city_ring
from bake.side_pieces import side_kits as sk

FILE = "fillers_hand.json"
INSET = 1.5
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
        x, y, storey = rooms[anchor][0], rooms[anchor][1], rooms[anchor][4]
        for east, north in row["cells"]:
            x0, y0 = x + east, y + north
            on = [rid for rid, r in rooms.items() if r[4] == storey and r[0] < x0 + 1 and r[0] + r[2] > x0 and r[1] < y0 + 1 and r[1] + r[3] > y0]
            if on:
                raise ValueError("%s: the cell %s from %s holds room %s" % (FILE, (east, north), anchor, on[0]))
            out.append({"anchor": anchor, "at": (east, north), "face": face})
    return out


def lay(P, world, ground, index, counts, pieces, geos):
    inset = INSET / P.CELL
    for n, filler in enumerate(world.get("fillers") or ()):
        room = world["rooms"].get(filler["anchor"])
        if room is None:
            continue
        x0, y0 = room["rect"][0] + filler["at"][0], room["rect"][1] + filler["at"][1]
        for i, (side, start, end) in enumerate(SIDES):
            key = city_ring.ring_key(filler["anchor"], n * len(SIDES) + i, "fill")
            p, q = (P.plan_to_world((x0 + inset + at[0] * (1.0 - 2.0 * inset), y0 + inset + at[1] * (1.0 - 2.0 * inset))) for at in (start, end))
            edge = {"key": key, "a": "fill:%d" % n, "dir_a": side, "kind": "closed", "kit_a": filler["face"], "outside_kit": filler["face"]["face_kit"]}
            g = P.Geo(key, p, q, pw.SIDES[side], -P.ENCLOSURE_BAND / 2.0, P.ENCLOSURE_BAND / 2.0, P.sc.run_course(key, 1, P.ENCLOSURE_BAND))
            laid = sk.lay(P, g, sk.record(world, edge), ground, index)
            if laid:
                pieces[key], geos[key] = laid, g
                counts["filler_pieces"] += len(laid)
