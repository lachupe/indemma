import json
import unittest

import numpy as np

from bake.edges import plots
from tools.house_lab import log_houses, log_parts, plot_houses

DESIGNS = list(log_houses.table()["houses"])


def made(design):
    return json.loads((plot_houses.OUT / f"{design}.json").read_text(encoding="utf-8"))


class LogHouses(unittest.TestCase):
    def test_every_house_of_the_table_stands_as_its_file_says(self):
        for design in DESIGNS:
            self.assertEqual(json.loads(json.dumps(plot_houses.built(design))), made(design), design)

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
