"""FIX.793 S4a: one course a stretch. Two keys on one line (twins on one rectangle, two lone faces back to back, a room drawn inside another's
rectangle) lay ONE course there: bake/side_pieces/side_stretches.py names its one owner BEFORE laying (plan(), FIX.793 S4b), on the keys' records; the
laid pieces are only checked (owners(): T10), never taken away. Rules over synthetic rooms, records and pieces.

    python3 -m unittest tests.test_side_stretches
"""
import types
import unittest
from unittest import mock

from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import side_census
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_stretches as st


class P:
    """A piece as side_pieces.Piece: its place (world units) and role."""
    def __init__(self, t, fixed, axis="x", role="core", ar=0.125):
        w, f = t * CELL - st.SHIFT, fixed * CELL - st.SHIFT
        self.x, self.y = (w, f) if axis == "x" else (f, w)
        self.role, self.ar, self.wr, self.z, self.h = role, ar * CELL, ar * CELL, 0.0, 1.0


def row(t0, t1, fixed, axis="x", role="core", step=0.25):
    out, t = [], t0 + step / 2.0
    while t < t1:
        out.append(P(t, fixed, axis, role))
        t += step
    return out


def rooms(**rects):
    return {r: {"rect": rect} for r, rect in rects.items()}


def lone(room, side):
    return {"key": "%s:%s|" % (room, side), "a": room, "dir_a": side}


def shared(a, da, b, db):
    return {"key": "%s:%s|%s:%s" % (a, da, b, db), "a": a, "dir_a": da, "b": b, "dir_b": db}


COURSE = {"blocker": "boulder_field"}
WALL = {"blocker": "drystone_wall"}
KIT = {"blocker": "kit_wall", "family": "worked"}


def built(rec):
    return rec.get("blocker") in ("kit_wall", "drystone_wall")


def plan(rs, *es, recs=None, spared=None, together=lambda a, b: True):
    by = {e["key"]: e for e in es}
    return st.plan(rs, by, {e["key"]: (recs or {}).get(e["key"], COURSE) for e in es}, built, spared, together)


class Owners(unittest.TestCase):
    """plan(): one owner a stretch, from the records, before anything is laid."""

    def test_twins_on_one_rectangle_cede_one_whole_line(self):
        rs = rooms(**{"10": (0, 0, 2, 1), "11": (0, 0, 2, 1)})
        e1, e2 = lone("10", "north"), lone("11", "north")
        self.assertEqual(plan(rs, e1, e2), {e2["key"]: [(0.0, 2.0, e1["key"])]})      # the lower key lays it, and the plan names it

    def test_two_lone_faces_back_to_back_lay_one_course(self):
        rs = rooms(**{"20": (0, 0, 1, 1), "21": (1, 0, 2, 1)})
        self.assertEqual(len(plan(rs, lone("20", "east"), lone("21", "west"))), 1)

    def test_a_two_face_edge_owns_before_a_lone_face(self):
        rs = rooms(**{"30": (0, 0, 2, 1), "31": (0, 1, 2, 2), "32": (0, 0, 2, 1)})
        both, alone = shared("30", "north", "31", "south"), lone("32", "north")
        self.assertEqual(list(plan(rs, both, alone)), [alone["key"]])

    def test_a_kit_wall_then_a_built_line_own_before_a_heap(self):
        rs = rooms(**{"33": (0, 0, 2, 1), "34": (0, 1, 2, 2), "35": (0, 0, 2, 1)})
        both, alone = shared("33", "north", "34", "south"), lone("35", "north")
        self.assertEqual(list(plan(rs, both, alone, recs={alone["key"]: WALL})), [both["key"]])      # the wall stands before the two-face heap
        self.assertEqual(list(plan(rs, both, alone, recs={alone["key"]: KIT, both["key"]: WALL})), [both["key"]])

    def test_only_the_shared_part_is_ceded(self):
        rs = rooms(**{"40": (0, 0, 3, 1), "41": (1, 0, 2, 1)})          # 41 drawn on 40's middle cell
        e1, e2 = lone("40", "north"), lone("41", "north")
        self.assertEqual(plan(rs, e1, e2), {e2["key"]: [(1.0, 2.0, e1["key"])]})

    def test_a_key_with_no_reason_to_lay_a_span_owns_nothing_there(self):
        rs = rooms(**{"50": (0, 0, 2, 1), "51": (0, 0, 2, 1)})
        e1, e2 = lone("50", "north"), lone("51", "north")
        self.assertEqual(plan(rs, e1, e2, spared={e1["key"]: [(1.0, 2.0)]}), {e2["key"]: [(0.0, 1.0, e1["key"])]})     # a model stands on 50's second unit

    def test_other_storeys_and_lines_are_apart(self):
        rs = {"70": {"rect": (0, 0, 2, 1)}, "71": {"rect": (0, 0, 2, 1), "z": 1}, "72": {"rect": (0, 1, 2, 2)}}
        self.assertEqual(plan(rs, lone("70", "north"), lone("71", "north"), lone("72", "north")), {})

    def test_rooms_not_drawn_together_keep_their_own_courses(self):
        rs = {"92": {"rect": (0, 0, 2, 1), "floor": 0.0}, "93": {"rect": (0, 0, 2, 1), "floor": 4.0}}      # a tower's inside and its top
        self.assertEqual(plan(rs, lone("92", "north"), lone("93", "north"), together=st.drawn_together({"rooms": rs})), {})

    def test_two_storeys_on_one_rectangle_keep_their_own_walls(self):
        rs = {"96": {"rect": (0, 0, 2, 1), "floor": 0.0}, "97": {"rect": (0, 0, 2, 1), "floor": 2.3}}      # 101441 over the Dusty Hall's way
        self.assertEqual(plan(rs, lone("96", "north"), lone("97", "north"), together=st.drawn_together({"rooms": rs})), {})

    def test_neighbours_at_two_floors_lay_one_course(self):
        rs = {"94": {"rect": (0, 0, 1, 1), "floor": 0.0}, "95": {"rect": (1, 0, 2, 1), "floor": 4.0}}      # a step between two rooms side by side
        self.assertEqual(len(plan(rs, lone("94", "east"), lone("95", "west"), together=st.drawn_together({"rooms": rs}))), 1)

    def floors_apart(self, low, high, **more):
        rs = {"98": {"rect": (0, 0, 1, 1), "floor": high, "sky": "underground"}, "99": {"rect": (1, 0, 2, 1), "floor": low, "sky": "underground"}}
        by = {e["key"]: e for e in (lone("98", "east"), dict(lone("99", "west"), kind="opening", exit_a=True))}
        doorway = lambda k, a, b: k == "99:west|"
        return st.plan(rs, by, {k: KIT for k in by}, built, None, st.drawn_together({"rooms": rs}), own=doorway, **{k: f({"rooms": rs}) for k, f in more.items()})

    def test_rooms_whose_walls_never_meet_in_height_each_keep_a_wall_beside_a_doorway(self):
        self.assertEqual(self.floors_apart(-9.0, 2.5), {})

    def test_the_higher_room_owns_a_stretch_the_lower_ones_course_cannot_reach(self):
        self.assertEqual(list(self.floors_apart(-1.0, 2.5, over=st.drawn_above)), ["99:west|"])  # its doorway takes no wall from the floor above
        self.assertEqual(list(self.floors_apart(0.5, 2.5, over=st.drawn_above)), ["98:east|"])   # one stretched course reaches both: the doorway's key

    def test_the_owner_laying_nothing_on_its_span_is_found_never_mended(self):
        rs = rooms(**{"60": (0, 0, 2, 1), "61": (0, 0, 2, 1)})
        e1, e2 = lone("60", "north"), lone("61", "north")
        by = {e["key"]: e for e in (e1, e2)}
        ceded = {e2["key"]: [(0.0, 2.0)]}
        self.assertEqual(st.unclosed(rs, by, {e1["key"]: row(0, 2, 1)}, ceded), [])
        self.assertEqual(st.unclosed(rs, by, {e1["key"]: row(0, 1, 1)}, ceded), [])           # it laid on part of it: T0's gap check, not this
        self.assertEqual(st.unclosed(rs, by, {e1["key"]: []}, ceded), [(e2["key"], (0.0, 2.0))])

    def test_a_ceded_span_the_land_itself_closes_needs_no_stone_of_its_owner(self):
        world = {"rooms": {"60": {"rect": (0, 0, 1, 1), "x": 0, "y": 0}}}
        edge = lone("60", "north")
        side = sp.Geo(edge["key"], (-CELL / 2.0, CELL / 2.0), (CELL / 2.0, CELL / 2.0), (0, 1), -3.0, 3.0, True)
        for rise, left in ((2.5, 0), (0.2, 1)):
            ground = mock.Mock(spec=["at"], at=lambda x, y, rise=rise: y * rise)
            with self.subTest(rise=rise):
                self.assertEqual(len(side_census.left_open(sp, world, {edge["key"]: edge}, {edge["key"]: side}, ground, [(edge["key"], (0.25, 0.5))])), left)


    def test_a_key_owns_nothing_where_its_candidates_stand_nothing(self):
        rs = rooms(**{"62": (0, 0, 2, 1), "63": (0, 0, 2, 1)})
        e1, e2 = lone("62", "north"), lone("63", "north")      # 62 ranks first; its candidate stones stop half way (they fell past 1.0)
        spared = {e1["key"]: st.bare(rs, e1, row(0, 1, 1)), e2["key"]: st.bare(rs, e2, row(0, 2, 1))}
        self.assertEqual(spared[e1["key"]], [(1.0, 2.0)])
        self.assertEqual(spared[e2["key"]], [])
        self.assertEqual(plan(rs, e1, e2, spared=spared), {e2["key"]: [(0.0, 1.0, e1["key"])]})      # the rest is 63's: no owner's stretch stays empty
        self.assertEqual(st.bare(rs, e1, row(0, 0.97, 1) + row(1.03, 2, 1)), [])           # a gap no longer than LEAST is its course's own

    def test_a_miniature_or_instance_behind_owns_its_stretch_first(self):
        rs = rooms(**{"64": (0, 0, 2, 1), "65": (0, 0, 2, 1)})
        e1, e2 = lone("64", "north"), lone("65", "north")
        recs = {e1["key"]: KIT, e2["key"]: COURSE}
        self.assertEqual(list(plan(rs, e1, e2, recs=recs)), [e2["key"]])       # the kit wall owns it ...
        by = {e["key"]: e for e in (e1, e2)}
        mine = st.plan(rs, by, {e["key"]: recs[e["key"]] for e in (e1, e2)}, built, None, lambda a, b: True, lambda k, a, b: (k == e2["key"],))
        self.assertEqual(list(mine), [e1["key"]])       # ... but a miniature or instance behind the other side owns it before any kit (ADR 0234)

    def test_a_door_owns_the_stretch_it_hangs_in_and_no_other(self):
        rs = rooms(**{"80": (0, 0, 6, 1), "10": (0, 1, 1, 2), "11": (2, 1, 4, 2)})
        long, far, near = lone("80", "north"), lone("10", "south"), lone("11", "south")
        by = {e["key"]: e for e in (long, far, near)}
        way = {"cx": 3.0 * CELL - st.SHIFT, "cy": 1.0 * CELL - st.SHIFT, "w": 4.0}
        place = st.way_place(rs, long, way, 3.0)
        self.assertAlmostEqual(place[0], 3.0 - 5.0 / CELL)
        self.assertAlmostEqual(place[1], 3.0 + 5.0 / CELL)
        got = st.plan(rs, by, {k: KIT for k in by}, built, first=lambda k, a, b: (k == long["key"] and st.holds_way(place, a, b),))
        self.assertEqual(got, {long["key"]: [(0.0, 1.0, far["key"])], near["key"]: [(2.0, 4.0, long["key"])]})

    def test_equals_are_told_apart_by_whose_wall_it_is_and_only_then_by_key(self):
        rs = rooms(**{"80": (0, 0, 6, 1), "99": (5, 1, 6, 2)})
        path, hall = lone("80", "north"), lone("99", "south")
        by, recs = {e["key"]: e for e in (path, hall)}, {path["key"]: KIT, hall["key"]: KIT}
        self.assertEqual(st.plan(rs, by, recs, built), {hall["key"]: [(5.0, 6.0, path["key"])]})
        mine = lambda k, a, b: k == hall["key"]
        self.assertEqual(st.plan(rs, by, recs, built, own=mine), {path["key"]: [(5.0, 6.0, hall["key"])]})
        self.assertEqual(st.plan(rs, by, dict(recs, **{hall["key"]: WALL}), built, own=mine), {hall["key"]: [(5.0, 6.0, path["key"])]})

    def test_the_bakes_one_rule_says_who_owns_a_whole_line(self):
        portal = lambda look, **more: {"portal": dict({"space": "space:x", "look": look, "icon": "legend_home"}, **more), "door": {"leaf": "stone"}}
        edges = {"door": portal("door"), "window": portal("window"), "model": portal("model"), "front": {"portal": {"look": "window"}}, "plain": {},
                 "plot": {}, "gem": {}, "seated": {}, "ring": {}, "rim": {}}
        c = types.SimpleNamespace(by_key=edges, seated={"seated": "space:y"}, plots={"plot": "icon"}, gems={"gem"}, rims={"rim": 1}, world={"models": frozenset()})
        owns = {key for key in edges if any(sp.line_claims(c, key, frozenset({"ring"})))}
        self.assertEqual(owns, {"model", "front", "plot", "gem", "seated", "ring", "rim"})

    def test_a_kit_wall_is_its_own_under_a_roof_or_where_its_way_stands(self):
        roofed, open_ = {"kit_a": {"roofed": True}}, {"kit_a": {"roofed": False}}
        self.assertTrue(sp.own_wall(roofed, KIT, None, 5.0, 6.0))
        self.assertFalse(sp.own_wall(roofed, COURSE, None, 5.0, 6.0))
        self.assertFalse(sp.own_wall(open_, KIT, (2.7, 3.3), 5.0, 6.0))
        self.assertTrue(sp.own_wall(open_, KIT, (2.7, 3.3), 3.0, 4.0))

    def test_equal_walls_on_one_stretch_leave_it_to_the_one_whose_doorway_stands_there(self):
        rs = rooms(**{"80": (0, 0, 6, 1), "99": (5, 1, 6, 2)})
        path, hall = lone("80", "north"), lone("99", "south")
        by, recs = {e["key"]: e for e in (path, hall)}, {path["key"]: KIT, hall["key"]: KIT}
        line = st.line_of(rs, hall)[0]
        stones = {path["key"]: row(0.0, 6.0, 1.0, role="kit_wall"), hall["key"]: [P(4.95, 1.0, role="kit_door")]}
        own = lambda k, a, b: sp.own_rank(by[k], recs[k], None, line, stones[k], a, b)
        self.assertEqual(st.plan(rs, by, recs, built, own=own), {path["key"]: [(5.0, 6.0, hall["key"])]})
        roofed = dict(path, kit_a={"roofed": True})
        by[path["key"]] = roofed
        self.assertEqual(st.plan(rs, by, recs, built, own=own), {hall["key"]: [(5.0, 6.0, path["key"])]})

    def test_a_door_keeps_the_wall_its_frame_stands_between(self):
        rs = rooms(**{"81": (0, 0, 1, 1), "12": (0.66, 1, 1, 2)})
        door, house = lone("81", "north"), lone("12", "south")
        way = {"cx": 0.5 * CELL - st.SHIFT, "cy": 1.0 * CELL - st.SHIFT, "w": 4.0}
        self.assertFalse(st.holds_way(st.way_place(rs, door, way, 0.0), 0.66, 1.0))
        self.assertTrue(st.holds_way(st.way_place(rs, door, way, 3.0), 0.66, 1.0))
        self.assertFalse(st.holds_way(st.way_place(rs, house, None, 3.0), 0.66, 1.0))

    def test_each_ceded_stretch_names_its_owner(self):
        rs = rooms(**{"66": (0, 0, 3, 1), "67": (0, 0, 1, 1), "68": (2, 0, 3, 1)})       # 66's line shared with two keys, one at each end
        e0, e1, e2 = lone("66", "north"), lone("67", "north"), lone("68", "north")
        recs = {e0["key"]: COURSE, e1["key"]: KIT, e2["key"]: WALL}
        got = plan(rs, e0, e1, e2, recs=recs)
        self.assertEqual(got[e0["key"]], [(0.0, 1.0, e1["key"]), (2.0, 3.0, e2["key"])])
        self.assertEqual(st.spans_of(got[e0["key"]]), [(0.0, 1.0), (2.0, 3.0)])
        self.assertEqual(st.owner_of([(0.0, 1.0, "a"), (1.0, 3.0, "b")]), "b")       # the owner of most of its line: the wall its face stands in
        self.assertIsNone(st.owner_of([]))

    def test_others_names_who_lays_each_island(self):
        rs = rooms(**{"69": (0, 0, 2, 1), "6a": (0, 0, 1, 1), "6b": (1, 0, 2, 1)})
        e0, e1, e2 = lone("69", "north"), lone("6a", "north"), lone("6b", "north")
        by = {e["key"]: e for e in (e0, e1, e2)}
        got = st.others(rs, by, {e1["key"]: row(0, 1, 1), e2["key"]: row(1, 2, 1)}, e0["key"])
        self.assertEqual([r[2] for r in got], [e1["key"], e2["key"]])


class Outside(unittest.TestCase):
    """plan()'s `outside`: a drawer that lays no stone in the pass (a way-in model, an instance's icon, a gem) owns its held key's stretch
    before any key of the pass (the user's owner rule, ADR 0234): the key across or beside it on one line never lays a second course there."""

    def test_an_outside_drawer_owns_its_stretch_before_a_kit_wall(self):
        rs = rooms(**{"80": (0, 0, 2, 1), "81": (0, 1, 2, 2)})
        held, laid = lone("80", "north"), lone("81", "south")       # back to back: the model's side and a room's own kit wall
        by = {e["key"]: e for e in (held, laid)}
        got = st.plan(rs, by, {held["key"]: COURSE, laid["key"]: KIT}, built, None, lambda a, b: True, lambda k, a, b: (), {held["key"]})
        self.assertEqual(got, {laid["key"]: [(0.0, 2.0, held["key"])]})          # the kit wall cedes the line; the drawer's own key never appears
        self.assertEqual(st.outside_of(got[laid["key"]], {held["key"]}), (held["key"], [(0.0, 2.0)]))

    def test_an_outside_drawer_owns_only_its_own_stretch(self):
        rs = rooms(**{"82": (0, 0, 1, 1), "83": (0, 1, 3, 2)})
        held, laid = lone("82", "north"), lone("83", "south")
        by = {e["key"]: e for e in (held, laid)}
        got = st.plan(rs, by, {held["key"]: COURSE, laid["key"]: KIT}, built, None, lambda a, b: True, lambda k, a, b: (), {held["key"]})
        self.assertEqual(got, {laid["key"]: [(0.0, 1.0, held["key"])]})          # the rest of 83's side is its own course
        self.assertEqual(st.outside_of(got[laid["key"]] + [(1.0, 3.0, "other")], {held["key"]}), (held["key"], [(0.0, 1.0)]))

    def test_two_outside_drawers_and_rooms_apart_keep_their_own(self):
        rs = {"84": {"rect": (0, 0, 2, 1), "floor": 0.0}, "85": {"rect": (0, 0, 2, 1), "floor": 6.0}}       # one over the other, a storey apart
        held, laid = lone("85", "north"), lone("84", "north")
        by = {e["key"]: e for e in (held, laid)}
        together = st.drawn_together({"rooms": rs})
        self.assertEqual(st.plan(rs, by, {held["key"]: COURSE, laid["key"]: KIT}, built, None, together, lambda k, a, b: (), {held["key"]}), {})
        self.assertEqual(st.outside_of([], {held["key"]}), (None, []))

    def test_the_census_finds_a_course_on_an_outside_drawers_stretch(self):
        from bake.tools import place_walls_census as pw
        rs = rooms(**{"86": (0, 0, 2, 1), "87": (0, 1, 2, 2), "88": (5, 0, 6, 1)})
        edges = {e["key"]: e for e in (lone("86", "north"), lone("87", "south"), lone("88", "north"))}
        held = {"86:north|": "model", "88:north|": "miniature"}
        stones = {"87:south|": row(0, 2, 1)}
        got = pw.shared_holds(rs, edges, held, stones, lambda a, b: True)
        self.assertEqual(got["counts"], {"model": 1})               # a miniature's land side is handed to the miniature's own sides in the pass
        self.assertEqual(pw.shared_holds(rs, edges, held, {}, lambda a, b: True)["counts"], {})


class Assert(unittest.TestCase):
    """owners() on the laid pieces: T10, the assert that one stretch carries one course."""

    def test_a_course_with_gaps_between_its_stones_is_one_course(self):
        rs = rooms(**{"90": (0, 0, 2, 1)})
        e1 = lone("90", "north")
        sparse = [P(t, 1, ar=0.05) for t in (0.1, 0.5, 0.9, 1.3, 1.7)]
        self.assertEqual(st.owners(rs, {e1["key"]: e1}, {e1["key"]: sparse}), {})

    def test_two_courses_on_one_stretch_are_found(self):
        rs = rooms(**{"10": (0, 0, 2, 1), "11": (0, 0, 2, 1)})
        e1, e2 = lone("10", "north"), lone("11", "north")
        by = {e["key"]: e for e in (e1, e2)}
        self.assertEqual(len(st.owners(rs, by, {e1["key"]: row(0, 2, 1), e2["key"]: row(0, 2, 1)})), 1)
        self.assertEqual(st.owners(rs, by, {e1["key"]: row(0, 2, 1), e2["key"]: []}), {})

    def test_a_course_laid_round_another_keys_islands_is_no_double(self):
        rs = rooms(**{"66": (0, 0, 2, 1), "67": (0, 0, 2, 1)})
        e1, e2 = lone("66", "north"), lone("67", "north")
        by = {e["key"]: e for e in (e1, e2)}
        islands = row(0.4, 0.6, 1) + row(1.4, 1.6, 1)       # 66's two stretches, a hole of HOLE or more between them
        round_them = row(0, 0.35, 1) + row(0.65, 1.35, 1) + row(1.65, 2, 1)
        self.assertEqual(st.owners(rs, by, {e1["key"]: islands, e2["key"]: round_them}), {})
        self.assertTrue(st.owners(rs, by, {e1["key"]: islands, e2["key"]: row(0, 2, 1)}))      # over them: a double

    def test_a_real_double_still_fails_t10(self):
        """islands() is T10's reading (the coordinator, 2026-12-03): two courses on one stretch, and a course laid across another key's
        island, are still doubles."""
        rs = rooms(**{"68": (0, 0, 2, 1), "69": (0, 0, 2, 1)})
        e1, e2 = lone("68", "north"), lone("69", "north")
        by = {e["key"]: e for e in (e1, e2)}
        self.assertTrue(st.owners(rs, by, {e1["key"]: row(0.5, 1.5, 1), e2["key"]: row(0.5, 1.5, 1)}))      # two keys' stones on one stretch
        self.assertTrue(st.owners(rs, by, {e1["key"]: row(0.9, 1.1, 1), e2["key"]: row(0, 2, 1)}))          # one key across another's island

    def test_a_ways_furniture_is_never_a_second_course(self):
        rs = rooms(**{"60": (0, 0, 2, 1), "61": (0, 0, 2, 1)})
        e1, e2 = lone("60", "north"), lone("61", "north")
        by = {e["key"]: e for e in (e1, e2)}
        self.assertEqual(st.owners(rs, by, {e1["key"]: row(0, 2, 1), e2["key"]: [P(1.0, 1, role="kit_door")]}), {})

    def test_a_held_line_is_proven_by_the_other_keys_pieces(self):
        rs = rooms(**{"80": (0, 0, 2, 1), "81": (0, 0, 2, 1)})
        e1, e2 = lone("80", "north"), lone("81", "north")
        by = {e["key"]: e for e in (e1, e2)}
        self.assertTrue(st.covered(rs, by, {e1["key"]: row(0, 2, 1), e2["key"]: []}, e2["key"], 0.6))
        self.assertFalse(st.covered(rs, by, {e1["key"]: row(0, 1, 1), e2["key"]: []}, e2["key"], 0.6))     # half its line open

    def test_a_real_exits_corridor_on_the_line_is_open_floor_never_a_gap(self):
        rs = rooms(**{"80": (0, 0, 2, 1), "81": (0, 0, 2, 1), "82": (0, 0, 2, 1)})
        e1, e2, way = lone("80", "north"), lone("81", "north"), lone("82", "north")
        by = {e["key"]: e for e in (e1, e2, way)}
        ways = {way["key"]: {"cx": 1.5 * CELL - st.SHIFT, "cy": 0.0, "hw": 0.5 * CELL}}       # its corridor over the second unit
        ps = {e1["key"]: row(0, 1, 1), e2["key"]: []}
        self.assertFalse(st.covered(rs, by, ps, e2["key"], 0.8))
        self.assertTrue(st.covered(rs, by, ps, e2["key"], 0.8, ways))
        self.assertEqual(st.unclosed(rs, by, ps, {e2["key"]: [(0.0, 2.0)]}, ways), [])
        self.assertEqual(st.unclosed(rs, by, {e1["key"]: []}, {e2["key"]: [(0.0, 2.0)]}, ways), [(e2["key"], (0.0, 1.0))])     # any other gap stays T0

    def test_a_twin_of_a_ceded_line_shows_the_owner(self):
        sides = {"t:north|": {"same_as": "s:north|"}, "u:north|": {"same_as": "v:north|"}}
        self.assertEqual(st.twin_holds(None, sides, {}, (), {}, held={"s:north|": st.HELD}), {"t:north|": st.HELD})
        self.assertEqual(st.twin_holds(None, sides, {}, (), {"v:north|": [1]}, ceded={"v:north|": [(0.0, 1.0)]}), {"u:north|": st.HELD})
        self.assertEqual(st.twin_holds(None, sides, {}, (), {"v:north|": [1]}, ceded={"u:north|": [(0.0, 1.0)]}), {"u:north|": st.HELD})     # it ceded its own

    def test_a_bent_way_over_another_rooms_wall_is_its_marker(self):
        rs = {"1": {"rect": (0, 0, 1, 1), "floor": 0.0}, "2": {"rect": (1, 0, 2, 1), "floor": 0.0}, "3": {"rect": (1, 0, 2, 1), "floor": 4.0}}
        wall = lone("2", "west")
        bent = dict(lone("1", "east"), bent=True, far="9", exit_a=True)
        world = {"rooms": rs}
        lines = st.closed_lines(rs, [wall])
        self.assertEqual(st.wall_over(world, lines, bent), "2:west|")                                  # the wall wins (Fable's call A)
        self.assertEqual(st.wall_over(world, st.closed_lines(rs, [lone("3", "west")]), bent), "")      # a storey apart crosses nothing
        self.assertEqual(st.wall_over(world, st.closed_lines(rs, []), bent), "")

    def test_a_key_the_run_made_names_its_faces(self):
        self.assertEqual(st.edges_of({}, {"5:north|": []})["5:north|"], {"key": "5:north|", "a": "5", "dir_a": "north"})
        self.assertEqual(st.edges_of({}, {"ring:town/1#0": []}), {})

    def test_a_pseudo_side_is_no_second_key_on_its_sides_line(self):
        # exits3's release bake (2026-12-03): a side's canyon dress and bank steps were read as second keys on its line (90 T10)
        for key in ("dress:1:north|2:south:top", "dress:1:north|2:south:foot", "steps:1:north|2:south", "lip:1:north", "rest:north/1#0", "ring:town/1#0"):
            self.assertEqual(st.edges_of({}, {key: []}), {}, key)
        self.assertEqual(st.edges_of({}, {"1:north|2:south": []})["1:north|2:south"], {"key": "1:north|2:south", "a": "1", "dir_a": "north", "b": "2", "dir_b": "south"})
        rs = rooms(**{"10": (0, 0, 2, 1), "11": (0, 1, 2, 2)})
        e1 = shared("10", "north", "11", "south")
        pieces = {e1["key"]: row(0, 2, 1), "dress:%s:top" % e1["key"]: row(0, 2, 1), "steps:" + e1["key"]: row(0, 2, 1)}
        self.assertEqual(st.owners(rs, st.edges_of({e1["key"]: e1}, pieces), pieces), {})


def heap(t0, t1, fixed, spread, axis="x", step=0.1):
    """A heap course along a line: stones every `step`, each `spread` (lattice units) off the line, alternately on either side of it."""
    out, t, side = [], t0 + step / 2.0, 1
    while t < t1:
        p = P(t, fixed + side * spread, axis)
        p.wr = 0.05 * CELL
        out.append(p)
        t, side = t + step, -side
    return out


class ThinRooms(unittest.TestCase):
    """FIX.934 slice 1d: a room drawn thinner than its course (18762 Under the Barn, 0.096 cell; 105510/105511, 0.073 cell wide) laid a
    course on both sides, one footprint apart: two lines that stand closer than a course's own depth are one line with one owner."""

    def setUp(self):
        self.rs = rooms(**{"18": (0.2, 0.3, 0.8, 0.4), "19": (0.0, 0.0, 1.0, 1.0), "20": (1.2, 0.3, 1.8, 0.4)})
        self.n, self.s = lone("18", "north"), lone("18", "south")
        self.by = {e["key"]: e for e in (self.n, self.s)}
        self.ps = {self.n["key"]: heap(0.2, 0.8, 0.4, 0.08), self.s["key"]: heap(0.2, 0.8, 0.3, 0.08)}

    def test_opposite_sides_of_a_thin_room_are_one_line(self):
        joined = st.one_lines(self.rs, self.by, self.ps)
        self.assertEqual(joined, {self.n["key"]: ("x", 0.3, 0), self.s["key"]: ("x", 0.3, 0)})
        got = st.plan(self.rs, self.by, {k: COURSE for k in self.by}, built, None, lambda a, b: True, lambda k, a, b: (), frozenset(), joined)
        self.assertEqual(got, {self.s["key"]: [(0.2, 0.8, self.n["key"])]})       # one owner, one course
        self.assertEqual(st.plan(self.rs, self.by, {k: COURSE for k in self.by}, built), {})       # read as two lines: two courses

    def test_the_ceded_side_is_proven_by_its_owners_course_and_a_second_course_is_a_double(self):
        joined = st.one_lines(self.rs, self.by, self.ps)
        laid = {self.n["key"]: self.ps[self.n["key"]], self.s["key"]: []}
        self.assertTrue(st.covered(self.rs, self.by, laid, self.s["key"], 0.8, joined=joined))
        self.assertEqual(st.unclosed(self.rs, self.by, laid, {self.s["key"]: [(0.2, 0.8)]}, joined=joined), [])
        self.assertTrue(st.owners(self.rs, self.by, self.ps, joined=joined))       # both laid: T10 finds the double

    def test_sides_a_course_apart_or_off_the_footprint_keep_their_own_lines(self):
        far = {self.n["key"]: heap(0.2, 0.8, 0.4, 0.02), self.s["key"]: heap(0.2, 0.8, 0.3, 0.02)}       # courses thinner than the room
        self.assertEqual(st.one_lines(self.rs, self.by, far), {})
        whole = {e["key"]: e for e in (lone("19", "north"), lone("19", "south"))}       # a room a cell deep: its sides a cell apart
        self.assertEqual(st.one_lines(self.rs, whole, {k: heap(0, 1, 1.0 if "north" in k else 0.0, 0.08) for k in whole}), {})
        other = {e["key"]: e for e in (self.n, lone("20", "south"))}       # a thin room in the next cell: another footprint
        self.assertEqual(st.one_lines(self.rs, other, {self.n["key"]: heap(0.2, 0.8, 0.4, 0.08), "20:south|": heap(1.2, 1.8, 0.3, 0.08)}), {})

    def test_a_course_standing_outward_of_its_side_joins_nothing(self):
        rs = rooms(**{"30": (0.0, 0.0, 1.0, 1.0)})
        e, w = lone("30", "east"), lone("30", "west")
        by = {x["key"]: x for x in (e, w)}
        out = {e["key"]: heap(0.0, 1.0, 2.1, 0.12, axis="y"), w["key"]: heap(0.0, 1.0, 0.0, 0.12, axis="y")}
        self.assertEqual(st.one_lines(rs, by, out), {})
        inward = dict(out, **{e["key"]: heap(0.0, 1.0, -0.1, 0.12, axis="y")})
        self.assertEqual(sorted(st.one_lines(rs, by, inward)), sorted(by))

    def test_one_stone_standing_over_the_other_line_joins_nothing_a_course_does(self):
        boulder = P(0.3, 0.4, ar=0.05)
        boulder.wr = 0.15 * CELL
        ps = {self.n["key"]: heap(0.2, 0.8, 0.4, 0.02) + [boulder], self.s["key"]: heap(0.2, 0.8, 0.3, 0.02)}
        self.assertEqual(st.one_lines(self.rs, self.by, ps), {})
        for p in ps[self.n["key"]]:
            p.wr = 0.15 * CELL
        self.assertEqual(sorted(st.one_lines(self.rs, self.by, ps)), sorted(self.by))

    def test_the_join_is_the_keys_never_their_whole_lines(self):
        """A key elsewhere on a joined line keeps its own: the sides of a room a cell deep further along stay two lines (the first trial
        joined whole lines, and a room's north and south a cell apart ceded one to the other)."""
        rs = dict(self.rs, **rooms(**{"21": (3.0, 0.0, 4.0, 1.0), "22": (3.0, 0.4, 4.0, 1.4)}))
        far_n, far_s, twin = lone("21", "north"), lone("21", "south"), lone("22", "south")      # 22's south on 18's north line, past 21
        by = dict(self.by, **{e["key"]: e for e in (far_n, far_s, twin)})
        ps = dict(self.ps, **{far_n["key"]: heap(3, 4, 1.0, 0.08), far_s["key"]: heap(3, 4, 0.0, 0.08), twin["key"]: heap(3, 4, 0.4, 0.08)})
        joined = st.one_lines(rs, by, ps)
        self.assertEqual(sorted(joined), sorted([self.n["key"], self.s["key"]]))
        got = st.plan(rs, by, {k: COURSE for k in by}, built, None, lambda a, b: True, lambda k, a, b: (), frozenset(), joined)
        self.assertEqual(sorted(got), [self.s["key"]])

    def test_a_twin_on_a_joined_keys_line_goes_with_it(self):
        rs = dict(self.rs, **rooms(**{"23": (0.2, 0.3, 0.8, 0.4)}))      # 23 drawn on 18's rectangle
        twin = lone("23", "north")
        by = dict(self.by, **{twin["key"]: twin})
        joined = st.one_lines(rs, by, dict(self.ps, **{twin["key"]: heap(0.2, 0.8, 0.4, 0.08)}))
        self.assertEqual(joined.get(twin["key"]), ("x", 0.3, 0))

    def test_two_rooms_parallel_sides_in_one_cell_are_one_line(self):
        rs = rooms(**{"10": (0.5, 0.0, 0.57, 0.3), "11": (0.0, 0.0, 1.0, 1.0)})      # 105510 drawn 0.07 wide in 105511's cell
        e1, e2 = lone("10", "east"), lone("11", "west")
        by = {e["key"]: e for e in (e1, e2)}
        thicket = heap(0.0, 1.0, 0.45, 0.12, axis="y")       # 105511's west course stands in its cell's band, over 105510's east side
        joined = st.one_lines(rs, by, {e1["key"]: row(0.0, 0.3, 0.57, axis="y"), e2["key"]: thicket})
        self.assertEqual(joined, {e1["key"]: ("y", 0.0, 0), e2["key"]: ("y", 0.0, 0)})
        got = st.plan(rs, by, {e1["key"]: WALL, e2["key"]: COURSE}, built, None, lambda a, b: True, lambda k, a, b: (), frozenset(), joined)
        self.assertEqual(got, {e2["key"]: [(0.0, 0.3, e1["key"])]})       # the built side owns the stretch they share, the course the rest


class Module:
    """A structural module (role kit_wall) as side_kits lays it: place, yaw, half length along, foot and height."""
    def __init__(self, x, y, yaw=0.0, ar=2.0, z=0.0, h=4.15, role="kit_wall", mesh=""):
        self.x, self.y, self.yaw, self.ar, self.z, self.h, self.role, self.mesh = x, y, yaw, ar, z, h, role, mesh


class OneModuleASlot(unittest.TestCase):
    """T10's slot rule (FIX.793 C2): one structural module a slot of a line, of any key or face; the other face is a lining, never a module."""
    E = {"key": "1:east|2:west", "a": "1", "dir_a": "east", "b": "2", "dir_b": "west"}
    F = {"key": "3:east|", "a": "3", "dir_a": "east"}

    def doubles(self, pieces, together=lambda a, b: True):
        return st.slot_doubles({e["key"]: e for e in (self.E, self.F)}, pieces, together)

    def test_two_faces_back_to_back_in_one_slot_fail(self):
        import math
        pieces = {self.E["key"]: [Module(0.0, 0.0, 0.0), Module(0.0, 0.0, math.pi)]}
        self.assertIn(self.E["key"], self.doubles(pieces))

    def test_one_module_and_its_lining_pass(self):
        import math
        pieces = {self.E["key"]: [Module(0.0, 0.0, 0.0), Module(0.0, 0.0, math.pi, role="kit_lining")]}
        self.assertEqual(self.doubles(pieces), {})

    def test_modules_end_to_end_along_a_line_pass(self):
        pieces = {self.E["key"]: [Module(x, 0.0, ar=2.04) for x in (2.0, 6.0, 10.0, 14.0)]}
        self.assertEqual(self.doubles(pieces), {})

    def test_a_lifted_tier_over_the_lower_course_passes(self):
        pieces = {self.E["key"]: [Module(0.0, 0.0, h=4.0), Module(0.0, 1.0, z=3.65, h=4.5)]}
        self.assertEqual(self.doubles(pieces), {})

    def test_perpendicular_modules_at_a_corner_pass(self):
        import math
        pieces = {self.E["key"]: [Module(0.0, 0.0, 0.0)], self.F["key"]: [Module(0.0, 0.0, math.pi / 2.0)]}
        self.assertEqual(self.doubles(pieces), {})

    def test_two_keys_drawn_together_in_one_slot_fail_and_keys_drawn_apart_pass(self):
        pieces = {self.E["key"]: [Module(0.0, 0.0)], self.F["key"]: [Module(0.2, 0.1)]}
        self.assertEqual(set(self.doubles(pieces)), {self.E["key"], self.F["key"]})
        self.assertEqual(self.doubles(pieces, together=lambda a, b: False), {})

    def test_the_slot_is_the_stone_and_not_the_models_box(self):
        import math
        def laid(u, stone, yaw=0.0, mirror=False):
            ar, shift = stone / 1.2, stone / (-6.0 if mirror else 6.0)
            return Module(u + shift * math.cos(yaw), shift * math.sin(yaw), yaw, ar=ar, mesh="kit:kit/wall" + (":m" if mirror else ""))
        with mock.patch.object(sk, "stone_short", return_value=(0.5, 1.5)), mock.patch.object(sk, "bounds", return_value=(5.0, 4.15, 0.0, 0.0)):
            for yaw, mirror in ((0.0, False), (math.pi, False), (0.0, True), (math.pi, True)):
                beside = [laid(0.0, 4.0, yaw, mirror), laid(3.0, 2.0, yaw, mirror)]
                self.assertEqual(self.doubles({self.E["key"]: beside}), {}, (yaw, mirror))
                within = [laid(0.0, 4.0, yaw, mirror), laid(1.0, 2.0, yaw, mirror)]
                self.assertIn(self.E["key"], self.doubles({self.E["key"]: within}), (yaw, mirror))


if __name__ == "__main__":
    unittest.main()
