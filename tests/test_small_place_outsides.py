# reads: world
from __future__ import annotations

import gzip
import json
import os
import sys
import unittest
from collections import defaultdict
from dataclasses import replace
from pathlib import Path
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.planes import building_size
from bake.room_rules import model_doors
from bake.room_rules.room_facts import words as room_words
from bake.room_rules.side_records import house_type, kit_house
from bake.shared import map_seed, outer_crowns, paths
from bake.ways import way_records
from tools.house_lab import burnt, homes, outer_homes, plain_houses


def read_json(*parts: str) -> dict:
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return json.load(handle)


DWELLINGS = {"farmhouse", "cottage", "cabin", "hut"}
COTTAGE_USES = {"house", "cottage", "shop"}
OTHER_KINDS = ("mume:10277334", "mume:10332264", "mume:14293873", "mume:11281330", "mume:5070791", "mume:11088531")
TAKEN_FOR_HOLES = ("mume:14304629", "mume:8349165")
BUILT_BY_THE_WORDS_OUTSIDE = {"mume:9010334": ("mume:6232148", "hobbits do not live in holes")}
DRAWN_OUTSIDE_BY_ITS_OWN_PLAN = {"mume:14431154": "space:house-12198", "mume:5508354": "space:house-13150", "mume:8777954": "space:house-11288"}
DRAWN_OUTSIDE_WITH_ITS_DOOR = {"mume:16655318": "space:house-2410", "mume:5028714": "space:dilapidated-hut"}
DRAWN_BY_ITS_CENSUS_ROW = tuple(f"mume:{number}" for number in (
    10286269, 11188162, 11646226, 12087566, 1354132, 14224467, 15236627, 15523237, 16285561, 2077514, 312477, 3560314, 4934551, 5815823, 8377938, 8925077, 9249556, 9871123))
NEIGHBOURS = (("mume:3476445", "mume:10825691", "mume:1456144"), ("mume:1690896", "mume:9010334"))


def is_worn(words: list[tuple[str, str]], read: list[str]) -> bool:
    return bool(set(read) & set(kit_house.kinds()["old_states"])) or any(kit_house.old_named(name) or kit_house.falling_named(name, text) for name, text in words)


def says(vocabulary: str, words: list[tuple[str, str]]) -> bool:
    return any(room_words.rx(vocabulary).search(part.lower()) for each in words for part in each)


def hobbit_misfits(keys: list[str], words: list[tuple[str, str]], read: list[str], areas: set[str], terrains: set[str]) -> list[str]:
    said, hole = house_type.type_of(words, keys=keys), says("smial.HOLE_WORDS", words)
    taken_for_a_hole = not hole and not says("smial.HOUSE_WORDS", words) and not set(keys) <= set(BUILT_BY_THE_WORDS_OUTSIDE)
    found = {"a hobbit house outside the Shire": areas != {"the Shire"}, "a built house where the words say a hole": hole,
             "a built house where no word keeps the room from being a hole": taken_for_a_hole,
             f"a cottage where the words say {said.type}": said.type not in COTTAGE_USES, "a house over a room with no roof": terrains != {"INDOORS"},
             "a kept house where the words say it is not": is_worn(words, read)}
    return [why for why, wrong in found.items() if wrong]


def misfits(design: kit_house.Design, keys: list[str], words: list[tuple[str, str]], read: list[str]) -> list[str]:
    said = house_type.type_of(words, keys=keys)
    fitting = DWELLINGS if said.type == "house" else {house_type.kind_of(said)}
    if "ruined" in read:
        fitting = fitting | {"ruin"}
    if any(kit_house.says(text.lower(), kit_house.kinds()["said_kinds"].get(design.kind, [])) for _, text in words):
        fitting = fitting | {design.kind}
    wrong = [] if design.kind in fitting else [f"a {design.kind} where the words say {said.word}"]
    return [*wrong, "a kept house where the words say it is not"] if design.state == "kept" and is_worn(words, read) else wrong


class CensusKitHouses(unittest.TestCase):
    def setUp(self) -> None:
        self.rooms = read_json("data", "overlays", "house_census.json")["rooms"]
        self.named = {key: row["house_model"] for key, row in self.rooms.items() if str(row.get("house_model", "")).startswith(model_doors.PLANS)}
        self.assertTrue(self.named)

    def test_every_kit_house_the_census_names_is_built_measured_and_declared(self) -> None:
        declared = set(read_json("bake", "folders.json")["steps"]["layout_rooms"]["rows"]["layout_rooms"]["data"])
        for key, model in self.named.items():
            with self.subTest(room=key):
                path = model.removeprefix("res://")
                plan = read_json(path)
                self.assertEqual(model_doors.standing_house(model), {k: plan[k] for k in ("size", "faces", "doorways")})
                self.assertIn("front", plan["doorways"])
                self.assertIn(path, declared)

    def test_the_rooms_of_one_building_name_one_house_and_no_hand_line_names_another(self) -> None:
        hand = read_json("data", "overlays", "layout_hand.json")["rooms"]
        buildings = defaultdict(set)
        for key, row in self.rooms.items():
            buildings[(row.get("house_in_place") or {}).get("with", key)].add(row.get("house_model", ""))
        for key, model in self.named.items():
            with self.subTest(room=key):
                self.assertEqual(buildings[self.rooms[key]["house_in_place"]["with"]], {model})
                self.assertIn((hand.get(key) or {}).get("house_model", model), ("", model))

    def test_a_house_of_several_rooms_has_a_part_for_each(self) -> None:
        sizes = defaultdict(int)
        for row in self.rooms.values():
            sizes[(row.get("house_in_place") or {}).get("with", "")] += 1
        for key, model in self.named.items():
            with self.subTest(room=key):
                parts = 1 if model.startswith(model_doors.HOBBIT) else len(kit_house.Design.read(os.path.basename(model).removesuffix(".json")).cells)
                self.assertEqual(parts, sizes[self.rooms[key]["house_in_place"]["with"]])


class KitHousesByTheirWords(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.map = {room.key: room for room in map_seed.read_cached(paths.map_path()).rooms}
        cls.readings = read_json("data", "overlays", "readings_materials.json")["rooms"]

    def misfits(self, model: str, keys: list[str]) -> list[str]:
        words = [(self.map[key].first("name", ""), self.map[key].first("description", "")) for key in keys]
        read = [((self.readings.get(key) or {}).get("materials") or {}).get("state", "") for key in keys]
        if model.startswith(model_doors.HOBBIT):
            return hobbit_misfits(keys, words, read, *({self.map[key].first(field, "") for key in keys} for field in ("area", "terrain")))
        return misfits(kit_house.Design.read(os.path.basename(model).removesuffix(".json")), keys, words, read)

    def test_every_kit_house_the_census_names_fits_its_rooms_words(self) -> None:
        buildings = defaultdict(lambda: ([], set()))
        for key, row in read_json("data", "overlays", "house_census.json")["rooms"].items():
            keys, models = buildings[(row.get("house_in_place") or {}).get("with", key)]
            keys.append(key)
            models.add(str(row.get("house_model", "")))
        named = [(keys, model) for keys, models in buildings.values() for model in models if model.startswith(model_doors.PLANS)]
        self.assertTrue(named)
        for keys, model in named:
            with self.subTest(rooms=keys):
                self.assertEqual(self.misfits(model, keys), [])

    def test_a_house_of_another_kind_or_a_kept_house_for_a_ruined_word_is_named(self) -> None:
        stables, old_barn, hut, stone_farmhouse = "mume:14232660", "mume:7752983", "mume:10073935", "mume:9587575"
        for design, key, count in (("byre-plank-old-0.0.front", stables, 1), ("barn-plank-old-0.0.front", stables, 0),
                                   ("barn-plank-kept-0.0.front", old_barn, 1), ("barn-plank-ramshackle-0.0.front", old_barn, 0),
                                   ("barn-plank-old-0.0.front", hut, 1), ("farmhouse-stone-kept-0.0.front", stone_farmhouse, 0)):
            with self.subTest(design=design, room=key):
                self.assertEqual(len(self.misfits(f"{kit_house.FOLDER}{design}.json", [key])), count)

    def hobbit_faults(self, key: str) -> list[str]:
        return self.misfits(f"{model_doors.HOBBIT}stone-cottage.json", [key])

    def test_a_hobbit_house_stands_in_the_shire_where_no_word_says_a_hole_or_a_ruin(self) -> None:
        shop, large_smial, old_barn = "mume:2606476", "mume:6081244", "mume:7752983"
        self.assertEqual(self.hobbit_faults(shop), [])
        self.assertIn("a built house where the words say a hole", self.hobbit_faults(large_smial))
        self.assertLessEqual({"a hobbit house outside the Shire", "a kept house where the words say it is not"}, set(self.hobbit_faults(old_barn)))

    def test_a_hobbit_cottage_stands_for_no_building_of_another_kind_and_no_open_ground(self) -> None:
        for room in OTHER_KINDS:
            with self.subTest(room=room):
                self.assertTrue([why for why in self.hobbit_faults(room) if why.startswith("a cottage where")])
        roads = [key for key, room in self.map.items() if room.first("area", "") == "the Shire" and room.first("terrain", "") != "INDOORS"]
        self.assertTrue(roads)
        self.assertEqual([key for key in roads if "a house over a room with no roof" not in self.hobbit_faults(key)], [])

    def test_a_room_the_world_takes_for_a_hole_needs_words_outside_that_say_a_built_house(self) -> None:
        for room in TAKEN_FOR_HOLES:
            with self.subTest(room=room):
                self.assertIn("a built house where no word keeps the room from being a hole", self.hobbit_faults(room))
        for key, (outside, said) in BUILT_BY_THE_WORDS_OUTSIDE.items():
            with self.subTest(room=key):
                self.assertEqual(self.hobbit_faults(key), [])
                self.assertIn(said, " ".join(self.map[outside].first("description", "").lower().split()))
                self.assertIn(str(self.map[outside].id), [to for way in self.map[key].exits for to in way.to])

    def test_neighbours_in_a_village_of_the_shire_are_not_one_cottage_twice(self) -> None:
        rooms = read_json("data", "overlays", "house_census.json")["rooms"]
        for keys in NEIGHBOURS:
            with self.subTest(rooms=keys):
                models = [rooms[key]["house_model"] for key in keys]
                self.assertTrue(all(model.startswith(model_doors.HOBBIT) for model in models))
                self.assertEqual(len(set(models)), len(keys))

    def test_the_census_names_no_house_whose_rooms_the_hand_sized_to_its_plan(self) -> None:
        sized = {row["house_model"] for row in read_json("tools", "house_lab", "hobbit_rows.json")["rows"]["rooms"].values()}
        census = {row.get("house_model", "") for row in read_json("data", "overlays", "house_census.json")["rooms"].values()}
        self.assertTrue(sized)
        self.assertEqual(sized & census, set())


class NamedOuterHomes(unittest.TestCase):
    def test_a_place_named_without_a_world_is_a_place(self) -> None:
        place = outer_homes.OPEN_HOMES[0][0]
        with mock.patch.object(outer_homes, "build_outer_homes", side_effect=InterruptedError) as built:
            for given, world in (([place], outer_homes.ROOT), (["--world", "elsewhere", place], Path("elsewhere"))):
                with self.subTest(given=given), self.assertRaises(InterruptedError):
                    outer_homes.main(given)
                built.assert_called_with(world, frozenset({place}))

    def test_a_named_build_keeps_the_stored_plan_of_every_other_place(self) -> None:
        first, second, third = (space for space, _, _ in outer_homes.OPEN_HOMES[:3])
        merged = outer_homes.with_stored({"schema": "s", "spaces": {second: "new"}}, {"schema": "s", "spaces": {third: "kept", second: "old", first: "kept"}})
        self.assertEqual(list(merged["spaces"].items()), [(first, "kept"), (second, "new"), (third, "kept")])

    def test_a_place_no_table_lists_is_refused(self) -> None:
        with mock.patch.object(outer_homes, "OPEN_HOMES", ()), self.assertRaises(ValueError):
            outer_homes.build_outer_homes(None, frozenset({outer_homes.OPERABLE_HOMES[0][0], "space:nowhere"}))

    def test_a_wear_a_table_gives_a_place_is_in_its_stored_plan(self) -> None:
        stored = json.loads(outer_homes.OUT_PATH.read_text(encoding="utf-8"))["spaces"]
        for space, _, overrides in outer_homes.OPEN_HOMES + outer_homes.OPERABLE_HOMES:
            self.assertLessEqual(set(overrides.get("wear", ())), set(stored[space]["look"]["wear"]), space)

    def test_every_listed_place_has_a_stored_plan_and_stands_in_one_table(self) -> None:
        listed = [space for space, _, _ in outer_homes.OPEN_HOMES + outer_homes.OPERABLE_HOMES]
        self.assertEqual(len(listed), len(set(listed)))
        self.assertEqual(set(read_json("data", "house_kit", "outer", "homes.json")["spaces"]), set(listed))

    def test_the_words_of_a_place_give_its_windows_and_its_paint(self) -> None:
        spaces = read_json("data", "house_kit", "outer", "homes.json")["spaces"]
        self.assertEqual([piece["part"] for piece in spaces["space:house-113693"]["placements"]].count("window_pane"), 1)
        self.assertFalse([piece["key"] for piece in spaces["space:flimsy-hut"]["placements"] if "/window/" in piece["key"]])
        self.assertEqual(spaces["space:house-11289"]["look"]["paint"], homes.said(homes.table()["said_paint"], "large red barn"))

    def test_the_door_leaf_of_every_home_that_shuts_is_no_larger_than_its_doorway(self) -> None:
        spaces = read_json("data", "house_kit", "outer", "homes.json")["spaces"]
        for space, _, _ in outer_homes.OPERABLE_HOMES:
            with self.subTest(space):
                leaf, = [piece for piece in spaces[space]["placements"] if piece["part"] == "door_leaf"]
                self.assertTrue(all(part <= whole for part, whole in zip(leaf["size"][:2], spaces[space]["way_opening"], strict=True)))

    def test_every_stored_plan_is_what_its_look_lays(self) -> None:
        windows = {space: overrides.get("door_window") for space, _, overrides in outer_homes.OPERABLE_HOMES}
        for space, held in read_json("data", "house_kit", "outer", "homes.json")["spaces"].items():
            with self.subTest(space):
                laid = json.loads(json.dumps(homes.laid(homes.Look.from_saved(held["look"]), held["look"]["seed"], held["door_side"])))
                laid = outer_homes.with_door_window(laid, windows.get(space))
                if held["leaf_kind"] == "none":
                    laid["placements"] = [piece for piece in laid["placements"] if piece["part"] != "door_leaf"]
                self.assertEqual(laid, {name: held[name] for name in laid})


class SeveralWays(unittest.TestCase):
    def rows(self, *ways: tuple[str, str, bool, str]) -> dict:
        return {key: {"drawer": "model:space:x", "leaf": {"kind": leaf},
                      "faces": {"in": {"room": "1", "exit": "out", "dir": way, "far": far, **({"secret": True} if secret else {})}, "out": {"room": far, "dir": way}}}
                for way, (key, far, secret, leaf) in zip(("north", "south"), ways, strict=False)}

    def entries(self, rows: dict, front: str) -> tuple[str, int]:
        (key, _, _), further = outer_homes._entries("space:x", ["1"], rows, front)
        return key, len(further)

    def test_one_way_is_the_front_whatever_the_record_shows(self) -> None:
        self.assertEqual(self.entries(self.rows(("a", "2", True, "kit")), "9"), ("a", 0))

    def test_of_two_ways_the_front_is_the_one_to_the_front_room_and_the_other_is_a_doorway(self) -> None:
        rows = self.rows(("a", "2", False, "none"), ("b", "3", False, "none"))
        self.assertEqual([self.entries(rows, front) for front in ("2", "3")], [("a", 1), ("b", 1)])

    def test_a_hidden_way_gets_no_doorway(self) -> None:
        self.assertEqual(self.entries(self.rows(("a", "2", False, "none"), ("b", "3", True, "none")), "2"), ("a", 0))

    def test_a_front_way_that_gets_no_door_is_still_the_front(self) -> None:
        rows = self.rows(("a", "2", False, "none"), ("b", "3", False, "none"))
        rows["a"]["faces"]["in"] |= {"secret": True, "covered": True}
        with self.assertRaises(ValueError):
            outer_homes._entries("space:x", ["1"], rows, "2")
        (key, _, _), further = outer_homes._entries("space:x", ["1"], rows, "2", ("north",))
        self.assertEqual((key, len(further)), ("a", 1))

    def test_a_further_way_with_a_door_of_its_own_is_refused(self) -> None:
        with self.assertRaises(ValueError):
            self.entries(self.rows(("a", "2", False, "kit"), ("b", "3", False, "kit")), "2")

    def look(self, front: str, **given: object) -> homes.Look:
        return homes.Look("cabin", 7.8, 4.8, 2.5, front, "home", 0.6, "log", "", "6e5644", "5f7358", "", ("gable", "gable"), False, False, "", "", ("back", "left", "right"), **given)

    def test_a_doorway_stands_on_the_side_its_way_leaves_by(self) -> None:
        for front, half_along, deep in (("long", 3.9, 4.8), ("end", 2.4, 7.8)):
            look = self.look(front)
            for word, axis, value in (("left", 0, -half_along - look.shift), ("right", 0, half_along - look.shift), ("back", 1, -deep)):
                with self.subTest(front=front, word=word):
                    spot = homes.doorway_spot(look, word, 0.4)
                    self.assertAlmostEqual(spot[axis], value)
                    self.assertEqual(homes.doorway_at(look, word, *spot), 0.4)

    def test_a_further_doorway_is_a_frame_and_a_dark_hall_without_a_leaf(self) -> None:
        plain = homes.laid(self.look("long"), "space:x", "south")
        two = homes.laid(self.look("long", doorways=(("right", 0.4),)), "space:x", "south")
        parts = [piece["part"] for piece in two["placements"] if "/doorway/right/" in piece["key"]]
        self.assertEqual(sorted(parts), ["home_dark"] * 5 + ["home_door_frame"])
        self.assertEqual([piece["part"] for piece in two["placements"]].count("door_leaf"), 1)
        self.assertNotIn("doorways", plain["look"])
        self.assertEqual(homes.Look.from_saved(json.loads(json.dumps(two["look"]))).doorways, (("right", 0.4),))

    def test_a_side_with_a_way_cannot_fall(self) -> None:
        whole = replace(self.look("long", wear=("fallen:back",)), kind="cottage", depth=6.4)
        self.assertTrue([piece for piece in homes.laid(whole, "space:x", "south")["placements"] if "/fallen/" in piece["key"]])
        for way in ({"doorways": (("back", 0.4),)}, {"extra_doors": ("back",)}):
            with self.subTest(way=way), self.assertRaisesRegex(ValueError, "cannot fall"):
                homes.laid(replace(whole, **way), "space:x", "south")


def hidden_covered_outside(row: dict, inner: dict) -> bool:
    outer = next(face for face in row["faces"].values() if face["room"] == inner["far"])
    return bool(outer.get("secret") and outer.get("covered"))


def listed_outer_homes() -> dict:
    return {space: overrides for space, _, overrides in outer_homes.OPEN_HOMES + outer_homes.OPERABLE_HOMES}


def twice_drawn(inside: dict, rows: dict, numbers: dict, plots: dict, baked: dict) -> dict:
    """The framed rooms whose census model would stand beside their own house. A home on a plot of its own (land_plots.json) keeps its census row as the stamp on the land: only where the plot names this room and replaces this very model, and the baked room has none."""
    def stamp(key: str, space: str) -> bool:
        plot = plots.get(space, {})
        return plot.get("room") == numbers[key] and rows[key]["house_model"] in plot["replaces"] and baked[numbers[key]].get("house_model") == ""
    return {key: space for key, space in inside.items() if not stamp(key, space)}


class PlacesSeenFromOutside(unittest.TestCase):
    def baked(self, name: str) -> str:
        path = os.path.join(ROOT, "data", "world", name)
        if not os.path.isfile(path):
            self.skipTest("no baked world")
        return path

    def framed(self) -> dict:
        with gzip.open(self.baked("edges.json.gz"), "rt", encoding="utf-8") as handle:
            return {room: space for space, frame in json.load(handle)["frames"].items() for room in frame["rooms"]}

    def numbers(self) -> dict:
        return {room.key: str(room.id) for room in map_seed.read_cached(paths.map_path()).rooms}

    def test_a_place_drawn_inside_an_instance_has_a_house_of_its_own_outside(self) -> None:
        stored = read_json("data", "house_kit", "outer", "homes.json")["spaces"]
        for room, space in (DRAWN_OUTSIDE_BY_ITS_OWN_PLAN | DRAWN_OUTSIDE_WITH_ITS_DOOR).items():
            with self.subTest(room):
                self.assertIn(space, stored)
                self.assertIn("door_foot", stored[space])

    def test_no_census_row_gives_a_house_plan_to_a_room_the_outside_does_not_draw(self) -> None:
        framed, numbers = self.framed(), self.numbers()
        rows = read_json("data", "overlays", "house_census.json")["rooms"]
        inside = {key: framed[numbers[key]] for key, row in rows.items()
                  if str(row.get("house_model", "")).startswith("res://data/house_kit/plain/") and numbers.get(key) in framed}
        with gzip.open(self.baked("rooms.json.gz"), "rt", encoding="utf-8") as handle:
            baked = json.load(handle)["rooms"]
        self.assertEqual(twice_drawn(inside, rows, numbers, outer_crowns.land_plots(), baked), {})

    def test_a_census_model_is_a_land_stamp_only_where_its_plot_replaces_it_and_the_bake_dropped_it(self) -> None:
        rows, numbers = {"mume:1": {"house_model": "old.json"}}, {"mume:1": "7"}
        plots, inside = {"space:hut": {"room": "7", "replaces": ["old.json"]}}, {"mume:1": "space:hut"}
        self.assertEqual(twice_drawn(inside, rows, numbers, plots, {"7": {"house_model": ""}}), {})
        for name, wrong_plots, baked in (("still drawn in the bake", plots, {"7": {"house_model": "old.json"}}), ("the bake says nothing of it", plots, {"7": {}}),
                                         ("no plot", {}, {"7": {"house_model": ""}}), ("another model", {"space:hut": {"room": "7", "replaces": ["new.json"]}}, {"7": {"house_model": ""}}),
                                         ("another room", {"space:hut": {"room": "8", "replaces": ["old.json"]}}, {"7": {"house_model": ""}})):
            with self.subTest(name):
                self.assertEqual(twice_drawn(inside, rows, numbers, wrong_plots, baked), inside)

    def test_a_place_in_the_open_is_drawn_by_a_stored_plan_of_its_census_row(self) -> None:
        rows = read_json("data", "overlays", "house_census.json")["rooms"]
        registered = read_json("data", "model_doors.json")["models"]
        for room in DRAWN_BY_ITS_CENSUS_ROW:
            with self.subTest(room):
                model = rows[room]["house_model"]
                self.assertIn(model, registered)
                self.assertTrue(os.path.isfile(os.path.join(ROOT, model.removeprefix("res://"))))

    def test_a_hidden_covered_way_shows_no_door_and_an_open_way_shows_one(self) -> None:
        sides = way_records.read_sides(self.baked(way_records.NAME))
        framed, numbers = self.framed(), self.numbers()
        stored = read_json("data", "house_kit", "outer", "homes.json")["spaces"]
        own = DRAWN_OUTSIDE_BY_ITS_OWN_PLAN | DRAWN_OUTSIDE_WITH_ITS_DOOR
        places = {room: {inside for inside, held in framed.items() if held == space} for room, space in own.items()}
        places |= {room: {numbers[room]} for room in DRAWN_BY_ITS_CENSUS_ROW}
        hidden_places = 0
        for room, members in places.items():
            with self.subTest(room):
                ways = {}
                for row in sides.values():
                    for face in row["faces"].values():
                        if face["room"] in members and face.get("far") not in members and face.get("exit") and face["dir"] in homes.COMPASS:
                            ways[face["dir"]] = hidden_covered_outside(row, face)
                if room in DRAWN_BY_ITS_CENSUS_ROW:
                    self.assertNotIn(True, ways.values())
                    continue
                plan = stored[own[room]]
                look, front = homes.Look.from_saved(plan["look"]), plan["door_side"]
                doorways = {side for side, _ in look.doorways} | set(look.extra_doors)
                parts = [piece["part"] for piece in plan["placements"]]
                for direction, hidden in ways.items():
                    if direction != front:
                        self.assertEqual(homes.compass_to_local(direction, front) in doorways, not hidden, direction)
                if ways.get(front):
                    hidden_places += 1
                    panes = [piece["key"] for piece in plan["placements"] if piece["part"] == "window_pane"]
                    lit = {tag.partition(":")[2] for tag in look.wear if tag.startswith("open_window:")}
                    self.assertEqual(len(panes), len(lit))
                    self.assertFalse(lit & {homes.compass_to_local(d, front) for d, hidden in ways.items() if hidden})
                    self.assertEqual(parts.count("home_door_frame"), len(doorways) + 1)
        self.assertGreater(hidden_places, 0)

    def test_a_closeable_front_has_one_leaf_and_a_shut_state_without_any_of_its_door(self) -> None:
        sides = way_records.read_sides(self.baked(way_records.NAME))
        stored = read_json("data", "house_kit", "outer", "homes.json")["spaces"]
        outsides = read_json("data", "house_kit", "whole_houses.json")["outsides"]
        seen = 0
        for key, row in sides.items():
            space = str(row.get("drawer", "")).removeprefix("model:")
            if space not in stored or (row.get("leaf") or {}).get("kind", "none") == "none":
                continue
            plan = stored[space]
            inner = next(face for face in row["faces"].values() if face["frame"] == space)
            whole = read_json("data", "house_kit", "whole_outside", f"{outsides[space]}.json") if space in outsides else {}
            for name, drawn in (("home", plan), ("whole", whole)):
                if not drawn:
                    continue
                with self.subTest(way=key, drawn=name):
                    leaves = [piece for piece in drawn["placements"] if piece["part"] == "door_leaf"]
                    self.assertEqual(len(leaves), 1)
                    self.assertEqual((plan["way"], plan["door_side"]), (key, inner["dir"]))
                    self.assertEqual(leaves[0]["yaw"], homes.FACING[inner["dir"]])
                    if not hidden_covered_outside(row, inner):
                        continue
                    seen += 1
                    twins = drawn.get("shut", [])
                    self.assertEqual([twin["way"] for twin in twins if "way" in twin], [[inner["room"], inner["dir"]]])
                    homes_shut = {twin["key"].rpartition("/")[0] for twin in twins if "way" in twin}
                    dropped = {piece for twin in twins for piece in twin.get("drops", [])}
                    shut = [piece for piece in drawn["placements"] if piece["key"] not in dropped
                            and not any(piece["key"].startswith(f"{home}/") for home in homes_shut)] + twins
                    frames = [piece["key"] for piece in shut if piece["part"].endswith("door_frame") and piece["yaw"] == leaves[0]["yaw"]]
                    hung = [piece["key"] for piece in shut if piece["part"] == "door_leaf" or "/door/hall/" in piece["key"]]
                    self.assertEqual(frames + hung, [])
        self.assertGreater(seen, 0)

    def test_a_home_whose_row_says_nothing_of_doors_is_built_as_stored_whatever_its_ways_hide(self) -> None:
        sides = way_records.read_sides(self.baked(way_records.NAME))
        stored = read_json("data", "house_kit", "outer", "homes.json")["spaces"]
        hiding = {row["drawer"].removeprefix("model:") for row in sides.values() if str(row.get("drawer", "")).startswith("model:")
                  for face in row["faces"].values() if face.get("secret") and face.get("covered")}
        unsaid = frozenset(space for space, overrides in listed_outer_homes().items() if space in hiding and "no_door" not in overrides)
        self.assertTrue(unsaid)
        built = outer_homes.build_outer_homes(Path(ROOT), unsaid)["spaces"]
        for space in sorted(unsaid):
            with self.subTest(space):
                self.assertEqual(json.dumps(built[space]["placements"]), json.dumps(stored[space]["placements"]))


class OpenShedTest(unittest.TestCase):
    def test_a_shed_open_on_one_side_keeps_the_other_walls_and_both_gables(self) -> None:
        rows = plain_houses.built("shed-plank-old-0.0.airy.front_open")["placements"]
        keys = {row["key"].rsplit("/", 1)[0] for row in rows}
        self.assertEqual({key for key in keys if key.startswith("board/")}, {"board/north", "board/east", "board/west"})
        self.assertLessEqual({"gable/east/back", "gable/west/back"}, keys)
        self.assertFalse({key for key in keys if key.startswith(("door/", "leaf/", "inner"))})

class HearthTest(unittest.TestCase):
    def test_a_hut_whose_design_names_a_hearth_has_a_chimney_and_no_other_hut_has(self) -> None:
        for name, has in (("hut-plank-kept-0.0.hearth.front", True), ("hut-plank-kept-0.0.front", False)):
            with self.subTest(design=name):
                self.assertEqual(any("chimney" in row["part"] for row in plain_houses.built(name)["placements"]), has)
                self.assertEqual(kit_house.Design.read(name).name, name)


class BurntHouseTest(unittest.TestCase):
    def test_a_burnt_wooden_house_keeps_only_stubs_posts_and_a_clear_door_frame(self) -> None:
        plan = plain_houses.built("ruin-plank-old-0.0.front_open")
        rows = {key: [row for row in plan["placements"] if row["key"].startswith(key)] for key in ("stub/", "frame/lintel", "heap/", "door/", "leaf/")}
        tops = [row["origin"][1] + row["size"][1] / 2 for row in rows["stub/"]]
        lintel = rows["frame/lintel"][0]
        self.assertLess(max(tops), lintel["origin"][1] - lintel["size"][1] / 2)
        self.assertGreater(max(tops) - min(tops), 1.0)
        self.assertTrue(rows["heap/"])
        self.assertFalse(rows["door/"] + rows["leaf/"])
        way = plan["faces"]["front"]["opening"]["width"] / 2
        self.assertFalse([row["key"] for row in rows["heap/"] if row["origin"][2] > lintel["origin"][2] - 2.5 and abs(row["origin"][0]) < way])

    def test_its_walls_stand_round_the_way_down_it_paints_no_other_and_it_is_drawn_unshrunk(self) -> None:
        plan = plain_houses.built("ruin-plank-old-0.0.front_open")
        rows = [row for row in plan["placements"] if row["shape"] != "anchor"]
        x0, z0, x1, z1 = burnt.CELLAR_WAY
        stubs = [at for row in rows if row["key"].startswith("stub/") for at in plain_houses.corners_of(row)]
        self.assertTrue(min(x for x, _, _ in stubs) < x0 and max(x for x, _, _ in stubs) > x1)
        inner = max(z for x, _, z in stubs if x0 <= x <= x1 and z < 0)
        self.assertLessEqual(inner, z0 + 0.01)
        self.assertFalse([row["key"] for row in rows if row["key"].startswith("cellar/")])
        for row in rows:
            if row["key"].startswith(("heap/", "rafter", "post", "rubble", "padstone")):
                held = plain_houses.corners_of(row)
                xs, zs = [at[0] for at in held], [at[2] for at in held]
                self.assertFalse(min(xs) < x1 and max(xs) > x0 and min(zs) < z1 - 0.01 and max(zs) > z0 + 0.01, row["key"])
        self.assertEqual(building_size.named_fit(16.0, 8.0, plan["size"]), 1.0)

    def test_the_way_down_it_is_built_round_is_the_one_the_world_bakes(self) -> None:
        path = os.path.join(ROOT, "data", "world", "ways.json.gz")
        if not os.path.isfile(path):
            self.skipTest("no baked world")
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            end = json.load(handle)["ends"]["113746"]["down"]
        east, north = end["at"][0], end["at"][1] * 0.5
        x0, south, x1, top = end["opening_off"]
        for got, held in zip((east + x0, -(north + top), east + x1, -(north + south)), burnt.CELLAR_WAY, strict=True):
            self.assertAlmostEqual(got, held, places=2)


if __name__ == "__main__":
    unittest.main()
