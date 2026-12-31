import json
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.room_rules import wall_kits  # noqa: E402
from bake.edges import doorway_openings, way_opening  # noqa: E402
from bake.room_rules.side_records import door_models  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "wall_kits.json")


def leaf(entry):
    return None if entry is None else [str(entry["file"]), [float(part) for part in entry["size"]], bool(entry.get("pair", False))]


def look_row(row):
    return [list(row.get("has", [])), bool(row.get("plain", False)), leaf(wall_kits.leaf_from(row))]


SHAPED = {"leaf_of": leaf, "tint_of": list, "look_row": look_row, "mixed": float}
def fitted_leaf(kind, opening, owns):
    return way_opening.fitted_leaf(kind, opening, [wall_kits.leaf_from(own) for own in owns])


OPENINGS = {"opening_of": doorway_openings.of, "drawn_file": doorway_openings.drawn_file, "leaf_models": doorway_openings.leaves}
FITTING = {"model_fits": way_opening.model_fits, "fitted_leaf": fitted_leaf}
RINGS = {"ring_gate_model": door_models.ring_gate_model}
HELPERS = {"table", "made_of", "kits", "row", "part", "part_token", "kit_token", "read_back", "leaf_from", "simplified", "snapped", "document", "model_name", "listed_window", "outer_kit", "pair_mismatch", "people_kit", "people_of", "placed_kits", "return_row", "placed_open", "place_row", "rough", "stands_for", "placed_rail", "street_kits", "street_houses", "street_row", "standing_face", "plain_leaves", "renewed", "ruling", "state_form", "aged", "town_stone_beyond", "built", "stand_in_walls", "dwarven_wall", "dwarven_room_rock", "kept_as_main", "natural_face", "natural_gates", "natural_way", "course_kits", "place_words", "window_file", "all_street_kits"}


def reader(ask):
    return OPENINGS.get(ask) or FITTING.get(ask) or RINGS.get(ask) or getattr(wall_kits, ask)


def lookups(module):
    return {name for name, held in vars(module).items() if callable(held) and getattr(held, "__module__", "") == module.__name__} - HELPERS


class WallKitsParity(unittest.TestCase):
    def test_the_python_reader_answers_the_shared_rows(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            fixture = json.load(handle)
        self.assertTrue(fixture["rows"])
        with mock.patch.object(wall_kits, "table", lambda: fixture["table"]), \
                mock.patch.object(doorway_openings, "document", lambda: {"openings": fixture["openings"], "leaves": fixture["leaves"]}):
            for row in fixture["rows"]:
                answer = reader(row["ask"])(*row["of"])
                self.assertEqual(SHAPED.get(row["ask"], lambda found: found)(answer), row["is"], "%s%s" % (row["ask"], row["of"]))

    def test_every_lookup_of_the_reader_has_a_row(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            asked = {row["ask"] for row in json.load(handle)["rows"]}
        named = lookups(wall_kits) | {ask for ask, held in OPENINGS.items() if held.__name__ in lookups(doorway_openings)} | set(FITTING)
        self.assertEqual(sorted(named - asked), [])
        self.assertEqual(len(OPENINGS), len(lookups(doorway_openings)))
        self.assertEqual(sorted(FITTING), sorted(lookups(way_opening)))


if __name__ == "__main__":
    unittest.main()
