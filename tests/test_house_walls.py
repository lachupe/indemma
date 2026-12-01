"""No generated kit wall stands on open land as a building (FEAT.271; the user, 2026-11-23: "the walls of the wall kits literally never appear in open terrain").
Every walled building of the wave files has an answer (a separate place, or its model where it stands), or a named exception with its reason.
These checks read committed files only, so the package preflight runs them before any bake (tools/preflight.py); the check of a world baked
with those answers is tests/test_house_walls_baked.py.

    python3 -m unittest tests.test_house_walls
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
HAND = os.path.join(ROOT, "tools", "place_by_hand")


def rows():
    out = []
    for name in ("house_waves.json", "house_shire.json"):
        with open(os.path.join(HAND, name), encoding="utf-8") as handle:
            out += json.load(handle)["rows"]
    return out


def exceptions():
    with open(os.path.join(HAND, "house_exceptions.json"), encoding="utf-8") as handle:
        return json.load(handle)["rooms"]


# a separate place, its model where it stands, a legend home's model on its door, joined to the place its ways lead into, or kept as it is in a place the hand rejected
ANSWERS = ("proposed", "in place", "apart", "joins", "as it is")


def walled(row):
    return row.get("drawn") == "kit walls" or str(row.get("drawn", "")).startswith("door only")


class Answers(unittest.TestCase):
    def test_every_walled_building_has_an_answer_or_a_named_exception(self):
        allowed = exceptions()
        left = [r["rooms"][0] for r in rows() if walled(r) and r["status"] not in ANSWERS + ("pilot",) and r["rooms"][0] not in allowed]
        self.assertEqual(left, [], "kit-walled buildings with no model and no exception")

    def test_an_exception_says_why_and_is_still_needed(self):
        answered = {m for r in rows() if r["status"] in ANSWERS for m in r["rooms"]}
        for room, why in exceptions().items():
            self.assertTrue(why.strip(), room)
            self.assertNotIn(room, answered, "%s has a model now: take it off the list" % room)


class OldModels(unittest.TestCase):
    def test_no_hand_line_names_a_retired_hobbit_model(self):
        with open(os.path.join(ROOT, "data", "props", "hobbit_holes.json"), encoding="utf-8") as handle:
            retired = [row["path"] for row in json.load(handle)["models"].values() if "retired" in row]
        paths = [os.path.join(ROOT, "data", "overlays", "layout_hand.json")] + [os.path.join(HAND, f) for f in os.listdir(HAND) if f.endswith(".json")]
        for path in paths:
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
            self.assertEqual([m for m in retired if m in text], [], path)


if __name__ == "__main__":
    unittest.main()
