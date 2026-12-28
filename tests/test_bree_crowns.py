from __future__ import annotations

import colorsys
import itertools
import json
import math
import os
import random
import unittest
from unittest import mock

from bake.edges import plots_beside
from tools.house_lab import bree, bree_crowns, checks, laid_town, part_mesh, plan, plan_audit

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CROWNS_PATH = os.path.join(ROOT, "data", "house_kit", "bree_crowns.json")


def plot_of(row):
    size = float(plan.P.CELL)
    return row[0] * size, -(row[1] + row[3]) * size, (row[0] + row[2]) * size, -row[1] * size


def windows_not_drawn(row, room, rooms):
    """A wall side is drawn in stretches, split where the neighbour across it changes, and a window shows only when its whole frame stands in one of them, clear of a door."""
    frame = 0.13
    space = plot_of(rooms[room])
    middle = (space[0] + space[2]) / 2, (space[1] + space[3]) / 2
    pieces = row["miniature_ground"]
    doors = [p for p in pieces if p["part"] == "door" and p["size"][0]]
    for glass in (p for p in pieces if p["part"] == "blind_glass"):
        axis = 0 if round(glass["yaw"] / 90.0) % 2 == 0 else 1
        out = glass["origin"][2 - 2 * axis]
        line = space[((3, 1) if axis == 0 else (2, 0))[out < 0]]
        at = glass["origin"][2 * axis] + middle[axis]
        low, high = at - glass["size"][0] / 2 - frame, at + glass["size"][0] / 2 + frame
        cuts = {space[axis], space[axis + 2]}
        for other, plot in rooms.items():
            near = plot_of(plot)
            if other != room and line in (near[1 - axis], near[3 - axis]):
                cuts.update((near[axis], near[axis + 2]))
        in_door = any(abs(d["origin"][2 - 2 * axis] - out) < 1.0 and abs(d["origin"][2 * axis] + middle[axis] - at) < (d["size"][0] + high - low) / 2
                      for d in doors)
        if low < space[axis] or high > space[axis + 2] or any(low < cut < high for cut in cuts) or in_door:
            yield glass["key"]


def walls_of(crown, row):
    space = plot_of(row)
    middle = (space[0] + space[2]) / 2, (space[1] + space[3]) / 2
    for p in crown["placements"] + crown.get("miniature_ground", []):
        if p["part"] in ("wall", "wall_half", "plain_end", "backing", "joist_end") or p["part"].startswith("post_"):
            turn = math.radians(p["yaw"])
            along, across = abs(math.cos(turn)), abs(math.sin(turn))
            half = [(along * p["size"][i] + across * p["size"][2 - i]) / 2 for i in (0, 2)]
            x, z = p["origin"][0] + middle[0], p["origin"][2] + middle[1]
            yield p["key"], (x - half[0], z - half[1], x + half[0], z + half[1])


def shared(a, b):
    return min(min(a[2], b[2]) - max(a[0], b[0]), min(a[3], b[3]) - max(a[1], b[1]))


class BreeCrownsTest(unittest.TestCase):
    def test_a_way_does_not_merge_neighbouring_houses(self) -> None:
        plots = {str(i): [i, 0, 1, 1, 0, 0.3, 1, "", "roofed"] for i in range(1, 5)}
        plots["3"][8] = "open"
        plots["4"][2] = 0.5
        self.assertEqual(bree_crowns.building_plots(plots, {}), [["1"], ["2"]])
        self.assertEqual(bree_crowns.building_plots(plots, {"1": ["1", "2"]}), [["1", "2"]])
        for bad in ({"1": ["1", "3"]}, {"1": ["1", "4"]}, {"1": ["1", "2"], "2": ["2"]}):
            with self.assertRaises(ValueError):
                bree_crowns.building_plots(plots, bad)

    def test_houses_that_touch_at_a_corner_leave_it_to_one_of_them(self):
        def house(x, y, height=1.0):
            return [x, y, 1.0, 1.0, 0, height, 1, "", "roofed", "INDOORS"]
        for near in itertools.product((-1, 1), repeat=2):
            rows = {"a": house(0, 0), "b": house(*near), "far": house(5 * near[0], 0)}
            found = bree_crowns.standing(rows, [["a"], ["b"], ["far"]])
            self.assertFalse(plots_beside._met(*(plots_beside._spread(rows, [room], room, found[room]) for room in "ab")))
            self.assertEqual([sum(side["out"] for side in found[room].values()) for room in ("a", "b", "far")], [3, 3, 4])
            alone = bree_crowns.standing(rows, [["a"]])["a"]
            self.assertFalse(plots_beside._met(plots_beside._spread(rows, ["a"], "a", alone), dict(zip(("west", "east", "south", "north"), (
                near[0], near[0] + 1, near[1], near[1] + 1), strict=True))))

    def test_every_house_is_planned_for_the_room_the_layout_gives_it(self):
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        towns, sides = laid_town.laid_out(bree_crowns.TOWN_FRAMES)
        _, issues, _ = plan_audit.inspect_plans(doc, bree_crowns.plan_plots(towns), sides, laid_town.baked("rooms.json.gz")["rooms"])
        self.assertEqual(issues, [])

    def test_the_dainty_home_has_the_four_windows_its_words_tell_of(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            row = json.load(handle)["crowns"]["117660"]
        pieces = row["miniature_ground"] + row["placements"]
        self.assertEqual(4, sum(piece.get("part") == "blind_glass" for piece in pieces))
        towns = laid_town.baked("edges.json.gz")["frames"].values()
        rooms = next(town["rooms"] for town in towns if "117660" in town["rooms"])
        self.assertEqual([], list(windows_not_drawn(row, "117660", rooms)))

    def test_no_wall_enters_another_houses_space(self):
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        rows = bree_crowns.plan_plots(laid_town.laid_out(bree_crowns.TOWN_FRAMES)[0])
        relief = 0.05

        def plot(room):
            return plot_of(rows[room])
        held = {room: anchor for anchor, crown in crowns.items() for room in crown["rooms"]}
        built = {anchor: list(walls_of(crown, rows[anchor])) for anchor, crown in crowns.items()}
        bounds = {anchor: tuple(pick(box[i] for _, box in boxes) for i, pick in enumerate((min, min, max, max))) for anchor, boxes in built.items()}
        checked = 0
        for anchor, crown in crowns.items():
            others = [room for room, row in rows.items() if row[8] == "roofed" and row[4] == rows[anchor][4] and held.get(room, room) != anchor
                      and all(shared(plot(room), plot(mine)) < 1e-6 for mine in crown["rooms"])]
            spaces = [(room, plot(room)) for room in others if any(shared(plot(room), plot(mine)) > -2 for mine in crown["rooms"])]
            for room in {held[room] for room, _ in spaces if room in held}:
                spaces += [box for box in built[room] if shared(bounds[anchor], box[1]) > 0]
            for (key, box), (theirs, space) in itertools.product(built[anchor], spaces):
                checked += 1
                self.assertLess(shared(box, space), relief, (anchor, key, theirs))
        self.assertGreater(checked, 1000)

    def test_shared_roof_uses_the_measured_rooms(self) -> None:
        plots = {"a": [2, 4, 1, 1, 0, 0.6], "b": [1, 4, 1, 1, 0, 0.6]}
        self.assertEqual(bree_crowns.plot_cells(plots, ["a", "b"]), [(0, 0), (-1, 0)])
        for x, height in ((2, 0.6), (0.5, 0.6), (1, 5.2)):
            plots["b"][0], plots["b"][5] = x, height
            with self.assertRaises(ValueError):
                bree_crowns.plot_cells(plots, ["a", "b"])

    def test_a_house_looks_the_same_whatever_stands_beside_it(self):
        rooms = [str(n) for n in range(117600, 117660)]
        looks = {room: bree_crowns._auto_single_fixture(room).face for room in rooms}
        self.assertEqual(looks, {room: bree_crowns._auto_single_fixture(room).face for room in reversed(rooms)})
        self.assertGreater(len({face.pattern for face in looks.values()}), 6)
        self.assertGreater(len({face.paint for face in looks.values()}), 4)

    def test_strong_wall_colour_needs_the_rooms_words(self):
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        rooms = laid_town.baked("rooms.json.gz")["rooms"]
        hues = ((25, "red"), (70, "yellow"), (170, "green"), (265, "blue"), (361, "red"))
        for anchor, crown in crowns.items():
            colour = crown["finish"]["colour"]
            if not colour:
                continue
            hue, light, strong = colorsys.rgb_to_hls(*(int(colour[i:i + 2], 16) / 255 for i in (0, 2, 4)))
            if strong * (1 - abs(2 * light - 1)) <= 0.2:
                continue
            word = next(name for most, name in hues if hue * 360 < most)
            self.assertTrue(any(word in rooms[room]["text"].split(" . ", 1)[1] for room in crown["rooms"]), f"{anchor} {colour} {word}")

    def test_a_live_side_is_framed_round_the_way_it_has(self):
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        framed = 0
        for anchor, crown in crowns.items():
            for room, sides in crown.get("frames", {}).items():
                self.assertIn(room, crown["rooms"])
                for side, frame in sides.items():
                    framed += 1
                    rows = [crown["miniature_ground"][at] for at in frame["rows"]]
                    self.assertTrue(any(p["part"] == "top_rail" for p in rows), (anchor, side))
                    doors = [p for p in rows if p["part"] == "door" and p["key"].endswith("/lintel")]
                    self.assertEqual([p["size"][0] for p in doors], frame["way"][2:3], (anchor, side))
        self.assertGreater(framed, 100)

    def test_an_inn_sign_hangs_clear_of_the_door_and_the_walk(self):
        low, high = part_mesh.bounds(part_mesh.read(bree_crowns.ROOT / "assets" / "house_parts" / "inn-sign.glb"))
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        with open(bree_crowns.OUT_PATH.parent / "materials.json", encoding="utf-8") as handle:
            materials = json.load(handle)["materials"]
        signs = 0
        for crown in crowns.values():
            for sign in [p for p in crown["placements"] if p["part"] == "inn_sign"]:
                signs += 1
                self.assertEqual(sign["yaw"], 0.0, "south front")
                self.assertGreater(sign["origin"][1] + low[1], 2.4)
                self.assertTrue(os.path.exists(bree_crowns.ROOT / materials[sign["material"]]["picture"].removeprefix("res://")))
                for p in crown["placements"] + crown["miniature_ground"]:
                    if p["key"].rpartition("/")[2].startswith(("jamb", "lintel", "sill", "shutter")) and p["yaw"] == 0.0 and p["shape"] == "box" and abs(p["origin"][2] - sign["origin"][2]) < 1:
                        apart = [abs(p["origin"][i] - sign["origin"][i] - (low[i] + high[i]) / 2) - (p["size"][i] + high[i] - low[i]) / 2 for i in (0, 1)]
                        self.assertGreater(max(apart), 0.0, p["key"])
        self.assertGreater(signs, 0)

    def test_exterior_boards_do_not_replace_the_indoor_finish(self) -> None:
        fixture = bree._westhill_house("sample", "Sample", 1, "plank", "warm_cream", "kopfband", "shuttered")
        design = plan.build(fixture, 0)
        inner = {p["material"] for p in design["placements"]
                 if p["role"] == "interior" and p["storey"] == 0 and p["part"] == "wall"}
        crown = bree_crowns._extract_crown(fixture, (8.0, 8.0), ["sample"])
        outside = {p["material"] for p in crown["placements"] if p.get("ground") and p["part"] == "wall"}
        self.assertEqual({crown["lining"]}, inner)
        self.assertTrue(outside and outside.isdisjoint(inner))

    def test_ground_walls_start_at_the_room_floor_or_on_a_base_course(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        for anchor, crown in crowns.items():
            ground = crown["miniature_ground"]
            feet = [p for p in ground if p["part"] == "plinth"]
            walls = [p for p in ground if p["part"] in ("wall", "wall_half")]
            self.assertTrue(feet and walls, anchor)
            for foot in feet:
                self.assertLess(foot["origin"][1] - foot["size"][1] / 2, 0, anchor)
                self.assertGreater(foot["origin"][1] + foot["size"][1] / 2, 0, anchor)
            for wall in walls:
                self.assertGreaterEqual(round(wall["origin"][1] - wall["size"][1] / 2, 4), 0, anchor)

    def test_linings_belong_to_the_room_and_face(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        with open(bree_crowns.OUT_PATH.parent / "materials.json", encoding="utf-8") as handle:
            materials = json.load(handle)["materials"]
        exported = {}
        for plan_row in crowns.values():
            for rid, lining in plan_row.get("linings", {}).items():
                self.assertIn(rid, plan_row["rooms"])
                exported[rid] = lining
                self.assertLessEqual(lining.get("faces", {}).keys(), {"north", "south", "east", "west"})
                for face in [lining, *lining.get("faces", {}).values()]:
                    self.assertIn(face["lining"], materials)
                    if "wainscot" in face:
                        self.assertGreater(face["wainscot"], 0)
                        self.assertLess(face["wainscot"], plan_row["wall_top"])
                    self.assertRegex(face.get("inside_colour", "ffffff"), "^[0-9a-f]{6}$")
        self.assertEqual(exported, bree_crowns.LININGS)
        self.assertEqual(crowns["117705"]["finish"]["frame_colour"], "e8e4da")
        self.assertEqual(crowns["117691"]["finish"]["colour"], "2b2928")
        self.assertEqual(exported["117691"]["inside_colour"], "f2df9e")
        self.assertEqual(exported["117697"]["frame_colour"], "4c714e")
        self.assertEqual(exported["117699"]["lining"], "rubble")
        self.assertNotIn("117700", exported)
        self.assertEqual(exported["117079"]["lining"], "boards")
        self.assertEqual(exported["117682"]["faces"]["north"], {"lining": "stone"})

    def test_playable_ground_has_one_wall_and_door_owner(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        with open(os.path.join(ROOT, "data", "house_kit", "materials.json"), encoding="utf-8") as handle:
            materials = json.load(handle)["materials"]
        for crown in doc["crowns"].values():
            for rid in crown["rooms"]:
                self.assertNotIn(rid, doc.get("room_groups", {}))
                self.assertIn(crown["finish"]["material"], materials)
                self.assertIn(crown["finish"]["lining"], materials)
            framing = {p["part"] for p in crown["miniature_ground"]} & {"stud", "mid_rail", "brace"}
            self.assertEqual(crown["finish"]["framing"], sorted(framing))
            self.assertGreater(crown["wall_top"], 0)
            upper = [p for p in crown["placements"] if p["part"] in ("wall", "wall_half")]
            if upper:
                self.assertAlmostEqual(min(p["origin"][1] - p["size"][1] / 2 for p in upper),
                                       crown["wall_top"], places=4)
            for piece in crown["placements"]:
                self.assertFalse(piece.get("ground"), piece["key"])
                self.assertNotIn(piece["part"], ("door_leaf", "threshold", "plinth"))

    def test_crowns_file_has_prancing_pony_and_valid_pieces(self) -> None:
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(doc.get("schema"), "house-kit-crowns-1")
        self.assertEqual(doc.get("space"), bree_crowns.TOWN_FRAMES[0])
        crowns = doc.get("crowns") or {}
        self.assertGreaterEqual(len(crowns), 40)
        self.assertIn("117079", crowns)
        self.assertTrue(bree_crowns.HIGHBLUFF_UNDER_ROCK.isdisjoint(crowns))
        self.assertNotIn("wall_finishes", doc)
        self.assertTrue(bree_crowns.HIGHBLUFF_UNDER_ROCK.isdisjoint(r for c in crowns.values() for r in c["rooms"]))
        self.assertGreater(len(crowns["117079"]["placements"]), 100)
        for anchor, entry in crowns.items():
            self.assertTrue(entry["placements"], f"empty crown for {anchor}")
            for p in entry["placements"]:
                self.assertIn("origin", p)
                self.assertIn("size", p)
                self.assertIn("shape", p)
                if p["shape"] == "hull":
                    self.assertIn("points", p)
                    self.assertIn("faces", p)


def random_street(dice):
    wide, deep = (dice.choice((1.0, 1.25, 1.375, 1.5, 1.625)) for _ in "xz")
    rows = {"house": [0.0, 0.0, wide, deep, 0, 0.0, 1, "", "roofed", "INDOORS"]}
    for side in bree_crowns.SIDES:
        long = wide if side in ("north", "south") else deep
        kind = dice.choice(("lane", "lane", "house", "part", "land"))
        if kind == "land":
            continue
        broad = dice.choice((0.25, 0.5)) if kind == "part" else long
        start = dice.choice((0.0, long - broad))
        thick = 0.25 if kind == "lane" else 1.0
        x, y, w, h = {"north": (start, deep, broad, thick), "south": (start, -thick, broad, thick),
                      "east": (wide, start, thick, broad), "west": (-thick, start, thick, broad)}[side]
        rows[side] = [x, y, w, h, 0, 0.0, 1, "", "open" if kind == "lane" else "roofed", "CITY" if kind == "lane" else "INDOORS"]
    return rows


def random_ways(dice, rows):
    wide, deep = rows["house"][2:4]
    ways = {}
    for side, row in rows.items():
        if row[8] != "open" or dice.random() < 0.3:
            continue
        level = side in ("north", "south")
        long = wide if level else deep
        along = dice.choice((0.0, dice.uniform(4.5, 16 * long - 4.5) - 8 * long)) / long
        half = 8.0 if side in ("north", "east") else -8.0
        ways[side] = {"at": [along, half] if level else [half, along], "width": 2.4, "height": 3.0, "source": side}
    return {"house": ways}


class HousesOfAnySize(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        dice = random.Random(1490)
        cls.built = []
        for number in range(16):
            rows = random_street(dice)
            ways = random_ways(dice, rows)
            docs = []
            real = plan.build
            with mock.patch.object(bree_crowns.plan, "build", lambda *given, docs=docs, real=real: docs.append(real(*given)) or docs[-1]):
                crown = bree_crowns._extract_crown(bree_crowns._auto_single_fixture(str(117600 + number)), (8.0, 8.0), ["house"], [(0, 0)], ways, rows)
            pieces = {p["key"]: p for p in crown["placements"]}
            framed = {side: [pieces[key] for key in frame["rows"] if key in pieces] for side, frame in crown["frames"].get("house", {}).items()}
            cls.built.append((number, rows, ways["house"], docs[-1], crown, framed))

    def test_the_plan_keeps_every_rule_of_the_kit(self):
        for number, rows, _, doc, crown, _ in self.built:
            self.assertEqual(crown["size"], rows["house"][2:4], number)
            for rule in (checks.timber_faults, checks.solid_overlaps, checks.clear_faults, checks.joint_faults, checks.wall_faults,
                         checks.vertex_faults, checks.roof_cover_faults, checks.roof_form_faults, checks.roof_end_faults, checks.ridge_faults, checks.valley_faults):
                self.assertEqual(rule(doc), [], (number, rule.__name__, rows))

    def test_a_house_stays_out_of_its_neighbours(self):
        for number, rows, _, _, crown, _ in self.built:
            for (key, box), (side, row) in itertools.product(list(walls_of(crown, rows["house"])), rows.items()):
                if side != "house" and row[8] == "roofed":
                    self.assertLess(shared(box, plot_of(row)), 0.05, (number, key, side, rows))

    def test_the_door_stands_where_its_way_is(self):
        doors = 0
        for number, rows, ways, _, _, framed in self.built:
            for side, way in ways.items():
                axis = 0 if side in ("north", "south") else 1
                place = way["at"][axis] * rows["house"][2 + axis] * (1 if axis == 0 else -1)
                lintel = [p for p in framed[side] if p["part"] == "door" and p["key"].endswith("/lintel")]
                self.assertEqual(len(lintel), 1, (number, side))
                self.assertAlmostEqual(lintel[0]["origin"][2 * axis], place, delta=0.02, msg=f"{number} {side}")
                doors += 1
        self.assertGreater(doors, 10)

    def test_nothing_is_stretched(self):
        for number, _, _, doc, _, _ in self.built:
            for p in doc["placements"]:
                if p["part"] == "window" and p["key"].endswith("/lintel"):
                    self.assertLess(p["size"][0], 3.0, (number, p["key"]))

    def test_a_side_held_in_part_is_framed_only_where_it_is_free(self):
        parted = 0
        for number, rows, _, _, crown, framed in self.built:
            for side, pieces in framed.items():
                row = rows.get(side)
                if row is None or row[8] == "open":
                    continue
                low, high = plots_beside.held_by(rows["house"], row, side)
                if high - low > bree_crowns.side_length(crown["size"], side) - 0.01:
                    continue
                parted += 1
                self.assertAlmostEqual(crown["frames"]["house"][side]["out"], float(bree_crowns.WALL_FACE), places=2, msg=f"{number} {side}: the frame stands on the live wall")
                half = [16 * v / 2 for v in crown["size"]]
                axis = 0 if side in ("north", "south") else 2
                for p in pieces:
                    place = p["origin"][axis] + half[axis // 2]
                    self.assertFalse(low + 0.5 < place < high - 0.5, (number, side, p["key"], place, low, high))
        self.assertGreater(parted, 2)

    def test_a_longer_wall_takes_more_bays_and_never_wider_ones(self):
        q, dice = plan.P.q, random.Random(7)
        for _ in range(400):
            long = round(dice.uniform(12, 30), 2)
            doors = [q(round(dice.uniform(3.5, long - 3.5), 2))] if dice.random() < 0.6 else []
            axes = bree_crowns.bay_axes(q(0), q(long), doors)
            self.assertLessEqual(set(doors), set(axes))
            apart = [b - a for a, b in itertools.pairwise(axes)]
            self.assertTrue(all(bree_crowns.BESIDE_DOOR <= gap < 2 * bree_crowns.BESIDE_DOOR for gap in apart), (long, doors, axes))
            self.assertTrue(all(bree_crowns.CORNER_LEAST <= axis <= q(long) - bree_crowns.CORNER_LEAST for axis in axes), (long, doors, axes))
            for corner in (axes[0], q(long) - axes[-1]):
                self.assertLess(corner, bree_crowns.BESIDE_DOOR + bree_crowns.CORNER_LEAST, (long, doors, axes))


if __name__ == "__main__":
    unittest.main()
