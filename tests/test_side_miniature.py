"""A miniature is seated, not fenced (FEAT.216 points 3-5, bake/side_pieces/side_miniature.py): the land lays only terrain along or inside a miniature's
footprint, the miniature's own sides are its rooms' (at their scale, a hand's line decides them), on made maps; no map pins.

    python3 -m unittest tests.test_side_miniature
"""
import unittest

from bake.coarse_plan import plan_world as pw
from bake.edges import frames
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_miniature as smi
from bake.side_pieces import side_small as sm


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
        rooms[rid] = pw.drawn_at(room(1, 1), row)
    table = {"frames": {}, "world": dict(SMALL)}
    found = {"bake": {"spaces": {"space:m": {"display": "miniature", "family": "patch", "rooms": list(SMALL), "footprint": [[1, 1, 0]]}},
                      "realised": dict(SMALL)}}
    world = pw.make_world(rooms)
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
        world["rooms"]["x"] = pw.drawn_at(room(5, 5), [4.7, 4.7, 0.3, 0.3, 0, 0.3])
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
            edges += [closed(rid, side) for side in pw.SIDES]
        held = smi.held_keys(world, edges)
        for e in edges:
            st = pw.stretch_of(world["rooms"], e)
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


class OwnSides(unittest.TestCase):
    def test_a_miniature_rooms_side_is_its_own_no_land_bodys(self):
        """The band of rock spikes across Fornost (MAPEDIT.615, FIX.370): a ridge's mark on a miniature room's side laid it at full size on the
        cell's line through the footprint; the mark is dropped, the side is the room's own, at its scale. A land room's body keeps its mark."""
        world = seated()
        own, land = closed("m0", "west", coarse="ridge:x"), closed("w", "west", coarse="ridge:x")
        out = smi.unbodied(world, [own, land])
        self.assertNotIn("coarse", out[0])
        self.assertEqual(out[1]["coarse"], "ridge:x")
        self.assertEqual(sm.scale_of(world, out[0]), 0.3)
        self.assertEqual(sm.scale_of(world, own), 1.0)       # with the mark it stood on the cell's line at full size
        (px, py), (qx, qy) = pw.stretch_of(world["rooms"], out[0])
        self.assertEqual([round(v, 6) for v in (px, py, qx, qy)], [1.1, 1.1, 1.1, 1.4])     # on the room's own rectangle

    def test_a_lone_miniature_side_is_as_long_as_the_rooms_own_width(self):
        """A third-size room's whole side with no room across: the row's corners are rounded (frames.laid_rect()), the side measured from the rows is
        the room's layout width to 0.00015 cell (2.4 mm). A row's scale is guarded in test_edges_frames."""
        west, south, width, depth = 43.8333307, -83.0, 0.6666666865, 0.5
        row = frames.laid_rect(west, south, width, depth)
        rooms = {"m": {"rect": [row[0], row[1], row[0] + row[2], row[1] + row[3]], "scale": 1 / 3}}
        edge = {"a": "m", "b": "", "dir_a": "north", "dir_b": "", "kind": "drawn", "key": "m:north|"}
        (px, _), (qx, _) = pw.stretch_of(rooms, edge)
        self.assertAlmostEqual(qx - px, width, delta=1.5e-4)

    def test_a_hand_side_on_a_miniature_room_changes_that_side(self):
        """FEAT.216 point 5: the hand's line (sides_hand.json, bake/side_plan/side_hand.py) decides a miniature room's side as any room's, through the
        land pass's own compose(); the frames' storeys read the same lines (bake/side_pieces/side_frames.py)."""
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
