"""One-room homes use their old land stamps and the thresholds on the side their way goes through."""
import json
import unittest
from functools import partial
from types import SimpleNamespace
from unittest.mock import Mock, patch

from bake.edges import way_sides
from bake.inputs import spaces
from bake.land import house_solve, settle
from bake.layout_py import layout_load
from bake.planes import building_fronts, house_faults
from bake.room_rules import settle_input
from bake.room_rules.room_facts import overlay
from bake.shared import grid, outer_crowns
from tools.house_lab import checks, whole_plan

PLOTS = {"south": [10.28125, 20.0, 0.4375, 0.375, 0], "north": [10.28125, 20.625, 0.4375, 0.375, 0], "west": [10.0, 20.28125, 0.375, 0.4375, 0], "east": [10.625, 20.28125, 0.375, 0.4375, 0]}
FEET = {"south": [0, 0, -2.5], "north": [0, 0, 2.5], "west": [2.5, 0, 0], "east": [-2.5, 0, 0]}
THRESHOLDS = {"south": [0, -2], "north": [0, 2], "west": [-2, 0], "east": [2, 0]}
TURNS = {"south": 0, "west": 90, "north": 180, "east": 270}
ACROSS = {"south": "north", "north": "south", "west": "east", "east": "west"}


def side_plot(way):
    return {"room": "2", "front": "1", "way": way, "plot": PLOTS[way], "replaces": []}


def centre_of(plot):
    return [plot[0] + plot[2] / 2, plot[1] + plot[3] / 2]


class PlotSides(unittest.TestCase):
    """The same house on a field of one cell at (10, 20), entered through each of its four sides."""

    def each(self):
        for way in PLOTS:
            with self.subTest(way=way), patch.object(outer_crowns, "land_plots", return_value={"space:x": side_plot(way)}):
                yield way, side_plot(way)

    def test_the_settle_reads_the_plot_at_its_side_and_at_no_other(self):
        for way, site in self.each():
            plot = site["plot"]
            into = {"members": ["2"], "front": {"room": "1", "dir": way, "to": "2"}, "display": "portal", "at": centre_of(plot), "fit": [plot[2] * 16, plot[3] * 16], "facing": TURNS[way]}
            door = {"space": "space:x", "dir": way, "look": "model", "by": "front", "into": into}
            field = {"frame": "", "cell": [10, 20, 0], "centre": [10.5, 20.5], "size": [1, 1], "portals": [door]}
            home = {"frame": "space:x", "cell": [0, 0, 0], "centre": [0, 0], "size": [1, 1]}
            self.assertEqual(settle_input.land_rects({"1": field, "2": home})["2"]["rect"], plot[:4])
            other = ACROSS[way]
            shifted = [plot[0] + 0.0625, plot[1] + 0.0625, *plot[2:]]
            for bad in (dict(door, dir=other), dict(door, into=dict(into, facing=TURNS[other]))):
                with self.assertRaises(settle_input.NoSettleInput):
                    settle_input.land_rects({"1": dict(field, portals=[bad]), "2": home})
            with patch.object(outer_crowns, "land_plots", return_value={"space:x": dict(site, plot=shifted)}), self.assertRaisesRegex(settle_input.NoSettleInput, "bounds"):
                settle_input.land_rects({"1": dict(field, portals=[dict(door, into=dict(into, at=centre_of(shifted)))]), "2": home})

    def test_the_way_ends_at_the_plots_inner_edge(self):
        step = SimpleNamespace(layout=Mock(), overlay=Mock())
        step.layout.of.return_value = {}
        step.overlay.rooms.return_value = {}
        for way, _site in self.each():
            edge = {"a": "1", "b": "2", "dir_a": way, "dir_b": ACROSS[way], "exit_a": True, "exit_b": True, "key": f"1:{way}|2:{ACROSS[way]}", "way_kind": "portal",
                    "portal": {"space": "space:x", "face": "a", "look": "model", "piece": "house", "by": "front"}}
            self.assertEqual(way_sides.face_of(step, edge, "a", "1", {}, [1.5, 2.7], 1)["window"]["at"], THRESHOLDS[way])
            with self.assertRaisesRegex(way_sides.BadRow, "entrance"):
                way_sides.face_of(step, dict(edge, dir_a=ACROSS[way]), "a", "1", {}, [1.5, 2.7], 1)

    def test_the_house_stands_on_its_plot_with_the_door_at_the_threshold(self):
        for way, site in self.each():
            plot, door = site["plot"], ACROSS[way]
            plates = {"1": {"c": [10.5, 20.5], "f": 10}, "2": {"c": centre_of(plot), "middle": centre_of(plot), "part": [plot[2] * 16, plot[3] * 16], "f": 9.2}}
            plan = {"way": f"1:{way}|2:{door}", "rooms": ["2"], "door_side": door, "door_foot": FEET[way], "look": {"front": "long", "length": 5.8, "depth": 5.0}}
            edge = {"a": "1", "b": "2", "dir_a": way, "dir_b": door, "exit_a": True, "exit_b": True, "key": plan["way"], "way_kind": "portal",
                    "portal": {"space": "space:x", "face": "a", "look": "model", "piece": "house", "by": "front"}}
            mouth = building_fronts.fronts_of([edge])[0]
            row = building_fronts.on_stamp(mouth, plates, site, plan)
            west, south, east, north = house_faults.box_cells(row, mouth["side"], plates["1"])
            self.assertTrue(plot[0] <= west < east <= plot[0] + plot[2] and plot[1] <= south < north <= plot[1] + plot[3])
            sizes = [(east - west) * 16, (north - south) * 16]
            for got, asked in zip(sizes, (5.0, 5.8) if way in ("west", "east") else (5.8, 5.0), strict=True):
                self.assertAlmostEqual(got, asked)
            centre = [10.5 + THRESHOLDS[way][0] / 16, 20.5 + THRESHOLDS[way][1] / 16]
            self.assertAlmostEqual({"south": north, "north": south, "west": east, "east": west}[way], centre[0 if way in ("west", "east") else 1])
            turned = dict(plan, look={"front": "gable", "length": 5.0, "depth": 5.8})
            self.assertEqual(building_fronts.on_stamp(mouth, plates, site, turned), row)
            for bad, why in ((dict(plan, door_side=way), "facing"), (dict(plan, door_foot=[1, 0, 1]), "threshold"), (dict(plan, look={"front": "long", "length": 7.1, "depth": 5.0}), "fits")):
                with self.assertRaisesRegex(ValueError, why):
                    building_fronts.on_stamp(mouth, plates, site, bad)

    def test_the_playable_house_hangs_on_the_way_through_that_side(self):
        for way, site in self.each():
            play = layout_load.playable_spaces({}, {"space:x": {"members": ["2"], "front": f"1 {way}"}})["space:x"]
            self.assertEqual(play["portals"][f"1 {way}"], {"at": centre_of(site["plot"]), "size": site["plot"][2:4], "claim": True})
            with self.assertRaisesRegex(ValueError, "changed"):
                layout_load.playable_spaces({}, {"space:x": {"members": ["2"], "front": f"1 {ACROSS[way]}"}})


class Roofs(unittest.TestCase):
    def test_a_roof_hangs_out_as_far_as_its_record_states_and_stays_on_its_plot(self):
        homes = outer_crowns.kit_plans(str(whole_plan.ROOT))
        seen = 0
        for key, site in outer_crowns.land_plots().items():
            form = whole_plan.forms()[site["room"]]
            stated = whole_plan.stated_eave(form)
            if stated is None:
                continue
            look, face = homes[key]["look"], homes[key]["door_side"]
            drawn = json.loads((whole_plan.FORMS.parent / "whole_outside" / f"{site['room']}.json").read_text(encoding="utf-8"))
            roof = [checks.extents(row) for row in drawn["placements"] if row["part"] == "roof_plane"]
            through = whole_plan.choice(form, "ridge") == "through the door"
            deep = 0 if face in ("east", "west") else 2
            over, along = (2 - deep, deep) if through else (deep, 2 - deep)
            half = [max(abs(box[at]) for box in roof for at in (axis, axis + 3)) for axis in (over, along)]
            with self.subTest(room=site["room"]):
                self.assertAlmostEqual(half[0], look["depth" if over == deep else "length"] / 2 + stated, places=2)
                self.assertLessEqual(2 * half[1], site["plot"][3 if over == 0 else 2] * 16)
                seen += 1
        self.assertGreater(seen, 0)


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
                way = f"{front} {site['way']}"
                play = layout_load.playable_spaces({}, {key: {"members": [room], "front": way}})[key]
                self.assertEqual(play["display"], "instance")
                self.assertTrue(play["house_model"])
                self.assertEqual(play["portals"][way]["size"], site["plot"][2:4])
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
        world.load.side_effect = {"heights.json": heights, "world.json": {"box": {"west": 0, "east": 1, "south": 0, "north": 1}}}.__getitem__
        self.assertEqual(house_solve.leave(world), 1)
        self.assertEqual(heights["rooms"], {front: {"floor": 6}})
        self.assertIn(room, surface["plates"])
        house_solve.drop_plates(world, surface)
        self.assertEqual(surface["plates"], {front: {"f": 6}})

    def test_yard_ends_at_the_plot(self):
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        core = [40, 48, 32, 40]
        for way, plot in (("north", (4.78, 5.0625)), ("south", (4.78, 4.5)), ("west", (4.5, 4.78)), ("east", (5.0625, 4.78))):
            site = {"room": "7", "front": "8", "way": way, "plot": [*plot, 0.4375, 0.4375, 0]}
            with self.subTest(way=way), patch.object(outer_crowns, "land_plots", return_value={"space:x": site}):
                rows = {"8": {"core": list(core), "inset": [1, 1, 1, 1]}}
                block = lambda row: (row["core"][0] - row["inset"][3], row["core"][1] + row["inset"][1],
                                     row["core"][2] - row["inset"][0], row["core"][3] + row["inset"][2])
                before = block(rows["8"])
                self.assertEqual(house_solve.clear_plots(rows, box, {"7"}), ["8"])
                self.assertEqual(block(rows["8"]), before)
                west, south = plot
                c0, c1, c2, c3 = rows["8"]["core"]
                self.assertLess(c0, c1)
                self.assertLess(c2, c3)
                for x in map(partial(grid.east_cells, box), range(c0, c1)):
                    for y in map(partial(grid.north_cells, box), range(c2, c3)):
                        self.assertFalse(west < x < west + 0.4375 and south < y < south + 0.4375)
                self.assertEqual(house_solve.clear_plots(rows, box, {"7"}), [])
                self.assertEqual(house_solve.clear_plots({"8": {"core": list(core)}}, box, set()), [])

    def test_3l_supplies_the_stamp_only_for_the_exact_front(self):
        for key, site in outer_crowns.land_plots().items():
            room, front = site["room"], site["front"]
            way = site["way"]
            x, y, w, h, _ = site["plot"]
            fit = [w * 16, h * 16]
            target = {"room": front, "dir": way, "to": room}
            into = {"members": [room], "front": target, "display": "portal", "at": centre_of(site["plot"]), "fit": fit, "facing": TURNS[way]}
            door = {"space": key, "dir": way, "look": "model", "by": "front", "into": into}
            cell = {"south": [x + w / 2, y + 0.5, 0], "north": [x + w / 2, y + h - 0.5, 0], "west": [x + 0.5, y + h / 2, 0], "east": [x + w - 0.5, y + h / 2, 0]}[way]
            field = {"frame": "", "cell": cell, "centre": cell[:2], "size": [1, 1], "portals": [door]}
            home = {"frame": key, "cell": [2, 3, -1], "centre": [2, 3], "size": [1, 1]}
            rooms = {front: {"x": cell[0], "y": cell[1], "z": 0}, room: {"x": 2, "y": 3, "z": -1}}
            layout = settle_input.land_rects({front: field, room: home})
            self.assertEqual(settle.rect_agreement(rooms, {room}, {room: site["plot"]}, layout)["compared"], 2)
            with self.assertRaises(settle.RectsDisagree):
                settle.rect_agreement(rooms, {room}, {room: [x, y, w + 1, h + 1, 0]}, layout)
            with self.assertRaises(settle_input.NoSettleInput):
                settle_input.land_rects({front: field, room: dict(home, frame="elsewhere")})
            for bad in (dict(door, dir=ACROSS[way]), dict(door, into=dict(into, front=dict(target, to="other"))),
                        dict(door, into=dict(into, fit=[fit[0] + 0.00001, fit[1]])), dict(door, into=dict(into, at=[x, y]))):
                with self.assertRaises(settle_input.NoSettleInput):
                    settle_input.land_rects({front: dict(field, portals=[bad]), room: home})

    def test_single_model(self):
        data = {"rooms": {r: {"house_in_place": {}, "house_model": "old", "props": [1]} for r in ("104817", "110528", "104543", "118007", "105513", "110492")}}
        with self.assertRaisesRegex(ValueError, "competing"):
            overlay.bind_rooms(data, None)
        for site in outer_crowns.land_plots().values():
            data["rooms"][site["room"]]["house_model"] = site["replaces"][-1]
        overlay.bind_rooms(data, None)
        for room in ("104817", "110528", "104543", "118007", "105513"):
            self.assertEqual(data["rooms"][room], {"props": [1]})
        self.assertEqual(data["rooms"]["110492"]["house_model"], "old")

    def test_thresholds(self):
        step = SimpleNamespace(layout=Mock(), overlay=Mock())
        step.layout.of.return_value = {}
        step.overlay.rooms.return_value = {}
        rows = {f"space:{room}": dict(side_plot("south"), room=room, plot=[10.28125, 20.0, 0.4375, 0.4375, 0]) for room in ("2", "3")}
        depths = {"2": 4.4, "3": 4.6}
        for key, site in rows.items():
            room, front = site["room"], site["front"]
            edge = {"a": front, "b": room, "dir_a": "south", "dir_b": "north", "exit_a": True, "exit_b": True,
                    "key": f"{front}:south|{room}:north", "way_kind": "portal",
                    "portal": {"space": key, "face": "a", "look": "model", "piece": "house", "by": "front"}}
            with self.subTest(room=room), patch.object(outer_crowns, "land_plots", return_value=rows):
                for f, rid, spot in (("a", front, [0, -1]), ("b", room, [0, 8])):
                    face = way_sides.face_of(step, edge, f, rid, {}, [1.5, 2.7], 1)
                    self.assertEqual(face["window"]["at"], spot)
                    self.assertTrue(face["exit"])
                x, y, w, h, _ = site["plot"]
                cx, cy = x + w / 2, y + h / 2
                plates = {front: {"c": [cx, y + 0.5], "f": 10}, room: {"c": [cx, cy], "middle": [cx, cy], "part": [w * 16, h * 16], "f": 9.2}}
                depth = depths[room]
                plan = {"way": edge["key"], "rooms": [room], "door_side": "north", "door_foot": [0, 0, -depth / 2], "look": {"length": 5.8, "depth": depth}}
                mouth = building_fronts.fronts_of([edge])[0]
                with self.assertRaisesRegex(ValueError, "threshold"):
                    building_fronts.on_stamp(mouth, plates, site, dict(plan, door_foot=[1, 0, -depth / 2]))
                row = building_fronts.on_stamp(mouth, plates, site, plan)
                west, south, east, north = house_faults.box_cells(row, "s", plates[front])
                self.assertEqual(north, y + h)
                self.assertAlmostEqual((east - west) * 16, 5.8)
                self.assertAlmostEqual((north - south) * 16, depth)
                self.assertGreaterEqual(south, y)
                self.assertEqual(row["rise"], -0.8)
