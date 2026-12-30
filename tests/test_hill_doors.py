import unittest
from types import SimpleNamespace
from unittest import mock

from bake.coarse_plan import plan_world
from bake.edges import portals, way_sides
from bake.layout_rooms import layout_emit
from bake.side_pieces import side_frames, side_portals
from tests.test_door_local_parity import world_of
from tests.test_side_frames import decoded, fact, land_result
from tests.test_side_kits import stone


def outside_portal(step, room, direction, far, hillside=True, footprint="none"):
    source = SimpleNamespace(rooms=step.catalogue.rooms)
    found = {"room": room, "dir": direction, "front": True, "space": "home" + room, "look": "door", "by": "front"}
    with mock.patch.object(layout_emit, "entered_space", return_value={"footprint_by": footprint}), \
            mock.patch.object(layout_emit.ml, "beside", return_value=[far]), \
            mock.patch.object(layout_emit.town_hill, "stands", return_value=hillside):
        return layout_emit.portal_view(source, found)


def outside_edge(step, room, home, direction, back):
    face = stone(look="timber")
    gate = {"file": "look/timber/gate", "drawn": "wallkits/timber/gate", "of": "gate", "family": "worked", "piece": "gate", "kit": "",
            "opening": {"width": 2.95, "height": 3.5, "shape": "square", "depth": 1.3}}
    edge = {"key": f"{room}:{direction}|{home}:{back}", "a": room, "b": home, "exit_a": True, "exit_b": True,
            "dir_a": direction, "dir_b": back, "kind": "drawn", "way_kind": "portal", "passage": "into-space",
            "door": {"leaf": "timber_gate", "material": "timber", "size": 1.0}, "kit_a": face, "doorway": gate,
            "kit_b": stone("building", look="timber", roofed=True), "class_pair": "land>indoors/into-space",
            "closure_a": {"kind": "stone", "door": True, "opening": True}}
    edge["portal"] = portals.Portals(step).of(edge, True)
    edge["portal"]["piece"] = "door"
    return edge


class HillDoors(unittest.TestCase):
    def setUp(self):
        self.step = world_of({"1": {"cell": [0, -1, 0], "size": [1, 3], "exits": {"up": "2", "north": "3"}},
                              "2": {"cell": [0, 3, 0], "size": [1, 5], "exits": {"down": "1", "south": "4"}},
                              "3": {"cell": [6, 0, 0], "exits": {"south": "1"}},
                              "4": {"cell": [8, 0, 0], "exits": {"north": "2"}}})
        for rid, direction in (("1", "north"), ("2", "south"), ("3", "south"), ("4", "north")):
            self.step.catalogue.exits_of(rid)[direction]["flags"].append("DOOR")
            self.step.layout.of(rid)["frame"] = "space:town" if rid in ("1", "2") else "space:home" + rid

    def test_only_meeting_floors_share_the_opening_across_storeys(self):
        for meet, stairs in ((True, False), (False, False), (True, True)):
            with self.subTest(meet=meet, stairs=stairs):
                step = world_of({"1": {"cell": [0, 0, 0], "exits": {"north": "2"}},
                                 "2": {"cell": [0, 1, 1], "centre": [0.25, 1], "size": [0.5, 1], "exits": {"south": "1"}}})
                if stairs:
                    step.overlay.rooms = lambda: {"1": {"ways": {"north": "stairs"}}}
                step.layout.of("1").update(frame="space:town", beside=[[], ["2"] if meet and not stairs else [], [], []])
                step.layout.of("2").update(frame="space:town", beside=[[], [], [], ["1"] if meet and not stairs else []])
                closure = {"kind": "none", "door": False, "opening": True, "mouth": False}
                edge = {"key": "1:north|2:south", "a": "1", "b": "2", "exit_a": True, "exit_b": True,
                        "dir_a": "north", "dir_b": "south", "kind": "drawn", "way_kind": "portal", "passage": "into-space",
                        "portal": {"piece": "door", "face": "a", "look": "door", "by": "plain"},
                        "class_pair": "city>indoors/into-space", "closure_a": closure, "closure_b": closure}
                row = way_sides.row(step, edge)
                self.assertEqual(row["faces"]["a"]["window"]["at"], [4 if meet else 0, 8])
                self.assertEqual(row["faces"]["b"]["window"]["at"], [0, -8])
                rooms = {"1": [-0.5, -0.5, 1, 1, 0, 0, 1, "k-kk", "roofed", "CITY"],
                         "2": [0, 0.5, 0.5, 1, 1, 0, 1, "k-k-", "open", "INDOORS"]}
                table = {"frames": {"space:town": {"rooms": rooms, "kind": "portal"}}, "edges": [edge], "sides": {"rows": {edge["key"]: row}}}
                world = plan_world.make_world({"1": fact("CITY"), "2": fact("INDOORS")})
                world["way_sides"] = table["sides"]["rows"]
                frames = side_frames.lay_frames(world, table, edges=side_portals.split(world, table))
                drawn = {k: v["entrance"]["at"] for f in frames for k, v in f["result"]["composed"].items() if v.get("entrance")}
                self.assertEqual(drawn["1:north|"][0], 12 if meet else 8)
                self.assertEqual(drawn["2:south|"][0], 12)
                header, _ = decoded(side_frames.encode(land_result(), frames))
                if meet:
                    self.assertEqual(header["split_spans"], {"1:north|": [0, 0.5], "2:south|": [0, 0.5]})
                    self.assertEqual(header["rests"]["rest:north/1#0"], [-0.5, 0])
                else:
                    self.assertNotIn("split_spans", header)

    def test_only_a_door_on_the_side_crossed_on_foot_moves(self):
        for far, slope, footprint in (("3", True, "none"), ("2", False, "none"), ("2", True, "house")):
            self.assertNotIn("hill_across", outside_portal(self.step, "1", "north", far, slope, footprint))

    def test_the_lower_and_upper_fronts_use_the_shared_span_when_the_widths_differ(self):
        self.step.layout.of("1").update(size=[2, 3], centre=[-0.5, -1])
        entry = portals.hill_flank(self.step.layout, "1", "2", "north")
        far = portals.hill_flank(self.step.layout, "2", "1", "south")
        self.assertAlmostEqual(-24 + 32 * entry[1], -2)
        self.assertAlmostEqual(-8 + 16 * far[0], 2)
        self.step.layout.of("2")["size"] = [0.5, 5]
        self.assertIsNone(portals.hill_flank(self.step.layout, "1", "2", "north"))

    def test_a_west_to_east_climb_leaves_each_front_on_the_left(self):
        self.step.layout.of("1").update(size=[2, 1], centre=[-1, 0])
        self.step.layout.of("2").update(size=[4, 1], centre=[2, 0])
        self.assertEqual(portals.hill_flank(self.step.layout, "1", "2", "east"), [0.625, 1])
        self.assertEqual(portals.hill_flank(self.step.layout, "2", "1", "west"), [0, 0.375])

    def test_both_doors_hang_in_their_own_gates_clear_of_the_climb(self):
        rows, edges = {}, []
        for rid, home, far, side, back, offset in (("1", "3", "2", "north", "south", -5), ("2", "4", "1", "south", "north", 5)):
            self.step.layout.of(rid)["portals"] = [outside_portal(self.step, rid, side, far)]
            edge = outside_edge(self.step, rid, home, side, back)
            row = way_sides.row(self.step, edge)
            self.assertEqual(row["states"], ["open", "closed"])
            self.assertEqual(row["faces"]["a"]["window"]["at"][0], offset)
            self.assertEqual(row["faces"]["b"]["window"]["at"][0], 0)
            rows[edge["key"]] = row
            edges.append(side_portals.one_face(edge, "a"))
            inside = side_portals.one_face(edge, "b")
            self.assertNotIn("stretch", side_frames.hill_front({}, inside))
        world = plan_world.make_world({"1": fact("FIELD"), "2": fact("ROAD")})
        world["way_sides"] = rows
        rooms = {"1": [-0.5, -2.5, 1, 3, 0, 0, 1, "-k--"], "2": [-0.5, 0.5, 1, 5, 0, 0, 1, "---k"]}
        table = {"frames": {"space:town": {"rooms": rooms, "kind": "portal"}}, "edges": edges}
        frame, = side_frames.lay_frames(world, table)
        result = frame["result"]
        header, _ = decoded(side_frames.encode(land_result(), [frame]))
        self.assertEqual(header["split_spans"], {"1:north|": [-0.5, -0.125], "2:south|": [0.125, 0.5]})
        self.assertFalse(any(result["failures"].values()), result["failures"])
        for edge in edges:
            gates = [p for p in result["pieces"][edge["key"]] if p.role == "kit_door"]
            self.assertEqual(len(gates), 1)
            self.assertAlmostEqual(gates[0].x, rows[edge["edge"]]["faces"]["a"]["window"]["at"][0])
        for pieces in result["pieces"].values():
            for piece in pieces:
                self.assertGreaterEqual(abs(piece.x) - piece.ar, 1.95)
