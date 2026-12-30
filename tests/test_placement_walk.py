import contextlib
import io
import json
import math
import pathlib
import sys
import tempfile
import unittest
from unittest import mock

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from bake.shared.mapxml import MapExit, MapRoom  # noqa: E402
from tools.placement_walk import floors, prepare  # noqa: E402

BACK = {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}


def known(ways, one_way=(), flags=None, hidden=()):
    exits = {}
    for a, way, b in ways:
        exits.setdefault(a, []).append((way, b))
        exits.setdefault(b, [])
        if (a, way, b) not in one_way and a != b:
            exits[b].append((BACK[way], a))
    out = {}
    for room, leads in exits.items():
        made = tuple(MapExit(way, (to,), tuple((flags or {}).get((room, way), ())), ("HIDDEN",) if (room, way) in hidden else (), None) for way, to in leads)
        out[room] = MapRoom(room, f"Room {room}", "", "", 0, 0, 0, *[""] * 9, (), (), made)
    return out


def placement(**rooms):
    return {"rooms": {name[1:]: {"at": [x, y], "z": z, "parts": parts or [[x, y, 1, 1]]} for name, (x, y, z, parts) in rooms.items()}}


def path(a, way, b, *pieces, **more):
    return {"id": f"{a}-{b}", "way": [a, way, b], "title": f"{a} to {b}",
            "pieces": [{"name": f"p{n}", "points": points, "width_m": width} for n, (points, width) in enumerate(pieces)], **more}


def stage(given, ways, paths=(), drops="", **more):
    rooms = known(ways, **more)
    files = [("roads.json", {"paths": list(paths)}, "d" * 64)] if paths else []
    with tempfile.TemporaryDirectory() as folder:
        verdicts = None
        if drops:
            verdicts = pathlib.Path(folder) / "verdicts.csv"
            verdicts.write_text(f"pair,verdict\n{drops},open edge\n")
        return prepare.prepare(given, "a" * 64, "made.json", files, verdicts, rooms, set(more.get("hidden", ())))


def link(made, a, way):
    return next(dict(zip(("a", "way", "b", "kind", "route", "note", "legs"), k, strict=True)) for k in made["links"] if k[0] == a and k[1] == way)


def on_floor(made, point, ends):
    x, y, z = point
    for room in ends:
        entry = made["rooms"][room]
        if abs(entry["z"] - z) <= floors.FOOT and floors.inside(entry["floor"], x, y, floors.SLACK):
            return True
    return any(abs(height - z) <= floors.FOOT for route in made["routes"] for strip in route["strips"] for height in floors.strip_heights(strip, x, y, floors.SLACK))


class Walks(unittest.TestCase):

    def assertWalks(self, made):
        for a, way, b, kind, _, note, legs in made["links"]:
            if kind not in prepare.WALKED:
                self.assertEqual(legs, [], f"{a} {way}: {kind} must not be walked")
                self.assertTrue(note, f"{a} {way}: {kind} says why")
                continue
            self.assertLess(math.dist(legs[0][0], made["rooms"][a]["stand"]), 0.01)
            self.assertLess(math.dist(legs[-1][-1], made["rooms"][b]["stand"]), 0.01)
            for leg in legs:
                for point in floors.samples(leg):
                    self.assertTrue(on_floor(made, point, (a, b)), f"{a} {way} {b}: no floor at {point}")

    def test_every_exit_is_told_once_as_the_map_has_it(self):
        ways = [("1", "east", "2"), ("2", "north", "3"), ("1", "west", "4"), ("1", "south", "1"), ("2", "down", "9")]
        rooms = placement(r1=(0, 0, 0, None), r2=(1, 0, 0, None), r3=(1, 1, 1.2, None), r4=(-3, 0, 0, None))
        made = stage(rooms, ways, one_way=[("1", "south", "1")])
        self.assertEqual(sorted((a, way, b) for a, way, b, *_ in made["links"]),
                         sorted((r.id, e.dir, t) for r in known(ways, one_way=[("1", "south", "1")]).values() if r.id != "9" for e in r.exits for t in e.to))
        self.assertEqual([link(made, a, way)["kind"] for a, way in (("1", "east"), ("2", "north"), ("1", "west"), ("1", "south"), ("2", "down"))],
                         ["level", "step", "incomplete", "jump", "outside"])
        self.assertWalks(made)

    def test_a_fall_or_a_random_way_is_never_walked(self):
        rooms = placement(r1=(0, 0, 0, None), r2=(1, 0, 0, None))
        for flag in ("FALL", "RANDOM"):
            made = stage(rooms, [("1", "east", "2")], flags={("1", "east"): (flag,)})
            self.assertEqual((link(made, "1", "east")["kind"], link(made, "2", "west")["kind"]), ("jump", "level"))

    def test_a_room_on_the_wrong_side_is_not_walked(self):
        made = stage(placement(r1=(0, 0, 0, None), r2=(1, 0, 0, None)), [("1", "north", "2")])
        self.assertEqual(link(made, "1", "north")["kind"], "incomplete")
        self.assertIn("other way", link(made, "1", "north")["note"])

    def test_rooms_at_two_heights_need_a_drawn_stair(self):
        ways = [("1", "up", "2")]
        rooms = placement(r1=(0, 0, 0, None), r2=(2, 0, 6, None))
        self.assertEqual(link(stage(rooms, ways), "1", "up")["kind"], "incomplete")
        stair = path("1", "up", "2", ([[4, 0, 0], [14, 0, 3]], 3), ([[14, 0, 3], [18, 0, 3]], 4), ([[18, 0, 3], [26, 0, 6]], 3))
        made = stage(rooms, ways, [stair])
        up, down = link(made, "1", "up"), link(made, "2", "down")
        self.assertEqual((up["kind"], down["kind"]), ("proposed", "proposed"))
        self.assertEqual(up["legs"], [leg[::-1] for leg in reversed(down["legs"])])
        self.assertWalks(made)

    def test_a_path_that_hangs_over_its_room_is_not_walked(self):
        rooms = placement(r1=(0, 0, 0, None), r2=(2, 0, 0, None))
        made = stage(rooms, [("1", "east", "2")], [path("1", "east", "2", ([[6, 0, 1.5], [26, 0, 0]], 3))])
        self.assertEqual(link(made, "1", "east")["kind"], "incomplete")
        self.assertIn("no floor under the way", made["routes"][0]["broken"])
        self.assertWalks(made)

    def test_a_path_with_a_missing_bend_is_not_walked(self):
        rooms = placement(r1=(0, 0, 0, None), r2=(3, 0, 0, None))
        made = stage(rooms, [("1", "east", "2")], [path("1", "east", "2", ([[7, 0, 0], [20, 0, 0]], 3), ([[24, 0, 0], [42, 0, 0]], 3))])
        self.assertIn("no floor under the way", link(made, "1", "east")["note"])

    def test_a_path_through_another_floor_is_not_walked(self):
        rooms = placement(r1=(0, 0, 0, None), r2=(3, 0, 0, None), r3=(1.5, 0, 1.2, None))
        made = stage(rooms, [("1", "east", "2"), ("2", "north", "3")], [path("1", "east", "2", ([[7, 0, 0], [42, 0, 0]], 3))])
        self.assertIn("through the floor of room 3", link(made, "1", "east")["note"])

    def test_a_road_down_through_the_hall_opens_its_floor(self):
        ways = [("1", "down", "2"), ("1", "north", "3")]
        rooms = placement(r1=(0, 0, 0, [[0, 0, 2, 2]]), r2=(2, 0, -8, None), r3=(0, 1.5, 0, None))
        made = stage(rooms, ways, [path("1", "down", "2", ([[-10, 0, 0], [25, 0, -8]], 5))])
        self.assertEqual(link(made, "1", "down")["kind"], "proposed")
        self.assertWalks(made)
        hall = made["rooms"]["1"]
        self.assertFalse(floors.inside(hall["floor"], 0, 0))
        self.assertTrue(floors.inside(hall["floor"], *hall["stand"][:2]))

    def test_a_fold_jumps_on_a_landing_only(self):
        ways = [("1", "down", "2")]
        rooms = placement(r1=(0, 0, 0, None), r2=(2, -8, -6, None))
        first = ([[4, 0, 0], [12, 0, -3]], 3), ([[12, 0, -3], [16, 0, -3]], 4)
        second = ([[16, -128, -3], [20, -128, -3]], 4), ([[20, -128, -3], [28, -128, -6]], 3)
        fold = {"after_piece": "p1", "offset_m": [0, -128, 0]}
        made = stage(rooms, ways, [path("1", "down", "2", *first, *second, fold=fold)])
        self.assertEqual([len(link(made, a, way)["legs"]) for a, way in (("1", "down"), ("2", "up"))], [2, 2])
        self.assertIn("fold", link(made, "1", "down")["note"])
        self.assertWalks(made)
        with self.assertRaisesRegex(prepare.Refused, "slope"):
            stage(rooms, ways, [path("1", "down", "2", *first, ([[16, -128, -3], [28, -128, -6]], 3), fold=fold)])
        with self.assertRaisesRegex(prepare.Refused, "offset"):
            stage(rooms, ways, [path("1", "down", "2", *first, *second, fold=dict(fold, offset_m=[0, -100, 0]))])

    def test_a_hidden_way_has_a_closed_rim_and_a_lid(self):
        ways = [("1", "down", "2"), ("1", "north", "3")]
        rooms = placement(r1=(0, 0, 0, [[0, 0, 2, 2]]), r2=(2, 0, -8, None), r3=(0, 1.5, 0, None))
        made = stage(rooms, ways, [path("1", "down", "2", ([[-10, 0, 0], [25, 0, -8]], 5))], hidden=[("1", "down"), ("1", "north")])
        hall = [s for s in made["shut"] if s["room"] == "1"]
        lid = next(s for s in hall if s["secret"] == [["1", "down"]])["lid"]
        self.assertTrue(floors.inside(lid, 0, 0))
        door = next(s for s in hall if ["1", "north"] in s["secret"])["edges"]
        self.assertAlmostEqual(sum(high - low for _, _, low, high in door), 16.0)
        open_rim = [e for e in made["rooms"]["1"]["edges"] if e[0] == 1 and e[1] == 16.0]
        self.assertAlmostEqual(sum(high - low for _, _, low, high in open_rim), 16.0)


def places_in(value, at=()):
    yield at
    if isinstance(value, dict | list):
        for key in value if isinstance(value, dict) else range(len(value)):
            yield from places_in(value[key], (*at, key))


def with_junk(value, at, junk):
    if not at:
        return junk
    made = value.copy()
    made[at[0]] = with_junk(value[at[0]], at[1:], junk)
    return made


class Refusals(unittest.TestCase):

    def setUp(self):
        self.ways = [("1", "east", "2")]
        self.rooms = placement(r1=(0, 0, 0, None), r2=(2, 0, 0, None))

    def refused(self, why, given=None, paths=(), **more):
        with self.assertRaisesRegex(prepare.Refused, why):
            stage(given or self.rooms, self.ways, paths, **more)

    def test_input_that_does_not_fit_the_map(self):
        self.refused("not on this map", placement(r1=(0, 0, 0, None), r7=(1, 0, 0, None)))
        self.refused("no rooms", {"rooms": {}})
        self.refused("not a number", placement(r1=(0, 0, math.nan, None)))
        self.refused("without a size", placement(r1=(0, 0, 0, [[0, 0, 0, 1]])))
        good = ([[7, 0, 0], [25, 0, 0]], 3)
        self.refused("no exit north", paths=[path("1", "north", "2", good)])
        self.refused("lacks", paths=[path("1", "east", "5", good)])
        self.refused("already have a path", paths=[path("1", "east", "2", good), path("2", "west", "1", good)])
        self.refused("open edge", paths=[path("1", "east", "2", good)], drops="1-2")
        self.refused("fewer than two points", paths=[path("1", "east", "2", ([[7, 0, 0]], 3))])

    def test_roads_made_for_another_placement(self):
        with self.assertRaisesRegex(prepare.Refused, "made for placement"):
            prepare.prepare(self.rooms, "a" * 64, "made.json", [("roads.json", {"scenario_sha256": "b" * 64, "paths": []}, "")], None, known(self.ways), set())

    def prepared(self, folder, given, roads, verdicts="pair,verdict\n3-4,clear line\n"):
        files = {"made.json": given, "roads.json": roads, "verdicts.csv": verdicts}
        for name, content in files.items():
            (folder / name).write_bytes(content if isinstance(content, bytes) else (content if name.endswith("csv") else json.dumps(content)).encode())
        out, said = folder / "stage.json", io.StringIO()
        out.unlink(missing_ok=True)
        with contextlib.redirect_stderr(said), contextlib.redirect_stdout(io.StringIO()), mock.patch("bake.shared.mapxml.rooms_of", return_value=known(self.ways).values()):
            code = prepare.main([f"--placement={folder / 'made.json'}", f"--paths={folder / 'roads.json'}", f"--verdicts={folder / 'verdicts.csv'}", "--map=made", f"--out={out}"])
        self.assertEqual(out.exists(), code == 0)
        self.assertEqual("refused: " in said.getvalue(), code == 2)
        return code, said.getvalue()

    def whole_input(self):
        self.ways = [("1", "east", "2"), ("2", "east", "3"), ("3", "east", "4"), ("4", "east", "5")]
        given = placement(r1=(0, 0, 0, None), r2=(3, 0, 0, None), r3=(6, 0, 0, None), r4=(9, 0, 0, None), r5=(12, 0, 0, None))
        given["proposed_roads"] = {"2-3": {"points": [[55, 0, 0], [89, 0, 0]], "half_width_m": [2, 1.5]}}
        given["lines"] = {"3-4": {"points": [[103, 0, 0], [137, 0, 0]]}}
        given["gentler_lines"] = {"4-5": {"points": [[151, 0, 0], [185, 0, 0]]}}
        fold = {"after_piece": "p0", "offset_m": [8, 0, 0]}
        road = path("1", "east", "2", ([[7, 0, 0], [16, 0, 0]], 3), ([[24, 0, 0], [41, 0, 0]], 3), fold=fold, holds=["open"])
        road["pieces"][1]["widths"] = [3, 4]
        return given, {"scenario_sha256": "", "paths": [road]}

    def test_every_misshapen_entry_is_accepted_or_refused_never_a_crash(self):
        given, roads = self.whole_input()
        with tempfile.TemporaryDirectory() as name:
            folder = pathlib.Path(name)
            self.assertEqual(self.prepared(folder, given, roads)[0], 0)
            for which, whole in (("placement", given), ("roads", roads)):
                for at in places_in(whole):
                    for junk in (None, "x", 7, -1e300, 10**400, True, [], ["x"], [[]], {}, {"x": 1}):
                        with self.subTest(file=which, at=at, junk=str(junk)[:20]):
                            made = with_junk(whole, at, junk)
                            self.prepared(folder, made if which == "placement" else given, made if which == "roads" else roads)

    def test_a_misshapen_entry_is_named(self):
        given, roads = self.whole_input()
        road = roads["paths"][0]
        piece = road["pieces"][0]
        with tempfile.TemporaryDirectory() as name:
            folder = pathlib.Path(name)
            for changed, why in (
                (["x"], "roads.json is not an object"), ({"paths": {}}, "roads.json paths is not a list"), ({"paths": ["x"]}, "a path is not an object"),
                ({"paths": [dict(road, pieces={})]}, "1-2 pieces is not a list"), ({"paths": [dict(road, pieces=["x"])]}, "1-2 piece is not an object"),
                ({"paths": [dict(road, pieces=[dict(piece, points="x")])]}, "piece points is not a list"),
                ({"paths": [dict(road, pieces=[dict(piece, points=[[1, 2], [3, 4]])])]}, "point needs 3 numbers"),
                ({"paths": [dict(road, pieces=[dict(piece, widths=[3])])]}, "2 points and 1 widths"),
                ({"paths": [dict(road, fold=["p0"])]}, "fold is not an object"), ({"paths": [dict(road, holds="x")]}, "holds is not a list"),
            ):
                code, said = self.prepared(folder, given, changed)
                self.assertEqual(code, 2, why)
                self.assertIn(why, said)
            for changed, why in (
                (["x"], "the placement is not an object"), (dict(given, rooms=["1"]), "rooms is not an object"), (dict(given, rooms={"1": "x"}), "room 1 is not an object"),
                (dict(given, rooms=dict(given["rooms"], **{"1": {"at": [0, 0], "z": 0, "parts": {"x": 1}}})), "room 1 parts is not a list"),
                (dict(given, proposed_roads=["x"]), "proposed_roads is not an object"), (dict(given, proposed_roads={"2-3": ["x"]}), "Road 2-3 is not an object"),
                (dict(given, proposed_roads={"2-3": {"half_width_m": [2]}}), "Road 2-3 points is not a list"),
                (dict(given, proposed_roads={"2-3": {"points": [[55, 0, 0], [89, 0, 0]]}}), "half_width_m is not a list"),
                (dict(given, lines={"3-4": {}}), "Paper line 3-4 points is not a list"), (dict(given, gentler_lines={"4-5": 7}), "Paper line 4-5 is not an object"),
            ):
                code, said = self.prepared(folder, changed, roads)
                self.assertEqual(code, 2, why)
                self.assertIn(why, said)

    def test_a_verdicts_file_that_is_no_table(self):
        given, roads = self.whole_input()
        with tempfile.TemporaryDirectory() as name:
            for verdicts, why in ((b"\xff\xfe\x00", "is not a table"), ("a,b\n1,2\n", "no pair and verdict"), ("pair,verdict\n1-2\n", "in row 2"), ("", "no pair and verdict")):
                code, said = self.prepared(pathlib.Path(name), given, roads, verdicts)
                self.assertEqual(code, 2, why)
                self.assertIn(why, said)

    def test_the_command_refuses_without_writing(self):
        with tempfile.TemporaryDirectory() as folder:
            given = pathlib.Path(folder) / "made.json"
            given.write_text(json.dumps(self.rooms))
            out = pathlib.Path(folder) / "stage.json"
            for more, why in ((["--expect=beef", f"--out={out}"], "not beef"), ([f"--out={ROOT / 'stage.json'}"], "outside the checkout")):
                said = io.StringIO()
                with contextlib.redirect_stderr(said), mock.patch("bake.shared.mapxml.rooms_of", return_value=known(self.ways).values()):
                    self.assertEqual(prepare.main([f"--placement={given}", "--map=made", *more]), 2)
                self.assertIn(why, said.getvalue())
            self.assertFalse(out.exists() or (ROOT / "stage.json").exists())
            with contextlib.redirect_stdout(io.StringIO()), mock.patch("bake.shared.mapxml.rooms_of", return_value=known(self.ways).values()):
                self.assertEqual(prepare.main([f"--placement={given}", "--map=made", f"--out={out}"]), 0)
            self.assertEqual(json.loads(out.read_text())["placement"]["rooms"], 2)


if __name__ == "__main__":
    unittest.main()
