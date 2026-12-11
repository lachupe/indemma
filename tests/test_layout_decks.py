import unittest

from bake.layout import decks
from tests.test_way_kinds import room, way, world


def river(name="A River", props=None, flags=("EXIT",)):
    rooms = {"1": room("A West Bank", "FIELD", {"east": way("2")}),
             "2": room(name, "WATER", {"west": way("1", flags), "east": way("3", flags)}),
             "3": room("An East Bank", "FIELD", {"west": way("2")})}
    overlay = {"rooms": {"2": {"hand": props}}} if props else None
    return rooms, overlay


class LayoutDecks(unittest.TestCase):
    def test_a_water_room_between_two_lands_has_a_bank_pair(self):
        rooms, _ = river()
        catalogue = world(rooms).catalogue
        self.assertEqual(decks.bank_pairs(catalogue), {"2": [["1", "3", 0]]})

    def test_road_exits_count_on_the_pair(self):
        rooms, _ = river(flags=("EXIT", "ROAD"))
        self.assertEqual(decks.bank_pairs(world(rooms).catalogue)["2"], [["1", "3", 2]])

    def test_water_on_one_side_only_has_no_pair(self):
        rooms, _ = river()
        rooms["3"]["fields"]["terrain"] = ["SHALLOW"]
        self.assertEqual(decks.bank_pairs(world(rooms).catalogue), {})

    def test_a_dry_room_between_two_lands_has_none(self):
        rooms, _ = river()
        rooms["2"]["fields"]["terrain"] = ["FIELD"]
        self.assertEqual(decks.bank_pairs(world(rooms).catalogue), {})

    def test_a_deathtrap_bank_is_no_land(self):
        rooms, _ = river()
        rooms["3"]["fields"]["loadflag"] = ["DEATHTRAP"]
        self.assertEqual(decks.bank_pairs(world(rooms).catalogue), {})

    def test_a_deck_is_a_bank_pair_with_a_span_prop(self):
        rooms, overlay = river(props=["bridge"])
        self.assertEqual(decks.decks(world(rooms, overlay).catalogue, world(rooms, overlay)), {"2": [["1", "3", 0]]})
        plain = world(*river())
        self.assertEqual(decks.decks(plain.catalogue, plain), {})

    def test_a_bridge_is_named_or_said_and_carries_a_span(self):
        rooms, overlay = river(props=["bridge"])
        w = world(rooms, overlay)
        self.assertEqual(decks.bridges_among(w.catalogue, w), ["2"])
        named = world({"1": room("A Stone Bridge", "ROAD", {})})
        self.assertEqual(decks.bridges_among(named.catalogue, named), [])
        rooms = {"1": room("A Stone Bridge", "ROAD", {}), "2": room("A Ford", "FIELD", {}, "An old bridge spans the brook.")}
        spans = world(rooms, {"rooms": {"1": {"hand": ["drawbridge"]}, "2": {"baked_props": [{"prop": "bridge_cross"}]}}})
        self.assertEqual(decks.bridges_among(spans.catalogue, spans), ["1", "2"])


if __name__ == "__main__":
    unittest.main()
