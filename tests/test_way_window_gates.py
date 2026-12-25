# reads: world
import collections
import gzip
import json
import math
import os
import struct
import types
import unittest

import numpy as np

from bake.edges import way_sides
from bake.shared import mapxml
from bake.side_pieces import side_pieces_file
from tests.old_bake_support import needs_bake  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "data", "world")
PIECES = os.path.join(WORLD, "side_pieces.bin")
UNITS = 16.0
TILE = 64.0
CLOSE = 0.03
INTO = {"north": (0, -1), "south": (0, 1), "east": (-1, 0), "west": (1, 0)}


def table(name):
    with gzip.open(os.path.join(WORLD, name), "rt", encoding="utf-8") as handle:
        return json.load(handle)


def rooms_drawn(edges):
    rooms = {}
    for room in mapxml.rooms_of(os.path.join(ROOT, "data", "map")):
        x, y, storey = room.x, room.y, room.z
        rooms[("world", room.id)] = ([x - 0.5, y - 0.5, 1.0, 1.0], storey, 1.0)
    for frame, rows in [("world", edges["world"])] + [(name, held["rooms"]) for name, held in edges["frames"].items()]:
        scale = 5 if frame == "world" else 6
        for room, row in rows.items():
            storey = rooms.get((frame, room), (None, 0))[1]
            rooms[(frame, room)] = (row[:4], row[4] if len(row) > 4 else storey, row[scale] if len(row) > scale else 1.0)
    return rooms


def layout_of(rooms, frame):
    def of(rid):
        held = rooms.get((frame, rid))
        if held is None:
            return {}
        x, y, w, h = held[0]
        return {"centre": [x + w / 2, y + h / 2], "size": [w, h]}
    return types.SimpleNamespace(of=of, storey_of=lambda rid: rooms[(frame, rid)][1],
                                 scale_of=lambda rid: rooms[(frame, rid)][2])


@needs_bake
def gates():
    head, rows = side_pieces_file.read(PIECES)
    role = head["roles"].index("kit_door")
    found, deep = collections.defaultdict(list), drawn_depths(head)
    for tile in head["tiles"]:
        for n, row in enumerate(rows[tile[2]:tile[2] + tile[3]], tile[2]):
            if int(row["role"]) & 0x7F == role:
                at = [(tile[k] + float(row["xy"[k]]) / 65535.0) * TILE for k in (0, 1)]
                found[head["edges"][int(row["edge"])]].append((*at, deep[n]))
    return found


def drawn_depths(head):
    """{record index: how deep the game draws that kit piece, a share of its model}: the poses after the records (kit_batches.py assemble())."""
    with open(PIECES, "rb") as file:
        raw = side_pieces_file.unpack(file.read())
    at = side_pieces_file.split(raw)[1] + int(head["count"]) * side_pieces_file.RECORD.itemsize
    if raw[at:at + 4] != b"KTB1":
        raise ValueError("side_pieces.bin holds no kit batches")
    tiles = struct.unpack_from("<I", raw, at + 4)[0]
    words = np.frombuffer(raw, "<u4", offset=at + 8)
    ends, words, found, start = words[:tiles], words[tiles:], {}, 0
    for tile, end in zip(head["tiles"], ends, strict=True):
        i, stop = start, int(end) // 4
        while i < stop:
            n = int(words[i])
            poses = words[i + 1 + n:i + 1 + 13 * n].view("<f4").reshape(n, 12)
            found.update(zip((tile[2] + words[i + 1:i + 1 + n]).tolist(), np.hypot(poses[:, 2], poses[:, 10]).tolist(), strict=True))
            i += 1 + 13 * n
        start = stop
    return found


@unittest.skipUnless(os.path.exists(PIECES), "no baked world")
class WindowsMeetTheirGates(unittest.TestCase):
    def test_a_leaf_between_two_touching_rooms_hangs_in_its_gate(self):
        edges = table("edges.json.gz")
        rooms, stood = rooms_drawn(edges), gates()
        off, met = {}, 0
        for key, row in table("ways.json.gz")["sides"]["rows"].items():
            faces = row["faces"]
            if "closed" not in row["states"] or not stood.get(key):
                continue
            step = types.SimpleNamespace(layout=layout_of(rooms, faces["a"]["frame"]))
            if way_sides.shared_stretch(step, faces) is None:
                continue
            for f, face in faces.items():
                k = 0 if face["dir"] in ("north", "south") else 1
                rect = rooms[(face["frame"], face["room"])][0]
                at = (rect[k] + rect[2 + k] / 2) * UNITS + face["window"]["at"][k] * rect[2 + k]
                apart = min(abs(at - gate[k]) for gate in stood[key])
                met += 1
                if apart >= CLOSE:
                    off["%s %s" % (key, f)] = round(apart, 2)
        self.assertGreater(met, 0)
        self.assertEqual(off, {})

    def test_a_leaf_on_a_house_model_that_carries_none_stands_in_the_houses_doorway(self):
        edges = table("edges.json.gz")
        rooms, stood = rooms_drawn(edges), gates()
        off, met = {}, 0
        for key, row in table("ways.json.gz")["sides"]["rows"].items():
            faces, hinge = row["faces"], row["leaf"].get("hinge")
            if "closed" not in row["states"] or row["drawer"] != "way_object" or len({face["frame"] for face in faces.values()}) != 1:
                continue
            doorways = [gate for side in [key] + ["%s|" % half for half in key.split("|")] for gate in stood.get(side, ())]
            if not doorways or not any(face["wall"].startswith("model:") for face in faces.values()):
                continue
            face = faces[hinge]
            rect = rooms[(face["frame"], face["room"])][0]
            window, into = face["window"], INTO[face["dir"]]
            leaf = [(rect[k] + rect[2 + k] / 2) * UNITS + (window["at"][k] + into[k] * window["near"]) * rect[2 + k] for k in (0, 1)]
            jamb = row["leaf"]["opening"]["depth"] / 2.0
            apart = min(math.dist(leaf, [gate[k] + into[k] * jamb * gate[2] for k in (0, 1)]) for gate in doorways)
            met += 1
            if apart >= CLOSE:
                off["%s %s" % (key, hinge)] = round(apart, 2)
        self.assertGreater(met, 0)
        self.assertEqual(off, {})


if __name__ == "__main__":
    unittest.main()
