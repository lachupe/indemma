"""FIX.500: a trail room is painted with a trail, whatever its terrain and its exits' ROAD flags; a way between two trail rooms that do not
meet is painted over the land between; a HILLS room whose words say grass shows grass (bake/rooms/trail_rooms.py, surface_paint._edge_lines()).

Rules on made-up rooms, and one contract over the map when it is on this machine: no trail-named room of the land without a trail painted
at its end of a walked way (the map's grid, the bake's own pairing; no baked file is read)."""
from __future__ import annotations

import os
import sys
import types
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from bake.shared import paths as store_paths  # noqa: E402
from bake.paint import surface_paint as sp  # noqa: E402
from bake.rooms import trail_rooms as tr  # noqa: E402
from bake.surface.surface_corridors import walked_pairs  # noqa: E402
from bake.surface.surface_plates import RectIndex  # noqa: E402
from bake.shared.surface_recipe import CLASS_OF  # noqa: E402

TRAIL_KIND = 0.45          # the kind from which the land draws a trail's width (surface_paint.path_half())
COMPASS = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up", "d": "down"}


def room(i, x, y, name="Hills", terrain="HILLS", exits=(), desc=""):
    """A room record as surface_plates.make_rooms() gives one, one cell at (x, y)."""
    return {"id": i, "name": name, "terrain": terrain, "desc": desc, "cls": CLASS_OF.get(terrain, "field"), "kind": "blob",
            "rect": (x - 0.5, y - 0.5, 1.0, 1.0), "cx": float(x), "cy": float(y), "f": 0.0,
            "exits": [(d, [t], set(flags)) for d, t, flags in exits]}


def context(rooms):
    """The paint's context for `rooms`: the walked pairs as touching corridors, a plate at each room's centre."""
    pairs = walked_pairs(rooms, {})
    recs = [{"a": a, "b": b, "touching": True} for a, b in sorted(pairs, key=lambda k: (int(k[0]), int(k[1])))]
    plates = {i: {"ci": r["cx"] * 8.0, "cj": -r["cy"] * 8.0} for i, r in rooms.items()}
    return types.SimpleNamespace(rooms=rooms, bridges={}, corridor_records=recs, plate_by_id=plates, index=RectIndex(rooms), site_roads={})


def end_kind(edge, rid):
    return float(edge["kind"][0] if edge["a"] == rid else edge["kind"][-1])


class TrailRules(unittest.TestCase):
    def test_trail_names(self):
        for name in ("An Overgrown Trail around the Hills", "Farm Track", "Cart Tracks through the Field", "A Path to an Old Rope Bridge",
                     "End of the Trail", "On the Old Tracks", "Joining of Paths", "Meeting of the Trails", "Intersecting Paths",
                     "A Crossing of Trails"):
            self.assertTrue(tr.trail_name(name), name)
        for name in ("Off the Track", "Hills above a Track", "Wetland beside the Track", "Bear Tracks on the Grass", "Cluster of Tracks",
                     "A Track of Rowans", "A Small Hill", "Hill Overlooking a Trail", "Beside the Intersection of Trails",
                     "Rough Grassland near the Trails", "Bluff Overlooking Two Trails"):
            self.assertFalse(tr.trail_name(name), name)

    def test_two_trail_rooms_walk_a_trail_without_road_flags(self):
        rooms = {"1": room("1", 0, 0, "An Overgrown Trail", exits=[("east", "2", ())]),
                 "2": room("2", 1, 0, "A Trail along the Hills", exits=[("west", "1", ())])}
        (edge,) = sp._edge_lines(context(rooms))
        self.assertEqual(edge["rank"], 1)
        self.assertGreaterEqual(float(edge["kind"].min()), TRAIL_KIND)

    def test_a_hand_trodden_side_walks_a_trail_on_open_land(self):
        here = room("1", 0, 0, exits=[("east", "2", ())])
        there = room("2", 1, 0, exits=[("west", "1", ())])
        here["trodden"] = ["east"]
        self.assertEqual(sp.way_of(here, there), "trail")
        self.assertEqual(sp.way_of(there, here), "trail")
        here["terrain"] = "INDOORS"
        self.assertEqual(sp.way_of(here, there), "")

    def test_where_paths_join_the_trail_runs_through(self):
        """MAPEDIT.802 (593): a room named for paths meeting joins its trail neighbours' trails, no ROAD flags, no words needed."""
        rooms = {"1": room("1", -1, 0, "Bend in the Path", "FIELD", exits=[("east", "2", ())]),
                 "2": room("2", 0, 0, "Joining of Paths", "FIELD", exits=[("west", "1", ()), ("east", "3", ())]),
                 "3": room("3", 1, 0, "Track Bordering a Forest", "FIELD", exits=[("west", "2", ())])}
        edges = sp._edge_lines(context(rooms))
        self.assertEqual(sorted((e["a"], e["b"]) for e in edges), [("1", "2"), ("2", "3")])
        for edge in edges:
            self.assertGreaterEqual(float(edge["kind"].min()), TRAIL_KIND)

    def test_a_trail_room_has_a_trail_at_its_end_of_a_plain_walk(self):
        rooms = {"1": room("1", 0, 0, "An Overgrown Trail around the Hills", exits=[("east", "2", ())]),
                 "2": room("2", 1, 0, "A Small Hill", exits=[("west", "1", ())])}
        (edge,) = sp._edge_lines(context(rooms))
        self.assertGreaterEqual(end_kind(edge, "1"), TRAIL_KIND)
        self.assertLess(end_kind(edge, "2"), TRAIL_KIND)

    def test_a_trail_runs_straight_through_not_out_of_every_exit(self):
        """FIX.553 (13709 runs N-S): a trail room walked four ways draws its trail on to the straight way on, not a crossroads."""
        rooms = {"1": room("1", 0, 0, "A Trail through the Field", "FIELD",
                           exits=[("north", "2", ("ROAD",)), ("south", "3", ()), ("east", "4", ()), ("west", "5", ())]),
                 "2": room("2", 0, -1, "A Field", "FIELD", exits=[("south", "1", ("ROAD",))]),
                 "3": room("3", 0, 1, "A Field", "FIELD", exits=[("north", "1", ())]),
                 "4": room("4", 1, 0, "A Field", "FIELD", exits=[("west", "1", ())]),
                 "5": room("5", -1, 0, "A Field", "FIELD", exits=[("east", "1", ())])}
        kinds = {e["b"] if e["a"] == "1" else e["a"]: end_kind(e, "1") for e in sp._edge_lines(context(rooms))}
        self.assertGreaterEqual(kinds["2"], TRAIL_KIND)
        self.assertGreaterEqual(kinds["3"], TRAIL_KIND)
        self.assertLess(kinds["4"], TRAIL_KIND)
        self.assertLess(kinds["5"], TRAIL_KIND)
        # no marked way: the straightest pair of exits carries it
        for r in rooms.values():
            r["exits"] = [(d, t, set()) for d, t, _f in r["exits"]]
        rooms["4"]["cx"], rooms["4"]["rect"] = 1.0, (0.5, -1.0, 1.0, 1.0)
        rooms["4"]["cy"] = -0.5
        kinds = {e["b"] if e["a"] == "1" else e["a"]: end_kind(e, "1") for e in sp._edge_lines(context(rooms))}
        self.assertEqual(sorted(k for k, v in kinds.items() if v >= TRAIL_KIND), ["2", "3"])

    def test_a_trail_that_ends_joins_the_way_beside_as_a_t(self):
        """FIX.553 (the user, 2026-11-18): a trail's last room draws its arm into the room of another way it leads to, both ends a trail."""
        rooms = {"1": room("1", 0, 0, "A Trail through the Field", "FIELD",
                           exits=[("north", "2", ("ROAD",)), ("south", "3", ()), ("east", "4", ())]),
                 "2": room("2", 0, -1, "A Trail", "FIELD", exits=[("south", "1", ("ROAD",))]),
                 "3": room("3", 0, 1, "A Track", "ROAD", exits=[("north", "1", ()), ("east", "5", ())]),
                 "4": room("4", 1, 0, "A Field", "FIELD", exits=[("west", "1", ())]),
                 "5": room("5", 1, 1, "A Track", "ROAD", exits=[("west", "3", ())])}
        edges = {tuple(sorted((e["a"], e["b"]))): e for e in sp._edge_lines(context(rooms))}
        self.assertGreaterEqual(end_kind(edges[("1", "3")], "1"), TRAIL_KIND)
        self.assertGreaterEqual(end_kind(edges[("1", "3")], "3"), TRAIL_KIND)
        self.assertLess(end_kind(edges[("1", "4")], "1"), TRAIL_KIND)

    def test_a_trail_ends_at_a_crossing_of_marked_ways_not_in_the_walk_beyond(self):
        """13716: the trail from the north meets the east-west way there as a T, not paired with the plain walk south."""
        rooms = {"1": room("1", 0, 0, "Crossing in the Trail", "FIELD",
                           exits=[("north", "2", ("ROAD",)), ("east", "3", ("ROAD",)), ("west", "4", ("ROAD",)), ("south", "5", ())]),
                 "2": room("2", 0, -1, "A Trail", "FIELD", exits=[("south", "1", ("ROAD",))]),
                 "3": room("3", 1, 0, "A Trail", "FIELD", exits=[("west", "1", ("ROAD",))]),
                 "4": room("4", -1, 0, "A Trail", "FIELD", exits=[("east", "1", ("ROAD",))]),
                 "5": room("5", 0, 1, "A Field", "FIELD", exits=[("north", "1", ())])}
        edges = sp._edge_lines(context(rooms))
        _routes, partner = sp.way_routes(edges)
        index = {tuple(sorted((e["a"], e["b"]))): k for k, e in enumerate(edges)}
        north = (index[("1", "2")], "a" if edges[index[("1", "2")]]["a"] == "1" else "b")
        south = index[("1", "5")]
        self.assertNotEqual(partner.get(north, (None,))[0], south)

    def test_a_way_between_trail_rooms_that_do_not_meet_is_painted(self):
        rooms = {"1": room("1", 3, 0, "A Trail along the Hills", exits=[("west", "2", ("ROAD",))]),
                 "2": room("2", 0, -1, "A Lost Trail", "FIELD", exits=[("east", "1", ("ROAD",))])}
        edges = sp._edge_lines(context(rooms))
        self.assertEqual([(e["a"], e["b"]) for e in edges], [("1", "2")])
        self.assertGreaterEqual(float(edges[0]["kind"].min()), TRAIL_KIND)

    def test_no_far_way_between_plain_rooms_over_water_or_too_far(self):
        plain = {"1": room("1", 3, 0, exits=[("west", "2", ())]), "2": room("2", 0, 0, exits=[("east", "1", ())])}
        self.assertEqual(sp._edge_lines(context(plain)), [])
        wet = {"1": room("1", 3, 0, "A Trail", exits=[("west", "2", ())]), "2": room("2", 0, 0, "A Trail", exits=[("east", "1", ())]),
               "3": room("3", 1.5, 0, "A River", "WATER")}
        self.assertEqual(sp._edge_lines(context(wet)), [])
        far = {"1": room("1", 9, 0, "A Trail", exits=[("west", "2", ())]), "2": room("2", 0, 0, "A Trail", exits=[("east", "1", ())])}
        self.assertEqual(sp._edge_lines(context(far)), [])

    def test_grassy_hills_show_grass(self):
        self.assertLess(tr.hills_stony(room("1", 0, 0, desc="Along the hill is a lot of lush grass growing.")), 0.5)
        self.assertEqual(tr.hills_stony(room("1", 0, 0, desc="Little grass grows on these stony slopes.")), 0.5)
        self.assertEqual(tr.hills_stony(room("1", 0, 0, desc="Bare rock and gravel.")), 0.5)


class TrailMapContract(unittest.TestCase):
    def test_no_trail_named_land_room_without_a_trail(self):
        path = store_paths.map_path()
        if not path or not os.path.exists(path):
            self.skipTest("no map on this machine")
        from bake.inputs import room_reading as rr
        mm = rr.load(path)
        rooms = {}
        for i, m in mm.items():
            x, y, z = m["at"]
            if z != 0 or rr.deathtrap(m):
                continue
            rooms[str(i)] = room(str(i), x, y, m["name"] or "", m["terrain"] or "FIELD",
                                 [(COMPASS.get(d, d), str(t), m["xf"].get(d, ())) for d, ts in m["exs"].items() for t in ts],
                                 m["desc"] or "")
        edges = sp._edge_lines(context(rooms))
        trail_at = {}
        for e in edges:
            for rid in (e["a"], e["b"]):
                trail_at[rid] = max(trail_at.get(rid, 0.0), end_kind(e, rid))
        bare = sorted((i for i, r in rooms.items() if tr.trail_room(r) and i in trail_at and trail_at[i] < TRAIL_KIND), key=int)
        self.assertEqual(bare, [], "trail-named rooms of the land walked but painted with no trail")


if __name__ == "__main__":
    unittest.main()
