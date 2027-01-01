"""The rules of a local frame's own land and water (bake/side_pieces/frame_land.py, FEAT.231), on small synthetic frames: every room stands on the land or on a
lower room (footing), the land never rises over a lower room's floor (nothing covered), a drop of FACE_DROP or more has a face, and a body of
water lies at its rooms' floor with the world water's kind (the words' only where it opens on none). Rules any correct frame satisfies, no
map state."""
import json
import os
import sys
import tempfile
import unittest
from typing import ClassVar
from unittest import mock

import numpy as np
from types import SimpleNamespace

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.side_pieces import frame_coast as fc
from bake.side_pieces import frame_land as fl
from bake.side_pieces import shell_rock  # noqa: E402
from bake.side_pieces import side_frames as sf  # noqa: E402
from bake.planes import face_kinds as fk  # noqa: E402
from bake.shared import cover_codecs, surface_rank  # noqa: E402

UNDER_ROOM = -surface_rank.offset("frame_land")

LH = fl.LEVEL_HEIGHT


def row(x, y, storey, floor=0.0, sky="open", terrain="FIELD", water="", opens="", w=1.0, h=1.0):
    """A frame row (FrameGeometry.of()) of a room on cell (x, y)."""
    return [x - 0.5, y - 0.5, w, h, storey, floor, 1.0, "----", sky, terrain, water, opens]


def game_axes(land):
    """The cell-centre coordinates of a land's point columns and rows as the game maps them (src/runtime/world/frame_land.gd window_x() and
    window_z(): column i's left edge at west + i / per - 0.5, row j's top edge at north + 0.5 - j / per), independent of the bake's own axes."""
    per = fl.PER
    h, w = land.height.shape
    return land.west + (np.arange(w) + 0.5) / per - 0.5, land.north + 0.5 - (np.arange(h) + 0.5) / per


def mask(land, r):
    """The points a room's own rectangle (a frame row: west, south in cell-centre coordinates, then width, height) holds, read the game's way."""
    px, py = game_axes(land)
    m = np.zeros(land.height.shape, bool)
    m[np.ix_((py >= r[1]) & (py <= r[1] + r[3]), (px >= r[0]) & (px <= r[0] + r[2]))] = True
    return m


def top(r):
    return int(r[4]) * LH + float(r[5])


def footing_rooms(rows):
    """The rooms the land stands under: not underground, or a room of water a body runs through (R1); never a room under the water (R2)."""
    members = fl.water_members(rows)
    beds = fl.under_water(rows, members)
    return {rid: r for rid, r in rows.items() if (r[8] != fl.UNDERGROUND or rid in members) and rid not in beds}


class Rules:
    """The four rules, asserted over any frame's land."""

    def assert_footing(self, land, rows):
        """Every point under a room holds the land at its floor (its bed under a water room's level) or a lower room."""
        foot = footing_rooms(rows)
        for rid, r in foot.items():
            m = mask(land, r)
            lower = np.zeros(m.shape, bool)
            for oid, o in foot.items():
                if oid != rid and top(o) < top(r) - 1e-6:
                    lower |= mask(land, o)
            want = top(r) - (fl.BED if fl.is_water(r) else 0.0)
            on_land = np.abs(land.height - want) < 0.02
            self.assertTrue(np.all(on_land[m] | lower[m]), "room %s floats or is sunk" % rid)

    def assert_nothing_covered(self, land, rows):
        """The land under a room is never above its floor."""
        for rid, r in footing_rooms(rows).items():
            self.assertLessEqual(float(land.height[mask(land, r)].max()), top(r) + 0.01, "land over room %s" % rid)

    def assert_faces(self, land):
        """A drop of FACE_DROP or more to a neighbour gives the higher point a face."""
        h, f = land.height, land.face
        for a, b, fa, fb in ((h[:, :-1], h[:, 1:], f[:, :-1], f[:, 1:]), (h[:-1, :], h[1:, :], f[:-1, :], f[1:, :])):
            self.assertTrue(np.all(fa[a - b >= fl.FACE_DROP] > 0), "a drop with no face")
            self.assertTrue(np.all(fb[b - a >= fl.FACE_DROP] > 0), "a drop with no face")
        drops = fl.drop_points(h)
        self.assertTrue(np.all(f[drops & (land.kind == fl.OPEN) & (land.water == 0)] > 0), "a drop with no face")

class GameMapping(unittest.TestCase):
    """Contract: a room's own points, read back through the game's window mapping, are that room's points (the bake's row offset once matched
    the cell south of it), in every shape of frame."""

    def frames(self):
        yield {"1": row(0, 0, 0), "2": row(0, 0, 1)}
        yield {"3": row(2, 5, 0), "4": row(2, 5, 1), "5": row(3, 5, 0, w=1.0, h=2.0), "6": row(-4, -3, 0, floor=-LH, sky="roofed")}
        yield {"7": row(7, -2, 0, w=2.0, h=3.0), "8": row(7, -2, 1, w=2.0, h=3.0)}

    def test_each_room_reads_back_its_own_points(self):
        for rows in self.frames():
            land = fl.make(rows)
            for rid, r in rows.items():
                inside = mask(land, r)
                self.assertEqual(int(inside.sum()), int(round(r[2] * fl.PER)) * int(round(r[3] * fl.PER)), "room %s's points" % rid)
                if r[4] == min(x[4] for x in rows.values()):       # the lowest room owns its column: ROOM points at its floor
                    self.assertTrue(np.all(land.kind[inside] == fl.ROOM), "room %s's own points are not its own" % rid)
                    self.assertTrue(np.all(np.abs(land.height[inside] - top(r)) < 0.01))

    def test_the_bakes_axes_are_the_games(self):
        for rows in self.frames():
            land = fl.make(rows)
            px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
            gx, gy = game_axes(land)
            self.assertTrue(np.allclose(px - 0.5, gx) and np.allclose(py - 0.5, gy))


class UnderRoom(unittest.TestCase):
    """Rule: the land under a room is never above the room's floor minus UNDER_ROOM (as the client draws it), save under a room of a higher storey
    that stands on it; the open spread past a room sinks the way the room's own points do; the column of an underground room on the land's storey is rock."""

    def drawn(self, land):
        return land.height - np.where(land.kind == fl.ROOM, UNDER_ROOM, 0.0)

    def test_nothing_under_a_room_rises_to_its_floor(self):
        rows = {"1": row(0, 0, 0), "2": row(0, 0, 1), "3": row(1, 0, 1), "4": row(2, 0, 2, 0.4), "5": row(0, 1, -1, terrain="CITY", sky="roofed"),
                "6": row(3, 3, 3, w=2.0, h=2.0), "7": row(5, 0, 0, floor=-LH, sky="roofed", terrain="CITY")}
        land = fl.make(rows)
        drawn = self.drawn(land)
        for rid, r in rows.items():
            m = mask(land, r) & (land.kind != fl.ROCK)
            above = np.zeros(m.shape, bool)
            for oid, o in rows.items():
                if o[8] != fl.UNDERGROUND and top(o) > top(r) + 1e-6:
                    above |= mask(land, o)
            self.assertTrue(np.all(drawn[m & ~above] <= top(r) - UNDER_ROOM + 1e-3) or fl.is_water(r), "land over room %s" % rid)

    def test_the_open_land_sinks_like_a_room(self):
        rows = {"1": row(0, 0, 0), "2": row(0, 0, 1)}
        land = fl.make(rows)
        px, py = game_axes(land)
        near = mask(land, [-0.5 - 1.0 / fl.PER, -0.5 - 1.0 / fl.PER, 1.0 + 2.0 / fl.PER, 1.0 + 2.0 / fl.PER]) & ~mask(land, rows["1"])        # the ring of points just outside the room
        self.assertTrue(near.any() and np.all(land.kind[near] == fl.OPEN))
        self.assertTrue(np.all(np.abs(land.height[near] - (0.0 - UNDER_ROOM)) < 1e-3), "open land beside a room is not sunk as its points are")
        self.assertFalse(np.any((land.kind == fl.OPEN) & (np.abs(land.height) < 1e-3)), "open ground coplanar with a room's floor")

    def test_an_underground_room_alone_in_its_column_is_rock(self):
        rows = {"1": row(0, 0, 0), "2": row(0, 0, 1), "3": row(3, 0, 0, sky="underground", terrain="CAVERN")}
        land = fl.make(rows)
        self.assertTrue(np.all(land.kind[mask(land, rows["3"])] == fl.ROCK))


class WalkedRoof(unittest.TestCase):

    def test_a_tunnel_under_the_lands_storey_leaves_the_column_open(self):
        for storey, want in ((-1, fl.OPEN), (0, fl.ROCK)):
            rows = {"1": row(0, 0, 0), "2": row(3, 0, storey, sky="underground", terrain="CAVERN")}
            land = fl.make(rows)
            self.assertEqual(set(land.kind[mask(land, rows["2"])].tolist()), {want}, "tunnel on storey %d" % storey)

    def test_a_buried_column_opens_only_near_a_room_under_the_sky(self):
        for cell, want in ((1, fl.OPEN), (8, fl.ROCK)):
            rows = {"1": row(0, 0, 0), "2": row(cell, 0, -1, sky="underground", terrain="CAVERN")}
            land = fl.make(rows)
            self.assertEqual(set(land.kind[mask(land, rows["2"])].tolist()), {want}, "tunnel %d cells out" % cell)

    def test_a_cellar_running_out_from_under_a_room_leaves_both_columns_alone(self):
        rows = {"1": row(0, 0, 0), "2": row(0, 0, -1, sky="underground", terrain="CAVERN", w=2.0)}
        land = fl.make(rows)
        self.assertTrue(np.all(land.kind[mask(land, rows["1"])] == fl.ROOM))
        self.assertTrue(np.all(land.kind[mask(land, rows["2"]) & ~mask(land, rows["1"])] == fl.OPEN))

    def test_no_earth_stands_under_a_walked_roof(self):
        rows = {"1": row(0, 0, 0), "2": row(3, 0, 3)}
        with mock.patch("bake.room_rules.side_records.split_way.walked_roofs", return_value=frozenset({"2"})):
            land = fl.make_all({"frames": {"space:town": {"rooms": rows}}}, {}, ways={})["space:town"]
        self.assertLess(float(land.height.max()), 0.5 * LH, "earth stands under the roof")
        self.assertTrue(np.all(land.kind[mask(land, rows["2"])] == fl.OPEN), "the roof is laid as a room of the land")

    def test_higher_ground_that_is_no_roof_stands_at_its_floor(self):
        rows = {"1": row(0, 0, 0), "2": row(3, 0, 3)}
        with mock.patch("bake.room_rules.side_records.split_way.walked_roofs", return_value=frozenset()):
            land = fl.make_all({"frames": {"space:town": {"rooms": rows}}}, {}, ways={})["space:town"]
        self.assertAlmostEqual(float(land.height[mask(land, rows["2"])].min()), 3 * LH, places=2)


class ShellFrame(unittest.TestCase):
    """A frame the cave shell draws (FIX.640/641): its land is only round its rooms under the open sky and past its mouths."""

    def test_land_only_under_the_sky_and_past_a_mouth(self):
        rows = {"1": row(0, 0, 0)}
        for x in range(1, 9):
            rows[str(x + 1)] = row(x, 0, 0, sky="underground", terrain="CAVERN")
        rows["20"] = row(5, 4, 1, sky="roofed", terrain="INDOORS")
        caves = {str(x + 1) for x in range(1, 9)}
        land = fl.make(rows, shelled=caves, mouths=[("9", "east")])
        self.assertTrue(np.any(land.kind[mask(land, row(0, 1, 0))] == fl.OPEN), "the field under the sky lost its land")
        self.assertFalse(np.any(land.kind[mask(land, row(6, 2, 0))] == fl.OPEN), "land spread from the field along the caves")
        self.assertFalse(np.any(land.kind[mask(land, row(5, 3, 0))] == fl.OPEN), "a roofed room inside the rock stands on land")
        self.assertTrue(np.any(land.kind[mask(land, row(9, 0, 0))] == fl.OPEN), "no land past the cave's mouth")

    def test_a_surface_town_with_a_shell_cellar_is_open_to_its_border(self):
        rows = {}
        for x in range(6):
            for y in range(3):
                rows["%d%d" % (x, y)] = row(x, y, 0, sky="roofed" if (x + y) % 2 else "open", terrain="CITY")
        rows["cellar"] = row(7, 1, 0, sky="underground", terrain="CAVERN")
        rows["tower"] = row(2, 1, 1, sky="roofed", terrain="INDOORS")
        land = fl.make(rows, shelled={"cellar"})
        self.assertTrue(land.shell)
        band = np.ones(land.kind.shape, bool)
        band[fl.PER:-fl.PER, fl.PER:-fl.PER] = False
        self.assertFalse(np.any(land.kind == fl.ROCK), "a surface town's land went to rock for its one shelled cellar")
        self.assertTrue(np.any(land.kind[band] == fl.OPEN), "no open land on the border: no far plane past the town")
        self.assertTrue(np.any(land.kind == fl.SHELL), "the cellar's own rock is not the shell's")

    def test_a_storey_of_caves_and_roofed_rooms_is_inside_the_rock(self):
        rows = {"hall": row(0, 0, 0, sky="roofed", terrain="INDOORS"), "loft": row(0, 0, 1, sky="roofed", terrain="INDOORS")}
        for x in range(1, 6):
            rows[str(x)] = row(x, 0, 0, sky="underground", terrain="CAVERN")
        land = fl.make(rows, shelled={str(x) for x in range(1, 6)})
        band = np.ones(land.kind.shape, bool)
        band[fl.PER:-fl.PER, fl.PER:-fl.PER] = False
        self.assertFalse(np.any(land.kind[band] == fl.OPEN), "a storey with no room under the sky has open land on its border")
        self.assertTrue(np.any(land.kind == fl.ROCK))

    def test_the_shells_rock_is_shell_not_rock(self):
        """FIX.652 option C: the points whose land comes from the shell's storey and lie nearer a shell room are SHELL (the shell's rock:
        the surround draws none there), the rest of the rock stays ROCK, the field's own points stay land, and the frame says it is the
        shell's."""
        rows = {"1": row(0, 0, 0)}
        for x in range(1, 9):
            rows[str(x + 1)] = row(x, 0, 0, sky="underground", terrain="CAVERN")
        rows["20"] = row(5, 12, 1, sky="roofed", terrain="INDOORS")
        caves = {str(x + 1) for x in range(1, 9)}
        land = fl.make(rows, shelled=caves, mouths=[("9", "east")])
        self.assertTrue(land.shell)
        self.assertTrue(np.all(land.kind[mask(land, rows["5"])] == fl.SHELL), "a shell room's own column is not the shell's")
        self.assertFalse(np.any(land.kind[mask(land, rows["1"])] == fl.SHELL), "the field under the sky went to the shell")
        self.assertFalse(np.any(land.kind[mask(land, row(9, 0, 0))] == fl.SHELL), "the strip past the mouth went to the shell")
        self.assertFalse(fl.make(rows).shell, "a frame with no shell room is the shell's")

    def test_the_land_takes_the_shells_rooms_from_its_record(self):
        shell = fl.shell_of_record({"rooms": [5, "6"], "frames": ["space:cave"]})
        self.assertEqual(fl.shelled("space:cave", {"5": 0, "6": 0, "7": 0}, shell), {"5", "6"})
        self.assertEqual(fl.shelled("space:house", {"5": 0, "6": 0}, shell), set(), "a frame the shell does not bake")

    def test_a_shell_frame_gets_its_shell_plane(self):
        """Every shell frame, land or none, gets the surround's plane by one rule (shell_rock()); all shell: the rooms' window alone; kept
        rooms beside: SHELL_REACH cells past them; no shell room: no plane. A land's SHELL points are the plane's, less the strip past a mouth."""
        caves = {"1": row(0, 0, 0, sky="underground", terrain="CAVERN"), "2": row(1, 0, 0, sky="underground", terrain="CAVERN")}
        self.assertIsNone(fl.make(caves))
        alone = fl.shell_plane(caves, {"1", "2"})
        self.assertEqual((alone.wide, alone.deep), (2, 1))
        self.assertEqual(set(alone.planes), {0})
        self.assertTrue(alone.planes[0].all())
        mixed = dict(caves, **{"3": row(4, 0, 0, sky="roofed", terrain="INDOORS")})
        plane = fl.shell_plane(mixed, {"1", "2"})
        self.assertEqual(plane.wide, 5 + 2 * fl.SHELL_REACH)
        px, py = fl.point_axes(plane.west, plane.north, plane.wide, plane.deep)
        rects = {rid: shell_rock.lattice_rect(r) for rid, r in mixed.items()}
        self.assertTrue(np.array_equal(plane.planes[0], shell_rock.shell_rock(mixed, rects, ["1", "2"], sorted(mixed), px, py)))
        self.assertFalse(plane.planes[0][mask(SimpleNamespace(west=plane.west, north=plane.north, wide=plane.wide, deep=plane.deep, height=plane.planes[0]), mixed["3"])].any(), "the kept room's own points went to the shell")
        self.assertIsNone(fl.shell_plane(mixed, set()))
        landed = dict(mixed, **{"4": row(4, 0, 1, sky="open")})
        land = fl.make(landed, shelled={"1", "2"}, mouths=[("2", "north")])
        lx, ly = fl.point_axes(land.west, land.north, land.wide, land.deep)
        lrects = {rid: shell_rock.lattice_rect(r) for rid, r in landed.items()}
        rock = shell_rock.shell_rock(mixed, lrects, ["1", "2"], sorted(mixed), lx, ly)
        self.assertTrue(np.all(rock[land.kind == fl.SHELL]), "a land's SHELL point is not the plane's")
        self.assertFalse(np.any(land.kind[mask(land, row(1, 1, 0))] == fl.SHELL), "the strip past the mouth went to the shell in the land")

    def test_shell_planes_round_trip(self):
        caves = {"1": row(0, 0, 0, sky="underground", terrain="CAVERN"), "3": row(4, 0, 0, sky="roofed", terrain="INDOORS")}
        plane = fl.shell_plane(caves, {"1"})
        shells = {}
        head, _ = fl.decode(fl.encode({}, {"f": plane}, {"f": [("1", "west")]}), shells)
        self.assertEqual(head["shell_reach"], fl.SHELL_REACH)
        self.assertTrue(np.array_equal(shells["f"].planes[0], plane.planes[0]))
        self.assertEqual(head["ways_out"], {"f": [["1", "west"]]})

    def test_a_way_outs_cell_is_never_the_shells(self):
        """The shell's plane gives up the outside cell of each way out (frame_ways_out()) to the surround's ground, in an all-shell frame
        too, whose plane then reaches a cell past its rooms; every other point of it stays the shell's."""
        caves = {"1": row(0, 0, 0, sky="underground", terrain="CAVERN"), "2": row(1, 0, 0, sky="underground", terrain="CAVERN")}
        edges = [{"a": "2", "b": "9", "dir_a": "east", "dir_b": "west", "exit_a": True, "exit_b": True, "kind": "drawn", "passage": "into-space"},
                 {"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "exit_a": True, "exit_b": True, "kind": "open", "passage": "level"}]
        ways = shell_rock.frame_ways_out(caves, edges)
        self.assertEqual(ways, [("2", "east")])
        plane = fl.shell_plane(caves, {"1", "2"}, ways)
        px, py = fl.point_axes(plane.west, plane.north, plane.wide, plane.deep)
        x0, y0, x1, y1 = shell_rock.outside_box(shell_rock.lattice_rect(caves["2"]), "east")
        cell = ((py > y0) & (py < y1))[:, None] & ((px > x0) & (px < x1))[None, :]
        self.assertTrue(cell.any(), "the plane reaches the outside cell")
        self.assertFalse(plane.planes[0][cell].any(), "the outside cell went to the shell")
        self.assertTrue(plane.planes[0][~fl.outside({k: shell_rock.lattice_rect(r) for k, r in caves.items()}, ways, px, py)].all())


class ShellPlaneStoreys(unittest.TestCase):
    """FIX.974: one shell plane a storey, by that storey's rooms alone, on a made-up two-storey frame. A cave on storey 1 straight over a kept
    room on storey 0, and a cave on storey 0 under a kept room on storey 1."""

    def setUp(self):
        self.rows = {"1": row(0, 0, 1, floor=LH, sky="underground", terrain="CAVERN"), "2": row(0, 0, 0, sky="roofed", terrain="INDOORS"),
                     "3": row(4, 0, 0, sky="underground", terrain="CAVERN"), "4": row(4, 0, 1, floor=LH, sky="roofed", terrain="INDOORS")}
        self.plane = fl.shell_plane(self.rows, {"1", "3"})
        self.at = SimpleNamespace(west=self.plane.west, north=self.plane.north, wide=self.plane.wide, deep=self.plane.deep, height=self.plane.planes[0])

    def test_one_plane_for_each_storey_the_frame_has(self):
        self.assertEqual(set(self.plane.planes), {0, 1})
        self.assertEqual(self.plane.planes[0].shape, self.plane.planes[1].shape)

    def test_a_room_on_one_storey_never_owns_the_rock_of_the_other(self):
        self.assertFalse(self.plane.planes[0][mask(self.at, self.rows["1"])].any(), "storey 1's cave took the rock over storey 0's kept room")
        self.assertFalse(self.plane.planes[1][mask(self.at, self.rows["3"])].any(), "storey 0's cave took the rock under storey 1's kept room")

    def test_a_room_on_one_storey_never_cuts_the_rock_of_the_other(self):
        self.assertTrue(self.plane.planes[1][mask(self.at, self.rows["1"])].all(), "storey 0's kept room cut storey 1's cave rock")
        self.assertTrue(self.plane.planes[0][mask(self.at, self.rows["3"])].all(), "storey 1's kept room cut storey 0's cave rock")

    def test_each_plane_is_the_rule_on_its_own_storeys_rooms(self):
        px, py = fl.point_axes(self.plane.west, self.plane.north, self.plane.wide, self.plane.deep)
        rects = {rid: shell_rock.lattice_rect(r) for rid, r in self.rows.items()}
        self.assertTrue(np.array_equal(self.plane.planes[0], shell_rock.shell_rock(self.rows, rects, ["3"], ["2", "3"], px, py)))
        self.assertTrue(np.array_equal(self.plane.planes[1], shell_rock.shell_rock(self.rows, rects, ["1"], ["1", "4"], px, py)))

    def test_a_storey_with_no_shell_room_owns_no_rock(self):
        rows = dict(self.rows, **{"5": row(2, 0, 2, floor=2 * LH, sky="roofed", terrain="INDOORS")})
        plane = fl.shell_plane(rows, {"1", "3"})
        self.assertFalse(plane.planes[2].any())

    def test_a_way_out_cuts_only_its_own_storey(self):
        plane = fl.shell_plane(self.rows, {"1", "3"}, [("3", "west")])
        px, py = fl.point_axes(plane.west, plane.north, plane.wide, plane.deep)
        cut = fl.outside({k: shell_rock.lattice_rect(r) for k, r in self.rows.items()}, [("3", "west")], px, py)
        self.assertFalse(plane.planes[0][cut].any())
        mine = fl.shell_plane(self.rows, {"1", "3"})
        self.assertTrue(np.array_equal(plane.planes[1], mine.planes[1]), "storey 0's way out cut storey 1's plane")

    def test_every_storeys_plane_round_trips(self):
        shells = {}
        fl.decode(fl.encode({}, {"f": self.plane}, {}), shells)
        self.assertEqual(set(shells["f"].planes), {0, 1})
        for storey in (0, 1):
            self.assertTrue(np.array_equal(shells["f"].planes[storey], self.plane.planes[storey]))

    def test_a_footing_room_over_a_cave_a_storey_down_keeps_its_land(self):
        """The land's kind SHELL by the storey the land comes from: a field under the sky on storey 0 over a shell cave on storey -1
        keeps its land past it; the cave never takes it."""
        rows = {"1": row(0, 0, 0, w=2.0), "2": row(3, 0, -1, floor=-LH, sky="underground", terrain="CAVERN"),
                "3": row(4, 0, -1, floor=-LH, sky="underground", terrain="CAVERN")}
        land = fl.make(rows, shelled={"2", "3"})
        self.assertIsNotNone(land)
        self.assertFalse(np.any(land.kind == fl.SHELL), "a cave a storey down took the field's land")
        self.assertTrue(np.all(land.kind[mask(land, row(2, 0, 0))] == fl.OPEN), "the land between the field and the cave is not the field's")

    def test_an_older_file_is_refused(self):
        import json
        import zlib
        head = json.dumps({"schema": fl.SCHEMA - 1, "frames": {}, "shells": {}}).encode()
        raw = b"FLND" + len(head).to_bytes(4, "little") + head
        with self.assertRaises(ValueError):
            fl.decode(b"D" + zlib.compress(raw), {})


class GroundFaces(unittest.TestCase):
    """Contract: every dry open point states the family a face cut there would have (the client cuts the land under a drawn room or plot):
    the kind of its own land, whether or not a drop of the baked land is near; a drop's own face and every point that is no open land keep
    what they have."""

    def land(self, terrain, facts=None):
        return fl.make({"1": row(0, 0, 0, terrain=terrain)}, facts)

    def open_dry(self, land):
        return (land.kind == fl.OPEN) & (land.water == 0)

    def test_a_rock_hill_without_a_drop_states_rock(self):
        land = self.land("MOUNTAINS")
        self.assertTrue(max(float(np.abs(np.diff(land.height, axis=a)).max()) for a in (0, 1)) < fl.FACE_DROP)
        self.assertTrue(np.all(land.face[self.open_dry(land)] == 1 + fk.ROCK))

    def test_an_earth_hill_without_a_drop_states_earth(self):
        land = self.land("FIELD")
        self.assertTrue(np.all(land.face[self.open_dry(land)] == 1 + fk.CLAY))

    def test_dry_hills_state_sandstone(self):
        land = self.land("HILLS", {"1": {"terrain": "HILLS", "region": fk.DRY_REGIONS[0]}})
        self.assertTrue(np.all(land.face[self.open_dry(land)] == 1 + fk.SANDSTONE))

    def test_a_room_point_states_none(self):
        land = self.land("MOUNTAINS")
        self.assertFalse((land.face[land.kind == fl.ROOM] > 0).any())

    def test_a_drop_keeps_its_own_face(self):
        tagged = np.zeros((4, 4), np.uint8)
        tagged[1, 1] = 1 + fk.ICE
        kind = np.zeros((4, 4), np.uint8)
        got = fl.ground_faces(tagged, kind, np.zeros((4, 4), np.uint8), np.zeros((4, 4), np.int32), ["1"], {}, {"1": row(0, 0, 0)})
        self.assertEqual(int(got[1, 1]), 1 + fk.ICE)
        self.assertEqual(int(got[0, 0]), 1 + fk.CLAY)


class Terraces(Rules, unittest.TestCase):
    def setUp(self):
        self.rows = {
            "1": row(0, 0, 0), "2": row(0, 0, 1), "3": row(1, 0, 1), "4": row(2, 0, 2, 0.4), "5": row(0, 1, -1, terrain="CITY", sky="roofed"),
            "6": row(3, 3, 3, w=2.0, h=2.0),
        }
        self.land = fl.make(self.rows)

    def test_footing(self):
        self.assert_footing(self.land, self.rows)

    def test_nothing_covered(self):
        self.assert_nothing_covered(self.land, self.rows)

    def test_faces_at_drops(self):
        self.assert_faces(self.land)
        self.assertTrue(fl.drop_points(self.land.height).any(), "the land has a drop")

    def test_past_the_rooms_never_under_the_base(self):
        self.assertGreaterEqual(float(self.land.height.min()), self.land.base - UNDER_ROOM - 1e-3)

    def test_grade_and_cover(self):
        rows = {"1": row(0, 0, 0, terrain="CITY"), "2": row(2, 0, 1, terrain="FIELD"), "3": row(3, 0, 1, terrain="MOUNTAINS")}
        land = fl.make(rows)
        back = fl.decode(fl.encode({"mixed": land}))[1]["mixed"]
        for rid, layer in zip(rows, ("gravel", "grass_short", "rock")):
            self.assertTrue(np.all(back.cover[mask(land, rows[rid])] == fl.cover_codecs.LAYERS.index(layer)))
        self.assert_footing(back, rows)
        self.assert_nothing_covered(back, rows)
        px, py = game_axes(back)
        profile = back.height[abs(py).argmin(), px > 3.5 + fl.SPREAD / fl.PER]
        self.assertTrue(np.allclose(profile[:fl.TERRACE], LH * (1 - np.arange(1, fl.TERRACE + 1) / fl.TERRACE) - UNDER_ROOM, atol=0.006))
        land.cover = None
        self.assertIsNone(fl.decode(fl.encode({"old": land}))[1]["old"].cover)

    def test_round_trip(self):
        head, lands = fl.decode(fl.encode({"f": self.land}))
        back = lands["f"]
        self.assertEqual(head["per"], fl.PER)
        self.assertTrue(np.allclose(back.height, self.land.height, atol=0.006))
        self.assertTrue(np.array_equal(back.face, self.land.face) and np.array_equal(back.kind, self.land.kind))
        self.assertTrue(np.array_equal(back.storey, self.land.storey))

    def test_storey_is_the_room_the_land_stands_for(self):
        """Under a room the land stands for its storey or a lower room's (the client cuts the land at the storey shown by it); every point's
        storey is one of the frame's."""
        for rid, r in footing_rooms(self.rows).items():
            self.assertTrue(np.all(self.land.storey[mask(self.land, r)] <= int(r[4])), "room %s's land stands for a higher storey" % rid)
        low, high = self.land.storeys
        self.assertTrue(np.all((self.land.storey >= low) & (self.land.storey <= high)))
        self.assertTrue((self.land.storey == high).any(), "the top storey's room holds land of its own")


class BetweenRooms(Rules, unittest.TestCase):
    GRADE = fl.LEVEL_HEIGHT / fl.TERRACE

    def land(self, high):
        rows = {"low": row(0, 0, 0, sky="roofed"), "high": high}
        land = fl.make(rows)
        self.assert_footing(land, rows)
        self.assert_nothing_covered(land, rows)
        self.assert_faces(land)
        px, py = game_axes(land)
        between = np.ix_((py > -0.5) & (py < 0.5), (px > 0.25) & (px < high[0] + 0.25))
        height, open_ = land.height[between], land.kind[between] == fl.OPEN
        for axis in (0, 1):
            step = np.abs(np.diff(height, axis=axis))
            both = open_[1:, :] & open_[:-1, :] if axis == 0 else open_[:, 1:] & open_[:, :-1]
            self.assertLessEqual(float(step[both].max()), self.GRADE + 0.02, "a step in the open land between the rooms")
        return land

    def strip(self, land, high):
        px, py = game_axes(land)
        cols = (px > 0.5) & (px < high[0])
        return land.height[np.ix_((py > -0.25) & (py < 0.25), cols)]

    def test_a_strip_wide_enough_eases_from_one_floor_to_the_other(self):
        high = row(1.5, 0, 0, floor=2.3, sky="roofed")
        profile = self.strip(self.land(high), high)[0]
        self.assertAlmostEqual(float(profile[0]), -UNDER_ROOM, delta=0.02)
        self.assertAlmostEqual(float(profile[-1]), 2.3 - UNDER_ROOM, delta=0.02)
        self.assertTrue(np.all(np.diff(profile) >= -0.02))

    def test_a_narrow_strip_keeps_the_step_at_the_higher_rooms_side(self):
        high = row(1.25, 0, 1, sky="roofed")
        profile = self.strip(self.land(high), high)[0]
        self.assertAlmostEqual(float(profile[0]), -UNDER_ROOM + self.GRADE, delta=0.02)
        self.assertLessEqual(float(profile.max()), len(profile) * self.GRADE, "a wedge against the higher room")

    def test_a_wide_enough_gap_leaves_no_step_at_either_rooms_edge(self):
        high = row(1.75, 0, 0, floor=6.9, sky="roofed")
        land = self.land(high)
        px, py = game_axes(land)
        between = np.ix_((py > -0.5) & (py < 0.5), (px > 0.25) & (px < high[0] + 0.25))
        height, kind = land.height[between], land.kind[between]
        on = (kind == fl.OPEN) | (kind == fl.ROOM)
        for axis in (0, 1):
            step = np.abs(np.diff(height, axis=axis))
            both = on[1:, :] & on[:-1, :] if axis == 0 else on[:, 1:] & on[:, :-1]
            self.assertLessEqual(float(step[both].max()), self.GRADE + 0.03, "a step at a room's edge")

    def test_the_land_past_an_eased_spread_starts_from_its_rim(self):
        land = self.land(row(2, 0, 0, floor=6.9, sky="roofed"))
        open_ = land.kind == fl.OPEN
        step = np.abs(np.diff(land.height, axis=0))
        self.assertLessEqual(float(step[open_[1:, :] & open_[:-1, :]].max()), self.GRADE + 0.02, "the land past the rim stands over it")


class WallTops(Rules, unittest.TestCase):
    """A wall top (a rampart, a wall walk: bake/side_pieces/frame_land.py wall_top(), MAPEDIT.766) spreads no plateau past its sides: the open land
    next to it is a storey under it at the most, while any other raised room keeps its flat spread; a name beside or in the wall is no wall top."""

    def setUp(self):
        # a street at storey 0, a wall walk over its north side (storey 1) and a raised terrace (storey 1) far east of it
        self.rows = {"1": row(0, 0, 0), "2": row(0, 1, 1), "3": row(6, 0, 1), "4": row(6, -1, 0)}
        self.facts = {"1": {"name": "Below the Rampart"}, "2": {"name": "Atop the City Wall"}, "3": {"name": "A Grassy Terrace"},
                      "4": {"name": "Wall Street"}}
        self.land = fl.make(self.rows, self.facts)

    def test_rules(self):
        self.assert_footing(self.land, self.rows)
        self.assert_nothing_covered(self.land, self.rows)
        self.assert_faces(self.land)

    def test_names(self):
        low = min(fl.spread_of(r) for r in self.rows.values())
        self.assertEqual([rid for rid in self.rows if fl.wall_top(rid, self.rows, self.facts, low)], ["2"])

    def test_no_plateau_past_a_wall_top(self):
        px, py = game_axes(self.land)
        wall, terrace = self.rows["2"], self.rows["3"]
        open_ = self.land.kind == fl.OPEN
        # the open points a cell north of the wall walk, and a cell north of the terrace
        north_of_wall = np.zeros(open_.shape, bool)
        north_of_wall[np.ix_((py > wall[1] + 1.2) & (py < wall[1] + 2.0), (px > wall[0]) & (px < wall[0] + 1.0))] = True
        north_of_terrace = np.zeros(open_.shape, bool)
        north_of_terrace[np.ix_((py > terrace[1] + 1.2) & (py < terrace[1] + 2.0), (px > terrace[0]) & (px < terrace[0] + 1.0))] = True
        self.assertTrue(np.all(self.land.height[north_of_wall & open_] < top(wall) - 1.0), "a plateau at the wall top's height past it")
        self.assertTrue(np.all(self.land.height[north_of_terrace & open_] > top(terrace) - 0.1), "a raised terrace lost its flat spread")


class OuterLand(unittest.TestCase):

    def setUp(self):
        self.rows = {"1": row(0, 0, 0, terrain="CITY"), "2": row(0, 2, 1, terrain="CITY"), "3": row(12, 0, -2)}
        self.land = fl.make(self.rows)

    def border(self, land):
        h = land.height
        return np.concatenate((h[0], h[-1], h[:, 0], h[:, -1]))

    def test_a_dry_side_runs_on_at_its_rooms_level(self):
        px, py = game_axes(self.land)
        self.assertGreater(float(self.land.height[abs(py).argmin(), 0]), -0.5, "the land west of the street sinks to the low room's level")
        self.assertGreater(float(self.land.height[0, abs(px).argmin()]), -0.5, "the land north of the street sinks to the low room's level")

    def test_a_low_dry_room_keeps_its_ground(self):
        py = game_axes(self.land)[1]
        self.assertLess(float(self.land.height[abs(py).argmin(), -1]), top(self.rows["3"]) + 0.5)

    def test_a_room_above_the_ground_lifts_nothing(self):
        self.assertLessEqual(float(self.border(self.land).max()), 0.0)

    def test_a_river_keeps_the_base_and_its_banks_land_stands_with_the_town(self):
        rows, kinds = RiverBodies().river()
        land = fl.make(rows, world_kinds=kinds)
        px = game_axes(land)[0]
        town = (px > 1.0) & (px < 5.0)
        self.assertTrue(np.all(land.height[0, town] > -0.5) and np.all(land.height[-1, town] > -0.5), "the field past the town sinks to the river")
        wet = land.water[:, -1] > 0
        self.assertTrue(wet.any(), "the river does not reach the land's east edge")
        self.assertLess(float(land.height[wet, -1].max()), top(rows["w0"]), "land over the river at the edge")
        self.assertFalse(any(fl.water_faults(land, rows).values()))


class Water(Rules, unittest.TestCase):
    def setUp(self):
        self.rows = {
            "10": row(0, 0, 1), "11": row(1, 0, 1), "12": row(0, -1, -1, 0.2, terrain="WATER", water="sea", opens="south:900"),
            "13": row(1, -1, -1, 0.2, terrain="WATER", water="river"), "14": row(4, 0, 0, terrain="WATER", water="sea"),
        }

    def test_level_is_the_rooms_floor_and_kind_the_world_waters(self):
        land = fl.make(self.rows, world_kinds={"900": "river"})
        bodies = {tuple(b["rooms"]): b for b in land.bodies}
        piers = bodies[("12", "13")]
        self.assertAlmostEqual(piers["level"], top(self.rows["12"]), places=3)
        self.assertEqual((piers["kind"], piers["kind_by"]), ("river", "world"))
        self.assert_footing(land, self.rows)
        self.assert_nothing_covered(land, self.rows)
        self.assert_faces(land)

    def test_river_current_requires_unambiguous_words_across_the_body(self):
        facts = {"12": {"text": "Dirty water flows westwards."}, "13": {"text": "A road runs east."}}
        world = {"900": "river"}
        def current():
            land = fl.make(self.rows, facts=facts, world_kinds=world)
            return next(b.get("current") for b in land.bodies if "12" in b["rooms"])
        self.assertEqual(current(), [-1, 0])
        facts["12"]["text"] = "The current begins to\ntug you westward with increasing speed."
        self.assertEqual(current(), [-1, 0])
        facts["13"]["text"] = "The river flows to the east."
        self.assertIsNone(current())
        facts.clear()
        self.assertIsNone(current())
        facts["13"] = {"text": "The current flows north."}
        world["900"] = "lake"
        self.assertIsNone(current())

    def test_words_only_where_no_world_water(self):
        land = fl.make(self.rows, world_kinds={})
        bodies = {tuple(b["rooms"]): b for b in land.bodies}
        self.assertEqual((bodies[("14",)]["kind"], bodies[("14",)]["kind_by"]), ("sea", "words"))
        self.assertEqual(bodies[("12", "13")]["kind_by"], "words")

    def test_a_body_on_the_world_runs_to_the_lands_edge(self):
        land = fl.make(self.rows, world_kinds={"900": "river"})
        body = next(b["id"] for b in land.bodies if "12" in b["rooms"])
        cols = np.nonzero(mask(land, self.rows["12"]).any(axis=0))[0]
        core = cols[len(cols) // 4: len(cols) - len(cols) // 4]      # its banks wander (R5, course()): the course's middle reaches the edge
        self.assertTrue(np.all(land.water[-1, core] == body))
        wet = land.water == body
        self.assertTrue(np.all(land.height[wet] < top(self.rows["12"])))     # the bed under the level
        self.assertGreaterEqual(float(land.height[~wet & (land.kind == fl.OPEN)].min()), top(self.rows["12"]) - UNDER_ROOM - 1e-3)    # no land under it beside


class RiverBodies(Rules, unittest.TestCase):
    """The five rule checks of the instance study's 2c (2026-12-03), on made frames: a river through a town, a storey under its streets,
    under two water gates (sky underground) and over a room under its water; it opens on the world at both ends, a pool at the west, a
    river at the east (the Greyflood through Tharbad). Rules, not map state."""

    def river(self, west_kind="lake"):
        rows = {}
        for x in range(0, 7):
            sky = fl.UNDERGROUND if x in (1, 5) else "open"
            opens = "west:900" if x == 0 else ("east:901" if x == 6 else "")
            rows["w%d" % x] = row(x, 0, -1, sky=sky, terrain="WATER", water="lake" if x in (1, 5) else "river", opens=opens)
            rows["n%d" % x] = row(x, 1, 0, terrain="CITY")
            rows["s%d" % x] = row(x, -1, 0, terrain="CITY")
        rows["g1"] = row(1, 0, 0, sky="roofed", terrain="CITY")       # the wall's gate room over the west water gate
        rows["b3"] = row(3, 0, 0, terrain="CITY")                     # the bridge over the river
        rows["u3"] = row(3, 0, -2, terrain="UNDERWATER")              # a room under the water, under the bridge
        rows["k9"] = row(9, 3, -1, sky=fl.UNDERGROUND, terrain="WATER", water="lake")   # a cave's pool joining no open water
        return rows, {"900": west_kind, "901": "river"}

    def faults(self, west="lake"):
        rows, kinds = self.river(west)
        land = fl.make(rows, world_kinds=kinds)
        return land, rows, fl.water_faults(land, rows)

    def test_r1_no_two_bodies_joined_through_water(self):
        land, rows, faults = self.faults()
        self.assertEqual(faults["joined"], [])
        self.assertFalse(any("k9" in b["rooms"] for b in land.bodies), "a cave's pool joining no open water became a body")
        self.assert_footing(land, rows)
        self.assert_nothing_covered(land, rows)

    def test_r2_every_open_water_room_carries_its_body(self):
        self.assertEqual(self.faults()[2]["dry"], [])

    def test_r3_a_body_open_at_two_ends_runs_whatever_its_order(self):
        for west in ("lake", "river"):
            self.assertEqual(self.faults(west)[2]["still"], [])

    def test_r4_the_land_past_a_river_stands_a_bank_over_it(self):
        land, rows, faults = self.faults()
        self.assertEqual(faults["flush"], [])
        level = top(rows["w0"])
        far = (fl.distance_to(land.water > 0, fl.BANK + 1) == np.inf) & (land.kind == fl.OPEN)
        self.assertTrue(np.all(land.height[far] > level), "open land past the bank under or flush with the river")

    def test_r5_no_course_edge_on_a_cell_line_past_two_cells(self):
        for way in ("east", "west", "north", "south"):
            rows = {"r": row(0, 0, 0, terrain="WATER", water="river", opens=way + ":901"), "t": row(-1, 0, 1, terrain="CITY")}
            land = fl.make(rows, world_kinds={"901": "river"})
            self.assertTrue(((land.water > 0) & (land.kind == fl.WATER)).sum() > fl.PER * fl.PER, "no course %s" % way)
            self.assertEqual(fl.water_faults(land, rows)["straight"], [], "a course %s on a cell line" % way)


class LonePool(Rules, unittest.TestCase):
    """MAPEDIT.799 (the user at A Big Pond 84, 2026-11-15: "the pond is not a pond here, terrain broken, floor broken"): a room of water its
    own floor draws as a lone pool (the row's water POOL, WaterRooms.mark_pools()) is no body of the land. As a body it was a square sheet
    hiding that floor (FrameLandFile.sheet_room()) over a pit BED deep the room's whole size; the land under it is its floor, as any room's."""

    def setUp(self):
        self.rows = {"30": row(0, 0, 1), "31": row(1, 0, 0), "32": row(2, 0, 0, terrain="SHALLOW", water=fl.POOL),
                     "33": row(3, 0, 0, terrain="WATER", water="lake")}

    def test_a_pool_its_floor_draws_is_no_body(self):
        land = fl.make(self.rows)
        self.assertFalse(any("32" in b["rooms"] for b in land.bodies), "a lone pool made a body")
        m = mask(land, self.rows["32"])
        self.assertTrue(np.all(land.water[m] == 0), "water points under a lone pool")
        self.assertTrue(np.all(land.kind[m] == fl.ROOM), "a lone pool's points are not its floor's")
        self.assertTrue(np.all(np.abs(land.height[m] - top(self.rows["32"])) < 0.02), "a pit under a lone pool")
        self.assert_footing(land, {rid: r for rid, r in self.rows.items() if rid != "33"})
        self.assert_nothing_covered(land, self.rows)

    def test_other_water_is_still_a_body(self):
        land = fl.make(self.rows)
        self.assertTrue(any(b["rooms"] == ["33"] for b in land.bodies))

    def test_a_pond_under_level_ground_cuts_no_ditch_past_its_bank(self):
        rows = {"%d,%d" % (x, y): row(x, y, 0) for x in range(-2, 3) for y in (-1, 0) if (x, y) != (0, 0)}
        rows.update({"pond": row(0, 0, -1, terrain="WATER", water="lake"), "far": row(2, 10, 0)})
        land = fl.make(rows)
        self.assertTrue(land.wet_middle(rows["pond"]))
        _, py = game_axes(land)
        level = top(rows["far"]) - UNDER_ROOM
        beyond = land.height[(py > 3.5) & (py < 9.5)]
        self.assertTrue(np.all(np.abs(beyond - level) < 0.02), "the ground past the bank lies %.2f under its rooms" % (level - beyond.min()))


class Rock(unittest.TestCase):
    def test_underground_frame_has_no_land(self):
        rows = {"20": row(0, 0, 0, sky="underground", terrain="CAVERN"), "21": row(0, 0, -1, sky="underground", terrain="TUNNEL")}
        self.assertIsNone(fl.make(rows))

    def test_a_vessel_frame_has_no_land(self):
        # FIX.596 (decided by Fable, 2026-11-21): a ship's storeys stand on its hull, its sea is its mooring's; a frame of two storeys
        # beside it keeps its land
        rows = {"40": row(0, 0, 0, sky="roofed", terrain="INDOORS"), "41": row(0, 0, -1, sky="roofed", terrain="INDOORS")}
        table = {"frames": {"space:ship": {"kind": "portal", "vessel": True, "rooms": rows},
                            "space:house": {"kind": "portal", "rooms": {"42": row(0, 0, 0), "43": row(0, 0, 1)}}}}
        lands = fl.make_all(table)
        self.assertNotIn("space:ship", lands)
        self.assertIn("space:house", lands)

    def test_single_storeys_keep_their_own_ground(self):
        for sky in ("open", "roofed"):
            rows = {"22": row(0, 0, 0, 1.2, sky=sky), "23": row(1, 0, 0, sky=sky)}
            land = fl.make(rows)
            for record in rows.values():
                self.assertTrue(np.allclose(land.height[mask(land, record)], top(record), atol=0.05))

    def test_one_level_bank_shares_a_water_body(self):
        rows = {"22": row(0, 0, 0, terrain="WATER", water="river"), "23": row(1, 0, 0, 1.2, terrain="CITY")}
        land = fl.make(rows)
        self.assertEqual(len(land.bodies), 1)
        self.assertTrue(land.wet_middle(rows["22"]))
        self.assertLess(land.bodies[0]["level"], 0.0)
        self.assertTrue(np.any(land.water[mask(land, rows["22"])] == 0))
        self.assertTrue(np.all(land.water[mask(land, rows["23"])] == 0))

    def test_underground_room_is_left_to_rock(self):
        rows = {"24": row(0, 0, 0), "25": row(0, 0, 1), "26": row(3, 0, 0, sky="underground", terrain="CAVERN")}
        land = fl.make(rows)
        self.assertTrue(np.all(land.kind[mask(land, rows["26"])] == fl.ROCK))


class SeaFront(Rules, unittest.TestCase):
    """A quay whose west side the edge table closes as the sea's, facing out of the frame (the Grey Havens' harbour): the sea lies beyond it."""

    def setUp(self):
        self.rows = {"40": row(0, 0, 0, terrain="CITY"), "41": row(1, 0, 0, terrain="CITY"), "42": row(1, 0, 1, terrain="CITY")}
        sea = {"bank": "", "door": False, "kind": "none", "sea": True}
        self.table = {"frames": {"f": {"rooms": self.rows}}, "edges": [
            {"a": "40", "b": None, "dir_a": "west", "dir_b": "", "closure_a": sea},
            {"a": "40", "b": "41", "dir_a": "east", "dir_b": "west", "closure_a": sea, "closure_b": sea}]}

    def test_fronts_face_out_of_the_frame(self):
        fronts = fl.sea_fronts(self.table, "f")
        self.assertEqual((fronts["sides"], fronts["by"]), ({"40": ["west"]}, "words"))

    def test_the_sea_lies_beyond_the_front_to_the_lands_edge(self):
        land = fl.make(self.rows, fronts=fl.sea_fronts(self.table, "f"))
        sea = [b for b in land.bodies if b["kind"] == "sea"]
        self.assertEqual(len(sea), 1)
        self.assertAlmostEqual(sea[0]["level"], top(self.rows["40"]) - fl.SEA_DROP, places=3)
        wet = land.water == sea[0]["id"]
        rows_in = np.nonzero(mask(land, self.rows["40"]).any(axis=1))[0]
        cols_in = np.nonzero(mask(land, self.rows["40"]).any(axis=0))[0]
        self.assertTrue(np.all(wet[rows_in, :cols_in.min()]), "the sea from the quay's side to the land's edge")
        self.assertFalse(wet[:, cols_in.max() + 1:].any(), "no sea beyond the quay's other sides")
        self.assertTrue(np.all(land.height[wet] < sea[0]["level"]))
        self.assert_footing(land, self.rows)
        self.assert_nothing_covered(land, self.rows)
        self.assert_faces(land)


    def test_the_sea_beyond_is_the_frames_own_sea_rooms(self):
        rows = dict(self.rows, **{"43": row(-1, 2, 0, terrain="WATER", water="sea")})
        table = {"frames": {"f": {"rooms": rows}}, "edges": self.table["edges"]}
        land = fl.make(rows, fronts=fl.sea_fronts(table, "f"))
        sea = [b for b in land.bodies if b["kind"] == "sea"]
        self.assertEqual(len(sea), 1, "one sea: the fronts' joins the frame's rooms of the sea")
        self.assertAlmostEqual(sea[0]["level"], top(rows["43"]), places=3)
        self.assert_footing(land, rows)
        self.assert_nothing_covered(land, rows)


class HandFront(Rules, unittest.TestCase):
    """A sea front a hand states (HAND_FRONTS, FIX.596: Avallone's quay where the White Ship lies, an exit's side, no sea closure): the sea lies
    beyond it as beyond a front the edges close as the sea's."""

    def setUp(self):
        self.rows = {"70": row(0, 0, 0, terrain="CITY"), "71": row(1, 0, 0, terrain="CITY"), "72": row(0, 2, 2, terrain="CITY")}
        self.table = {"frames": {"f": {"rooms": self.rows}, "space:ship": {"vessel": True, "rooms": {"73": row(0, -1, 0)}}},
                      "edges": [{"a": "73", "b": "70", "dir_a": "north", "dir_b": "south", "closure_b": {"kind": "none", "sea": False}}]}
        self.saved = fl.HAND_FRONTS
        fl.HAND_FRONTS = {"f": {"70": ["south"]}}

    def tearDown(self):
        fl.HAND_FRONTS = self.saved

    def test_no_front_without_the_hand(self):
        fl.HAND_FRONTS = {}
        self.assertIsNone(fl.sea_fronts(self.table, "f"))

    def test_the_sea_lies_beyond_the_hands_front(self):
        fronts = fl.sea_fronts(self.table, "f")
        self.assertEqual(fronts["sides"], {"70": ["south"]})
        land = fl.make(self.rows, fronts=fronts)
        sea = [b for b in land.bodies if b["kind"] == "sea"]
        self.assertEqual(len(sea), 1)
        self.assertAlmostEqual(sea[0]["level"], top(self.rows["70"]) - fl.SEA_DROP, places=3)
        wet = land.water == sea[0]["id"]
        rows_in = np.nonzero(mask(land, self.rows["70"]).any(axis=1))[0]
        cols_in = np.nonzero(mask(land, self.rows["70"]).any(axis=0))[0]
        self.assertTrue(np.all(wet[rows_in.max() + 1:, cols_in.min():cols_in.max() + 1]), "the sea from the quay's south side to the land's edge")
        self.assert_footing(land, self.rows)
        self.assert_nothing_covered(land, self.rows)

    def test_the_hands_fronts_name_rooms_of_their_frame(self):
        for fid, sides in self.saved.items():
            for rid, ways in sides.items():
                self.assertTrue(set(ways) <= set(fl.CHANNEL_WAYS), (fid, rid, ways))


class SunkFloor(Rules, unittest.TestCase):
    """A roofed room whose floor is sunk under its storey (a cellar) does not dig the land round its building down to it."""

    def setUp(self):
        self.rows = {"50": row(0, 0, 0), "51": row(1, 0, 0), "52": row(0, 0, 1), "53": row(4, 0, 0, -LH, sky="roofed", terrain="CITY")}
        self.land = fl.make(self.rows)

    def test_rules(self):
        self.assert_footing(self.land, self.rows)
        self.assert_nothing_covered(self.land, self.rows)
        self.assert_faces(self.land)

    def test_the_land_round_it_stays_at_its_storey(self):
        inside = mask(self.land, self.rows["53"])
        self.assertGreaterEqual(float(self.land.height[~inside].min()), 0.0 - UNDER_ROOM - 1e-3)
        self.assertEqual(self.land.base, 0.0)


class SeaFromTheMask(Rules, unittest.TestCase):
    """A frame on its map cells whose world sea mask holds the land west of x = 0 (sea_fronts()' `sea_at`): every open point the mask holds and
    the open sea reaches is the sea, however near a room; a pier (a dock's name) on the mask stands over the sea; a quay keeps its land; a yard
    the rooms close round stays land; the shore is a bank, not a step."""

    def setUp(self):
        self.rows = {"60": row(1, 0, 0, terrain="CITY"), "61": row(2, 0, 0, terrain="CITY"), "62": row(2, 0, 1, terrain="CITY"),
                     "63": row(-1, 0, 0, terrain="CITY")}
        self.facts = {"63": {"name": "A Short Pier", "deck_front": "pier"}, "60": {"name": "Grand Quay"}}     # the client's deck (FIX.807)
        fronts = {"sides": {"60": ["west"]}, "by": "world", "sea_at": lambda x, y: np.asarray(x) < 1.0}
        self.land = fl.make(self.rows, self.facts, fronts=fronts)
        self.sea = next(b for b in self.land.bodies if b["kind"] == "sea")
        px, _ = game_axes(self.land)
        self.west = np.broadcast_to(px < 0.5, self.land.height.shape)

    def test_the_mask_is_the_sea(self):
        rooms = np.zeros(self.land.height.shape, bool)
        for rid in ("60", "61", "63"):
            rooms |= mask(self.land, self.rows[rid])
        wet = self.land.water == self.sea["id"]
        self.assertTrue(np.all(wet[self.west & ~rooms]), "an open point of the mask that is dry")
        self.assertFalse(wet[~self.west & ~rooms].any(), "sea off the mask")

    def test_a_pier_stands_over_the_sea_a_quay_on_land(self):
        wet = self.land.water == self.sea["id"]
        self.assertTrue(np.all(wet[mask(self.land, self.rows["63"]) & self.west]), "no sea under the pier")
        self.assertFalse(wet[mask(self.land, self.rows["60"])].any(), "sea under the quay")
        self.assertTrue(np.all(self.land.height[mask(self.land, self.rows["63"])] < self.sea["level"]))

    def test_the_shore_is_a_bank(self):
        wet = self.land.water == self.sea["id"]
        level = self.sea["level"]
        self.assertTrue(np.all(self.land.height[wet] < level))
        beside = np.zeros(wet.shape, bool)
        beside[:, :-1] |= ~wet[:, 1:] & (self.land.kind[:, 1:] == fl.OPEN)
        beside[:, 1:] |= ~wet[:, :-1] & (self.land.kind[:, :-1] == fl.OPEN)
        self.assertTrue(np.all(self.land.height[wet & beside] >= level - fl.BED / fl.BANK), "the sea's edge deep at an open shore: a step")
        self.assertTrue(np.any(self.land.height[wet] <= level - fl.BED + 1e-3), "the bed never reaches its depth")
        self.assert_nothing_covered(self.land, self.rows)

    def test_a_yard_closed_by_rooms_stays_land(self):
        ring = [(x, y) for x in range(-3, 0) for y in range(-1, 2) if (x, y) != (-2, 0)]
        rows = {str(70 + k): row(x, y, 0, terrain="CITY") for k, (x, y) in enumerate(ring)}
        rows["80"] = row(3, 0, 1, terrain="CITY")
        rows["81"] = row(3, 0, 0, terrain="CITY")
        land = fl.make(rows, {}, fronts={"sides": {"70": ["west"]}, "by": "world", "sea_at": lambda x, y: np.asarray(x) < 1.0})
        yard = mask(land, row(-2, 0, 0, w=0.5, h=0.5))
        self.assertFalse((land.water[yard] > 0).any(), "sea in a yard the rooms close round")


class StatedCoast(Rules, unittest.TestCase):
    """A space whose coast a hand states (data/overlays/frame_sides_hand.json, frame_coast.py): a town north of a gulf that opens west, with a yard
    between its houses, a quay, a pier, a pond, a jetty room of the sea on rocks and a bridge over a stream. Land is the default; the sea stands
    in the gulf, before the fronts and under the decks alone."""

    COAST: ClassVar = {
        "gulf": [[-12, -7, 4.5], [6, -7, 4.5], [10, -7, 2]],
        "rocks": [{"line": [[4, -3.4, 0.3], [4, -4.4, 0.5]], "top": -0.12, "reason": "r"}],
        "streams": [{"line": [[-1.5, 3, 0.2], [-4, 3, 0.3]], "level": -0.55, "current": "west", "under": [[-3, 3]],
                     "wood": [[-1, 3, 0.8], [-2, 3, 0.8]], "reason": "r"}],
    }

    @classmethod
    def setUpClass(cls):
        city = {"terrain": "CITY"}
        ring = [(x, y) for x in range(0, 3) for y in range(0, 3) if (x, y) != (1, 1)]
        cls.rows = {str(100 + k): row(x, y, 0, **city) for k, (x, y) in enumerate(ring)}
        cls.rows.update({"200": row(3, 0, 0, **city), "202": row(4, -3, 0, terrain="SHALLOW", water="sea"),
                         "203": row(7, 0, 0, -0.35, terrain="WATER", water="lake"), "204": row(7, -1, 0, -0.35, terrain="WATER", water="lake"),
                         "205": row(-3, 3, 0, **city), "206": row(2, 0, 1, **city), "207": row(3, -2, 0, **city), "208": row(4, -2, 0, **city)})
        cls.facts = {"207": {"name": "A Pier", "deck_front": "pier"}, "208": {"name": "A Pier", "deck_front": "pier"},
                     "202": {"name": "A Jetty", "deck_front": "jetty"}}
        cls.table = {"frames": {"f": {"rooms": cls.rows}}, "edges": [{"a": "200", "b": "", "dir_a": "south", "closure_a": {"sea": True}}]}
        cls.coast = fc.on_lattice(cls.COAST)
        cls.land = fl.make_all(cls.table, cls.facts, coasts={"f": cls.coast})["f"]
        cls.by_kind = {b["kind"]: b for b in cls.land.bodies}
        cls.sea = cls.land.water == cls.by_kind["sea"]["id"]
        px, py = fl.point_axes(cls.land.west, cls.land.north, cls.land.wide, cls.land.deep)
        cls.gx, cls.gy = np.meshgrid(px, py)
        cls.inside = np.zeros(cls.sea.shape, bool)
        for r in cls.rows.values():
            cls.inside |= mask(cls.land, r)

    def test_no_mask_of_the_worlds_sea_is_asked_for(self):
        asked = []
        real = fl.sea_fronts
        with mock.patch.object(fl, "sea_fronts", lambda table, fid, facts, folder, *rest: asked.append(folder) or real(table, fid, facts, None, *rest)):
            fl.make_all(self.table, self.facts, folder="a world", coasts={"f": self.coast})
            fl.make_all(self.table, self.facts, folder="a world")
        self.assertEqual(asked, [None, "a world"])

    def test_the_sea_traces_to_the_gulf_a_front_or_a_deck(self):
        way = float(np.hypot(*(a - b for a, b in zip(fc.wander(self.gx, self.gy), (self.gx, self.gy), strict=True))).max())
        gulf = fc.outside_line(self.coast["gulf"], self.gx, self.gy) <= way
        x0, y0, x1, _ = fl.lattice_rect(self.rows["200"])
        front = (self.gy < y0) & (self.gy >= y0 - fc.WATERFRONT - 2 * way) & (self.gx > x0 - way) & (self.gx < x1 + way)
        self.assertFalse((self.sea & ~gulf & ~front & ~self.inside).any())

    def test_a_yard_between_houses_and_the_ground_past_the_town_are_land(self):
        self.assertFalse(self.land.water[mask(self.land, row(1, 1, 0))].any())
        self.assertFalse(self.land.water[0].any(), "the land's north edge")

    def test_the_gulf_is_one_water_open_to_the_west(self):
        self.assertTrue(self.sea[:, 0].any(), "the gulf ends inside the land")
        start = np.zeros(self.sea.shape, bool)
        start[:, 0] = True
        self.assertTrue(np.array_equal(fc.flood(start, self.sea), self.sea), "a sea of its own")

    def test_the_quay_and_the_piers_have_water(self):
        x0, y0, x1, _ = fl.lattice_rect(self.rows["200"])
        before = (self.gy < y0) & (self.gy > y0 - 1.0) & (self.gx > x0) & (self.gx < x1)
        self.assertTrue(np.all(self.sea[before]))
        self.assertFalse(self.sea[mask(self.land, self.rows["200"])].any(), "sea under the quay")
        for rid in ("207", "208"):
            self.assertTrue(np.all(self.sea[mask(self.land, self.rows[rid])]), rid)

    def test_the_pond_stands_behind_a_bank_over_the_sea(self):
        lakes, sea = [b for b in self.land.bodies if b["kind"] == "lake"], self.by_kind["sea"]
        self.assertEqual({rid for b in lakes for rid in b["rooms"]}, {"203", "204"})
        self.assertEqual(len({b["level"] for b in lakes}), 1, "the pond has one level")
        lake = lakes[0]
        self.assertLess(lake["level"], min(top(self.rows[rid]) for rid in ("203", "204")))
        self.assertGreater(lake["level"], sea["level"])
        pond = np.isin(self.land.water, [b["id"] for b in lakes])
        pad = np.pad(pond, 1)
        beside = (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]) & ~pond
        self.assertFalse((beside & self.sea).any(), "the pond touches the sea")
        self.assertTrue(np.all(self.land.height[beside] > lake["level"]), "the pond's bank lies under its water")
        for rid in ("203", "204"):
            own = pond[mask(self.land, self.rows[rid])]
            self.assertTrue(own.any() and not own.all(), "room %s of the pond is a full square of water" % rid)

    def test_a_quays_water_stops_at_the_bank_of_a_pond_beside_it(self):
        for y in (0, -1, -2):
            rows = dict(self.rows, **{"209": row(5, y, 0, terrain="CITY")})
            edges = [*self.table["edges"], {"a": "209", "b": "", "dir_a": "east", "closure_a": {"sea": True}}]
            land = fl.make_all({"frames": {"f": {"rooms": rows}}, "edges": edges}, self.facts, coasts={"f": self.coast})["f"]
            sea = np.isin(land.water, [b["id"] for b in land.bodies if b["kind"] == "sea"])
            pond = np.isin(land.water, [b["id"] for b in land.bodies if b["kind"] == "lake"])
            pad = np.pad(pond, 1)
            beside = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
            with self.subTest(y=y):
                self.assertTrue(sea[mask(land, row(6, y, 0))].any(), "the quay has no water")
                self.assertFalse((beside & sea).any(), "the pond touches the sea")
                for rid in ("203", "204"):
                    here = mask(land, rows[rid])
                    self.assertFalse(sea[here].any(), "the sea in the pond's room %s" % rid)
                    self.assertTrue(pond[here].any(), rid)

    def test_the_jetty_of_the_sea_stands_on_rock_and_keeps_its_water(self):
        here = mask(self.land, self.rows["202"])
        self.assertTrue(np.all(self.sea[here]))
        self.assertGreater(float(self.land.height[here].max()), self.by_kind["sea"]["level"], "no rock over the water")
        self.assertLess(float(self.land.height[here].max()), top(self.rows["202"]), "rock through the jetty's floor")
        south = mask(self.land, row(4, -4.4, 0, w=0.4, h=0.4))
        self.assertTrue(np.all(self.land.water[south & (self.land.height > self.by_kind["sea"]["level"])] == 0))
        self.assertTrue(np.any(self.land.height[south] > self.by_kind["sea"]["level"]), "the rock past the jetty")

    def test_the_stream_runs_under_its_bridge_out_of_its_wood(self):
        stream = self.by_kind["river"]
        self.assertEqual(stream["current"], fl.FLOW_AXIS["west"])
        here = self.land.water == stream["id"]
        self.assertTrue((here & mask(self.land, self.rows["205"])).any(), "no stream under the bridge")
        self.assertTrue((here & ~self.inside).any())
        wood = (fc.outside_line(self.coast["streams"][0]["wood"], self.gx, self.gy) <= 0.0) & (self.land.kind == fl.OPEN)
        self.assertTrue(wood.any() and np.all(self.land.cover[wood] == fl.ground_layer("FOREST")))

    def test_the_water_rules_hold(self):
        self.assertEqual({k: v for k, v in fl.water_faults(self.land, self.rows).items() if v}, {})

    def test_a_beach_room_is_sand_with_a_curved_waterline_and_no_slab_edge(self):
        rows = dict(self.rows, **{"210": row(4, 0, 0, -0.35, terrain="WATER", water="lake")})
        coast = fc.on_lattice(dict(self.COAST, beaches=[{"at": [3, 0], "reason": "r"}]))
        land = fl.make_all(dict(self.table, frames={"f": {"rooms": rows}}), self.facts, coasts={"f": coast})["f"]
        self.assertEqual(land.beaches, ("200",))
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
        gx, gy = np.meshgrid(px, py)
        x0, y0, x1, y1 = fl.lattice_rect(rows["200"])
        room = (gx > x0) & (gx < x1) & (gy > y0) & (gy < y1)
        shape = (fl.PER, fl.PER)
        wet = (land.water > 0)[room].reshape(shape)
        sand = (land.cover == fl.cover_codecs.LAYERS.index("sand")) & (land.water == 0)
        self.assertTrue(np.isin(land.kind[room], (fl.OPEN, fl.WATER)).all())
        self.assertTrue((sand | (land.water > 0))[room].all())
        self.assertTrue((sand & ~room).any())
        depth = wet.sum(0)
        self.assertGreater(depth[2:6].min(), depth[[0, -1]].max())
        self.assertFalse(wet[:fl.PER // 2 + 1, 1:-1].any())
        heights = np.where(land.water > 0, np.nan, land.height)
        near = room | (np.hypot(gx - (x0 + x1) / 2, gy - (y0 + y1) / 2) < 0.6)
        self.assertLess(np.nanmax(np.abs(np.diff(heights, axis=0))[near[1:]]), fl.FACE_DROP)
        self.assertLess(np.nanmax(np.abs(np.diff(heights, axis=1))[near[:, 1:]]), fl.FACE_DROP)
        self.assertFalse({key: found for key, found in fl.water_faults(land, rows).items() if found})
        _, back = fl.decode(fl.encode({"f": land}))
        self.assertEqual(back["f"].beaches, land.beaches)

    def test_no_coast_past_the_rooms_runs_straight_on_a_cell_line(self):
        for sea, inside in ((self.sea, self.inside), (self.sea.T, self.inside.T)):
            for k in range(fl.PER, sea.shape[0], fl.PER):
                run = 0
                for edge in (sea[k - 1] != sea[k]) & ~inside[k - 1] & ~inside[k]:
                    run = run + 1 if edge else 0
                    self.assertLessEqual(run, 2 * fl.PER)

    def test_a_cliff_keeps_the_lands_height_at_the_shore(self):
        cliff = dict(self.COAST, cliffs=[{"line": [[-12, -2.5, 2], [2, -2.5, 2]], "reason": "r"}])
        steep = fl.make_all(self.table, self.facts, coasts={"f": fc.on_lattice(cliff)})["f"]
        dry = (steep.water == 0) & (steep.kind == fl.OPEN) & (self.gx < 0) & (self.gy < 0) & (self.gy > -3)
        self.assertGreater(float(steep.height[dry].min()), float(self.land.height[dry].min()) + 0.3)


class FrontWaterShore(unittest.TestCase):
    def test_a_fronts_water_leaves_its_side_whole_and_narrows_on_a_wandering_shore(self):
        px = py = np.arange(-2.0, 9.0, 0.125)
        gx, gy = np.meshgrid(px, py)
        rect = (0.0, 0.0, 1.0, 1.0)
        nothing = np.zeros(gx.shape, bool)
        sea = fc.sea_reach({"gulf": [[50.0, 50.0, 1.0], [51.0, 50.0, 1.0]]}, {"r": rect}, {"r": ["east"]}, [], [],
                           np.ones(gx.shape, bool), nothing, px, py)
        past, along = fc.beyond_side(rect, "east", gx, gy)
        self.assertTrue(sea[(past > 0.0) & (past <= fc.FRONT_STRAIGHT) & (along <= 0.0)].all())
        widths = sea[:, (px > rect[2] + fc.WATERFRONT - 1.0) & (px <= rect[2] + fc.WATERFRONT)].sum(axis=0) * 0.125
        self.assertLess(float(widths.mean()), rect[3] - rect[1])


class CoastFile(unittest.TestCase):
    """frame_coast.read(): a coast has a gulf or an inland stream. Broken statements are refused."""

    def read(self, coast, reason="r"):
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, fc.FILE), "w", encoding="utf-8") as handle:
                json.dump({"spaces": {"f": {"reason": reason, "coast": coast}}}, handle)
            return fc.read(folder)

    def test_a_cells_number_is_its_middle(self):
        out = self.read({"gulf": [[0, 0, 1], [1, 0, 1]], "streams": [{"line": [[0, 2, 1], [1, 2, 1]], "level": 0, "under": [[3, 4]], "reason": "r"}]})["f"]
        self.assertEqual(out["gulf"], [[0.5, 0.5, 1], [1.5, 0.5, 1]])
        self.assertEqual(out["streams"][0]["under"], [[3.5, 4.5]])

    def test_an_inland_stream_crosses_the_deck_between_dry_approaches(self):
        stream = {"line": [[-2, 0.6, 0.18], [-0.5, 0.36, 0.16], [0, 0, 0.21], [2, -0.3, 0.18]],
                  "level": -0.75, "current": "east", "under": [[0, 0]], "reason": "A river under the wooden bridge."}
        rows = {"path": row(-5, 0.3125, 0, w=5, h=0.375), "bridge": row(0, 0, 0), "gate": row(0, 1, 0)}
        table = {"frames": {"f": {"rooms": rows}}}
        coasts = self.read({"streams": [stream]})
        lands = fl.make_all(table, coasts=coasts)
        land = fl.decode(fl.encode(lands))[1]["f"]
        self.assertEqual([body["kind"] for body in land.bodies], ["river"])
        x, y = np.meshgrid(*game_axes(land))
        wet = land.water == land.bodies[0]["id"]
        centre = (x > 0) & (x < 1 / fl.PER) & (y < 0) & (y > -1 / fl.PER)
        self.assertTrue((wet & centre).any())
        np.testing.assert_array_equal(fc.flood(centre, wet), wet)
        for beyond in (x < -0.5, x > 0.5):
            self.assertTrue((wet & beyond & (land.kind == fl.WATER)).any())
        self.assertTrue((land.height[wet] < stream["level"]).all())
        bridge = mask(land, rows["bridge"])
        self.assertTrue((land.kind[bridge] == fl.ROOM).all())
        self.assertFalse(wet[bridge & (x < -0.5 + 1 / fl.PER) & (abs(y) < 1 / fl.PER)].any())
        self.assertFalse(wet[bridge & (y > 0.5 - 1 / fl.PER) & (abs(x) < 1 / fl.PER)].any())
        for name in ("path", "gate"):
            approach = mask(land, rows[name])
            self.assertFalse(wet[approach].any())
            self.assertTrue((land.height[approach] == top(rows[name])).all())

    def test_broken_statements_are_refused(self):
        gulf = [[0, 0, 1], [1, 0, 1]]
        streams = [{"line": gulf, "reason": "r"}]
        for coast in ({"gulf": gulf[:1]}, {"keeps": []}, {"streams": []}, {"streams": streams, "gulf": []},
                      {"streams": streams, "cliffs": [{"line": gulf, "reason": "r"}]}, {"streams": [{"line": gulf[:1], "reason": "r"}]},
                      {"gulf": gulf, "keeps": [{"line": gulf}]}, {"gulf": gulf, "rocks": [{"line": gulf[:1], "top": 0, "reason": "r"}]}):
            with self.subTest(coast=coast), self.assertRaises(ValueError):
                self.read(coast)
        with self.assertRaises(ValueError):
            self.read({"gulf": gulf}, reason="")

    def test_a_beach_under_no_room_or_without_its_reason_is_refused(self):
        with self.assertRaises(ValueError):
            fc.beach_rooms({"beaches": [{"at": [5.5, 0.5]}]}, {"1": (0.0, 0.0, 1.0, 1.0)})
        with self.assertRaises(ValueError):
            self.read({"gulf": [[0, 0, 1], [1, 0, 1]], "beaches": [{"at": [0, 0]}]})

    def test_a_stream_under_no_room_is_refused(self):
        with self.assertRaises(ValueError):
            fc.rooms_over({"under": [[5.5, 0.5]]}, {"1": (0.0, 0.0, 1.0, 1.0)})

    def test_a_coast_has_the_fronts_of_the_edge_table_alone(self):
        found = {"sides": {"1": ["south"]}, "by": "words", "sea_at": "a mask"}
        self.assertEqual(fc.with_fronts({"gulf": []}, found)["sides"], found["sides"])
        self.assertEqual(fc.with_fronts({"gulf": []}, None)["sides"], {})

    def test_the_file_reads_and_no_file_is_no_coast(self):
        self.assertTrue(fc.read())
        with tempfile.TemporaryDirectory() as folder:
            self.assertEqual(fc.read(folder), {})


class SideGround(unittest.TestCase):
    def test_flat_ground_past_the_rooms_is_the_frames_land(self):
        rows = {"30": row(0, 0, 0), "31": row(6, 0, 2)}
        land = fl.make(rows)
        here = {"30": {"rect": shell_rock.lattice_rect(rows["30"]), "floor": 0.0}}
        ground = sf.flat_ground(here, 0, land, 0)
        far = ground.fine[0, -1]
        self.assertAlmostEqual(float(far), float(land.at_points(ground.west, ground.north, ground.fine.shape)[0, -1]), places=3)

    def test_the_sides_of_a_stream_stand_on_its_drawn_bank(self):
        rows = {"30": row(0, 0, 0, terrain="WATER", water="river"), "31": row(0, 1, 0, terrain="WATER", water="river"), "32": row(1, 0, 0), "33": row(6, 0, 2)}
        land = fl.make(rows, {rid: {"name": "A Small Stream", "text": ""} for rid in ("30", "31")})
        here = {rid: {"rect": shell_rock.lattice_rect(rows[rid]), "floor": 0.0} for rid in ("30", "31", "32")}
        ground = sf.flat_ground(here, 0, land, 0)
        at, _ = ground.per_room["30"]
        lies, wet = land.at_points(ground.west, ground.north, ground.fine.shape), land.water_points(ground.west, ground.north, ground.fine.shape)
        self.assertTrue(np.allclose(ground.fine[at], lies[at], atol=1e-3))
        self.assertTrue(wet[at].any() and np.array_equal(ground.closed[at] > 0, wet[at]))
        dry, _ = ground.per_room["32"]
        self.assertTrue(np.allclose(ground.fine[dry], 0.0, atol=0.05))


if __name__ == "__main__":
    unittest.main()


class DecksOverWater(unittest.TestCase):
    """lay_decks(): a deck over a river or a lake has its water under it (Tharbad's On the Docks 119659 beside the Greyflood)."""

    def lay(self, deck_top):
        rows = {"d": [0, 0, 0, 0, 0, deck_top], "w": [0, 0, 0, 0, -1, 0.0]}
        rects = {"d": (0.0, 0.0, 1.0, 1.0), "w": (0.0, -1.0, 1.0, 0.0)}
        described = [{"id": 1, "level": -fl.LEVEL_HEIGHT, "kind": "river", "rooms": ["w"]}]
        owner = np.zeros((4, 4), np.int32)            # every point the deck's (order index 0)
        water = np.zeros((4, 4), np.uint8)
        height = np.full((4, 4), deck_top)
        fl.lay_decks(described, ["d", "w"], {"w": 1}, rows, rects, {"d": {"name": "On the Docks", "deck_front": "dock"}}, owner, ["d", "w"], water, height)
        return water, height

    def test_a_deck_a_storey_over_the_river_has_it_under(self):
        water, height = self.lay(0.0)
        self.assertTrue((water == 1).all())
        self.assertTrue(np.allclose(height, -fl.LEVEL_HEIGHT - fl.BED))

    def test_a_quay_at_the_waterline_stays_dry(self):
        water, _ = self.lay(-fl.LEVEL_HEIGHT + 0.1)
        self.assertFalse(water.any())


class DecksOverDikes(unittest.TestCase):
    """lay_bridge_dikes(): a bridge's deck spans the room below it, the dry land under the deck sunk to that room's floor."""

    def lay(self, deck_name, under_name, under_storey=-1):
        rows = {"d": [0, 0, 0, 0, 0, 0.0], "u": [0, 0, 0, 0, under_storey, 0.0]}
        rects = {"d": (0.0, 0.0, 1.0, 1.0), "u": (0.0, -1.0, 1.0, 0.0)}
        tops = {"d": 0.0, "u": under_storey * fl.LEVEL_HEIGHT}
        owner, water, height = np.zeros((4, 4), np.int32), np.zeros((4, 4), np.uint8), np.zeros((4, 4))
        done = fl.lay_bridge_dikes(["d", "u"], {}, rows, rects, {"d": {"name": deck_name}, "u": {"name": under_name}}, owner, ["d", "u"], water, height, tops)
        return done, height

    def test_the_land_under_the_deck_sinks_to_the_room_below(self):
        done, height = self.lay("On the Castle's Drawbridge", "Below the Drawbridge")
        self.assertEqual(done, ["d"])
        self.assertTrue((height < -fl.LEVEL_HEIGHT + 0.01).all())

    def test_a_room_right_under_the_deck_owns_its_points_and_the_rest_sinks_to_its_floor(self):
        rows = {"d": [0, 0, 0, 0, 0, 0.0], "u": [0, 0, 0, 0, -1, 0.0]}
        rects = {"d": (0.0, 0.0, 2.0, 1.0), "u": (0.0, 0.0, 1.0, 1.0)}   # the under-room in the deck's west cell
        tops = {"d": 0.0, "u": -fl.LEVEL_HEIGHT}
        owner, water, height = np.full((4, 4), 1, np.int32), np.zeros((4, 4), np.uint8), np.zeros((4, 4))
        owner[:, 2:] = 0                                                  # the lowest room wins where both lie: the deck keeps the east half
        done = fl.lay_bridge_dikes(["d", "u"], {}, rows, rects, {"d": {"name": "On the Castle's Drawbridge"}, "u": {"name": "Below the Drawbridge"}},
                                   owner, ["d", "u"], water, height, tops)
        self.assertEqual(done, ["d"])
        self.assertTrue((height[:, 2:] < -fl.LEVEL_HEIGHT + 0.01).all())
        self.assertTrue((height[:, :2] == 0.0).all())                     # the under-room's own points are its floor's business

    def test_the_land_past_a_deck_over_a_room_right_under_it_stands_at_the_deck(self):
        # a deck with the room below it in its own cell, one storey down, and a road room off its east end: the land the deck's west end
        # lands on (open, past the rooms) spreads the deck's floor and stands for its storey, not the dike floor of the room under it
        rows = {"d": row(0, 0, 0, terrain="ROAD"), "u": row(0, 0, -1), "e": row(1, 0, 0, terrain="ROAD")}
        facts = {"d": {"name": "On the Castle's Drawbridge"}, "u": {"name": "Below the Drawbridge"}, "e": {"name": "A Road"}}
        land = fl.make(rows, facts)
        px, py = game_axes(land)
        west = np.zeros(land.height.shape, bool)
        west[np.ix_(np.abs(py) < 0.3, (px > -1.3) & (px < -0.7))] = True          # the cell west of the deck
        self.assertTrue(west.any() and np.all(land.kind[west] == fl.OPEN))
        self.assertTrue(np.all(np.abs(land.height[west] - (0.0 - UNDER_ROOM)) < 1e-3), "the land past the deck sank into the dike")
        self.assertTrue(np.all(land.storey[west] == 0))
        under = mask(land, rows["u"]) & ~mask(land, rows["e"])
        self.assertTrue(np.all(land.height[under] < -LH + 0.01), "the room under the deck lost its floor")
        self.assertTrue(np.all(land.storey[under] == -1))

    def test_a_room_not_below_it_leaves_the_deck_on_its_land(self):
        done, height = self.lay("On the Castle's Drawbridge", "Beside the Drawbridge")
        self.assertEqual(done, [])
        self.assertTrue((height == 0.0).all())

    def test_a_room_on_the_same_level_is_no_dike(self):
        done, _ = self.lay("On the Bridge", "Under the Bridge", 0)
        self.assertEqual(done, [])


class CourseGround(unittest.TestCase):
    COURSE = {"parts": [{"kind": "stone", "points": [[-0.5, -0.5], [-0.5, 0.5], [0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]],  # noqa: RUF012
                         "reason": "quoted from the rooms"}]}

    def test_the_course_interior_is_level_open_grass_and_rubble_not_the_low_base(self):
        from bake.shared import cover_codecs as cc
        rows = {"a": row(0, 0, 0, sky="open", terrain="CITY", w=0.5, h=0.5),
                "b": row(5, 0, -2, sky="roofed", terrain="CITY")}
        land = fl.make(rows, town_courses=[self.COURSE])
        self.assertLess(land.base, -5.0)
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
        ix, iy = int(np.argmin(abs(px - 0.8))), int(np.argmin(abs(py - 0.8)))
        self.assertEqual(int(land.kind[iy, ix]), fl.OPEN)
        self.assertEqual(int(land.water[iy, ix]), 0)
        self.assertEqual(float(land.height[iy, ix]), float(np.float32(surface_rank.offset("frame_land"))))
        allowed = {cc.LAYERS.index(name) for name in ("grass_short", "stony", "scree")}
        self.assertIn(int(land.cover[iy, ix]), allowed)
        inside = np.ix_((py >= 0.0) & (py <= 1.0), (px >= 0.5) & (px <= 1.0))
        seen = set(np.unique(land.cover[inside]))
        self.assertTrue(seen.issubset(allowed))
        self.assertIn(cc.LAYERS.index("grass_short"), seen)
        self.assertTrue(seen & {cc.LAYERS.index("stony"), cc.LAYERS.index("scree")})
        ox, oy = int(np.argmin(abs(px - 4.0))), int(np.argmin(abs(py - 0.5)))
        self.assertLess(float(land.height[oy, ox]), -5.0)

    def test_the_wall_band_is_level_and_a_short_bank_falls_to_the_land_outside(self):
        course = {"parts": [{"kind": "stone", "points": [[-2.5, -2.5], [-2.5, 2.5], [2.5, 2.5], [2.5, -2.5], [-2.5, -2.5]],
                             "reason": "quoted"}]}
        rows = {"a": row(0, 0, 0, sky="open", terrain="CITY"), "low": row(-5, 0, -2, sky="roofed", terrain="CITY")}
        land = fl.make(rows, town_courses=[course])
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)

        def at(x, y):
            return float(land.height[int(np.argmin(abs(py - y))), int(np.argmin(abs(px - x)))])

        level = float(np.float32(surface_rank.offset("frame_land")))
        self.assertEqual(at(-2.25, 0.0), level)
        self.assertEqual(at(3.25, 0.0), level)
        bank, far = at(-2.75, 0.0), at(-3.5, 0.0)
        self.assertLess(bank, -0.05)
        self.assertGreater(bank, far + 0.05)
        self.assertLess(far, -1.0)

    def test_the_ground_under_a_palisade_is_level_on_both_its_sides_in_the_space_beyond(self):
        logs = {"kind": "palisade", "points": [[-2.5, -2.5], [-2.5, 2.5]], "assembly": "log-gate", "beyond": "space:ruins", "reason": "quoted"}
        course = {"parts": [{"kind": "stone", "points": [[-2.5, 2.5], [2.5, 2.5], [2.5, -2.5], [-2.5, -2.5]], "reason": "quoted"}, logs]}
        rows = {"road": row(-3, 0, 0, sky="open", terrain="ROAD"), "low": row(-2, -4, -2, sky="roofed", terrain="CITY")}
        rows["road"][:2] = [-3.5, -0.5]
        table = {"frames": {"space:ruins": {"rooms": rows}, "space:third": {"rooms": dict(rows)}}, "edges": []}
        laid = fl.make_all(table, {}, courses={"space:town": [course]}, ways={})
        level = float(np.float32(surface_rank.offset("frame_land")))

        def at(land, x, y):
            px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
            return float(land.height[int(np.argmin(abs(py - y))), int(np.argmin(abs(px - x)))])
        for y in (-1.9, -1.2, 0.0, 1.2, 2.9):
            for x in (-2.3, -1.7):
                self.assertAlmostEqual(at(laid["space:ruins"], x, y), level, delta=0.03, msg="the palisade's ground falls away at %s,%s" % (x, y))
        self.assertLess(at(laid["space:ruins"], -0.6, -1.9), -1.0)
        self.assertLess(at(laid["space:third"], -1.7, -1.9), -1.0, "a space the course does not name keeps its land")

    def test_an_open_course_levels_the_strip_under_its_wall_and_no_ground_of_the_town(self):
        rows = {"a": row(0, 0, 0, sky="open", terrain="CITY"), "low": row(3, -4, -2, sky="roofed", terrain="CITY")}
        shut = {"parts": [{"kind": "stone", "points": [[-0.5, -4.5], [-0.5, 0.5], [5.5, 0.5], [5.5, -4.5], [-0.5, -4.5]], "reason": "quoted"}]}
        open_ = {"open": True, "parts": [{"kind": "stone", "points": shut["parts"][0]["points"][:3], "reason": "quoted"}]}
        bare, closed, opened = (fl.make(rows, town_courses=courses) for courses in ((), [shut], [open_]))
        level = float(np.float32(surface_rank.offset("frame_land")))

        def at(land, x, y):
            px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
            return float(land.height[int(np.argmin(abs(py - y))), int(np.argmin(abs(px - x)))])
        for x, y in ((-0.05, -2.0), (3.0, 1.05), (3.0, 0.7)):
            self.assertEqual((at(closed, x, y), at(opened, x, y)), (level, level), "the ground under the wall falls away at %s,%s" % (x, y))
        self.assertEqual(at(closed, 3.0, -2.0), level)
        self.assertLess(at(opened, 3.0, -2.0), -1.0, "an open course flattens the ground it does not enclose")
        self.assertAlmostEqual(at(opened, 3.0, -2.0), at(bare, 3.0, -2.0), delta=0.5)

    def test_a_way_through_a_ring_gate_wears_the_rooms_ground_under_the_arch(self):
        from bake.inputs import gate_assembly
        from bake.shared import cover_codecs as cc
        corners = [[-0.5, -0.5], [-0.5, 0.5], [0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]]
        course = {"parts": [{"kind": "stone", "points": corners[:3], "reason": "quoted"},
                            {"kind": "palisade", "points": corners[2:4], "assembly": "log-gate", "reason": "quoted"},
                            {"kind": "stone", "points": corners[3:], "reason": "quoted"}]}
        rows = {"a": row(0, 0, 0, sky="open", terrain="CITY"), "b": row(5, 5, -2, sky="roofed", terrain="CITY")}
        with mock.patch.object(gate_assembly, "read", return_value={"log-gate": SimpleNamespace(width=8.0)}):
            barred, through = (fl.make(rows, ways=ways, town_courses=[course]) for ways in ((), [("a", "east")]))
        px, py = fl.point_axes(through.west, through.north, through.wide, through.deep)
        street = through.cover[int(np.argmin(abs(py - 0.5))), int(np.argmin(abs(px - 0.5)))]
        arch = (int(np.argmin(abs(py - 0.5))), int(np.argmin(abs(px - (1.0 + 0.5 / fl.PER)))))
        self.assertEqual(int(through.cover[arch]), int(street))
        self.assertNotEqual(int(barred.cover[arch]), int(street))
        changed = np.argwhere(through.cover != barred.cover)
        self.assertTrue(all(1.0 < px[i] < 1.0 + 1.0 / fl.PER and abs(py[j] - 0.5) <= 0.25 for j, i in changed))
        self.assertEqual(int(street), cc.LAYERS.index("gravel"))

    RISE = 40.0

    def cliffed(self, shelled=None, more=None, rise=RISE):
        course = {"parts": [
            {"kind": "stone", "points": [[-2.5, 2.5], [2.5, 2.5], [2.5, -2.5], [-2.5, -2.5]], "reason": "quoted"},
            {"kind": "open", "points": [[-2.5, -2.5], [-2.5, 2.5]], "reason": "quoted", "rise": rise}]}
        rows = {"a": row(-1, 0, 0, sky="open", terrain="CITY"), "b": row(1, 1, 0, sky="open", terrain="CITY"),
                "u": row(-2, 1, 1, floor=0.0, sky="underground", terrain="INDOORS"), "low": row(6, 6, -2, sky="roofed", terrain="CITY")}
        rows.update(more or {})
        land = fl.make(rows, town_courses=[course], shelled=shelled)
        return rows, land, *fl.point_axes(land.west, land.north, land.wide, land.deep)

    def test_a_cliff_stands_along_the_whole_open_side_and_over_a_cave_the_shell_draws(self):
        rows, land, px, py = self.cliffed({"u"})
        level = float(np.float32(surface_rank.offset("frame_land")))
        x0, y0, _x1, y1 = fl.lattice_rect(rows["a"])
        wander = 3.5 / 16.0
        stretch = (py > -2.0) & (py < 3.0)
        cliff = np.ix_(stretch, (px >= -2.0 + wander) & (px < x0 - wander))
        self.assertTrue(np.all(land.kind[cliff] == fl.OPEN), "the ground storey's cliff has a hole over the cave")
        self.assertGreater(float(land.height[cliff].min()), level + self.RISE - 1.0)
        feet = np.ix_(stretch, (px > x0) & (px < x0 + 1.0))
        self.assertLessEqual(float(land.height[feet].max()), 0.0)
        strip = land.face[np.ix_(stretch, (px >= x0 - wander - 0.2) & (px <= x0 + 0.2))]
        self.assertTrue(np.all((strip == 1 + fk.ROCK).any(axis=1)), "a face of rock in every row of the stretch")
        self.assertTrue(np.all(land.cover[land.hill] == cover_codecs.LAYERS.index("rock")), "the rock is covered as a street")
        room = np.ix_((py > y0) & (py < y1), (px > x0) & (px < x0 + 1.0))
        self.assertTrue(np.all(land.kind[room] == fl.ROOM))
        self.assertEqual(float(np.abs(land.height[room]).max()), 0.0)

    def test_a_cave_that_no_shell_draws_keeps_its_rock_under_the_cliff(self):
        rows, land, _px, _py = self.cliffed()
        self.assertTrue(np.all(land.kind[mask(land, rows["u"])] == fl.ROCK))

    def test_the_whole_hill_over_a_cave_is_the_shells_rock_on_the_caves_storey_and_the_lands_on_no_other(self):
        for more in ({}, {"tower": row(-1, -2, 1, sky="roofed", terrain="CITY")}):
            rows, land, _px, _py = self.cliffed({"u"}, more)
            plane = fl.shell_plane(rows, {"u"}, (), land)
            for storey, rock in plane.planes.items():
                over = fl.on_lattice(rock, plane, land.west, land.north, land.height.shape)
                hill = land.hill & (land.height > storey * fl.LEVEL_HEIGHT)
                self.assertTrue(hill.any())
                if storey == 1:
                    self.assertTrue(np.all(over[hill]), "hill stands round the cave while its own storey is shown")
                else:
                    self.assertFalse(np.any(over[hill]), "storey %d lost the hill" % storey)

    def test_the_cliffs_ends_run_on_as_falling_rock_and_leave_the_rooms_beyond_free(self):
        beyond = {"n": row(-3, 6, 0, sky="open", terrain="CITY")}
        _rows, land, px, py = self.cliffed({"u"}, beyond)
        level = float(np.float32(surface_rank.offset("frame_land")))
        for x in (-3.0, -2.5):
            line = land.height[:, int(np.argmin(abs(px - x)))]
            for end, sign in ((3.0, 1), (-2.0, -1)):
                near = line[(sign * (py - end) > 0.0) & (sign * (py - end) < 1.0)]
                self.assertGreater(float(near.max()), level + self.RISE / 2.0, "a bare cut at the end of the cliff")
            north = line[(py > 3.0) & (py < 6.0)]
            self.assertLess(float(np.abs(np.diff(north)).max()), self.RISE / 4.0, "a sheer step in the falling rock")
        free = np.ix_((py > 6.0) & (py < 7.0), (px > -3.0) & (px < -2.0))
        self.assertLessEqual(float(land.height[free].max()), 0.0, "the rock lies over the room beyond")
        town = np.ix_((py > -2.0) & (py < 6.0), (px > 0.0) & (px < 3.0))
        self.assertLessEqual(float(land.height[town].max()), 0.0, "the rock lies in the town")

    def test_a_high_cliffs_end_falls_as_a_slope_and_at_most_one_face_never_a_flight_of_steps(self):
        beyond = {"n": row(-3, 6, 0, sky="open", terrain="CITY")}
        _rows, land, px, py = self.cliffed({"u"}, beyond, rise=91.0)
        for x in (-3.0, -2.5):
            line = land.height[:, int(np.argmin(abs(px - x)))]
            for flank in (line[(py > 3.0) & (py < 6.0)], line[py < -2.0]):
                steps = int(np.count_nonzero(np.abs(np.diff(flank)) > fl.grid.UNIT))
                self.assertLessEqual(steps, 1, "a flight of %d steps at the cliff's end" % steps)

    def test_rock_and_shell_cells_inside_the_course_stay_and_an_open_side_keeps_its_cliff(self):
        stone = {"parts": [
            {"kind": "stone", "points": [[-2.5, 2.5], [2.5, 2.5], [2.5, -2.5], [-2.5, -2.5]], "reason": "quoted"},
            {"kind": "open", "points": [[-2.5, -2.5], [-2.5, 2.5]], "reason": "quoted"}]}
        rows = {"a": row(2, 0, 0, sky="open", terrain="CITY"), "u": row(0, 0, 0, sky="underground", terrain="INDOORS"),
                "low": row(-4, 0, -2, sky="roofed", terrain="CITY")}
        for shelled, kind in ((None, fl.ROCK), ({"u"}, fl.SHELL)):
            plain, land = fl.make(rows, shelled=shelled), fl.make(rows, town_courses=[stone], shelled=shelled)
            px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
            ix, iy = int(np.argmin(abs(px - 0.44))), int(np.argmin(abs(py - 0.44)))
            pxs, pys = fl.point_axes(plain.west, plain.north, plain.wide, plain.deep)
            jx, jy = int(np.argmin(abs(pxs - 0.44))), int(np.argmin(abs(pys - 0.44)))
            self.assertEqual(int(land.kind[iy, ix]), kind)
            self.assertEqual(int(plain.kind[jy, jx]), kind)
            self.assertAlmostEqual(float(land.height[iy, ix]), float(plain.height[jy, jx]), delta=0.02)
        land = fl.make(rows, town_courses=[stone])
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
        ix_in, ix_out, iy = int(np.argmin(abs(px + 1.8))), int(np.argmin(abs(px + 2.3))), int(np.argmin(abs(py - 0.0)))
        self.assertGreaterEqual(float(land.height[iy, ix_in] - land.height[iy, ix_out]), fl.FACE_DROP)
        line = (px[None, :] >= -2.4) & (px[None, :] <= -1.6) & (py[:, None] >= -2.3) & (py[:, None] <= 2.3)
        self.assertTrue(np.any(fl.drop_points(land.height)[line]), "no cliff drop along the open side")
