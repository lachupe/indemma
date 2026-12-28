from __future__ import annotations

import json
import os
import sys
import unittest
from collections import defaultdict
from pathlib import Path
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.room_rules import model_doors
from bake.room_rules.side_records import house_type, kit_house
from bake.shared import map_seed, paths
from tools.house_lab import homes, outer_homes


def read_json(*parts: str) -> dict:
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return json.load(handle)


DWELLINGS = {"farmhouse", "cottage", "cabin", "hut"}


def misfits(design: kit_house.Design, keys: list[str], words: list[tuple[str, str]], read: list[str]) -> list[str]:
    said = house_type.type_of(words, keys=keys)
    fitting = DWELLINGS if said.type == "house" else {house_type.kind_of(said)}
    if "ruined" in read:
        fitting = fitting | {"ruin"}
    wrong = [] if design.kind in fitting else [f"a {design.kind} where the words say {said.word}"]
    worn = set(read) & set(kit_house.kinds()["old_states"]) or any(kit_house.old_named(name) or kit_house.falling_named(name, text) for name, text in words)
    return [*wrong, "a kept house where the words say it is not"] if worn and design.state == "kept" else wrong


class CensusKitHouses(unittest.TestCase):
    def setUp(self) -> None:
        self.rooms = read_json("data", "overlays", "house_census.json")["rooms"]
        self.named = {key: row["house_model"] for key, row in self.rooms.items() if str(row.get("house_model", "")).startswith(kit_house.FOLDER)}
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
                design = kit_house.Design.read(os.path.basename(model).removesuffix(".json"))
                self.assertEqual(len(design.cells), sizes[self.rooms[key]["house_in_place"]["with"]])


class KitHousesByTheirWords(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.map = {room.key: room for room in map_seed.read_cached(paths.map_path()).rooms}
        cls.readings = read_json("data", "overlays", "readings_materials.json")["rooms"]

    def misfits(self, design: str, keys: list[str]) -> list[str]:
        words = [(self.map[key].first("name", ""), self.map[key].first("description", "")) for key in keys]
        read = [((self.readings.get(key) or {}).get("materials") or {}).get("state", "") for key in keys]
        return misfits(kit_house.Design.read(design), keys, words, read)

    def test_every_kit_house_the_census_names_fits_its_rooms_words(self) -> None:
        buildings = defaultdict(lambda: ([], set()))
        for key, row in read_json("data", "overlays", "house_census.json")["rooms"].items():
            keys, models = buildings[(row.get("house_in_place") or {}).get("with", key)]
            keys.append(key)
            models.add(str(row.get("house_model", "")))
        named = [(keys, model) for keys, models in buildings.values() for model in models if model.startswith(kit_house.FOLDER)]
        self.assertTrue(named)
        for keys, model in named:
            with self.subTest(rooms=keys):
                self.assertEqual(self.misfits(os.path.basename(model).removesuffix(".json"), keys), [])

    def test_a_house_of_another_kind_or_a_kept_house_for_a_ruined_word_is_named(self) -> None:
        stables, old_barn, hut, stone_farmhouse = "mume:14232660", "mume:7752983", "mume:10073935", "mume:9587575"
        for design, key, count in (("byre-plank-old-0.0.front", stables, 1), ("barn-plank-old-0.0.front", stables, 0),
                                   ("barn-plank-kept-0.0.front", old_barn, 1), ("barn-plank-ramshackle-0.0.front", old_barn, 0),
                                   ("barn-plank-old-0.0.front", hut, 1), ("farmhouse-stone-kept-0.0.front", stone_farmhouse, 0)):
            with self.subTest(design=design, room=key):
                self.assertEqual(len(self.misfits(design, [key])), count)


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


if __name__ == "__main__":
    unittest.main()
