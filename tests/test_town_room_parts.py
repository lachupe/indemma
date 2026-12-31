from __future__ import annotations

import json
import math
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from bake.layout_py.overlay_check import patch_error
from bake.shared.grid import CELL_UNITS, RING_OUT
from bake.side_pieces.city_ring import MODULE, STONE
from bake.side_pieces.side_kits import FACE_DEPTH, LINING_DEPTH
from tools.house_lab import bree_stone_parts as bree
from tools.house_lab import town_room_parts as parts
from tools.plant_levels import Model

ROOT = Path(__file__).resolve().parents[1]
MEMOIR, MARQUEE, MAYOR = "mume:13708690", "mume:8414000", "mume:2290925"
SHED, POST, RUBBISH = "mume:12865757", "mume:9405587", "mume:11424899"
LANE, SMUGGLERS, YARD = "mume:7308041", "mume:8085904", "mume:16383457"
OFFICE, WORKSHOP, CHANNEL = "mume:7515738", "mume:12282911", "mume:12054246"
PIT, CORRIDOR, RECEPTION, LANDING = "mume:10680866", "mume:7291808", "mume:16134547", "mume:1391659"
WAITING, ALLEY, BEND, CHAPMAN, HEAP, ARMOURY = "mume:1535923", "mume:16542074", "mume:12634163", "mume:9636846", "mume:13191146", "mume:2476211"
CELLAR, LABORATORY, HALL = "mume:14306091", "mume:10301048", "mume:13025322"
SIDES = ("north", "south", "east", "west")
WALLS = {MEMOIR: ("finish_silver_stone", ("north", "south", "east")), MARQUEE: ("finish_wool", SIDES), MAYOR: ("finish_ochre_board", ("south", "east", "west")),
         RECEPTION: ("tharbad_town", ("south",)), CORRIDOR: ("tharbad_town", ("west",)), WORKSHOP: ("tharbad_town", ()), LANE: ("tharbad_town", ("north", "east", "west")),
         OFFICE: ("tharbad_house", ("east", "west")), CHANNEL: ("fornost_blind", ("north",)), PIT: ("fornost_blind", ()), LANDING: ("fornost_blind", ()),
         WAITING: ("finish_oak_panel", ("west",)), ALLEY: ("tharbad_town", ()), BEND: ("tharbad_town", ()), ARMOURY: ("tharbad_house", ()),
         CELLAR: ("old_stone_blind", ()), LABORATORY: ("fornost_blind", ("north",)), HALL: ("fornost_blind", ())}
WINDOWED = {(OFFICE, "north")}
LEAVES = {name for name in parts.PARTS if name.startswith("tharbad-leaf-")}
DOORS = {MEMOIR: ("south",), MARQUEE: ("north",), MAYOR: ("south",), SHED: ("north", "south", "east"), POST: ("north", "west"), RUBBISH: ("east", "west"),
         LANE: ("north", "south", "east"), SMUGGLERS: ("west",), YARD: ("south", "east"),
         OFFICE: ("west",), WORKSHOP: ("east",), CHANNEL: ("east", "west"),
         PIT: ("east", "south"), CORRIDOR: ("west",), RECEPTION: ("south",), LANDING: ("north", "south"),
         WAITING: ("north", "south", "west"), ALLEY: ("east", "west"), BEND: SIDES, CHAPMAN: ("north", "east"), HEAP: ("south", "east", "west"), ARMOURY: ("west",),
         CELLAR: (), LABORATORY: (), HALL: ("north", "south", "west")}
SEWERS = {"mume:16372448": (-1, 0), "mume:13081657": (0, -1), "mume:16528630": (0, 1),
          "mume:7921682": (0, 1), "mume:5132041": (0, 0), "mume:8732902": (0, 0),
          "mume:9322897": (0, 0), "mume:895637": (1, 0), "mume:9380602": (0, 0), "mume:1198024": (-1, 0)}
SEWER_LANDING, SLOPING = "mume:13081657", "mume:9322897"
LEAST_IN_THE_WAY, PUDDLE_TOP = 0.25, 0.056
BANKED, PASSAGE = "mume:8541907", (-5.93, -3.33, -3.93, -1.33)
CITY_WALL = CELL_UNITS / 2 + RING_OUT - MODULE[STONE][3] / 2


def read(path: str) -> dict:
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def vertices(path: Path) -> np.ndarray:
    model = Model(path.read_bytes())
    return np.concatenate([model.read(each["attributes"]["POSITION"]) for each in model.primitives()])


def cross(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


class TownRoomParts(unittest.TestCase):
    def setUp(self) -> None:
        self.pieces = read("data/props/imported_pieces.json")["pieces"]
        self.rooms = read("data/overlays/readings.json")["rooms"]
        self.kinds = read("data/props/rules.json")["kinds"]
        sizes = read("data/overlays/layout_hand.json")["rooms"]
        self.cells = {room: sizes.get(room, {}).get("size", {}).get("cells", [1.0, 1.0]) for room in (*DOORS, *self.sewers())}

    def sewers(self) -> dict[str, dict]:
        return {room: line for room, entry in self.rooms.items() for line in entry.get("hand", []) if line.get("prop") == "pool" and line.get("pieces", [""])[0].startswith("town_sewage")}

    def inside(self, room: str) -> np.ndarray:
        return np.array(self.cells[room]) * CELL_UNITS / 2 - bree.CORE

    def face(self, room: str, side: str) -> float:
        kit, second = WALLS[room]
        if side in second:
            return LINING_DEPTH
        files = read("data/props/wall_kits.json")["kits"][kit]["files"]
        path = (ROOT / "assets" / "wallkits" / f"{files['wall_detail' if (room, side) in WINDOWED else 'wall']}.glb").resolve()
        return -float(vertices(path)[:, 2].min()) * FACE_DEPTH

    def gap(self, room: str, side: str, spots: np.ndarray) -> float:
        axis, way = {"north": (1, 1), "south": (1, -1), "east": (0, 1), "west": (0, -1)}[side]
        return self.cells[room][axis] * CELL_UNITS / 2 - self.face(room, side) - (spots[:, axis] * way).max()

    def placed(self, room: str, line: dict) -> np.ndarray:
        spots = vertices(ROOT / self.pieces[line["pieces"][0]]["path"].removeprefix("res://")).astype(float)
        spots *= line["height"] / np.ptp(spots[:, 1])
        spots[:, 1] -= spots[:, 1].min()
        own = (self.kinds[line["prop"].split(":")[0]].get("pieces") or [{}])[0]
        lean, x, z = own.get("yaw", 0.0), spots[:, 0].copy(), spots[:, 2].copy()
        spots[:, 0] = x * math.cos(lean) + z * math.sin(lean) + own.get("dx", 0.0)
        spots[:, 2] = z * math.cos(lean) - x * math.sin(lean) + own.get("dz", 0.0)
        if line["anchor"] == "wall":
            run, out = (line["along"] - 0.5) * CELL_UNITS, CELL_UNITS / 2 - line["off"]
            east, north, facing = {"north": (run, out, 180.0), "south": (run, -out, 0.0), "east": (out, -run, 270.0), "west": (-out, -run, 90.0)}[line["side"]]
        else:
            east, north = line["at"]
            facing = line["facing"]
        # PropPlan places the anchor in a 16 m cell; the room then scales the position, not the model.
        east, north = np.array([east, north]) * self.cells[room]
        turn = math.radians(180.0 - facing)
        x, z = spots[:, 0], spots[:, 2]
        return np.column_stack((east + x * math.cos(turn) + z * math.sin(turn), north + x * math.sin(turn) - z * math.cos(turn), spots[:, 1] + line.get("up", 0.0)))

    def pinned(self, room: str) -> list[dict]:
        return [line for line in self.rooms[room]["hand"] if "anchor" in line]

    def lines(self, room: str, piece: str) -> list[np.ndarray]:
        found = [self.placed(room, line) for line in self.pinned(room) if line["pieces"] == [piece]]
        self.assertTrue(found, piece)
        return found

    def test_the_files_are_what_the_script_models(self):
        with tempfile.TemporaryDirectory() as folder, mock.patch("sys.argv", ["town_room_parts", "--out", folder]), mock.patch("builtins.print"):
            parts.main()
            for name in parts.PARTS:
                self.assertEqual((Path(folder) / f"{name}.glb").read_bytes(), (parts.FOLDER / f"{name}.glb").read_bytes(), name)

    def test_rows_hold_the_measures_and_lines_are_ones_the_game_reads(self):
        own = {key: row for key, row in self.pieces.items() if row.get("kit") == "town-rooms-1226"}
        self.assertEqual({Path(row["path"]).stem for row in own.values()}, set(parts.PARTS) - LEAVES)
        for key, row in own.items():
            spots = vertices(ROOT / row["path"].removeprefix("res://"))
            np.testing.assert_allclose(np.ptp(spots, axis=0), [row["width"], row["height"], row["depth"]], atol=0.001, err_msg=key)
        for room in (*DOORS, *self.sewers()):
            self.assertEqual(patch_error(self.rooms[room]), "")

    def test_everything_stands_in_the_room_and_off_the_way_in(self):
        for room, doors in DOORS.items():
            half = self.inside(room)
            for line in self.pinned(room):
                spots = self.placed(room, line)
                if room in WALLS:
                    self.assertGreater(min(self.gap(room, side, spots) for side in SIDES), -0.1, (room, line["pieces"]))
                else:
                    west = CITY_WALL + 0.1 if room == SHED else half[0] + 0.05
                    north = CITY_WALL + 0.1 if room == RUBBISH else half[1] + 0.05
                    self.assertTrue(np.all((spots[:, 0] >= -west) & (spots[:, 0] <= half[0] + 0.05) & (spots[:, 1] >= -half[1] - 0.05) & (spots[:, 1] <= north)), line["pieces"])
                low, high = spots[:, :2].min(axis=0), spots[:, :2].max(axis=0)
                self.assertTrue(np.any(low > 0.6) or np.any(high < -0.6), (line["pieces"], "the player's spot"))
                for door in doors:
                    across, out = {"north": (0, 1), "south": (0, -1), "east": (1, 1), "west": (1, -1)}[door]
                    lane = (np.abs(spots[:, across]) < 1.5) & (spots[:, 1 - across] * out > 1.0)
                    self.assertFalse(lane.any(), (line["pieces"], door))

    def test_curve_and_canvas_run_from_wall_to_wall(self):
        for room, piece, reach in ((MEMOIR, "town_marble_curve", parts.CURVE), (MARQUEE, "town_canvas_corner", parts.CUT)):
            for spots in self.lines(room, piece):
                near = [min((self.gap(room, side, spots), side) for side in pair) for pair in (SIDES[:2], SIDES[2:])]
                for (gap, side), long in zip(near, np.ptp(spots[:, :2], axis=0)[::-1], strict=True):
                    self.assertTrue(-0.1 < gap < 0.01, (piece, side, gap))
                    self.assertAlmostEqual(long + gap, reach, delta=0.06, msg=piece)

    def test_the_curve_leaves_the_murals_whole(self):
        layout = read("data/props/mural_layout.json")["numbers"]
        panels = read("data/render/model_stand_ins.json")
        panels = panels.get("models", panels)
        pictures = [each["picture"] for each in read("data/props/murals.json")["walls"][MEMOIR]["pieces"] if each["cover"] == "large"]
        self.assertTrue(pictures)
        for picture in pictures:
            wide, high = panels[f"res://assets/murals/{picture}.tscn"][2][:2]
            for spots in self.lines(MEMOIR, "town_marble_curve"):
                tall = np.ptp(spots[:, 2]) * (layout["centre_head_share"] - layout["foot_share"])
                self.assertGreater(spots[:, 1].min(), tall * wide / high / 2, picture)

    def test_pigeon_holes_line_all_four_walls_and_nothing_overlaps(self):
        half = self.inside(OFFICE)
        lined, spans = {"north": 0.0, "east": 0.0, "south": 0.0, "west": 0.0}, []
        for line in self.pinned(OFFICE):
            spots = self.placed(OFFICE, line)
            low, high = spots[:, :2].min(axis=0), spots[:, :2].max(axis=0)
            for other_low, other_high in spans:
                self.assertTrue(np.any(low > other_high - 0.03) or np.any(high < other_low + 0.03), line["at"])
            spans.append((low, high))
            if line["pieces"] != ["town_pigeon_holes"]:
                continue
            side, run = {180.0: ("north", 0), 0.0: ("south", 0), 270.0: ("east", 1), 90.0: ("west", 1)}[line["facing"]]
            self.assertLess(abs(self.gap(OFFICE, side, spots)), 0.01, line["at"])
            self.assertGreater(spots[:, 2].max(), 3.8)
            lined[side] += high[run] - low[run]
        for side, run in (("north", 0), ("south", 0), ("east", 1)):
            self.assertGreater(lined[side], 2 * half[run] - 1.0, side)
        self.assertGreater(lined["west"], 2 * half[1] - 7.0)

    def test_the_pipe_ends_on_the_floor(self):
        pipe, = self.lines(CHANNEL, "town_drain_pipe")
        self.assertAlmostEqual(pipe[:, 2].min(), 0.0, places=3)

    def test_wall_anchor_follows_room_dimensions_without_stretching_the_piece(self):
        line = {"anchor": "wall", "side": "north", "along": 0.25, "off": 0.5, "up": 1.0, "prop": "wall_relief",
                "pieces": ["town_window"], "height": 1.5}
        self.cells["square"] = [1.0, 1.0]
        self.cells["wide"] = [2.0, 0.5]
        for side, shift in (("north", [-4.0, -3.75, 0.0]), ("east", [7.5, -2.0, 0.0])):
            with self.subTest(side=side):
                line["side"] = side
                square = self.placed("square", line)
                np.testing.assert_allclose(self.placed("wide", line), square + shift)

    def test_what_hangs_on_a_wall_touches_the_face_that_is_drawn_and_keeps_clear_of_its_neighbours(self):
        for room in WALLS:
            spans = []
            for line in self.pinned(room):
                if line["anchor"] != "wall" or not line["pieces"][0].startswith("town_"):
                    continue
                spots = self.placed(room, line)
                low, high = spots.min(axis=0), spots.max(axis=0)
                self.assertFalse(any(np.all(low < b - 0.01) and np.all(high > a + 0.01) for a, b in spans), (room, line))
                spans.append((low, high))
                self.assertLess(abs(self.gap(room, line["side"], spots)), 0.02, (room, line))
                self.assertLess(high[2], 4.15)

    def test_the_back_doors_stand_on_the_ground_and_none_beside_a_way(self):
        for spots in self.lines(LANE, "town_back_door"):
            self.assertAlmostEqual(spots[:, 2].min(), 0.0, places=3)
            self.assertGreater(np.abs(spots[:, 1]).min(), 1.5)

    def test_the_dock_stands_at_the_wall_and_the_canoes_before_it(self):
        dock, = self.lines(LANDING, "town_dock")
        self.assertLess(abs(self.gap(LANDING, "south", dock)), 0.1)
        for boat in self.lines(LANDING, "town_canoe"):
            self.assertGreater(boat[:, 1].min(), dock[:, 1].max())
            self.assertAlmostEqual(boat[:, 2].min(), 0.0, places=3)

    def test_a_painted_leaf_is_as_large_as_its_kit_says_and_its_phrase_is_a_rooms_own(self):
        kits = read("data/props/wall_kits.json")["kits"]
        rooms = read("data/overlays/layout_hand.json")["rooms"]
        said = {phrase for room in rooms.values() for phrase in room.get("door_leaves", {}).values()}
        named = kits["numenorean"]["named_leaves"]
        rows = [*named, kits["finish_red_plaster"]["own_leaf"], kits["finish_old_brick"]["own_leaf"]]
        self.assertEqual({Path(row["file"]).name for row in rows}, LEAVES)
        for row in rows:
            np.testing.assert_allclose(np.ptp(vertices(parts.FOLDER / f"{Path(row['file']).name}.glb"), axis=0), row["size"], atol=0.001)
        for row in named:
            self.assertEqual(len(row["has"]), 1)
            self.assertIn(row["has"][0], said)

    def test_a_painted_leaf_hangs_alone_in_its_kits_doorway(self):
        openings = read("data/doorway_openings.json")["openings"]
        for name, kit in read("data/props/wall_kits.json")["kits"].items():
            for leaf in kit.get("named_leaves", []):
                if leaf.get("pair", True) or not name.startswith("finish_"):
                    continue
                gate = openings[kit["files"]["gate"].removeprefix("../")]
                wider = (gate["width"] / leaf["size"][0]) / (gate["height"] / leaf["size"][1])
                self.assertLess(wider, 2 ** 0.5, (name, leaf["has"]))

    def test_a_curved_walls_ends_face_outwards(self):
        for finish in ("rust-tube", "mould"):
            for part, half in (("wall", 2.0), ("wall-half", 1.0)):
                model = Model((parts.FOLDER / f"{finish}-{part}.glb").read_bytes())
                spots = np.concatenate([model.read(each["attributes"]["POSITION"])[model.read(each["indices"]).reshape(-1)] for each in model.primitives()]).reshape(-1, 3, 3)
                turned = np.cross(spots[:, 1] - spots[:, 0], spots[:, 2] - spots[:, 0])
                for way in (-1, 1):
                    end = np.all(np.abs(spots[:, :, 0] - way * half) < 1e-3, axis=1)
                    self.assertGreater(end.sum(), 20)
                    self.assertTrue(np.all(turned[end, 0] * way > 0), (finish, part, way))

    def test_sewage_lies_in_the_rooms_middle_too_low_to_stand_in_the_way_and_over_the_puddles(self):
        for room, line in self.sewers().items():
            spots = self.placed(room, line)
            self.assertEqual(line["at"], [0.0, 0.0], room)
            self.assertLess(spots[:, 2].max(), LEAST_IN_THE_WAY, room)
            self.assertGreater(spots[:, 2].max(), PUDDLE_TOP, room)
            self.assertLess(np.abs(spots[:, :2]).max(), CELL_UNITS / 2 + 0.001, room)

    def test_a_dry_shore_lies_on_the_side_the_room_names_and_the_rest_is_covered(self):
        sewers = self.sewers()
        for room, dry in SEWERS.items():
            spots = self.placed(room, sewers[room])
            for out in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                ahead = spots[:, :2] @ np.array(out)
                beside = np.abs(spots[:, :2] @ np.array(out[::-1])) < 3.0
                reach = ahead[beside].max()
                self.assertTrue(reach < CELL_UNITS / 2 - 0.8 if out == dry else reach > CELL_UNITS / 2 - 0.001, (room, out, reach))

    def test_no_sheet_of_sewage_lies_over_the_passage_in_the_floor(self):
        west, south, east, north = PASSAGE
        line = self.sewers()[BANKED]
        spots = self.placed(BANKED, line)[:, :2]
        model = Model((parts.FOLDER / "tharbad-sewage-bank.glb").read_bytes())
        corners = np.concatenate([spots[np.asarray(model.read(each["indices"])).reshape(-1, 3)] for each in model.primitives()])
        for x in np.linspace(west - 0.2, east + 0.2, 9):
            for y in np.linspace(south - 0.2, north + 0.2, 9):
                turns = [cross(corners[:, (k + 1) % 3] - corners[:, k], np.array((x, y)) - corners[:, k]) for k in range(3)]
                over = np.all(np.array(turns) >= 0, axis=0) | np.all(np.array(turns) <= 0, axis=0)
                area = np.abs(cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]))
                self.assertFalse((over & (area > 1e-6)).any(), (x, y))

    def test_the_landing_rises_out_of_the_pool_and_reaches_the_dry_floor(self):
        plank, = self.lines(SEWER_LANDING, "town_sewer_landing")
        water = self.placed(SEWER_LANDING, self.sewers()[SEWER_LANDING])
        self.assertGreater(plank[:, 2].max(), water[:, 2].max())
        shore = water[np.abs(water[:, 0]) < parts.LANDING_WIDE / 2][:, 1].min()
        self.assertLess(plank[:, 1].min(), shore + 0.3)
        self.assertLess(plank[:, 2].max(), LEAST_IN_THE_WAY)

    def test_the_water_of_the_sloping_tunnel_is_higher_in_the_west(self):
        spots = self.placed(SLOPING, self.sewers()[SLOPING])
        west, east = (spots[np.abs(spots[:, 0] - x) < 0.1][:, 2].max() for x in (-8.0, 8.0))
        self.assertGreater(west, east)

    def test_furniture_stands_before_the_canvas_and_apart(self):
        half = self.inside(MARQUEE)
        spans = []
        for line in self.rooms[MARQUEE]["hand"]:
            if line["pieces"] == ["town_canvas_corner"]:
                continue
            spots = self.placed(MARQUEE, line)
            self.assertLess(np.abs(spots[:, :2]).sum(axis=1).max(), half.sum() - parts.CUT - 0.3, line["pieces"])
            low, high = spots[:, :2].min(axis=0), spots[:, :2].max(axis=0)
            for other_low, other_high in spans:
                self.assertTrue(np.any(low > other_high) or np.any(high < other_low), line["pieces"])
            spans.append((low, high))

    def test_the_bed_has_its_head_to_the_wall_and_the_pattern_lies_on_the_boards(self):
        line, = (row for row in self.rooms[MARQUEE]["hand"] if row["pieces"] == ["made_bed_box"])
        spots = self.placed(MARQUEE, line)
        self.assertLess(spots[spots[:, 2].argmax(), 1], spots[:, 1].mean())
        self.assertTrue(0.0 <= self.gap(MARQUEE, "south", spots) <= 0.05)
        pattern, = self.lines(MAYOR, "town_red_pattern")
        wall = vertices(parts.FOLDER / "ochre-board-wall.glb")
        foot, head = pattern[:, 2].min(), pattern[:, 2].max()
        faces = {round(float(z), 4) for z in wall[(wall[:, 1] < foot), 2]} & {round(float(z), 4) for z in wall[(wall[:, 1] > head), 2]}
        boards = CELL_UNITS / 2 + min(faces) * FACE_DEPTH
        self.assertTrue(np.all((pattern[:, 1] < boards) & (pattern[:, 1] > boards - 0.02)))
        self.assertLess(pattern[:, 2].max(), bree.HEAD)

    def test_the_shed_stands_at_the_wall_and_the_post_is_visible_across_the_parapet(self):
        for room in (SHED, POST):
            line, = self.rooms[room]["hand"]
            spots = self.placed(room, line)
            if room == SHED:
                self.assertTrue(0.0 <= -spots[:, 0].min() - CITY_WALL <= 0.1, room)
            else:
                self.assertGreater(spots[:, 0].min(), 1.5)
                self.assertGreater(spots[:, 1].min(), 1.5)
                self.assertTrue(np.all(spots[:, :2].max(axis=0) < self.inside(room)))
                self.assertEqual(self.rooms[room]["side_kinds"]["east"]["height"], "low")
                self.assertEqual(self.rooms["mume:12427992"]["side_kinds"]["west"]["height"], "low")
            self.assertAlmostEqual(line["height"], self.pieces[line["pieces"][0]]["height"], places=3)
        self.assertEqual(self.rooms[SHED]["hand"][0]["facing"], 90.0)
        self.assertEqual(self.rooms[POST]["hand"][0]["facing"], 180.0)

    def test_the_rubbish_lies_against_the_city_wall(self):
        lines = self.rooms[RUBBISH]["hand"]
        self.assertGreater(len(lines), 1)
        for line in lines:
            back = self.placed(RUBBISH, line)[:, 1].max() - CITY_WALL
            self.assertTrue(-0.12 <= back <= 0.1, back)


if __name__ == "__main__":
    unittest.main()
