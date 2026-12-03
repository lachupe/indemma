"""A deck over water is the client's to decide (room.deck, FIX.807): MapPresentation.waterfront_deck() is the one owner, bake_facts.gd ships
its rooms as `deck_fronts`, and the bake reads them through water_verdict.is_deck_room() alone, never a name's words (a "wharf" the game draws as
a stone quay was raised as a pier; a room the reading calls a landing but whose name does not say so got no deck; an indoor landing was
raised over its water). Rules over synthetic records, and over the shipped world: every deck the bake drew is one the client draws.

    python3 -m unittest tests.test_deck_owner
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import fine, frame_land, water_verdict  # noqa: E402


class Reader(unittest.TestCase):
    def test_a_deck_is_the_clients_never_the_names(self):
        self.assertFalse(water_verdict.is_deck_room({"name": "A Long Pier"}))               # the name alone decides nothing
        self.assertTrue(water_verdict.is_deck_room({"name": "By the River", "deck_front": "landing"}))
        self.assertFalse(water_verdict.is_deck_room(None))

    def test_the_settle_facts_put_the_deck_on_the_room(self):
        path = os.path.join(tempfile.mkdtemp(), "settle.json")
        with open(path, "w", encoding="utf-8") as handle:
            json.dump({"deck_fronts": {"5": "pier", "9": "dock"}}, handle)
        rooms = {"5": {"name": "Quay"}, "6": {"name": "A Pier"}}
        self.assertEqual(fine.attach_deck_fronts(rooms, path), 1)
        self.assertEqual([i for i in rooms if water_verdict.is_deck_room(rooms[i])], ["5"])
        self.assertEqual(fine.attach_deck_fronts({"5": {}}, None), 0)

    def test_a_frames_rooms_read_the_world_waters_decks(self):
        folder = tempfile.mkdtemp()
        with open(os.path.join(folder, "water.json"), "w", encoding="utf-8") as handle:
            json.dump({"deck_fronts": {"7": "jetty"}}, handle)
        facts = {"7": {"name": "Shore"}, "8": {"name": "Jetty"}}
        got = frame_land.with_decks(facts, folder)
        self.assertEqual(([water_verdict.is_deck_room(got[i]) for i in ("7", "8")], "deck_front" in facts["7"]), ([True, False], False))
        self.assertIs(frame_land.with_decks(facts, None), facts)


class Shipped(unittest.TestCase):
    """The world the bake wrote: each dock and each pier deck in water.json is a room the client draws as a deck (waits for the bake that
    first writes `deck_fronts`)."""

    def test_every_deck_the_bake_drew_is_the_clients(self):
        path = os.path.join(ROOT, "data", "world", "water.json")
        if not os.path.exists(path):
            self.skipTest("no baked world")
        with open(path, encoding="utf-8") as handle:
            doc = json.load(handle)
        if "deck_fronts" not in doc:
            self.skipTest("the world was baked before fact room.deck (NEEDS BAKE)")
        fronts = set(doc["deck_fronts"])
        drawn = {str(d["room"]) for d in doc.get("docks") or ()} | {str(r) for r in doc.get("decks") or {}}
        self.assertEqual(sorted(drawn - fronts, key=str), [], "decks the bake drew that the client does not")

    def test_every_deck_the_client_reads_beside_water_has_water_under_it(self):
        """The other way (Fable's review of FIX.807): a room the client stands over water whose reading puts water beside it (the waterfront's
        `water_sides`) is, in the baked water, a dock or a pier deck, a vessel afloat, or a room of water of a reach."""
        path = os.path.join(ROOT, "data", "world", "water.json")
        if not os.path.exists(path):
            self.skipTest("no baked world")
        with open(path, encoding="utf-8") as handle:
            doc = json.load(handle)
        if "deck_fronts" not in doc:
            self.skipTest("the world was baked before fact room.deck (NEEDS BAKE)")
        from bake import paths
        from bake import room_reading as rr
        if not os.path.exists(paths.map_path()):
            self.skipTest("no map")
        _, index = rr.by_key(rr.load(paths.map_path()))
        sides = {}
        for name in ("readings_place.json", "readings.json"):
            with open(os.path.join(ROOT, "data", "overlays", name), encoding="utf-8") as handle:
                for key, rec in (json.load(handle).get("rooms") or {}).items():
                    front = (rec or {}).get("waterfront") if isinstance(rec, dict) else None
                    if isinstance(front, dict) and key in index:
                        sides[str(index[key])] = front.get("water_sides") or []
        wet = ({str(d["room"]) for d in doc.get("docks") or ()} | {str(r) for r in doc.get("decks") or {}} | {str(r) for r in doc.get("vessels") or ()}
               | {str(r) for r in doc.get("rooms") or {}})
        dry = sorted((r for r in doc["deck_fronts"] if sides.get(str(r)) and str(r) not in wet), key=str)
        self.assertEqual(dry, [], "decks over water the bake laid on dry land")


if __name__ == "__main__":
    unittest.main()
