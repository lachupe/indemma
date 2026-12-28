# reads: world
import collections
import gzip
import json
import math
import os
import struct
import sys
import types
import unittest

import numpy as np

from bake.coarse_plan import plan_world
from bake.edges import way_sides
from bake.room_rules.side_records import geometry
from bake.shared import mapxml, side_key
from bake.side_pieces import side_pieces_file
from tests.old_bake_support import needs_bake  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "data", "world")
PIECES = os.path.join(WORLD, "side_pieces.bin")
UNITS = 16.0
TILE = 64.0
CLOSE = 0.03
INTO = {"north": (0, -1), "south": (0, 1), "east": (-1, 0), "west": (1, 0)}
AT_OPENING = 0.1
HAND_PLACES = {"2433:north|2434:south b", "2474:south|2479:north a", "11214:south|11215:north a", "2420:east|2462:west a",
               "2422:north|2423:south a", "2474:west|2475:east a"}
STILL_APART = {
    "113436:east|113449:west a": "its portal row stands it at the middle of the side, not of the stretch the rooms share",
    "37908:north|37909:south b": "the window is right and the bake's entrance row is wrong: it lacks along_b, so b is read at a's place",
}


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


def windows_by_the_rule(rows, rooms, portals):
    made = {}
    for key, row in rows.items():
        faces = {f: dict(face, window=dict(face["window"])) for f, face in row["faces"].items()}
        edge = portals[key]
        for f, face in faces.items():
            east, south = (float(n) * 8.0 for n in geometry.NORMALS[way_sides.SIDES.index(face["dir"])])
            length = way_sides.side_length(layout_of(rooms, face["frame"]), face["room"], face["dir"])
            along = way_sides.front_along(edge, f, length)
            if along is not None:
                east, south = (east, -along) if face["dir"] in ("east", "west") else (along, south)
            face["window"]["at"] = [way_sides.snapped(east), way_sides.snapped(-south)]
        if len({face["frame"] for face in faces.values()}) == 1:
            step = types.SimpleNamespace(layout=layout_of(rooms, faces["a"]["frame"]))
            shuts = str((row.get("leaf") or {}).get("kind", "none")) != "none"
            way_sides.centre_windows(step, edge, faces, way_sides.hand_placed(edge, faces, shuts))
        made[key] = faces
    return made


def middle_of_the_drawn_stretch(face, held, portals, rooms):
    """World units from the middle of the face's room to the middle of the stretch side piece `held` stands on, along the face's side."""
    edge = portals[held] if held in portals else {"a": str(face["room"]), "dir_a": face["dir"]}
    stood = {}
    for rid in (edge["a"], edge.get("b")):
        if (face["frame"], rid) in rooms:
            (x, y, w, h), _storey, scale = rooms[(face["frame"], rid)]
            stood[rid] = {"rect": [x, y, x + w, y + h], "scale": scale}
    p, q = plan_world.stretch_of(stood, edge)
    k = 0 if face["dir"] in ("north", "south") else 1
    rect = rooms[(face["frame"], face["room"])][0]
    return ((p[k] + q[k]) / 2 - rect[k] - rect[2 + k] / 2) * UNITS


def off_the_drawn_opening(rows, faces_of, rooms, portals, drawn, pieces):
    """({"key face": world units from the opening the side piece draws}, {why a face could not be checked: how many}, faces checked, how many of
    them on a side drawn without an entrance row, by whether the way has a leaf: there the opening is the middle of the drawn stretch)."""
    off, unchecked, checked, bare = {}, collections.Counter(), 0, collections.Counter()
    for key, row in rows.items():
        for f, face in faces_of[key].items():
            own = "%s:%s|" % (face["room"], face["dir"])
            held = next((side for held_in in (drawn, pieces) for side in (own, key) if side in held_in), None)
            where = (face["frame"], face["room"])
            modelled = (held in drawn and drawn[held][2] == "model") or str(row.get("drawer", "")).startswith("model:")
            why = ("nothing is drawn on its side" if held is None else
                   "a model stands in the way" if modelled and held in drawn else
                   "a model stands in the way, on a side with no entrance row" if modelled else
                   "its room is not drawn in its frame" if where not in rooms else "")
            if why:
                unchecked[why] += 1
                continue
            k = 0 if face["dir"] in ("north", "south") else 1
            rect, _storey, scale = rooms[where]
            if held in drawn:
                entrance = drawn[held]
                names = [room for room, _side in side_key.sides_of(held)]
                along = entrance[5] if len(entrance) > 5 and names.index(str(face["room"])) == 1 else entrance[0]
                want = along if min(rect[2], rect[3], scale) < 1.0 else along / rect[2 + k]
            else:
                want = middle_of_the_drawn_stretch(face, held, portals, rooms) / rect[2 + k]
                bare["with a leaf" if str((row.get("leaf") or {}).get("kind", "none")) != "none" else "without a leaf"] += 1
            apart = abs(face["window"]["at"][k] - want) * rect[2 + k]
            checked += 1
            if apart > AT_OPENING:
                off["%s %s" % (key, f)] = round(apart, 2)
    return off, unchecked, checked, bare


@needs_bake
def ways_and_drawn_openings():
    edges = table("edges.json.gz")
    rows = {key: row for key, row in table("ways.json.gz")["sides"]["rows"].items()
            if all(face.get("dir") in way_sides.SIDES and (face.get("window") or {}).get("at") for face in row["faces"].values())}
    head = side_pieces_file.read_header(PIECES)
    return rows, rooms_drawn(edges), {edge["key"]: edge for edge in edges["edges"]}, head["entrances"], set(head["edges"])


class WindowsMeetTheDrawnOpening(unittest.TestCase):
    def setUp(self):
        if not os.path.exists(PIECES):
            why = "not checked: no way face was compared with its drawn opening, there is no baked side_pieces.bin"
            print(why, file=sys.stderr)
            self.skipTest(why)

    def check(self, rows, faces_of, rooms, portals, drawn, pieces):
        off, unchecked, checked, bare = off_the_drawn_opening(rows, faces_of, rooms, portals, drawn, pieces)
        said = ("%d way faces compared with what is drawn, %d of them on a side with no entrance row (%s); not compared: %s"
                % (checked, sum(bare.values()), dict(bare), dict(unchecked)))
        print(said, file=sys.stderr)
        self.assertGreater(checked, 0, said)
        self.assertEqual({face: apart for face, apart in off.items() if face not in HAND_PLACES | set(STILL_APART)}, {}, said)

    def test_every_baked_way_window_is_on_the_opening_its_side_piece_draws(self):
        rows, rooms, portals, drawn, pieces = ways_and_drawn_openings()
        self.check(rows, {key: row["faces"] for key, row in rows.items()}, rooms, portals, drawn, pieces)

    def test_the_rule_puts_every_way_window_on_the_opening_its_side_piece_draws(self):
        rows, rooms, portals, drawn, pieces = ways_and_drawn_openings()
        self.check(rows, windows_by_the_rule(rows, rooms, portals), rooms, portals, drawn, pieces)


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
