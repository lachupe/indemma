# tier: fast
"""The parts of hand layers a step declares (bake/bake_inputs.py FIELD_PARTS): no reader asks its layer for more, on made-up layers (FIX.1402)."""
import contextlib
import json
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
from bake.coarse_plan import plan_world  # noqa: E402
from bake.inputs import hand_layers, room_reading, sky  # noqa: E402
from bake.land_inputs import land_inputs  # noqa: E402
from bake.shared import hand_layer_files, keys, mapxml, overlay_defaults  # noqa: E402
from bake.side_pieces import side_city  # noqa: E402
from bake.side_plan import side_hand  # noqa: E402
from bake.surface import cover_stage, desolation, road_surfaces  # noqa: E402

OVERLAYS = "data/overlays/"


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


class Asked(dict):
    """A made-up layer that notes every path asked of it in `note`, also one that is not there; a look over all keys notes the path EVERY."""

    EVERY = "<every key>"

    def __init__(self, doc, note, path=()):
        super().__init__(dict.items(doc))
        self.note, self.path = note, path

    def _asked(self, name):
        path = (*self.path, str(name))
        self.note.add(path)
        value = dict.get(self, name)
        return self._wrapped(value, path)

    def _wrapped(self, value, path):
        if isinstance(value, dict):
            return Asked(value, self.note, path)
        return [self._wrapped(item, path) for item in value] if isinstance(value, list) else value

    def __getitem__(self, name):
        value = self._asked(name)
        if not dict.__contains__(self, name):
            raise KeyError(name)
        return value

    def get(self, name, default=None):
        value = self._asked(name)
        return value if dict.__contains__(self, name) else default

    def __contains__(self, name):
        self._asked(name)
        return dict.__contains__(self, name)

    def __iter__(self):
        self._asked(self.EVERY)
        return dict.__iter__(self)

    def keys(self):
        return list(self)

    def items(self):
        return [(name, self[name]) for name in self]

    def values(self):
        return [self[name] for name in self]

    def copy(self):
        self._asked(self.EVERY)
        return Asked(self, self.note, self.path)

    def __eq__(self, other):
        self._asked(self.EVERY)
        return dict.__eq__(self, other)

    __hash__ = None


def held(path, fields):
    """Whether a path asked for lies on the way to one of `fields` or below it."""
    return any(all(step in ("*", name) for step, name in zip(field.split("."), path, strict=False)) for field in fields)


def fields_of(tag, layer):
    """The fields of the parts of `layer` that step `tag` declares."""
    return [field for name in recipe.RELEASE_STEPS[tag].sources if name.startswith(OVERLAYS + layer + bake_inputs.PART) for field in bake_inputs.FIELD_PARTS[name]]


class AskedLayer(unittest.TestCase):
    """The recorder itself: a field that is missing, taken with the whole row or tested for is asked for as well."""

    def test_every_way_to_take_a_field_is_noted(self):
        ways = (lambda row: row["wall"], lambda row: row.get("wall"), lambda row: "wall" in row, lambda row: dict(row), lambda row: {**row},
                lambda row: list(row.items()), lambda row: list(row.values()), lambda row: row.copy(), lambda row: json.dumps(row), lambda row: row == {})
        for number, way in enumerate(ways):
            for row in ({"wall": 1, "floor": 2}, {"floor": 2}):
                with self.subTest(way=number, row=row):
                    note = set()
                    with contextlib.suppress(KeyError):
                        way(Asked({"rooms": {"a": row}}, note)["rooms"]["a"])
                    self.assertTrue([path for path in note if not held(path, ("rooms.*.floor",))], note)

    def test_a_declared_field_what_lies_below_it_and_every_room_are_held(self):
        note = set()
        for _key, row in Asked({"rooms": {"a": {"land": {"rock": {"hue": 1}}}}}, note)["rooms"].items():
            dict(row["land"]["rock"])
        self.assertEqual([path for path in note if not held(path, ("rooms.*.land",))], [])


SOLVE_ROWS_PICKS_UP_AND_SEA_CLIFFS_THROWS_AWAY = ("rooms.*.elevation", "rooms.*.waterfall")


class Readers(unittest.TestCase):
    """No reader of a declared part asks its layer for a field the part does not hold: such a field could change and the step would sleep.
    Every layer also has a BARE row, so that a field a reader falls back to is asked for."""

    def setUp(self):
        self.note = {}
        self.docs = {}
        load = json.load
        self.patch(json, "load", lambda handle, **more: self.layer(name) if (name := os.path.basename(getattr(handle, "name", ""))) in self.docs else load(handle, **more))
        self.patch(hand_layers, "read", lambda path: self.layer(os.path.basename(hand_layers.path_of(path) if path in hand_layers.LAYERS else path)))

    def patch(self, owner, name, value):
        patch = mock.patch.object(owner, name, value)
        patch.start()
        self.addCleanup(patch.stop)

    def layer(self, name):
        return Asked(self.docs[name], self.note.setdefault(name, set())) if name in self.docs else {}

    def map_of(self, rooms):
        """The map the readers see: `rooms` {number: a room of room_reading.load()}, the key of each `k<number>`."""
        self.patch(room_reading, "load", lambda *_map: rooms)
        self.patch(room_reading, "by_key", lambda _rooms: ({n: "k%d" % n for n in rooms}, {"k%d" % n: n for n in rooms}))
        self.patch(mapxml, "rooms_of", lambda *_map: [SimpleNamespace(id=str(n), x=n, y=0, z=0, terrain=m["terrain"], name=m["name"], area=m["area"], desc=m["desc"],
                                                                      loadflags=()) for n, m in rooms.items()])

    def assert_held(self, *tags, besides=()):
        self.assertEqual(set(self.note), set(self.docs), "a made-up layer no reader opened")
        for tag in tags:
            for layer, asked in self.note.items():
                loose = sorted(".".join(path) for path in asked if not held(path, (*fields_of(tag, layer), *besides)))
                self.assertEqual(loose, [], "step %s takes these of %s, which no part it declares holds (bake_inputs.FIELD_PARTS)" % (tag, layer))

    def test_the_sea_cliffs(self):
        rows = {"k1": {"side_kinds": {"west": {"kind": "sea_edge", "cliff": True, "quote": "q"}, "east": {"quote": "q"}},
                       "elevation": {"up": 1}, "waterfall": {"side": "west"}, "sky": "s"}, "k2": BARE}
        self.docs = {"readings.json": {"rooms": rows}, "readings_sides.json": {"rooms": rows}}
        self.map_of({1: room("FIELD")})
        solve_rows, asked = hand_layers.solve_rows, set()
        self.patch(hand_layers, "solve_rows", lambda path: Asked(solve_rows(path), asked, ("rooms",)))
        self.assertEqual(side_hand.sea_cliffs("map", "overlays"), {("1", "west")})
        self.assert_held("7s", besides=SOLVE_ROWS_PICKS_UP_AND_SEA_CLIFFS_THROWS_AWAY)
        self.note = {layer: asked for layer in self.docs}
        self.assert_held("7s")

    def test_the_towns_stated_edges(self):
        self.docs = {"regions.json": REGIONS}
        self.map_of({1: room("CITY")})
        self.assertEqual(side_city.town_edges("map", hand_layer_files.OVERLAYS), ({"1": "A"}, {"A": "hedge"}))
        self.assert_held("7s")

    def test_the_world_of_the_coarse_plan(self):
        self.docs = {"regions.json": REGIONS}
        self.map_of({1: room("FIELD")})
        self.patch(sky, "stamp", lambda _rooms: {})
        self.patch(plan_world, "massif_rooms", lambda _overlays: [])
        self.patch(plan_world.desolation, "record", lambda _map: ({}, {}))
        self.patch(plan_world.landform_field, "load", lambda _land: None)
        self.patch(plan_world.landform_field, "hill_rooms", lambda _field: set())
        world = plan_world.load_world("map", {"1": 0.0}, hand_layer_files.OVERLAYS, None, "land")
        self.assertEqual((world["rooms"]["1"]["region"], dict(world["filler"]["r"]), world["biomes"]), ("r", {"kind": "k"}, {"r": "b", "s": "", "t": ""}))
        self.assert_held("7s")

    def test_the_desolation_record(self):
        self.docs = {"readings_materials.json": {"rooms": {"k1": {"materials": dict(MATERIALS, state="ruined"), "quote": "q"}, "k2": BARE}}}
        self.map_of({1: room("FIELD")})
        self.patch(cover_stage, "load_readings", lambda *_path: {})
        records, _census = desolation._record(desolation.input_files("map"))
        self.assertEqual((records["1"]["state"], records["1"]["basis"]), ("ruined", "materials"))
        self.assert_held("7s", "7c")

    def test_the_roads(self):
        self.docs = {"readings_materials.json": {"rooms": {"k1": {"materials": dict(MATERIALS, culture="dwarven")}, "k2": {"materials": MATERIALS}, "k3": {"materials": BARE}, "k4": BARE}}}
        self.map_of({1: room("CITY"), 2: room("ROAD"), 3: room("ROAD"), 4: room("CITY")})
        self.patch(road_surfaces, "recorded_streets", lambda *_path: {"1": "flags", "4": "flags"})
        self.patch(road_surfaces, "load_stored", lambda *_path: {})
        rooms = room_reading.load("map")
        roads, census = road_surfaces.run(rooms, room_reading.by_key(rooms)[0], {str(n): {"core": True} for n in rooms}, {}, lambda _room: "A")
        self.assertEqual(census["basis"], {"street": 2, "floor": 1, "terrain": 1})
        self.assertEqual((roads["1"][0], roads["2"][:2]), (road_surfaces.STREET_SURFACES["dwarven"], ("cobbles", "worn")))
        self.assert_held("7c")

    def test_a_cave_s_ceiling_and_hall(self):
        names = {"1": {"server": "11"}, "2": {"server": "12"}, "3": {"server": "13"}, "4": {"server": "14"}}
        one, two, three, four = (keys.room_key(n, row["server"]) for n, row in names.items())
        self.docs = {"readings_ceilings.json": {"rooms": {one: {"ceiling_unseen": True, "quote": "q"}, two: {"ceiling_rise": 2.5, "quote": "q"}, four: BARE}},
                     "places_envelopes.json": {"rooms": {three: {"envelope": {"place": "hall", "reach": 4.0, "sides": {}}, "ceiling_unseen": True, "quote": "q"}, four: BARE}}}
        rooms = {k: SimpleNamespace(id=k, unseen=False, ceiling=0.0, hall="", reach={}, west=10.0 * int(k), south=0.0, width=1.0, height=1.0, storey=0) for k in names}
        space.fill(SimpleNamespace(rooms=rooms), names, {})
        self.assertEqual((rooms["1"].unseen, rooms["2"].ceiling, rooms["3"].hall, rooms["3"].unseen), (True, -2.5, "hall", True))
        self.assert_held("7k")

    def test_a_shaft_that_shows_what_lies_below(self):
        self.docs = {"layout_hand.json": {"spaces": {"chasm": {"below": "shown", "note": "n"}, "cellar": {"note": "n"}}, "rooms": {"a": {}}}}
        self.assertEqual(cave_rooms.open_shafts(), {"chasm"})
        self.assert_held("7k")

    def test_the_far_view_s_land_and_colours(self):
        self.docs = {"regions.json": REGIONS}
        overlay = self.layer("regions.json")
        rooms = land_inputs.world_rooms({"_world_cells": {(0, 0, 0): ["1"], (1, 0, 0): ["2"], (2, 0, 0): ["3"], (3, 0, 0): ["4"]}},
                                        {1: room("FIELD"), 2: room("FIELD"), 3: room("FIELD", "B"), 4: room("FIELD", "C")}, {1: "none", 2: "k", 3: "bare"}, overlay)
        self.assertEqual([dict(row["land"]) for row in rooms], [{"hills": 1, "strata_dip": 2}, {"hills": 3, "strata_dip": 2, "rock": "#405060"}, {}, {}])
        self.assertNotEqual(land_inputs.palette(overlay), land_inputs.palette({}))
        self.assertFalse(land_inputs.rock_said([], [{"area": "A"}], [], overlay))
        self.assert_held("8f")


def room(terrain, area="A"):
    return {"terrain": terrain, "name": "a room", "desc": "", "area": area, "exs": {}, "xf": {}, "load": ()}


BARE = {"quote": "q"}
MATERIALS = {"state": "worn", "culture": "mannish", "floor": "cobbles", "wall": "brick", "how": {"floor": "stated", "wall": "guess"}}
REGIONS = {"terrain": {"FIELD": {"ground_color": "#102030", "note": "n"}, "SHALLOW": {"ground_color": "#203040"}, "BRUSH": BARE},
           "regions": {"r": {"land": {"hills": 1}, "biome": "b", "filler": {"kind": "k"}, "note": "n"}, "s": {"land": {"hills": 3}}, "t": BARE},
           "areas": {"A": {"region": "r", "town_edge": "hedge", "land": {"strata_dip": 2}, "note": "n"}, "B": BARE, "C": {"region": "t"}},
           "rooms": {"k": {"region": "s", "land": {"rock": "#405060"}, "note": "n"}, "bare": BARE}}


if __name__ == "__main__":
    unittest.main()
