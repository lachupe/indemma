from __future__ import annotations

import gzip
import json
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

sys.path.insert(0, str(ROOT / "tests"))

from bake.edges import kit_face, land_ask  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.room_facts.world import World  # noqa: E402
from test_elven_old_kit import baked_views  # noqa: E402

OLD_FOLDERS = ("wallkits/", "cavekit/", "dungeonkit/")
KEPT_FOLDERS = ("wallkits/low_walls/", "wallkits/eaves/")
DWARVEN_WAITING = {"dwarven", "dwarven_ruined", "dwarven_defiled", "dwarven_cut"}
CAVE_ROCK = {"cut_rock"}
OLD_KIT_ROWS = DWARVEN_WAITING | CAVE_ROCK | {
    "elven", "elven_edhil_blind_ruined", "elven_edhil_hall_ruined", "elven_edhil_ruined", "elven_house", "elven_house_ruined",
    "elven_ruined", "mannish", "mannish_ruined", "numenorean", "numenorean_ruined", "orcish", "orcish_hewn"}
HAND_ROWS_LEFT_TO_THEIR_PLACE = {"mm:3777", "mume:2496138", "mume:3814097", "mume:8944781"}
NUMENOREAN_PILLAR_TO_MODEL = {
    "finish_black_rock", "finish_mossy_brick", "finish_mould", "finish_old_brick", "finish_rust_tube", "finish_smooth_rock",
    "fornost_blind", "fornost_house", "fornost_mended", "fornost_ruined", "old_stone", "old_stone_blind", "old_stone_ruined",
    "tharbad_house", "tharbad_town"}
TIMBER_POST_TO_MODEL = {
    "bree_blind", "bree_board", "bree_board_blind", "bree_brick", "bree_footed", "bree_house", "bree_stone", "bree_stone_blind",
    "finish_blue_board", "finish_blue_plaster", "finish_blue_plaster_inside", "finish_drape", "finish_drape_inside",
    "finish_gapped_board", "finish_green_board", "finish_green_plaster", "finish_green_plaster_inside", "finish_grimy_board",
    "finish_hedge_board", "finish_log_post", "finish_mahogany", "finish_mahogany_inside", "finish_oak_panel", "finish_ochre_board",
    "finish_pale_wood", "finish_pale_wood_blind", "finish_red_plaster", "finish_silver_stone", "finish_sooty_brick",
    "finish_stall", "finish_wool", "finish_yellow_board", "finish_yellow_plaster", "tall_board_opening"}
ELVEN_PILLAR_TO_MODEL = {"lorien_guard"}
BORROWED_WHILE_UNMODELLED = {
    **{"numenorean/pillar-%s" % part: NUMENOREAN_PILLAR_TO_MODEL for part in ("foot", "shaft", "head")},
    **{"timber/post-%s" % part: TIMBER_POST_TO_MODEL for part in ("foot", "shaft", "head")},
    **{"elven/pillar-%s" % part: ELVEN_PILLAR_TO_MODEL for part in ("foot", "shaft", "head")}}
DWARF_BUILT_ROOMS_STILL_OLD = {"5128"}


def is_old(own):
    path = wall_kits.kit_file(str(own))
    return path.startswith(OLD_FOLDERS) and not path.startswith(KEPT_FOLDERS)


def wall_files(row):
    return [*row.get("files", {}).values(), *[own for own_list in row.get("variants", {}).values() for own in own_list]]


def old_kits():
    return {name for name, row in wall_kits.kits().items() if any(map(is_old, wall_files(row)))}


def borrowed(node):
    found = set()
    if isinstance(node, dict):
        if isinstance(node.get("leaf"), str) and node["leaf"] in wall_kits.table()["leaves"]:
            found |= borrowed(wall_kits.table()["leaves"][node["leaf"]])
        for key, value in node.items():
            if key != "dir":
                found |= borrowed(value)
    elif isinstance(node, list):
        for value in node:
            found |= borrowed(value)
    elif isinstance(node, str) and "/" in node and is_old(node):
        found.add(node)
    return found


def names_in(node, wanted):
    if isinstance(node, dict):
        return set().union(*(names_in(value, wanted) for value in node.values())) if node else set()
    if isinstance(node, list):
        return set().union(*(names_in(value, wanted) for value in node)) if node else set()
    return {node} if node in wanted else set()


def targets(held):
    by_kit = {kit for choices in [*held["kits"].values(), *held["looks"].values()] for kit in choices.values()}
    return by_kit | {rule["kit"] for rule in held["rules"]} | set(held["natural"].values()) | {held["carved_ruins"]["kit"]}


def baked_world(baked):
    with gzip.open(baked) as stream:
        records = json.load(stream)["rooms"]
    catalogue = Catalogue.read(ROOT / "data" / "map")
    people = People({rid: [room.get("people", ""), room.get("people_by", "")] for rid, room in records.items() if room.get("people")})
    views, spaces = baked_views(catalogue)
    world = World(catalogue, Overlay.load(catalogue), people, Layout(views, spaces=spaces))
    world.prepare()
    world.land = land_ask.Asked()
    return world, [rid for rid in catalogue.rooms if rid in records]


class RetiredKits(unittest.TestCase):
    def test_no_kit_row_gains_old_walls(self):
        self.assertEqual(set(), old_kits() - OLD_KIT_ROWS)

    def test_no_place_street_or_stand_in_names_an_old_kit(self):
        for part in ("places", "streets", "stand_ins"):
            self.assertEqual(set(), names_in(wall_kits.table()[part], old_kits()), part)

    def test_the_choosing_rule_never_gives_an_old_wall_but_dwarven_work_and_cave_rock(self):
        old = old_kits()
        for kit in sorted(old - DWARVEN_WAITING - CAVE_ROCK):
            for state in ("", "worn", "ruined"):
                for walls in ("", "timber", "dressed_stone", "brick", "logs", "hide"):
                    for people in ("", "mannish", "elven", "orcish", "dunedain"):
                        new = wall_kits.renewed("worked", kit, "", {"state": state, "walls": walls}, people)[0]
                        self.assertNotIn(new, old, (kit, state, walls, people))

    def test_walls_the_words_call_cut_from_the_rock_stay_rock(self):
        def drawn(words, walls="hewn_rock", people="numenorean", state=""):
            return wall_kits.renewed("worked", people, "", {"walls": walls, "state": state}, people, {"description": words})[0]

        for words in ("Dark rock walls surround you.", "The passages are cut from the rock of the hill.", "Hewn into the solid granite."):
            for people in ("mannish", "numenorean", "elven"):
                self.assertEqual("cut_rock", drawn(words, people=people), (words, people))
        self.assertEqual("old_stone_blind", drawn("Walls of blocks cut from the rock."))
        self.assertEqual("old_stone_blind", drawn("The walls are cut from rock blocks."))
        self.assertEqual("old_stone_blind", drawn("A rocky path leads here."))
        self.assertNotEqual("cut_rock", drawn("Dark rock walls surround you.", walls="dressed_stone"))
        self.assertEqual("old_stone_ruined", drawn("Dark rock walls surround you.", state="ruined"))

    def test_the_dwarven_default_is_the_only_row_that_waits(self):
        self.assertLessEqual(set(wall_kits.table()["dwarven_default"]), DWARVEN_WAITING)

    def test_no_new_look_borrows_an_old_part_beyond_the_ones_to_model(self):
        found, old = {}, old_kits()
        for name, row in wall_kits.kits().items():
            if name not in old:
                for own in borrowed(row):
                    found.setdefault(own, set()).add(name)
        self.assertEqual(BORROWED_WHILE_UNMODELLED, found)

    def test_no_hand_row_names_an_old_kit(self):
        rooms = json.loads((ROOT / "data" / "overlays" / "layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        wanted = old_kits() - DWARVEN_WAITING - CAVE_ROCK
        named = {room for room, fields in rooms.items()
                 if any(names_in(fields.get(key), wanted) for key in ("wall_kit", "wall_kits_by_side", "doorway_kits"))}
        self.assertEqual(HAND_ROWS_LEFT_TO_THEIR_PLACE, named)

    def test_rooms_resolving_to_an_old_kit_only_fall(self):
        baked = ROOT / "data" / "world" / "rooms.json.gz"
        if not baked.is_file():
            self.skipTest("no baked world")
        with gzip.open(baked) as stream:
            rooms = json.load(stream)["rooms"]
        old = old_kits() - DWARVEN_WAITING - CAVE_ROCK
        still = []
        for rid, room in rooms.items():
            materials = room.get("look", {}).get("materials") or {}
            kit = str(room.get("kit", ""))
            if wall_kits.renewed(str(materials.get("family", "worked")), kit, "", materials, str(room.get("culture", "")))[0] in old:
                still.append(rid)
        self.assertLessEqual(set(still), DWARF_BUILT_ROOMS_STILL_OLD, still[:20])

    def test_every_kit_row_says_whose_work_it_is(self):
        self.assertEqual({"cut_rock"}, {name for name, row in wall_kits.kits().items() if not row.get("people")})

    def test_every_retired_target_exists(self):
        held = wall_kits.table()["retired"]
        for kit in targets(held):
            self.assertIn(kit, wall_kits.kits())

    def test_the_elven_stair_is_chosen_by_the_people_of_a_kit(self):
        stairs = json.loads((ROOT / "data" / "house_kit" / "dwarven_stairs.json").read_text(encoding="utf-8"))
        self.assertEqual("elven", stairs["elven"]["people"])
        held = wall_kits.table()["retired"]
        for name in ("rivendell_wall", "havens_timber"):
            self.assertIn(name, targets(held))
            self.assertEqual("elven", wall_kits.people_of(name), name)
        self.assertLessEqual(set(stairs["elven"]["stone_of_theirs"]), targets(held) | {"old_stone"})

    def test_a_wall_wears_what_its_room_record_says_and_a_house_is_renewed_once(self):
        baked = ROOT / "data" / "world" / "rooms.json.gz"
        if not (baked.is_file() and (ROOT / "data" / "world" / "layout.var").is_file()):
            self.skipTest("no baked world")
        world, rooms = baked_world(baked)
        renewal = wear.renewal
        real = {}
        for rid in rooms:
            patch = world.resolve(rid)
            family = wear.family_of(world, rid, patch)
            worn = wear.of(world, rid, patch, family)
            real[rid] = (worn, renewal(world, rid, worn["from"], family, worn["kit"], worn["look"], worn["culture"])[:2])
        faces = [(rid, side) for rid in rooms for side in range(4)]
        with mock.patch.object(kit_face.houses, "under_model", lambda step, rid: False):
            renewed_faces = [kit_face.of(world, rid, side) for rid, side in faces]
            with mock.patch.object(wear, "renewal", lambda w, rid, source, family, kit, look, people: (kit, look, "")):
                plain_faces = [kit_face.of(world, rid, side) for rid, side in faces]
        differ = [(rid, side, real[rid][1], (face["kit"], face["look"]))
                  for (rid, side), plain, face in zip(faces, plain_faces, renewed_faces)
                  if plain and plain.get("of") in (None, rid) and (plain["kit"], plain["look"]) == (real[rid][0]["kit"], real[rid][0]["look"])
                  and (face["kit"], face["look"]) != real[rid][1]]
        self.assertEqual([], differ[:20], len(differ))
        houses = {}
        for rid, (worn, kit) in real.items():
            house = world.layout.house(rid)
            state = (world.resolve(rid).get("materials") or {}).get("state", "")
            if house and state != "ruined" and not worn["hand"]:
                houses.setdefault((min(house), worn["kit"], worn["look"]), {})[rid] = kit
        self.assertEqual({}, {key: found for key, found in houses.items() if len(set(found.values())) > 1})


if __name__ == "__main__":
    unittest.main()
