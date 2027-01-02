import contextlib
import copy
import io
import itertools
import json
import os
import sys
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path
from types import SimpleNamespace
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import doors, plots, records, way_sides  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.side_records import house_type, kit_house, plot_house  # noqa: E402
from bake.shared import paths  # noqa: E402
from bake.verification import place_checks  # noqa: E402
from tests.test_edges_doors import way as real_way  # noqa: E402
from tests.test_edges_doors import world as real_world  # noqa: E402
from tools.house_lab import bree_crowns, checks, laid_town, plot_houses, trade_front  # noqa: E402

STORED = sorted(name.removesuffix(".json") for name in os.listdir(os.path.join(ROOT, plots.FOLDER)))
FRAME = "space:made-up"
STEP = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
BACK = {"north": "south", "south": "north", "east": "west", "west": "east"}


def stored(name):
    with open(os.path.join(ROOT, plots.FOLDER, name + ".json"), encoding="utf-8") as handle:
        return json.load(handle)


def row(x, y, sky="roofed", wide=1.0, deep=1.0, floor=0.0, scale=1.0):
    return [float(x), float(y), wide, deep, 0, floor, scale, "kkkk", sky, "INDOORS" if sky == "roofed" else "ROAD", "", ""]


def way(room, side, to, width=2.75, height=3.4, at=0.0, secret=False, covered=None):
    def face(one, facing, hand):
        level = facing in ("north", "south")
        line = 8.0 if facing in ("north", "east") else -8.0
        return {"room": one, "dir": facing, "exit": True, "secret": secret, "covered": secret if covered is None else covered, "window": {"width": width, "height": height, "at": [hand * at, line] if level else [line, hand * at]}}
    return {"key": "%s:%s|%s:%s" % (room, side, to, BACK[side]), "faces": {"a": face(room, side, 1), "b": face(to, BACK[side], 1)}}


def house(*rooms, **facts):
    return {"rooms": list(rooms), "kind": "house", "wall": "limewash", "state": "kept", "people": "mannish", "storeys": 1, "key": "mume:" + rooms[0], **facts}


class Names(unittest.TestCase):
    def test_a_design_is_its_name(self):
        for name in STORED:
            self.assertEqual(plots.Plot.read(name).name, name)

    def test_a_way_off_the_middle_and_every_kind_of_neighbour_come_back_from_the_name(self):
        around = {side: plots.read_beside("") for side in plots.SIDES}
        around["north"] = {"free": 7.5, "out": True, "street": True, "held": [], "corners": [16.0]}
        around["west"] = {"free": float("inf"), "out": False, "street": False, "held": [(0.0, 8.0)], "corners": []}
        plot = plots.Plot("inn", "stone", "old", "mannish", (0, 1, 2, 3, 1), 2, (0.5, 1.0), {(0, 0): {"north": plots.Way(2.75, 3.4, -1.25), "east": plots.Way(2.1, 3.15, 0.5)}},
                          around, {(0, 0): {"west"}})
        self.assertEqual(plots.Plot.read(plot.name), plot)
        for board in ("tankard", ""):
            fronted = replace(plot, front=((0, 0), "north", board))
            self.assertEqual(plots.Plot.read(fronted.name), fronted)
            self.assertNotEqual(fronted.name, plot.name)
            behind = replace(plot, hidden={(0, 0): {"south": plots.Way(1.1, 2.6, -0.5), "west": plots.Way(2.75, 3.4)}}, hidden_front=((0, 0), "south", board))
            self.assertEqual(plots.Plot.read(behind.name), behind)
            self.assertNotEqual(behind.name, plot.name)
            self.assertEqual(behind.base, plot)
            painted = replace(behind, painted=((0, 0), "west"))
            self.assertEqual(plots.Plot.read(painted.name), painted)
            self.assertNotEqual(painted.name, behind.name)


class Designs(unittest.TestCase):
    def test_a_stored_plot_house_is_what_its_name_builds(self):
        for name in STORED:
            with self.subTest(name=name):
                self.assertEqual(stored(name), json.loads(plot_houses.text_of(name)))

    def test_its_ground_walls_stand_on_the_walls_of_its_rooms(self):
        for name in STORED:
            plot, made = plots.Plot.read(name), stored(name)
            first = next(iter(plot.cells))
            for axis, low, high in ((0, "west", "east"), (2, "north", "south")):
                size = 16.0 * plot.size[axis // 2]
                middle = first[axis // 2] + (plot.span(first)[axis // 2] - 1) / 2
                tiles = [cell[axis // 2] + more for cell in plot.cells for more in range(plot.span(cell)[axis // 2])]
                cells = [(tile - middle) * (1 if axis == 0 else -1) for tile in tiles]
                walls = [p["origin"][axis] for p in made["miniature_ground"] if p["part"] in ("wall", "wall_half", "window", "door") and p["shape"] == "box" and round(p["yaw"]) % 180 == (90 if axis == 0 else 0)]
                for side, wall, line in ((low, min(walls), (min(cells) - 0.5) * size), (high, max(walls), (max(cells) + 0.5) * size)):
                    with self.subTest(name=name, side=side):
                        self.assertLess(abs(wall - line), 0.6)

    def test_a_doorway_is_framed_where_its_way_is_and_a_wall_against_a_neighbour_has_no_window(self):
        for name in STORED:
            plot, made = plots.Plot.read(name), stored(name)
            for (cell, ways), room in zip(plot.cells.items(), made["rooms"], strict=True):
                for side, frame in (made.get("frames") or {}).get(room, {}).items():
                    want = [] if side not in ways else [ways[side].width, ways[side].height]
                    self.assertEqual(frame["way"][2:], want, (name, room, side))
                    parts = {made["miniature_ground"][at]["part"] for at in frame["rows"]}
                    if side in plot.closed[cell]:
                        self.assertNotIn("window", parts, (name, room, side))


class RoomsOfOneRectangle(unittest.TestCase):
    WHOLE = "house-limewash-kept-mannish-1.0.0.0.0-s1-100x100-0.0.w275x340"
    HALVES = "house-limewash-kept-mannish-1.0.0.0.0-s1-50x100-0.0.w275x340-1.0"
    QUARTERS = "house-limewash-kept-mannish-1.0.0.0.0-s1-50x50-0.0.w110x260-0.1.xw-1.0.1x2.n110x260"

    def test_the_name_holds_the_tiles_a_room_covers(self):
        plot = plots.Plot.read(self.QUARTERS)
        self.assertEqual((plot.name, plot.spans, plot.outline), (self.QUARTERS, {(1, 0): (1, 2)}, (1.0, 1.0)))
        self.assertEqual(plot.offsets, [(0, 0), (0, 1), (1, 0.5)])
        self.assertEqual(plot.stretches("west"), [((0, 0), 0.5, 1.0), ((0, 1), 0.0, 0.5)])

    def test_unequal_inn_rooms_share_a_two_metre_tile_and_keep_both_door_centres(self):
        rows = {"bar": [0, 0, .75, 1], "entry": [.75, 0, .625, 1]}
        size = plots.tile_of(rows, list(rows))
        cells = plots.cells_in(rows, list(rows), size)
        spans = plots.spans_in(rows, list(rows), size)
        self.assertEqual(size, (.125, 1))
        self.assertEqual(cells, {"bar": (0, 0), "entry": (6, 0)})
        self.assertEqual(spans, {"bar": (6, 1), "entry": (5, 1)})
        name = "inn-stone-old-dunedain-1.0.3.2.1-s2-12.5x100-walkplanks-0.0.6x1.n200x300-6.0.5x1.s200x300"
        plot = plots.Plot.read(name)
        self.assertEqual((plot.name, plot.outline), (name, (1.375, 1)))
        made = plot_houses.built(name)
        self.assertEqual(made["spans"], [[6, 1], [5, 1]])
        for room, side, x in (("0.0", "north", 0), ("6.0", "south", 11)):
            (_, door), = trade_front.openings_of(made, room, side, "door")
            self.assertAlmostEqual(door["origin"][0], x, places=2)

    def test_two_halves_look_from_outside_like_one_room_of_their_size(self):
        whole, halves = (made["miniature_ground"] + made["placements"] for made in map(plot_houses.built, (self.WHOLE, self.HALVES)))
        self.assertEqual(*([[p[fact] for fact in ("part", "shape", "size", "yaw", "pitch", "material")] for p in rows] for rows in (whole, halves)))
        for one, other in zip(whole, halves, strict=True):
            for at, moved in enumerate((4.0, 0.0, 0.0)):
                self.assertAlmostEqual(one["origin"][at] + moved, other["origin"][at], places=3)

    def test_every_piece_of_a_side_belongs_to_one_room_of_that_side(self):
        whole, halves = (plot_houses.built(name) for name in (self.WHOLE, self.HALVES))
        for side in plots.SIDES:
            rows = [at for frame in halves["frames"].values() for at in frame.get(side, {}).get("rows", [])]
            self.assertEqual(sorted(rows), sorted(whole["frames"]["0.0"][side]["rows"]), side)

    def test_a_doorway_stands_on_its_own_room_and_a_room_without_windows_has_none(self):
        made = plot_houses.built(self.QUARTERS)
        self.assertEqual((made["size"], made["spans"], made["offsets"]), ([0.5, 0.5], [[1, 1], [1, 1], [1, 2]], [(0, 0), (0, 1), (1, 0.5)]))
        for room, side, axis, at in (("0.0", "west", 2, 0.0), ("1.0", "north", 0, 8.0)):
            (_, door), = trade_front.openings_of(made, room, side, "door")
            self.assertAlmostEqual(door["origin"][axis], at, places=2)
        self.assertEqual(trade_front.openings_of(made, "0.1", "west", "window"), [])
        self.assertTrue(trade_front.openings_of(made, "0.1", "north", "window"))


class TradeFronts(unittest.TestCase):
    BESIDE = "n_in.held0to1600"

    def made(self, kind, wall, token, sign=""):
        name = f"{kind}-{wall}-kept-mannish-0.0.0.0.0-s1-100x100-0.0.w275x340.{token}w{sign}-{self.BESIDE}"
        self.assertEqual(plots.Plot.read(name).name, name)
        return plot_houses.built(name)

    def test_each_trade_has_its_own_front_and_its_sign_beside_the_door(self):
        for kind, wall, own, sign in (("inn", "limewash", "dormer_wall", "tankard"), ("shop", "limewash", "trade_counter", "loaf"), ("smithy", "stone", "trade_flap", "anvil")):
            parts = [p["part"] for p in self.made(kind, wall, "b", sign)["placements"]]
            self.assertIn(own, parts, kind)
            self.assertEqual((parts.count("inn_sign"), "sign_emblem" in parts), (1, True), kind)
            self.assertNotIn("inn_sign", [p["part"] for p in self.made(kind, wall, "f")["placements"]], kind)

    def test_a_sign_and_a_shutter_hang_outside_their_own_wall_and_clear_of_the_door(self):
        for kind, wall, sign in (("inn", "limewash", "tankard"), ("shop", "limewash", "sword"), ("smithy", "stone", "anvil")):
            made = self.made(kind, wall, "b", sign)
            (_, door), = trade_front.openings_of(made, "0.0", "west", "door")
            for p in made["placements"]:
                if p["key"].startswith(("sign/", "trade/")):
                    self.assertLess(p["origin"][0], -8.4, p["key"])
                    self.assertGreater(abs(p["origin"][2] - door["origin"][2]), door["size"][0] / 2, p["key"])


class DoorParts(unittest.TestCase):
    WAY = "275x340"
    ONE_ROOM = ("house-limewash-kept-mannish-1.0.0.0.0-s2-100x100-0.0%s", "smithy-stone-kept-mannish-0.0.0.0.0-s1-100x100-0.0%s", "shop-limewash-kept-mannish-0.0.0.0.0-s1-100x100-0.0%s",
                "house-limewash-kept-mannish-1.0.0.0.0-s1-50x100-0.0%s")
    TWO_ROOMS = "house-limewash-kept-mannish-1.0.0.0.0-s1-100x100-0.0%s-1.0%s"

    def base_of(self, name):
        made = plot_houses.built(name)
        doors = made.pop("doors")
        return json.dumps(made), doors

    def test_the_base_is_the_same_bytes_wherever_the_hidden_way_is(self):
        for shape in self.ONE_ROOM:
            alone = json.dumps(plot_houses.built(shape % ""))
            for side, letter in plots.LETTER.items():
                for trade in ("", *([".g%sanvil" % letter] if "100x100" in shape else [])):
                    with self.subTest(shape=shape, side=side, trade=trade):
                        base, doors = self.base_of(shape % f".h{letter}{self.WAY}{trade}")
                        self.assertEqual(base, alone)
                        self.assertEqual([(part["side"], part["ways"]) for part in doors], [(side, ["0.0"])])
        alone = json.dumps(plot_houses.built(self.TWO_ROOMS % ("", "")))
        for words in (f".hn{self.WAY}", ""), ("", f".hn{self.WAY}"), (f".hw{self.WAY}", ""), ("", f".he{self.WAY}"), (f".hs{self.WAY}", f".hs{self.WAY}"):
            self.assertEqual(self.base_of(self.TWO_ROOMS % words)[0], alone, words)

    def test_a_door_part_is_that_wall_of_the_house_whose_way_is_open(self):
        for shape in self.ONE_ROOM:
            for side, letter in plots.LETTER.items():
                _, (part,) = self.base_of(shape % f".h{letter}{self.WAY}")
                opened = plot_houses.built(shape % f".{letter}{self.WAY}")
                with self.subTest(shape=shape, side=side):
                    self.assertEqual({p["key"] for p in part["ground"]} - {p["key"] for p in opened["miniature_ground"]}, set())
                    frame = opened.get("frames", {}).get("0.0", {}).get(side)
                    self.assertEqual("0.0" in part["frames"], frame is not None)
                    if frame:
                        own = part["frames"]["0.0"]
                        self.assertEqual((own["way"], own["out"]), (frame["way"], frame["out"]))
                        self.assertEqual([part["ground"][at] for at in own["rows"]], [opened["miniature_ground"][at] for at in frame["rows"]])
                    glass = [p for p in part["ground"] if p["part"] == "blind_glass"]
                    self.assertEqual(glass, [p for p in opened["miniature_ground"] if p["part"] == "blind_glass" and round(p["yaw"]) % 360 == trade_front.YAW[side]])
                    self.assertTrue(all(p.get("ground") for p in part["ground"]))

    def test_a_stone_hidden_door_part_carries_the_opened_wall(self):
        made = plot_houses.built("house-stone-kept-dunedain-2.0.1.0.0-s2-100x100-0.0.hs110x260")
        (part,) = made["doors"]
        parts = {p["part"] for p in part["ground"]}
        self.assertTrue(parts & {"wall", "wall_half", "plain_end"})
        self.assertNotIn("south/6.46-10.46/exterior", {p["key"] for p in part["ground"]})

    def test_a_trade_with_a_hidden_door_has_its_counter_and_sign_in_the_part_alone(self):
        for kind, wall, sign, own in (("shop", "limewash", "loaf", "trade_counter"), ("smithy", "stone", "anvil", "trade_flap")):
            base, (part,) = self.base_of(f"{kind}-{wall}-kept-mannish-0.0.0.0.0-s1-100x100-0.0.hw{self.WAY}.gw{sign}")
            parts = [p["part"] for p in part["hung"]]
            self.assertEqual((part["front"], own in parts, parts.count("inn_sign"), "sign_emblem" in parts), ("0.0", True, 1, True), kind)
            for word in ("trade_", "inn_sign", "sign_emblem"):
                self.assertNotIn(word, base, kind)
            self.assertEqual(self.base_of(f"{kind}-{wall}-kept-mannish-0.0.0.0.0-s1-100x100-0.0.hw{self.WAY}")[1][0]["hung"], [], kind)

    def test_two_hidden_ways_of_one_wall_have_a_part_for_each_and_for_both(self):
        _, doors = self.base_of(self.TWO_ROOMS % (f".hn{self.WAY}", f".hn{self.WAY}"))
        self.assertEqual([part["ways"] for part in doors], [["0.0"], ["1.0"], ["0.0", "1.0"]])
        for part in doors:
            self.assertEqual({room: bool(frame["way"]) for room, frame in part["frames"].items()}, {room: room in part["ways"] for room in ("0.0", "1.0")})

    def test_a_hidden_way_beside_the_open_counter_of_its_wall_stops_the_builder(self):
        with self.assertRaisesRegex(ValueError, "beside the open front"):
            plot_houses.built(f"shop-limewash-kept-mannish-0.0.0.0.0-s1-100x100-0.0.n{self.WAY}.fn-1.0.hn{self.WAY}")


class PaintedDoors(unittest.TestCase):
    SHAPES = (*DoorParts.ONE_ROOM[:2], "shop-stone-kept-mannish-0.0.0.0.0-s1-50x100-0.0%s", "inn-limewash-kept-mannish-0.0.0.0.0-s2-100x50-0.0%s")

    def test_base_and_painted_part_are_the_same_bytes_wherever_the_hidden_way_is(self):
        for shape, (painted, letter) in itertools.product(self.SHAPES, plots.LETTER.items()):
            alone = plot_houses.built(shape % f".p{letter}")
            self.assertEqual(alone["painted"]["side"], painted)
            for hidden in plots.LETTER.values():
                with self.subTest(shape=shape, painted=painted, hidden=hidden):
                    made = plot_houses.built(shape % f".h{hidden}110x260.p{letter}")
                    self.assertEqual(len(made.pop("doors")), 1)
                    self.assertEqual(json.dumps(made), json.dumps(alone))

    def test_a_painted_door_of_two_rooms_stands_before_its_own_room_wherever_the_hidden_way_is(self):
        alone = plot_houses.built(DoorParts.TWO_ROOMS % ("", ".ps"))
        self.assertEqual((alone["painted"]["front"], set(alone["painted"]["frames"])), ("1.0", {"0.0", "1.0"}))
        for words in (".hs110x260", ".ps"), (".hw110x260", ".ps"), ("", ".hs110x260.ps"):
            made = plot_houses.built(DoorParts.TWO_ROOMS % words)
            made.pop("doors")
            self.assertEqual(json.dumps(made), json.dumps(alone), words)

    def test_the_painted_part_changes_its_own_wall_alone(self):
        for shape in DoorParts.ONE_ROOM:
            if shape.startswith(("smithy", "shop")):
                continue
            plain = plot_houses.built(shape % "")
            for letter in plots.LETTER.values():
                made = plot_houses.built(shape % f".p{letter}")
                made.pop("painted")
                self.assertEqual({**made, "key": ""}, {**plain, "key": ""}, (shape, letter))

    def test_a_painted_door_is_a_leaf_in_a_frame_in_the_middle_of_its_wall_before_the_wall_and_within_the_frame(self):
        for shape, (side, letter) in itertools.product(self.SHAPES, plots.LETTER.items()):
            part = plot_houses.built(shape % f".p{letter}")["painted"]
            level, out = side in ("north", "south"), 1 if side in ("south", "east") else -1
            along, across = (0, 2) if level else (2, 0)
            with self.subTest(shape=shape, side=side):
                self.assertEqual((part["ways"], part["front"]), ([], "0.0"))
                self.assertTrue(all(frame["way"] == [] for frame in part["frames"].values()))
                (leaf,) = [p for p in part["hung"] if p["part"] == "painted_leaf"]
                (lintel,) = [p for p in part["ground"] + part["hung"] * (not part["frames"]) if p["part"] == "door" and p["key"].endswith("/lintel")][:1]
                self.assertEqual("door" in [p["part"] for p in part["hung"]], not part["frames"], "a wall whose timbers are not drawn brings the frame along")
                self.assertAlmostEqual(leaf["origin"][along], 0.0)
                self.assertAlmostEqual(leaf["origin"][1] - leaf["size"][1] / 2, 0.0)
                self.assertAlmostEqual(leaf["origin"][1] + leaf["size"][1] / 2, lintel["origin"][1] - lintel["size"][1] / 2)
                face = (8.0 * (0.5 if ("50x100" in shape and not level) or ("100x50" in shape and level) else 1.0) + 0.46) * out
                front = max(out * (p["origin"][across] + out * p["size"][2] / 2 - face) for p in part["hung"] if p["part"] != "door")
                self.assertGreater(out * (leaf["origin"][across] + out * leaf["size"][2] / 2 - face), 0.04, "no beam of the wall stands before it")
                self.assertLess(front, out * (lintel["origin"][across] + out * lintel["size"][2] / 2 - face))
                for pane in (p for p in part["ground"] if p["part"] == "blind_glass"):
                    self.assertGreater(abs(pane["origin"][along]) - pane["size"][0] / 2, leaf["size"][0] / 2)

    def test_the_gable_of_a_trade_turns_to_its_painted_door_and_never_to_a_hidden_one(self):
        shape = "shop-limewash-kept-mannish-0.0.0.0.0-s1-100x100-0.0%s"
        for (painted, letter), (hidden, other) in itertools.product(plots.LETTER.items(), repeat=2):
            plot = plots.Plot.read(shape % f".h{other}110x260.g{other}loaf.p{letter}")
            self.assertEqual((plot.gable_side, plot.base.gable_side), (painted, painted), hidden)
        self.assertEqual(plots.Plot.read(shape % ".hn110x260.gnloaf").gable_side, "")
        self.assertEqual(plots.Plot.read(shape % ".fs.hn110x260.pn").gable_side, "south")
        self.assertEqual(plots.Plot.read("house-limewash-kept-mannish-0.0.0.0.0-s1-100x100-0.0.pn").gable_side, "")


class Masonry(unittest.TestCase):
    def test_a_stone_house_of_two_storeys_carries_no_jetty_and_a_timber_one_does(self):
        for wall, jettied in (("stone", False), ("limewash", True)):
            made = plot_houses.built(f"house-{wall}-kept-mannish-1.0.0.0.0-s2-100x100-0.0.w275x340-w_street")
            self.assertEqual(any(p["part"] == "jetty_bracket" for p in made["placements"]), jettied, wall)

    def test_a_windowless_half_house_has_no_window_and_keeps_its_door(self):
        made = plot_houses.built("inn-stone-kept-dunedain-1.0.0.0.0-s2-100x50-0.0.s110x260.xnesw.fs-s_street")
        parts = [p["part"] for p in made["miniature_ground"]]
        for part in ("blind_glass", "dormer_window"):
            self.assertNotIn(part, parts + [p["part"] for p in made["placements"]])
        self.assertIn("door", parts)


class HandRows(unittest.TestCase):
    def test_no_hand_row_gives_an_open_look_to_a_room_the_game_calls_sunless(self):
        catalogue = Catalogue.read(paths.map_path())
        folder = os.path.join(ROOT, "data", "overlays")
        for name in sorted(os.listdir(folder)):
            if not name.endswith(".json"):
                continue
            with open(os.path.join(folder, name), encoding="utf-8") as handle:
                layer = json.load(handle)
            rooms = layer.get("rooms") if isinstance(layer, dict) else None
            idle = [key for key, said in (rooms.items() if isinstance(rooms, dict) else ()) if isinstance(said, dict) and said.get("look_sky") == "open"
                    and key in catalogue.ids and catalogue.field(catalogue.ids[key], "sundeath", "") == "NO_SUNDEATH"]
            self.assertEqual(idle, [], name + ": the sky rule passes over these rows")


class Looks(unittest.TestCase):
    def test_no_two_neighbours_look_the_same_and_the_order_they_come_in_does_not_matter(self):
        rows = {str(x + 6 * y): row(x, y) for x, y in itertools.product(range(6), range(6))}
        houses = [house(room) for room in rows]
        found = plots.looks(rows, houses)
        self.assertEqual(found, plots.looks(rows, houses[::-1]))
        for one, other in itertools.combinations(houses, 2):
            if plots.neighbours(rows, one["rooms"], other["rooms"]):
                seen = [plots.seen_look(each, found[each["key"]]) for each in (one, other)]
                self.assertLess(plots.alike(*seen), 3, (one["key"], other["key"], seen))

    def test_a_house_of_several_rooms_as_wide_as_deep_wears_gables_for_it_has_no_ridge_to_hip(self):
        rows = {str(x + 40 * y): row(x, y) for x, y in itertools.product(range(0, 40, 3), (0, 1))}
        squares = [house(*(str(x + at) for at in (0, 1, 40, 41)), kind="farmhouse") for x in range(0, 36, 6)]
        rows.update({room: row(int(room) % 40, int(room) // 40) for one in squares for room in one["rooms"]})
        found = plots.looks(rows, squares)
        self.assertEqual({plots.seen_look(one, found[one["key"]])[0][2] for one in squares}, {"gable"})

    def test_a_lone_house_keeps_its_look_when_another_village_house_far_off_goes(self):
        rows = {"1": row(0, 0), "2": row(9, 9)}
        self.assertEqual(plots.looks(rows, [house("1"), house("2")])["mume:1"], plots.looks(rows, [house("1")])["mume:1"])

    def test_a_joined_house_takes_its_look_last_so_no_other_house_changes(self):
        rows = {str(x): row(x, 0) for x in range(6)}
        plain = [house(room) for room in ("1", "3", "5")]
        before = plots.looks(rows, plain)
        after = plots.looks(rows, [*plain, house("0", joined=True), house("2", joined=True), house("4", joined=True)])
        self.assertEqual({key: after[key] for key in before}, before)
        for first, second in (("10", "1010"), ("104", "1104"), ("108", "1108")):
            rows = {first: row(0, 0), second: row(1, 0)}
            alone = plots.looks(rows, [house(second)])["mume:" + second]
            self.assertNotEqual(plots.looks(rows, [house(first), house(second)])["mume:" + second], alone, "a plain neighbour before it does change its look")
            self.assertEqual(plots.looks(rows, [house(first, joined=True), house(second)])["mume:" + second], alone)


class OwnLooks(unittest.TestCase):
    """One room's house may state its paint, its accent and its pattern; every other house keeps the look it has."""
    ROWS: ClassVar[dict] = {str(x): row(x, 0) for x in range(6)}
    HOUSES: ClassVar[list] = [house(room) for room in ROWS]

    def looks(self, rows, houses=None):
        table = {**plots.plot_house.table(), "looks": rows}
        with mock.patch.object(plots.plot_house, "table", return_value=table):
            return plots.looks(self.ROWS, houses or self.HOUSES)

    def refused(self, row, *told, houses=None):
        with self.assertRaises(plots.NoPlot) as found:
            self.looks({"mume:2": row}, houses)
        for word in told:
            self.assertIn(word, str(found.exception))

    def test_the_stated_choices_are_worn_and_nothing_else_changes(self):
        alone = [house("2")]
        before = self.looks({}, alone)["mume:2"]
        options = plots.looks_of(alone[0])
        for paint, accent, pattern in itertools.product(options["paints"], options["accents"], options["patterns"]):
            look = self.looks({"mume:2": {"paint": paint, "accent": accent, "pattern": pattern, "why": "told"}}, alone)["mume:2"]
            self.assertEqual((options["paints"][look[1]], options["accents"][look[2]], options["patterns"][look[3]]), (paint, accent, pattern))
            self.assertEqual((look[0], look[4]), (before[0], before[4]))
        only = self.looks({"mume:2": {"pattern": "posts", "why": "told"}}, alone)["mume:2"]
        self.assertEqual((*only[:3], only[4]), (*before[:3], before[4]))

    def test_the_other_houses_keep_their_look_whatever_one_house_states(self):
        before, pattern = self.looks({}), {"mume:2": {"pattern": "posts", "why": "told"}}
        after = self.looks(pattern)
        self.assertEqual({key: look for key, look in after.items() if key != "mume:2"}, {key: look for key, look in before.items() if key != "mume:2"})
        self.assertEqual(after, self.looks(pattern, self.HOUSES[::-1]))

    def test_a_look_its_people_or_its_wall_do_not_have_is_refused(self):
        self.refused({"paint": "walnut", "why": "told"}, "mume:2", "paint", "walnut", "lime_grey")
        self.refused({"accent": "gold", "why": "told"}, "accent", "gold", "ox_red")
        self.refused({"roof": "thatch", "why": "told"}, "roof", "no such choice")
        self.refused({"paint": "lime"}, "why")
        self.refused({"why": "told"}, "paint")

    def test_a_look_that_finds_no_house_or_names_another_room_is_refused(self):
        def held(rows):
            with mock.patch.object(plots.plot_house, "table", return_value={**plots.plot_house.table(), "looks": rows}):
                plots.every_look_worn(self.HOUSES)
        held({"mume:2": {"room": "2", "paint": "lime", "why": "told"}})
        for rows, told in (({"mume:gone": {"room": "77", "paint": "no such", "why": "told"}}, ("mume:gone", "77")), ({"mume:2": {"room": "3", "paint": "lime", "why": "told"}}, ("mume:2", "3"))):
            with self.subTest(rows=rows), self.assertRaises(plots.NoPlot) as found:
                held(rows)
            for word in told:
                self.assertIn(word, str(found.exception))

    def test_a_look_too_like_its_neighbour_is_refused(self):
        seen = {one["key"]: plots.seen_look(one, self.looks({})[one["key"]]) for one in self.HOUSES}
        _roof, (_wall, paint), accent = seen["mume:3"]
        self.refused({"paint": paint, "accent": accent, "why": "told"}, "mume:2", "its neighbour")
        self.assertIn("mume:2", self.looks({"mume:2": {"paint": paint, "accent": accent, "why": "told"}}, [house("2"), house("5")]))

    def test_every_shipped_look_names_its_room_and_has_its_reason(self):
        catalogue = Catalogue.read(paths.map_path())
        for key, stated in plots.plot_house.table()["looks"].items():
            self.assertEqual(catalogue.ids.get(key), stated["room"], key)
            self.assertTrue(stated["why"], key)


class Table(unittest.TestCase):
    ROWS: ClassVar[dict] = {"1": row(0, 0), "2": row(1, 0), "3": row(0, -1, sky="open")}
    WAYS = (way("1", "south", "3"), way("1", "east", "2"))

    def design(self, houses, ways=WAYS, rows=ROWS):
        return {made["rooms"][0]: plots.Plot.read(made["design"]) for made in plots.table(houses, {FRAME: {"rooms": rows}}, ways)}

    def test_a_house_has_a_doorway_on_every_way_out_and_none_inside(self):
        apart = self.design([house("1"), house("2")])
        self.assertEqual({side: sorted(plot.cells[(0, 0)]) for side, plot in apart.items()}, {"1": ["east", "south"], "2": ["west"]})
        joined = self.design([house("1", "2")])["1"]
        self.assertEqual([sorted(ways) for ways in joined.cells.values()], [["south"], []])

    def test_rooms_of_half_and_quarter_cells_are_one_house_seen_as_a_whole(self):
        rows = {"1": row(0, 0.5, wide=0.5, deep=0.5), "2": row(0, 0, wide=0.5, deep=0.5), "3": row(0.5, 0, wide=0.5), "4": row(0.5, 1, sky="open"), "5": row(-1, 0), "6": row(0, -1, wide=0.5)}
        ways = [way("3", "north", "4", width=1.1, height=2.6), way("1", "east", "3"), way("1", "south", "2", secret=True)]
        plot = self.design([house("1", "2", "3")], ways, rows)["1"]
        self.assertEqual((plot.size, plot.cells, plot.spans), ((0.5, 0.5), {(0, 1): {}, (0, 0): {}, (1, 0): {"north": plots.Way(1.1, 2.6)}}, {(1, 0): (1, 2)}))
        self.assertEqual((plot.around["west"]["held"], plot.around["south"]["held"]), ([(0.0, 16.0)], [(0.0, 8.0)]))
        self.assertEqual(plot.closed, {(0, 1): {"west"}, (0, 0): {"south", "west"}, (1, 0): set()})
        read = plots.Plot.read(plot.name)
        self.assertEqual((read.name, read.cells, read.spans, read.closed), (plot.name, plot.cells, plot.spans, plot.closed))

    def test_a_house_of_part_rooms_fills_a_rectangle(self):
        rows = {"1": row(0, 0, wide=0.5), "2": row(0.5, 0, wide=0.5, deep=0.5), "3": row(0, 1, sky="open")}
        with self.assertRaisesRegex(plots.NoPlot, "fill no rectangle"):
            self.design([house("1", "2")], [], rows)

    def test_a_secret_way_is_no_doorway(self):
        self.assertEqual(self.design([house("1")], [way("1", "south", "3", secret=True)])["1"].cells, {(0, 0): {}})

    def test_a_secret_way_has_its_own_mark_and_leaves_the_rest_of_the_name_alone(self):
        rows = {**self.ROWS, "4": row(-1, 0, sky="open"), "5": row(0, 1, sky="open")}
        plain = self.design([house("1")], [], rows)["1"]
        for side, to in (("south", "3"), ("west", "4"), ("north", "5")):
            made = self.design([house("1")], [way("1", side, to, secret=True)], rows)["1"]
            self.assertEqual((made.hidden, replace(made.base, painted=()).name), ({(0, 0): {side: plots.Way(2.75, 3.4)}}, plain.name))
        inner = self.design([house("1", "2")], [way("1", "east", "2", secret=True)])["1"]
        self.assertEqual(inner.hidden, {})

    AROUND: ClassVar[dict] = {"1": row(0, 0), "n": row(0, 1, sky="open"), "e": row(1, 0, sky="open"), "s": row(0, -1, sky="open"), "w": row(-1, 0, sky="open")}
    TO: ClassVar[dict] = {"north": "n", "east": "e", "south": "s", "west": "w"}

    def painted(self, rows=AROUND, ways=None, *rooms, **facts):
        made = self.design([house(*(rooms or ("1",)), **facts)], [way("1", "south", "s", secret=True)] if ways is None else ways, rows)["1"]
        return made.painted[1] if made.painted else ""

    def test_the_painted_side_is_the_houses_own_wherever_the_hidden_way_is(self):
        keys, seen = ["mume:%d" % at for at in range(40)], set()
        for key in keys:
            found = {self.painted(self.AROUND, [way("1", side, to, secret=True)], key=key) for side, to in self.TO.items()}
            self.assertEqual(len(found), 1, key)
            seen |= found
        self.assertEqual(seen, set(plots.SIDES), "every side is some house's, so the hidden side is too")

    def test_a_painted_door_faces_a_street_else_an_open_room_and_never_a_neighbours_wall(self):
        keys = ["mume:%d" % at for at in range(20)]
        field = {**self.AROUND, **{room: [*self.AROUND[room][:9], "FIELD", "", ""] for room in "new"}}
        self.assertEqual({self.painted(field, key=key) for key in keys}, {"south"}, "one street, whatever the house")
        self.assertEqual({self.painted({**field, "s": row(0, -1)}, [way("1", "north", "n", secret=True)], key=key) for key in keys}, {"north", "east", "west"})
        half = {**self.AROUND, "n": row(0, 1, sky="open", wide=0.5), "x": row(0.5, 1, wide=0.5)}
        self.assertNotIn("north", {self.painted(half, key=key) for key in keys})
        self.assertEqual(self.painted({"1": row(0, 0), "s": row(0, -1), "far": row(3, 0, sky="open")}), "", "no side for it, no painted door")

    def test_only_a_house_whose_every_way_out_is_hidden_has_a_painted_door(self):
        self.assertTrue(self.painted())
        self.assertEqual(self.painted(ways=[]), "")
        self.assertEqual(self.painted(ways=[way("1", "south", "s", secret=True), way("1", "west", "w")]), "")
        self.assertEqual(self.painted(ways=[way("1", "south", "s", secret=True, covered=False)]), "", "a door the words describe openly is seen")
        inward = way("1", "west", "w")
        inward["faces"]["a"]["exit"] = False
        self.assertEqual(self.painted(ways=[way("1", "south", "s", secret=True), inward]), "", "a door that only leads in is seen from the street")

    def test_a_joined_house_has_one_painted_door_on_an_outer_wall_of_one_of_its_rooms(self):
        rows = {"1": row(0, 0), "2": row(1, 0), **{f"n{x}": row(x, 1, sky="open") for x in (0, 1)}, **{f"s{x}": row(x, -1, sky="open") for x in (0, 1)}}
        found = set()
        for at in range(30):
            made = [self.design([house("1", "2", key="mume:%d" % at)], [way("1", side, to, secret=True), way("1", "east", "2")], rows)["1"].painted for side, to in (("north", "n0"), ("south", "s0"))]
            self.assertEqual(made[0], made[1])
            found.add(made[0])
        self.assertEqual(found, {(cell, side) for cell in ((0, 0), (1, 0)) for side in ("north", "south")})

    def test_a_painted_door_keeps_off_the_wall_of_an_open_counter(self):
        fronts = [{"room": "1", "side": "south", "board": "", "wall": True}]
        self.assertNotIn("south", {self.painted(kind="shop", fronts=fronts, key="mume:%d" % at) for at in range(20)})

    def test_a_trade_fronts_a_hidden_way_only_where_no_open_way_has_its_front(self):
        fronts, rows = [{"room": "1", "side": side, "board": "tankard"} for side in ("south", "west")], {**self.ROWS, "4": row(-1, 0, sky="open")}
        hidden, both = [way("1", "south", "3", secret=True)], [way("1", "south", "3", secret=True), way("1", "west", "4")]
        self.assertEqual([self.design([house("1", kind="inn", fronts=fronts)], ways, rows)["1"].hidden_front for ways in (hidden, both)], [((0, 0), "south", "tankard"), ()])

    def test_a_secret_way_the_words_describe_openly_is_a_doorway_and_a_truly_secret_one_beside_it_is_not(self):
        rows = {**self.ROWS, "4": row(-1, 0, sky="open")}
        fronts = [{"room": "1", "side": side, "board": ""} for side in ("west", "south")]
        made = self.design([house("1", kind="inn", fronts=fronts)], [way("1", "south", "3", secret=True, covered=False), way("1", "west", "4", secret=True)], rows)["1"]
        self.assertEqual((list(made.cells[(0, 0)]), made.front), (["south"], ((0, 0), "south", "")))
        bare = way("1", "south", "3", secret=True)
        for face in bare["faces"].values():
            del face["covered"]
        self.assertEqual(self.design([house("1")], [bare])["1"].cells, {(0, 0): {}})

    def test_a_door_hidden_from_one_side_only_is_no_doorway_until_that_side_describes_it(self):
        for hides in ("a", "b"):
            for covered, doorways in ((True, []), (False, ["south"])):
                one = way("1", "south", "3")
                one["faces"][hides].update(secret=True, covered=covered)
                self.assertEqual(list(self.design([house("1")], [one])["1"].cells[(0, 0)]), doorways, (hides, covered))
                self.assertEqual(list(bree_crowns.ways_in({one["key"]: {**one, "drawer": "way_object"}}, ["1"]).get("1", {})), doorways, (hides, covered))

    def test_a_door_hidden_from_both_and_named_by_one_room_alone_is_a_hidden_way_of_the_house(self):
        for hides in ("a", "b"):
            one = way("1", "south", "3", secret=True, covered=False)
            one["faces"][hides]["covered"] = True
            made = self.design([house("1")], [one])["1"]
            self.assertEqual((made.cells, list(made.hidden[(0, 0)]), bool(made.painted)), ({(0, 0): {}}, ["south"], True), hides)
            self.assertEqual(bree_crowns.ways_in({one["key"]: {**one, "drawer": "way_object"}}, ["1"]).get("1", {}), {}, hides)

    def test_a_trade_front_faces_its_street_and_never_a_secret_way(self):
        fronts = [{"room": "1", "side": side, "board": "tankard"} for side in ("south", "west")]
        inn, rows = [house("1", kind="inn", fronts=fronts)], {**self.ROWS, "4": row(-1, 0, sky="open")}
        self.assertEqual(self.design(inn)["1"].front, ((0, 0), "south", "tankard"))
        self.assertEqual(self.design(inn, [way("1", "south", "3", secret=True)])["1"].front, ())
        self.assertEqual(self.design(inn, [way("1", "south", "3", secret=True), way("1", "west", "4")], rows)["1"].front, ((0, 0), "west", "tankard"))

    def test_every_people_has_a_roof_for_every_type_and_a_missing_one_is_named(self):
        for people, kind in itertools.product(plot_house.table()["dresses"], plot_house.table()["types"]):
            made = self.design([house("1", kind=kind, people=people, wall="stone")])["1"]
            self.assertLess(made.look[0], len(plots.roofs_of(people, kind)), (people, kind))
        self.assertNotIn("thatch", {roof[0] for people in plot_house.table()["dresses"] for roof in plots.roofs_of(people, "smithy")})
        bare = {**plot_house.table(), "dresses": {"dunland": {"roofs": [["thatch", 52.0, "gable"]]}}}
        with mock.patch.object(plot_house, "table", return_value=bare), self.assertRaisesRegex(plots.NoPlot, "dunland people have no roof a smithy"):
            plots.roofs_of("dunland", "smithy")

    def test_a_cellar_or_a_loft_of_the_house_is_no_neighbour_of_it(self):
        rows = {**self.ROWS, "4": row(0, 0, floor=-4.6)}
        alone = self.design([house("1")], rows=self.ROWS)["1"].name
        self.assertEqual(self.design([house("1", over_or_under=["4"])], rows=rows)["1"].name, alone)

    def test_a_windowless_room_has_no_window_on_any_side(self):
        self.assertEqual(self.design([house("1", windowless=["1"])])["1"].closed, {(0, 0): set(plots.SIDES)})

    def test_a_wall_against_a_neighbour_stays_on_the_line(self):
        plot = self.design([house("1")])["1"]
        self.assertEqual((plot.closed, plot.around["east"]["out"], plot.around["west"]["out"]), ({(0, 0): {"east"}}, False, True))

    def test_a_design_nobody_built_stops_the_step(self):
        with self.assertRaises(plots.NoPlot):
            plots.built([{"rooms": ["1"], "design": "nobody-built-this"}])


class HigherNeighbours(unittest.TestCase):
    def rows(self, floor):
        return {"1": row(0, 0), "2": row(1, 0, floor=floor), "3": row(-1, 0, floor=floor),
                "4": row(0, 1, floor=floor), "5": row(0, -1, floor=floor)}

    def design(self, rows):
        made = plots.table([house("1")], {FRAME: {"rooms": rows}}, [])
        return plots.Plot.read(made[0]["design"])

    def roof_vertices(self, placed):
        x, y, z = placed["origin"]
        if placed["shape"] == "hull" and "points" in placed:
            return [(x + point[0], y + point[1], z + point[2]) for point in placed["points"]]
        low = checks.extents(placed)
        return [(a, b, c) for a in (low[0], low[3]) for b in (low[1], low[4]) for c in (low[2], low[5])]

    def clears(self, made, cells):
        rooms = [(x * 16.0 - 8.0, -y * 16.0 - 8.0, x * 16.0 + 8.0, -y * 16.0 + 8.0) for x, y in cells]
        for placed in made["placements"]:
            if placed["layer"] != "roof":
                continue
            for x, y, z in self.roof_vertices(placed):
                for west, north, east, south in rooms:
                    inside = west + 1e-3 < x < east - 1e-3 and north + 1e-3 < z < south - 1e-3 and 4.6 + 1e-3 < y < 4.6 + 4.15 - 1e-3
                    self.assertFalse(inside, (placed["key"], placed["part"], x, y, z))

    def cleared(self, plot, cells):
        self.clears(plot_houses.built(plot.name), cells)

    def gable_parts(self, made, end):
        return {p["part"] for p in made["placements"] if p["key"].startswith(f"roof/r0/gable-{end}")}

    def test_a_higher_room_beside_the_house_is_in_its_name_and_a_flat_one_is_not(self):
        flat, high = self.design(self.rows(0.0)), self.design(self.rows(4.6))
        self.assertEqual(flat.higher, {})
        self.assertEqual(set(high.higher), set(plots.SIDES))
        self.assertEqual(plots.Plot.read(high.name), high)
        self.assertNotEqual(flat.name, high.name)
        alone, far = self.design({"1": row(0, 0)}), self.design({"1": row(0, 0), "2": row(2, 0, floor=4.6)})
        self.assertEqual((far.higher, far.name), ({}, alone.name))

    def test_no_roof_part_stands_in_a_higher_room_beside_the_house(self):
        self.cleared(self.design(self.rows(4.6)), [(1, 0), (-1, 0), (0, 1), (0, -1)])

    def test_a_higher_room_at_a_corner_is_carried_and_the_roof_clears_it_too(self):
        high = self.design({"1": row(0, 0), "2": row(1, 1, floor=4.6)})
        self.assertEqual(plots.Plot.read(high.name), high)
        self.assertTrue(high.higher)
        self.cleared(high, [(1, 1)])

    def test_the_higher_floor_word_belongs_to_the_base_and_painted_part_wherever_the_hidden_way_is(self):
        rows = {"1": row(0, 0), "n": row(0, 1, floor=4.6), "e": row(1, 0, sky="open"), "s": row(0, -1, sky="open"), "w": row(-1, 0, sky="open")}
        to = {"north": "n", "east": "e", "south": "s", "west": "w"}
        found = []
        for hidden, other in to.items():
            made = plots.table([house("1", key="mume:7")], {FRAME: {"rooms": rows}}, [way("1", hidden, other, secret=True)])[0]
            found.append(plots.Plot.read(made["design"]))
        self.assertEqual({plot.base.name for plot in found}, {found[0].base.name})
        self.assertIn("up460", found[0].base.name)
        self.assertEqual(len({plot.painted for plot in found}), 1)
        for plot in found:
            self.assertEqual(plot.higher, {"north": (4.6,)})
            self.assertEqual(plots.Plot.read(plot.base.name), plot.base)
            made = plot_houses.built(plot.name)
            self.assertTrue(made.pop("doors"))
            self.assertEqual(json.dumps(made), json.dumps(plot_houses.built(plot.base.name)))

    def test_the_painted_side_turns_a_trade_gable_and_its_higher_room_stands_plain(self):
        plain = "shop-limewash-kept-mannish-0.0.0.0.0-s1-100x100-0.0.pn"
        high = "shop-limewash-kept-mannish-0.0.0.0.0-s1-100x100-0.0.hw110x260.pn-n_up460"
        plot = plots.Plot.read(high)
        self.assertEqual((plot.gable_side, plot.base.gable_side, plot.front, plot.higher), ("north", "north", (), {"north": (4.6,)}))
        self.assertIn("window", self.gable_parts(plot_houses.built(plain), "hi"))
        self.assertEqual(self.gable_parts(plot_houses.built(high), "hi"), {"gable"})
        self.assertIn("window", self.gable_parts(plot_houses.built(high), "lo"))

    def test_a_side_word_splits_at_its_dots_and_crown_of_builds_with_the_higher_room(self):
        high = self.design(self.rows(4.6))
        self.assertEqual(high.around["north"]["held"], [(0.0, 16.0)])
        self.assertIn("n_in.held0to1600.up460", high.name)
        self.assertEqual(plots.Plot.read(high.name), high)
        self.clears(plot_houses.crown_of(high), [(1, 0), (-1, 0), (0, 1), (0, -1)])


class ReadAgain(unittest.TestCase):
    ROWS: ClassVar[dict] = {"1": row(0, 0), "3": row(0, -1, sky="open")}
    STATED: ClassVar[dict] = {"kind": "door", "said": "stated"}
    UNSAID: ClassVar[dict] = {"kind": "door", "said": "context"}

    def doorways(self, sides):
        made = plots.table([house("1")], {FRAME: {"rooms": self.ROWS}}, list(sides.values()))
        return sorted(plots.Plot.read(made[0]["design"]).cells[(0, 0)])

    def read_again(self, baked, reading, door_flags=("HIDDEN",)):
        flags = ("EXIT", "DOOR")
        step = real_world({"1": {"south": real_way(["3"], flags, door_flags)}, "3": {"north": real_way(["1"], flags, door_flags)}}, [("1", "south", "3")])
        sides = {baked["key"]: copy.deepcopy(baked)}
        with mock.patch.object(doors, "door_read", return_value=reading):
            laid_town.read_again(sides, records.Records(step))
        return sides

    def sized(self, width, height):
        return {"doorway": {"opening": {"width": width, "height": height, "depth": 1.2, "shape": "square"}}}

    def test_the_current_emitted_opening_sizes_the_previously_measured_way(self):
        baked = way("1", "south", "3", width=2.95, height=3.5)
        key = baked["key"]
        previous = {key: self.sized(2.95, 3.5)}
        current = {key: self.sized(2.95, 6.05)}
        baked["opening"] = dict(previous[key]["doorway"]["opening"])
        asked = {key: copy.deepcopy(baked)}
        for face in asked[key]["faces"].values():
            face["window"]["depth"] = .7
        held = mock.Mock()
        held.paired.return_value = [{"key": key}]
        held.emitted.return_value = current[key]
        with mock.patch.object(laid_town.edge_step, "row_of", return_value=baked):
            emitted = laid_town.read_again(asked, held)
        laid_town.own_doorways(None, emitted, asked, previous)
        self.assertEqual(asked[key]["opening"], current[key]["doorway"]["opening"])
        for side, face in asked[key]["faces"].items():
            self.assertEqual(face["window"], {**baked["faces"][side]["window"], "height": 6.05, "depth": .7})

    def test_the_standing_model_or_a_later_measured_cut_keeps_its_window(self):
        for model, cut in (({"file": "res://assets/gate.glb"}, 2.95), (None, 4.4)):
            with self.subTest(model=model, cut=cut):
                baked = way("1", "south", "3", width=cut, height=3.5)
                key = baked["key"]
                baked["opening"] = self.sized(cut, 3.5)["doorway"]["opening"]
                if model:
                    baked["faces"]["a"]["model"] = model
                asked = {key: copy.deepcopy(baked)}
                laid_town.own_doorways(None, {key: self.sized(2.0, 2.7)}, asked, {key: self.sized(2.95, 3.5)})
                self.assertEqual(asked[key], baked)

    def test_a_portal_model_drawer_without_a_face_model_keeps_the_entrance(self):
        baked = way("1", "south", "3", width=4.0, height=3.5)
        key = baked["key"]
        baked["drawer"] = "model:space:portal"
        asked = {key: copy.deepcopy(baked)}
        laid_town.own_doorways(None, {key: self.sized(2.0, 2.7)}, asked, {key: self.sized(2.95, 3.5)})
        self.assertEqual(asked[key], baked)

    def test_a_disappeared_house_model_takes_the_current_even_if_the_old_measured_opening_did_not_change(self):
        baked = way("1", "south", "3", width=1.5, height=2.2)
        key = baked["key"]
        baked["faces"]["a"]["model"] = {"file": laid_town.kit_house.FOLDER + "old.json"}
        asked = {key: copy.deepcopy(baked)}
        today = {key: self.sized(2.0, 2.7)}
        with mock.patch.object(laid_town.houses, "record_of", return_value={}):
            laid_town.own_doorways(None, today, asked, today)
        self.assertTrue(all(face["window"]["width"] == 2.0 and face["window"]["height"] == 2.7 for face in asked[key]["faces"].values()))

    def test_a_changed_measured_opening_keeps_the_hidden_exit_concealed(self):
        baked = way("1", "south", "3", secret=True)
        key = baked["key"]
        asked = {key: copy.deepcopy(baked)}
        laid_town.own_doorways(None, {key: self.sized(2.0, 2.7)}, asked, {key: self.sized(2.95, 3.5)})
        self.assertTrue(all(face["secret"] and face["covered"] for face in asked[key]["faces"].values()))
        self.assertEqual(self.doorways(asked), [])

    def test_a_way_the_last_bake_read_as_it_is_read_now_keeps_its_row(self):
        for baked, reading, door_flags in ((way("1", "south", "3", secret=True), self.UNSAID, ("HIDDEN",)), (way("1", "south", "3", secret=True, covered=False), self.STATED, ("HIDDEN",)),
                                           (way("1", "south", "3"), self.UNSAID, ())):
            self.assertEqual(self.read_again(baked, reading, door_flags), {baked["key"]: baked})

    def test_a_reading_changed_since_the_last_bake_changes_the_design(self):
        for was_covered, reading, before, after in ((True, self.STATED, [], ["south"]), (False, self.UNSAID, ["south"], [])):
            baked = way("1", "south", "3", secret=True, covered=was_covered)
            self.assertEqual(self.doorways({baked["key"]: baked}), before)
            self.assertEqual(self.doorways(self.read_again(baked, reading)), after)

    def test_a_door_hidden_since_the_last_bake_is_no_doorway(self):
        baked = way("1", "south", "3")
        self.assertEqual(self.doorways({baked["key"]: baked}), ["south"])
        self.assertEqual(self.doorways(self.read_again(baked, self.UNSAID)), [])

    def test_a_way_gone_since_the_last_bake_is_no_doorway(self):
        step = real_world({"1": {}, "3": {}}, [("1", "south", "3")])
        sides = {baked["key"]: baked for baked in (way("1", "south", "3"), way("1", "west", "9"))}
        self.assertEqual(self.doorways(sides), ["south", "west"])
        laid_town.read_again(sides, records.Records(step))
        self.assertEqual(sides, {})
        self.assertEqual(self.doorways(sides), [])

    def test_a_house_that_joined_the_town_since_the_last_bake_is_planned_there(self):
        table = {FRAME: {"rooms": dict(self.ROWS)}, "space:own": {"rooms": {"2": row(1, 0), "4": row(9, 9)}}}
        now = {"1": FRAME, "2": FRAME, "3": "", "4": "space:own"}
        self.assertEqual(laid_town.rows_in(table, now.get, (FRAME,)), {FRAME: {"1": self.ROWS["1"], "2": row(1, 0)}})

    def test_a_neighbour_roofed_over_since_the_last_bake_holds_the_wall(self):
        rows = {**self.ROWS, "2": row(1, 0, sky="open")}
        for now, held in ((row(1, 0, sky="open", floor=2.0), []), (row(1, 0), [(0.0, 16.0)])):
            again = {**rows, "2": laid_town.row_again((1, 0, 1, 1), rows["2"], now)}
            made = plots.table([house("1")], {FRAME: {"rooms": again}}, [])[0]["design"]
            self.assertEqual(plots.Plot.read(made).around["east"]["held"], held)
        self.assertEqual(laid_town.row_again((1, 0, 1, 1), rows["2"], row(1, 0, sky="open", floor=2.0)), rows["2"])


class LegendHomes(unittest.TestCase):
    TOWN: ClassVar[dict] = {"wall": "stone", "storeys": 2, "why": "stone houses"}

    def world(self, name, description="", people="dunedain", materials=None, exits=None, frame_rooms=("1",), skies=None, stores=None,
              frame="space:home", room="1", front_room="2", front_dir="north", legend_garden=None):
        exits = exits or {"south": [front_room]}
        rooms = {room: {"name": name, "fields": {"description": [description], "contents": [""]}},
                 front_room: {"name": "A Lane", "fields": {"description": [""], "contents": [""]}}}
        stays = {}
        for other in frame_rooms:
            if other != room:
                rooms[other] = {"name": "Open Terrace" if (skies or {}).get(other) == "open" else "Chamber", "fields": {"description": [""], "contents": [""]}}
                stays[other] = {"south": ["3"]}
        exits = {room: exits, **stays}
        catalogue = SimpleNamespace(rooms=rooms, keys={room: "mume:" + room for room in rooms}, ids={}, field=lambda rid, key: str(rooms[rid]["fields"].get(key, [""])[0]),
                                    name=lambda rid: str(rooms[rid]["name"]), targets=lambda rid, side: exits.get(rid, {}).get(side, []),
                                    exits_of=lambda rid: {side: {"flags": ["EXIT"], "outgoing": targets} for side, targets in exits.get(rid, {}).items()})
        def space(rid):
            if rid == frame:
                garden = ("garden" in name.lower()) if legend_garden is None else legend_garden
                return {"display": "legendhome", "legend_house": True, "legend_garden": garden,
                        "door_look": "garden" if garden else "house",
                        "parent": "space:town", "front": front_room, "front_to": room}
            return {"display": "instance"}
        layout = SimpleNamespace(frame_of=lambda rid: frame if rid in frame_rooms else "space:town", space=space, frame_rooms=lambda f: list(frame_rooms),
                                of=lambda rid: {"size": (1.0, 1.0), "centre": (0.5, 0.5)}, scale_of=lambda rid: 1.0, floor=lambda rid: 0.0,
                                authored_storey=lambda rid: (stores or {}).get(rid, 0),
                                front_way=lambda space: {"room": front_room, "to": room, "dir": front_dir}, house_facing=lambda rid: {})
        people_of = {room: people for room in rooms}
        return SimpleNamespace(layout=layout, catalogue=catalogue, resolve=lambda rid: {"materials": materials or {}},
                               encloses=lambda rid: (skies or {}).get(rid, "roofed") == "roofed",
                               sky=SimpleNamespace(look_sky=lambda rid: (skies or {}).get(rid, "roofed")),
                               people=SimpleNamespace(of=lambda rid: people_of.get(rid, people), kit_culture=lambda rid: people_of.get(rid, people)),
                               up_a_tree=lambda rid: False)

    def cell_row(self, x, y, **facts):
        return row(x - 0.5, y - 0.5, **facts)

    def frames(self, home_rows, parent_rows, frame="space:home", front="2"):
        return {frame: {"kind": "legendhome", "front": {"room": front, "dir": "north"}, "rooms": home_rows, "entrance": "1"},
                "space:town": {"rooms": parent_rows}}

    def part(self, name, town_look=None, rooms=("1",), **facts):
        w = self.world(name, **facts)
        table = {**plot_house.table(), "towns": ({"space:town": town_look} if town_look is not None else {})}
        with mock.patch.object(plot_house, "table", return_value=table):
            return plot_house.part(w, list(rooms))

    def test_a_roofed_legend_home_in_a_town_with_a_towns_look_takes_a_plot_house_of_that_town(self):
        made = self.part("Arvegil's Hall", self.TOWN, description="The hall is built from solid rock and well kept.", materials={"roof": "stone"})
        self.assertEqual((made["rooms"], made["kind"], made["wall"], made["state"], made["people"], made["storeys"]),
                         (["1"], "house", "stone", "kept", "dunedain", 2))

    def test_a_legend_home_the_world_counts_as_no_building_takes_no_plot(self):
        said = dict(name="Arvegil's Hall", description="The hall is built from solid rock.", materials={"roof": "stone"})
        for sky, plotted in (("roofed", True), ("underground", False), ("open", False)):
            w = self.world(skies={"1": sky}, **said)
            table = {**plot_house.table(), "towns": {"space:town": self.TOWN}}
            with mock.patch.object(plot_house, "table", return_value=table):
                self.assertEqual((plot_house.legend_setup(w, ["1"]) is not None, bool(plot_house.part(w, ["1"]))), (plotted, plotted))

    def test_a_garden_home_is_no_plot_by_its_shared_record_alone(self):
        self.assertEqual(self.part("A Quiet Hall", self.TOWN, description="A hall.", legend_garden=True), {})
        self.assertEqual(self.part("A Quiet Hall", None, description="A hall."), {})

    def test_a_garden_named_home_without_the_shared_record_takes_the_towns_plot(self):
        made = self.part("A Quiet Garden", self.TOWN, description="A garden full of flowers.", legend_garden=False)
        self.assertEqual((made["kind"], made["storeys"]), ("house", 2))

    def test_a_stable_looks_like_a_stable_and_keeps_its_own_design_before_the_town_look(self):
        barn = self.part("The Old Stable", self.TOWN, description="A stable.", materials={"walls": "timber"})
        self.assertEqual((barn["kind"], barn["wall"], barn["storeys"]), ("barn", "plank", 2))
        own = self.part("Miriath's Stable", self.TOWN, description="The stable has a gate to the south.", materials={"walls": "dressed_stone"},
                        frame_rooms=("1", "3"), skies={"3": "open"})
        self.assertEqual((own["kind"], own["wall"], own["storeys"]), ("barn", "stone", 1))

    def test_a_legend_homes_house_has_only_its_real_way_and_no_room_of_the_home_beside_it(self):
        made = self.part("The Foyer", self.TOWN, description="A warm foyer.", exits={"south": ["2"], "east": ["7"]}, frame_rooms=("1", "7"))
        frames = self.frames({"1": self.cell_row(0, 1), "7": self.cell_row(1, 1)}, {"2": self.cell_row(0, 0, sky="open")})
        sides = [way("1", "south", "2"), way("1", "east", "7")]
        rows = plots.table([made], frames, sides)
        plot = plots.Plot.read(rows[0]["design"])
        self.assertEqual((plot.cells, plot.closed, plot.around["east"]["out"]), ({(0, 0): {"south": plots.Way(2.75, 3.4)}}, {(0, 0): set()}, True))
        self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])

    def test_a_legend_home_with_a_cellar_takes_the_plot_of_its_entrance_room_alone(self):
        made = self.part("Well-kept Stable", self.TOWN, description="A stable.", frame_rooms=("1", "9"), stores={"9": -1}, rooms=("1", "9"))
        self.assertEqual((made["rooms"], made["over_or_under"], made["kind"], made["storeys"]), (["1"], [], "barn", 2))
        self.assertEqual(made["legend"]["inside"], ["9"])

    def test_a_legend_home_that_stands_on_its_own_plot_keeps_its_look_but_only_its_street_way(self):
        made = self.part("Miriath's Stable", self.TOWN, description="The stable has a gate to the south.", materials={"walls": "dressed_stone"},
                         exits={"south": ["2"], "north": ["3"]}, frame_rooms=("1", "3"), skies={"3": "open"})
        frames = self.frames({"1": self.cell_row(0, 1), "3": self.cell_row(0, 2, sky="open")}, {"2": self.cell_row(0, 0, sky="open")})
        sides = [way("1", "south", "2"), way("1", "north", "3", width=1.1, height=2.6)]
        rows = plots.table([made], frames, sides)
        plot = plots.Plot.read(rows[0]["design"])
        self.assertEqual((made["storeys"], plot.cells, plot.closed),
                         (1, {(0, 0): {"south": plots.Way(2.75, 3.4)}}, {(0, 0): set()}))
        self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])

    def half_street(self, x, wide, **said):
        made = self.part("The Foyer", self.TOWN, description="A warm foyer.")
        frames = self.frames({"1": self.cell_row(0, 1)}, {"2": row(x, -0.5, "open", wide)})
        sides = [way("1", "south", "2", **said)]
        rows = plots.table([made], frames, sides)
        return plots.Plot.read(rows[0]["design"]), rows, frames, sides

    def test_a_legend_homes_door_stands_at_the_middle_of_a_half_street(self):
        for x, at in ((-0.5, -4.0), (0.0, 4.0)):
            plot, rows, frames, sides = self.half_street(x, 0.5)
            self.assertEqual(plot.cells, {(0, 0): {"south": plots.Way(2.75, 3.4, at)}})
            self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])
            middle = [{**rows[0], "design": replace(plot, cells={(0, 0): {"south": plots.Way(2.75, 3.4)}}).name}]
            self.assertTrue(place_checks.plot_faults(middle, frames, sides, []))

    def test_a_legend_homes_door_too_wide_for_the_half_stays_in_the_middle(self):
        plot, rows, frames, sides = self.half_street(0.0, 0.5, width=9.0)
        self.assertEqual(plot.cells[(0, 0)]["south"].at, 0.0)
        self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])

    def test_a_covered_way_of_a_legend_home_stays_where_it_is(self):
        plot, rows, frames, sides = self.half_street(0.0, 0.5, secret=True)
        self.assertEqual([w.at for cell in plot.hidden.values() for w in cell.values()], [0.0])
        self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])

    def test_a_house_of_a_homes_inner_room_is_judged_in_the_homes_own_frame(self):
        made = {"key": "7", "rooms": ["7"], "kind": "house", "wall": "stone", "state": "kept", "people": "dunedain", "storeys": 1}
        sides = [way("1", "south", "2"), way("7", "west", "1")]
        for entrance in ({"entrance": "1"}, {}):
            home = {"kind": "legendhome", "front": {"room": "2", "dir": "north"}, "rooms": {"1": self.cell_row(0, 1, sky="open"), "7": self.cell_row(1, 1)}, **entrance}
            frames = {"space:home": home, "space:town": {"rooms": {"2": self.cell_row(0, 0, sky="open")}}}
            rows = plots.table([made], frames, sides)
            self.assertEqual(plots.Plot.read(rows[0]["design"]).cells, {(0, 0): {"west": plots.Way(2.75, 3.4)}})
            self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])
            self.assertTrue(place_checks.plot_faults(rows, frames, sides[:1], []), "a doorway with no way is still a fault")

    def test_a_house_beside_a_garden_home_closes_that_side(self):
        table = {**plot_house.table(), "towns": {"space:town": self.TOWN}}
        with mock.patch.object(plot_house, "table", return_value=table):
            house = plot_house.part(self.world("One House", description="A house.", frame="space:home-1", room="1", front_room="2"), ["1"])
        frames = {"space:home-1": {"kind": "legendhome", "front": {"room": "2", "dir": "north"}, "rooms": {"1": self.cell_row(0, 1)}, "entrance": "1"},
                  "space:garden": {"kind": "legendhome", "front": {"room": "4", "dir": "north"},
                                   "rooms": {"3": self.cell_row(1, 1, sky="open")}, "entrance": "3"},
                  "space:town": {"rooms": {"2": self.cell_row(0, 0, sky="open"), "4": self.cell_row(1, 0, sky="open")}}}
        sides = [way("1", "south", "2"), way("3", "south", "4")]
        rows = plots.table([house], frames, sides)
        plot = plots.Plot.read(rows[0]["design"])
        self.assertEqual((plot.closed, plot.around["east"]["out"]), ({(0, 0): {"east"}}, False))
        self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])

    def test_the_layout_records_a_garden_home_only_in_a_towns_look(self):
        from bake.layout_py import layout_placement
        layout = SimpleNamespace(frames=SimpleNamespace(frame_of={"2": "space:town"}), rects=SimpleNamespace(realised={}))
        record = {"display": "legendhome", "legend_house": True, "door_look": "garden", "front": {"room": "2", "dir": "north", "to": "1"}}
        with mock.patch.object(layout_placement, "towns", return_value={"space:town"}):
            layout_placement.legend_garden(layout, record)
            self.assertTrue(record.get("legend_garden"))
            house = {"display": "legendhome", "legend_house": True, "door_look": "house", "front": {"room": "2", "dir": "north", "to": "1"}}
            layout_placement.legend_garden(layout, house)
            self.assertFalse(house.get("legend_garden", False))
        with mock.patch.object(layout_placement, "towns", return_value=set()):
            outside = {"display": "legendhome", "legend_house": True, "door_look": "garden", "front": {"room": "2", "dir": "north", "to": "1"}}
            layout_placement.legend_garden(layout, outside)
            self.assertFalse(outside.get("legend_garden", False))

    def test_a_laid_out_legend_frame_carries_its_kind_front_and_entrance(self):
        space = {"display": "legendhome", "has_display": True, "legend_house": True, "front_to": "3",
                 "front_way": {"room": "4", "dir": "north", "to": "3"}}
        world = SimpleNamespace(layout=SimpleNamespace(space=lambda frame: space))
        self.assertEqual(laid_town.frame_head(world, "space:home"),
                         {"kind": "legendhome", "front": {"room": "4", "dir": "north"}, "entrance": "3"})

    def test_homes_in_a_row_see_each_other_in_the_town_frame(self):
        table = {**plot_house.table(), "towns": {"space:town": self.TOWN}}
        with mock.patch.object(plot_house, "table", return_value=table):
            one = plot_house.part(self.world("One House", description="A house.", frame="space:home-1", room="1", front_room="2"), ["1"])
            two = plot_house.part(self.world("Two House", description="A house.", frame="space:home-2", room="3", front_room="4",
                                             frame_rooms=("3",)), ["3"])
        frames = {"space:home-1": {"kind": "legendhome", "front": {"room": "2", "dir": "north"}, "rooms": {"1": self.cell_row(0, 1)}, "entrance": "1"},
                  "space:home-2": {"kind": "legendhome", "front": {"room": "4", "dir": "north"}, "rooms": {"3": self.cell_row(1, 1)}, "entrance": "3"},
                  "space:town": {"rooms": {"2": self.cell_row(0, 0, sky="open"), "4": self.cell_row(1, 0, sky="open")}}}
        sides = [way("1", "south", "2"), way("3", "south", "4")]
        rows = plots.table([one, two], frames, sides)
        plots_by_room = {made["rooms"][0]: plots.Plot.read(made["design"]) for made in rows}
        self.assertEqual((plots_by_room["1"].closed, plots_by_room["1"].around["east"]["out"]), ({(0, 0): {"east"}}, False))
        self.assertEqual((plots_by_room["3"].closed, plots_by_room["3"].around["west"]["out"]), ({(0, 0): {"west"}}, False))
        self.assertEqual(place_checks.plot_faults(rows, frames, sides, []), [])


class Check(unittest.TestCase):
    def test_the_check_ends_on_where_its_doorway_sizes_come_from_whatever_it_found(self):
        for asked, code in (({"made-up"}, 0), ({"made-up", "nobody-built-this"}, 1)):
            with self.subTest(code=code), tempfile.TemporaryDirectory() as folder:
                out, said, left = Path(folder) / "plots", io.StringIO(), 0
                out.mkdir()
                (out / "made-up.json").write_text("{}", encoding="utf-8")
                with mock.patch.object(plot_houses, "OUT", out), mock.patch.object(plot_houses, "text_of", return_value="{}"), mock.patch.object(sys, "argv", ["plot_houses", "--check"]), \
                        mock.patch.object(plot_houses, "needed", return_value=plot_houses.Needed(asked, set())), contextlib.redirect_stdout(said):
                    try:
                        plot_houses.main()
                    except SystemExit as stopped:
                        left = stopped.code
                self.assertEqual((left, said.getvalue().splitlines()[-1]), (code, "doorway sizes come from the last bake; the edge step names the final list"))


class Footing(unittest.TestCase):
    def world(self, views, people="mannish", skies=None, ups=None, trees=()):
        layout = SimpleNamespace(of=lambda room: {"centre": (float(room), 0.0), **views[room]}, scale_of=lambda room: views[room].get("scale", 1.0), floor=lambda room: views[room].get("floor", 0.0),
                                 frame_of=lambda room: FRAME, frame_rooms=lambda frame: list(views), authored_storey=lambda room: views[room].get("storey", 0),
                                 house_facing=lambda room: {})
        exits = {room: view.get("exits", {}) for room, view in views.items()}
        catalogue = SimpleNamespace(rooms=views, keys={}, targets=lambda room, side: exits[room].get(side, []), field=lambda room, name: "INDOORS")
        return SimpleNamespace(layout=layout, catalogue=catalogue, resolve=lambda room: {}, sky=SimpleNamespace(look_sky=lambda room: (skies or {}).get(room, "roofed")),
                               people=SimpleNamespace(of=lambda room: people, kit_culture=lambda room: people), up_a_tree=lambda room: room in trees)

    def asked(self, name, own_plans=(), views=None, **facts):
        views = views or {"1": {"exits": {"east": ["2"]}}, "2": {}}
        w = self.world(views, skies={"2": "open", **facts.pop("skies", {})}, **facts)
        said = house_type.type_of([(name, "")])
        with mock.patch.object(plot_house, "table", return_value=dict(plot_house.table(), own_plans={frame: {"why": "why"} for frame in own_plans})), \
                mock.patch.object(kit_house, "told_by", return_value=said), \
                mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": name, "description": ""}):
            return plot_house.asked(w, ["1"]).get("footing", "")

    def test_a_hobbit_plot_house_is_allowed_in_the_places_that_have_its_dressing(self):
        views = {"1": {"exits": {"east": ["2"], "down": ["3"]}}, "2": {}, "3": {"storey": -1, "floor": -4.6}}
        w = self.world(views, people="hobbit", skies={"2": "open"})
        w.catalogue.keys = {room: "mume:" + room for room in views}
        said = {"1": "A House", "2": "A Street", "3": "A Cellar"}
        with mock.patch("bake.room_rules.room_facts.words.room_words",
                        side_effect=lambda catalogue, room: {"name": said[room], "description": ""}):
            self.assertEqual(plot_house.part(w, ["1", "3"]), {})
            for frame in ("space:the-stoor-village", "space:a-small-mathom-house"):
                w.layout.frame_of = lambda room, frame=frame: frame
                made = plot_house.part(w, ["1", "3"])
                self.assertEqual((made["rooms"], made["over_or_under"], made["people"], made["wall"]),
                                 (["1"], ["3"], "hobbit", "whitewash"))
                self.assertEqual(made["storeys"], 1)
                self.assertTrue(all(roof[0] == "thatch" for roof in plots.roofs_of(made["people"], made["kind"])))

    def test_a_whole_or_half_room_is_a_plot_and_a_squeezed_one_is_fitted(self):
        for view, want in (({}, "plot"), ({"size": (0.5, 1.0)}, "plot"), ({"size": (0.4, 1.0)}, ""), ({"size": (0.4, 0.8), "scale": 0.7}, "fitted"), ({"size": (0.5, 1.0), "scale": 0.5}, "fitted")):
            self.assertEqual(self.asked("A Barn", views={"1": {"exits": {"east": ["2"]}, **view}, "2": {}}), want, view)

    def test_a_perch_up_a_tree_is_no_roof_walk_of_the_house_below_it(self):
        views = {"1": {"exits": {"south": ["2"], "up": ["3"]}}, "2": {}, "3": {"storey": 2}}
        for trees, want in (((), ""), (("3",), "plot")):
            self.assertEqual(self.asked("A Barn", views=views, skies={"3": "open"}, trees=trees), want, trees)

    def test_rooms_at_full_height_that_fill_one_cell_together_are_one_plot(self):
        half = {"size": (0.5, 1.0)}
        for east, scale, want in ((0.5, 1.0, "plot"), (0.5, 0.7, "fitted"), (0.75, 1.0, "fitted")):
            w = self.world({"1": {**half, "centre": (0.0, 0.0), "scale": scale}, "2": {**half, "centre": (east, 0.0), "scale": scale}})
            self.assertEqual(plot_house.footing(w, ["1", "2"]), want, (east, scale))

    def test_rooms_on_two_floors_or_on_no_grid_are_no_plot(self):
        whole = {"1": {"exits": {"east": ["2"]}}, "2": {"exits": {"west": ["1"]}}}
        self.assertEqual(plot_house.footing(self.world(whole), ["1", "2"]), "plot")
        self.assertEqual(plot_house.footing(self.world({**whole, "2": {"exits": {"west": ["1"]}, "floor": 1.0}}), ["1", "2"]), "fitted")
        self.assertEqual(plot_house.footing(self.world({"1": {}, "2": {}}), ["1", "2"]), "fitted")

    def joined(self, views, icon="town", floors=None, asked="1", **facts):
        w = self.world({room: {**view, "floor": (floors or {}).get(room, 0.0)} for room, view in views.items()})
        w.catalogue.keys, w.catalogue.ids = {room: "mume:" + room for room in views}, {"mume:" + room: room for room in views}
        w.layout.space, w.layout.house = (lambda space: {"icon": icon}), (lambda room: [room])
        said = {"rooms": ["mume:1", "mume:2"], "source": "a person", "why": "one house", **facts}
        with mock.patch.object(plot_house, "table", return_value={**plot_house.table(), "joined": {"most_cells": 2, "houses": [said]}}):
            return plot_house.own_rooms(w, [asked])

    def test_rooms_are_one_house_only_where_a_hand_says_so(self):
        halves = {"1": {"centre": (0.25, 0.5), "size": (0.5, 1.0)}, "2": {"centre": (0.75, 0.5), "size": (0.5, 1.0)}}
        for asked in halves:
            self.assertEqual(self.joined(halves, asked=asked), ["1", "2"])
            self.assertEqual(self.joined(halves, asked=asked, rooms=["mume:8", "mume:9"]), [asked])

    def test_a_hole_in_a_row_of_houses_has_no_rooms_and_is_no_house(self):
        self.assertEqual(plot_house.own_rooms(self.world({"1": {}}), []), [])
        self.assertEqual(plot_house.asked(self.world({"1": {}}), []), {})
        self.assertEqual(plot_house.part(self.world({"1": {}}), []), {})

    def test_a_join_that_breaks_its_rule_stops_the_step(self):
        halves = {"1": {"centre": (0.25, 0.5), "size": (0.5, 1.0)}, "2": {"centre": (0.75, 0.5), "size": (0.5, 1.0)}}
        large = {"1": {"centre": (0.5, 0.5), "size": (1.0, 1.0)}, "2": {"centre": (1.75, 0.5), "size": (1.5, 1.0)}}
        apart = {**halves, "2": {"centre": (1.75, 0.5), "size": (0.5, 1.0)}}
        for views, facts, why in ((large, {}, "more than 2 cells"), (apart, {}, "one rectangle"), (halves, {"floors": {"2": 1.0}}, "one floor"),
                                  (halves, {"why": ""}, "its reason"), (halves, {"source": ""}, "its source"), (halves, {"rooms": ["mume:1"]}, "two rooms")):
            with self.subTest(why=why), self.assertRaisesRegex(plot_house.BadJoin, why):
                self.joined(views, **facts)

    def test_two_rooms_are_one_house_outside_a_town_too_and_three_are_shown_first(self):
        halves = {"1": {"centre": (0.25, 0.5), "size": (0.5, 1.0)}, "2": {"centre": (0.75, 0.5), "size": (0.5, 1.0)}}
        three = {room: {"centre": (at, 0.5), "size": (0.5, 1.0)} for room, at in (("1", 0.25), ("2", 0.75), ("3", 1.25))}
        rooms = ["mume:1", "mume:2", "mume:3"]
        self.assertEqual(self.joined(halves, icon="village"), ["1", "2"])
        self.assertEqual(self.joined(halves, icon=None), ["1", "2"])
        self.assertEqual(self.joined(three, rooms=rooms), ["1", "2", "3"])
        with self.assertRaisesRegex(plot_house.BadJoin, "shown to the user first"):
            self.joined(three, icon="village", rooms=rooms)

    def test_two_rooms_outside_a_town_may_be_drawn_smaller_if_both_are(self):
        def small(first, second):
            return {"1": {"centre": (0.5, 0.325), "size": (0.65, 0.65), "scale": first}, "2": {"centre": (0.5, 0.975), "size": (0.65, 0.65), "scale": second}}
        self.assertEqual(self.joined(small(0.65, 0.65), icon="village"), ["1", "2"])
        for views, icon, why in ((small(0.65, 1.0), "village", "one scale"), (small(0.65, 0.65), "town", "full scale")):
            with self.subTest(icon=icon), self.assertRaisesRegex(plot_house.BadJoin, why):
                self.joined(views, icon=icon)

    def test_rooms_of_two_places_or_of_the_open_land_are_never_joined(self):
        row = {"rooms": ["mume:1", "mume:2"], "source": "a person", "why": "one house"}
        for frames in (("space:one", "space:other"), (plot_house.WORLD, plot_house.WORLD)):
            ground = {room: plot_house.Ground(room, frame, (at, 0.0, 1.0, 1.0), 1.0, 0.0) for room, frame, at in zip(("1", "2"), frames, (0.0, 1.0), strict=True)}
            with self.subTest(frames=frames), self.assertRaisesRegex(plot_house.BadJoin, "no one place"):
                plot_house.rooms_of_join(row, {"mume:1": "1", "mume:2": "2"}, ground.get, lambda frame: "village")

    def test_the_kind_comes_from_every_room_that_says_it_is_a_house(self):
        views = {"1": {"exits": {"east": ["2"], "up": ["3"]}}, "2": {}, "3": {"storey": 1}}
        w = self.world(views, skies={"2": "open"})
        w.catalogue.keys = {room: "mume:" + room for room in views}
        names = {"1": "main room", "2": "a road", "3": "farmhouse"}
        said = {room: {"name": name, "description": ""} for room, name in names.items()}
        w.resolve = lambda room: {}
        with mock.patch("bake.room_rules.room_facts.words.room_words", side_effect=lambda catalogue, room: said[room]):
            found = plot_house.part(w, ["1", "3"])
        self.assertEqual((found["rooms"], found["kind"], found["wall"]), (["1"], "farmhouse", "limewash"))

    def test_a_town_with_its_own_plan_and_a_castle_draw_their_own_houses(self):
        self.assertEqual(self.asked("A Barn", own_plans=[FRAME]), "")
        self.assertEqual(self.asked("The Castle Stables"), "")
        self.assertEqual(self.asked("A Watchtower"), "")

    def test_a_room_nobody_is_known_to_have_built_is_of_the_people_of_its_place(self):
        w = self.world({"1": {}, "2": {}, "3": {}})
        for others, want in ((("", "orc"), "orc"), (("", ""), "")):
            held = dict(zip(("2", "3"), others, strict=True))
            w.people = SimpleNamespace(of=lambda room, held=held: held.get(room, ""), kit_culture=lambda room: "")
            with mock.patch.object(kit_house, "people_of", return_value=""):
                self.assertEqual(plot_house.builders_of(w, ["1"]), want)

    def test_a_loft_or_a_cellar_drawn_at_the_same_cell_is_another_storey(self):
        views = {"1": {"exits": {"east": ["2"], "up": ["3"], "down": ["4"]}}, "2": {}, "3": {"storey": 1, "floor": 4.6}, "4": {"storey": -1, "floor": -4.6}}
        w = self.world(views, skies={"2": "open"})
        self.assertEqual(kit_house.ground_rooms(w, ["1", "3", "4"], [("1", "east", "2")]), ["1"])
        for name, storeys in (("Bedroom", 2), ("The Hayloft", 1), ("Attic", 1)):
            with mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": name, "description": ""}):
                self.assertEqual(plot_house.stacked(w, ["1", "3", "4"], ["1"]), storeys, name)

    def test_a_sign_hangs_on_a_trade_that_is_open_where_the_street_has_none(self):
        w = self.world({"1": {}, "2": {}}, skies={"2": "open"})
        for kind, state, street, want in (("inn", "worn", "A road.", "tankard"), ("inn", "abandoned", "A road.", ""), ("inn", "", "A wooden sign hangs over the door.", ""),
                                          ("inn", "", "There is no sign of life.", "tankard"), ("inn", "", "The building looks inconspicuous.", ""), ("house", "", "A road.", None)):
            w.resolve = lambda room, state=state: {"materials": {"state": state}}
            with mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": "", "description": street}):
                boards = [front["board"] for front in plot_house.fronts_of(w, ["1"], kind, [("1", "east", "2")])]
                self.assertEqual(boards, [] if want is None else [want], (kind, state, street))

    def test_the_way_the_house_faces_comes_first_and_the_others_follow(self):
        w = self.world({"1": {}, "2": {}, "3": {}}, skies={"2": "open", "3": "open"})
        w.resolve, w.layout.house_facing = (lambda room: {}), (lambda room: {"room": "1", "dir": "south"})
        with mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": "", "description": ""}):
            fronts = plot_house.fronts_of(w, ["1"], "inn", [("1", "east", "2"), ("1", "south", "3")])
        self.assertEqual([front["side"] for front in fronts], ["south", "east"])

    def test_a_shop_hangs_the_emblem_of_its_trade(self):
        w = self.world({"1": {}})
        for kind, name, want in (("shop", "The Bakery", "loaf"), ("shop", "The Weapon Shop", "sword"), ("shop", "General Store", "sack"), ("inn", "The Baker's Arms", "tankard")):
            with mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": name, "description": ""}):
                self.assertEqual(plot_house.trade_of(w, ["1"], kind), want, name)
        self.assertLessEqual({*plot_house.table()["trades"], *(kind["sign"] for kind in plot_house.table()["types"].values() if "sign" in kind)}, set(plot_house.table()["signs"]))

    def test_a_look_of_open_sky_cannot_take_a_sunless_room_out_of_a_house_and_a_named_house_has_only_its_own_rooms(self):
        exits = {"1": {"east": real_way(["2"])}, "2": {"west": real_way(["1"])}}
        for flag, look in (("NO_SUNDEATH", "roofed"), ("", "open")):
            step = real_world(exits, [("1", "east", "2")], hand={"2": {"look_sky": "open"}}, terrain="INDOORS")
            step.catalogue.rooms["2"]["fields"]["sundeath"] = [flag]
            self.assertEqual(step.sky.look_sky("2"), look, flag)
            frame = step.layout.frame_of("1")
            for leaves, own in (({}, ["1", "2"]), ({"mm:1": {"room": "1", "rooms": ["mm:1"]}}, ["1"])):
                with mock.patch.object(plot_house, "table", return_value={**plot_house.table(), "own_plans": {frame: {"why": "its plan", "leaves": leaves}}}):
                    self.assertEqual(plot_house.own_rooms(step, ["1", "2"]), own, (flag, own))

    def test_a_named_house_is_laid_out_over_its_own_rooms_and_the_others_are_its_neighbours(self):
        views = {"1": {"exits": {"south": ["3"], "east": ["2"]}}, "2": {"exits": {"west": ["1"]}}, "3": {}}
        w = self.world(views, skies={"3": "open"})
        w.catalogue.keys, w.resolve = {room: "mume:" + room for room in views}, (lambda room: {})
        own = {FRAME: {"why": "its plan", "leaves": {"mume:1": {"room": "1", "rooms": ["mume:1"]}}}}
        with mock.patch.object(plot_house, "table", return_value={**plot_house.table(), "own_plans": own}), \
                mock.patch.object(kit_house, "told_by", return_value=house_type.type_of([("A Temple", "")])), \
                mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": "A Temple", "description": ""}):
            made = plot_house.part(w, ["1", "2"])
        self.assertEqual((made["rooms"], made["over_or_under"]), (["1"], []))
        rows = {"1": row(0, 0), "2": row(1, 0), "3": row(0, -1, sky="open")}
        plot = plots.Plot.read(plots.table([made], {FRAME: {"rooms": rows}}, [way("1", "south", "3"), way("1", "east", "2")])[0]["design"])
        self.assertEqual((sorted(plot.cells[(0, 0)]), plot.closed), (["east", "south"], {(0, 0): {"east"}}))

    def test_a_house_under_a_roof_walk_gets_no_roof_of_its_own(self):
        views = {"1": {"exits": {"east": ["2"]}, "centre": (0.0, 0.0)}, "2": {"centre": (1.0, 0.0)}, "3": {"storey": 2, "centre": (0.0, 0.0)}}
        self.assertEqual(self.asked("A Hovel", views=views, skies={"3": "open"}), "")
        self.assertEqual(self.asked("A Hovel", views=views), "plot")
        self.assertEqual(self.asked("A Hovel", views={**views, "3": {"storey": 2, "centre": (1.0, 0.0)}}, skies={"3": "open"}), "plot")
        self.assertEqual(self.asked("A Hovel", views={**views, "3": {"storey": -1, "centre": (0.0, 0.0)}}, skies={"3": "open"}), "plot")

    def town(self, **rows):
        w = self.world({"1": {"exits": {"east": ["2"]}}, "2": {}}, skies={"2": "open"})
        w.catalogue.keys, w.resolve = {"1": "mume:made-up"}, (lambda room: {})
        said = {"name": "A House", "description": ""}
        with mock.patch.object(plot_house, "table", return_value={**plot_house.table(), **rows}), mock.patch.object(kit_house, "told_by", return_value=house_type.type_of([("A House", "")])), \
                mock.patch("bake.room_rules.room_facts.words.room_words", return_value=said):
            return plot_house.part(w, ["1"])

    def test_a_town_with_a_plan_of_its_own_leaves_a_house_to_its_plot_only_by_name(self):
        own = {FRAME: {"why": "its plan", "leaves": {"mume:made-up": {"room": "1", "gable": "north", "why": "left out"}}}}
        self.assertEqual(self.town(own_plans=own)["fronts"], [{"room": "1", "side": "north", "board": "", "wall": True}])
        self.assertEqual(self.town(own_plans={FRAME: {"why": "its plan", "leaves": {"mume:other": {}}}}), {})

    def test_a_house_in_a_town_is_built_as_its_town_where_nothing_was_read(self):
        look = {FRAME: {"wall": "stone", "state": "old", "storeys": 2, "why": "stone houses"}}
        made = self.town(towns=look)
        self.assertEqual((made["wall"], made["state"], made["storeys"]), ("stone", "old", 2))
        self.assertEqual(self.town(towns={})["storeys"], 1)

    def test_a_house_a_town_leaves_out_is_in_none_of_the_towns_crowns(self):
        drawn = set()
        for town in ("bree", "fornost"):
            with open(os.path.join(ROOT, "data", "house_kit", town + "_crowns.json"), encoding="utf-8") as handle:
                drawn |= {room for crown in json.load(handle)["crowns"].values() for room in crown["rooms"]}
        for plan in plot_house.table()["own_plans"].values():
            self.assertEqual(drawn & {row["room"] for row in plan.get("leaves", {}).values()}, set())
        self.assertEqual(drawn & {room for row in plot_house.table()["joined"]["houses"] for room in row["room"].split(", ")}, set())

    def test_a_house_whose_parts_are_not_made_yet_waits_and_says_why(self):
        w = self.world({"1": {"exits": {"east": ["2"]}}, "2": {}}, skies={"2": "open"})
        w.catalogue.keys = {"1": "mume:made-up"}
        with mock.patch.object(kit_house, "told_by", return_value=house_type.type_of([("A Barn", "")])), \
                mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": "A Barn", "description": ""}):
            self.assertEqual(plot_house.asked(w, ["1"])["footing"], "plot")
            with mock.patch.object(plot_house, "table", return_value={**plot_house.table(), "waits": {"mume:made-up": {"why": "open sides"}}}):
                self.assertEqual(plot_house.asked(w, ["1"]), {})
        self.assertTrue(all(row["why"] for row in plot_house.table()["waits"].values()))

    def test_a_name_says_a_house_is_old_or_falling_down_where_nothing_was_read(self):
        w = self.world({"1": {}})
        for name, description, read, want in (("Decrepit Hut", "This ramshackle old hut still stands.", "", "ramshackle"), ("A Hut", "A spade is leaning against the wall.", "", "kept"),
                                              ("Decrepit Hut", "", "well_kept", "kept"), ("An Overgrown Hut", "", "", "old"), ("Lean-to", "", "", "kept")):
            w.resolve = lambda room, read=read: {"materials": {"state": read}}
            with mock.patch("bake.room_rules.room_facts.words.room_words", return_value={"name": name, "description": description}):
                self.assertEqual(kit_house.state_of(w, ["1"], "hut"), want, (name, read))

    def test_an_inner_room_a_road_and_a_house_with_a_platform_on_it_get_no_house(self):
        for name in ("A Bedroom", "Dark Road", "The Forgotten Tales"):
            self.assertEqual(self.asked(name), "", name)
        topped = {"1": {"exits": {"east": ["2"], "up": ["3"]}}, "2": {}, "3": {"storey": 1}}
        self.assertEqual(self.asked("A Hovel", views=topped), "plot")
        self.assertEqual(self.asked("A Hovel", views=topped, skies={"3": "open"}), "")


class Shipped(unittest.TestCase):
    ROWS: ClassVar[dict] = {"1": row(0, 0), "2": row(1, 0), "3": row(0, -1, sky="open")}
    WAYS = (way("1", "south", "3"),)

    def faults(self, rows=None, ways=None, houses=(), design=None):
        made = plots.table([house("1", "2")], {FRAME: {"rooms": self.ROWS}}, [way("1", "south", "3")])
        return place_checks.plot_faults(design or made, {FRAME: {"rooms": rows or self.ROWS}}, self.WAYS if ways is None else ways, houses)

    def test_a_plot_house_on_its_rooms_holds_and_each_rule_broken_is_named(self):
        self.assertEqual(self.faults(), [])
        self.assertEqual(len(self.faults(rows={**self.ROWS, "2": row(1, 0, wide=0.5)})), 1)
        self.assertEqual(len(self.faults(rows={**self.ROWS, "2": row(1, 0, floor=0.5)})), 1)
        self.assertEqual(len(self.faults(rows={**self.ROWS, "2": row(0, 1)})), 1)
        self.assertEqual(len(self.faults(ways=())), 1)
        self.assertEqual(len(self.faults(ways=(*self.WAYS, way("2", "south", "3")))), 1)
        self.assertEqual(len(self.faults(ways=(way("1", "south", "3", width=2.1),))), 1)
        self.assertEqual(len(self.faults(ways=(way("1", "south", "3", at=1.0),))), 1)

    def test_a_hidden_way_and_its_door_part_hold_each_other(self):
        secret = (way("1", "south", "3", secret=True),)
        made = plots.table([house("1", "2")], {FRAME: {"rooms": self.ROWS}}, secret)
        self.assertEqual(self.faults(ways=secret, design=made), [])
        self.assertEqual(len(self.faults(ways=(), design=made)), 2, "no way for its part, and none for its painted door")
        self.assertEqual(len(self.faults(ways=(way("1", "south", "3", width=2.1, secret=True),), design=made)), 1)
        self.assertEqual(len(self.faults(design=made)), 3, "a way no longer hidden has a part and no doorway, and its house a painted door")
        self.assertEqual(len(self.faults(ways=secret)), 3, "a way hidden since has a doorway and no part, and its house no painted door")
        built_up = {**self.ROWS, "3": row(0, -1)}
        self.assertEqual(len(self.faults(rows=built_up, ways=secret, design=made)), 1, "a neighbour's wall stands before the painted door")

    def test_a_painted_door_stands_on_the_wall_its_houses_key_chooses(self):
        rows, secret = {**self.ROWS, "4": row(1, -1, sky="open"), "5": row(-1, 0, sky="open")}, (way("1", "south", "3", secret=True),)
        (made,) = plots.table([house("1", "2")], {FRAME: {"rooms": rows}}, secret)
        plot = plots.Plot.read(made["design"])
        walls = [((0, 0), "south"), ((1, 0), "south"), ((0, 0), "west")]
        self.assertIn(plot.painted, walls)
        for wall in walls:
            moved = [{**made, "design": replace(plot, painted=wall).name}]
            self.assertEqual(len(self.faults(rows=rows, ways=secret, design=moved)), int(wall != plot.painted), wall)
        self.assertNotIn("key", plots.table([house("1", "2")], {FRAME: {"rooms": rows}}, [way("1", "south", "3")])[0], "only a painted door asks the key")

    def test_the_rooms_of_a_joined_house_are_held_each_to_its_own_rectangle(self):
        rows = {"1": row(0, 0.5, wide=0.5, deep=0.5), "2": row(0, 0, wide=0.5, deep=0.5), "3": row(0.5, 0, wide=0.5), "4": row(0.5, -1, sky="open")}
        ways = (way("3", "south", "4", width=1.1, height=2.6),)
        made = plots.table([house("1", "2", "3")], {FRAME: {"rooms": rows}}, ways)
        self.assertEqual(self.faults(rows=rows, ways=ways, design=made), [])
        self.assertEqual(len(self.faults(rows={**rows, "3": row(0.5, 0, wide=0.5, deep=0.5)}, ways=ways, design=made)), 1)

    def test_a_room_has_one_house(self):
        self.assertEqual(len(self.faults(houses=[{"rooms": ["2"], "model": "hut"}])), 1)
        made = plots.table([house("1", "2")], {FRAME: {"rooms": self.ROWS}}, self.WAYS)
        self.assertEqual(len(self.faults(design=made + made)), 2)


class VillageDoors(unittest.TestCase):
    def test_the_model_outside_a_village_draws_only_the_way_into_the_village(self):
        frames = {"1": FRAME, "2": FRAME, "3": ""}
        spaces = {"1": FRAME, "2": "space:a-house-in-it", "3": ""}
        layout = SimpleNamespace(of=lambda room: {"space": spaces[room]}, space_of=spaces.get, frame_of=frames.get, house_model=lambda room: spaces[room] == FRAME)
        for far, want in (("2", ""), ("3", "model:" + FRAME)):
            self.assertEqual(way_sides.model_of(SimpleNamespace(layout=layout), {"a": "1", "b": far}, {})[0], want)


class NeededGardenHome(unittest.TestCase):
    def test_a_garden_home_and_its_towns_frame_are_laid_out_for_the_designs(self):
        asked = []
        world = SimpleNamespace(
            catalogue=SimpleNamespace(rooms={"9": {}}),
            layout=SimpleNamespace(frames=lambda: ["space:garden-home"], frame_of={"9": "space:garden-home", "3": "space:fornost-erain"}.get))
        laid = SimpleNamespace(readers=SimpleNamespace(plan_of=lambda room: {}))

        def laid_out(frames):
            asked.append(frames)
            return {}, {}

        with (mock.patch.object(laid_town, "laid", return_value=(laid, world)), mock.patch.object(laid_town, "laid_out", laid_out),
              mock.patch.object(laid_town, "sight", return_value=None),
              mock.patch.object(plot_house, "legend_record", return_value={"front": "3 north"}),
              mock.patch.object(plot_house, "record_front", return_value=("9", "3")),
              mock.patch.object(plot_house, "part", return_value={"design": "garden", "key": "k"}),
              mock.patch.object(plot_houses.plots, "every_look_worn"), mock.patch.object(plot_houses.plots, "table", return_value=[])):
            plot_houses.needed()
        self.assertEqual(asked, [("space:fornost-erain", "space:garden-home")])


if __name__ == "__main__":
    unittest.main()
