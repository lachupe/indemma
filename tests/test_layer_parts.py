# tier: fast
"""The parts of hand layers a step declares (bake/bake_inputs.py FIELD_PARTS): each holds what its readers take, on made-up layers (FIX.1402)."""
import os
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import bake_inputs, recipe  # noqa: E402
from bake.cave_shell import rooms as cave_rooms  # noqa: E402
from bake.cave_shell import space  # noqa: E402
from bake.inputs import hand_layers, regions  # noqa: E402
from bake.land_inputs import land_inputs  # noqa: E402
from bake.shared import keys, overlay_defaults  # noqa: E402
from bake.surface import road_surfaces  # noqa: E402

OVERLAYS = "data/overlays/"


def part(name, doc):
    return bake_inputs.picked(doc, bake_inputs.FIELD_PARTS[OVERLAYS + name])


class Picked(unittest.TestCase):
    def test_only_the_named_fields_stay_and_an_empty_row_goes(self):
        doc = {"rooms": {"a": {"x": 1, "y": 2, "z": 3}, "b": {"z": 3}, "c": "text"}, "note": "n"}
        self.assertEqual(bake_inputs.picked(doc, ("rooms.*.x", "rooms.*.y")), {"rooms": {"a": {"x": 1, "y": 2}}})

    def test_the_document_is_left_as_it_was(self):
        doc = {"rooms": {"a": {"how": {"floor": "stated", "wall": "x"}}}}
        self.assertEqual(bake_inputs.picked(doc, ("rooms.*.how.floor",)), {"rooms": {"a": {"how": {"floor": "stated"}}}})
        self.assertEqual(doc, {"rooms": {"a": {"how": {"floor": "stated", "wall": "x"}}}})


class Declared(unittest.TestCase):
    def test_every_part_a_step_declares_has_its_fields_and_every_part_a_step(self):
        named = {name for code in recipe.RELEASE_STEPS.values() if isinstance(code.sources, tuple) for name in code.sources if bake_inputs.PART in name}
        self.assertEqual(named, set(bake_inputs.FIELD_PARTS))
        self.assertLessEqual({name.partition(bake_inputs.PART)[0] for name in named}, set(overlay_defaults.DEFAULTS))


class Readers(unittest.TestCase):
    """Each reader answers the same from the part as from the whole layer."""

    def test_a_road_s_floor_street_and_state(self):
        stone = next(iter(road_surfaces.FLOOR_STONE))
        people = next(iter(road_surfaces.STREET_PEOPLE))
        doc = {"rooms": {"a": {"materials": {"state": "ruined", "culture": people, "floor": stone, "wall": "brick", "how": {"floor": "stated", "wall": "guess"}}}}}
        whole, some = doc["rooms"]["a"]["materials"], part("readings_materials.json#states_and_floors", doc)["rooms"]["a"]["materials"]
        self.assertNotIn("wall", some)
        self.assertIsNotNone(road_surfaces.stated_floor(whole))
        self.assertEqual(road_surfaces.stated_floor(whole), road_surfaces.stated_floor(some))
        self.assertEqual(road_surfaces.street_surface("flags", some), people)
        self.assertEqual(road_surfaces.own_road("FIELD", None, None, None, None, materials=whole),
                         road_surfaces.own_road("FIELD", None, None, None, None, materials=some))

    def test_a_cave_s_ceiling_and_hall(self):
        ceilings = {"rooms": {keys.room_key("1", "11"): {"ceiling_unseen": True, "quote": "q"}, keys.room_key("2", "12"): {"ceiling_rise": 2.5, "quote": "q"}}}
        envelopes = {"rooms": {keys.room_key("3", "13"): {"envelope": {"place": "hall", "reach": 4.0, "sides": {}}, "ceiling_unseen": True, "quote": "q"}}}
        names = {"1": {"server": "11"}, "2": {"server": "12"}, "3": {"server": "13"}}

        def filled(high, wide):
            rooms = {k: SimpleNamespace(id=k, unseen=False, ceiling=0.0, hall="", reach={}, west=10.0 * int(k), south=0.0, width=1.0, height=1.0, storey=0) for k in names}
            space.fill(SimpleNamespace(rooms=rooms), names, {}, high["rooms"], wide["rooms"])
            return {k: (r.unseen, r.ceiling, r.hall, r.reach) for k, r in rooms.items()}

        whole = filled(ceilings, envelopes)
        self.assertEqual((whole["1"][0], whole["2"][1], whole["3"][2]), (True, -2.5, "hall"))
        self.assertEqual(whole, filled(part("readings_ceilings.json#cave", ceilings), part("places_envelopes.json#cave", envelopes)))

    def test_a_shaft_that_shows_what_lies_below(self):
        doc = {"spaces": {"chasm": {"below": "shown", "note": "n"}, "cellar": {"note": "n"}}, "rooms": {"a": {}}}
        for held in (doc, part("layout_hand.json#below", doc)):
            with mock.patch.object(hand_layers, "read", return_value=held):
                self.assertEqual(cave_rooms.open_shafts(), {"chasm"})

    def test_the_land_of_a_room_and_the_far_view_s_colours(self):
        doc = {"terrain": {"FIELD": {"ground_color": "#102030", "note": "n"}}, "regions": {"r": {"land": {"hills": 1}, "biome": "b"}, "s": {"land": {"hills": 3}}},
               "areas": {"A": {"region": "r", "land": {"rock": 2}, "note": "n"}}, "rooms": {"k": {"region": "s", "land": {"rock": 5}, "note": "n"}}}
        some = part("regions.json#land", doc)
        self.assertNotIn("biome", some["regions"]["r"])
        self.assertEqual(land_inputs.palette(doc), land_inputs.palette(some))
        self.assertNotEqual(land_inputs.palette(doc), land_inputs.palette({}))
        for key, land in (("", {"hills": 1, "rock": 2}), ("k", {"hills": 3, "rock": 5})):
            self.assertEqual(regions.land_of_room("A", key, doc), land)
            self.assertEqual(regions.land_of_room("A", key, some), land)


if __name__ == "__main__":
    unittest.main()
