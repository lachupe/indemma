"""Kit walls (FEAT.67 P2.2 S3.3 B1 a cave's rock, B2 buildings and dressed stone; bake/side_pieces/side_kits.py) as a frame's storey lays them, on synthetic maps:
rules any correct map satisfies. The open world keeps none but a building model's inside: tests/test_open_world_kits.py (FEAT.271 step 5).

    python3 -m unittest tests.test_side_kits
"""
import json
import inspect
import itertools
import math
import os
import struct
import unittest
from types import SimpleNamespace
from unittest import mock
import zlib
from itertools import pairwise

import numpy as np

from bake.room_rules import wall_kits  # noqa: E402
from bake.coarse_plan import plan_world as pw
from bake.shared import glb, grid, meet
from bake.shared import surface_rank
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_plan import side_stand as sstand
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_small
from tests import way_windows  # noqa: E402,F401  (FIX.793 S3: the fixtures state their windows)

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def ground_of(fn):
    """A Ground over cells -20..19 whose height at world (X, Y) is fn(X, Y)."""
    per, west, north, wide, deep = 8, -20, 19, 40, 40
    px = (np.arange(wide * per) + 0.5) / per + (west - 0.5)
    py = (north + 0.5) - (np.arange(deep * per) + 0.5) / per
    X, Y = np.meshgrid(px * CELL, py * CELL)
    return sp.Ground(fn(X, Y), west, north, wide, deep, per)


def room(x, y, terrain="FIELD", floor=10.0):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "region": "r", "floor": floor, "text": ""}


def face(family="natural", plain=True, built=True, palette="afab98", hewn=False):
    """A face as the edge bake writes it; its `pack` KitFace.face_pack()'s (natural rock: the cave kit)."""
    return {"family": family, "plain": plain, "built": built, "palette": palette, "saturation": 0.2, "hewn": hewn,
            "pack": sk.wall_kits.packs()["natural"] if family == "natural" else ""}


def closed(a, side, b="", dir_b="", **more):
    key = "%s:%s|%s" % (a, side, ("%s:%s" % (b, dir_b)) if b else "")
    return dict({"a": a, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "closed", "key": key, "closure_a": {"kind": "rock"}}, **more)


# A wall kit table as the edge bake writes it (KitFace.table()): the files are the installed ones.
JOINT_ROWS = 5
KIT_TABLE = {
    "dwarven_hall": {"base": "worked", "files": {"wall": "../house_parts/dwarven/wall", "wall_detail": "../house_parts/dwarven/wall", "corner": "../house_parts/dwarven/corner"},
                "variants": {"wall_detail": ["../house_parts/dwarven/wall-half-column", "../house_parts/dwarven/wall-niche", "../house_parts/dwarven/wall-band"]}, "share": 0.2 / 0.35,
                "own": [1.0, 1.0, 1.0]},
    "dwarven_hall_ruined": {"base": "worked", "files": {"wall": "../house_parts/dwarven/wall", "wall_detail": "../house_parts/dwarven/wall-ruined", "corner": "../house_parts/dwarven/corner"},
                       "variants": {"corner": ["../house_parts/dwarven/corner", "../house_parts/dwarven/corner", "../house_parts/dwarven/corner-broken"]}, "share": 1.0, "own": [1.0, 1.0, 1.0]},
    "rivendell_wall": {"base": "worked", "files": {"wall": "../house_parts/rivendell/bay-plain", "wall_detail": "../house_parts/rivendell/bay-window"}, "variants": {}, "share": 1.0,
                    "own": [1.0, 1.0, 1.0]},
}


def stone(cause="stone", kit="", look="", built=None, roofed=False):
    """A dressed stone face (KitFace.of(): `cause` building or stone) of worked stone. With neither kit nor look it is a stated dungeon's
    (`walls` "dungeon", FIX.793 S2b): KitFace.room_kit() gives every other worked face a kit or a look, and the bake lays no fallback."""
    face = {"cause": cause, "family": "worked", "plain": not kit and not look, "built": cause == "building" if built is None else built, "kit": kit,
            "face_kit": kit, "roofed": roofed, "look": look, "tint": [1.0, 1.0, 1.0], "palette": "", "saturation": -1.0, "hewn": False}
    if not kit and not look:
        face["walls"] = "dungeon"
        face["pack"] = sk.wall_kits.packs()["worked"]      # KitFace.face_pack(): a stated dungeon's
    return face


def stone_rows(file, heights):
    path = os.path.join(HERE, "assets", file + ".glb")
    with open(path, "rb") as handle:
        doc = glb.container_json(handle, os.path.getsize(path))
        handle.seek(0)
        triangles = glb.corners(doc, glb.binary_chunk(handle.read()), sk._first_mesh(doc))
    a = triangles.reshape(-1, 3)
    b = triangles[:, [1, 2, 0]].reshape(-1, 3)
    rows = []
    for y in heights:
        cut = (a[:, 1] - y) * (b[:, 1] - y) < 0.0
        x = a[cut, 0] + (b[cut, 0] - a[cut, 0]) * (y - a[cut, 1]) / (b[cut, 1] - a[cut, 1])
        rows.append((x.min(), x.max()) if len(x) else (np.nan, np.nan))
    return np.array(rows)


def open_joint(panels, g, heights):
    dx, dy = np.subtract(g.xy(1.0, 0.0), g.xy(0.0, 0.0))
    spans = []
    for p in sorted(panels, key=lambda p: p.u):
        file, _, copy = p.mesh[4:].partition(":")
        width = sk.bounds(file)[0]
        rows = stone_rows(file, heights)
        broken = np.nonzero(rows[:, 1] - rows[:, 0] < sk.BODY_SPAN * width)[0]
        rows[broken[0] if len(broken) else len(rows):] = np.nan
        rows = rows * (2.0 * p.wr / width)
        rows = rows if copy != "m" else -rows[:, ::-1]
        ahead = math.cos(p.yaw) * dx + math.sin(p.yaw) * dy > 0.0
        spans.append(p.u + (rows if ahead else -rows[:, ::-1]))
    widest = 0.0
    for one, other in itertools.pairwise(spans):
        strip = np.lib.stride_tricks.sliding_window_view(np.nan_to_num(other[:, 0] - one[:, 1], nan=0.0), JOINT_ROWS)
        widest = max(widest, float(strip.min(axis=1).max()))
    return widest


def dressed(kit):
    return dict(stone("building", kit), look=["", -1.0, "", [1.0, 1.0, 1.0]], bare=False, under_rock=False)


def installed_kits():
    with open(os.path.join(HERE, "data", "props", "wall_kits.json"), encoding="utf-8") as handle:
        kits = json.load(handle)["kits"]
    for kit in sorted(kits):
        files = kits[kit].get("files") or {}
        if not str(files.get("wall", "")).startswith("../house_parts/"):
            continue
        pieces = {"wall": files["wall"], "wall_detail": files.get("wall_detail", files["wall"]), **{k: files[k] for k in ("corner", "wall_half") if k in files}}
        variants = {k: v for k, v in (kits[kit].get("variants") or {}).items() if k in pieces}
        yield kit, {"edges": [], "kit_table": {kit: {"base": "worked", "files": pieces, "variants": variants, "share": 1.0, "own": [1.0, 1.0, 1.0]}}}


def house_map(kit="dwarven_hall", look=""):
    """A house (h, INDOORS) of one cell in a field (f) west of it, with its other three sides walled to nobody: four kit sides meeting at four
    corners. The field's other sides are closed with no facts."""
    rooms = {"f": room(0, 0), "h": room(1, 0, "INDOORS")}
    house = dict(stone("building", kit, look), roofed=True)
    edges = [closed("f", "east", "h", "west", kit_a=stone(), kit_b=house, side_kit=kit)]
    edges += [closed("h", s, kit_a=house, side_kit=kit, outside_kit=kit) for s in ("north", "east", "south")]
    edges += [closed("f", s) for s in ("north", "west", "south")]
    return rooms, edges


def cave_map(kit_b=None, cave_floor=10.0):
    """A field (f) beside a cave (c) on the land: their shared side carries the kit facts, the rest of their sides are closed with none."""
    rooms = {"f": room(0, 0), "c": room(1, 0, "CAVERN", cave_floor)}
    edges = [closed("f", "east", "c", "west", kit_a=face(built=False), kit_b=kit_b if kit_b is not None else face())]
    edges += [closed(r, s) for r in rooms for s in ("north", "south")] + [closed("f", "west"), closed("c", "east", kit_a=face())]
    return rooms, edges


def laid(rooms, edges, ground):
    world = pw.make_world(rooms)
    world["plates"] = {}
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    return composed, sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)


class NoRoomKeeps(unittest.TestCase):
    """FIX.799 E4: no side is held for "the room's own builders" (the client stood down for those: drawn by nobody); the bake lays it."""

    def test_a_closed_kit_client_side_the_kit_lays_is_its_own_kit_wall(self):
        rooms, edges = house_map()
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        key = "h:north|"
        doc = {"sides": dict(composed["sides"], **{key: {"reason": "kit_client", "same_as": "elsewhere:north|"}}), "runs": composed["runs"]}     # a twin's record of a side another drawer holds (102652 S)
        result = sp.run(world, edges, doc, ground_of(lambda X, Y: 10.0 + 0.0 * X))
        self.assertEqual(result["sides"][key].get("blocker"), sk.KIT)
        self.assertTrue(result["pieces"].get(key))

    def test_a_kit_wall_lays_round_a_ceded_part_by_its_modules_centres(self):
        class M:
            def __init__(self, u):
                self.u, self.ar = u, 2.0
        ps = [M(2.0), M(6.0), M(10.0)]
        self.assertEqual([p.u for p in sp.off_centres(ps, [(5.0, 12.0)])], [2.0])     # FIX.793 S4b: a module goes when its centre lies in the span
        self.assertEqual([p.u for p in sp.off_centres(ps, [(3.0, 5.0)])], [2.0, 6.0, 10.0])     # one overlap test only: its reach does not count
        self.assertIs(sp.off_centres(ps, None), ps)

    def test_a_plates_course_is_laid(self):
        rooms, edges = border_room()
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        key = next(k for k, r in composed["sides"].items() if "blocker" in r)
        doc = {"sides": dict(composed["sides"], **{key: dict(composed["sides"][key], plate=True)}), "runs": composed["runs"]}
        result = sp.run(world, edges, doc, ground_of(lambda X, Y: 10.0 + 0.0 * X))
        self.assertTrue(result["pieces"].get(key))
        self.assertNotIn(key, result["held"])


def border_room():
    rooms = {"f": room(0, 0)}
    return rooms, [closed("f", s) for s in ("north", "east", "south", "west")]


class Choice(unittest.TestCase):
    def test_every_face_plain_and_on_the_land_lays_the_kit(self):
        world = {"rooms": {"f": room(0, 0), "c": room(1, 0)}}
        e = closed("f", "east", "c", "west", kit_a=face(), kit_b=face())
        self.assertEqual(sk.decide(world, e), "lay")
        self.assertEqual(sk.decide(world, closed("c", "east", kit_a=face())), "lay")       # nobody across: the wall alone

    def test_a_face_without_facts_leaves_the_edge_to_the_room(self):
        world = {"rooms": {"f": room(0, 0), "c": room(1, 0)}}
        self.assertEqual(sk.decide(world, closed("f", "east", "c", "west", kit_a=face(), kit_b=face(plain=False))), "lay")    # B2: a kit or look too
        self.assertEqual(sk.decide(world, closed("f", "east", "c", "west", kit_a=face())), "client")
        self.assertEqual(sk.decide(world, closed("f", "east", "x", "west", kit_a=face(), kit_b=face())), "client")    # x is off the land
        self.assertIsNone(sk.decide(world, closed("f", "east", "c", "west")))

    def test_a_stone_side_is_the_buildings_wall_or_between_open_rooms_a_field_wall(self):
        world = {"rooms": {"f": room(0, 0), "h": room(1, 0, "INDOORS"), "g": room(0, 1)}}
        self.assertEqual(sk.decide(world, closed("f", "east", "h", "west", kit_a=stone(), kit_b=stone("building"))), "lay")
        self.assertEqual(sk.decide(world, closed("h", "east", kit_a=stone("building"))), "lay")             # a house's wall with nobody across
        self.assertEqual(sk.decide(world, closed("f", "north", "g", "south", kit_a=stone(), kit_b=stone())), "field")     # Q2
        self.assertEqual(sk.decide(world, closed("f", "west", kit_a=stone())), "field")
        self.assertIsNone(sk.decide(world, closed("f", "north", "g", "south", kit_a=stone())))           # the other face's room keeps its own


    def test_an_indoors_room_under_the_sky_has_a_field_wall_unless_it_stands_over_another(self):
        # S4 B5: KitFace gives an outdoors() room's stone side cause "stone" (no building's); the field wall stands only where a course can
        world = {"rooms": {"f": room(0, 0), "d": room(1, 0, "INDOORS"), "t": dict(room(0, 1, "INDOORS"), deck=2)}}
        self.assertEqual(sk.decide(world, closed("f", "east", "d", "west", kit_a=stone(), kit_b=stone(built=False), outdoors_b=True)), "field")
        self.assertEqual(sk.decide(world, closed("d", "east", kit_a=stone(built=False), outdoors_a=True)), "field")
        self.assertEqual(sk.decide(world, closed("t", "north", kit_a=stone(built=False), outdoors_a=True)), "lay")       # a tower's top: its wall
        self.assertEqual(sk.decide(world, closed("d", "south", kit_a=stone(built=False), outdoors_a=True, coarse="forest:1")), "lay")   # under a body


class Lone(unittest.TestCase):
    def test_one_full_faced_room_is_laid_alone(self):
        world = {"rooms": {"f": room(0, 0), "c": room(1, 0)}}
        one = sk.lone_face(world, closed("f", "east", "c", "west", kit_b=face()))
        self.assertEqual((one["key"], one["a"], one["dir_a"], one["edge"]), ("f:east|c:west", "c", "west", "f:east|c:west"))
        self.assertNotIn("b", one)
        self.assertEqual(sk.lone_face(world, closed("c", "east", "x", "west", kit_a=face(), kit_b=face()))["key"], "c:east|")   # x: another storey or frame

    def test_no_lone_wall_where_both_full_faces_have_facts_none_has_or_the_face_is_stone(self):
        world = {"rooms": {"f": room(0, 0), "c": room(1, 0)}}
        self.assertIsNone(sk.lone_face(world, closed("f", "east", "c", "west", kit_a=face(), kit_b=face())))
        self.assertIsNone(sk.lone_face(world, closed("f", "east", "c", "west")))
        self.assertIsNone(sk.lone_face(world, closed("f", "east", "c", "west", kit_b=stone())))
        self.assertIsNone(sk.lone_face(world, closed("c", "east", kit_a=face())))            # nobody across: decide() lays it already


    def test_a_way_is_laid_alone_only_onto_a_full_room_on_its_line(self):
        # S4b B11: a door onto an open room keeps its doorway in the faced room's wall; to a room of another storey or frame, or off the line, the rooms'
        world = {"rooms": {"f": room(0, 0), "c": room(1, 0), "far": room(3, 2)}}
        way = closed("f", "east", "c", "west", kit_b=face(), kind="opening", doorway={"piece": "gate", "file": "dungeonkit/gate"}, door={})
        self.assertIsNone(sk.lone_face(world, way))
        one = sk.lone_face(world, way, way=True)
        self.assertEqual((one["key"], one["a"], one["doorway"]["piece"]), ("f:east|c:west", "c", "gate"))
        self.assertIsNone(sk.lone_face(world, dict(way, b="x"), way=True))
        self.assertIsNone(sk.lone_face(world, dict(way, b="far", key="far|c:west"), way=True))

    def copied(self, low=-1.0, letters="kkkk", across=None, look=None, wide=1.0, line=-1.0, **more):
        """The key lone_face() lays for room "c" on storey 0, whose south face wears the look of "u", a room of the storey below with its floor
        at `low` from room c's; None where it lays nothing."""
        rows = {"c": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "---k", "open", "ROAD"],
                "u": [0.0, line, wide, 1.0, -1, low + grid.LEVEL_HEIGHT, 1.0, letters, "roofed", "INDOORS"]}
        edge = closed("c", "south", "u", "north", kit_a=dict(face(), of="u") if look is None else look, kit_b=face() if across is None else across, **more)
        one = sk.lone_face({"rooms": {"c": room(0, 0)}, "frame_rows": rows}, edge)
        return one and one["key"]

    def test_a_copied_look_is_not_laid_again_over_the_wall_it_is_copied_from(self):
        self.assertIsNone(self.copied())

    def test_a_side_is_never_left_open_for_a_wall_that_does_not_close_it(self):
        self.assertEqual(self.copied(look=face()), "c:south|")
        self.assertEqual(self.copied(low=-3.0), "c:south|")
        self.assertEqual(self.copied(low=0.5), "c:south|")
        self.assertEqual(self.copied(letters="k-kk"), "c:south|")
        self.assertEqual(self.copied(wide=0.5), "c:south|")
        self.assertEqual(self.copied(across={}), "c:south|")
        self.assertEqual(self.copied(across=dict(face(), of="c")), "c:south|")
        self.assertEqual(self.copied(across=dict(face(), low="run")), "c:south|")

    def test_the_wall_a_look_is_copied_from_stands_on_its_line_and_covers_it_within_the_shared_limit(self):
        inside, outside = meet.RECT_EPSILON * 0.9, meet.RECT_EPSILON * 1.5
        for sign in (-1, 1):
            self.assertIsNone(self.copied(line=-1.0 + sign * inside), sign)
            self.assertEqual(self.copied(line=-1.0 + sign * outside), "c:south|", sign)
        self.assertIsNone(self.copied(wide=1.0 - inside))
        self.assertEqual(self.copied(wide=1.0 - outside), "c:south|")


class CutPiece(unittest.TestCase):
    def test_a_cut_piece_keeps_the_models_own_size_in_what_is_left(self):
        with mock.patch.object(sk, "box", return_value=([-2.0, 0.5, -0.6], [3.0, 4.5, 0.7])), mock.patch.dict(sk.PROPS, {"props/a/Wall": 2.0}):
            name = sk.cut_name("props/a/Wall", (3.0, 1.25))
            facts = sk.table([name])["meshes"][name]
            lo, hi = sk.cut_box("props/a/Wall", sk.cut_of(name.split(":", 2)[2]))
        self.assertEqual((lo, hi), ((-1.5, 0.0, -0.6), (1.5, 2.75, 0.7)))
        self.assertEqual((facts["width"], facts["height"], facts["cut"], facts["depth"]), (3.0, 2.75, 1.25, 2.0))
        self.assertIsNone(sk.cut_of(sk.LINED))


class Laid(unittest.TestCase):
    def test_a_kit_side_is_four_modules_each_lined_on_its_other_face_and_no_land_course(self):
        composed, result = laid(*cave_map(), ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        key = "f:east|c:west"
        self.assertEqual(composed["sides"][key]["blocker"], sk.KIT)
        walls = [p for p in result["pieces"][key] if p.role == "kit_wall"]
        self.assertEqual(len(walls), 4)
        self.assertTrue(all(p.mesh.startswith("kit:house_parts/dwarven/cave-") for p in result["pieces"][key]))
        by_place = {}
        for p in walls + [p for p in result["pieces"][key] if p.role == sk.LINING]:
            by_place.setdefault((round(p.x, 3), round(p.y, 3)), []).append(p)
        self.assertEqual(len(by_place), 4)
        for pair in by_place.values():
            self.assertEqual(sorted(p.role for p in pair), sorted((sk.KIT, sk.LINING)))
            turn = (pair[0].yaw - pair[1].yaw) % (2 * math.pi)
            self.assertAlmostEqual(abs(turn - math.pi), 0.0, delta=0.06)
            self.assertLessEqual(max(abs(p.v) for p in pair), sk.SEAM_STEP + 1e-9)
        self.assertGreaterEqual(sum(2 * p.ar for p in walls), CELL)
        for rule in ("T0", "T1", "T3", "T9", "T10"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_a_face_with_no_facts_across_a_kit_wall_gets_the_wall_alone(self):
        # S4 B2: the faced room's wall, its outer face plain, closes both sides; where the room across is drawn smaller than its cell (FEAT.210)
        # the wall is the faced room's face alone and the small room keeps its own side
        rooms, edges = cave_map()
        edges[0] = closed("f", "east", "c", "west", kit_b=face())
        flat = ground_of(lambda X, Y: np.full(X.shape, 10.0))
        composed, result = laid(rooms, edges, flat)
        self.assertEqual(composed["sides"]["f:east|c:west"].get("reason"), "kit_client")
        walls = [p for p in result["pieces"]["f:east|c:west"] if p.role == "kit_wall"]
        self.assertEqual(len(walls), 4)
        self.assertEqual(len([p for p in result["pieces"]["f:east|c:west"] if p.role == sk.LINING]), 4)
        self.assertTrue(all(p.role in sk.ROLES for p in result["pieces"]["f:east|c:west"]))
        self.assertEqual(result["lone"], {"f:east|c:west": "f:east|c:west"})
        for rule in ("T0", "T1", "T3", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_seeded_the_same_every_bake(self):
        g = ground_of(lambda X, Y: np.full(X.shape, 10.0))
        one = [(p.mesh, p.yaw, p.ar, p.h, p.tint) for p in laid(*cave_map(), g)[1]["pieces"]["f:east|c:west"]]
        two = [(p.mesh, p.yaw, p.ar, p.h, p.tint) for p in laid(*cave_map(), g)[1]["pieces"]["f:east|c:west"]]
        self.assertEqual(one, two)

    def test_every_kit_mesh_has_its_file_and_mirrors_are_named(self):
        _, result = laid(*cave_map(), ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        ps = [p for v in result["pieces"].values() for p in v]
        table = sk.table(sk.names(ps))
        for name, facts in table["meshes"].items():
            path = os.path.join(HERE, facts["path"][len("res://"):])
            self.assertTrue(os.path.exists(path), path)
            self.assertEqual(facts["mirror"], name.endswith(":m"))
        self.assertTrue(all(p.ar > 0 and p.h > 0 for p in ps))      # never a negative scale: the mirror is a mesh of its own

    def test_every_kit_row_names_a_look_or_a_file(self):
        """FIX.554: a parapet on a wall look (side_kits.parapet(), "kit:look/<look>/wall:box") is a box of the look's piece: its row carries the
        look and piece, never a .glb of the look (none exists: SideKitDraw drew nothing there); a kit file's box keeps its file."""
        rows = sk.table(["kit:look/timber/wall:box", "kit:look/timber/wall", "kit:%s/%s:box" % (sk.wall_kits.packs()["worked"], sk.WALL)])["meshes"]
        box = rows["kit:look/timber/wall:box"]
        self.assertEqual((box["path"], box.get("look"), box.get("piece"), box[sk.BOX]), ("", "timber", "wall", True))
        self.assertEqual(rows["kit:look/timber/wall"]["path"], "")
        for name, row in rows.items():
            self.assertTrue(row.get("look") or (row["path"] and not row["path"].startswith(sk.ROOT % sk.LOOK)), name)

    def test_the_file_carries_the_kits_table_and_kit_roles(self):
        _, result = laid(*cave_map(), ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        raw = sp.encode(result)
        body = zlib.decompress(raw[1:]) if raw[:1] == b"D" else __import__("compression.zstd").zstd.decompress(raw[1:])
        head = json.loads(body[8:8 + struct.unpack("<I", body[4:8])[0]])
        self.assertTrue(set(head["kits"]["meshes"]) <= set(head["meshes"]))
        self.assertEqual(head["meshes"][:len(sp.MESHES)], sp.MESHES)
        self.assertIn("kit_wall", head["roles"])


def covered(ps, length):
    """The longest stretch of [0, length] the pieces' footprints along the side leave open."""
    spans = sorted((p.u - p.ar, p.u + p.ar) for p in ps)
    gap, reach = 0.0, 0.0
    for lo, hi in spans:
        gap, reach = max(gap, lo - reach), max(reach, hi)
    return max(gap, length - reach)


class LoneWallBesideHigherLand(unittest.TestCase):

    def setUp(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})
        self.addCleanup(sk.use, {"edges": []})

    def lay(self, rise, **north):
        rooms = {"h": room(0, 0, "INDOORS")}
        face = stone("building", "dwarven_hall", built=False)
        edges = [closed("h", s, kit_a=face, side_kit="dwarven_hall", outside_kit="dwarven_hall", **(north if s == "north" else {}))
                 for s in ("north", "east", "south", "west")]
        _, result = laid(rooms, edges, ground_of(lambda X, Y: np.where(Y > CELL * 0.5, 10.0 + rise, 10.0)))
        return result["pieces"]["h:north|"]

    def test_the_wall_and_its_posts_stand_on_the_rooms_floor(self):
        for rise in (0.0, 1.0, 3.0, 8.0):
            for name, way in (("closed", {}), ("doorway", {"kind": "opening", "doorway": {"piece": "gate", "file": "dungeonkit/gate"}, "door": {}})):
                with self.subTest(rise=rise, side=name):
                    feet, ps = {}, self.lay(rise, **way)
                    crowns = [p.z + p.h - sk.TIER_SINK - 1e-3 for p in ps if p.mesh == "kit:dungeonkit/gate"]
                    self.assertEqual(len(crowns), len(way) and 1)
                    for p in ps:
                        if p.role == "kit_door" and p.z >= crowns[0]:
                            continue
                        at = (p.role, round(p.u, 1), round(p.x, 1), round(p.y, 1))
                        feet[at] = min(p.z, feet.get(at, p.z))
                    self.assertIn("kit_wall", {at[0] for at in feet})
                    self.assertEqual({at: round(z, 2) for at, z in feet.items() if z > 10.02}, {})

    def test_a_wall_over_lower_land_stands_on_the_rooms_floor(self):
        for drop in (1.0, 3.0, 8.0):
            with self.subTest(drop=drop):
                spans = {}
                for p in self.lay(-drop):
                    if p.role == "kit_wall":
                        spans.setdefault(round(p.u, 1), []).append((round(p.z, 2), round(p.z + p.h, 2)))
                self.assertTrue(spans)
                for u, at in spans.items():
                    self.assertTrue(10.0 - drop - 0.02 <= min(at)[0] <= 10.02, (u, at))
                    self.assertGreaterEqual(max(top for _, top in at), 14.0, (u, at))

    def test_where_a_segment_stands_in_front_of_the_next_the_step_between_them_is_closed(self):
        rooms = {"h": room(0, 0, "INDOORS")}
        face = stone("building", "dwarven_hall", built=False)
        edges = [closed("h", s, kit_a=face, side_kit="dwarven_hall", outside_kit="dwarven_hall") for s in ("north", "east", "south", "west")]
        _, result = laid(rooms, edges, ground_of(lambda X, Y: np.where((Y > CELL * 0.5) & (X > CELL * 0.2), 7.0, 10.0)))
        walls = [p for p in result["pieces"]["h:north|"] if p.role == "kit_wall"]
        along = [p for p in walls if abs(math.sin(p.yaw)) < 0.2]
        cross = [p for p in walls if abs(math.cos(p.yaw)) < 0.2]
        steps = 0
        for a, b in itertools.product(along, along):
            if abs(a.v) < 0.5 < abs(b.v) and abs(abs(a.u - b.u) - (a.ar + b.ar)) < 0.5:
                steps += 1
                joint = (a.u + b.u) / 2.0
                low, high = max(a.z, b.z), min(a.z + a.h, b.z + b.h)
                closing = [p for p in cross if abs(p.u - joint) < 0.5 and p.z <= low + 0.01 and p.z + p.h >= high - 0.01]
                self.assertTrue(closing, (joint, low, high))
                self.assertLessEqual(min(p.v - p.ar for p in closing), min(a.v, b.v))
                self.assertGreaterEqual(max(p.v + p.ar for p in closing), max(a.v, b.v))
        self.assertTrue(steps)

    def test_a_step_that_seating_opens_between_two_segments_is_closed(self):
        rooms = {"h": room(0, 0, "INDOORS")}
        face = stone("building", "dwarven_hall", built=False)
        _, result = laid(rooms, [closed("h", "north", kit_a=face, side_kit="dwarven_hall", outside_kit="dwarven_hall")], ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        g = result["geos"]["h:north|"]
        file = next(p.mesh for p in result["pieces"]["h:north|"] if p.role == sk.KIT)[len("kit:"):].removesuffix(":m")

        def module(u, v, foot, tall, lifted):
            p = sk.piece(sp, g, sk.mesh_name(file), sk.KIT, u, v, 4.0, tall, 0.0, 0, 1, foot, lifted, 1.0)
            p.held_up = lifted
            return p

        class Flat:
            def of(self, key):
                return self

            def at(self, X, Y):
                return np.zeros(np.shape(X))
        left = [module(2.0, 0.0, 0.0, 4.0, False), module(2.0, -1.0, 1.1, 5.0, True)]
        right = [module(6.0, 0.0, 0.0, 4.0, False), module(6.0, -1.0, 1.95, 5.0, True)]
        pieces = {"k": left + right + sk.returns(sp, g, [(0.0, 4.0, left, file), (4.0, 8.0, right, file)])}
        sk.seat(pieces, Flat())
        made = [p for p in pieces["k"] if p not in left + right]
        self.assertEqual([(round(p.u, 2), round(p.z, 2), round(p.z + p.h, 2)) for p in made], [(4.0, 1.45, 1.95)])

    def test_beside_a_higher_room_with_no_wall_of_its_own_it_stands_on_both_floors(self):
        rooms = {"h": room(0, 0, "INDOORS"), "n": room(0, 1)}
        face = stone("building", "dwarven_hall", built=True)
        for rise in (1.0, 3.2, 8.0):
            with self.subTest(rise=rise):
                rooms["n"]["floor"] = 10.0 + rise
                edges = [closed("h", "north", "n", "south", kit_a=face, side_kit="dwarven_hall", outside_kit="dwarven_hall")]
                edges += [closed("h", s, kit_a=face, side_kit="dwarven_hall", outside_kit="dwarven_hall") for s in ("east", "south", "west")]
                _, result = laid(rooms, edges, ground_of(lambda X, Y, rise=rise: np.where(Y > CELL * 0.5, 10.0 + rise, 10.0)))
                spans = {}
                for p in result["pieces"]["h:north|n:south"]:
                    if p.role == "kit_wall":
                        spans.setdefault(round(p.u, 1), []).append((round(p.z, 2), round(p.z + p.h, 2)))
                self.assertTrue(spans)
                for u, at in spans.items():
                    self.assertLessEqual(min(at)[0], 10.02, (u, at))
                    self.assertGreaterEqual(max(top for _, top in at), 10.0 + rise + 0.9, (u, at))

    def test_under_a_higher_house_the_street_wall_is_whole_from_the_street_floor(self):
        rooms = {"h": room(0, 0, "CITY"), "n": room(0, 1, "INDOORS")}
        street = stone("building", "dwarven_hall", built=True)
        for rise in (3.2, 5.8, 6.8):
            with self.subTest(rise=rise):
                rooms["n"]["floor"] = 10.0 + rise
                edges = [closed("h", "north", "n", "south", kit_a=street, kit_b=dict(street, roofed=True), side_kit="dwarven_hall")]
                edges += [closed("h", s, kit_a=street, side_kit="dwarven_hall", outside_kit="dwarven_hall") for s in ("east", "south", "west")]
                _, result = laid(rooms, edges, ground_of(lambda X, Y, rise=rise: np.where(Y > CELL * 0.5, 10.0 + rise, 10.0)))
                spans = {}
                for p in result["pieces"]["h:north|n:south"]:
                    if p.role == "kit_wall":
                        spans.setdefault(round(p.u, 1), []).append((round(p.z, 2), round(p.z + p.h, 2)))
                self.assertTrue(spans)
                for u, at in spans.items():
                    reach = 10.0
                    for foot, top in sorted(at):
                        self.assertLessEqual(foot, reach + 0.02, (u, at))
                        reach = max(reach, top)
                    self.assertGreaterEqual(reach, 10.0 + rise + 0.9, (u, at))


class UnderRock(unittest.TestCase):
    def test_no_window_panel_under_the_rock_but_the_kits_solid_wall(self):
        # Block B2 rule c (MAPEDIT.1289, 13399 Hall of Celebration): a house kit under the rock lays its solid panel, never a window
        plain, window, ruined, empty = ("../house_parts/rivendell/" + name for name in ("bay-plain", "bay-window", "ruin-wall", "ruin-wall-window"))
        row = {"base": "worked", "files": {"wall": plain, "wall_detail": window}, "variants": {}}
        ruin = {"base": "worked", "files": {"wall": ruined}, "variants": {"wall_detail": [empty]}}
        self.assertEqual(sk.solid_panel(row, window, True), plain)
        self.assertEqual(sk.solid_panel(row, window, False), window)
        self.assertEqual(sk.solid_panel(ruin, empty, True), ruined)
        for kit in (row, ruin):
            self.assertNotIn(kit["files"]["wall"], wall_kits.windows())            # every kit with a window panel has a solid one
        sk.use({"edges": [], "kit_table": {"rivendell_wall": row}})
        try:
            face = {"look": ["", -1.0, "", [1.0, 1.0, 1.0]], "kit": "rivendell_wall", "under_rock": True, "family": "worked"}
            files = {sk.file_of(sk.DETAIL, face, "k", "a", i) for i in range(20)}
            self.assertEqual(files, {wall_kits.kit_file("../house_parts/rivendell/bay-plain")})
        finally:
            sk.use({"edges": []})



class Spurs(unittest.TestCase):
    """A natural wall's spurs stand at the joins four units either side of its middle, never past the side's own ends."""

    def spurs(self, length):
        found = []
        for i in range(40):
            g = SimpleNamespace(key="rest:west/%d#0" % i, L=length, xy=lambda u, v: (u, v), uv=lambda x, y: (x, y))
            with mock.patch.object(sk, "piece", side_effect=lambda P, g, mesh, role, u, *more: u):
                found += sk.seams(None, g, ground_of(lambda x, y: x * 0.0), {0: None, 1: None}, None, {"a": "orc_rock"})
        return found

    def test_a_side_too_short_to_reach_a_join_has_none(self):
        self.assertEqual(self.spurs(3.0), [])

    def test_a_whole_side_keeps_both_joins(self):
        self.assertEqual(set(self.spurs(12.0)), {2.0, 10.0})


class RockBehind(unittest.TestCase):
    """FIX.816 (the user, 2026-12-03: "hewn-35 seems to have double walls"): under the rock a wall with nobody across is its room's one block;
    its outer face lays no module, since nothing but rock looks at it. Under the sky the outer face stays (the land looks at it)."""
    def setUp(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def lay(self, underground):
        rooms, edges = house_map()
        world = pw.make_world(rooms)
        world["plates"] = {}
        world["underground"] = frozenset(underground)
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        return sp.run(world, edges, doc, ground_of(lambda X, Y: np.full(X.shape, 10.0)))

    def faces_laid(self, result, key):
        yaws = {round(p.yaw % (2 * math.pi), 2) for p in result["pieces"][key] if p.role in (sk.KIT, sk.LINING)}
        return len(yaws)

    def test_under_the_rock_a_lone_wall_is_one_face(self):
        for key in ("h:north|", "h:east|", "h:south|"):
            self.assertEqual(self.faces_laid(self.lay({"h"}), key), 1, key)

    def test_under_the_sky_a_lone_wall_keeps_its_outer_face(self):
        self.assertEqual(self.faces_laid(self.lay(()), "h:north|"), 2)

    def test_two_rooms_wall_under_the_rock_keeps_both_faces(self):
        self.assertEqual(self.faces_laid(self.lay({"h", "f"}), "f:east|h:west"), 2)

class NoFallbackKit(unittest.TestCase):
    """T2 (FIX.793 S2b): a worked face's file is its kit's, its look's or a stated dungeon's; one with none stops the bake (no dungeon kit by
    default). Natural rock keeps the cave kit, its own."""
    PLAIN = ["", -1.0, "", [1.0, 1.0, 1.0]]

    def test_a_worked_face_with_no_kit_look_or_stated_dungeon_stops_the_bake(self):
        with self.assertRaises(sk.NoKit):
            sk.file_of(sk.WALL, {"look": self.PLAIN, "kit": "", "family": "worked"}, "a:east|", "a", 0)

    def test_a_stated_dungeon_is_hewn_and_rock_is_the_cave_wall(self):
        # the face's pack as the edge bake writes it (KitFace.face_pack(), r8a)
        self.assertTrue(sk.file_of(sk.WALL, {"look": self.PLAIN, "kit": "", "walls": "dungeon", "pack": sk.wall_kits.packs()["worked"], "family": "worked"}, "k", "a", 0).startswith("house_parts/hewn/"))
        self.assertTrue(sk.file_of(sk.WALL, {"look": self.PLAIN, "kit": "", "family": "natural"}, "k", "a", 0).startswith("house_parts/dwarven/cave-"))
        # a rock face on a side laid worked (a house cut into a cave) is its own rock, not the hewn wall
        self.assertTrue(sk.file_of(sk.WALL, {"look": self.PLAIN, "kit": "", "family": "natural", "pack": sk.wall_kits.packs()["natural"]}, "k", "b", 0).startswith("house_parts/dwarven/cave-"))

    def test_a_look_only_walls_outer_face_wears_the_look_outside_too(self):
        world, edges = house_map(kit="", look="timber")
        lone = next(e for e in edges if e["key"] == "h:north|")
        lone = dict(lone)
        lone.pop("outside_kit", None)
        rec = sk.record({"rooms": world, "underground": ()}, lone)
        self.assertEqual(rec["faces"]["b"]["look"][2], "timber")
        self.assertTrue(sk.file_of(sk.WALL, rec["faces"]["b"], lone["key"], "b", 0).startswith(sk.LOOK + "timber/"))


class Buildings(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def flat(self, rooms_edges):
        return laid(*rooms_edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))

    def test_a_house_wall_is_back_to_back_pairs_in_its_kit_and_no_land_course(self):
        composed, result = self.flat(house_map())
        key = "f:east|h:west"
        self.assertEqual(composed["sides"][key]["blocker"], sk.KIT)
        ps = result["pieces"][key]
        self.assertTrue(ps and all(p.role in sk.ROLES for p in ps))             # a building face lays no land course
        walls = [p for p in ps if p.role in (sk.KIT, sk.LINING)]
        by_place = {}
        for p in walls:
            by_place.setdefault((round(p.x, 3), round(p.y, 3)), []).append(p)
        self.assertEqual(len(by_place), 4)
        for pair in by_place.values():
            self.assertEqual(sorted(p.role for p in pair), sorted((sk.KIT, sk.LINING)))
            self.assertAlmostEqual(abs((pair[0].yaw - pair[1].yaw) % (2 * math.pi) - math.pi), 0.0, delta=1e-6)
        face = math.atan2(1.0, 0.0)
        house = [p for p in walls if abs((p.yaw - face) % (2 * math.pi) - math.pi) < 1e-6]
        self.assertTrue(house and all(p.mesh.startswith("kit:house_parts/dwarven/") and p.role == sk.KIT for p in house))
        field = [p for p in walls if p not in house]
        self.assertTrue(all(p.mesh.startswith("kit:house_parts/hewn/") and p.mesh.endswith(":" + sk.LINED) and p.role == sk.LINING for p in field))
        row = sk.table(sk.names(field))["meshes"][field[0].mesh]
        self.assertEqual((row["depth"], row[sk.FLAT]), (1.0, round(sk.LINING_DEPTH / sk.depth_of(field[0].mesh[4:].split(":")[0]), 4)))
        for rule in ("T0", "T1", "T3", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_the_stone_of_a_kits_neighbouring_panels_meets(self):
        heights = np.arange(0.105, 3.4, 0.0125)
        looked = set()
        for kit, table in installed_kits():
            sk.use(table)
            _, result = self.flat(house_map(kit))
            for key, ps in result["pieces"].items():
                for role in (sk.KIT, sk.LINING):
                    panels = [p for p in ps if p.role == role and p.mesh.startswith(("kit:wallkits/", "kit:house_parts/"))]
                    if len(panels) > 1:
                        looked.add(kit)
                        with self.subTest(kit=kit, side=key, role=role):
                            self.assertLess(open_joint(panels, result["geos"][key], heights), 0.005)
        self.assertLessEqual({"dwarven_hall", "orc_stone", "old_stone", "bree_stone_blind", "rivendell_house"}, looked)

    def test_no_panel_stands_in_one_plane_with_the_next_of_its_course(self):
        for kit, table in installed_kits():
            sk.use(table)
            _, result = self.flat(house_map(kit))
            for key, ps in result["pieces"].items():
                for role in (sk.KIT, sk.LINING):
                    panels = sorted((p for p in ps if p.role == role and p.mesh.startswith(("kit:wallkits/", "kit:house_parts/"))), key=lambda p: p.u)
                    for one, other in itertools.pairwise(panels):
                        with self.subTest(kit=kit, side=key, role=role):
                            self.assertGreaterEqual(abs(one.v - other.v), sk.SEAM_STEP - 1e-6)

    def test_a_side_holds_the_number_of_panels_that_stretches_them_least(self):
        for kit, table in installed_kits():
            sk.use(table)
            rec = {"faces": {"a": dressed(kit)}}
            share = sk.stone_share(rec, "h:north|")
            for length in (6.0, 7.0, 10.7, 16.0, 22.63, 24.0, 48.0):
                with self.subTest(kit=kit, length=length):
                    held = sum(1 if module == sk.HALF else 2 for _, module, _ in sk.gapped_slots(length, (), share))
                    natural = sk.GAP_STEP * share
                    self.assertLessEqual(abs(length / natural - held), 0.5 + 1e-6)

    def test_a_whole_wall_stands_once_a_slot(self):
        # FIX.793 S1 (T1): a kit whose wall is a WHOLE model (WallKitRule.whole_file(): the desolation runs) lays it once a slot, at its full depth,
        # never mirrored, and the other face lays no panel inside it (An Old Barn 15929 west stood two ruin runs at each of its 4 slots)
        run = "../props/meshy-desolation-models/Ruin_Wall_Mannish_Run"
        sk.use({"edges": [], "kit_table": dict(KIT_TABLE, mannish_ruined={"base": "worked", "files": {"wall": run, "wall_detail": run},
                                                                          "variants": {}, "share": 1.0, "own": [1.0, 1.0, 1.0], "whole": ["wall", "wall_detail"]})})
        composed, result = self.flat(house_map("mannish_ruined"))
        walls = [p for p in result["pieces"]["f:east|h:west"] if p.role == "kit_wall"]
        by_place = {}
        for p in walls:
            by_place.setdefault((round(p.x, 3), round(p.y, 3)), []).append(p)
        self.assertTrue(by_place)
        for stood in by_place.values():
            self.assertEqual([p.mesh for p in stood], ["kit:" + wall_kits.kit_file(run)], "one whole wall, no panel beside it, no mirrored copy")
        self.assertFalse([p for p in result["pieces"]["f:east|h:west"] if p.role == sk.LINING], "a whole wall is finished on both faces")
        depth = sk.table(sk.names(walls))["meshes"]["kit:" + wall_kits.kit_file(run)]["depth"]
        self.assertEqual(depth, 1.0, "a whole wall stands at its full depth")

    def test_two_families_on_one_side_each_stand_in_their_own_kit(self):
        run = "../props/meshy-desolation-models/Ruin_Wall_Mannish_Run"
        sk.use({"edges": [], "kit_table": dict(KIT_TABLE, mannish_ruined={"base": "worked", "files": {"wall": run, "wall_detail": run},
                                                                          "variants": {}, "share": 1.0, "own": [1.0, 1.0, 1.0], "whole": ["wall", "wall_detail"]})})
        for kit, wall in (("dwarven_hall", "house_parts/dwarven/wall"), ("mannish_ruined", wall_kits.kit_file(run))):
            hall, cave = dict(stone("cave", kit), inner=True), face()
            for on_a, on_b, owner in ((hall, cave, "c"), (cave, hall, "f")):
                with self.subTest(kit=kit, owner=owner):
                    rooms, edges = cave_map(on_b)
                    edges[0].update(kit_a=on_a, owned_by={"room": owner, "by": "cave"})
                    _, result = self.flat((rooms, edges))
                    slots = {}
                    for p in result["pieces"]["f:east|c:west"]:
                        if p.role in (sk.KIT, sk.LINING):
                            slots.setdefault(round(p.u, 1), []).append(p.mesh)
                    self.assertTrue(slots)
                    for stood in slots.values():
                        self.assertEqual(len(stood), 2, stood)
                        self.assertEqual(sum("house_parts/dwarven/cave-" in mesh for mesh in stood), 1, stood)
                        self.assertEqual(sum(wall in mesh for mesh in stood), 1, stood)

    def test_every_closed_kit_side_is_closed_on_both_faces(self):
        for kit, look in (("dwarven_hall", ""), ("", "timber"), ("rivendell_wall", ""), ("", "")):
            composed, result = self.flat(house_map(kit, look))
            for key, rec in composed["sides"].items():
                if rec.get("blocker") != sk.KIT:
                    continue
                walls = [p for p in result["pieces"][key] if p.role in (sk.KIT, sk.LINING)]
                g = result["geos"][key]
                for side in (0, 1):
                    one = [p for p in walls if abs(math.cos(p.yaw - math.atan2(g.nx, -g.ny) - side * math.pi) - 1.0) < 1e-6]
                    self.assertLess(covered(one, g.L), 0.9, (kit, look, key, side))

    def test_a_look_of_its_own_is_its_looks_pieces(self):
        _, result = self.flat(house_map("", "timber"))
        meshes = {p.mesh for p in result["pieces"]["h:north|"]}
        self.assertTrue(any(m.startswith("kit:look/timber/") for m in meshes))
        table = sk.table(sk.names([p for v in result["pieces"].values() for p in v]))
        for name, facts in table["meshes"].items():
            if name.startswith("kit:look/"):
                self.assertEqual((facts["look"], facts["path"]), ("timber", ""))
                self.assertIn(facts["piece"], ("wall", "wall_detail"))
            else:
                self.assertTrue(os.path.exists(os.path.join(HERE, facts["path"][len("res://"):])), name)
        self.assertTrue(all(len(row) == 4 for row in table["looks"]))

    def test_one_post_per_corner_stood_by_its_middle(self):
        for kit in ("dwarven_hall", "dwarven_hall_ruined"):
            _, result = self.flat(house_map(kit))
            posts = [(key, p) for key, ps in result["pieces"].items() for p in ps if p.role == "kit_post"]
            self.assertEqual(len(posts), 4, kit)                                    # the house's four corners, once each
            corners = set()
            for key, p in posts:
                file = p.mesh[4:]
                _, _, mx, mz = sk.bounds(file)
                middle = (round(p.x + mx, 3), round(p.y - mz, 3))
                self.assertTrue(all(abs(c / 8.0 - round(c / 8.0)) < 1e-6 for c in middle), middle)     # on a cell's corner
                corners.add(middle)
                self.assertLessEqual(p.h, sk.POST_TOP + 1e-9)
            self.assertEqual(len(corners), 4)
            self.assertEqual(result["failures"]["T1"], [])

    def test_no_post_at_the_corners_of_a_side_the_ring_took(self):
        """MAPEDIT.602: a street's side whose pieces are the town ring's own stands no post of the room's kit alone at its corners."""
        from bake.side_pieces import city_ring
        with mock.patch.object(city_ring, "is_ring_piece", lambda p: True):
            _, result = self.flat(house_map("dwarven_hall"))
        self.assertFalse([p for ps in result["pieces"].values() for p in ps if p.role == "kit_post"])
        _, result = self.flat(house_map("dwarven_hall"))
        self.assertTrue([p for ps in result["pieces"].values() for p in ps if p.role == "kit_post"])

    def test_no_post_where_the_side_kit_has_none(self):
        _, result = self.flat(house_map("rivendell_wall"))
        self.assertFalse([p for ps in result["pieces"].values() for p in ps if p.role == "kit_post"])

    def test_a_front_lays_its_kits_bays_from_both_corners_and_an_inner_wall_does_not(self):
        rooms, edges = house_map("rivendell_wall")
        plain, windowed = (wall_kits.kit_file(KIT_TABLE["rivendell_wall"]["files"][piece]) for piece in ("wall", "wall_detail"))
        for front, wanted in ((["wall_detail"], [windowed] * 4), (["wall", "wall_detail"], [plain, windowed, windowed, plain])):
            table = dict(KIT_TABLE, rivendell_wall=dict(KIT_TABLE["rivendell_wall"], front=front))
            sk.use({"edges": [], "kit_table": table})
            _, result = self.flat((rooms, edges))
            for key in ("h:north|", "f:east|h:west"):
                walls = sorted((p for p in result["pieces"][key] if p.role == sk.KIT and "rivendell/bay" in p.mesh), key=lambda p: (p.x, p.y))
                self.assertEqual([p.mesh[4:].partition(":")[0] for p in walls], wanted, (key, front))
        inner = dict(edges[0], kit_a=edges[0]["kit_b"])
        self.assertNotIn("front", sk.record(pw.make_world(rooms), inner))
        self.assertTrue(sk.record(pw.make_world(rooms), edges[0])["front"])

    def test_a_wall_with_a_stated_window_lays_one_window_panel_on_its_side_and_under_the_rock_too(self):
        rooms, edges = house_map("rivendell_wall")
        detail = wall_kits.kit_file(KIT_TABLE["rivendell_wall"]["files"]["wall_detail"])
        sk.use({"edges": [], "kit_table": dict(KIT_TABLE, rivendell_wall=dict(KIT_TABLE["rivendell_wall"], front=[], share=0.0))})
        glazed = [dict(e, kit_a=dict(e["kit_a"], glazed=True)) if e["key"] == "h:north|" else e for e in edges]
        for below in ((), ("h",)):
            world = pw.make_world(rooms)
            world["plates"], world["underground"] = {}, set(below)
            composed = sc.compose(world, glazed)
            doc = {"sides": composed["sides"], "runs": composed["runs"]}
            result = sp.run(world, glazed, doc, ground_of(lambda X, Y: 10.0 + 0.0 * X))
            shown = {key: sum(p.role == sk.KIT and p.mesh[4:].partition(":")[0] == detail for p in ps) for key, ps in result["pieces"].items()}
            self.assertEqual({key: n for key, n in shown.items() if n}, {"h:north|": 1}, below)

    def test_a_kit_with_no_share_of_details_lays_them_only_on_a_front(self):
        rooms, edges = house_map("rivendell_wall")
        detail = wall_kits.kit_file(KIT_TABLE["rivendell_wall"]["files"]["wall_detail"])
        for share, some in ((0.0, False), (0.35, True)):
            table = dict(KIT_TABLE, rivendell_wall=dict(KIT_TABLE["rivendell_wall"], front=[], share=share))
            sk.use({"edges": [], "kit_table": table})
            _, result = self.flat((rooms, edges))
            self.assertEqual(any(p.mesh[4:].partition(":")[0] == detail for ps in result["pieces"].values() for p in ps), some, share)

    def test_a_stone_side_between_open_rooms_is_a_field_wall(self):
        rooms = {"f": room(0, 0), "g": room(1, 0)}
        edges = [closed("f", "east", "g", "west", kit_a=stone(), kit_b=stone())] + [closed(r, s) for r in rooms for s in ("north", "south")]
        edges += [closed("f", "west"), closed("g", "east")]
        composed, result = self.flat((rooms, edges))
        rec = composed["sides"]["f:east|g:west"]
        self.assertEqual(rec["blocker"], sc.FIELD_WALL)
        self.assertFalse([p for p in result["pieces"].get("f:east|g:west", []) if p.role in sk.ROLES])

    def test_seeded_the_same_every_bake(self):
        one = [(k, p.mesh, p.x, p.y, p.z, p.yaw, p.ar, p.h, p.tint) for k, ps in sorted(self.flat(house_map("dwarven_hall_ruined"))[1]["pieces"].items()) for p in ps]
        two = [(k, p.mesh, p.x, p.y, p.z, p.yaw, p.ar, p.h, p.tint) for k, ps in sorted(self.flat(house_map("dwarven_hall_ruined"))[1]["pieces"].items()) for p in ps]
        self.assertEqual(one, two)


class RailSeat(unittest.TestCase):
    def test_lower_rail_does_not_claim_the_higher_unrailed_floor(self):
        from bake.side_pieces import side_frames as sf

        side = sp.Geo("upper:south|lower:north", (0.0, 0.0), (CELL, 0.0), (0, -1), -0.5, 0.5, {})
        ground = sf.flat_ground({"upper": {"rect": [0.5, 0.5, 1.5, 1.5], "floor": 2.4},
                                 "lower": {"rect": [0.5, -0.5, 1.5, 0.5], "floor": 0.0}})
        rails = sk.parapet(sp, side, {"a": {}, "b": {"crest": "rivendell_rail"}}, 0, 0.0, 1.0, ground)
        self.assertTrue(rails)
        self.assertFalse(any(rail.held_up for rail in rails))


    def test_a_rail_on_the_floor_edge_keeps_its_height_across_a_drop(self):
        from bake.side_pieces import side_frames as sf

        side = sp.Geo("upper:south|", (0.0, 0.0), (CELL, 0.0), (0, -1), -0.5, 0.5, {})
        for crest in ("rivendell_rail", "rivendell_wood_rail"):
            for floor, drop in ((1.2, 8.0), (-0.683, 2.4)):
                ground = sf.flat_ground({"upper": {"rect": [0.5, 0.5, 1.5, 1.5], "floor": floor},
                                         "lower": {"rect": [0.5, -0.5, 1.5, 0.5], "floor": floor - drop}})
                faces = {"a": {"crest": crest}}
                rails = sk.parapet(sp, side, faces, 0, 0.0, 1.0, ground)
                self.assertTrue(rails)
                sk.seat({side.key: rails}, ground)
                for rail in rails:
                    self.assertAlmostEqual(rail.h, sk.CRESTS[crest][1])
                    self.assertAlmostEqual(rail.z, floor - sk.PARAPET_SINK)


class LowWallSeat(unittest.TestCase):
    FLOOR = 1.2

    def laid(self, drop, under=(), slab=None):
        from bake.side_pieces import side_frames as sf

        side = sp.Geo("upper:south|", (0.0, 0.0), (CELL, 0.0), (0, -1), -0.5, 0.5, {})
        rooms = {"upper": {"rect": [0.5, 0.5, 1.5, 1.5], "floor": self.FLOOR}, "lower": {"rect": [0.5, -0.5, 1.5, 0.5], "floor": self.FLOOR - drop}}
        ground, _ = sf.side_grounds(rooms, under=under)
        faces = {"a": dict({"crest": sk.ELVEN_LOW}, **({} if slab is None else {"slab": slab}))}
        walls = sk.parapet(sp, side, faces, 0, 0.0, 1.0, ground.of(side.key))
        self.assertTrue(walls)
        sk.seat({side.key: walls}, ground)
        return sorted(walls, key=lambda p: p.x)

    def assert_kept(self, wall):
        self.assertAlmostEqual(wall.h, sk.CRESTS[sk.ELVEN_LOW][1])
        self.assertAlmostEqual(wall.z, self.FLOOR - sk.PARAPET_SINK)

    def test_a_gallery_over_a_lower_room_carries_its_low_wall(self):
        for wall in self.laid(4.6, [(0.5, 0.5, 1.5, 1.5, self.FLOOR - 4.6, self.FLOOR - 0.4)]):
            self.assert_kept(wall)

    def test_a_low_wall_on_open_land_still_reaches_down_the_slope(self):
        for under in ([], [(4.5, 4.5, 5.5, 5.5, -9.0, -5.0)], [(0.5, 0.5, 1.5, 1.5, self.FLOOR, self.FLOOR + 4.0)], [(0.5, -0.5, 1.5, 0.5, -9.0, -5.0)]):
            for wall in self.laid(4.6, under):
                self.assertLess(wall.z, self.FLOOR - 1.0, under)
                self.assertAlmostEqual(wall.z + wall.h, self.FLOOR - sk.PARAPET_SINK + sk.CRESTS[sk.ELVEN_LOW][1])

    def test_only_the_stretch_over_the_lower_room_is_carried(self):
        walls = self.laid(4.6, [(0.5, 0.5, 0.74, 1.5, self.FLOOR - 4.6, self.FLOOR - 0.4)])
        self.assert_kept(walls[0])
        self.assertLess(walls[-1].z, self.FLOOR - 1.0)

    def test_a_low_wall_on_level_ground_is_as_it_was(self):
        for under in ([], [(0.5, 0.5, 1.5, 1.5, -5.0, -1.0)]):
            for wall in self.laid(0.0, under):
                self.assert_kept(wall)


class AWallKeepsToItsOwnRoomsFloor(unittest.TestCase):
    FLOOR, BELOW = 4.6, 0.0

    def ground(self, **more):
        from bake.side_pieces import side_frames as sf
        return sf.flat_ground({"upper": {"rect": [0.5, 0.5, 1.5, 1.5], "floor": self.FLOOR},
                               "lower": {"rect": [1.5, 0.5, 2.5, 1.5], "floor": self.BELOW}}, **more)

    def module(self, x, half=2.04):
        return SimpleNamespace(role=sk.KIT, u=0.0, x=x, y=1.45 * CELL - CELL / 2.0, yaw=0.0, wr=half, r=half, z=self.FLOOR, h=4.0, lift=0.0)

    def failures(self, ground, p):
        from bake.side_pieces import piece_footing
        row = [np.array([v]) for v in (p.x, p.y, p.z, p.r, p.h, 0.1, False, p.lift, p.yaw)]
        return [len(bad) for bad in piece_footing.check_footing(ground, *row, np.array([True]), np.array([True]))]

    def test_the_end_module_of_a_side_stays_on_its_floor_beside_a_lower_room(self):
        ground, end = self.ground(), CELL
        module = self.module(end - 2.0)
        sk.seat({"upper:north|": [module]}, ground)
        self.assertAlmostEqual(module.z, self.FLOOR, 3)
        self.assertAlmostEqual(module.h, 4.0, 3)
        self.assertEqual(self.failures(ground, module), [0, 0, 0])

    def test_a_module_lying_across_the_step_goes_down_to_the_lower_floor(self):
        ground = self.ground()
        module = self.module(CELL)
        sk.seat({"upper:north|": [module]}, ground)
        self.assertLess(module.z, self.BELOW + 0.1)
        self.assertAlmostEqual(module.z + module.h, self.FLOOR + 4.0, 3)

    def test_a_module_hanging_over_the_lower_floor_is_named(self):
        self.assertNotEqual(self.failures(self.ground(), self.module(CELL + 2.0)), [0, 0, 0])


class Drops(unittest.TestCase):
    def test_a_small_drop_stretches_the_wall_from_the_lower_floor(self):
        lows = [10.0, 11.0, 10.0]
        (foot, tall, lifted), = sk.tiers(lows, 4.0, [False, True])      # floors 1 apart, under FACE_STEP
        self.assertEqual(foot, 10.0)
        self.assertAlmostEqual(tall, 5.0)            # its top the module's height over the higher floor
        self.assertFalse(lifted)

    def test_past_the_stretch_it_stands_on_each_built_floor_and_never_opens(self):
        for built in ([True, True], [True, False], [False, True], [False, False]):
            parts = sk.tiers([10.0, 20.0, 10.0], 4.0, built, False)      # a wall that is not two rooms' (a room's alone beside land, a way's)
            self.assertTrue(parts, built)
            for _, tall, _ in parts:
                self.assertLessEqual(tall / 4.0, sk.STRETCH_MOST + 1e-9)
            feet = [foot for foot, _, _ in parts]
            if built[0]:
                self.assertIn(10.0, feet)                                       # the built lower room keeps its wall on its floor
            if built[1] or not any(built):
                self.assertTrue(any(abs(f - (20.0 - sk.TIER_SINK)) < 1e-9 for f in feet), built)   # and the higher floor its own
            if all(built):
                low = min(parts)
                self.assertLessEqual(low[0] + low[1], 20.0 + 1e-9)              # the lower wall is drawn down to the drop, not into the higher

    def test_a_wall_shared_by_floors_a_face_step_apart_is_the_higher_rooms(self):
        for built in ([True, True], [True, False], [False, True], [False, False]):
            (foot, tall, lifted), = sk.tiers([10.0, 14.0, 10.0], 4.0, built)
            self.assertAlmostEqual(foot, 14.0 - sk.TIER_SINK)
            self.assertTrue(lifted)

    def test_a_wall_shared_by_floors_a_step_apart_past_the_stretch_is_a_course_of_each(self):
        parts = sk.tiers([10.0, 11.9, 10.0], 4.0, [True, True])
        self.assertEqual(len(parts), 1, "within the stretch one wall reaches both floors")
        parts = sk.tiers([10.0, 12.9, 10.0], 2.0, [True, True])
        self.assertEqual([round(f, 2) for f, _, _ in parts], [10.0, round(12.9 - sk.TIER_SINK, 2)], "each room's wall on its own floor")

    def test_a_lower_course_reaches_the_higher_floor_however_tall_the_drop(self):
        for rise in (3.2, 4.6, 7.7, 10.0, 18.4):
            for told in ({"fronted": (True, True)}, {"housed": (True, False)}):
                parts = sk.tiers([0.0, rise, 0.0], 4.4, [True, True], **told)
                under = sorted((foot, tall) for foot, tall, lifted in parts if not lifted)
                reach = 0.0
                for foot, tall in under:
                    self.assertLessEqual(foot, reach + 1e-9, (rise, told, parts))
                    self.assertLessEqual(tall / 4.4, sk.STRETCH_MOST + 1e-9, (rise, told, parts))
                    reach = foot + tall
                self.assertAlmostEqual(reach, rise, msg=(rise, told, parts))

    def test_a_ways_lower_course_reaches_the_higher_floor_however_tall_the_drop(self):
        for rise in (3.2, 4.6, 9.2, 11.5, 18.4):
            parts = sk.tiers([0.0, rise, 0.0], 4.4, [True, True], False)
            reach = 0.0
            for foot, tall, _ in sorted(part for part in parts if not part[2]):
                self.assertLessEqual(foot, reach + 1e-9, (rise, parts))
                self.assertLessEqual(tall / 4.4, sk.STRETCH_MOST + 1e-9, (rise, parts))
                reach = foot + tall
            self.assertAlmostEqual(reach, rise, msg=(rise, parts))

    def test_a_stacked_course_ends_under_the_banks_course_as_the_lowest_one_does(self):
        def course(z, h, lift=0.0, held_up=False):
            return SimpleNamespace(role=sk.KIT, u=1.0, z=z, h=h, lift=lift, held_up=held_up)

        low, stacked, bank = course(2.2, 1.8), course(3.8, 1.8, 0.01, sk.STACKED), course(4.75, 2.9, 0.01)
        self.assertEqual(sk.under_lifted([low, stacked, bank]), set())
        self.assertAlmostEqual(low.z + low.h, 4.0)
        self.assertAlmostEqual(stacked.z + stacked.h, 4.75 + sk.TIER_SINK)

    def test_the_courses_of_a_corner_post_over_a_drop_overlap_by_the_sink_alone(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})
        for rise in (5.8, 9.2, 11.5):
            rooms = {"h": room(0, 0, "INDOORS"), "n": room(0, 1, "INDOORS", floor=10.0 + rise)}
            face = stone("building", "dwarven_hall", built=True, roofed=True)
            edges = [closed("h", "north", "n", "south", kit_a=face, kit_b=face, side_kit="dwarven_hall")]
            _, result = laid(rooms, edges, ground_of(lambda X, Y, high=10.0 + rise: np.where(Y > CELL * 0.5, high, 10.0)))
            corners = {}
            for p in result["pieces"]["h:north|n:south"]:
                if p.role == "kit_post":
                    corners.setdefault(p.u, []).append((p.z, p.z + p.h))
            self.assertEqual(len(corners), 2, rise)
            for courses in corners.values():
                courses.sort()
                self.assertGreater(len(courses), 1, (rise, courses))
                for (_, under), (foot, top) in pairwise(courses):
                    self.assertAlmostEqual(under - foot, sk.TIER_SINK, places=2, msg=(rise, courses))
                    self.assertLessEqual(top - foot, sk.POST_TOP * sk.STRETCH_MOST + 1e-6, (rise, courses))

    def test_two_roofed_rooms_a_drop_apart_get_no_housed_course(self):
        rooms = {"h": room(0, 0, "INDOORS"), "n": room(0, 1, "INDOORS", floor=15.8)}
        face = stone("building", "dwarven_hall", built=True, roofed=True)
        edges = [closed("h", "north", "n", "south", kit_a=face, kit_b=face, side_kit="dwarven_hall")]
        _, result = laid(rooms, edges, ground_of(lambda X, Y: np.where(Y > CELL * 0.5, 15.8, 10.0)))
        walls = [p for p in result["pieces"]["h:north|n:south"] if p.role == sk.KIT]
        self.assertTrue(walls)
        self.assertTrue(all(p.lift > 0.0 for p in walls), [(p.z, p.h) for p in walls])

    def test_a_doorway_beside_a_higher_house_stays_as_it_was(self):
        got = []
        for roofed in (False, True):
            rooms, edges = way_map()
            rooms["h"]["floor"] = 15.8
            edges[0]["kit_b"] = dict(edges[0]["kit_b"], roofed=roofed)
            _, result = laid(rooms, edges, ground_of(lambda X, Y: np.where(X > CELL * 0.5, 15.8, 10.0)))
            ps = result["pieces"]["f:east|h:west"]
            gate, *cover = [p for p in ps if p.role == "kit_door"]
            self.assertEqual(gate.mesh, "kit:" + edges[0]["doorway"]["file"])
            self.assertTrue(all(p.z + p.h <= gate.z + 1e-3 or p.z >= gate.z + gate.h - sk.TIER_SINK - 1e-3 for p in cover), "the wall stands in the doorway")
            got.append(sorted((p.role, p.mesh, round(p.u, 3), round(p.z, 3), round(p.h, 3)) for p in ps))
        self.assertEqual(got[0], got[1])

    def test_the_lower_course_under_a_lifted_one_ends_at_the_higher_floor(self):
        for low, high, height in ((10.0, 12.9, 2.0), (10.0, 11.5, 1.0), (3.0, 5.5, 2.4)):
            parts = sk.tiers([low, high, low], height, [True, True])
            (foot, tall, lifted), upper = sorted(parts)
            self.assertFalse(lifted)
            self.assertTrue(upper[2])
            self.assertAlmostEqual(foot + tall, high, msg="the lower course stops where the lifted course stands")

    def test_a_lifted_course_seated_past_the_lower_ones_foot_is_the_slots_one_wall(self):
        from types import SimpleNamespace

        def module(role, z, h, lift, u=6.0):
            return SimpleNamespace(role=role, u=u, x=u, y=0.0, yaw=0.0, wr=0.9, r=0.01, z=z, h=h, lift=lift)

        class Flat:
            def __init__(self, z):
                self.z = z

            def of(self, key):
                return self

            def at(self, X, Y):
                return np.full(np.shape(X), self.z)
        for floor, kept in ((4.9, 2), (5.2, 4), (5.6, 4), (6.65, 4)):
            pieces = {"k": [module(sk.KIT, 5.0, 2.0, 0.0), module(sk.LINING, 5.0, 2.0, 0.0), module(sk.KIT, 6.65, 4.35, 0.01),
                            module(sk.LINING, 6.65, 4.35, 0.01), module(sk.KIT, 5.0, 4.0, 0.0, u=2.0)]}
            sk.seat(pieces, Flat(floor))
            at_slot = [p for p in pieces["k"] if p.u == 6.0]
            self.assertEqual(len(at_slot), kept, floor)
            lifted = min(p.z for p in at_slot if p.lift > 0.0)
            for p in at_slot:
                if p.lift <= 0.0:
                    self.assertAlmostEqual(p.z + p.h, min(7.0, lifted + sk.TIER_SINK), msg=floor)
            beside, = [p for p in pieces["k"] if p.u == 2.0]
            self.assertAlmostEqual(beside.z + beside.h, 9.0)

    def test_only_a_course_closure_above_its_opening_keeps_its_foot_over_the_ground(self):
        from types import SimpleNamespace

        class Flat:
            def of(self, key):
                return self

            def at(self, X, Y):
                return np.full(np.shape(X), 5.0)

        def module(z, h, lift, held, u=6.0):
            p = SimpleNamespace(role=sk.KIT, u=u, x=u, y=0.0, yaw=0.0, wr=0.9, r=0.01, z=z, h=h, lift=lift)
            p.held_up = held
            return p

        grounded, closure = module(6.5, 2.0, 0.01, False, u=3.0), module(7.6, 4.3, 0.01, True, u=9.0)
        pieces = {"k": [grounded, closure]}
        sk.seat(pieces, Flat())
        self.assertEqual((round(grounded.z, 2), round(grounded.h, 2)), (5.0, 3.5))
        self.assertEqual((round(closure.z, 2), round(closure.h, 2)), (7.6, 4.3))

    def test_a_cave_up_a_cliff_lays_and_holds_t1(self):
        ground = ground_of(lambda X, Y: np.where(X > 16.0 * 0.5, 22.0, 10.0))     # the cave's cell, east of the line x = 8, stands 12 higher
        composed, result = laid(*cave_map(cave_floor=22.0), ground)
        ps = result["pieces"]["f:east|c:west"]
        self.assertTrue(ps)
        self.assertEqual(result["failures"]["T1"], [])
        self.assertTrue(any(p.z >= 21.0 for p in ps if p.role == "kit_wall"))   # the built cave keeps its wall on its own floor



class OneChoiceForASide(unittest.TestCase):
    NO = (False, False)

    def laid(self, floors, built=(True, True), shared=True, slab=False):
        return sk.side_tiers([(list(lows), 4.0, slab) for lows in floors], built, shared, self.NO, self.NO)

    def alone(self, floors, built=(True, True), shared=True):
        return [sk.tiers(list(lows), 4.0, built, shared) for lows in floors]

    def test_a_stretched_segment_beside_a_lifted_one_is_lifted_too(self):
        for floors in ([(12.0, 10.4, 10.4), (12.1, 10.0, 10.0), (12.1, 10.0, 10.0)], [(10.0, 11.6, 10.0), (10.0, 12.2, 10.0), (10.0, 11.5, 9.8)]):
            self.assertEqual({parts[-1][2] for parts in self.alone(floors)}, {True, False}, "the case: tiers() alone parts the side")
            laid = self.laid(floors)
            self.assertTrue(all(parts[-1][2] for parts, _ in laid))
            self.assertEqual(len({v for _, v in laid}), 1, "one plane")
            for lows, (parts, _) in zip(floors, laid, strict=True):
                self.assertAlmostEqual(parts[-1][0] + parts[-1][1], max(lows[:2]) + 4.0, msg="its top over the higher floor")
                self.assertAlmostEqual(parts[0][0], lows[2], msg="its foot on the lowest ground")
                for (foot, tall, _), (above, _, _) in itertools.pairwise(parts):
                    self.assertGreaterEqual(foot + tall, above, "no gap between the courses")
                for _, tall, _ in parts:
                    self.assertLessEqual(tall / 4.0, sk.STRETCH_MOST + 1e-9)

    def test_a_level_segment_of_such_a_side_keeps_one_piece_in_the_same_plane(self):
        floors = [(14.0, 14.0, 14.0), (14.0, 14.0, 12.4), (14.0, 9.0, 9.0)]
        laid = self.laid(floors, (True, False), False)
        self.assertEqual(laid[0], ([(14.0 - sk.TIER_SINK, 4.0 + sk.TIER_SINK, True)], -sk.LIFT_IN))
        self.assertEqual({v for _, v in laid}, {-sk.LIFT_IN})

    def test_an_even_side_stays_as_each_segment_alone(self):
        for floors in ([(10.0, 11.0, 10.0), (10.0, 11.9, 10.0)], [(10.0, 12.5, 10.0), (10.0, 12.6, 10.0)], [(10.0, 10.0, 10.0), (10.0, 12.5, 10.0)]):
            self.assertEqual([parts for parts, _ in self.laid(floors)], self.alone(floors))

    def test_a_side_whose_floors_step_opposite_ways_stays_as_each_segment_alone(self):
        floors = [(10.0, 12.5, 10.0), (12.0, 10.5, 10.5)]
        self.assertEqual([parts for parts, _ in self.laid(floors)], self.alone(floors))

    def test_a_side_with_a_higher_floor_that_takes_no_wall_stays_as_each_segment_alone(self):
        floors = [(14.0, 10.0, 10.0), (10.0, 11.0, 10.0)]
        self.assertEqual([parts for parts, _ in self.laid(floors, (True, False), False)], self.alone(floors, (True, False), False))

    def test_on_a_slab_every_segment_stays_on_the_line(self):
        laid = self.laid([(14.0, 14.0, 11.0), (14.0, 14.0, 12.5), (14.0, 14.0, 14.0)], (True, False), False, True)
        self.assertEqual({(parts[-1][2], v) for parts, v in laid}, {(True, 0.0)})


class OnASlab(unittest.TestCase):
    """FIX.1697: a room whose floor is a slab over lower land (a plate with `slab`, bake/sockets/waterway.py) is walled from that floor."""

    def walls(self, slabs, ground):
        """The slabs are set only after the sides are composed: sides.json exists before the side stage reads the surface."""
        rooms, edges = house_map()
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        world["slabs"] = slabs
        result = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, ground)
        spans = {}
        for key, ps in result["pieces"].items():
            for p in ps:
                if key.startswith("h:") and p.role in ("kit_wall", "kit_post"):
                    foot, top = spans.get((key, p.role, round(p.u, 2)), (p.z, p.z + p.h))
                    spans[(key, p.role, round(p.u, 2))] = (min(foot, p.z), max(top, p.z + p.h))
        return spans

    def test_a_way_piece_stands_by_the_course_on_the_slab_not_the_one_under_it(self):
        from types import SimpleNamespace
        module = lambda z, held: SimpleNamespace(role=sk.KIT, u=2.0, v=0.0, z=z, lift=0.01 if held else 0.0, held_up=held)
        self.assertEqual(sk.course_beside(SimpleNamespace(L=4.0), [module(7.0, False), module(9.65, True)])[1], 9.65)

    def test_the_wall_stands_to_its_height_over_the_slab_and_reaches_the_land_under_it(self):
        land = ground_of(lambda X, Y: np.where(X > CELL * 0.5, 7.0, 10.0))     # the house's cell lies 3 under its floor
        for scale in (None, 0.559):
            with self.subTest(scale=scale), mock.patch.object(side_small, "scale_of", side_small.scale_of if scale is None else lambda w, e, fixed=scale: fixed):
                level = self.walls({}, ground_of(lambda X, Y: 10.0 + 0.0 * X))
                over = self.walls({"h": 10.0}, land)
                self.assertTrue(level)
                self.assertEqual(sorted(over), sorted(level))
                short = {k: (round(top, 2), round(level[k][1], 2)) for k, (_, top) in over.items() if top < level[k][1] - 0.02}
                self.assertEqual(short, {})
                self.assertEqual([k for k, (foot, _) in over.items() if k[0] != "h:west|f:east" and foot > 7.02], [])


def corridor(g, u, along_side=False, **more):
    """An exit's way (side_pieces.corridor_of()) of another room crossing side `g`'s line at `u`: across the side, or along it."""
    x1, y1 = g.xy(g.L, 0.0)
    tx, ty = (x1 - g.px) / g.L, (y1 - g.py) / g.L
    cx, cy = g.xy(u, 0.0)
    ax, ay = (tx, ty) if along_side else (g.nx, g.ny)
    return dict({"key": "other", "cx": cx, "cy": cy, "ax": ax, "ay": ay, "hw": 1.3, "hl": 4.0}, **more)


class InAWay(unittest.TestCase):
    """S4 B5: a kit wall another room's way crosses (two rooms on one cell line) leaves the way clear, not the whole wall to the room."""
    KEY = "f:east|c:west"

    def setUp(self):
        self.ground = ground_of(lambda X, Y: np.full(X.shape, 10.0))
        composed, result = laid(*cave_map(), self.ground)
        self.g, self.rec = result["geos"][self.KEY], composed["sides"][self.KEY]

    def lay(self, *ways):
        index = {}
        for w in ways:
            index.setdefault((int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))), []).append(w)
        return sk.lay(sp, self.g, self.rec, self.ground, index)

    def hits(self, ps, w):
        from bake.side_pieces import way_clear
        return way_clear.corridor_hits(*[np.array([getattr(p, f) for p in ps]) for f in ("x", "y", "wr", "h", "z")], self.ground.at, w["cx"], w["cy"],
                                 w["ax"], w["ay"], w["hw"], w["hl"], lying=(np.array([p.yaw for p in ps]), np.array([sk.thin_of(p) for p in ps])))

    def test_a_side_with_no_exit_stands_whole_under_another_rooms_way(self):
        # FIX.532 (the user on 93651 east: "there is NO exit leading east. Walls are completelly broken"): exits decide passage, so a side with
        # no exit is a whole wall whatever way the layout draws across its line; the way is listed, not cut out of the wall
        for u in (self.g.L / 2.0, 4.0, 9.9, 0.0, self.g.L):
            w = corridor(self.g, u)
            over = {}
            index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
            ps = sk.lay(sp, self.g, self.rec, self.ground, index, left := [], over)
            walls = [p for p in ps if p.role == "kit_wall"]
            self.assertEqual(len(walls), 4, u)
            self.assertLess(covered(walls, self.g.L), 0.5, u)                  # no gap
            self.assertEqual(left, [], u)                                      # nothing for FIX.496's census to exempt
            self.assertEqual(over, {"over": {self.KEY: ["other"]}} if self.hits(ps, w).size else {}, u)

    def test_a_sides_own_way_keeps_its_posts_out_as_t3_does(self):
        """pkg29's Moria gate 96683:north|96979:south: a post at the end of a doorway side shorter than its way's clearance stood in the side's own
        way. The guard and T3 judge one rule: on its own way a side's doorway piece is let stand (way_clear.NONBLOCK_ROLES), any other piece is not."""
        from types import SimpleNamespace
        from bake.side_pieces import way_clear
        w = corridor(self.g, self.g.L / 2.0, key=self.KEY)
        index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
        mx, my = self.g.xy(self.g.L / 2.0, 0.0)
        near_x, near_y = self.g.xy(self.g.L / 2.0 - 0.8, 0.0)

        def made(role, x, y):
            return SimpleNamespace(role=role, mesh="kit:made", x=x, y=y, wr=0.65, h=3.0, z=10.0, yaw=0.0)
        gate = made("kit_door", mx, my)
        post = made("kit_post", near_x, near_y)
        self.assertIn("kit_door", way_clear.NONBLOCK_ROLES)
        self.assertEqual(sk.ways_hit(sp, self.g, [gate], self.ground, index), [])
        self.assertEqual([h["key"] for h in sk.ways_hit(sp, self.g, [gate, post], self.ground, index)], [self.KEY])
        self.assertTrue(sk.in_ways(sp, self.g, [post], self.ground, index))
        self.assertTrue(len(self.hits([post], w)))

    def test_a_doorway_stands_where_another_rooms_way_runs_through_its_opening(self):
        """T3 lets a doorway piece stand in every way (way_clear.NONBLOCK_ROLES), so the guard does too: the wall beside it is not laid as
        nothing because another room's way goes through the same opening."""
        from bake.side_pieces import way_clear
        rec = dict(self.rec, doorway={"piece": "gate", "file": "dungeonkit/gate", "arch": "dungeonkit/gate", "of": "gate",
                                       "family": self.rec["family"], "kit": ""})
        w = corridor(self.g, self.g.L / 2.0)
        index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
        ps = sk.lay(sp, self.g, rec, self.ground, index, over=(over := {}))
        self.assertTrue([p for p in ps if p.role in way_clear.NONBLOCK_ROLES])
        self.assertTrue([p for p in ps if p.role == "kit_wall"])
        self.assertEqual(len(self.hits([p for p in ps if p.role not in way_clear.NONBLOCK_ROLES], w)), 0)
        self.assertEqual(over, {})

    def test_stands_is_the_predicate_lay_lays_by(self):
        """FIX.793 S4b: side_kits.stands() answers before laying what lay() lays (a wall a way runs along lays nothing), and writes nothing."""
        for w in (corridor(self.g, self.g.L / 2.0, along_side=True), corridor(self.g, self.g.L / 2.0), corridor(self.g, 2.0, bridge=True)):
            index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
            for shared in (None, lambda way: True):
                self.assertEqual(sk.stands(sp, self.g, self.rec, self.ground, index, shared), bool(sk.lay(sp, self.g, self.rec, self.ground, index, [], {}, shared)))

    def test_a_side_with_no_exit_opens_for_the_way_of_a_room_on_its_own_rectangle(self):
        # two rooms the layout draws as one place (a twin): the other's exit is a real way out of the place the wall stands in
        w = corridor(self.g, self.g.L / 2.0)
        index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
        ps = sk.lay(sp, self.g, self.rec, self.ground, index, left := [], over := {}, lambda way: True)
        self.assertTrue(ps)
        self.assertEqual(len(self.hits(ps, w)), 0)                             # T3: nothing stands in the way
        self.assertTrue(left)
        self.assertEqual(over, {"twin": {self.KEY: ["other"]}})
        self.assertFalse([p for p in ps if p.role in ("kit_door", "kit_mouth")])     # not this side's way: no doorway piece

    def test_a_cellars_wall_stands_whole_under_its_houses_door(self):
        # B5 gaps (the user on 6169 A Storage Cellar, 2026-11-28: "wall to the north with an opening and no door"): a cellar drawn on its
        # house's rectangle is drawn alone (another storey of the miniature), so the house's door on the same line is no way through the
        # cellar's wall: no door-wide gap, the way listed for the layout, as any side with no exit
        from bake.side_pieces import side_small as sm
        edge = {"key": self.KEY, "a": "f", "b": "c"}
        house = {"mini_storeys": {"f": ("space:h", -1), "c": ("space:h", -1), "other": ("space:h", 0)}, "rooms": {}}
        w = corridor(self.g, self.g.L / 2.0)
        index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
        ps = sk.lay(sp, self.g, self.rec, self.ground, index, left := [], over := {}, lambda way: sm.same_place(house, edge, way))
        walls = [p for p in ps if p.role == "kit_wall"]
        self.assertEqual(len(walls), 4)
        self.assertLess(covered(walls, self.g.L), 0.5)
        self.assertEqual(left, [])
        self.assertNotIn("twin", over)

    def test_a_way_across_a_ways_own_wall_gets_a_gap_and_the_rest_stands(self):
        rec = dict(self.rec, doorway={"piece": "", "file": "", "family": self.rec["family"], "kit": ""})
        for u in (4.0, 12.0):
            w = corridor(self.g, u)
            index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
            ps = sk.lay(sp, self.g, rec, self.ground, index, over=(over := {}))
            self.assertTrue(ps, u)
            self.assertEqual(len(self.hits(ps, w)), 0, u)                     # T3: nothing stands in the way
            self.assertEqual(over, {}, u)

    def test_a_house_wall_with_a_door_stands_whole_beside_a_street_clear_of_its_face(self):
        from bake.side_pieces import way_clear
        composed, result = laid(*house_map(), self.ground)
        key = "f:east|h:west"
        g = result["geos"][key]
        rec = dict(composed["sides"][key], doorway={"piece": "", "file": "", "family": "building", "kit": "dwarven_hall"})
        free = sk.lay(sp, g, rec, self.ground, {})
        reach = max(sk.thin_of(p) for p in free if p.role == "kit_wall")
        for u in (2.0, g.L / 2.0, g.L - 2.0):
            for side in (1.0, -1.0):
                for gap in (0.05, -0.1):
                    w = corridor(g, u, along_side=True)
                    off = side * (w["hw"] + reach + gap)
                    w.update(cx=w["cx"] + g.nx * off, cy=w["cy"] + g.ny * off)
                    ps = sk.lay(sp, g, rec, self.ground, {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]})
                    self.assertEqual(len(ps), len(free) if gap > 0 else 0, (u, side, gap))
        for yaw, hits in ((0.0, 0), (math.pi / 2.0, 1)):
            wall = (np.array([yaw]), np.array([0.3]))
            got = way_clear.corridor_hits(*[np.array([v]) for v in (0.0, 2.0, 2.0, 3.0, 10.0)], self.ground.at, 0.0, 0.0, 1.0, 0.0, 1.3, 4.0, lying=wall)
            self.assertEqual(len(got), hits, yaw)

    def test_no_kits_panel_reaches_into_the_way_beside_it(self):
        self.addCleanup(sk.use, {"edges": [], "kit_table": KIT_TABLE})
        w = corridor(self.g, self.g.L / 2.0)
        for kit, table in installed_kits():
            sk.use(table)
            faces = {name: dressed(kit) for name in self.rec["faces"]}
            rec = dict(self.rec, faces=faces, doorway={"piece": "", "file": "", "family": "worked", "kit": kit})
            with self.subTest(kit=kit):
                ps = sk.lay(sp, self.g, rec, self.ground)
                self.assertTrue(ps)
                self.assertEqual(len(self.hits(ps, w)), 0)
                self.assertGreaterEqual(min(abs(p.u - self.g.L / 2.0) - p.wr for p in ps if p.role in (sk.KIT, sk.LINING)), w["hw"])

    def test_the_wall_tiles_the_side_outside_its_gaps(self):
        for length, gaps in ((16.0, [(8.0, 2.0)]), (16.0, [(4.0, 2.0)]), (16.0, [(0.0, 4.0)]), (24.0, [(6.0, 2.0), (18.0, 2.0)]), (16.0, []),
                             (22.63, [(11.315, 2.0)]), (48.0, [(24.0, 2.0)]), (10.7, []), (12.0, [(6.0, 2.0)]), (7.0, [(3.5, 2.0)])):
            slots = sk.gapped_slots(length, gaps)
            spans = sorted((u - w / 2.0, u + w / 2.0) for u, m, w in slots)
            free = [(lo, hi) for lo, hi in spans]
            self.assertTrue(all(b[0] >= a[1] - 1e-9 for a, b in zip(free, free[1:])))        # no two overlap
            for lo, hi in spans:
                self.assertTrue(all(hi <= c - h + 1e-9 or lo >= c + h - 1e-9 for c, h in gaps))       # none in a gap
            self.assertAlmostEqual(sum(hi - lo for lo, hi in spans) + sum(min(length, c + h) - max(0.0, c - h) for c, h in gaps), length)

    def test_a_bridges_way_or_one_along_the_side_leaves_the_wall_to_the_room(self):
        self.assertEqual(self.lay(corridor(self.g, self.g.L / 2.0, bridge=True, hw=6.0, hl=16.0)), [])
        self.assertEqual(self.lay(corridor(self.g, self.g.L / 2.0, True)), [])

    def test_a_way_beside_the_walls_end_leaves_it_no_gap(self):
        # FEAT.210 step 2: a small room's door near the corner of the room it opens into (Bree's 117674 by 117719's north wall): its way runs
        # beside the wall's end without crossing it; the wall stands whole, nothing in the way
        cx, cy = self.g.xy(self.g.L, 2.7)
        w = dict(corridor(self.g, self.g.L, True, hw=0.75, hl=2.31), cx=cx, cy=cy)
        ps = self.lay(w)
        walls = [p for p in ps if p.role == "kit_wall"]
        self.assertTrue(walls)
        self.assertEqual(len(self.hits(ps, w)), 0)
        self.assertLess(covered(walls, self.g.L), 0.5)                       # no gap

    def test_a_ways_own_wall_keeps_its_doorway_and_leaves_another_way_its_gap(self):
        # the sides block (2026-11-11): a long way's face on a line another room's way out crosses beside its doorway (the catacombs' 95233 north
        # under 123147's way south): the wall stands with its doorway's gap and the other's gap, nothing in either way, the gaps reported
        rec = dict(self.rec, doorway={"piece": "", "file": "", "family": self.rec["family"], "kit": ""})
        w = corridor(self.g, self.g.L / 2.0 - 1.8)
        index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
        left = []
        ps = sk.lay(sp, self.g, rec, self.ground, index, left)
        walls = [p for p in ps if p.role == "kit_wall"]
        self.assertTrue(walls)
        self.assertEqual(len(self.hits(ps, w)), 0)
        self.assertTrue(left and all(lo <= self.g.L / 2.0 - 1.8 <= hi for lo, hi in left))

    def test_a_wall_tiles_up_to_a_stretch_another_key_owns(self):
        for span in ((0.0, 5.3), (self.g.L - 6.7, self.g.L), (4.6, 9.4)):
            ps = sk.lay(sp, self.g, self.rec, self.ground, {}, yielded=[span])
            walls = [p for p in ps if p.role == "kit_wall"]
            self.assertTrue(walls, span)
            self.assertFalse([p for p in walls if p.u + p.ar > span[0] + 0.15 and p.u - p.ar < span[1] - 0.15], span)
            rest = [(0.0, span[0]), (span[1], self.g.L)]
            for lo, hi in rest:
                if hi - lo > 0.5:
                    self.assertGreater(sum(min(hi, p.u + p.ar) - max(lo, p.u - p.ar) for p in walls if lo < p.u < hi), (hi - lo) * 0.95, span)

    def test_a_wall_up_to_a_ceded_stretch_stands_whole_beside_a_way_clear_of_its_face(self):
        cx, cy = self.g.xy(self.g.L, 2.7)
        w = dict(corridor(self.g, self.g.L, True, hw=0.75, hl=2.31), cx=cx, cy=cy)
        index = {(int(math.floor(w["cx"] / CELL)), int(math.floor(w["cy"] / CELL))): [w]}
        span = (0.0, 5.3)
        ps = sk.lay(sp, self.g, self.rec, self.ground, index, [], {}, yielded=[span])
        walls = [p for p in ps if p.role == "kit_wall"]
        self.assertTrue(walls)
        self.assertEqual(len(self.hits(ps, w)), 0)
        self.assertFalse([p for p in walls if p.u - p.ar < span[1] - 0.15])
        self.assertGreater(sum(min(self.g.L, p.u + p.ar) - max(span[1], p.u - p.ar) for p in walls), (self.g.L - span[1]) * 0.95)
        whole = [p for p in sk.lay(sp, self.g, self.rec, self.ground, {}, yielded=[span]) if p.role == "kit_wall"]
        self.assertEqual(len(walls), len(whole), "the way runs clear of the wall's face, so the wall is not cut")

    def test_no_way_near_lays_the_whole_wall(self):
        self.assertEqual(len([p for p in self.lay() if p.role == "kit_wall"]), 4)


class Ways(unittest.TestCase):
    """A way through a kit wall on the land (S3.3 C): the kit's walls run to its gap and the doorway's piece stands in it, the room's leaf hangs
    there (the entrance's mesh); a secret's wall runs whole; a doorway that swaps its own meshes stays the room's."""
    KEY = "f:east|h:west"

    def setUp(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def flat(self, rooms_edges):
        return laid(*rooms_edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))

    def test_a_door_is_the_kits_arch_in_the_middle_between_its_walls(self):
        composed, result = self.flat(way_map())
        rec, ps, g = composed["sides"][self.KEY], result["pieces"][self.KEY], result["geos"][self.KEY]
        self.assertEqual(rec["blocker"], sk.KIT)
        self.assertTrue(ps and all(p.role in sk.ROLES for p in ps))              # no land frame, enclosure or join
        doors = [p for p in ps if p.role == "kit_door"]
        self.assertEqual(len(doors), 1)
        self.assertAlmostEqual(doors[0].u, g.L / 2.0)
        self.assertEqual(rec["entrance"]["along"], 0.0)                         # the leaf hangs where the arch stands
        self.assertEqual(result["entrances"][self.KEY][3], doors[0].mesh)
        walls = [p for p in ps if p.role in (sk.KIT, sk.LINING)]
        for side in (0, 1):
            one = [p for p in walls if abs(math.cos(p.yaw - math.atan2(g.nx, -g.ny) - side * math.pi) - 1.0) < 1e-6]
            self.assertLess(covered(one + doors, g.L), 0.9)
            self.assertFalse([p for p in one if abs(p.u - g.L / 2.0) < p.ar - 1e-6])     # no wall across the way
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_an_open_way_is_a_gap_in_the_walls(self):
        composed, result = self.flat(way_map("open", door=False, piece="", file=""))
        ps, g = result["pieces"][self.KEY], result["geos"][self.KEY]
        self.assertFalse([p for p in ps if p.role in ("kit_door", "kit_mouth")])
        spans = sorted((p.u - p.ar, p.u + p.ar) for p in ps if p.role == "kit_wall")
        self.assertTrue(all(hi <= g.L / 2.0 - 1.0 or lo >= g.L / 2.0 + 1.0 for lo, hi in spans))    # the middle stays open
        self.assertEqual(result["entrances"][self.KEY][3], "")

    def test_a_secret_keeps_its_doorway_whatever_its_leaf(self):
        # FIX.793 S3 (the user, 2026-12-02: "The cover of the secret should go away as soon as its discovered"): the bake lays no wall over a
        # way; a secret's doorway stands like any door's, its row too, and the game draws the cover in it until found (WayObject, FIX.794)
        for leaf in ("slab", "furniture", "cloth", "kit", "plank", "portcullis", "boulder"):
            composed, result = self.flat(way_map(secret=True, leaf=leaf))
            ps = result["pieces"][self.KEY]
            self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1, leaf)
            self.assertIn(self.KEY, result["entrances"], leaf)

    def test_a_doorway_that_swaps_its_own_meshes_stays_the_rooms(self):
        composed, result = self.flat(way_map(piece="client", file=""))
        self.assertEqual(composed["sides"][self.KEY], {"reason": "kit_client"})
        self.assertFalse(result["pieces"].get(self.KEY))

    def test_one_post_where_the_doorway_meets_the_wall_round_the_corner(self):
        _, result = self.flat(way_map())
        posts = [p for ps in result["pieces"].values() for p in ps if p.role == "kit_post"]
        self.assertEqual(len(posts), 4)                                         # the house's four corners, once each: no second pillar

    def test_the_way_piece_is_drawn_from_its_file(self):
        _, result = self.flat(way_map())
        table = sk.table(sk.names([p for v in result["pieces"].values() for p in v]))
        facts = table["meshes"]["kit:dungeonkit/gate"]
        self.assertTrue(os.path.exists(os.path.join(HERE, facts["path"][len("res://"):])))

    def test_an_open_way_in_a_stone_wall_is_a_doorway_with_no_leaf(self):
        rooms, edges = way_map("open", door=False, piece="", file="", kit="")
        edges[0]["closure_a"] = {"kind": "stone"}
        # the edge bake's answer (KitFace.doorway(): the side's arch, here a place stating dungeon's, FIX.793 T2); the side stage lays it as given (r8a)
        edges[0]["doorway"].update(piece="gate", file="dungeonkit/gate", arch="dungeonkit/gate", of="gate")
        composed, result = self.flat((rooms, edges))
        rec, ps = composed["sides"][self.KEY], result["pieces"][self.KEY]
        doors = [p for p in ps if p.role == "kit_door"]
        self.assertEqual([p.mesh for p in doors], ["kit:dungeonkit/gate"])         # the arch, not a bare gap (FEAT.144 T11/T12)
        self.assertEqual(rec["entrance"]["state"], "none")
        self.assertEqual(result["entrances"][self.KEY][3], doors[0].mesh)

    def test_a_mouths_file_is_the_edge_bakes(self):
        """A tunnel's mouth into a cavern (piece gate_rock): its file is the edge bake's (KitFace.way_piece(): the orcs' hacked opening where the
        kit has a doorway, D3b; tests/edge_kinds_smoke.gd), kept as given, never chosen again here (FIX.793 T2)."""
        for file in ("wallkits/orcish/gate", "cavekit/gate-rock"):
            e = {"kind": "open", "door": False, "doorway": {"piece": "gate_rock", "file": file, "family": "natural", "kit": "orcish", "arch": "wallkits/orcish/gate"}}
            self.assertEqual((sk.doorless(e)["piece"], sk.doorless(e)["file"]), ("gate_rock", file))

    def test_a_road_through_a_dwarven_wall_is_laid_as_the_edge_gives_it(self):
        # S4b B11b: a way with no leaf through a kit's wall is the KIT's arch, a doorway prop's gap the prop alone: KitFace.doorway() decides both
        # (tests/edge_kinds_smoke.gd doorway_owner()); the side stage reads the edge's doorway and decides neither again (r8a)
        for way in ({"piece": "gate", "file": "house_parts/dwarven/gate", "family": "worked", "kit": "dwarven_hall", "arch": "house_parts/dwarven/gate", "of": "gate"},
                    {"piece": "", "file": "", "family": "worked", "kit": "dwarven_hall", "arch": "house_parts/dwarven/gate"}):
            for extra in ({}, {"through": True}, {"doorway_prop": {"kind": "archway", "dropped": False}}):
                e = {"kind": "open", "door": False, "doorway": dict(way), **extra}
                self.assertEqual(sk.doorless(e), way, extra)

    def test_a_kit_ways_leaf_is_the_kits_fitted_to_its_doorway(self):
        """FEAT.217: the door's baked look (DoorLook: a kit leaf) hangs in the kit's doorway at the size of its clear opening, never wider than the gap;
        the header row carries it; the opening is the edge's doorway.opening (FIX.922)."""
        rooms, edges = way_map()
        edges[0]["door"].update(leaf="kit", kit="dwarven_hall", material="stone")
        composed, result = self.flat((rooms, edges))
        ent = composed["sides"][self.KEY]["entrance"]
        self.assertEqual((ent["frame"], ent["leaf"], ent["material"]), ("kit_doorway", "kit", "stone"))
        self.assertEqual(ent["opening"], [OPENING["width"], OPENING["height"]])
        self.assertLessEqual(ent["opening"][0], ent["width"])
        self.assertEqual(result["entrances"][self.KEY][4], {"frame": "kit_doorway", "opening": ent["opening"]})
        # FIX.922: the opening is the edge's (KitFace.doorway() writes WayOpening's), read as it is; none written, none made up
        own = {"doorway": {"piece": "gate", "file": "house_parts/dwarven/gate", "kit": "dwarven_hall", "opening": {"width": 1.5, "height": 3.05, "shape": "arch"}}}
        self.assertEqual(sk.clear_of(own), [1.5, 3.05])
        self.assertEqual(sk.clear_of({"doorway": {"piece": "gate_rock", "kit": ""}}), [])

    def test_a_kit_ways_secret_keeps_its_doorway_and_an_open_way_hangs_nothing(self):
        composed, _ = self.flat(way_map(secret=True, leaf="slab"))      # FIX.793 S3: a slab is a leaf like any, in the kit's doorway
        ent = composed["sides"][self.KEY]["entrance"]
        self.assertEqual(ent["frame"], "kit_doorway")
        composed, _ = self.flat(way_map(secret=True))           # FIX.512: a secret's door leaf in its doorway, no slab once found by default
        ent = composed["sides"][self.KEY]["entrance"]
        self.assertEqual(ent["frame"], "kit_doorway")
        self.assertNotIn("found_leaf", ent)
        composed, _ = self.flat(way_map("open", door=False, piece="", file=""))
        ent = composed["sides"][self.KEY]["entrance"]
        self.assertEqual((ent["frame"], ent["leaf"]), ("none", "none"))

    def test_a_doorway_prop_in_the_way_is_its_only_arch(self):
        rooms, edges = way_map("open", door=False, piece="", file="", kit="")
        edges[0]["closure_a"] = {"kind": "stone"}
        edges[0]["doorway_prop"] = {"kind": "archway", "dropped": False}
        _, result = self.flat((rooms, edges))
        self.assertFalse([p for p in result["pieces"][self.KEY] if p.role in ("kit_door", "kit_mouth")])


def way_in_map(piece="gate", file="dungeonkit/gate", secret=False, look="door"):
    """An open field (f) whose east side is a Portal's way into a building's space (side_portals.one_face(): one face, `kit_across` the
    building's wall), its stone side the field's (KitFace: the door's wall), the field's other sides closed with no facts."""
    rooms = {"f": room(0, 0)}
    way = {"a": "f", "b": "", "dir_a": "east", "dir_b": "", "kind": "drawn", "key": "f:east|", "way_kind": "portal", "closure_a": {"kind": "stone"},
           "kit_a": stone(), "kit_across": dict(stone("building"), roofed=True), "doorway": {"piece": piece, "file": file, "family": "worked"},
           "discovery": {"secret": secret}, "exit_a": True, "portal": {"look": look, "space": "space:s"},
           "door": {"family": "", "flags": [], "secret": secret, "size": 1.0, "leaf": "kit", "material": "timber"}}
    return rooms, [way] + [closed("f", s) for s in ("north", "west", "south")]


class WayIn(unittest.TestCase):
    """FEAT.211: an open field's way into built stone or a cave (a Portal's way in) is that building's front, drawn by the bake: the kit's arch
    with the wall's ends either side and an entrance row, or, with no piece of the kit's, a plain gap between the wall's ends; never the low
    field wall's gap. A way-in model keeps its front, a secret is never framed (D4): both keep the field wall."""
    KEY = "f:east|"

    def setUp(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def flat(self, rooms_edges):
        return laid(*rooms_edges, ground_of(lambda X, Y: np.full(X.shape, 10.0)))

    def test_a_way_into_a_building_is_the_kits_arch_between_its_walls(self):
        composed, result = self.flat(way_in_map())
        self.assertEqual(composed["sides"][self.KEY]["blocker"], sk.KIT)
        ps, g = result["pieces"][self.KEY], result["geos"][self.KEY]
        doors = [p for p in ps if p.role == "kit_door"]
        self.assertEqual(len(doors), 1)
        self.assertAlmostEqual(doors[0].u, g.L / 2.0)
        self.assertTrue([p for p in ps if p.role == "kit_wall" and p.u < g.L / 2.0] and [p for p in ps if p.role == "kit_wall" and p.u > g.L / 2.0])
        self.assertEqual(result["entrances"][self.KEY][3], doors[0].mesh)
        self.assertEqual(result["entrances"][self.KEY][4]["frame"], "kit_doorway")

    def test_with_no_piece_of_the_kits_it_is_a_plain_gap_between_the_walls_ends(self):
        _, result = self.flat(way_in_map(piece="", file=""))
        ps, g = result["pieces"][self.KEY], result["geos"][self.KEY]
        self.assertFalse([p for p in ps if p.role in ("kit_door", "kit_mouth")])
        walls = [p for p in ps if p.role == "kit_wall"]
        self.assertTrue([p for p in walls if p.u < g.L / 2.0] and [p for p in walls if p.u > g.L / 2.0])
        self.assertTrue(all(p.u + p.ar <= g.L / 2.0 - 1.0 or p.u - p.ar >= g.L / 2.0 + 1.0 for p in walls))     # the middle stays open
        self.assertIn(self.KEY, result["entrances"])

    def test_a_side_the_hand_leaves_open_keeps_the_way_through_a_kits_wall_where_the_hand_moved_it(self):
        rooms, edges = way_in_map(piece="", file="")
        way = {k: v for k, v in edges[0].items() if k != "door"}
        way.update(closure_a={"kind": "none"}, portal=dict(way["portal"], face="a", hand_front={"along": 3.0}))
        faces = {"a": {"room": "f", "frame": "world", "window": {"at": [0.0, 0.2], "width": 4.0}}, "b": {"room": "s", "frame": "space:s"}}
        sides = []
        for stated in (frozenset(), frozenset({("f", "east")})):
            world = pw.make_world(rooms)
            world.update(plates={}, hand_open=stated, way_sides={self.KEY: {"faces": faces}})
            sides.append(sc.compose(world, [way, *edges[1:]])["sides"][self.KEY])
        self.assertEqual((sides[0]["blocker"], sides[0]["entrance"]["at"]), (sk.KIT, [16.0, 8.2]))
        self.assertEqual(sides[1], sides[0])

    def test_a_model_or_a_secret_keeps_the_field_wall(self):
        world = {"rooms": {"f": room(0, 0)}}
        self.assertEqual(sk.decide(world, way_in_map()[1][0]), "lay")
        self.assertEqual(sk.decide(world, way_in_map(look="model")[1][0]), "field")
        self.assertEqual(sk.decide(world, way_in_map(secret=True)[1][0]), "field")
        self.assertEqual(sk.decide(world, dict(way_in_map()[1][0], kit_across=stone())), "field")       # an open space across: the field's gap


class DrawnLookGate(unittest.TestCase):
    """FIX.922 (the wide12bake side_draw_smoke red, 2026-12-05): a look whose gate is a model (KitFace.doorway()'s `drawn`, DoorwayOpenings.look_models())
    names its piece by that model, so the header's kits table measures what SideKitDraw draws; a built look's gate keeps the look's name."""

    def test_a_modelled_look_gate_is_its_model(self):
        rec = {"doorway": {"file": "look/timber/gate", "drawn": "wallkits/timber/gate", "piece": "gate"}}
        self.assertEqual(sk.door_mesh(rec, "1:north|2:south"), "kit:wallkits/timber/gate")

    def test_a_built_look_gate_keeps_its_name(self):
        rec = {"doorway": {"file": "look/earth/gate", "drawn": "", "piece": "gate"}}
        self.assertEqual(sk.door_mesh(rec, "1:north|2:south"), "kit:look/earth/gate")


class DoorwayBesideItsCourse(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})
        self.addCleanup(sk.use, {"edges": []})

    def gate(self, edge_of, fn, file="dungeonkit/gate", door=False, built=True, flight=("", "")):
        rooms, edges = house_map()
        at = next(i for i, e in enumerate(edges) if e["key"] == edge_of)
        edges[at] = dict(edges[at], kind="opening", way_kind="door" if door else "open", discovery={"secret": False}, exit_a=True, exit_b=True,
                         doorway={"piece": "gate", "file": file, "family": "worked", "opening": dict(OPENING, depth=0.9)})
        if door:
            edges[at]["door"] = {"family": "", "flags": [], "secret": False, "size": 1.0, "leaf": "kit"}
        if any(flight):
            edges[at].update(exit_a=False, exit_b=False, flight_a=flight[0], flight_b=flight[1])
        if not built:
            edges[at].update({k: dict(edges[at][k], built=False) for k in ("kit_a", "kit_b") if k in edges[at]})
        composed, result = laid(rooms, edges, ground_of(fn))
        ps = result["pieces"][edge_of]
        (door, *cover), walls = [p for p in ps if p.role == "kit_door"], [p for p in ps if p.role == sk.KIT]
        for p in cover:
            self.assertTrue(p.z + p.h <= door.z + 1e-3 or p.z >= door.z + door.h - sk.TIER_SINK - 1e-3, "the wall stands in the doorway")
        self.assertTrue(walls)
        _, shift = sk.fit_of(composed["sides"][edge_of], edge_of, door.mesh[4:])
        self.result, self.laid = result, (composed, result)
        return door, walls, shift

    def leaf_in(self, edge_of, side, fn):
        door, _, _ = self.gate(edge_of, fn)
        rows = {edge_of: {"key": edge_of, "faces": {"a": {"room": edge_of.split(":")[0], "dir": side}}}}
        answers = sp.face_walls(self.result, [], rows, {})[0]
        return door, answers[edge_of]["faces"]["a"]["near"]

    def test_beside_the_lifted_course_alone_it_takes_that_courses_foot_and_offset(self):
        door, walls, shift = self.gate("h:north|", lambda X, Y: np.where(Y > 0.5 * CELL, 0.0, 10.0))
        self.assertTrue(all(w.lift > 0.0 for w in walls), "the made side has no lower course")
        self.assertEqual({round(w.z + sk.TIER_SINK, 6) for w in walls}, {round(door.z, 6)})
        for wall in walls:
            self.assertAlmostEqual(door.v - wall.v, shift, delta=sk.SEAM_STEP + 1e-3)
            self.assertNotEqual(wall.v, 0.0)

    def test_nothing_is_open_over_the_wide_gate_and_nothing_of_it_is_stretched(self):
        for fn in (lambda X, Y: 10.0 + 0.0 * X, lambda X, Y: np.where(Y > 0.5 * CELL, 0.0, 10.0)):
            door, walls, _ = self.gate("h:north|", fn, "house_parts/dwarven/gate-wide")
            width, height = sk.bounds("house_parts/dwarven/gate-wide")[:2]
            self.assertGreaterEqual(door.z + door.h + 0.01, max(w.z + w.h for w in walls if "wall-half" in w.mesh))
            self.assertAlmostEqual(door.h, height, places=3)
            self.assertGreaterEqual(width, sk.WAY_GAP)

    def test_the_leafs_place_in_the_doorway_moves_with_it(self):
        level, level_near = self.leaf_in("h:north|", "north", lambda X, Y: 10.0 + 0.0 * X)
        stepped, stepped_near = self.leaf_in("h:north|", "north", lambda X, Y: np.where(Y > 0.5 * CELL, 0.0, 10.0))
        moved = abs(stepped.v - level.v)
        self.assertGreater(moved, 0.0)
        self.assertAlmostEqual(stepped_near - level_near, moved, places=3)

    def test_between_two_level_rooms_it_keeps_its_place(self):
        door, walls, shift = self.gate("f:east|h:west", lambda X, Y: 10.0 + 0.0 * X)
        self.assertEqual((door.z, door.lift), (10.0, 0.0))
        self.assertAlmostEqual(abs(door.v), abs(shift), places=3)
        self.assertLessEqual({w.v for w in walls}, {0.0, sk.SEAM_STEP})

    def test_where_a_lower_course_stands_beside_it_it_keeps_the_line(self):
        door, walls, shift = self.gate("h:north|", lambda X, Y: np.where(Y > 0.5 * CELL, 20.0, 10.0))
        self.assertTrue(any(w.lift == 0.0 for w in walls), "the made side has a lower course")
        self.assertEqual(door.lift, 0.0)
        self.assertAlmostEqual(abs(door.v), abs(shift), places=3)


    def test_a_gate_with_its_own_floor_is_seated_on_the_floor_the_course_stands_for(self):
        over = lambda X, Y: np.where(Y > 0.5 * CELL, 0.0, 10.0)
        with mock.patch.object(sk.model_floor, "own_floor", return_value=[0.0, 0.02]):
            door, walls, _ = self.gate("h:north|", over)
        self.assertAlmostEqual(door.z + 0.02, 10.0 + surface_rank.offset(sk.model_floor.LAYER), places=4)
        self.assertNotAlmostEqual(door.z, walls[0].z, places=3)
        self.assertEqual(door.lift, walls[0].lift)

    def test_the_bay_in_front_of_a_moved_gate_reaches_as_far_as_the_gate(self):
        door, _, _ = self.gate("h:north|", lambda X, Y: np.where(Y > 0.5 * CELL, 0.0, 10.0))
        composed, result = self.laid
        key = "h:north|"
        rec, g = composed["sides"][key], result["geos"][key]
        home = {key: {"geos": result["geos"]}}
        faces = {"a": {"room": "h", "dir": "north"}}
        gap = {key: [0.0, 4.0, "portal", "", {"frame": "none"}]}
        bays = sp.own_bays(key, faces, result["pieces"], {key: dict(rec, blocker=sk.KIT)}, home, gap)
        self.assertEqual(bays["a"]["reach"], sp.kit_across(rec, key, g, "north", door.moved)["reach"])
        self.assertNotEqual(bays["a"]["reach"], sp.kit_across(rec, key, g, "north", 0.0)["reach"])

    def test_the_offset_of_a_moved_gate_cannot_be_left_out(self):
        for function in (sp.kit_across, sk.reach_of, sk.jambs_of, sk.into_rooms):
            self.assertIs(inspect.signature(function).parameters["moved"].default, inspect.Parameter.empty, function.__name__)

    def test_a_doors_gate_on_its_rooms_floor_stays_beside_a_stretched_course(self):
        door, walls, shift = self.gate("h:north|", lambda X, Y: np.where(Y > 0.5 * CELL, 8.5, 10.0), door=True)
        self.assertEqual({(w.lift, round(w.z, 3)) for w in walls}, {(0.0, 8.5)}, "the made side has one stretched course")
        self.assertAlmostEqual(door.z + door.h, 10.0 - sk.TIER_SINK + sk.bounds(door.mesh[4:])[1], places=3)
        self.assertAlmostEqual(abs(door.v), abs(shift), places=3)
        self.assertEqual(door.moved, 0.0)

    def test_a_raised_doors_gate_follows_the_lifted_course_a_little_below_its_floor(self):
        for drop in (0.02, 0.08, sstand.FLOOR_AGREE / 2.0):
            door, walls, shift = self.gate("h:north|", lambda X, Y, drop=drop: np.where(Y > 0.5 * CELL, 0.0, np.where(np.abs(X - CELL) < 1.5, 10.0, 10.0 - drop)),
                                           door=True)
            self.assertTrue(all(w.lift > 0.0 for w in walls), "the made side has no lower course")
            with self.subTest(drop=drop):
                self.assertAlmostEqual(door.z, walls[0].z + sk.TIER_SINK, places=3)
                self.assertAlmostEqual(door.v - walls[0].v, shift, places=3)
                self.assertAlmostEqual(door.h, sk.bounds(door.mesh[4:])[1], places=3)

    def test_a_stairs_door_stands_on_the_lower_floor_where_its_flight_begins(self):
        for high in (3.0, 6.0):
            ground = lambda X, Y, high=high: np.where(Y > 0.5 * CELL, 0.0, high)
            raised = self.gate("h:north|", ground, door=True)[0]
            for flight in (("down", ""), ("", "up")):
                door = self.gate("h:north|", ground, door=True, flight=flight)[0]
                with self.subTest(high=high, flight=flight):
                    self.assertGreater(raised.z, high - 2.0 * sk.TIER_SINK)
                    self.assertAlmostEqual(door.z, 0.0, places=3)
                    self.assertAlmostEqual(door.h, sk.bounds(door.mesh[4:])[1], places=3)

    def test_below_the_foot_of_every_course_it_takes_the_lowest_ones_foot_and_offset(self):
        for opened in (True, False):
            door, walls, shift = self.gate("h:north|", lambda X, Y: np.where((Y > 0.5 * CELL) & (X < CELL), 0.0, 10.0), door=opened)
            self.assertEqual({w.lift > 0.0 for w in walls}, {True, False}, "one flank drops, the other is level")
            low = min(walls, key=lambda w: w.z)
            self.assertAlmostEqual(door.z, low.z + sk.TIER_SINK, places=3, msg=opened)
            self.assertAlmostEqual(door.v - low.v, shift, places=3, msg=opened)
            self.assertNotEqual(low.v, 0.0)
            self.assertAlmostEqual(door.h, sk.bounds(door.mesh[4:])[1], places=3, msg=opened)

    def test_a_dip_under_the_gate_alone_that_floors_agree_over_leaves_it_there(self):
        dip = sstand.FLOOR_AGREE / 2.0
        door, walls, _ = self.gate("h:north|", lambda X, Y: np.where((np.abs(X - CELL) < 1.5) & (Y > 0.5 * CELL - 1.2), 10.0 - dip, 10.0))
        self.assertAlmostEqual(door.z, 10.0 - dip, places=3)
        self.assertTrue(all(w.z > door.z for w in walls), "the made gate stands under every course's foot")
        self.assertEqual((door.lift, door.moved, door.held_up), (0.0, 0.0, False))

    def test_a_moved_gate_is_not_stretched_down_a_drop_that_reaches_under_it(self):
        door, _, _ = self.gate("h:north|", lambda X, Y: np.where(Y > 0.5 * CELL - 1.6, 0.0, 10.0))
        self.assertAlmostEqual(door.z, 10.0, places=3)
        self.assertAlmostEqual(door.h, sk.bounds(door.mesh[4:])[1], places=3)

    def test_the_wall_under_a_doorway_over_a_deep_drop_is_stacked_and_only_its_lowest_course_stands_on_the_land(self):
        key = "f:east|h:west"
        with mock.patch.object(sk, "stands_on", return_value=[True, True]), mock.patch.object(sk, "chosen_face", return_value="b"):
            door, walls, _ = self.gate(key, lambda X, Y: np.where(X < 0.5 * CELL, 0.0, 16.0), door=True)
        under = sorted((p for p in self.result["pieces"][key] if p.role == door.role and p is not door and p.z < door.z - sk.TIER_SINK), key=lambda p: p.z)
        beside = sorted({round(w.z, 3) for w in walls if w.z < door.z - 2.0 * sk.TIER_SINK})
        self.assertGreater(len(beside), 1, "the drop is tall enough for more than one course")
        self.assertEqual(sorted({round(p.z, 3) for p in under}), beside, "the courses under the door are those beside it")
        for p in under:
            self.assertEqual(p.lift > 0.0, p.z > under[0].z + sk.SEAM_STEP, p.z)
            self.assertLessEqual(p.z + p.h, door.z + sk.TIER_SINK + sk.SEAM_STEP)

    def test_between_two_level_rooms_a_trench_under_the_line_leaves_it_in_place(self):
        for opened in (True, False):
            door, walls, shift = self.gate("f:east|h:west", lambda X, Y: np.where(np.abs(X - 0.5 * CELL) < 1.5, 0.0, 10.0),
                                           door=opened, built=False)
            self.assertTrue(all(w.lift > 0.0 for w in walls), "the made side has no lower course")
            self.assertAlmostEqual(door.z, 10.0, places=3, msg=opened)
            self.assertAlmostEqual(abs(door.v), abs(shift), places=3, msg=opened)
            self.assertAlmostEqual(door.h, sk.bounds(door.mesh[4:])[1], places=3, msg=opened)
            self.assertEqual(door.moved, 0.0)

    def test_a_blind_arch_beside_the_lifted_course_alone_takes_its_foot_and_offset(self):
        rooms, edges = house_map()
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        key = "h:north|"
        rec = dict(composed["sides"][key], blind={"piece": "gate", "file": "dungeonkit/gate", "family": "worked"})
        doc = {"sides": dict(composed["sides"], **{key: rec}), "runs": composed["runs"]}
        ps = sp.run(world, edges, doc, ground_of(lambda X, Y: np.where(Y > 0.5 * CELL, 0.0, 10.0)))["pieces"][key]
        arch = next(p for p in ps if p.role == "kit_door")
        wall = next(p for p in ps if p.role == sk.KIT)
        self.assertAlmostEqual(arch.z, wall.z + sk.TIER_SINK, places=3)
        self.assertAlmostEqual(arch.v - wall.v, sk.fit_of(rec, key, arch.mesh[4:], True)[1], places=3)
        self.assertNotEqual(wall.v, 0.0)


class DoorwayInItsWall(unittest.TestCase):
    """FIX.1195, FIX.1221: the piece in a way stands in the one wall laid beside it, the owner's module and the other face's lining: its middle on the
    wall's middle, never past either face, in the wall of the kit that lays it there and no other's."""

    KEY = "f:east|h:west"
    BOXES = {"wallkits/thick/wall-half": (-1.0, 0.0), "wallkits/thin/wall-half": (-0.6, 0.0), "wallkits/shared/deep": (-0.7, 0.7),
             "wallkits/shared/aside": (-0.7, 1.99), "wallkits/shared/slim": (-0.1, 0.1)}

    def setUp(self):
        table = {name: {"base": "worked", "files": {"wall_half": name + "/wall-half"}} for name in ("thick", "thin")}
        sk.use({"edges": [], "kit_table": table})
        self.addCleanup(sk.use, {"edges": []})
        held = mock.patch.object(sk, "box", side_effect=lambda f: ([-2.0, 0.0, self.BOXES[f][0]], [2.0, 4.15, self.BOXES[f][1]]))
        held.start()
        self.addCleanup(held.stop)

    def rec(self, kit, file, causes=("building", "stone"), depth=1.0, **across):
        face = {"look": ["", -1.0, "", [1.0, 1.0, 1.0]], "kit": kit, "family": "worked", "pack": "", "under_rock": False}
        return {"faces": {"a": dict(face, cause=causes[0]), "b": dict(face, cause=causes[1], **across)},
                "doorway": {"file": file, "opening": {"width": 2.0, "height": 3.0, "depth": depth}}}

    def test_one_file_stands_in_the_wall_of_each_kit_that_lays_it(self):
        for kit, owner in (("thick", 0.5), ("thin", 0.3)):
            for file in ("deep", "aside"):
                for causes, near in ((("building", "stone"), "a"), (("stone", "building"), "b")):
                    rec, far = self.rec(kit, "wallkits/shared/" + file, causes), "b" if near == "a" else "a"
                    self.assertEqual(sk.wall_span(rec, self.KEY), {near: owner, far: sk.LINING_DEPTH})
                    reach = sk.reach_of(rec, self.KEY, 0.0)
                    self.assertAlmostEqual(reach[near], owner, places=2, msg=(kit, file, near))
                    self.assertAlmostEqual(reach[far], sk.LINING_DEPTH, places=2, msg=(kit, file, near))

    def test_a_piece_moved_across_reaches_further_into_the_room_it_moved_toward(self):
        for causes in (("building", "stone"), ("stone", "building")):
            rec = self.rec("thick", "wallkits/shared/slim", causes)
            line, moved = sk.jambs_of(rec, self.KEY, 0.0), sk.jambs_of(rec, self.KEY, -0.5)
            self.assertAlmostEqual(moved["a"] - line["a"], 0.5, places=3, msg=causes)
            self.assertAlmostEqual(line["b"] - moved["b"], 0.5, places=3, msg=causes)

    def test_a_slim_piece_keeps_its_depth_in_the_walls_middle(self):
        rec = self.rec("thick", "wallkits/shared/slim")
        scale, shift = sk.fit_of(rec, self.KEY, "wallkits/shared/slim")
        self.assertEqual(scale, 1.0)
        self.assertAlmostEqual(shift, -(0.5 - sk.LINING_DEPTH) / 2.0, places=3)

    def test_a_wall_with_rock_behind_it_has_no_lining_and_the_piece_ends_with_it(self):
        rec = self.rec("thick", "wallkits/shared/deep", rock_behind=True)
        self.assertEqual(sk.wall_span(rec, self.KEY), {"a": 0.5, "b": 0.0})
        self.assertEqual(sk.reach_of(rec, self.KEY, 0.0), {"a": 0.5, "b": 0.0})

    def test_a_leaf_stands_within_the_piece_on_either_face(self):
        for file in ("deep", "aside"):
            rec = self.rec("thick", "wallkits/shared/" + file)
            jambs, reach = sk.jambs_of(rec, self.KEY, 0.0), sk.reach_of(rec, self.KEY, 0.0)
            self.assertTrue(all(jambs[f] <= reach[f] for f in "ab"), (file, jambs, reach))
            self.assertGreater(jambs["a"] + jambs["b"], 0.0, "the leaf has room between the jambs")
        self.assertIsNone(sk.jambs_of(self.rec("thick", "", depth=0.0), self.KEY, 0.0))

    def test_a_blind_arch_keeps_out_of_the_far_face(self):
        rec = self.rec("thick", "wallkits/shared/deep")
        scale, shift = sk.fit_of(rec, self.KEY, "wallkits/shared/deep", blind=True)
        self.assertEqual((round(1.4 * scale, 2), shift), (1.0, 0.0))


class AcrossALooksGate(unittest.TestCase):
    def test_a_modelled_looks_gate_is_as_deep_as_its_model(self):
        for look, model in wall_kits.look_gates()["models"].items():
            self.assertEqual(sk.across_box("look/%s/gate" % look), sk.across_box(model), look)

    def test_a_look_without_a_model_is_as_deep_as_the_built_gate(self):
        half = wall_kits.look_gates()["depth"] / 2.0
        self.assertEqual(sk.across_box("look/logs/gate"), (-half, half))


class LaidDoorway(unittest.TestCase):
    def test_every_laid_doorways_middle_is_the_middle_of_the_wall_beside_it(self):
        sk.use({"edges": [], "kit_table": KIT_TABLE})
        self.addCleanup(sk.use, {"edges": []})
        for file in ("dungeonkit/gate", "house_parts/dwarven/gate", "house_parts/dwarven/gate-ruined", "wallkits/elven/gate-open", "wallkits/timber/gate"):
            _, result = laid(*way_map(file=file), ground_of(lambda X, Y: np.full(X.shape, 10.0)))
            key = "f:east|h:west"
            ps, g = result["pieces"][key], result["geos"][key]

            def across(p, g=g):
                lo, hi = (-sk.LINING_DEPTH, 0.0) if p.role == sk.LINING else sk.across_box(p.mesh[4:].partition(":")[0])
                turn = 1.0 if math.cos(p.yaw - math.atan2(g.nx, -g.ny)) > 0 else -1.0
                return sorted(p.v + turn * z * p.deep for z in (lo, hi))
            door = next(p for p in ps if p.role == "kit_door")
            beside = [across(p) for p in ps if p.role in (sk.KIT, sk.LINING) and p.mesh[4:].partition(":")[0].endswith("wall-half")]
            wall = (min(s[0] for s in beside), max(s[1] for s in beside))
            stands = across(door)
            self.assertAlmostEqual(sum(stands) / 2.0, sum(wall) / 2.0, delta=0.05, msg=file)
            self.assertGreaterEqual(stands[0], wall[0] - 0.01, file)
            self.assertLessEqual(stands[1], wall[1] + 0.01, file)


if __name__ == "__main__":
    unittest.main()


OPENING = {"width": 2.7, "height": 3.4, "shape": "arch"}       # a doorway's opening as KitFace.doorway() writes it (WayOpening, FIX.922)


def way_map(kind="opening", door=True, piece="gate", file="dungeonkit/gate", secret=False, kit="dwarven_hall", leaf="kit"):
    """house_map() with a way through the field's side of the house (KitFace.annotate()'s `doorway`, S3.3 C): a door, an open way or a secret."""
    rooms, edges = house_map(kit)
    way = dict(edges[0], kind=kind, way_kind="door" if door else "open",
               doorway={"piece": piece, "file": file, "family": "worked", **({"opening": dict(OPENING)} if file else {})},
               discovery={"secret": secret}, exit_a=True, exit_b=True)
    if door:
        way["door"] = {"family": "", "flags": [], "secret": secret, "size": 1.0, "leaf": leaf}
    return rooms, [way] + edges[1:]
