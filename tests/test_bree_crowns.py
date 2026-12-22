from __future__ import annotations

import colorsys
import gzip
import itertools
import json
import math
import os
import unittest

from tools.house_lab import bree, bree_crowns, part_mesh, plan

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CROWNS_PATH = os.path.join(ROOT, "data", "house_kit", "bree_crowns.json")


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
            self.assertFalse(bree_crowns._met(*(bree_crowns._spread(rows, [room], room, found[room]) for room in "ab")))
            self.assertEqual([sum(side["out"] for side in found[room].values()) for room in ("a", "b", "far")], [3, 3, 4])
            alone = bree_crowns.standing(rows, [["a"]])["a"]
            self.assertFalse(bree_crowns._met(bree_crowns._spread(rows, ["a"], "a", alone), dict(zip(("west", "east", "south", "north"), (
                near[0] - 0.5, near[0] + 0.5, near[1] - 0.5, near[1] + 0.5), strict=False))))

    def test_no_wall_enters_another_houses_space(self):
        with open(CROWNS_PATH, encoding="utf-8") as handle:
            crowns = json.load(handle)["crowns"]
        with gzip.open(bree_crowns.EDGES_PATH, "rt", encoding="utf-8") as handle:
            rows = bree_crowns.plan_plots(json.load(handle)["frames"])
        size, relief = float(plan.P.CELL), 0.05

        def plot(room):
            x, y, wide, deep = rows[room][:4]
            return ((x - wide / 2) * size, (-y - deep / 2) * size, (x + wide / 2) * size, (-y + deep / 2) * size)

        def walls(anchor):
            for p in crowns[anchor]["placements"] + crowns[anchor]["miniature_ground"]:
                if p["part"] in ("wall", "wall_half", "plain_end", "backing", "joist_end") or p["part"].startswith("post_"):
                    turn = math.radians(p["yaw"])
                    along, across = abs(math.cos(turn)), abs(math.sin(turn))
                    half = [(along * p["size"][i] + across * p["size"][2 - i]) / 2 for i in (0, 2)]
                    x, z = (o + m * size for o, m in zip((p["origin"][0], p["origin"][2]), (rows[anchor][0], -rows[anchor][1]), strict=False))
                    yield p["key"], (x - half[0], z - half[1], x + half[0], z + half[1])

        def shared(a, b):
            return min(min(a[2], b[2]) - max(a[0], b[0]), min(a[3], b[3]) - max(a[1], b[1]))
        held = {room: anchor for anchor, crown in crowns.items() for room in crown["rooms"]}
        built = {anchor: list(walls(anchor)) for anchor in crowns}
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
        with gzip.open(os.path.join(ROOT, "data", "world", "rooms.json.gz"), "rt", encoding="utf-8") as handle:
            rooms = json.load(handle)["rooms"]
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


if __name__ == "__main__":
    unittest.main()
