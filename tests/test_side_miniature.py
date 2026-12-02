"""A miniature is seated, not fenced (FEAT.216 points 3-5, bake/side_miniature.py): the land lays only terrain along or inside a miniature's
footprint, the miniature's own sides are its rooms' (at their scale, a hand's line decides them), on made maps; no map pins.

    python3 -m unittest tests.test_side_miniature
"""
import unittest

from bake import coarse_bodies as cb
from bake import side_compose as sc
from bake import side_miniature as smi
from bake import side_small as sm


def room(x, y, terrain="FIELD", text=""):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "region": "r", "floor": 10.0, "text": text}


def closed(rid, side, b="", dir_b="", **more):
    key = "%s:%s|%s" % (rid, side, ("%s:%s" % (b, dir_b)) if b else "")
    return dict({"a": rid, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "closed", "key": key, "closure_a": {"kind": "none"}}, **more)


SMALL = {"m0": [0.6, 0.6, 0.3, 0.3, 0, 0.3], "m1": [0.9, 0.6, 0.3, 0.3, 0, 0.3]}       # two rooms drawn at 0.3 in the cell (1, 1)


def seated(extra=None):
    """A field round the cell (1, 1), where an in-place miniature of two small rooms stands; (world, table, found)."""
    rooms = {"w": room(0, 1), "n": room(1, 2), "ne": room(2, 2), "s": room(1, 0)}
    rooms.update(extra or {})
    for rid, row in SMALL.items():
        rooms[rid] = cb.drawn_at(room(1, 1), row)
    table = {"frames": {}, "world": dict(SMALL)}
    found = {"bake": {"spaces": {"space:m": {"display": "miniature", "family": "patch", "rooms": list(SMALL), "footprint": [[1, 1, 0]]}},
                      "realised": dict(SMALL)}}
    world = cb.make_world(rooms)
    world["plates"] = {}
    smi.load(world, table, "", found)
    world["scales"] = sm.scales_of(table)
    return world


class Held(unittest.TestCase):
    def test_a_land_side_along_or_inside_the_footprint_is_held_and_one_meeting_its_corner_is_not(self):
        world = seated({"in": room(1, 1)})       # a land room standing inside the footprint too (a layout's overlap)
        edges = [closed("w", "east"), closed("n", "south"), closed("n", "east", "ne", "west"), closed("s", "west"), closed("in", "north"),
                 closed("m0", "west"), closed("m0", "south", "s", "north")]
        held = smi.held_keys(world, edges)
        self.assertEqual(sorted(held), ["in:north|", "n:south|", "w:east|"])
        self.assertEqual(set(held.values()), {"space:m"})

    def test_one_owner_per_line_a_line_touching_the_footprint_at_all_is_held_never_half_laid(self):
        # a long side (a room 4 cells wide, north of the footprint cell (1, 1)) of which only its first cell stands on the footprint: the old
        # share test (half of its line on the footprint) missed it; now any touch holds it whole. A side meeting a corner stays the land's.
        world = seated({"wide": room(1, 2)})
        world["rooms"]["wide"]["rect"] = (0.0, 2.0, 4.0, 3.0)        # 4 cells wide: its south line runs from x 0 to 4 at y 2; the footprint cell (1, 1) spans 1..2
        world["rooms"]["wide"]["x"], world["rooms"]["wide"]["y"] = 2, 2
        held = smi.held_keys(world, [closed("wide", "south")])
        self.assertEqual(sorted(held), ["wide:south|"])
        pts = smi.line_points((0.0, 2.0), (4.0, 2.0))
        self.assertLess(smi.on_footprint(world["mini_cells"], pts, smi.MARGIN), smi.ALONG_SHARE)       # the old test's share: under half
        self.assertTrue(smi.touches(world["mini_cells"], pts))
        corner = smi.line_points((2.0, 2.0), (2.0, 3.0))             # north from the footprint's corner (2, 2): touches nothing
        self.assertFalse(smi.touches(world["mini_cells"], corner))

    def test_the_own_side_of_a_miniatures_room_is_its_own_where_it_stands_on_another_miniatures_footprint(self):
        # two in-place miniatures one on the other (Hobbiton's road): a room's own side is laid by its own miniature's pass at its scale; the land
        # holds nothing there and no second owner takes the line
        world = seated()
        world["mini_cells"][(5, 5)] = "space:other"
        world["rooms"]["x"] = cb.drawn_at(room(5, 5), [4.7, 4.7, 0.3, 0.3, 0, 0.3])
        world["mini_rooms"]["x"] = "space:x"
        edge = closed("x", "south")
        self.assertEqual(smi.own_side(world, edge), "space:x")
        self.assertEqual(smi.held_keys(world, [edge]), {})

    def test_contract_the_land_pass_lays_nothing_on_a_miniature_line(self):
        # every side the land would lay (no face a miniature's room, no course gate) whose line touches the footprint is held by held_keys(),
        # whatever its length or where along it the footprint stands; the side pass (side_pieces.run()) lays no piece on a held key unless kept()
        world = seated({"in": room(1, 1)})
        edges = []
        for rid, r in world["rooms"].items():
            if rid in world["mini_rooms"]:
                continue
            edges += [closed(rid, side) for side in cb.SIDES]
        held = smi.held_keys(world, edges)
        for e in edges:
            st = cb.stretch_of(world["rooms"], e)
            touching = smi.touches(world["mini_cells"], smi.line_points(*st))
            self.assertEqual(e["key"] in held, touching, e["key"])
        self.assertTrue(held)

    def test_a_buildings_kit_wall_and_a_tree_rooms_canopy_stand_all_the_same(self):
        self.assertTrue(smi.kept({"blocker": "kit_wall"}))
        self.assertTrue(smi.kept({"blocker": "canopy"}))
        self.assertFalse(smi.kept({"blocker": "bramble"}))
        self.assertFalse(smi.kept({"coarse": "ridge:x"}))

    def test_the_verify_reads_the_stages_hold(self):
        result = {"held": {"w:east|": smi.HELD, "n:south|": "twin"}}
        self.assertTrue(smi.held(result, "w:east|"))
        self.assertFalse(smi.held(result, "n:south|"))
        self.assertFalse(smi.held({}, "w:east|"))

    def test_the_share_on_the_footprint(self):
        cells = {(0, 0): "space:m"}
        self.assertEqual(smi.on_footprint(cells, [(0.0, 0.0), (8.0, 0.0), (10.0, 0.0), (40.0, 0.0)], 1.0), 0.5)      # (10, 0) lies within 1 of its edge at 8
        self.assertEqual(smi.on_footprint({}, [(0.0, 0.0)], 1.0), 0.0)


class Rests(unittest.TestCase):
    """FIX.663 (white-square 2463 east, road-to-the-hill 2433 south): a land miniature room's side met by a shorter room across has an edge on the
    stretch the two share and nothing on the rest; the land pass lays that rest as the room's own wall, side_frames.rests(), as the frames do."""

    def test_every_miniature_side_met_by_a_shorter_neighbour_is_covered_whole(self):
        long_room = [0.6, 0.6, 0.6, 0.3, 0, 0.3]        # 0.6 wide: its south side runs x 1.1 .. 1.7
        short_room = [0.6, 0.3, 0.3, 0.3, 0, 0.3]       # under its west half only: x 1.1 .. 1.4
        rooms = {"w": room(0, 1)}
        table_world = {"big": long_room, "low": short_room}
        for rid, row in table_world.items():
            rooms[rid] = cb.drawn_at(room(1, 1), row)
        found = {"bake": {"spaces": {"space:m": {"display": "miniature", "family": "patch", "rooms": list(table_world), "footprint": [[1, 1, 0]]}},
                          "realised": dict(table_world)}}
        world = cb.make_world(rooms)
        world["plates"] = {}
        smi.load(world, {"frames": {}, "world": dict(table_world)}, "", found)
        way = dict(closed("big", "south", "low", "north"), kind="open")
        edges = smi.land_edges(world, [way])
        self.assertEqual(smi.land_edges(world, edges), edges, "laid once: a second pass adds no rest")
        for rid in ("big", "low"):
            for side in cb.SIDES:
                ons = [e for e in edges if (e.get("a"), e.get("dir_a")) == (rid, side) or (e.get("b"), e.get("dir_b")) == (rid, side)]
                if not ons:
                    continue        # a side with no way: the room's own closed side, laid as any (not this rule's)
                (p, q) = sorted(cb.corners_of(world["rooms"][rid], side))
                k = 1 if side in ("north", "south") else 0
                spans = sorted((min(a[1 - k], b[1 - k]), max(a[1 - k], b[1 - k])) for a, b in (cb.stretch_of(world["rooms"], e) for e in ons))
                at = p[1 - k]
                for lo, hi in spans:
                    self.assertLessEqual(lo - at, 1e-6, "%s %s: bare from %.3f to %.3f" % (rid, side, at, lo))
                    at = max(at, hi)
                self.assertGreaterEqual(at, q[1 - k] - 1e-6, "%s %s: bare from %.3f to its end" % (rid, side, at))
        rest = [e for e in edges if e["key"].startswith("rest:south/big")]
        self.assertEqual(len(rest), 1)
        self.assertEqual(rest[0]["kind"], "closed")


class OwnSides(unittest.TestCase):
    def test_a_miniature_rooms_side_is_its_own_no_land_bodys(self):
        """The band of rock spikes across Fornost (MAPEDIT.615, FIX.370): a ridge's mark on a miniature room's side laid it at full size on the
        cell's line through the footprint; the mark is dropped, the side is the room's own, at its scale. A land room's body keeps its mark."""
        world = seated()
        own, land = closed("m0", "west", coarse="ridge:x"), closed("w", "west", coarse="ridge:x")
        out = smi.land_edges(world, [own, land])
        self.assertNotIn("coarse", out[0])
        self.assertEqual(out[1]["coarse"], "ridge:x")
        self.assertEqual(sm.scale_of(world, out[0]), 0.3)
        self.assertEqual(sm.scale_of(world, own), 1.0)       # with the mark it stood on the cell's line at full size
        (px, py), (qx, qy) = cb.stretch_of(world["rooms"], out[0])
        self.assertEqual([round(v, 6) for v in (px, py, qx, qy)], [1.1, 1.1, 1.1, 1.4])     # on the room's own rectangle

    def test_a_hand_side_on_a_miniature_room_changes_that_side(self):
        """FEAT.216 point 5: the hand's line (sides_hand.json, bake/side_hand.py) decides a miniature room's side as any room's, through the
        land pass's own compose(); the frames' storeys read the same lines (bake/side_frames.py)."""
        world = seated()
        edges = [closed("m0", "west", coarse="ridge:x"), closed("m0", "north"), closed("m1", "north"), closed("m1", "east")]
        before = sc.compose(world, [dict(e) for e in edges])["sides"]["m0:west|"]
        world["hand_sides"] = {("m0", "west"): ("hedgerow", "hand line")}
        after = sc.compose(world, [dict(e) for e in edges])["sides"]["m0:west|"]
        self.assertNotEqual(before.get("blocker"), "hedgerow")
        self.assertNotIn("coarse", before)          # its own side, never the ridge's mass
        self.assertEqual((after.get("blocker"), after.get("by")), ("hedgerow", "hand"))


if __name__ == "__main__":
    unittest.main()
