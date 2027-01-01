import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.layout_py import map_layout  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import look  # noqa: E402
from tools.house_lab import laid_town  # noqa: E402

FRAME = "space:tharbad"


class TharbadStreetEdgesAsBaked(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, world = laid_town.laid()
        held = laid_town.records_over(world)
        layout = world.layout.emit.layout
        cls.town = {room for room in world.catalogue.rooms if map_layout.frame_of(layout, room) == FRAME}
        cls.row = wall_kits.street_row([FRAME])
        cls.keeps = set(cls.row.get("keeps", ()))
        cls.edges = [held.emitted(made) for made in held.paired() if made["a"] in cls.town or made["b"] in cls.town]
        rows = world.overlay.data["rooms"]
        by_hand = {room for room in world.catalogue.rooms if look.hand_kit(rows.get(room))}
        by_hand |= {other for room in by_hand for other in world.layout.house(room) or ()}
        inside = {room for room in world.catalogue.rooms if world.layout.frame_of(room) != FRAME and FRAME in world.layout.spaces_round(room)}
        cls.sides = {room: rows.get(room, {}).get("wall_kits_by_side", {}) for room in inside}
        cls.nested = [held.emitted(made) for made in held.paired()
                      if {made["a"], made["b"]} & inside and not ({made["a"], made["b"]} - {""}) & (cls.town | by_hand)]

    def owned_buildings(self):
        for edge in self.edges:
            owner = str((edge.get("owned_by") or {}).get("room", ""))
            face = edge.get("kit_a", {}) if owner == edge.get("a") else edge.get("kit_b", {}) if owner == edge.get("b") else {}
            if owner in self.town and owner not in self.keeps and face.get("roofed") and face.get("built") and not face.get("hewn"):
                yield edge, owner

    def test_no_wall_a_building_owns_keeps_the_peoples_own_white_kit(self):
        own = set(self.row["kits"])
        kept = [edge["key"] for edge, _ in self.owned_buildings() if edge["side_kit"] in own]
        self.assertEqual(kept, [])

    def test_a_house_the_row_names_owns_its_walls_in_the_house_kit(self):
        houses = set(self.row["houses"])
        house_kits = {kits["house"] for kits in self.row["kits"].values()}
        owned = [(edge, owner) for edge, owner in self.owned_buildings() if owner in houses]
        self.assertTrue(owned)
        for edge, _ in owned:
            self.assertIn(edge["side_kit"], house_kits, edge["key"])

    def test_a_room_the_row_keeps_has_no_wall_of_the_towns_kits(self):
        towns = {kit for kits in self.row["kits"].values() for kit in kits.values()}
        kept = [edge for edge in self.edges if self.keeps & {edge.get("a"), edge.get("b")}]
        self.assertTrue(kept)
        for edge in kept:
            self.assertNotIn(edge["side_kit"], towns, edge["key"])

    def test_a_nested_wall_can_wear_the_towns_kit_only_by_hand(self):
        towns = {kit for kits in self.row["kits"].values() for kit in kits.values()}
        self.assertTrue(self.nested)
        for edge in self.nested:
            owner = (edge.get("owned_by") or {}).get("room")
            face = "a" if owner == edge["a"] else "b"
            stated = self.sides.get(owner, {}).get(edge.get("dir_" + face))
            if stated in towns:
                self.assertEqual(edge.get("side_kit"), stated, edge["key"])
                self.assertEqual(edge["kit_" + face]["cause"], "building", edge["key"])
            else:
                self.assertNotIn(edge.get("side_kit"), towns, edge["key"])

    def test_the_back_doors_of_chapmans_lane_stand_in_house_walls(self):
        faces = {edge["key"]: edge["kit_a"] for edge in self.edges if edge["key"] in ("11577:west|", "11578:west|")}
        self.assertEqual({key: (face["built"], face["cause"], face["kit"]) for key, face in faces.items()},
                         dict.fromkeys(("11577:west|", "11578:west|"), (True, "building", "tharbad_town")))


if __name__ == "__main__":
    unittest.main()
