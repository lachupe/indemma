"""The walls of places (FIX.532): bake/tools/place_walls_census.py's rules on made rows, and the shipped bake's counts against
tests/place_walls_ratchet.json (each only falls): no side with no exit of a town or another place is left bare, lies on the interface
beside a town, or has a kit wall cut for a way that is not its own.

    python3 -m unittest tests.test_place_walls
"""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.tools import place_walls_census as census  # noqa: E402
from tests.old_bake_support import needs_bake  # noqa: E402


def closed(a, side, b="", **more):
    back = census.OPPOSITE[side]
    return dict({"a": a, "dir_a": side, "kind": "closed", "key": "%s:%s|%s" % (a, side, b + ":" + back if b else "")}, **({"b": b, "dir_b": back} if b else {}), **more)


def wall(x0, y0, x1, y1, kit=True, h=4.0, step=4.0):
    """Closing pieces (x, y, diameter, height, kit) end to end along a line."""
    n = max(1, int(round(max(abs(x1 - x0), abs(y1 - y0)) / step)))
    return [(x0 + (x1 - x0) * (i + 0.5) / n, y0 + (y1 - y0) * (i + 0.5) / n, step, h, kit) for i in range(n)]


class Rules(unittest.TestCase):
    def setUp(self):
        # a town of two rooms side by side (t1 west of t2), a house h north of t1 that is no room of the town
        self.rects = {"t1": [0.5, 0.5, 1.0, 1.0], "t2": [1.5, 0.5, 1.0, 1.0]}
        self.places = {"space:town": {"kind": "portal", "town": True, "rooms": dict(self.rects)}}
        self.of = {"t1": "space:town", "t2": "space:town"}

    def rows(self, edges, head, spans):
        table = {"edges": edges, "world": {}, "frames": {"space:town": {"rooms": {k: v + [0, 0.0, 1.0] for k, v in self.rects.items()}}}}
        head = dict({"held": {}, "edges": [], "city": [], "interface": []}, **head)
        return {r["key"]: r for r in census.census(table, head, spans, self.places, self.of)}

    def test_each_side_with_no_exit_has_one_bucket(self):
        edges = [closed("t1", "north"), closed("t1", "south"), closed("t1", "west"), closed("t1", "east", "t2"),
                 closed("t2", "north"), closed("t2", "south"), closed("t2", "east")]
        spans = {"t1:north|": wall(8, 24, 24, 24), "t1:south|": wall(8, 8, 16, 8) + wall(20, 8, 24, 8),      # whole; a gap of 4 at 16..20
                 "t1:east|t2:west": wall(24, 8, 24, 24, kit=False, h=census.CLOSE_H / 2 + 0.05) * 2,
                 "t2:north|": wall(24, 24, 40, 24, kit=False, h=0.5)}                                      # one low course: closes nothing
        head = {"held": {"t2:south|": "unstated", "t2:east|": "model"}, "interface": ["t1:west|"], "twin_ways": {}}
        got = {k: r["bucket"] for k, r in self.rows(edges, head, spans).items()}
        self.assertEqual(got, {"t1:north|": "kit", "t1:south|": "kit_gap", "t1:west|": "interface", "t1:east|t2:west": "course",
                               "t2:north|": "course_gap", "t2:south|": "bare", "t2:east|": "reason"})

    def test_a_gap_left_for_a_twins_way_is_listed_as_the_layouts(self):
        edges, spans = [closed("t1", "south")], {"t1:south|": wall(8, 8, 16, 8) + wall(20, 8, 24, 8)}
        rows = self.rows(edges, {"twin_ways": {"t1:south|": ["x:north|"]}}, spans)
        self.assertEqual(rows["t1:south|"]["bucket"], "twin")

    def test_a_side_with_a_way_is_no_walls_and_an_inner_side_counts_once(self):
        edges = [dict(closed("t1", "north"), kind="opening"), closed("t1", "east", "t2"), dict(closed("t2", "east"), kind="void")]
        rows = self.rows(edges, {}, {})
        self.assertEqual(sorted(rows), ["t1:east|t2:west"])
        self.assertEqual(rows["t1:east|t2:west"]["where"], "inner")

    def test_an_open_by_on_the_closure_is_a_reason(self):
        rows = self.rows([closed("t1", "north", closure_a={"kind": "none", "open_by": "waterfront"})], {"held": {"t1:north|": "unstated"}}, {})
        self.assertEqual((rows["t1:north|"]["bucket"], rows["t1:north|"]["why"]), ("reason", "waterfront"))

    def test_a_long_sides_edge_is_measured_on_its_own_stretch(self):
        # t1 two cells long (0.5..2.5) with a room across each half: the wall of one half is whole though the other half has none
        self.places["space:town"]["rooms"] = {"t1": [0.5, 0.5, 2.0, 1.0], "n1": [0.5, 1.5, 1.0, 1.0], "n2": [1.5, 1.5, 1.0, 1.0]}
        self.rects = self.places["space:town"]["rooms"]
        self.of.update(n1="space:town", n2="space:town")
        edges = [closed("t1", "north", "n1"), closed("t1", "north", "n2")]
        rows = self.rows(edges, {}, {"t1:north|n1:south": wall(8, 24, 24, 24), "t1:north|n2:south": wall(24, 24, 32, 24)})
        self.assertEqual((rows["t1:north|n1:south"]["bucket"], rows["t1:north|n2:south"]["bucket"]), ("kit", "kit_gap"))


class Buildings(unittest.TestCase):
    """FIX.616: the buildings' census: a building's side with no exit is a wall only where a kit's wall, its twin's or the city's stands."""
    def test_verdicts_and_causes(self):
        table = {"edges": [closed("h", "north"), closed("h", "east"), closed("r", "north", outdoors_a=True), closed("t", "north", outdoors_a=True),
                           closed("h", "south"), closed("f", "north")]}
        rows = [{"place": "p", "kind": "miniature", "town": False, "room": r, "dir": d, "key": "%s:%s|" % (r, d), "where": "outer", "bucket": b, "gap": 0.0, "why": w}
                for r, d, b, w in (("h", "north", "kit", ""), ("h", "east", "course", ""), ("r", "north", "course", ""), ("t", "north", "reason", "drop"),
                                   ("h", "south", "reason", "twin"), ("f", "north", "course", ""))]
        terrain = {"h": "INDOORS", "r": "INDOORS", "t": "INDOORS", "f": "FIELD"}
        names = {"h": "A Hut", "r": "Ruined Hut", "t": "Top of the Tower", "f": "A Field"}
        got = {(r["room"], r["dir"]): (r["verdict"], r["cause"]) for r in census.building_census(table, rows, terrain, names)}
        self.assertEqual(got, {("h", "north"): ("wall", ""), ("h", "east"): ("no_wall", "course"), ("r", "north"): ("no_wall", "open sky, names a building"),
                               ("t", "north"): ("no_wall", "open sky, an open place"), ("h", "south"): ("wall", "")})


class Ratchet(unittest.TestCase):
    @needs_bake
    def test_the_shipped_places_hold_the_ratchet(self):
        world = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
        if not (os.path.exists(os.path.join(world, "side_pieces.bin")) and os.path.exists(os.path.join(world, "edges.json.gz"))):
            self.skipTest("no side_pieces.bin or edges.json.gz")
        from bake.shared import mapxml
        head, _ = census.read_pieces(os.path.join(world, "side_pieces.bin"))
        if "over_ways" not in head:
            self.skipTest("a side_pieces.bin from before FIX.532 (no over_ways in its header)")
        with open(os.path.join(ROOT, "tests", "place_walls_ratchet.json"), encoding="utf-8") as handle:
            most = json.load(handle)["most"]
        rows, _ = census.run(world, mapxml.default_map(), os.path.join(ROOT, "data", "overlays", "found.json"))
        got = census.ratchet_counts(rows)
        for name, n in sorted(got.items()):
            # Report only (the user, 2026-11-15: a count held near its shipped value is useless): never fails on a count.
            worst = sorted(r["key"] for r in rows if r["bucket"] == name.split("/")[1])[:8]
            if name not in most or n > most[name]:
                print("place walls: %s %d sides > %d (report only); e.g. %s" % (name, n, most.get(name, 0), worst), file=sys.stderr)

    @needs_bake
    def test_the_shipped_rings_hold_the_ratchet(self):
        """FIX.535: every side of a town's outline carries its ring or a stated exception, no ring's piece stands off the outline or on an
        excepted side, and every way out of a walled town or a miniature is drawn."""
        world = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
        if not (os.path.exists(os.path.join(world, "side_pieces.bin")) and os.path.exists(os.path.join(world, "edges.json.gz"))):
            self.skipTest("no side_pieces.bin or edges.json.gz")
        from bake.shared import mapxml
        head, _ = census.read_pieces(os.path.join(world, "side_pieces.bin"))
        if "ring" not in head:
            self.skipTest("a side_pieces.bin from before FIX.535 (no ring in its header)")
        with open(os.path.join(ROOT, "tests", "place_walls_ratchet.json"), encoding="utf-8") as handle:
            most = json.load(handle)["most"]
        _rows, _places, (count, keys) = census.run(world, mapxml.default_map(), os.path.join(ROOT, "data", "overlays", "found.json"), ring=True)
        for name in census.RING_WRONG:
            self.assertLessEqual(count[name], most["ring/" + name], "%s: %d > %d (only falls); e.g. %s" % (name, count[name], most["ring/" + name], keys.get(name, [])[:8]))


class RingRules(unittest.TestCase):
    """ring_census() on made rows: the header's `ring` ([kind, why no ring, gate, laid]) against the keys with a ring's piece."""

    def count(self, ring, with_ring, edges=(), bucket=None):
        head = {"ring": ring, "edges": list(with_ring), "held": {}, "city": [], "interface": [], "entrances": {}}
        rows = [{"key": k, "bucket": b} for k, b in (bucket or {}).items()]
        return census.ring_census({"edges": list(edges)}, head, set(with_ring), rows, {}, {}, {})[0]

    def test_an_outline_side_without_its_ring_and_a_ring_off_the_outline_are_wrong(self):
        ring = {"a:north|": ["stone", "", 0, 1], "a:south|": ["stone", "", 0, 0], "a:west|": ["stone", "waterfront", 0, 0], "a:east|": ["stone", "", 1, 0],
                "b:north|": ["hedge", "", 0, 0], "b:south|": ["stone", "sea", 0, 0]}
        got = self.count(ring, {"b:south|", "c:north|"}, bucket={"b:north|": "bare"})
        self.assertEqual((got["ring_missing"], got["ring_inner"], got["ring_on_exception"], got["gate_missing"]), (3, 1, 1, 1))      # a:north says laid, nothing stands

    SPIKES = "wooden spikes that continue another ten feet into the air"

    def parapets(self, edge, pieces, words):
        import numpy as np
        head = {"edges": [edge["key"]], "meshes": ["Palisade_Run_Village", "Town_Wall_A"]}
        rec = np.array([(0, mesh, high) for mesh, high in pieces], [("edge", "i4"), ("mesh", "i4"), ("h", "i4")])
        return census.spike_parapets({"edges": [edge]}, head, rec, words)

    def test_only_a_battlements_own_stakes_are_a_parapet(self):
        side, words = closed("f", "north"), {"f": self.SPIKES, "g": "a wooden wall"}
        self.assertEqual(self.parapets(side, [(0, 305)], words), {"f:north|"})
        self.assertEqual(self.parapets(side, [(0, 305), (1, 305)], words), set())
        self.assertEqual(self.parapets(side, [(1, 305)], words), set())
        self.assertEqual(self.parapets(side, [(0, 260)], words), set())
        self.assertEqual(self.parapets(dict(side, kind="opening"), [(0, 305)], words), set())
        self.assertEqual(self.parapets(closed("g", "north"), [(0, 305)], words), set())
        self.assertEqual(self.parapets(closed("g", "north", "f"), [(0, 305)], words), set())

    def test_a_parapet_is_no_ring_piece_but_one_on_the_outline_between_two_rooms_of_the_town_is(self):
        edge = closed("f", "north", "g")
        for ring, wrong in (({}, 0), ({edge["key"]: ["palisade", "", 0, 1]}, 1)):
            head = {"ring": ring, "edges": [edge["key"]]}
            count, _ = census.ring_census({"edges": [edge]}, head, {edge["key"]}, [], {}, {"f": "t", "g": "t"}, {"f": census.CITY, "g": census.CITY}, {edge["key"]})
            self.assertEqual(count["ring_inner"], wrong)

    def test_a_whole_ring_counts_nothing(self):
        ring = {"a:north|": ["stone", "", 0, 1], "a:south|": ["palisade", "", 1, 1], "a:west|": ["stone", "bridge", 0, 0], "b:north|": ["fence", "", 0, 1]}
        ring["a:south|"] = ["palisade", "", 1, 1, "space:t", "ring:town/a#0"]
        got = self.count(ring, {"a:north|", "ring:town/a#0"}, bucket={"b:north|": "course"})
        self.assertEqual([got[n] for n in census.RING_WRONG], [0, 0, 0, 0, 0, 0])

    def test_a_settlement_none_of_whose_outline_carries_its_ring_is_wrong(self):
        # FIX.536 (the user, 2026-11-15: "It is in general always a ring, except for exceptions")
        head = {"ring": {"a:north|": ["palisade", "", 0, 1, "space:camp"], "b:north|": ["palisade", "", 0, 0, "space:bare"], "b:south|": ["palisade", "waterfront", 0, 0, "space:bare"]},
                "ring_towns": {"space:camp": ["palisade", "default", 4], "space:bare": ["palisade", "default", 3], "space:trees": ["hedge", "hand", 9]},
                "edges": ["a:north|"], "held": {}, "city": [], "interface": [], "entrances": {}}
        count, keys = census.ring_census({"edges": []}, head, {"a:north|"}, [], {}, {}, {})
        self.assertEqual((count["towns"], count["town_no_ring"], count["towns_no_outline"]), (3, 1, 1))
        self.assertEqual(keys["town_no_ring"], ["space:bare"])

    def test_a_settlement_whose_every_side_is_a_gate_or_an_exception_is_not_wrong(self):
        # "always a ring, except for exceptions": a village at a bridge (Grey Havens 110559, 2026-12-05) whose one plain side's stones all stand
        # in the bridge's way (city_ring: "bridge") and whose other sides are gates, the bridge's and the waterfront: nothing of it may carry a ring
        head = {"ring": {"c:north|": ["low_wall", "bridge", 0, 0, "land:bridge"], "c:south|": ["low_wall", "", 1, 0, "land:bridge"],
                         "c:east|": ["low_wall", "waterfront", 0, 0, "land:bridge"], "d:north|": ["low_wall", "", 0, 0, "land:open"]},
                "ring_towns": {"land:bridge": ["low_wall", "default", 3], "land:open": ["low_wall", "default", 1]},
                "edges": [], "held": {}, "city": [], "interface": [], "entrances": {}}
        count, keys = census.ring_census({"edges": []}, head, set(), [], {}, {}, {})
        self.assertEqual((count["town_no_ring"], count["towns_all_excepted"]), (1, 1))
        self.assertEqual(keys["town_no_ring"], ["land:open"])       # a plain side unlaid is still a town with no ring


def corridor(cx=8.0, cy=16.0, s=1.0, frame=0, storey=0, lets=(), key="h:north|n:south"):
    """stage_ways() of one corridor as the side stage writes it (side_pieces.way_row(): exit_way()'s across a north side at (cx, cy), 2.6 wide
    and 4 each way across the line at scale `s`, the keys T3 lets stand in it)."""
    return census.stage_ways({"ways": [[key, frame, storey, 0, cx, cy, 0.0, 1.0, 1.3 * s, 4.0 * s, 0.4 * s, list(lets)]]})


class Miniatures(unittest.TestCase):
    """FEAT.360 (batch D1): the four miniature classes on made miniatures and made pieces; no map pins."""
    P = census.Piece

    def piece(self, x, y, key, mesh="thicket", role="cover", closes=True, d=4.0, frame=0):
        return self.P(frame, x, y, d, 1.0, closes, mesh.startswith("kit:"), False, role, mesh, key)

    def mini(self, rooms, footprint, plate=False, frame=""):
        return {"id": "space:m", "kind": "land", "display": "miniature", "family": "house", "frame": frame, "rooms": {r: (rect, 1.0) for r, rect in rooms.items()},
                "footprint": footprint, "plate": list(footprint) if plate is True else (plate or [])}

    def test_a_ways_row_without_room_bs_offset_is_measured_from_room_as_middle(self):
        # Room b (south, 1.5 cells wide) under room a (north, 1.25 cells, half a cell east): the edge's row holds room a's offset alone
        # (side_compose.along_of(): -2 from a's side middle), so b's window stands about a's middle on the shared line, not b's own.
        b, a = [0.0, 0.0, 1.5, 1.0], [0.5, -1.0, 1.25, 1.0]
        key = "A:north|B:south"
        _line, lo, hi = census.way_window(b, "south", key, {key: [-2.0, 4.0, "cleft", ""]}, room="B", other=a)
        self.assertEqual((lo, hi), (14.0, 18.0))       # a spans 8..28 on the line: middle 18, less 2
        # A face's own row is about its own middle.
        _line, lo, hi = census.way_window(b, "south", key, {"B:south|": [0.0, 4.0, "cleft", ""]}, room="B", other=a)
        self.assertEqual((lo, hi), (10.0, 14.0))

    def test_a_land_rooms_piece_along_the_footprint_is_a_land_side(self):
        # footprint cell (10, 10) spans units 152..168; a field room L's thicket stands on its edge, a kit's wall and a gate beside it do not count
        mini = self.mini({"h": [9.5, 9.5, 1.0, 1.0], "h2": [9.5, 10.5, 1.0, 1.0]}, [(10, 10)])
        ring = self.P(0, 163, 168, 4.0, 3.0, True, False, True, "enclosure", "Town_Wall_Run", "L4:south|")
        index = census.Pieces([self.piece(160, 168, "L:south|"), self.piece(161, 168, "L2:south|", mesh="kit:look/timber/wall", role="kit_wall"),
                               self.piece(162, 168, "L3:south|", mesh="kit:dungeon/gate", role="kit_door", closes=False), ring,
                               self.piece(160, 168, "h:north|h2:south"), self.piece(400, 400, "L5:east|")])
        got = census.land_sides(mini, index)
        self.assertEqual([r["key"] for r in got], ["L:south|"])
        self.assertEqual(got[0]["room"], "L")

    def test_a_land_side_meeting_the_footprint_at_a_corner_is_not_along_it(self):
        # FEAT.216 (bake/side_pieces/side_miniature.py on_footprint(), the side pass's rule): L's east side runs north from the footprint's corner (168, 168)
        mini = self.mini({"h": [9.5, 9.5, 1.0, 1.0]}, [(10, 10)])
        run = [self.piece(168, 168 + y, "L:east|") for y in range(1, 16, 2)]
        self.assertEqual(census.land_sides(mini, census.Pieces(run)), [])
        inside = [self.piece(155 + x, 160, "I:north|") for x in range(0, 10, 2)]       # a land room's side standing inside the footprint
        self.assertEqual([r["key"] for r in census.land_sides(mini, census.Pieces(inside))], ["I:north|"])

    def test_a_side_whose_line_meets_the_footprint_at_a_corner_is_not_along_it_however_its_pieces_crowd(self):
        # FEAT.361: L (cell 11, 10, east of the footprint) has its north side's band crowded at the footprint's corner (168, 168), within
        # OFF_LINE of it; by the side pass's test (its line's points) the side meets the footprint at a corner only. M's west side IS the
        # footprint's east edge: along it
        mini = self.mini({"h": [9.5, 9.5, 1.0, 1.0]}, [(10, 10)])
        rects = {"L": [10.5, 9.5, 1.0, 1.0], "M": [10.5, 9.5, 1.0, 1.0]}
        crowd = [self.piece(169 + i * 0.5, 168, "L:north|") for i in range(4)]
        along = [self.piece(168, 154 + i * 3, "M:west|") for i in range(5)]
        self.assertEqual([r["key"] for r in census.land_sides(mini, census.Pieces(crowd + along))], ["L:north|", "M:west|"])     # the pieces alone
        self.assertEqual([r["key"] for r in census.land_sides(mini, census.Pieces(crowd + along), rect_of=rects.get)], ["M:west|"])

    def test_another_miniatures_side_is_an_overlap_only_where_its_line_runs_through_a_room_of_this_one(self):
        minis = [self.mini({"h": [9.5, 9.5, 1.0, 0.5]}, footprint) for footprint in ([], [(10, 10)])]
        rects = {"through": [9.5, 9.75, 1.0, 1.0], "border": [9.5, 10.0, 1.0, 1.0], "empty": [9.5, 10.25, 1.0, 1.0],
                 "corner": [10.5, 10.0, 1.0, 1.0]}
        found = {}
        for room, rect in rects.items():
            for mesh in ("fence", "kit:house_parts/bree/stone-wall"):
                index = census.Pieces([self.piece(rect[0] * 16 + x, rect[1] * 16, room + ":south|", mesh=mesh) for x in (2, 8, 14)])
                others = {room: "space:other"}
                found[room, mesh[:3]] = [r["class"] for mini in minis for r in census.land_sides(mini, index, rect_of=rects.get, others=others)
                                         + census.overlap_sides(mini, index, rects.get, others)]
        self.assertEqual({key for key, classes in found.items() if classes}, {("through", "fen"), ("through", "kit")})
        self.assertEqual(found["through", "kit"], ["overlap_sides", "overlap_sides"])

    def test_a_side_crossing_a_room_from_wall_to_wall_or_ending_inside_it_is_an_overlap(self):
        rooms = {"h": ([9.5, 9.5, 1.0, 1.0], 1.0)}
        self.assertTrue(census.line_in_rooms(rooms, [9.0, 9.0, 1.0, 1.0], "north"))
        self.assertTrue(census.line_in_rooms(rooms, [9.0, 9.0, 1.0, 1.0], "east"))
        self.assertTrue(census.line_in_rooms(rooms, [10.0, 9.0, 1.0, 3.0], "west"))
        self.assertFalse(census.line_in_rooms(rooms, [9.0, 9.0, 1.0, 1.0], "west"))
        self.assertFalse(census.line_in_rooms(rooms, None, "north"))

    def test_a_side_of_this_miniatures_own_room_is_judged_as_a_land_side_and_never_as_an_overlap(self):
        mini = self.mini({"h": [9.5, 9.5, 1.0, 1.0]}, [(10, 10)])
        side = [self.piece(160, 168, "X:south|", mesh="fence") for _ in range(3)]
        self.assertEqual([r["class"] for r in census.land_sides(mini, census.Pieces(side), others={"X": "space:m"})], ["land_sides"])
        self.assertEqual(census.overlap_sides(mini, census.Pieces(side), {"X": [9.5, 10.0, 1.0, 1.0]}.get, {"X": "space:m"}), [])

    def test_a_course_gate_and_a_tree_rooms_canopy_are_the_lands_by_design(self):
        # bake/side_pieces/side_miniature.py course_gate() (Birch Gate 10332 east) and kept() (a canopy): laid on a held side on purpose, no land side
        mini = self.mini({"h": [9.5, 9.5, 1.0, 1.0]}, [(10, 10)])
        fence = [self.piece(160 + i, 168, "G:south|", mesh="fence") for i in range(3)]
        crown = [self.P(0, 160 + i, 152, 4.0, 1.0, True, False, False, "cover", "crown", "T:north|") for i in range(3)]
        gates = census.course_gate_keys([{"key": "G:south|X:north", "a": "G", "b": "X", "dir_a": "south", "dir_b": "north", "kind": "drawn",
                                          "portal": {"piece": "course"}}])
        self.assertIn("G:south|", gates)
        self.assertEqual(census.land_sides(mini, census.Pieces(fence + crown), gates=gates), [])
        self.assertEqual([r["key"] for r in census.land_sides(mini, census.Pieces(fence + crown))], ["G:south|"])

    def test_an_in_place_rooms_side_laid_at_the_lands_scale_is_a_land_side(self):
        # the rock band across Fornost (MAPEDIT.615): a room drawn at 0.1 whose side carries a piece taller than TALLEST times its scale was laid
        # at full size (a land body's mass on the cell's line); its own side at its scale is not a land side, nor a mixed key's at its scale
        mini = self.mini({"h": [9.9, 9.9, 0.2, 0.2]}, [(10, 10)])
        mini["rooms"]["h"] = (mini["rooms"]["h"][0], 0.1)
        tall = self.P(0, 160, 168, 2.0, 3.0, True, False, False, "core", "rock", "h:north|")
        low = self.P(0, 160, 162, 0.2, 0.3, True, False, False, "core", "rock", "h:south|L:north")
        got = census.land_sides(mini, census.Pieces([tall, low]))
        self.assertEqual([(r["key"], r["room"]) for r in got], [("h:north|", "h")])

    def test_a_plate_with_an_empty_corner_is_a_plate_with_no_room(self):
        # an L of three rooms in a 2 x 2 footprint: the empty corner is a cell the plate covers and no room takes; a cellar under a room takes none
        rooms = {"a": [9.5, 9.5, 1.0, 1.0], "b": [10.5, 9.5, 1.0, 1.0], "c": [9.5, 10.5, 1.0, 1.0], "cellar": [9.5, 9.5, 1.0, 1.0]}
        mini = self.mini(rooms, [(10, 10), (11, 10), (10, 11), (11, 11)], plate=True)
        self.assertEqual([r["key"] for r in census.plate_no_room(mini)], ["11,11"])
        self.assertEqual(census.plate_no_room(dict(mini, plate=[])), [])
        self.assertEqual(census.plate_no_room(self.mini(dict(rooms, d=[10.5, 10.5, 1.0, 1.0]), mini["footprint"], plate=True)), [])

    def test_the_plate_is_the_answers_room_cells(self):
        # FIX.662: an L-shaped house with a cellar under one room and an empty corner: the answer's `room_cells` (LayoutLand.ground_cells()) leave
        # the corner out, so its plate covers no cell without a room; on the land it lays none; an answer made before them falls back to the box
        box = [(10, 10), (11, 10), (10, 11), (11, 11)]
        cellar = {"own_ground": True, "room_cells": [[10, 10, 0], [11, 10, 0], [10, 11, 0]], "floor_by": "cells"}
        self.assertEqual(census.plate_cells(cellar, box), [(10, 10), (10, 11), (11, 10)])
        self.assertEqual(census.plate_cells(dict(cellar, own_ground=False), box), [])
        self.assertEqual(census.plate_cells({"floor_by": "cells"}, box), box)
        rooms = {"a": [9.5, 9.5, 1.0, 1.0], "b": [10.5, 9.5, 1.0, 1.0], "c": [9.5, 10.5, 1.0, 1.0], "cellar": [9.5, 9.5, 1.0, 1.0]}
        self.assertEqual(census.plate_no_room(self.mini(rooms, box, plate=census.plate_cells(cellar, box))), [])

    def test_a_small_room_takes_its_own_cell(self):
        mini = self.mini({"a": [9.5, 9.5, 0.5, 1.0], "b": [10.0, 9.5, 0.5, 1.0]}, [(10, 10)], plate=True)
        self.assertEqual(census.plate_no_room(mini), [])

    def sides(self, pieces, kind="opening", door=True, entrances=None):
        # room h a cell wide at units 0..16, a way on its north side to room n, its corridor as the stage writes it (2.6 wide about x = 8)
        mini = self.mini({"h": [0.0, 0.0, 1.0, 1.0]}, [])
        edge = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": kind, "key": "h:north|n:south", "closure_a": {"door": door}, "closure_b": {"door": door}}
        return {r["class"]: r for r in census.sides_checks(mini, {("h", "north"): [edge]}, entrances or {}, census.Pieces(pieces), 0, ways_of=corridor())}

    def around(self, keep=(0, 1, 2, 3)):
        """A kit wall course either side of the opening (units 7..9): pieces 3 wide at 1.5, 4.5, 11.5, 14.5 (1 unit left each side of the opening)."""
        return [self.piece(x, 16.0, "h:north|n:south", mesh="kit:look/timber/wall", role="kit_wall", d=3.0) for i, x in enumerate((1.5, 4.5, 11.5, 14.5)) if i in keep]

    def through(self, mesh="kit:look/timber/wall", role="kit_wall"):
        return [self.piece(8.0, 16.0, "h:north|n:south", mesh=mesh, role=role, d=4.0)]

    def test_a_door_with_a_wall_course_either_side_is_whole(self):
        # the opening is the middle two units (7..9): a wall run of four pieces leaves the opening's own piece out, the gate stands in it
        got = self.sides(self.around() + [self.piece(8.0, 16.0, "h:north|n:south", mesh="kit:look/timber/gate", role="kit_door", closes=False)])
        self.assertEqual(got, {})

    def test_a_door_with_no_wall_course_beside_it_is_a_bare_side(self):
        got = self.sides([self.piece(8.0, 16.0, "h:north|n:south", mesh="kit:look/timber/gate", role="kit_door", closes=False)])
        self.assertEqual(list(got), ["door_bare_side"])
        self.assertEqual(self.sides(self.around((0, 1)))["door_bare_side"]["room"], "h")      # a half-walled side too
        self.assertNotIn("door_bare_side", self.sides([], door=False))                              # no door or arch: not this class

    def test_a_door_row_of_the_entrance_table_is_a_door_too(self):
        got = self.sides([], door=False, entrances={"h:north|n:south": [0.0, 2.0, "archway", "kit:x/gate", {}]})
        self.assertIn("door_bare_side", got)
        self.assertNotIn("door_bare_side", self.sides([], door=False, entrances={"h:north|n:south": [0.0, 2.0, "ford", "", {}]}))

    def test_a_closing_piece_in_the_opening_is_across_the_way(self):
        got = self.sides(self.around() + self.through())                # the wall runs through the opening
        self.assertEqual(got["closed_across_way"]["room"], "h")
        self.assertNotIn("closed_across_way", self.sides(self.around()))
        ring = [self.P(0, 8.0, 16.0, 4.0, 3.0, True, False, True, "enclosure", "Town_Wall_Run", "ring:town/a#0")]      # a town's ring across it too
        self.assertIn("closed_across_way", self.sides(ring))
        gate = [self.piece(8.0, 16.0, "h:north|n:south", mesh="Palisade_Gate", role="enclosure")]       # a gate T3 lets stand (the stage's `lets`)
        mini, edge = self.mini({"h": [0.0, 0.0, 1.0, 1.0]}, []), {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "opening", "key": "h:north|n:south"}
        got = census.sides_checks(mini, {("h", "north"): [edge]}, {}, census.Pieces(gate), 0, ways_of=corridor(lets=["h:north|n:south"]))
        self.assertNotIn("closed_across_way", {r["class"] for r in got})

    def test_a_way_into_a_room_drawn_smaller_opens_at_its_scale(self):
        # FIX.663: a full room's way into a miniature window drawn at a third (The Grey Havens 1616 west): the side is laid at the smaller room's
        # scale (side_small.scale_of()), its wall's gate a third of a door wide; the wall beside that gate is no wall across the way
        mini = self.mini({"h": [0.0, 0.0, 1.0, 1.0]}, [])
        edge = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "drawn", "key": "h:north|n:south", "closure_a": {}, "closure_b": {}}
        row = {"h:north|n:south": [0.0, 2.4, "portal", "", {"frame": "none"}]}
        small = [self.piece(x, 16.0, "h:north|n:south", mesh="wall", role="enclosure", d=0.8) for x in (6.4, 7.2, 8.8, 9.6)]   # a gap 0.8 wide at 8
        got = lambda s: [r["class"] for r in census.sides_checks(mini, {("h", "north"): [edge]}, row, census.Pieces(small), 0, None, {}, None, corridor(s=s))]
        self.assertIn("closed_across_way", got(1.0))                                        # a full room's corridor (side_pieces.exit_way())
        self.assertNotIn("closed_across_way", got(0.333))                                   # the stage's corridor at the smaller room's scale
        self.assertEqual(census.way_scale_of(1.0, "n", {"n": 0.333}.get), 0.333)
        self.assertEqual(census.way_scale_of(0.2, "n", {"n": 0.333}.get), 0.2)           # the smaller of the two

    def test_a_model_entrance_is_a_way_to_keep_clear(self):
        # a closed edge whose entrance row is a model: a wall across it is across a way
        got = self.sides(self.through(), kind="closed", door=False, entrances={"h:north|n:south": [0.0, 4.0, "model", "", {}]})
        self.assertIn("closed_across_way", got)
        self.assertEqual(self.sides(self.through(), kind="closed", door=False), {})

    def test_the_opening_is_the_ways_own_furniture_or_its_row_at_the_rooms_scale(self):
        # batch D4: a room drawn at 0.4 has a door 1.6 wide: its row's 4-unit width is a full room's; the wall beside the door is no wall across it
        mini = self.mini({"h": [0.0, 0.0, 0.4, 1.0]}, [])
        mini["rooms"]["h"] = (mini["rooms"]["h"][0], 0.4)
        edge = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "opening", "key": "h:north|n:south", "closure_a": {"door": True}, "closure_b": {"door": True}}
        beside = [self.piece(x, 16.0, "h:north|n:south", mesh="kit:look/timber/wall", role="kit_wall", d=1.6) for x in (1.6, 4.8)]
        got = census.sides_checks(mini, {("h", "north"): [edge]}, {"h:north|n:south": [0.0, 4.0, "doorway", "kit:x/gate", {}]}, census.Pieces(beside), 0)
        self.assertEqual(got, [])
        posts = [self.piece(x, 16.0, "h:north|n:south", mesh="post", role="frame", closes=False, d=0.4) for x in (2.2, 4.2)]
        stone = [self.piece(2.3, 16.0, "h:north|n:south", mesh="block", role="enclosure", d=0.6)]       # a wall's block abutting its post
        self.assertEqual([r["class"] for r in census.sides_checks(mini, {("h", "north"): [edge]}, {}, census.Pieces(beside + posts + stone), 0)], [])

    def test_another_storeys_side_and_a_tree_rooms_canopy_cross_no_way(self):
        mini = self.mini({"h": [0.0, 0.0, 1.0, 1.0]}, [], frame="space:f")
        mini["storeys"] = {"h": 1}
        edge = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "opening", "key": "h:north|n:south", "closure_a": {"door": True}, "closure_b": {"door": True}}
        below = self.P(1, 8.0, 16.0, 4.0, 3.0, True, True, False, "kit_wall", "kit:look/timber/wall", "u:north|", 0)      # the storey under it
        crown = self.P(1, 8.0, 16.0, 4.0, 3.0, True, False, False, "cover", "crown", "t:north|", 1)                       # another room's leaves
        got = census.sides_checks(mini, {("h", "north"): [edge]}, {}, census.Pieces(self.around() + [below, crown]), 1, ways_of=corridor(frame=1, storey=1, lets=["t:north|"]))
        self.assertNotIn("closed_across_way", {r["class"] for r in got})        # the storey under it is not the way's; the leaves T3 lets stand (lifted)
        got = census.sides_checks(mini, {("h", "north"): [edge]}, {}, census.Pieces(self.around() + [below, crown]), 1, ways_of=corridor(frame=1, storey=1))
        self.assertIn("closed_across_way", {r["class"] for r in got})

    def test_an_open_floor_beside_the_door_is_no_bare_wall_and_a_face_key_row_is_the_ways(self):
        # a side half a door to room n, half an open floor to room o: the open half wants no course; a way laid on its face alone (side_portals)
        # has its row under the face key
        mini = self.mini({"h": [0.0, 0.0, 1.0, 1.0]}, [])
        door = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "drawn", "key": "h:north|n:south", "closure_a": {"door": True}, "closure_b": {}}
        floor = {"a": "h", "b": "o", "dir_a": "north", "dir_b": "south", "kind": "open", "key": "h:north|o:south"}
        rects = {"n": [0.0, 1.0, 0.5, 1.0], "o": [0.5, 1.0, 0.5, 1.0]}
        wall = [self.piece(x, 16.0, "h:north|", mesh="kit:look/timber/wall", role="kit_wall", d=1.0) for x in (0.5, 1.5, 2.5, 5.5, 6.5, 7.5)]
        got = census.sides_checks(mini, {("h", "north"): [door, floor]}, {"h:north|": [-4.0, 2.0, "doorway", "kit:x/gate", {}]}, census.Pieces(wall), 0, rects.get)
        self.assertEqual(got, [])
        self.assertIn("door_bare_side", {r["class"] for r in census.sides_checks(mini, {("h", "north"): [door]}, {"h:north|": [-4.0, 2.0, "doorway", "", {}]}, census.Pieces(wall), 0)})

    def test_a_remainder_names_its_reason(self):
        # held reasons from the header, a twin drawn on the way's rectangle, a third room's side in the opening, a secret's course run whole
        mini = self.mini({"h": [0.0, 0.0, 1.0, 1.0]}, [])
        edge = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "opening", "key": "h:north|n:south", "closure_a": {"door": True}, "closure_b": {"door": True}}
        rects = {"n": [0.0, 1.0, 1.0, 1.0], "t": [0.0, 1.0, 1.0, 1.0], "x": [-1.0, 1.0, 1.0, 1.0]}

        def held(pieces, named=None, e=edge, rows=None):
            got = census.sides_checks(mini, {("h", "north"): [e]}, rows or {}, census.Pieces(pieces), 0, rects.get, named or {}, None, corridor())
            return [r["held"] for r in got if r["class"] == "closed_across_way"]
        self.assertEqual(held(self.through()), [""])
        self.assertEqual(held(self.through(), {"h:north|n:south": "city"}), ["city"])
        self.assertEqual(held([self.piece(8.0, 16.0, "t:west|", d=4.0)]), ["twin"])
        self.assertEqual(held([self.piece(8.0, 16.0, "x:east|", d=4.0)]), ["neighbour"])
        # FIX.793 S3: a secret is no reason for a wall across its way any more (the bake lays none; the game draws its cover)
        self.assertEqual(held(self.through(), e=dict(edge, discovery={"secret": True})), [""])
        landing = dict(edge, one_way=True, exit_a=None, exit_b=True)           # B5 step 5: n's one-way way lands in h, h has no exit north
        self.assertEqual(held(self.through(), e=landing), ["landing"])
        self.assertEqual(held(self.through(), e=dict(landing, exit_a=True, exit_b=None)), [""])     # h's own way out: a course across it is a fault

    def test_a_way_to_a_room_placed_apart_is_named_apart(self):
        # B6 step 2: the room across stands a cell off this side's line (or beside it with no stretch along it): the pair's key lays its wall on one
        # face, this room's own face has none; the census counts the bare side and names why (not the door's gap); a room across on the line is not
        mini = self.mini({"h": [0.0, 0.0, 1.0, 1.0]}, [])
        edge = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "opening", "key": "h:north|n:south", "closure_a": {"door": True}, "closure_b": {"door": True}}
        gate = [self.piece(8.0, 16.0, "h:north|n:south", mesh="kit:look/timber/gate", role="kit_door", closes=False)]

        def held(across):
            got = census.sides_checks(mini, {("h", "north"): [edge]}, {}, census.Pieces(gate), 0, {"n": across}.get, {})
            return [r["held"] for r in got if r["class"] == "door_bare_side"]
        self.assertEqual(held([0.0, 1.0, 1.0, 1.0]), [""])           # beside it on the line
        self.assertEqual(held([0.0, 2.0, 1.0, 1.0]), ["apart"])      # a cell north of the line
        self.assertEqual(held([2.0, 1.0, 1.0, 1.0]), ["apart"])      # on the line, no stretch of it along this side

    def test_a_cave_is_no_miniature(self):
        table = {"frames": {"space:c": {"kind": "portal", "rooms": {"c1": [0.5, 0.5, 1.0, 1.0, 0, 0.0, 1.0]}}, "space:h": {"kind": "portal", "rooms": {"h1": [5.5, 0.5, 1.0, 1.0, 0, 0.0, 1.0]}}}}
        found = {"bake": {"spaces": {"space:c": {"family": "cave", "display": "portal", "portals": [{"icon": "house"}], "rooms": ["c1"], "footprint": [[1, 1, 0]]},
                                     "space:h": {"family": "", "display": "portal", "portals": [{"icon": "house"}], "rooms": ["h1"], "footprint": [[1, 1, 0]]},
                                     "space:g": {"family": "", "display": "portal", "portals": [{"icon": "cave"}], "rooms": ["g1"], "footprint": []}}, "realised": {}}}
        table["frames"]["space:g"] = {"kind": "portal", "rooms": {"g1": [9.5, 0.5, 1.0, 1.0, 0, 0.0, 1.0]}}
        self.assertEqual([m["id"] for m in census.miniatures_of(table, found)], ["space:h"])



class Tiny(unittest.TestCase):
    """Decision 11 (batch D4b, decided by Fable 2026-11-26): a room drawn under 0.25 (the Fields of Combe at about 0.17) names its neighbours'
    walls in a way's window `tiny`, an accepted remainder; a piece of the way's own key across it is still a fault."""
    P = census.Piece

    def held(self, key, scale):
        mini = {"id": "space:m", "kind": "land", "display": "miniature", "family": "patch", "frame": "", "rooms": {"h": ([0.0, 0.0, 0.17, 0.17], scale)},
                "footprint": [], "plate": []}
        edge = {"a": "h", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "opening", "key": "h:north|n:south", "closure_a": {"door": True}, "closure_b": {"door": True}}
        wall = [self.P(0, 1.36, 2.72, 0.6, 1.0, True, True, False, "kit_wall", "kit:wallkits/mannish/wall", key)]
        row = {"h:north|n:south": [0.0, 4.0, "doorway", "", {}]}      # a full room's 4 units: 0.68 at 0.17
        got = census.sides_checks(mini, {("h", "north"): [edge]}, row, census.Pieces(wall), 0, None, {}, None, corridor(1.36, 2.72, s=scale))
        return [r["held"] for r in got if r["class"] == "closed_across_way"]

    def test_a_tiny_rooms_neighbour_wall_is_named_tiny(self):
        self.assertEqual(self.held("h:west|", 0.17), ["tiny"])
        self.assertEqual(self.held("h:north|n:south", 0.17), [""])      # the way's own piece across it
        self.assertEqual(self.held("h:west|", 0.4), [""])


if __name__ == "__main__":
    unittest.main()
