import itertools
import json
import re
import tempfile
import unittest
from pathlib import Path

import numpy as np

from bake.edges import plots
from tools.house_lab import log_houses, log_parts, part_mesh, plot_houses

DESIGNS = list(log_houses.table()["houses"])


def covered(corners, x, z):
    """Whether one of the triangles `corners` lies over the spot (x, z) of the plan."""
    a, b, c = (corners[:, i, ::2] - (x, z) for i in range(3))
    turns = [p[:, 0] * q[:, 1] - p[:, 1] * q[:, 0] for p, q in ((a, b), (b, c), (c, a))]
    return bool((np.all([t >= -1e-9 for t in turns], axis=0) | np.all([t <= 1e-9 for t in turns], axis=0)).any())


def made(design):
    return json.loads((plot_houses.OUT / f"{design}.json").read_text(encoding="utf-8"))


def shipped_log_designs():
    return sorted(p.stem for p in plot_houses.OUT.glob("*.json") if log_houses.house_of(plots.Plot.read(p.stem)) in log_houses.houses())


def along_wall(row, side):
    middle = row["origin"][2 - log_houses.SIDES[side][0]]
    return middle - row["size"][0] / 2, middle, middle + row["size"][0] / 2


def covers(row: dict, axis: int, along: float, up: float) -> bool:
    return abs(row["origin"][axis] - along) <= row["size"][0] / 2 and abs(row["origin"][1] - up) <= row["size"][1] / 2


class LogCourses(unittest.TestCase):
    def test_every_detail_level_of_a_log_fills_its_course(self):
        rule = log_houses.table()["log"]
        needed = (rule["step"] + 2 * log_houses.COURSE_JITTER) / (2 * rule["radius"] * log_houses.THINNEST) * log_parts.LOG_WIDE
        for word in "abc":
            rows = np.array(log_parts.log(f"log-{word}").rows)
            for level in (log_parts.FINE, log_parts.MIDDLE, log_parts.CORE):
                ring = rows[np.isclose(rows[:, 9], level) & (np.abs(rows[:, 3]) < 0.5)]
                for x in np.unique(ring[:, 0]):
                    heights = ring[ring[:, 0] == x][:, 1]
                    self.assertGreaterEqual(heights.max() - heights.min(), needed, (word, level, x))

    def test_the_committed_logs_are_the_ones_the_generator_makes(self):
        for word in "abc":
            self.assertEqual((log_parts.FOLDER / f"log-{word}.glb").read_bytes(), log_parts.log(f"log-{word}").glb(), word)


class LogHouses(unittest.TestCase):
    def test_every_house_of_the_table_stands_as_its_file_says(self):
        for design in DESIGNS:
            self.assertEqual(json.loads(json.dumps(plot_houses.built(design))), made(design), design)

    def test_every_shipped_design_of_a_log_house_is_what_its_name_builds(self):
        shipped = shipped_log_designs()
        self.assertTrue(set(DESIGNS) <= set(shipped))
        stale = [name for name in shipped if json.loads(json.dumps(plot_houses.built(name))) != made(name)]
        self.assertEqual(stale, [])

    def test_a_house_that_is_not_in_the_table_is_refused_by_its_name(self):
        other = re.sub(r"beorning-[\d.]+", "beorning-0.0.0.0.0", DESIGNS[0])
        self.assertNotIn(other, DESIGNS)
        with self.assertRaisesRegex(ValueError, "beorning-0.0.0.0.0"):
            plot_houses.built(other)

    def test_no_house_shows_a_window_to_a_neighbour_that_holds_its_wall_or_to_a_side_the_table_calls_blind(self):
        for design in DESIGNS:
            plot = plots.Plot.read(design)
            blind = log_houses.look_of(log_houses.house_of(plot))["blind"]
            low = {side: log_houses.Build(plot_houses.framed_crown(plot), log_houses.house_of(plot), plot.around).spread(side)[0] for side in log_houses.SIDES}
            for row in made(design)["miniature_ground"]:
                side = log_houses.side_of(row)
                if row["part"] != "window" or not row["key"].endswith("/lintel"):
                    continue
                self.assertNotIn(side, blind, (design, row["key"]))
                at = row["origin"][2 - log_houses.SIDES[side][0]] - low[side]
                self.assertFalse(any(a - 1.0 < at < b + 1.0 for a, b in plot.around[side]["held"]), (design, row["key"]))

    def test_the_inside_logs_of_a_room_wall_lie_on_one_line_though_a_neighbour_holds_half_of_it(self):
        stepped = []
        for design in shipped_log_designs():
            doc = made(design)
            for room, sides in doc["frames"].items():
                for side, frame in sides.items():
                    axis, way, _yaw = log_houses.SIDES[side]
                    rows = [doc["miniature_ground"][i] for i in frame["rows"]]
                    depths = [way * row["origin"][axis] for row in rows if row["part"] == log_houses.LOG and "/inside/" in row["key"]]
                    if depths and max(depths) - min(depths) > 0.01:
                        stepped.append((design.split("-")[4], room, side, round(max(depths) - min(depths), 3)))
        self.assertEqual(stepped[:8], [], len(stepped))

    def test_the_inside_of_every_log_wall_is_logs_too(self):
        for design in DESIGNS:
            doc = made(design)
            for rows, sunk in ((doc["miniature_ground"], log_houses.SUNK), ([row for row in doc["placements"] if row["key"].startswith("s1/")], log_houses.UPPER_SUNK)):
                logs = [row for row in rows if row["part"] == log_houses.LOG]
                panels = [row for row in rows if row["part"] in log_houses.PANELS and log_houses.side_of(row) and "post/" not in row["key"]]
                faces = {side: [way * row["origin"][axis] - row["size"][2] / 2 for row in panels if log_houses.side_of(row) == side] for side, (axis, way, _yaw) in log_houses.SIDES.items()}
                for panel in panels:
                    axis, way, _yaw = log_houses.SIDES[log_houses.side_of(panel)]
                    face = way * panel["origin"][axis] - panel["size"][2] / 2
                    if rows is doc["miniature_ground"]:
                        face = log_houses.outermost(face, faces[log_houses.side_of(panel)])
                    along, foot = panel["origin"][2 - axis], panel["origin"][1] - panel["size"][1] / 2
                    inner = [log for log in logs if log_houses.side_of({**log, "yaw": log["yaw"] % 180.0}) == log_houses.side_of({**panel, "yaw": panel["yaw"] % 180.0})
                             and -0.3 - sunk < (way * log["origin"][axis] - log["size"][2] / 2) - face < -sunk
                             and abs(log["origin"][2 - axis] - along) <= log["size"][0] / 2]
                    for height in (h for h in (0.8, 1.7, 2.6) if h < panel["size"][1]):
                        self.assertTrue(any(abs(log["origin"][1] - foot - height) < 0.5 for log in inner), (design, panel["key"], height))

    def test_the_inside_of_a_log_wall_is_logs_from_corner_to_corner_but_for_its_casings(self):
        bare = []
        for design in DESIGNS:
            doc = made(design)
            for rows in (doc["miniature_ground"], [row for row in doc["placements"] if row["key"].startswith("s1/")]):
                walls = {}
                for side in log_houses.SIDES:
                    walls[side] = [row for row in rows if row["part"] in log_houses.PANELS and log_houses.side_of(row) == side and "post/" not in row["key"] and row["size"][1] > 1.0]
                inner = {side: min(log_houses.SIDES[side][1] * row["origin"][log_houses.SIDES[side][0]] - row["size"][2] / 2 for row in found) for side, found in walls.items() if found}
                for side, found in walls.items():
                    if not found:
                        continue
                    axis = 2 - log_houses.SIDES[side][0]
                    low, high = ("west", "east") if axis == 0 else ("north", "south")
                    casings = {}
                    for row in rows:
                        if row["part"] in ("window", "door") and log_houses.side_of(row) == side and row["key"].endswith(("/lintel", "/sill", "-left", "-right")):
                            casings.setdefault(row["key"].rpartition("/")[0], []).append(row)
                    boxes = [(min(r["origin"][axis] - r["size"][0] / 2 for r in parts), max(r["origin"][axis] + r["size"][0] / 2 for r in parts),
                              min(r["origin"][1] - r["size"][1] / 2 for r in parts) if any(r["key"].endswith("/sill") for r in parts) else -100.0,
                              max(r["origin"][1] + r["size"][1] / 2 for r in parts)) for parts in casings.values()]
                    logs = [row for row in rows if row["part"] == log_houses.LOG and "/inside/" in row["key"] and row["key"].removeprefix("s1/").startswith(side + "/")]
                    foot = min(row["origin"][1] - row["size"][1] / 2 for row in found)
                    for y in (foot + 0.5, foot + 1.4, foot + 2.3, foot + 3.2):
                        x = -inner[low] + 0.35
                        while x < inner[high] - 0.35:
                            if not any(a - 0.3 < x < b + 0.3 and y0 - 0.55 < y < y1 + 0.55 for a, b, y0, y1 in boxes) \
                                    and not any(abs(log["origin"][1] - y) < 0.5 and abs(log["origin"][axis] - x) <= log["size"][0] / 2 for log in logs):
                                bare.append((design.split("-")[4], side, round(x, 2), round(y, 2)))
                            x += 0.25
        self.assertEqual(bare[:8], [], len(bare))

    def test_the_inside_logs_reach_the_floor(self):
        short = []
        for design in shipped_log_designs():
            rows = made(design)["miniature_ground"]
            lowest = {}
            for row in rows:
                if row["part"] == log_houses.LOG and "/inside/" in row["key"]:
                    wall = row["key"].partition("/inside/")[0]
                    lowest[wall] = min(lowest.get(wall, 9.0), row["origin"][1] - row["size"][1] / 2)
            short += [(design.split("-")[4], wall, round(foot, 2)) for wall, foot in lowest.items() if foot > 0.02]
        self.assertEqual(short[:8], [], len(short))

    def test_the_inside_logs_end_against_a_casing_round_each_door_and_window(self):
        bare = []
        for design in shipped_log_designs():
            rows = made(design)["miniature_ground"]
            for lintel in (row for row in rows if row["part"] in ("window", "door") and row["key"].endswith("/lintel")):
                side, home = log_houses.side_of(lintel), lintel["key"].rpartition("/")[0]
                axis, way, _yaw = log_houses.SIDES[side]
                jambs = [row for row in rows if row["key"] in (home + "/jamb-left", home + "/jamb-right")]
                at = lintel["origin"][2 - axis]
                half = max(abs(row["origin"][2 - axis] - at) + row["size"][0] / 2 for row in jambs)
                head = lintel["origin"][1] + lintel["size"][1] / 2
                inner = [row for row in rows if "/inside/" in row["key"] and row["key"].startswith(side + "/") and abs(row["origin"][2 - axis] - at) < half + 4.0]
                if not inner:
                    continue
                front = min(way * row["origin"][axis] - row["size"][2] / 2 for row in inner)
                proud = [row for row in rows if "/casing/" in row["key"] and log_houses.side_of(row) == side and way * row["origin"][axis] - row["size"][2] / 2 < front + 0.08]
                if lintel["part"] == "door":
                    points = ((at - half + 0.05, head - 0.8), (at + half - 0.05, head - 0.8), (at, head - 0.15), (at, head + 0.1))
                else:
                    points = ((at - half + 0.22, head - 0.8), (at + half - 0.22, head - 0.8), (at, head - 0.22))
                for x, y in points:
                    if not any(covers(row, 2 - axis, x, y) for row in proud):
                        bare.append((design.split("-")[4], side, round(x, 2), round(y, 2)))
        self.assertEqual(bare[:8], [], len(bare))

    def test_a_window_casing_is_a_narrow_frame_with_logs_under_its_sill_and_over_its_head(self):
        wrong = []
        for design in shipped_log_designs():
            rows = made(design)["miniature_ground"]
            for sill in (row for row in rows if row["part"] == "window" and row["key"].endswith("/sill") and not row["key"].endswith("/reveal-sill")):
                side, home = log_houses.side_of(sill), sill["key"].rpartition("/")[0]
                axis = 2 - log_houses.SIDES[side][0]
                lintel = next(row for row in rows if row["key"] == home + "/lintel")
                at, foot, head = sill["origin"][axis], sill["origin"][1] - sill["size"][1] / 2, lintel["origin"][1] + lintel["size"][1] / 2
                casing = [row for row in rows if "/casing/" in row["key"] and log_houses.side_of(row) == side and abs(row["origin"][axis] - at) < sill["size"][0] / 2 + 0.4]
                if not casing:
                    continue
                for row in casing:
                    narrow = row["size"][0] if "/jamb-" in row["key"] else row["size"][1]
                    if narrow > 0.16:
                        wrong.append((design.split("-")[4], side, row["key"].rpartition("/")[2], round(narrow, 2)))
                logs = [row for row in rows if "/inside/" in row["key"] and row["key"].startswith(side + "/")]
                for y in (foot + 0.1, head - 0.1):
                    if not any(covers(row, axis, at, y) for row in logs):
                        wrong.append((design.split("-")[4], side, round(at, 2), round(y, 2)))
        self.assertEqual(wrong[:8], [], len(wrong))

    def test_a_wall_between_two_rooms_of_a_log_house_is_logs_on_both_faces(self):
        bare = []
        for design in shipped_log_designs():
            doc, plot = made(design), plots.Plot.read(design)
            cells = [tuple(offset) for offset in plot.offsets]
            for (x, y), sides in zip(cells, doc["frames"].values(), strict=True):
                for side, (axis, way, _yaw) in log_houses.SIDES.items():
                    if ((x + way, y) if axis == 0 else (x, y - way)) not in cells:
                        continue
                    rows = [doc["miniature_ground"][i] for i in sides.get(side, {}).get("rows", [])]
                    logs = [row for row in rows if row["part"] == log_houses.LOG and "/inside/" in row["key"]]
                    middle = -y * 16.0 * plot.size[1] if axis == 0 else x * 16.0 * plot.size[0]
                    half = 8.0 * plot.size[1 if axis == 0 else 0]
                    for height in (0.5, 1.4, 2.3, 3.2):
                        for step in range(int((half - 0.4) * 8) + 1):
                            at = middle - half + 0.4 + step / 4
                            if not any(abs(log["origin"][1] - height) < 0.5 and abs(log["origin"][2 - axis] - at) <= log["size"][0] / 2 for log in logs):
                                bare.append((design.split("-")[4], side, round(at, 2), height))
        self.assertEqual(bare[:8], [], len(bare))

    def test_no_log_runs_on_past_the_end_of_its_house(self):
        over = []
        for design in shipped_log_designs():
            rows = made(design)["miniature_ground"]
            walls = [row for row in rows if log_houses.side_of(row) and row["part"] in log_houses.PANELS]
            for side, (axis, _way, _yaw) in log_houses.SIDES.items():
                ends = [along_wall(row, side) for row in walls if log_houses.SIDES[log_houses.side_of(row)][0] == axis]
                low, high = min(a for a, _m, _b in ends), max(b for _a, _m, b in ends)
                for log in rows:
                    if log["part"] == log_houses.LOG and log_houses.side_of({**log, "yaw": log["yaw"] % 180.0}) == log_houses.side_of({"yaw": log_houses.SIDES[side][2] % 180.0}) and log["key"].startswith(side + "/"):
                        start, _middle, stop = along_wall(log, side)
                        if start < low - 2.5 or stop > high + 2.5:
                            over.append((design.split("-")[4], log["key"], round(start, 2), round(stop, 2), round(low, 2), round(high, 2)))
        self.assertEqual(over[:8], [], len(over))

    def test_every_wall_row_of_a_room_stands_before_that_room(self):
        astray = []
        for design in shipped_log_designs():
            doc, plot = made(design), plots.Plot.read(design)
            for offset, (room, sides) in zip(plot.offsets, doc["frames"].items(), strict=True):
                for side, frame in sides.items():
                    axis = 0 if log_houses.SIDES[side][0] == 2 else 1
                    middle, half = offset[axis] * 16.0 * plot.size[axis] * (1.0 if axis == 0 else -1.0), 8.0 * plot.size[axis]
                    for row in (doc["miniature_ground"][i] for i in frame["rows"]):
                        if row["part"] == log_houses.LOG and abs(along_wall(row, side)[1] - middle) > half + 0.6:
                            astray.append((design.split("-")[4], room, row["key"]))
        self.assertEqual(astray[:8], [], len(astray))

    def test_every_inside_log_is_a_size_the_kit_has_a_log_for(self):
        low, high = json.loads((Path(__file__).resolve().parents[1] / "data/house_kit/parts.json").read_text(encoding="utf-8"))["pieces"][log_houses.LOG]["size"]
        for design in DESIGNS:
            doc = made(design)
            for row in doc["miniature_ground"] + doc["placements"]:
                if row["part"] == log_houses.LOG and "/inside/" in row["key"]:
                    across, along = sorted(row["size"][:2])
                    self.assertTrue(all(a - 1e-4 <= v <= b + 1e-4 for v, a, b in zip((along, across, row["size"][2]), low, high, strict=True)), (design, row["key"], row["size"]))

    def test_no_inside_log_reaches_from_one_room_into_the_next(self):
        crossing = []
        for design in shipped_log_designs():
            crown = made(design)
            for side in log_houses.SIDES:
                axis, at = (0, 0) if side in ("north", "south") else (2, 1)
                way = 1.0 if axis == 0 else -1.0
                middles = sorted({cell[at] * 16.0 * crown["size"][at] * way for cell in crown["offsets"]})
                seams = [(a + b) / 2 for a, b in itertools.pairwise(middles)]
                crossing += [(design[:40], row["key"]) for row in crown["miniature_ground"] if row["key"].startswith(f"{side}/inside/")
                             and any(row["origin"][axis] - row["size"][0] / 2 < seam - 0.01 and row["origin"][axis] + row["size"][0] / 2 > seam + 0.01 for seam in seams)]
        self.assertEqual(crossing, [])

    def test_no_log_runs_through_a_door_or_a_window(self):
        for design in DESIGNS:
            doc = made(design)
            for rows in (doc["miniature_ground"], [row for row in doc["placements"] if row["key"].startswith("s1/")]):
                homes = {row["key"].rpartition("/")[0]: row for row in rows if row["part"] in ("window", "door") and row["key"].endswith("/lintel")}
                logs = [row for row in rows if row["part"] == log_houses.LOG]
                for home, lintel in homes.items():
                    side = log_houses.side_of(lintel)
                    axis = 2 - log_houses.SIDES[side][0]
                    sill = next((row["origin"][1] for row in rows if row["key"] == home + "/sill"), 0.0)
                    for log in logs:
                        beside = abs(log["origin"][axis] - lintel["origin"][axis]) < log["size"][0] / 2 + lintel["size"][0] / 2 - 0.4
                        across = sill < log["origin"][1] < lintel["origin"][1]
                        same = abs(log["origin"][2 - axis] - lintel["origin"][2 - axis]) < 0.6 and log["yaw"] % 180.0 == lintel["yaw"] % 180.0
                        self.assertFalse(beside and across and same, (design, log["key"], home))

    def test_the_levels_of_every_part_grow_smaller_and_never_vanish(self):
        for name, part in log_parts.parts().items():
            level = np.array([row[9] for row in part.rows])
            marks = np.array([min(level[i] for i in face) for face in part.faces])
            near, middle, far = len(marks), int((marks > 0.5).sum()), int((marks > 0.9).sum())
            self.assertTrue(near > 2 * middle > 2 * far > 0, (name, near, middle, far))

    def test_the_installed_parts_are_those_the_code_models(self):
        for name, part in log_parts.parts().items():
            with tempfile.TemporaryDirectory() as folder:
                fresh = Path(folder) / "part.glb"
                fresh.write_bytes(part.glb())
                for now, held in zip(part_mesh.read(fresh), part_mesh.read(log_parts.FOLDER / f"{name}.glb"), strict=True):
                    self.assertTrue(np.array_equal(now["triangles"], held["triangles"]), name)
                    for value in ("vertices", "normals", "coords", "tones"):
                        self.assertTrue(np.allclose(now[value], held[value], atol=0.005), (name, value))

    def test_a_whole_roof_covers_its_plan_at_every_level_and_turns_no_face_away(self):
        for name in log_parts.roofs():
            made, = part_mesh.read(log_parts.FOLDER / f"thatch-{name}.glb")
            corners, normals, marks = (made[value][made["triangles"]] for value in ("vertices", "normals", "tones"))
            marks = marks[:, :, 3].min(axis=1)
            flat = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
            self.assertFalse((np.einsum("ij,ij->i", flat, normals.sum(axis=1)) < -1e-9).any(), name)
            low, high = corners[:, :, ::2].reshape(-1, 2).min(axis=0) + 0.35, corners[:, :, ::2].reshape(-1, 2).max(axis=0) - 0.35
            for least in (0.0, 0.5, 0.9):
                shown = corners[(marks > least) & (flat[:, 1] > 1e-9)] if least else corners[(marks <= 0.5) & (flat[:, 1] > 1e-9)]
                for x in np.linspace(low[0], high[0], 9):
                    for z in np.linspace(low[1], high[1], 9):
                        self.assertTrue(covered(shown, x + 0.013, z + 0.017), (name, least, x, z))

    def test_the_coarse_sheets_of_a_thatch_lie_within_its_straw(self):
        for name, roof in log_parts.roofs().items():
            thatch = log_parts.Thatch(f"thatch-{name}", roof)
            thatch.build()
            spots = [(u, v) for u in np.linspace(roof.long[0] + 0.3, roof.long[1] - 0.3, 25) for v in np.linspace(roof.cross[0] + 0.3, roof.cross[1] - 0.3, 25)]
            for level in thatch.sheets:
                for u, v in spots:
                    at = thatch.world(u, v)
                    self.assertGreater(thatch.on_sheet(level, u, v), roof.under(*at), (name, level, u, v))
                    self.assertLess(thatch.on_sheet(level, u, v), roof.at(*at), (name, level, u, v))

    def test_the_kit_has_a_piece_for_every_part_the_houses_name(self):
        kit = json.loads((log_houses.ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))["pieces"]
        for name, row in log_parts.rows().items():
            self.assertEqual(kit[name], row)


if __name__ == "__main__":
    unittest.main()
