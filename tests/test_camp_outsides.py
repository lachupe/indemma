from __future__ import annotations

import hashlib
import json
import math
import os
import struct
import sys
import unittest
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.layout_py import overlay_check, space_kind
from bake.props import contents
from bake.shared import mapxml
from tools.house_lab import outside_parts
from tools.house_lab.miniature_levels import piece_rows
from tools.house_lab.plain_houses import corners_of

PREFIX = "camp_"
EVIDENCE = "FEAT.883"
HALF_ROOM = 8.0
HALF_ARM = 1.5
WAYS_EAST_AND_WEST_ONLY = {"mume:9983410"}
MOST_TRIANGLES = 60_000
UNSEEN = 0.05
MOST_STRETCH = 1.35
CLOSE = 0.02


def read_json(*parts: str) -> dict:
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return json.load(handle)


def camp_rooms() -> dict[str, list[dict]]:
    rows = read_json("data", "overlays", "layout_hand.json")["rooms"]
    found = {key: [item for item in row.get("hand", []) if str(item.get("evidence", "")).startswith(EVIDENCE)]
             for key, row in rows.items()}
    return {key: items for key, items in found.items() if items}


def turned_box(x: float, y: float, width: float, depth: float, turn: float) -> tuple[float, float, float, float]:
    cos, sin = abs(math.cos(turn)), abs(math.sin(turn))
    half_x, half_y = (width * cos + depth * sin) / 2.0, (width * sin + depth * cos) / 2.0
    return x - half_x, y - half_y, x + half_x, y + half_y


def overlap(one: tuple[float, float, float, float], other: tuple[float, float, float, float]) -> bool:
    return min(one[2], other[2]) - max(one[0], other[0]) > CLOSE and min(one[3], other[3]) - max(one[1], other[1]) > CLOSE


def glb_triangles(data: bytes) -> int:
    size, = struct.unpack_from("<I", data, 12)
    doc = json.loads(data[20:20 + size])
    return sum(doc["accessors"][part["indices"]]["count"] for mesh in doc["meshes"] for part in mesh["primitives"]) // 3


class CampRoomTest(unittest.TestCase):
    def setUp(self) -> None:
        self.kinds = read_json("data", "props", "rules.json")["kinds"]
        self.sizes = piece_rows(Path(ROOT))
        self.rooms = camp_rooms()
        self.assertTrue(self.rooms)

    def boxes(self, item: dict) -> list[tuple[float, float, float, float]]:
        yaw = math.radians(180.0 - item["facing"])
        own = self.kinds[item["prop"]]["pieces"]
        grown = item["height"] / max(piece.get("dy", 0.0) + piece["height"] for piece in own)
        out = []
        for key, piece in zip(item["pieces"], own, strict=True):
            native = self.sizes[key]
            scale = piece["height"] * grown / native["height"]
            dx, dz = piece.get("dx", 0.0) * grown, piece.get("dz", 0.0) * grown
            east = item["at"][0] + dx * math.cos(yaw) + dz * math.sin(yaw)
            north = item["at"][1] + dx * math.sin(yaw) - dz * math.cos(yaw)
            out.append(turned_box(east, north, native["width"] * scale, native["depth"] * scale, yaw + piece.get("yaw", 0.0)))
        return out

    def test_every_hand_row_is_well_formed_and_names_a_declared_kind(self) -> None:
        declared = {name for section in read_json("data", "props", "registry.json").values()
                    if isinstance(section, dict) for name in section}
        rows = read_json("data", "overlays", "layout_hand.json")["rooms"]
        for key, items in self.rooms.items():
            with self.subTest(key):
                self.assertEqual(overlay_check.hand_error(rows[key]["hand"]), "")
                self.assertTrue(all(item.get("anchor") == "floor" for item in items), "a new hand line is exact (ADR 0210)")
                for item in items:
                    self.assertTrue(item["prop"].startswith(PREFIX))
                    self.assertIn(item["prop"], self.kinds)
                    self.assertIn(item["prop"], declared)

    def test_no_line_of_a_room_can_name_a_camp_kind(self) -> None:
        loaded = contents.load_contents()
        named = set(loaded["kinds"]) | set(loaded["kinds"].values())
        for _klass, noun, said in loaded["lines"].values():
            named |= {str(noun), str(noun).replace(" ", "_"), str(said)}
        self.assertFalse({name for name in named if str(name).startswith(PREFIX)})
        rows = {name: row for section in read_json("data", "props", "registry.json").values()
                if isinstance(section, dict) for name, row in section.items() if name.startswith(PREFIX)}
        for name, row in rows.items():
            with self.subTest(name):
                self.assertFalse(row["words_fill"])
                self.assertNotIn("words", self.kinds[name])

    def test_every_piece_stays_in_its_room_and_off_the_ways(self) -> None:
        for key, items in self.rooms.items():
            for item in items:
                for west, south, east, north in self.boxes(item):
                    with self.subTest(room=key, prop=item["prop"], at=item["at"]):
                        self.assertGreaterEqual(min(west, south), -HALF_ROOM)
                        self.assertLessEqual(max(east, north), HALF_ROOM)
                        self.assertTrue(south >= HALF_ARM or north <= -HALF_ARM, "across the way east or west")
                        if key not in WAYS_EAST_AND_WEST_ONLY:
                            self.assertTrue(west >= HALF_ARM or east <= -HALF_ARM, "across the way north or south")

    def test_no_two_camps_are_alike(self) -> None:
        sets = [tuple(sorted(item["prop"] for item in items)) for items in self.rooms.values()]
        self.assertEqual(len(set(sets)), len(sets))


class CampOutsideTest(unittest.TestCase):
    def setUp(self) -> None:
        self.rows = read_json("data", "render", "camp_outsides.json")
        self.sizes = piece_rows(Path(ROOT))
        self.hand = read_json("data", "overlays", "layout_hand.json")["spaces"]
        self.found = read_json("data", "overlays", "found.json")["spaces"]
        self.assertTrue(self.rows)

    def footprint(self, space: str) -> float:
        portals = self.hand.get(space, {}).get("portals", {})
        sizes = [max(portal["size"]) * HALF_ROOM for portal in portals.values() if "size" in portal]
        return min(max(sizes, default=HALF_ROOM), self.rows[space].get("half", HALF_ROOM))

    def test_a_row_answers_to_the_icon_its_space_has(self) -> None:
        for space, row in self.rows.items():
            with self.subTest(space):
                self.assertTrue(space in self.hand or space in self.found, "no such space")
                kind = space_kind.of(self.hand.get(space, {}), self.found.get(space, {}), "", "")
                self.assertNotEqual(kind["rung"], "rooms", "nothing names this space's icon")
                self.assertEqual(row["icon"], kind["icon"])

    def test_every_piece_exists_and_stays_in_the_footprint(self) -> None:
        for space, row in self.rows.items():
            half = self.footprint(space)
            for piece in row["pieces"]:
                with self.subTest(space=space, piece=piece):
                    self.assertIn(piece["piece"], self.sizes)
                    west, south, east, north = turned_box(*piece["at"], piece["size"][0], piece["size"][2],
                                                          math.radians(piece["turn"]))
                    self.assertGreaterEqual(min(west, south), -half - 0.01)
                    self.assertLessEqual(max(east, north), half + 0.01)

    def test_no_piece_is_pulled_out_of_shape(self) -> None:
        for space, row in self.rows.items():
            for piece in row["pieces"]:
                with self.subTest(space=space, piece=piece):
                    native = self.sizes[piece["piece"]]
                    grown = [size / native[axis] for size, axis in zip(piece["size"], ("width", "height", "depth"), strict=True)]
                    self.assertLessEqual(max(grown) / min(grown), MOST_STRETCH)

    def test_every_kit_house_exists_and_stays_in_the_footprint(self) -> None:
        for space, row in self.rows.items():
            half = self.footprint(space)
            for house in row.get("houses", []):
                with self.subTest(space=space, house=house):
                    plan = read_json("data", "house_kit", "plain", house["design"] + ".json")
                    turn, grown = math.radians(house["turn"]), house["scale"]
                    for part in plan["placements"]:
                        if part["shape"] == "anchor" or part["part"] == "plinth":
                            continue
                        for x, _y, z in corners_of(part):
                            east = house["at"][0] + grown * (x * math.cos(turn) + z * math.sin(turn))
                            south = house["at"][1] + grown * (z * math.cos(turn) - x * math.sin(turn))
                            self.assertLessEqual(max(abs(east), abs(south)), half + 0.01, part["part"])

    def boxes_of_houses(self, row: dict) -> list[tuple[tuple[float, float, float, float], tuple[float, float, float, float]]]:
        found = []
        for house in row.get("houses", []):
            plan = read_json("data", "house_kit", "plain", house["design"] + ".json")
            turn, grown = math.radians(house["turn"]), house["scale"]

            def spread(parts: list[dict], out: float = 0.0, house=house, turn=turn, grown=grown) -> tuple[float, float, float, float]:
                spots = [(x, z + step) for part in parts for x, _y, z in corners_of(part) for step in {0.0, out}]
                east = [house["at"][0] + grown * (x * math.cos(turn) + z * math.sin(turn)) for x, z in spots]
                south = [house["at"][1] + grown * (z * math.cos(turn) - x * math.sin(turn)) for x, z in spots]
                return min(east), min(south), max(east), max(south)

            solid = [part for part in plan["placements"] if part["shape"] != "anchor" and part["part"] != "plinth"]
            leaves = [part for part in solid if part["part"] == "door_leaf"]
            self.assertTrue(leaves, house["design"])
            found.append((spread(solid), spread(leaves, max(leaf["size"][1] for leaf in leaves))))
        return found

    def test_a_house_stands_clear_and_its_door_is_free(self) -> None:
        for space, row in self.rows.items():
            houses = self.boxes_of_houses(row)
            pieces = [turned_box(*piece["at"], piece["size"][0], piece["size"][2], math.radians(piece["turn"])) for piece in row["pieces"]]
            for at, (body, step_out) in enumerate(houses):
                others = pieces + [other for index, (other, _door) in enumerate(houses) if index != at]
                for other in others:
                    with self.subTest(space=space, house=row["houses"][at], other=other):
                        self.assertFalse(overlap(body, other), "two bodies in one spot")
                        self.assertFalse(overlap(step_out, other), "the door opens on a wall")

    def test_an_outside_draws_no_more_than_a_house_front_may(self) -> None:
        levels = read_json("data", "render", "miniature_levels.json")
        built = {name: glb_triangles(data) for name, data in outside_parts.built().items()}
        own = {key: built[name] for key, native in self.sizes.items()
               if (name := os.path.splitext(os.path.basename(native["path"]))[0]) in built}
        for space, row in self.rows.items():
            drawn = 0
            for piece in row["pieces"]:
                native = self.sizes[piece["piece"]]
                grown = max(size / native[axis] for size, axis in zip(piece["size"], ("width", "height", "depth"), strict=True))
                with self.subTest(space=space, piece=piece["piece"]):
                    self.assertTrue(piece["piece"] in levels or piece["piece"] in own, "run tools/house_lab/miniature_levels.py")
                for part in levels.get(piece["piece"], {"body": {str(own.get(piece["piece"], 0)): 0.0}}).values():
                    drawn += min(int(count) for count, apart in part.items() if apart * grown <= UNSEEN)
            with self.subTest(space=space):
                self.assertLessEqual(drawn, MOST_TRIANGLES)

    def test_the_parts_of_these_rows_are_the_ones_their_script_builds(self) -> None:
        stand_ins = read_json("data", "render", "model_stand_ins.json")["models"]
        for name, data in outside_parts.built().items():
            with self.subTest(name):
                with open(outside_parts.FOLDER / f"{name}.glb", "rb") as handle:
                    self.assertEqual(handle.read(), data)
                self.assertEqual(stand_ins[f"res://assets/house_parts/outsides/{name}.glb"][3], hashlib.sha256(data).hexdigest()[:16])

    def test_no_outpost_is_drawn_twice(self) -> None:
        gems = read_json("data", "overlays", "gems_hand.json")["gems"]
        fronted = {gem["space"] for gem in gems if gem.get("gem") == "instance_front"}
        self.assertFalse(fronted & set(self.rows))

    def test_no_two_outposts_are_alike(self) -> None:
        layouts = [json.dumps(row["pieces"]) for row in self.rows.values()]
        self.assertEqual(len(set(layouts)), len(layouts))


OPENING_HALF = 0.5
OPENING_DEEP = 1.0
STANDS = 0.3
WIDEST_GAP = 0.2
GRID = 0.05
OUTSIDE_ALL = 10.0
INWARD = 1.5
GATE_OVER_EDGE = 1.3
AT_THE_WAY = 0.3
FRAMES = ("opening_gate_frame", "orc_camp_gate_frame")
BARE_POSTS = "house_gate_post"
STEPS = {"north": (0, -1), "south": (0, 1), "east": (1, 0), "west": (-1, 0)}
MODEL_GATES = {"icons_trail_in_the_camp": ((0, 1),)}
PAVING = "bree_gate_apron"


def side_of(at: list[float]) -> tuple[int, int]:
    x, z = at
    return (round(math.copysign(1, x)), 0) if abs(x) > abs(z) else (0, round(math.copysign(1, z)))


def turned_side(side: tuple[float, float], turn: float) -> tuple[int, int]:
    cos, sin = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    return side_of([side[0] * cos + side[1] * sin, side[1] * cos - side[0] * sin])


class MapWays:
    def __init__(self) -> None:
        self.rooms = {str(room.id): room for room in mapxml.rooms_of(os.path.join(ROOT, "data", "map"))}
        self.spaces = read_json("data", "overlays", "found.json")["bake"]["spaces"]

    def shown_sides(self, space: str) -> set[tuple[int, int]]:
        inside = {str(room) for room in self.spaces[space]["rooms"]}
        front = STEPS[self.spaces[space]["front"].split()[1]]
        ahead = (-front[0], -front[1])
        found = set()
        for key, room in self.rooms.items():
            if key in inside:
                continue
            for way in room.exits:
                if way.dir not in STEPS or "HIDDEN" in way.flags or "HIDDEN" in way.doorflags:
                    continue
                if any(str(target) in inside for target in way.to):
                    east, south = -STEPS[way.dir][0], -STEPS[way.dir][1]
                    found.add((south * ahead[0] - east * ahead[1], -(east * ahead[0] + south * ahead[1])))
        return found


class OutsideEdgeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        ways = MapWays()
        cls.shown = {space: ways.shown_sides(space) for space in read_json("data", "render", "camp_outsides.json")}

    def setUp(self) -> None:
        self.rows = read_json("data", "render", "camp_outsides.json")

    def frames(self, row: dict) -> list[dict]:
        return [piece for piece in row["pieces"] if piece["piece"].startswith(FRAMES)]

    def openings(self, row: dict) -> list[list[float]]:
        return [frame["at"] for frame in self.frames(row)]

    def drawn_sides(self, row: dict) -> list[tuple[int, int]]:
        if row["sides"] != "model":
            return [side_of(at) for at in self.openings(row)]
        found = []
        for piece in row["pieces"]:
            gates = MODEL_GATES.get(piece["piece"], ())
            if piece["piece"] == "outside_hidden_village":
                gates = tuple((math.sin(gate), math.cos(gate)) for gate in outside_parts.GATES)
            found += [turned_side(gate, piece["turn"]) for gate in gates]
        return found

    def boxes(self, pieces: list[dict]) -> list[tuple[float, float, float, float]]:
        return [turned_box(*piece["at"], piece["size"][0], piece["size"][2], math.radians(piece["turn"])) for piece in pieces]

    def leaks(self, solid: list[tuple[float, float, float, float]], core: tuple[float, float, float, float]) -> list[tuple[float, float]]:
        cells = round(2 * OUTSIDE_ALL / GRID) + 1

        def index(value: float) -> int:
            return min(max(round((value + OUTSIDE_ALL) / GRID), 0), cells - 1)

        seen = bytearray(cells * cells)
        for west, south, east, north in solid:
            left, right = index(west - WIDEST_GAP / 2), index(east + WIDEST_GAP / 2)
            for row in range(index(south - WIDEST_GAP / 2), index(north + WIDEST_GAP / 2) + 1):
                seen[row * cells + left:row * cells + right + 1] = b"\1" * (right - left + 1)
        open_cells, inside = [0], []
        seen[0] = 1
        while open_cells:
            row, column = divmod(open_cells.pop(), cells)
            x, z = column * GRID - OUTSIDE_ALL, row * GRID - OUTSIDE_ALL
            if core[0] < x < core[2] and core[1] < z < core[3]:
                inside.append((round(x, 2), round(z, 2)))
                break
            for next_row, next_column in ((row - 1, column), (row + 1, column), (row, column - 1), (row, column + 1)):
                if 0 <= next_row < cells and 0 <= next_column < cells and not seen[next_row * cells + next_column]:
                    seen[next_row * cells + next_column] = 1
                    open_cells.append(next_row * cells + next_column)
        return inside

    def test_every_outside_says_who_draws_its_sides(self) -> None:
        for space, row in self.rows.items():
            with self.subTest(space):
                self.assertIn(row.get("sides"), ("pieces", "model", "none"))
                self.assertEqual(row["sides"] == "pieces", any(piece.get("edge") for piece in row["pieces"]))

    def test_an_edge_goes_all_round_and_opens_only_at_a_gate(self) -> None:
        for space, row in self.rows.items():
            if row["sides"] != "pieces":
                continue
            edge = self.boxes([piece for piece in row["pieces"] if piece.get("edge")])
            gates = self.boxes([piece for piece in row["pieces"] if piece["piece"].startswith(FRAMES)])
            core = (min(box[0] for box in edge) + INWARD, min(box[1] for box in edge) + INWARD,
                    max(box[2] for box in edge) - INWARD, max(box[3] for box in edge) - INWARD)
            with self.subTest(space):
                self.assertEqual(self.leaks(edge + gates, core), [], "walking round the edge finds an opening")
            for x, z in self.openings(row):
                with self.subTest(space=space, way=(x, z)):
                    self.assertFalse(any(box[0] < x < box[2] and box[1] < z < box[3] for box in edge), "the edge closes a way")

    def test_every_outside_draws_a_way_in_on_each_side_the_map_shows_one_and_on_no_other(self) -> None:
        for space, row in self.rows.items():
            with self.subTest(space):
                drawn = self.drawn_sides(row)
                self.assertEqual(sorted(drawn), sorted(self.shown[space]))

    def test_every_way_has_a_gate_taller_than_the_edge_and_joined_to_it_on_both_sides(self) -> None:
        for space, row in self.rows.items():
            if row["sides"] == "model":
                continue
            edge = [piece for piece in row["pieces"] if piece.get("edge")]
            frames = self.frames(row)
            for way in self.openings(row):
                with self.subTest(space=space, way=way):
                    here = [frame for frame in frames if math.dist(frame["at"], way) <= AT_THE_WAY]
                    self.assertEqual(len(here), 1, "one gate at each way")
                    along = 0 if abs(way[1]) >= abs(way[0]) else 1
                    west, south, east, north = self.boxes(here)[0]
                    joined = [piece for piece, box in zip(edge, self.boxes(edge), strict=True)
                              if box[0] <= east + CLOSE and box[2] >= west - CLOSE and box[1] <= north + CLOSE and box[3] >= south - CLOSE]
                    self.assertTrue(any(piece["at"][along] < way[along] for piece in joined), "a gap before the gate")
                    self.assertTrue(any(piece["at"][along] > way[along] for piece in joined), "a gap after the gate")
                    self.assertGreaterEqual(here[0]["size"][1], GATE_OVER_EDGE * max(piece["size"][1] for piece in joined))

    def test_no_gate_stands_where_no_way_is(self) -> None:
        for space, row in self.rows.items():
            for piece in row["pieces"]:
                if "gate" not in piece["piece"] or piece["piece"] == PAVING:
                    continue
                with self.subTest(space=space, piece=piece):
                    self.assertTrue(any(math.dist(piece["at"], way) <= piece["size"][0] + OPENING_DEEP for way in self.openings(row)))

    def test_no_way_is_marked_by_bare_posts(self) -> None:
        for space, row in self.rows.items():
            with self.subTest(space):
                self.assertNotIn(BARE_POSTS, [piece["piece"] for piece in row["pieces"]])

    def test_nothing_stands_in_an_opening(self) -> None:
        for space, row in self.rows.items():
            if row["sides"] == "model":
                continue
            standing = [piece for piece in row["pieces"] if piece["size"][1] > STANDS and not piece["piece"].startswith(FRAMES)]
            for x, z in self.openings(row):
                deep_x = abs(x) > abs(z)
                half_x, half_z = (OPENING_DEEP, OPENING_HALF) if deep_x else (OPENING_HALF, OPENING_DEEP)
                opening = (x - half_x, z - half_z, x + half_x, z + half_z)
                for piece, box in zip(standing, self.boxes(standing), strict=True):
                    with self.subTest(space=space, way=(x, z), piece=piece):
                        self.assertFalse(overlap(opening, box))


if __name__ == "__main__":
    unittest.main()
