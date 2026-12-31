"""The two one-room pasture homes use their old land stamps and north thresholds."""
import unittest
from types import SimpleNamespace
from unittest.mock import Mock

from bake.edges import way_sides
from bake.inputs import spaces
from bake.land import house_solve, settle
from bake.layout_py import layout_load
from bake.planes import building_fronts, house_faults
from bake.room_rules import settle_input
from bake.room_rules.room_facts import overlay
from bake.shared import outer_crowns


class LandPlots(unittest.TestCase):
    def test_land_and_playable_frames_are_separate(self):
        bake = spaces.found_part()["bake"]
        for key, site in outer_crowns.land_plots().items():
            room, front = site["room"], site["front"]
            with self.subTest(room=room):
                self.assertEqual(bake["levels"][room], {"space": key, "lift": 0, "storey": 0})
                self.assertEqual(bake["spaces"][key]["display"], "miniature")
                land = {key: {"rooms": {room}, "front": front}}
                held, kept, omitted = house_solve.held(land, {room}, set(), {})
                self.assertEqual((held, kept, omitted), (set(), land, {room}))
                self.assertEqual(house_solve.stamped_houses(land, bake["realised"]), {room})
                with self.assertRaisesRegex(ValueError, "moved"):
                    house_solve.stamped_houses(land, {room: (0, 0, 1, 1, 0)})
                way = front + " south"
                play = layout_load.playable_spaces({}, {key: {"members": [room], "front": way}})[key]
                self.assertEqual(play["display"], "instance")
                self.assertTrue(play["house_model"])
                self.assertEqual(play["portals"][way]["size"], [0.4375, 0.4375])
                with self.assertRaisesRegex(ValueError, "changed"):
                    layout_load.playable_spaces({}, {key: {"members": [room, "another"], "front": way}})

    def test_join_only_removes_the_house(self):
        key, site = next(iter(outer_crowns.land_plots().items()))
        room, front = site["room"], site["front"]
        land = {key: {"rooms": {room}, "front": front}}
        note = house_solve.record(set(), {room: {}}, land, {room: site["plot"]})
        heights = dict(note, rooms={room: {"floor": 5}, front: {"floor": 6}})
        surface = {"plates": {room: {"f": 5}, front: {"f": 6}}}
        world = Mock()
        world.load.return_value = heights
        self.assertEqual(house_solve.leave(world), 1)
        self.assertEqual(heights["rooms"], {front: {"floor": 6}})
        self.assertIn(room, surface["plates"])
        house_solve.drop_plates(world, surface)
        self.assertEqual(surface["plates"], {front: {"f": 6}})

    def test_3l_supplies_the_stamp_only_for_the_exact_front(self):
        for key, site in outer_crowns.land_plots().items():
            room, front = site["room"], site["front"]
            x, y, w, h, _ = site["plot"]
            target = {"room": front, "dir": "south", "to": room}
            into = {"members": [room], "front": target, "display": "portal", "at": [x + w / 2, y + h / 2], "fit": [7, 7], "facing": 0}
            door = {"space": key, "dir": "south", "look": "model", "by": "front", "into": into}
            cell = [x + w / 2, y + 0.5, 0]
            field = {"frame": "", "cell": cell, "centre": cell[:2], "size": [1, 1], "portals": [door]}
            home = {"frame": key, "cell": [2, 3, -1], "centre": [2, 3], "size": [1, 1]}
            rooms = {front: {"x": cell[0], "y": cell[1], "z": 0}, room: {"x": 2, "y": 3, "z": -1}}
            layout = settle_input.land_rects({front: field, room: home})
            self.assertEqual(settle.rect_agreement(rooms, {room}, {room: site["plot"]}, layout)["compared"], 2)
            with self.assertRaises(settle.RectsDisagree):
                settle.rect_agreement(rooms, {room}, {room: [x, y, w, 1, 0]}, layout)
            with self.assertRaises(settle_input.NoSettleInput):
                settle_input.land_rects({front: field, room: dict(home, frame="elsewhere")})
            for bad in (dict(door, dir="north"), dict(door, into=dict(into, front=dict(target, to="other"))),
                        dict(door, into=dict(into, fit=[7.00001, 7])), dict(door, into=dict(into, at=[x, y]))):
                with self.assertRaises(settle_input.NoSettleInput):
                    settle_input.land_rects({front: dict(field, portals=[bad]), room: home})

    def test_single_model(self):
        data = {"rooms": {r: {"house_in_place": {}, "house_model": "old", "props": [1]} for r in ("104817", "110528", "110492")}}
        with self.assertRaisesRegex(ValueError, "competing"):
            overlay.bind_rooms(data, None)
        for site in outer_crowns.land_plots().values():
            data["rooms"][site["room"]]["house_model"] = site["replaces"][-1]
        overlay.bind_rooms(data, None)
        for room in ("104817", "110528"):
            self.assertEqual(data["rooms"][room], {"props": [1]})
        self.assertEqual(data["rooms"]["110492"]["house_model"], "old")

    def test_thresholds(self):
        step = SimpleNamespace(layout=Mock(), overlay=Mock())
        step.layout.of.return_value = {}
        step.overlay.rooms.return_value = {}
        for key, site in outer_crowns.land_plots().items():
            room, front = site["room"], site["front"]
            edge = {"a": front, "b": room, "dir_a": "south", "dir_b": "north", "exit_a": True, "exit_b": True,
                    "key": f"{front}:south|{room}:north", "way_kind": "portal",
                    "portal": {"space": key, "face": "a", "look": "model", "piece": "house", "by": "front"}}
            with self.subTest(room=room):
                for f, rid, spot in (("a", front, [0, -1]), ("b", room, [0, 8])):
                    face = way_sides.face_of(step, edge, f, rid, {}, [1.5, 2.7], 1)
                    self.assertEqual(face["window"]["at"], spot)
                    self.assertTrue(face["exit"])
                x, y, w, h, _ = site["plot"]
                cx, cy = x + w / 2, y + h / 2
                plates = {front: {"c": [cx, y + 0.5], "f": 10}, room: {"c": [cx, cy], "middle": [cx, cy], "part": [7, 7], "f": 9.2}}
                depth = 4.4 if room == "110528" else 4.6
                plan = {"way": edge["key"], "rooms": [room], "door_side": "north", "door_foot": [0, 0, -depth / 2], "look": {"length": 5.8, "depth": depth}}
                mouth = building_fronts.fronts_of([edge])[0]
                with self.assertRaisesRegex(ValueError, "threshold"):
                    building_fronts.on_stamp(mouth, plates, site, dict(plan, door_foot=[1, 0, -depth / 2]))
                row = building_fronts.on_stamp(mouth, plates, site, plan)
                west, south, east, north = house_faults.box_cells(row, "s", plates[front])
                self.assertEqual(north, y + h)
                self.assertAlmostEqual((east - west) * 16, 5.8)
                self.assertAlmostEqual((north - south) * 16, 4.4 if room == "110528" else 4.6)
                self.assertGreaterEqual(south, y)
                self.assertEqual(row["rise"], -0.8)
