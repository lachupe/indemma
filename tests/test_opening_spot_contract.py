"""The bake decides a plated way down's opening spot; the game reads it and never searches (block B10 step a, FIX.606; principle 1). Forbidden
across src/ (ratchet 0): RoomGround.hole_on_plate(), nearest_opening() and HOLE_STEP (the search that lived in the game, now bake/vertical_ways.py
fit_on_plate()), and a call of RoomGround.opening_on() (the predicate stays for the smokes: no placement in src/ may ask it where to stand).

    python3 -m unittest tests.test_opening_spot_contract
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORBIDDEN = {
    "the game searches the plate for the opening": re.compile(r"\b(hole_on_plate|nearest_opening|HOLE_STEP)\b"),
    "a placement asks RoomGround.opening_on()": re.compile(r"\bRoomGround\.opening_on\("),
}


class GameNeverSearchesForTheOpening(unittest.TestCase):
    def test_no_search_in_src(self):
        found = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "src")):
            for name in files:
                if not name.endswith(".gd"):
                    continue
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        code = line.split("#", 1)[0]
                        for why, pattern in FORBIDDEN.items():
                            if pattern.search(code):
                                found.append("%s:%d %s" % (os.path.relpath(path, ROOT), number, why))
        self.assertEqual(found, [], "the bake's `openings` record is the one spot (RoomGround.opening_spot())")

    def test_the_reader_exists_and_is_the_call_site(self):
        with open(os.path.join(ROOT, "src/shared/map/room_layout.gd"), encoding="utf-8") as handle:
            self.assertIn("RoomGround.opening_spot(", handle.read())


if __name__ == "__main__":
    unittest.main()
