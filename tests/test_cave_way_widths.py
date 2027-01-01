import os
import sys
import unittest
from itertools import pairwise

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import field as fields  # noqa: E402
from bake.cave_shell import mesh, secrets, step, tight_ways, ways  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared.cave_way_size import WAY_NARROW, WAY_TIGHT  # noqa: E402
from bake.ways import way_records  # noqa: E402
from tests.test_cave_shell import place  # noqa: E402
from tests.test_cave_shell_ways import record  # noqa: E402

CAMERA = 4.0
WANDER = 1.6
SIZES = (0.5, 0.75, 1.0, 1.5, 2.0)


def sized(k, west, size, owner="natural", chamber=False, south=None, **more):
    return R.Room(str(k), "Tunnel", "CAVERN" if chamber else "TUNNEL", west, 10.0 - size / 2 if south is None else south, size, size, 0, 0.0,
                  "", owner, chamber, **more)


def width(f, x, y, along_x=True):
    off = np.arange(0.0, 14.0, 0.05)
    total = 0.0
    for sign in (1, -1):
        px, py = (np.full(off.shape, x), y + sign * off) if along_x else (x + sign * off, np.full(off.shape, y))
        solid = np.nonzero(f(px, py) >= 0)[0]
        total += off[solid[0]] if len(solid) else off[-1]
    return total


def reading(field, value, basis="stated"):
    return {"features": [["place", field, value, basis, "a quote"]]}


class Words(unittest.TestCase):
    def test_a_reading_a_name_or_the_first_sentence_calls_the_way_itself_narrow(self):
        for name, desc, said in (("Cave", "", reading("width", "narrow")), ("Cave", "", reading("scale", "cramped")),
                                 ("A Narrow Tunnel", "", None), ("Cramped Lair", "", None),
                                 ("Lit Passageway", "The narrow stone passageway bends between the east and north.", None),
                                 ("Crossing", "Here the narrow, stone tunnel splits in two directions.", None),
                                 ("Accessway", "Mushrooms cover the walls of this narrow, steep tunnel.", None)):
            self.assertTrue(tight_ways.is_tight(name, desc, said), (name, desc))

    def test_a_neighbour_a_thing_or_a_ledge_calls_no_way_narrow(self):
        for name, desc, said in (("Damp Cave", "A narrow passage leads west and the cave goes on.", None),
                                 ("Kitchen", "The narrow table fills this room.", None), ("Store", "This narrow table stands in the room.", None),
                                 ("Hollow", "You see no exit but the cramped tunnel through which you came.", None),
                                 ("Den", "This cave is wide. The narrow tunnel is behind you.", None), ("Cave", "", reading("width", "wide")),
                                 ("Cave", "", reading("width", "narrow", "guess")),
                                 ("Narrow Ledge", "", reading("kind", "ledge")), ("Bridge", "", {"features": reading("width", "narrow")["features"]
                                                                                              + reading("kind", "bridge")["features"]})):
            self.assertFalse(tight_ways.is_tight(name, desc, said), (name, desc))

    def test_words_that_call_the_tight_room_a_chamber_make_it_a_small_room_and_no_tunnel(self):
        quoted = {"features": [["place", "scale", "cramped", "stated", "a cramped hall"]]}
        beside = {"features": [["place", "width", "narrow", "stated", "a narrow tunnel beside a hall"]]}
        for name, desc, said, small in (("Resting Place", "This cramped hall is full of beds.", None, True), ("Resting Place", "", quoted, True),
                                        ("Resting Place", "", beside, False), ("Rising Ground", "This narrow tunnel climbs.", None, False),
                                        ("Narrow Shaft", "This cramped chamber goes down.", None, False),
                                        ("Resting Place", "This narrow tunnel ends in a hall.", None, False)):
            self.assertEqual(tight_ways.is_small_chamber(name, desc, said), small, (name, desc, said))


    def test_a_rooms_own_words_call_it_small_or_wide(self):
        row = lambda field, value, quote: ["place", field, value, "stated", quote]
        for name, rows, size in (("Round Chamber", [row("scale", "small", "a small, spherical chamber")], "small"),
                                 ("Small Cave", [], "small"), ("Wide Tunnel", [], "broad"),
                                 ("Sloping Passage", [row("width", "wide", "the tunnel is very wide")], "broad"),
                                 ("Sloping Passage", [row("width", "wide", "a wide view over a tunnel mouth far below")], ""),
                                 ("Small Cave", [row("scale", "medium", "The cave is quite big")], ""),
                                 ("Small Cave", [row("scale", "large", "a huge hollow")], ""),
                                 ("Store", [row("scale", "small", "a small table")], ""),
                                 ("Top of Stone Stairs", [row("scale", "large", "A very large set of stairs")], ""),
                                 ("Wide Basalt Stairs", [row("width", "wide", "Wide, flat steps make")], "broad"),
                                 ("Wide Ledge", [row("kind", "ledge", "a ledge"), row("width", "wide", "a wide passage")], ""),
                                 ("Cave", [row("scale", "small", "a small cave"), row("scale", "large", "a large cave")], ""),
                                 ("Tunnel", [], "")):
            self.assertEqual(tight_ways.span(name, "", {"features": rows}), size, (name, rows))
        self.assertEqual(tight_ways.span("Tunnel", "", {"features": [["place", "width", "wide", "implied", "a wide tunnel"]]}), "")
        cut = {"features": [row("shape", "spherical", "small, spherical")]}
        self.assertEqual(tight_ways.span("Lair", "Something hollowed out a small, spherical chamber.", cut), "small")
        self.assertEqual(tight_ways.span("Lair", "It is small, spherical. A chamber lies east.", cut), "")
        self.assertEqual(tight_ways.span("A Small Water Cave", "This cave may not be all that small.", None), "")
        self.assertEqual(tight_ways.span("Small Cave", "This cave is not very big.", None), "small")


class Widths(unittest.TestCase):
    def test_a_small_chamber_stands_between_a_passage_and_a_hall_and_a_wide_tunnel_between_too(self):
        for owner in ("natural", "rough", "finished"):
            across = {}
            for what, more in (("passage", {}), ("wide", {"broad": True}), ("small", {"chamber": True, "small": True}), ("hall", {"chamber": True})):
                a = sized(1, 10.0, 1.0, owner, **more)
                across[what] = width(StoreyField(place([a]), 0), a.centre[0], a.centre[1])
            self.assertLess(across["passage"], across["wide"], owner)
            self.assertLess(across["small"], across["hall"], owner)
            self.assertAlmostEqual(across["wide"], across["small"], delta=0.3, msg=owner)

    def test_a_chamber_whose_plan_is_cut_small_already_is_not_cut_again(self):
        for size in SIZES:
            hall, small = (sized(1, 10.0, size, chamber=True, small=small) for small in (False, True))
            whole, cut = (StoreyField(place([r]), 0).shape(r) for r in (hall, small))
            (self.assertEqual if size < 1.0 else self.assertNotEqual)(whole, cut, size)
            self.assertEqual(fields.holds_its_ways(small), size < 1.0, size)

    def test_only_rooms_that_open_wide_share_a_wide_way(self):
        hall, small, wide, plain = (sized(1, 10.0, 1.0, **more) for more in ({"chamber": True}, {"chamber": True, "small": True}, {"broad": True}, {}))
        self.assertEqual(fields.link_radius(hall, wide)[0], fields.link_radius(hall, hall)[0])
        for other in (small, plain):
            self.assertLess(fields.link_radius(hall, other)[0], fields.link_radius(hall, hall)[0])

    def test_a_small_chambers_own_hollow_is_a_rooms_and_its_ways_are_narrow(self):
        for owner in ("natural", "rough", "finished"):
            wide = {}
            for small in (False, True):
                a, b = sized(1, 10.0, 1.0, owner, tight=True, small=small), sized(2, 11.0, 1.0, owner, tight=True)
                f = StoreyField(place([a, b], [("1", "2")]), 0)
                wide[small] = width(f, a.centre[0], a.centre[1])
                self.assertLessEqual(width(f, b.centre[0], b.centre[1]), 5.2 + (WANDER if owner == "natural" else 0.0), (owner, small))
            self.assertGreater(wide[True], wide[False] + 1.5, owner)

    def test_a_narrow_passage_is_a_tube_of_its_width_whatever_its_box_and_finish(self):
        for owner in ("natural", "rough", "finished"):
            for size in SIZES:
                a, b = sized(1, 10.0, size, owner, tight=True), sized(2, 10.0 + size, size, owner, tight=True)
                f = StoreyField(place([a, b], [("1", "2")]), 0)
                for x in np.linspace(a.centre[0], b.centre[0], 9):
                    self.assertGreaterEqual(width(f, x, a.centre[1]), CAMERA, (owner, size, x))
                    self.assertLessEqual(width(f, x, a.centre[1]), 5.2 + (WANDER if owner == "natural" else 0.0), (owner, size, x))

    def test_a_narrow_passage_no_level_way_meets_still_holds_the_camera(self):
        for owner in ("natural", "rough", "finished"):
            for size in SIZES:
                r = sized(1, 10.0, size, owner, tight=True)
                self.assertGreaterEqual(width(StoreyField(place([r]), 0), *r.centre), CAMERA, (owner, size))

    def test_between_a_narrow_and_a_wide_room_the_way_is_narrow_at_both_ends_whichever_comes_first(self):
        for chamber in (False, True):
            for size in SIZES:
                for first in (True, False):
                    a = sized(1, 10.0, size, chamber=chamber, tight=first)
                    b = sized(2, 10.0 + size, size, chamber=chamber, tight=not first)
                    self.assertEqual(fields.link_radius(a, b)[0], WAY_TIGHT, (chamber, size, first))
                    planned = fields.level_ways(place([a, b], [("1", "2")]), 0)
                    self.assertEqual([row[3] for row in planned], [WAY_TIGHT, WAY_TIGHT])
        plain = [sized(k, 9.0 + k, 1.0, chamber=True) for k in (1, 2)]
        self.assertEqual(fields.link_radius(*plain)[0], fields.WAY_CHAMBERS)

    def test_a_way_out_and_a_troll_holds_way_take_the_rooms_own_width(self):
        room = sized(1, 10.0, 1.0, tight=True)
        self.assertEqual(fields.stub(room, (1, 0))[1], WAY_TIGHT)
        self.assertEqual(room.way, WAY_TIGHT)
        self.assertEqual(sized(1, 10.0, 1.0).way, WAY_NARROW)
        self.assertGreater(sized(1, 10.0, 1.0, tight=True, folk="troll").way, WAY_TIGHT)

    def test_a_narrow_way_is_closed_rock_all_round(self):
        for size in (0.5, 1.0, 1.5):
            rooms = [sized(1, 10.0 - 1.0, 1.0, chamber=True), sized(2, 10.0, size, tight=True), sized(3, 10.0 + size, 1.0, chamber=True)]
            p = place(rooms, [("1", "2"), ("2", "3")])
            f = StoreyField(p, 0)
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.storey_parts(f, p, 0))], [0, 0], size)


class WideHalls(unittest.TestCase):
    def test_a_wide_room_fills_its_cell_and_keeps_rock_at_its_sides(self):
        for owner in ("natural", "rough", "finished"):
            wide, plain = (sized(1, 10.0, 1.0, owner, chamber=True, wide=wide) for wide in ("h", ""))
            _round, _x, _y, across, along, _corner = StoreyField(place([wide]), 0).shape(wide)
            self.assertEqual((across, along), (wide.half[0] - fields.HALL_IN, wide.half[1] - fields.HALL_IN), owner)
            self.assertLess(min(StoreyField(place([plain]), 0).shape(plain)[3:5]), across, owner)

    def test_a_wide_room_leaves_thicker_rock_toward_a_room_of_another_hall_only(self):
        r = sized(1, 10.0, 1.0, chamber=True, wide="h")
        beside = [sized(2, 11.0, 1.0, chamber=True, wide="h"), sized(3, 9.0, 1.0)]
        x0, y0, x1, y1 = fields.hall_box(r, [r, *beside])
        self.assertEqual((x0 - 160.0, 176.0 - x1), (fields.HALL_ROCK, fields.HALL_IN))
        self.assertEqual((y0 - 152.0, 168.0 - y1), (fields.HALL_IN, fields.HALL_IN))

    def test_every_room_of_a_roofed_hall_stands_as_high_as_its_roof(self):
        roof = 12.0
        for more in ({}, {"chamber": True}, {"folk": "troll"}, {"folk": "troll", "chamber": True}, {"tight": True}):
            r = sized(1, 10.0, 1.0, **more)
            r.ceiling, r.roofed = -(roof - mesh.HEIGHT["chamber"]), True
            self.assertAlmostEqual(mesh.room_height(place([r]), r), roof, msg=more)

    def test_only_two_rooms_of_one_hall_share_a_halls_way(self):
        plain = [sized(k, 9.0 + k, 1.0, chamber=True) for k in (1, 2)]
        before = fields.link_radius(*plain)[0]
        for names, more in ((("h", "h"), True), (("h", "g"), False), (("h", ""), False)):
            rooms = [sized(k, 9.0 + k, 1.0, chamber=True, wide=name) for k, name in zip((1, 2), names, strict=True)]
            (self.assertGreater if more else self.assertEqual)(fields.link_radius(*rooms)[0], before, names)

    def test_a_halls_way_stays_inside_the_side_the_rooms_share(self):
        for size in SIZES:
            a, b = sized(1, 10.0, size, chamber=True, wide="h"), sized(2, 10.0 + size, 1.0, chamber=True, wide="h")
            side = R.shared_side(a, b)
            along = side[3] - side[1]
            self.assertLessEqual(fields.hall_way(a, b), max(along / 2.0 - fields.HALL_POST, 0.0), size)
            self.assertLessEqual(fields.hall_way(a, b), fields.HALL_WAY, size)

    def test_a_tunnel_beside_a_wide_hall_is_as_wide_as_beside_any_chamber(self):
        for more in ({}, {"tight": True}):
            wide = []
            for name in ("h", ""):
                hall, tunnel = sized(1, 10.0, 1.0, chamber=True, wide=name), sized(2, 11.0, 1.0, **more)
                f = StoreyField(place([hall, tunnel], [("1", "2")]), 0)
                wide.append(width(f, *tunnel.centre))
            self.assertAlmostEqual(*wide, delta=0.1, msg=more)

    def test_no_gap_shows_over_a_way_from_a_high_hall_into_a_built_room(self):
        from bake.tools import cave_shell_census as C
        for owner, roof, drop in (("natural", 12.0, 0.0), ("rough", 8.0, 2.0), ("finished", 14.0, 0.0)):
            hall = sized(1, 10.0, 1.0, owner, chamber=True, wide="h")
            hall.ceiling, hall.roofed = -(roof - mesh.HEIGHT["chamber"]), True
            built = R.Room("2", "Shattered Forge", "INDOORS", 10.0, hall.south + 1.0, 1.0, 1.0, 0, drop, "dwarven_ruined", "built", False)
            p = place([hall, built])
            p.stubs.append(("1", R.STEP["north"], "open", "2"))
            v, t = C.welded(C.from_parts(mesh.build(StoreyField(p, 0))), C.LID_SEEN)
            (cx, _cy), side = hall.centre, built.centre[1] - built.half[1]
            along, high = [c.ravel() for c in np.meshgrid(np.arange(-5.0, 5.01, 0.1), np.arange(drop + mesh.BUILT_CEILING + 0.1, roof - 0.5, 0.2))]
            for off in (2.0, 4.0, 7.0):
                eye = np.tile([cx, 1.7, off - side], (len(along), 1))
                met, _front = C.rays_first(eye, 1.1 * (np.stack([cx + along, high, np.full(len(along), -side)], axis=1) - eye), v, t)
                self.assertEqual(int((met > 1.0).sum()), 0, "%s, %.0f units off the way" % (owner, off))

    def test_a_wide_hall_is_closed_rock_all_round(self):
        for owner in ("natural", "rough", "finished"):
            rooms = [sized(1, 9.0, 1.0, owner), sized(2, 10.0, 1.0, owner, chamber=True, wide="h"), sized(3, 11.0, 1.0, owner, chamber=True, wide="h"),
                     sized(4, 12.0, 1.0, owner, chamber=True)]
            p = place(rooms, [("1", "2"), ("2", "3")])
            f = StoreyField(p, 0)
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.storey_parts(f, p, 0))], [0, 0], owner)
            self.assertGreater(float(f(np.array([12.0 * 16.0]), np.array([160.0]))[0]), 0.0, owner)


class WaysUpAndDown(unittest.TestCase):
    SPOTS = ((0.0, 6.0), (6.0, 6.0), (-6.0, -5.0), (0.0, 0.0))

    def cave(self, direction, at, dims=(1.0, 1.0), hidden=False, way=True, chamber=False, **more):
        """A passage of `dims` cells with a level way out east and west and, with `way`, one up or down at `at`."""
        r = R.Room("1", "Tunnel", "TUNNEL", 10.0 - dims[0] / 2, 10.0 - dims[1] / 2, *dims, 0, 0.0, "", "rough", chamber, **more)
        beside = [R.Room(k, "Tunnel", "TUNNEL", west, 9.5, 1.0, 1.0, 0, 0.0, "", "rough", False)
                  for k, west in (("2", 10.0 + dims[0] / 2), ("3", 9.0 - dims[0] / 2))]
        p = place([r, *beside], [("1", "2"), ("1", "3")])
        if way:
            p.vertical.append(("1", direction, "9", "hole"))
            R.spot_ways(p, {"schema": 1, "ends": {"1": {direction: record(direction, "hole", at=at)}}}, {("1", direction)} if hidden else set())
            ways.seat({0: StoreyField(p, 0)}, p)
        return p

    def test_a_passage_with_a_way_up_or_down_is_as_wide_as_one_without_away_from_the_way(self):
        for dims in ((1.0, 1.0), (2.0, 1.0), (3.0, 2.0)):
            for more in ({}, {"tight": True}, {"bore": 6.0}):
                for direction in ("up", "down"):
                    p, plain = (self.cave(direction, (6.0, 6.0), dims, way=way, **more) for way in (True, False))
                    f, bare, r = StoreyField(p, 0), StoreyField(plain, 0), p.rooms["1"]
                    self.assertEqual(f.shape(r), bare.shape(plain.rooms["1"]), (dims, more, direction))
                    x = r.centre[0] - r.half[0] + 1.0
                    self.assertAlmostEqual(width(f, x, r.centre[1]), width(bare, x, r.centre[1]), delta=0.3, msg=(dims, more, direction))

    def test_the_hollow_runs_out_to_the_way_and_holds_its_spot_its_footprint_and_its_arrow(self):
        for dims in ((0.625, 0.625), (1.0, 1.0), (2.0, 1.0), (3.0, 2.0)):
            for at in self.SPOTS:
                for direction, hidden in (("up", False), ("down", False), ("up", True), ("down", True)):
                    for tight in (False, True):
                        p = self.cave(direction, at, dims, hidden, tight=tight).found({("1", direction)})
                        f, r, anchor = StoreyField(p, 0), p.rooms["1"], p.way_spots[("1", direction)]
                        what = (dims, at, direction, hidden, tight)
                        x0, y0, x1, y1 = ways.piece_box(direction, anchor, r)
                        x, y = np.meshgrid(np.linspace(x0, x1, 5), np.linspace(y0, y1, 5))
                        self.assertLess(float(f(x.ravel(), y.ravel()).max()), 0.0, what)
                        walk = [r.centre, way_records.arrow_spot(anchor, r.way_frame), r.way_frame.in_plan(anchor["at"])]
                        for (ax, ay), (bx, by) in pairwise(walk):
                            t = np.linspace(0.0, 1.0, 30)
                            self.assertLess(float(f(ax + (bx - ax) * t, ay + (by - ay) * t).max()), -ways.SEAT_CLEAR, what)

    def test_a_hidden_way_off_a_small_chamber_opens_its_rock_only_once_found(self):
        for direction in ("up", "down"):
            p = self.cave(direction, (6.0, 6.0), hidden=True, chamber=True, small=True)
            self.assertEqual((fields.kept_seats(p, 0), fields.approaches(p, 0)), ([], []), direction)
            self.assertEqual([room.id for room, _walk in fields.approaches(p.found({("1", direction)}), 0)], ["1"], direction)
            x0, y0, x1, y1 = secrets.way_box(p, ("1", direction))
            for x, y in fields.walk_to(p.rooms["1"], p.way_spots[("1", direction)]):
                self.assertTrue(x0 < x < x1 and y0 < y < y1, (direction, x, y))

    def test_a_chamber_still_holds_its_way_in_its_whole_room(self):
        r = sized(1, 10.0, 1.0, chamber=True)
        p = place([r])
        p.vertical.append(("1", "up", "9", "hole"))
        _round, _x, _y, wide, tall, _corner = StoreyField(p, 0).shape(r)
        self.assertGreater(min(wide, tall), r.half[0] - 1.0)

    def test_a_small_chamber_is_no_wider_for_a_way(self):
        shapes = []
        for ways_up in ((), (("1", "up", "9", "hole"),)):
            r = sized(1, 10.0, 1.0, chamber=True, small=True)
            p = place([r])
            p.vertical.extend(ways_up)
            shapes.append(StoreyField(p, 0).shape(r))
        self.assertEqual(shapes[0], shapes[1])

    def test_a_loaded_room_is_small_only_as_a_chamber_and_broad_only_as_a_passage(self):
        both = lambda value: {"1": value, "2": value}
        row = lambda west: [west, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "", "", "CAVERN"]
        inputs = {"frame": "space:test", "rows": {"1": row(0.0), "2": row(1.0)}, "mine": [], "pilot": {}, "doors": {},
                  "names": both({"name": "", "desc": ""}), "art": {}, "forms": both("natural"), "chambers": {"1": True, "2": False}, "trunks": {},
                  "tight": {}, "shown": False, "ceilings": {}, "envelopes": {}, "halls": {}, "floor_rows": [], "open_land": [], "bridges": [], "records": None, "index": {}}
        for said, want in (("small", [(True, False), (False, False)]), ("broad", [(False, False), (False, True)])):
            rooms = R.load_from(dict(inputs, spans=both(said))).rooms
            self.assertEqual([(rooms[k].small, rooms[k].broad) for k in "12"], want, said)
        rooms = R.load_from(dict(inputs, spans=both("broad"), tight=both(False))).rooms
        self.assertFalse(rooms["2"].broad)

    def test_a_passage_with_a_way_down_is_closed_rock_all_round(self):
        for at in self.SPOTS:
            for direction in ("up", "down"):
                p = self.cave(direction, at)
                f = StoreyField(p, 0)
                self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.built_parts(f, p, 0))], [0, 0], (at, direction))


class TheLandGivesWayAsWideAsThePassage(unittest.TestCase):
    def test_one_width(self):
        path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src", "runtime", "rooms", "land_holes.gd")
        with open(path, encoding="utf-8") as handle:
            line = next(row for row in handle if row.startswith("const PASSAGE_HALF"))
        self.assertEqual(float(line.split("=")[1]), WAY_NARROW)


if __name__ == "__main__":
    unittest.main()
