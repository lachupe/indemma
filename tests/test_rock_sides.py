"""A side between a room the cave shell draws and a built room of its frame (fact side.rock_side, bake/side_pieces/rock_sides.py, FIX.2246): the cave's rock draws
the cave's side, the built room's own wall, arch and lining its own, and no gap is left between them. Measured on made-up maps, the cave as either face of the edge.

    python3 -m unittest tests.test_rock_sides
"""
import copy
import os
import sys
import unittest
from unittest import mock

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]
from test_cave_shell import place, room  # noqa: E402

from bake.cave_shell import mesh  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.coarse_plan import plan_world  # noqa: E402
from bake.edges import doorway_openings, kit_face  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
from bake.side_pieces import rock_sides, side_frames, side_pieces  # noqa: E402
from bake.side_pieces import side_kits as sk  # noqa: E402
from bake.tools import cave_shell_census as census  # noqa: E402
from bake.ways import way_records  # noqa: E402
from tests import test_side_frames as frame_maps  # noqa: E402
from tests import test_side_kits as side_kit_maps  # noqa: E402
from tools import door_fit  # noqa: E402

HEWN_FILES = "house_parts/hewn/"
TOLD = {"c": {"frame": "f", "watery": False, "sky": "underground", "undrawn": False}, "h": {"frame": "f", "watery": False, "sky": "roofed", "undrawn": False}}
BODY_WIDE = 1.0
KEYS = {"a": "c:east|h:west", "b": "h:east|c:west"}


def cave_face():
    return {"cause": "cave", "family": "natural", "kit": "cut_rock", "face_kit": "cut_rock", "hewn": True, "plain": False, "built": True, "roofed": True,
            "look": "", "palette": "afab98", "saturation": 0.2, "tint": [1.0, 1.0, 1.0], "pack": wall_kits.packs()["natural"]}


def built_face(kit="dwarven_hall"):
    return {"cause": "building", "family": "worked", "kit": kit, "face_kit": kit, "hewn": False, "plain": False, "built": True, "roofed": True, "inner": True,
            "look": "", "palette": "b5ab98", "saturation": 0.2, "tint": [1.0, 1.0, 1.0], "pack": ""}


def hewn_doorway():
    file = kit_face.model_file(wall_kits.path_of("cut_rock", "gate"))
    return {"piece": "gate", "file": file, "arch": file, "drawn": file, "family": "natural", "kit": "cut_rock", "of": "gate", "opening": doorway_openings.of(file)}


def edge(cave, kind="closed", kit="dwarven_hall", **more):
    built = "b" if cave == "a" else "a"
    e = {"key": KEYS[cave], cave: "c", built: "h", "dir_a": "east", "dir_b": "west", "kind": kind, "kit_" + cave: cave_face(), "kit_" + built: built_face(kit),
         "owned_by": {"room": "c", "by": "cave"}, "side_kit": "cut_rock"}
    return {**e, **({"doorway": hewn_doorway(), "way_kind": "open", "exit_a": True, "exit_b": True} if kind != "closed" else {}), **more}


def table_of(*edges, rows=None):
    return {"edges": list(edges), "frames": {"f": {"rooms": ["c", "h"]}}, "sides": {"rows": rows or {}}}


def settled(e, told=None, rooms=frozenset("c")):
    table = table_of(copy.deepcopy(e))
    return rock_sides.settle(table, rooms, told or TOLD), table["edges"][0]


class TheOwner(unittest.TestCase):
    def test_the_caves_face_is_the_rocks_and_the_wall_the_built_rooms(self):
        for cave in KEYS:
            for kind in ("closed", "open", "opening"):
                count, e = settled(edge(cave, kind))
                self.assertEqual((count, e[rock_sides.FIELD], e["owned_by"], e["side_kit"]), (1, cave, {"room": "h", "by": "rock"}, "dwarven_hall"), (cave, kind))

    def test_a_cave_in_a_halls_masonry_is_the_rocks_as_one_in_hewn_stone_is(self):
        for cave in KEYS:
            for kit in ("dwarven_hall", "dwarven_hall_ruined"):
                hall = {**edge(cave, "open"), "kit_" + cave: dict(cave_face(), kit=kit, face_kit=kit), "doorway": dict(hewn_doorway(), file="house_parts/dwarven/gate")}
                count, e = settled(hall)
                self.assertEqual((count, e[rock_sides.FIELD], e["owned_by"]["room"], e["doorway"]), (1, cave, "h", hall["doorway"]), (cave, kit))
            bare = {**edge(cave), "kit_" + cave: dict(cave_face(), kit="dwarven_cavern", face_kit="dwarven_cavern")}
            self.assertEqual(settled(bare), (0, bare), cave)

    def test_a_hewn_arch_gives_way_to_the_built_rooms_own(self):
        for cave in KEYS:
            _count, e = settled(edge(cave, "open"))
            self.assertIn(e["doorway"]["file"], {file for _stands, file, _opening in rock_sides.own_gates(e, built_face())})
            self.assertEqual(e["doorway"]["opening"], doorway_openings.of(e["doorway"]["file"]))
            self.assertEqual(rock_sides.gate_of(e)["file"], e["doorway"]["file"])

    def test_an_arch_that_is_not_hewn_stays(self):
        file = kit_face.model_file(wall_kits.path_of("old_stone", "gate"))
        stated = dict(hewn_doorway(), file=file, arch=file, drawn=file, kit="old_stone", family="worked", opening=doorway_openings.of(file))
        for cave in KEYS:
            _count, e = settled(edge(cave, "open", doorway=stated))
            self.assertEqual(e["doorway"], stated)
            self.assertIsNone(rock_sides.gate_of(e))

    def test_the_way_row_has_the_same_gate(self):
        old = hewn_doorway()["opening"]
        for cave in KEYS:
            e = edge(cave, "open")
            window = {"width": old["width"], "height": old["height"], "depth": 1.0}
            row = {"frame": {"kind": "kit_gate", "file": old, "piece": "gate"}, "opening": old, "faces": {f: {"window": dict(window)} for f in "ab"},
                   "leaf": {"kind": "none"}}
            table = table_of(e, rows={e["key"]: row})
            rock_sides.settle(table, {"c"}, TOLD)
            got, cut = way_records.sides(table)[e["key"]], table["edges"][0]["doorway"]
            self.assertEqual((got["frame"]["file"], got["opening"]), (cut["file"], cut["opening"]))
            self.assertEqual({(face["window"]["width"], face["window"]["height"]) for face in got["faces"].values()}, {(cut["opening"]["width"], cut["opening"]["height"])})

    def hung(self, kit, cave):
        """(edge, way row) of a door of the cave's hewn rock into a built room of `kit`, once settled."""
        old = hewn_doorway()["opening"]
        size = [old["width"], old["height"]]
        e = edge(cave, "opening", kit=kit, door={"named": "", "leaf": "kit", "material": "rock", "kit": "cut_rock", "family": "", "by": {"material": "the cave's"}})
        faces = {f: {"window": {"width": size[0], "height": size[1], "depth": 1.0}} for f in "ab"}
        leaf = {"kind": "kit", "material": "rock", "size": size, "opening": dict(old), "hinge": "b", "per_face": {f: {} for f in "ab"}}
        table = table_of(e, rows={e["key"]: {"frame": {}, "opening": dict(old), "faces": faces, "leaf": leaf}})
        rock_sides.settle(table, {"c"}, TOLD)
        return table["edges"][0], way_records.sides(table)[e["key"]]

    def test_the_leaf_fits_the_gate_it_moves_to_and_is_none_of_the_caves_rock(self):
        fitted, kept = set(), set()
        for kit in wall_kits.table()["kits"]:
            for cave in KEYS:
                e, row = self.hung(kit, cave)
                gate = rock_sides.gate_of(e)
                if not gate:
                    self.assertEqual((e["doorway"], row["leaf"]["size"]), (hewn_doorway(), [e["doorway"]["opening"][x] for x in ("width", "height")]), kit)
                    kept.add(kit)
                    continue
                self.assertTrue(gate.get("model"), kit)
                fitted.add(kit)
                self.assertEqual(door_fit.misfit(row, e), "", (kit, cave))
                self.assertGreaterEqual(row["opening"]["width"], BODY_WIDE, kit)
                self.assertNotEqual(row["leaf"]["material"], "rock", kit)
                self.assertEqual(row["leaf"]["material"], e["door"]["material"], kit)
        self.assertIn("bree_board_blind", fitted)
        self.assertIn("bree_stone_blind", fitted)
        self.assertIn("dwarven_cavern", kept, "a square leaf in an arch")
        self.assertIn("tharbad_town", kept, "a leaf out of its shape")
        self.assertFalse(fitted & kept)

    def test_every_other_side_is_left_as_it_is(self):
        def told(**more):
            return {**TOLD, "h": {**TOLD["h"], **more}}
        cavern = edge("a", kit_a=dict(cave_face(), kit="", face_kit="", rock_kit="dwarven_cavern"))
        bare = {k: v for k, v in edge("a").items() if k != "kit_b"}
        for name, e, facts, rooms in (("two shell rooms", edge("a"), TOLD, {"c", "h"}), ("no shell room", edge("a"), TOLD, set()), ("on water", edge("a"), told(watery=True), {"c"}),
                                      ("another frame", edge("a"), told(frame="g"), {"c"}), ("an entrance under the sky", edge("a", "open"), told(sky="open"), {"c"}),
                                      ("a room without a wall", bare, TOLD, {"c"}),
                                      ("a cave's face of bare rock, which the game draws as the cave's", cavern, TOLD, {"c"})):
            self.assertEqual(settled(e, facts, rooms), (0, e), name)

    def many(self):
        """Settled and other sides, each with its way row: {key: (edge, row)}."""
        cut, out = hewn_doorway(), {}
        for n, (cave, kind) in enumerate((cave, kind) for cave in KEYS for kind in ("closed", "open", "opening")):
            built = "b" if cave == "a" else "a"
            e = dict(edge(cave, kind), key=KEYS[cave].replace("c:", "c%d:" % n).replace("h:", "h%d:" % n), **{cave: "c%d" % n, built: "h%d" % n}, owned_by={"room": "c%d" % n, "by": "cave"})
            out[e["key"]] = (e, {"frame": {"kind": "kit_gate", "file": cut["file"], "piece": "gate"}, "opening": dict(cut["opening"]), "faces": {"a": {}, "b": {}}, "leaf": {"kind": "none"}})
        other = dict(edge("a", "open"), kit_a=built_face("dwarven_cavern"))
        out[other["key"]] = (other, {"frame": {"kind": "kit_gate"}, "opening": {}, "faces": {}, "leaf": {"kind": "none"}})
        return out

    def settle_in(self, keys, times=1):
        made = copy.deepcopy(self.many())
        table = table_of(*(made[k][0] for k in keys), rows={k: made[k][1] for k in keys})
        cave, told = {k for e in table["edges"] for k in (e["a"], e["b"]) if k[0] == "c"}, {k: TOLD[k[0]] for e in table["edges"] for k in (e["a"], e["b"])}
        table["frames"]["f"]["rooms"] = sorted(told)
        counts = [rock_sides.settle(table, cave, told) for _ in range(times)]
        return counts, {e["key"]: e for e in table["edges"]}, way_records.sides(table)

    def test_settled_twice_is_settled_once(self):
        keys = sorted(self.many())
        once, twice = self.settle_in(keys), self.settle_in(keys, 2)
        self.assertEqual(once[0], [6])
        self.assertEqual(twice[0], [6, 6])
        self.assertEqual(once[1:], twice[1:])

    def test_the_order_of_the_edges_does_not_matter(self):
        keys = sorted(self.many())
        first = self.settle_in(keys)
        self.assertEqual(first[0], [6])
        for order in (keys[::-1], keys[3:] + keys[:3], keys[1::2] + keys[::2]):
            self.assertEqual(self.settle_in(order), first)

    def test_no_edge_and_no_way_row_is_lost_or_added(self):
        keys = sorted(self.many())
        _counts, edges, rows = self.settle_in(keys)
        self.assertEqual((sorted(edges), sorted(rows)), (keys, keys))


def fact(text, culture="", walls="", **more):
    """The baked fact of a room of these words, by a reading of who built it and how it tells what the walls are of."""
    return {"text": text, "watery": False, "undrawn": False, "sky": "underground", "look": {"materials": {"culture": culture, "how": {"walls": walls}}}, **more}


MADE = {"smooth words, no maker": fact("a passage . the walls are perfectly smooth."),
        "a dwarven wall that is told": fact("a hall . the walls are of plain grey granite.", "dwarven", "stated"),
        "ornament on a dwarven wall": fact("a home . a band is carved as an ornament along the walls.", "dwarven"),
        "smooth walls and a rough floor": fact("a hall . polished walls rise over a rough floor.", "dwarven", "stated")}
NOT_MADE = {"rough words of a dwarven wall": fact("a tunnel . the walls are only rough and jagged rock.", "dwarven", "stated"),
            "no word on the walls": fact("a tunnel . it is dark here.", "dwarven", "building"),
            "a told wall no dwarf built": fact("a cave . the walls are of black stone.", "", "stated"),
            "ornament with no maker": fact("a cave . someone hung an ornament on the wall."),
            "only the floor is smooth": fact("a tunnel . the walls are pocked, yet the floor of the cavern is smooth and even."),
            "no reading": {"text": "", "watery": False, "undrawn": False, "sky": "underground"}}


class TheWorkedRooms(unittest.TestCase):
    """A cave room whose words tell of worked walls keeps the stone it shows in a frame that is told to, and nowhere else."""

    def facts(self, cave):
        return {"c": cave, "h": fact("a hall .")}

    def settled_by(self, cave, kind="open", face="a", times=1, kept=("f",)):
        table = table_of(edge(face, kind))
        told = side_pieces.told_of(table, self.facts(cave), kept)
        return [rock_sides.settle(table, {"c"}, told) for _ in range(times)], table["edges"][0]

    def test_a_worked_room_is_left_as_it_is_and_every_other_changes(self):
        for face in KEYS:
            for kind in ("closed", "open"):
                for why, said in MADE.items():
                    self.assertEqual(self.settled_by(said, kind, face), ([0], edge(face, kind)), (why, face, kind))
                for why, said in NOT_MADE.items():
                    counts, e = self.settled_by(said, kind, face)
                    self.assertEqual((counts, e[rock_sides.FIELD]), ([1], face), (why, face, kind))

    def test_worked_walls_are_the_rocks_too_where_no_frame_keeps_them(self):
        for face in KEYS:
            for kind in ("closed", "open"):
                for why, said in {**MADE, **NOT_MADE}.items():
                    for kept in ((), ("another",)):
                        counts, e = self.settled_by(said, kind, face, kept=kept)
                        self.assertEqual((counts, e[rock_sides.FIELD], e["owned_by"]), ([1], face, {"room": "h", "by": "rock"}), (why, face, kind, kept))

    def test_the_words_of_the_built_room_do_not_count(self):
        table = table_of(edge("a"))
        self.assertEqual(rock_sides.settle(table, {"c"}, side_pieces.told_of(table, {"c": NOT_MADE["no reading"], "h": MADE["smooth words, no maker"]}, ("f",))), 1)

    def test_settled_twice_is_settled_once(self):
        for said in (*MADE.values(), *NOT_MADE.values()):
            (once,), first = self.settled_by(said)
            counts, second = self.settled_by(said, times=2)
            self.assertEqual((counts, second), ([once, once], first))

    def test_the_storey_marks_the_sides_the_edge_table_marks(self):
        """side_frames.lay_storey() marks the edges it leaves to others anew, by the rooms the side stage hands it (base["rock"])."""
        for face in KEYS:
            for why, said in {**MADE, **NOT_MADE}.items():
                asked = []
                rock = {"rooms": ["c"], "watery": [], "worked": ["c"] if said in MADE.values() else []}

                def mark(e, rooms, watery, made, asked=asked, face=face, to=rock_sides.marked):
                    asked.append(to(edge(face), rooms, watery, made).get(rock_sides.FIELD))
                    return e

                with mock.patch.object(rock_sides, "marked", mark), mock.patch.object(side_frames.side_open, "left_to_tower", return_value=[edge(face)]):
                    self.lay(rock)
                self.assertEqual(asked, [self.settled_by(said, "closed", face)[1].get(rock_sides.FIELD)], (why, face))

    def lay(self, rock):
        table, facts = frame_maps.frame_table(2, (0, 1))
        edges_of = {}
        for e in table["edges"]:
            edges_of.setdefault(e["a"], []).append(e)
        base = dict(plan_world.make_world(facts), rock=rock)
        side_frames.lay_storey(base, table["frames"][frame_maps.FRAME]["rooms"], ["s1r0", "s1r1"], edges_of)


class ThePieces(unittest.TestCase):
    def record(self, e):
        rooms = {k: {"x": x, "y": 0, "z": 0, "terrain": terrain, "region": "r", "floor": 10.0, "text": ""} for k, x, terrain in (("c", 0, "CAVERN"), ("h", 1, "INDOORS"))}
        sk.TABLE.update({kit: wall_kits.row(kit) for kit in ("cut_rock", "dwarven_hall")})
        return sk.record({"rooms": rooms, "underground": ()}, e)

    def test_only_the_built_room_has_a_wall_on_the_side(self):
        for cave in KEYS:
            built = "b" if cave == "a" else "a"
            for kind in ("closed", "open"):
                rec = self.record(settled(edge(cave, kind))[1])
                self.assertEqual(rec["faces"][built]["kit"], "dwarven_hall", (cave, kind))
                self.assertFalse(rec["faces"][cave].get("kit"), (cave, kind))
                self.assertTrue(rec["faces"][cave]["rock_behind"] and rec["rock_side"], (cave, kind))
                self.assertEqual(rec["post"], "dwarven_hall")

    def standing(self, e):
        """{who made it: the pieces laid} on the side of settled or raw edge `e`: the cave kit's, the built room's."""
        rooms = {"c": side_kit_maps.room(0, 0, "CAVERN"), "h": side_kit_maps.room(1 if e["key"] == KEYS["a"] else -1, 0, "INDOORS")}
        flat = side_kit_maps.ground_of(lambda X, _Y: np.full(X.shape, 10.0))
        with mock.patch.dict(sk.TABLE, {kit: wall_kits.row(kit) for kit in ("cut_rock", "dwarven_hall")}):
            _composed, result = side_kit_maps.laid(rooms, [e], flat)
        pieces = result["pieces"][e["key"]]
        self.assertEqual(result["failures"]["T1"], [])
        return pieces

    def test_no_hewn_piece_stands_and_the_built_wall_covers_the_side(self):
        for cave in KEYS:
            pieces = self.standing(settled(edge(cave))[1])
            self.assertEqual([p.mesh for p in pieces if HEWN_FILES in p.mesh or p.role == sk.LINING], [], cave)
            self.assertLess(side_kit_maps.covered([p for p in pieces if p.role == "kit_wall"], CELL), 0.1, cave)
            self.assertTrue([p for p in self.standing(edge(cave)) if HEWN_FILES in p.mesh], cave)

    def test_the_way_keeps_the_built_rooms_wall_and_arch(self):
        for cave in KEYS:
            pieces = self.standing(settled(edge(cave, "open"))[1])
            self.assertEqual([p.mesh for p in pieces if HEWN_FILES in p.mesh or p.role == sk.LINING], [], cave)
            self.assertEqual(len([p for p in pieces if p.role == "kit_door" and "dwarven/gate" in p.mesh]), 1, cave)
            self.assertTrue([p for p in pieces if p.role == "kit_wall"], cave)
            self.assertTrue([p for p in self.standing(edge(cave, "open")) if HEWN_FILES in p.mesh], cave)

    def test_an_unsettled_side_shows_the_fault(self):
        for cave in KEYS:
            rec = self.record(edge(cave))
            self.assertEqual((rec["faces"][cave]["kit"], rec["post"]), ("cut_rock", "cut_rock"))
            self.assertNotIn("rock_side", rec)


WIDTH, HEIGHT = 2.8, 3.45
STEP_IN = 0.05


class TheRock(unittest.TestCase):
    """Lines of sight on the shell alone: what the built wall does not cover, its arch, is all that may be open."""

    def cave(self, west, way, walled=True):
        """A cave room (1) and a built room (2) beside it, in the west or the east of it, with an open way between them or none."""
        built = room(2, 9 if west else 11, 10, owner="built", chamber=False)
        p = place([room(1, 10, 10), room(3, 10, 11)], [("1", "3")])
        p.rooms["2"] = built
        side = "west" if west else "east"
        if way:
            p.stubs.append(("1", R.STEP[side], "open", "2"))
            half = 8.0 if side == "east" else -8.0
            window = {"width": WIDTH, "height": HEIGHT, "depth": 1.1}
            p.windows = [("1", side, dict(window, at=[half, 0.0]), "2"), ("2", "east" if west else "west", dict(window, at=[-half, 0.0]), "1")]
        if walled:
            p.walled = frozenset({frozenset(("1", "2"))})
        return p, R.shared_side(p.rooms["1"], built), 1.0 if west else -1.0

    def open_points(self, p, side, into, arch):
        """(outside the arch, inside it) the points of the side (along it from its middle, height) no rock hides from three places in the cave room."""
        view = {name: (part[0], part[-1]) for name, part in mesh.build(StoreyField(p, 0)).items()}
        x, middle = side[0], (side[1] + side[3]) / 2.0
        half = arch[0] / 2.0 + STEP_IN if arch else 0.0
        out, inside = [], []
        for eye in (-3.0, 0.0, 3.0):
            for u in np.arange(-7.8, 7.9, 0.4):
                for h in np.arange(0.3, 6.5, 0.45):
                    start, end = np.array((x + into * 7.0, 1.7, -(middle + eye))), np.array((x - into * STEP_IN, h, -(middle + u)))
                    if census.sight(start, end, view, tuple(view)) is None:
                        (inside if arch and abs(u) < half and h < arch[1] + STEP_IN else out).append((round(float(u), 2), round(float(h), 2)))
        return out, inside

    def test_the_rock_closes_round_the_arch_from_both_rooms(self):
        for west in (True, False):
            p, side, into = self.cave(west, True)
            out, inside = self.open_points(p, side, into, (WIDTH, HEIGHT))
            self.assertEqual(out, [], "from the cave, %s" % west)
            self.assertGreater(len(inside), 10, "the way is open")
            f = StoreyField(p, 0)
            hollow = mesh.jamb_runs(f, side, (into, 0.0), None, (8.0,))[1]
            self.assertTrue(hollow)
            self.assertEqual(self.uncovered(f, side, into, hollow), [], west)

    def uncovered(self, f, side, into, hollow):
        """The points of the cave's hollow at the side, round the arch, where the rock turns no face to the built room."""
        low, high, _sills = mesh.jambs(f)
        view = {"low": (low[0], low[1]), "high": (high[0], high[1])}
        out = []
        for a, b in hollow:
            for along in np.arange(a + 0.1, b, 0.3):
                for h in np.arange(0.2, 4.6, 0.3):
                    if abs(along - 8.0) < WIDTH / 2.0 + STEP_IN and h < HEIGHT + STEP_IN:
                        continue
                    y = -(side[1] + along)
                    if census.sight(np.array((side[0] - into, h, y)), np.array((side[0] + into, h, y)), view, tuple(view)) is not True:
                        out.append((round(float(along), 2), round(float(h), 2)))
        return out

    def test_a_shell_that_does_not_know_the_built_wall_leaves_gaps(self):
        for west in (True, False):
            p, side, into = self.cave(west, True, walled=False)
            self.assertTrue(self.open_points(p, side, into, (WIDTH, HEIGHT))[0], west)
            f = StoreyField(p, 0)
            self.assertTrue(self.uncovered(f, side, into, mesh.jamb_runs(f, side, (into, 0.0), None, (8.0,))[1]), west)

    def test_a_worked_room_opens_to_the_built_rooms_arch_and_no_wider(self):
        for west in (True, False):
            for width, off in ((1.5, 0.0), (2.8, 0.0)):
                p, side, into = self.cave(west, True)
                for name in ("1", "3"):
                    p.rooms[name].owner = "worked"
                p.windows = [(k, way, dict(window, width=width), far) for k, way, window, far in p.windows]
                p.rooms["1"].crossings = {R.STEP["west" if west else "east"]: (side[0], side[1] + 8.0 + off)}
                f = StoreyField(p, 0)
                runs, gaps = mesh.jamb_runs(f, side, (into, 0.0), None, (8.0 + off,))
                self.assertEqual((len(runs), len(gaps)), (2, 1), (west, width, off))
                self.assertTrue(np.allclose(gaps[0], (8.0 + off - width / 2.0, 8.0 + off + width / 2.0), atol=0.05), (west, width, off, gaps))
                parts = mesh.build(f)
                self.assertEqual([len(found) for found in mesh.loose_edges(f, parts)], [0, 0], (west, width, off))
                view = {name: (part[0], part[-1]) for name, part in parts.items()}
                for h in (0.4, 1.5, 2.5):
                    for along in (-width / 2.0 + 0.1, 0.0, width / 2.0 - 0.1):
                        y = -(side[1] + 8.0 + off + along)
                        self.assertIsNone(census.sight(np.array((side[0] + into * 2.5, h, y)), np.array((side[0] - into * STEP_IN, h, y)), view, tuple(view)), (west, width, off, along, h))

    def test_a_closed_side_is_rock_from_the_cave(self):
        for west in (True, False):
            p, side, into = self.cave(west, False)
            self.assertEqual(self.open_points(p, side, into, None)[0], [], west)

    def test_an_opened_closed_side_is_seen(self):
        for west in (True, False):
            p, side, into = self.cave(west, True)
            self.assertTrue(self.open_points(p, side, into, None)[0], west)


if __name__ == "__main__":
    unittest.main()
