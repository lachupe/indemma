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

from test_elven_old_kit import baked_views  # noqa: E402

from bake.edges import kit_face, land_ask  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import wear, words  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.room_facts.world import World  # noqa: E402

OLD_FOLDERS = ("wallkits/", "cavekit/", "dungeonkit/")
KEPT_FOLDERS = ("wallkits/eaves/",)
DWARVEN_WAITING = {"dwarven", "dwarven_ruined", "dwarven_defiled", "dwarven_cut"}
OLD_KIT_ROWS = DWARVEN_WAITING | {
    "elven", "elven_house", "elven_house_ruined",
    "elven_ruined", "mannish", "mannish_ruined", "numenorean", "numenorean_ruined", "orcish", "orcish_hewn"}
BORROWED_WHILE_UNMODELLED = {}
DWARF_BUILT_ROOMS_STILL_OLD = {"5128"}


def is_old(own):
    path = wall_kits.kit_file(str(own))
    return path.startswith(OLD_FOLDERS) and not path.startswith(KEPT_FOLDERS)


def old_kits():
    return {name for name, row in wall_kits.kits().items() if "wall" not in row["files"]}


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
    return by_kit | {rule["kit"] for rule in held["rules"]} | set(held["natural"].values())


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

    def test_no_form_turns_a_kit_into_an_old_one(self):
        old = old_kits()
        turned = {(kit, state, new) for kit, forms in wall_kits.table()["forms"].items()
                  for state, new in forms.items() if new != kit and new in old}
        self.assertEqual(set(), turned)

    def test_the_choosing_rule_never_gives_an_old_wall_but_dwarven_work(self):
        old = old_kits()
        for kit in sorted(old - DWARVEN_WAITING):
            for state in ("", "worn", "ruined"):
                for walls in ("", "timber", "dressed_stone", "brick", "logs", "hide"):
                    for people in ("", "mannish", "elven", "orcish", "dunedain"):
                        new = wall_kits.renewed("worked", kit, "", {"state": state, "walls": walls}, people)[0]
                        self.assertNotIn(new, old, (kit, state, walls, people))

    def test_walls_the_words_call_cut_from_the_rock_stay_rock(self):
        def drawn(words, walls="hewn_rock", people="numenorean", state=""):
            return wall_kits.renewed("worked", people, "", {"walls": walls, "state": state}, people, {"description": words})[0]

        for told in ("Dark rock walls surround you.", "The passages are cut from the rock of the hill.", "Hewn into the solid granite."):
            for people in ("mannish", "numenorean", "elven"):
                self.assertEqual("cut_rock", drawn(told, people=people), (told, people))
        self.assertEqual("old_stone_blind", drawn("Walls of blocks cut from the rock."))
        self.assertEqual("old_stone_blind", drawn("The walls are cut from rock blocks."))
        self.assertEqual("old_stone_blind", drawn("A rocky path leads here."))
        self.assertNotEqual("cut_rock", drawn("Dark rock walls surround you.", walls="dressed_stone"))
        self.assertEqual("old_stone_ruined", drawn("Dark rock walls surround you.", state="ruined"))

    def test_a_worked_passage_the_words_call_hewn_is_cut_rock(self):
        def drawn(words):
            return wall_kits.renewed("worked", "numenorean", "", {"walls": "hewn_rock"}, "numenorean", {"description": words})[0]

        for told in ("Roughly hewn is this passage.", "You stand in a smoothly hewn tunnel.", "The Hewn Passageway Bends.",
                      "A rock cut out of the hill.", "The bare stone forming the walls is damp.", "A cellar built into the chalk."):
            self.assertEqual("cut_rock", drawn(told), told)
        for told in ("A cavern hewn out of the rock by the rushing water.", "A chalk-hewn tunnel of fitted blocks."):
            self.assertNotEqual("cut_rock", drawn(told), told)

    def test_a_worked_doorway_in_cut_rock_keeps_the_hewn_gate(self):
        face = {"family": "worked", "kit": "cut_rock"}
        record = {"kind": "", "kit_a": face, "kit_b": face, "side_kit": "cut_rock"}
        self.assertEqual("cut_rock", kit_face.way_piece(record, "worked", "gate")["kit"])

    def test_walls_the_words_call_polished_are_drawn_smooth(self):
        def drawn(words, walls="hewn_rock", kit="cut_rock", state=""):
            return wall_kits.renewed("natural", kit, "", {"walls": walls, "state": state}, "elven", {"description": words})[0]

        for told in ("The north wall is polished smooth.", "Polished smooth the walls are."):
            self.assertEqual("finish_smooth_rock", drawn(told), told)
        self.assertEqual("cut_rock", drawn("Polished handrails follow the stair."))
        self.assertEqual("cut_rock", drawn("The walls are polished.", walls="dressed_stone"))
        self.assertEqual("cut_rock", drawn("The walls are polished.", state="ruined"))

    def test_the_rooms_own_black_walls_beat_a_borrowed_stone(self):
        def drawn(how):
            materials = {"walls": "marble", "how": {"walls": how}}
            return wall_kits.renewed("worked", "mannish", "", materials, "mannish", {"description": "The black walls glisten."})[0]

        self.assertEqual("finish_black_rock", drawn("building"))
        self.assertNotEqual("finish_black_rock", drawn("stated"))

    def test_black_stone_the_words_call_laid_is_dressed_and_raw_black_rock_stays_rock(self):
        def drawn(words):
            return wall_kits.renewed("worked", "mannish", "", {"walls": "dressed_stone"}, "mannish", {"description": words})[0]

        for told in ("The walls are constructed of black marble.", "The walls consist of black stone bricks.", "The walls are made of black stone laid in rings.",
                      "The room is built with small square pieces of black stone.", "The tower walls rise here. The walls are of black stone."):
            self.assertEqual("finish_black_stone", drawn(told), told)
        for told in ("The black walls glisten.", "The walls are made of black rock.", "The walls are of black stone."):
            self.assertEqual("finish_black_rock", drawn(told), told)
        self.assertNotEqual("finish_black_stone", drawn("The floor is laid with black marble."))
        for told in ("The walls consist of black stone bricks, white mortar between them.",
                      "The tower walls are made of black stone laid in a circular fashion. White mortar was used to seal them together."):
            self.assertEqual("finish_black_stone_white_mortar", drawn(told), told)
        self.assertNotIn("black_stone", drawn("White mortar holds the grey walls together."))

    def test_rock_walls_borrowed_from_a_building_say_the_lenders_words(self):
        said = 'walls hewn_rock (building) as Cellar, 1 step away, description: "cut from the rock"'
        rooms = {
            "1": {"materials": {"walls": "hewn_rock", "how": {"walls": "building"}, "evidence": said}},
            "2": {"materials": {"walls": "hewn_rock", "how": {"walls": "stated"}, "evidence": 'description: "cut from the rock"'}},
        }
        world = mock.Mock()
        world.resolve.side_effect = lambda rid: rooms[rid]
        world.catalogue.exits_of.side_effect = lambda rid: ["north"]
        world.catalogue.targets.side_effect = lambda rid, direction: ["2" if rid == "1" else "1"]
        world.catalogue.name.return_value = "Cellar"
        self.assertEqual("2", wear.lender(world, "1"))
        self.assertEqual("", wear.lender(world, "2"))
        rooms["1"]["materials"]["walls"] = "dressed_stone"
        self.assertEqual("", wear.lender(world, "1"))

    def test_tharbad_town_stone_is_for_the_rooms_of_the_town_itself(self):
        def drawn(said):
            return wall_kits.renewed("worked", "numenorean", "", {}, "numenorean", said)[0]

        self.assertEqual("tharbad_town", drawn({"town": "space:tharbad"}))
        for said in ({"area": "Tharbad", "town": "space:the-dungeons-of-tharbad"}, {"area": "Tharbad", "town": ""}):
            self.assertNotEqual("tharbad_town", drawn(said), said)

    def test_tharbad_town_stone_leaves_the_rock_of_unbuilt_faces(self):
        said = {"town": "space:tharbad"}
        self.assertEqual("tharbad_town", wall_kits.renewed("worked", "numenorean", "", {}, "numenorean", said)[0])
        for walls in ("living_rock", "rough_stone", "hewn_rock", "earth"):
            for kit, look in (("", ""), ("", "rough"), ("", "earth"), ("cut_rock", "")):
                self.assertEqual((kit, look, ""), wall_kits.renewed("natural", kit, look, {"walls": walls}, "numenorean", said), (kit, look, walls))

    def test_the_dwarven_default_is_the_only_row_that_waits(self):
        self.assertLessEqual(set(wall_kits.table()["dwarven_default"]), DWARVEN_WAITING)

    def test_no_new_look_borrows_an_old_part_beyond_the_ones_to_model(self):
        found, old = {}, old_kits()
        for name, row in wall_kits.kits().items():
            if name not in old:
                for own in borrowed(row):
                    found.setdefault(own, set()).add(name)
        self.assertEqual(BORROWED_WHILE_UNMODELLED, found)

    def test_no_shared_leaf_or_look_gate_borrows_an_old_part(self):
        table = wall_kits.table()
        self.assertEqual(set(), borrowed([table["leaves"], table["plain_leaves"]]))
        self.assertEqual([], [own for own in table["look_gates"]["models"] if own.startswith(OLD_FOLDERS)])

    def test_no_hand_row_names_an_old_kit(self):
        rooms = json.loads((ROOT / "data" / "overlays" / "layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        wanted = old_kits() - DWARVEN_WAITING
        named = {room for room, fields in rooms.items()
                 if any(names_in(fields.get(key), wanted) for key in ("wall_kit", "wall_kits_by_side", "doorway_kits"))}
        self.assertEqual(set(), named)

    def test_rooms_resolving_to_an_old_kit_only_fall(self):
        baked = ROOT / "data" / "world" / "rooms.json.gz"
        if not baked.is_file():
            self.skipTest("no baked world")
        with gzip.open(baked) as stream:
            rooms = json.load(stream)["rooms"]
        old = old_kits() - DWARVEN_WAITING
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
        with mock.patch.object(kit_face.houses, "under_model", return_value=False):
            renewed_faces = [kit_face.of(world, rid, side) for rid, side in faces]
            with mock.patch.object(wear, "renewal", lambda w, rid, source, family, kit, look, people: (kit, look, "")):
                plain_faces = [kit_face.of(world, rid, side) for rid, side in faces]
        differ = [(rid, side, real[rid][1], (face["kit"], face["look"]))
                  for (rid, side), plain, face in zip(faces, plain_faces, renewed_faces, strict=True)
                  if plain and plain.get("of") in (None, rid) and (plain["kit"], plain["look"]) == (real[rid][0]["kit"], real[rid][0]["look"])
                  and (face["kit"], face["look"]) != real[rid][1]]
        self.assertEqual([], differ[:20], len(differ))
        with mock.patch.object(wall_kits, "state_form", lambda kit, state: kit):
            unaged = {rid: renewal(world, rid, worn["from"], wear.family_of(world, rid, world.resolve(rid)), worn["kit"], worn["look"], worn["culture"])[0]
                      for rid, (worn, _kit) in real.items()}
        houses = {}
        for rid, (worn, drawn) in real.items():
            house = world.layout.house(rid)
            state = str((world.resolve(rid).get("materials") or {}).get("state", ""))
            if house and state != "ruined" and not worn["hand"]:
                houses.setdefault((min(house), worn["kit"], worn["look"]), {})[rid] = (unaged[rid], drawn[0], state)
        self.assertEqual({}, {key: found for key, found in houses.items() if len({kit for kit, _drawn, _state in found.values()}) > 1})
        self.assertEqual({}, {rid: (kit, drawn, state) for found in houses.values() for rid, (kit, drawn, state) in found.items()
                              if drawn not in (kit, wall_kits.state_form(kit, "worn"))})
        second = {rid: (unaged[rid], drawn[0]) for rid, (worn, drawn) in real.items()
                  if world.layout.house(rid) and not worn["hand"] and drawn[0] != unaged[rid]}
        self.assertTrue(second)
        self.assertEqual({}, {rid: kits for rid, kits in second.items()
                              if not words.damage_said(world.catalogue.name(rid), str(world.catalogue.field(rid, "description", "")))})

        stateless = [rid for rid in real if not (world.resolve(rid).get("materials") or {}).get("state")]
        resolve = world.resolve

        def alone(rid):
            def read(room):
                patch = resolve(room)
                materials = patch.get("materials")
                if room == rid or not isinstance(materials, dict):
                    return patch
                return dict(patch, materials={key: value for key, value in materials.items() if key != "state"})

            worn = real[rid][0]
            with mock.patch.object(world, "resolve", read):
                return renewal(world, rid, worn["from"], wear.family_of(world, rid, resolve(rid)), worn["kit"], worn["look"], worn["culture"])[:2]

        aged_by_others = {rid: (real[rid][1], alone(rid)) for rid in stateless if alone(rid) != real[rid][1]}
        self.assertEqual({}, aged_by_others)


if __name__ == "__main__":
    unittest.main()
