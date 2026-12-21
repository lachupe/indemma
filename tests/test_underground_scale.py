import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools import underground_scale as scale
from bake.shared.map_seed import Exit, Room


def room(number, name, exits=()):
    items = [("id", str(number)), ("name", name), ("terrain", "TUNNEL"), ("coord", f"{number} 0 0")]
    return Room(str(number), items + [("exit", way) for way in exits])


class ScaleReading(unittest.TestCase):
    def test_ceiling_and_terrain_do_not_decide_floor_area(self):
        rooms = {"1": room(1, "The Way"), "2": room(2, "Small Alcove")}
        hints = {key: {"ceiling_rise": 15} for key in rooms}
        result = scale.report(rooms, {}, hints, {})
        self.assertIn("1", result["unknowns"])
        self.assertEqual(result["rooms"]["2"]["class"], "tight")

    def test_only_a_mutual_open_way_joins_a_hall(self):
        hints = {key: {"ceiling_hall": "h1"} for key in ("1", "2")}
        for flags, joined in (([], True), ([("doorflag", "HIDDEN")], False), ([("exitflag", "DOOR")], False)):
            a = room(1, "Hall", [Exit("east", [("to", "2")])])
            b = room(2, "Gallery", [Exit("west", [("to", "1"), *flags])])
            self.assertEqual(bool(scale.joins({"1": a, "2": b}, hints)), joined)
        self.assertFalse(scale.joins({"1": a, "2": room(2, "Gallery")}, hints))

    def test_authored_choice_keeps_conflicting_evidence(self):
        rooms = {"1": room(1, "Vast Cavern")}
        result = scale.report(rooms, {}, {}, {"1": "chamber", "3": "hall"})
        self.assertEqual(result["rooms"]["1"]["class"], "chamber")
        self.assertEqual(result["rooms"]["1"]["conflicts"], ["great"])
        self.assertEqual(result["unused_overrides"], ["3"])
        with self.assertRaises(ValueError):
            scale.report(rooms, {}, {}, {"1": "unmapped"})

    def test_description_of_a_neighbour_cannot_enlarge_this_room(self):
        a = room(1, "The Way")
        a.items.append(("description", "To the east stands a vast cavern."))
        self.assertIn("1", scale.report({"1": a}, {}, {}, {})["unknowns"])

    def test_moria_controls(self):
        result = scale.build_report()
        rooms = result["rooms"]
        self.assertEqual(rooms["mume:4124987"]["class"], "hall")
        self.assertEqual(rooms["mume:11760109"]["class"], "tight")
        self.assertEqual(rooms["mume:4808881"]["class"], "chamber")
        self.assertEqual(rooms["mume:4264416"]["source"], "joined_hall")
        self.assertEqual(rooms["mume:13213970"]["class"], "great")
        self.assertEqual(sum(result["counts"].values()), result["underground"])
        self.assertFalse(rooms.keys() & result["unknowns"].keys())
        self.assertTrue(all(row["evidence"] and row["uncertainty"] for row in rooms.values()))
