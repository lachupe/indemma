# reads: world
import json
import os
import unittest
from types import SimpleNamespace
from unittest import mock

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.edges import kit_face
from bake.room_rules.room_facts import presentation
from bake.side_pieces import side_compose, side_frames, side_kits, side_pieces_file, side_portals, wall_owners
from bake.side_pieces.wall_owners import BUILT_OPEN, HOUSE, LOT, NO_OWNER, OWNED, PLANNED, RING, TOO_LONG, TOWN_GROUND, TWO_OWNERS, WORDS
from bake.tools import house_walls_census

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "data", "world")
RECORD = os.path.join(ROOT, "tests", "house_walls_ratchet.json")
LANE, HOME = "space:lane", "space:home"


def row(x, y, w, h, sky="open", storey=0):
    return [x, y, w, h, storey, 0.0, 1.0, "kkkk", sky]


def door(portal=None, **more):
    return dict({"key": "1:west|2:east", "a": "1", "dir_a": "west", "b": "2", "dir_b": "east", "kit_a": {"roofed": False}, "portal": portal or {"face": "a"}}, **more)


def table(home=(1.0, 1.0), edges=None, more=None, **parts):
    lane = {"1": row(10.0, 10.0, 0.5, 5.0), **(more or {})}
    return dict({"frames": {LANE: {"rooms": lane}, HOME: {"rooms": {"2": row(0.0, 0.0, *home, sky="roofed")}}}, "edges": [door()] if edges is None else edges}, **parts)


class Fronts(unittest.TestCase):
    def width(self, made, at=(0.0, 0.0)):
        e = made["edges"][0]
        rows = {rid: r for f in made["frames"].values() for rid, r in f["rooms"].items()}
        p, q = wall_owners.front_stretch(e, "a", rows, {e["key"]: {"faces": {"a": {"window": {"at": at}}}}})
        return (p[1], q[1])

    def test_a_front_on_a_long_lane_is_as_long_as_its_house(self):
        low, high = self.width(table())
        self.assertAlmostEqual(high - low, 1.0)
        low, high = self.width(table(home=(1.0, 0.5)))
        self.assertAlmostEqual(high - low, 0.5)

    def test_a_larger_inside_never_grows_the_wall_on_the_street(self):
        low, high = self.width(table(home=(3.0, 4.0)))
        self.assertAlmostEqual(high - low, 1.0)

    def test_a_stated_outer_width_wins_over_the_inside(self):
        low, high = self.width(table(home=(3.0, 4.0), edges=[door({"face": "a", "hand_front": {"width": 24.0, "depth": 8.0}})]))
        self.assertAlmostEqual(high - low, 1.5)

    def test_a_front_holds_its_door_and_stays_on_its_side(self):
        for at in (-8.0, -4.0, 0.0, 4.0, 8.0):
            made = table()
            low, high = self.width(made, (0.0, at))
            p, q = wall_owners.line(made["frames"][LANE]["rooms"]["1"], "west")
            place = wall_owners.door_at(made["edges"][0], "a", made["frames"][LANE]["rooms"], {"1:west|2:east": {"faces": {"a": {"window": {"at": (0.0, at)}}}}})[1]
            self.assertTrue(p[1] <= low <= place <= high <= q[1], at)
            self.assertAlmostEqual(high - low, 1.0)

    def under(self, above, **kit):
        upper = {"key": "3:west|", "a": "3", "dir_a": "west", "b": "", "kit_a": {"of": "4", **kit}}
        made = table(edges=[door(), upper], more={"3": above})
        rows = {rid: r for f in made["frames"].values() for rid, r in f["rooms"].items()}
        frames = {rid: name for name, f in made["frames"].items() for rid in f["rooms"]}
        p, q = wall_owners.front_under(made["edges"][0], "a", rows, {}, made["edges"], frames)
        return q[1] - p[1]

    def test_a_house_wall_a_storey_up_stands_on_the_front_under_it(self):
        self.assertAlmostEqual(self.under(row(10.0, 11.0, 1.0, 3.0, storey=1)), 3.0)

    def test_a_wall_above_that_does_not_stand_on_the_front_leaves_it_alone(self):
        for above in (row(10.0, 14.0, 1.0, 1.0, storey=1), row(11.0, 11.0, 1.0, 3.0, storey=1), row(10.0, 11.0, 1.0, 3.0, storey=2),
                      row(10.0, 11.0, 1.0, 3.0)):
            self.assertAlmostEqual(self.under(above), 1.0)
        self.assertAlmostEqual(self.under(row(10.0, 11.0, 1.0, 3.0, storey=1), of=""), 1.0)

    def test_no_front_where_no_wall_was_laid(self):
        made = table()
        rows = {rid: r for f in made["frames"].values() for rid, r in f["rooms"].items()}
        frames = {rid: name for name, f in made["frames"].items() for rid in f["rooms"]}
        self.assertTrue(wall_owners.street_front(made["edges"][0], "a", rows, frames))
        bare = {k: v for k, v in made["edges"][0].items() if k != "kit_a"}
        self.assertFalse(wall_owners.street_front(bare, "a", rows, frames))

    def test_a_front_stands_on_the_floor_at_its_door(self):
        class Hill:
            storey = 0

            def holds(self, rid):
                return True

            def floor(self, rid, x, y):
                return -2.0 * y

        world = {"slope": (Hill(), 0), "rooms": {}}
        low, high = (side_kits.front_sill(world, {"a": "1", "front_door": [10.0, y]}) for y in (12.0, 11.0))
        self.assertAlmostEqual(high - low, 2.0)
        self.assertIsNone(side_kits.front_sill(world, {"a": "1"}))


class Laid(unittest.TestCase):
    def faces(self, made):
        return {e["key"]: e for e in side_portals.split(pw.make_world({}), made)}

    def way(self, **more):
        return door(kind="drawn", way_kind="portal", discovery={}, exit_a=True, exit_b=True, kit_b={"roofed": True}, **more)

    def test_the_street_face_of_a_houses_door_is_laid_as_long_as_the_house_at_its_door(self):
        made = table(edges=[self.way()])
        street = self.faces(made)["1:west|"]
        p, q = street["stretch"]
        self.assertAlmostEqual(q[1] - p[1], 1.0)
        self.assertAlmostEqual((p[1] + q[1]) / 2.0, street["front_door"][1])

    def test_the_inside_face_keeps_its_own_length(self):
        inside = self.faces(table(edges=[self.way()]))["2:east|"]
        self.assertNotIn("stretch", inside)
        self.assertNotIn("front_door", inside)

    def test_a_door_between_two_roofed_rooms_is_no_street_front(self):
        made = table(edges=[self.way()])
        made["frames"][LANE]["rooms"]["1"][wall_owners.SKY] = "roofed"
        self.assertNotIn("stretch", self.faces(made)["1:west|"])


class Fronting(unittest.TestCase):
    def paired(self, stands, owner=None):
        street = {"family": "worked", "kit": "", "look": "", "roofed": False, kit_face.STANDS: stands}
        inside = {"family": "worked", "kit": "", "look": "", "roofed": True, kit_face.STANDS: {}, **(owner or {})}
        kit_face.one_wall({"a": "1", "b": "2"}, street, inside)
        return street

    def test_an_open_face_before_a_roofed_room_names_the_house_it_fronts(self):
        self.assertEqual(self.paired({"hand": True}).get("fronts"), "2")

    def test_a_face_that_is_a_house_itself_or_reads_its_owner_fronts_none(self):
        self.assertNotIn("fronts", self.paired({"hand": True, "house": True}))
        read = self.paired({}, {"kit": "hall", kit_face.STANDS: {"walled": True}})
        self.assertEqual((read.get("of"), read.get("fronts")), ("2", None))


class PathsToAHouse(unittest.TestCase):
    def roofless(self, name):
        with mock.patch.multiple(presentation, terrain=lambda w, rid: "INDOORS", is_indoor=lambda w, rid: False, stands_aloft=lambda w, rid: False), \
                mock.patch.object(presentation.words, "room_words", return_value={"name": name}):
            return presentation.roofless_building(SimpleNamespace(catalogue=SimpleNamespace(undrawn=lambda rid: False)), "1")

    def test_a_path_that_leads_to_a_house_is_no_house(self):
        for way in ("Path", "Trail", "Lane"):
            for leads in ("to", "towards"):
                self.assertFalse(self.roofless("%s %s the Guest House" % (way, leads)), (way, leads))

    def test_a_house_under_the_sky_is_one(self):
        self.assertTrue(self.roofless("The Guest House"))


class Rests(unittest.TestCase):
    def rest(self, town=None):
        face = {"a": "1", "dir_a": "west", "b": "", "kit_a": {"face_kit": "grey_havens", "fronts": "2"}, "kit_across": {"roofed": True}}
        return side_frames.rest_edge("rest:west/1#0", (1, 0), 0.0, 4.0, [("1", "west", face)], town)

    def test_past_the_house_a_side_wears_no_house_wall_and_is_closed_by_what_people_built(self):
        rest = self.rest()
        self.assertNotIn("kit_a", rest)
        self.assertTrue(rest["beside_front"])

    def composed(self, terrain="FOREST", text="Tall trees all round.", **more):
        world = pw.make_world({"1": {"x": 0, "y": 0, "z": 0, "floor": 0.0, "terrain": terrain, "name": "A Path", "text": text, "region": ""}})
        e = {"key": "1:west|", "a": "1", "dir_a": "west", "b": "", "kind": "closed", "closure_a": {"kind": "stone"}, **more}
        return side_compose.compose(world, [e])["sides"][e["key"]]

    def test_beside_a_house_front_growth_alone_never_closes_a_side(self):
        self.assertNotIn(self.composed("FOREST")["blocker"], side_compose.BUILT)
        for terrain in ("FOREST", "FIELD", "ROAD", "HILLS", "BRUSH"):
            closed = self.composed(terrain, beside_front=True)
            self.assertIn(closed["blocker"], side_compose.BUILT, terrain)
            self.assertEqual(closed["secondary"], [], terrain)

    def test_a_wall_its_words_name_stands_there_in_place_of_the_fence(self):
        closed = self.composed("FIELD", "A low drystone wall runs along the west side of the path.", beside_front=True)
        self.assertEqual((closed["blocker"], closed["by"]), ("drystone_wall", "words"))

    def test_the_house_wall_stands_beside_its_front_only_under_the_wall_above(self):
        here = {"1": {"rect": [0.0, 0.0, 4.0, 1.0], "floor": 0.0}}
        front = {"key": "1:south|", "a": "1", "dir_a": "south", "across": "2", "kind": "drawn", "stretch": [[1.0, 0.0], [2.0, 0.0]], "carries": [[0.5, 0.0], [3.0, 0.0]],
                 "kit_a": {"face_kit": "house", "of": "2"}, "kit_across": {"roofed": True}}
        south = [r for r in side_frames.rests(here, {"1": here["1"]["rect"]}, [front]) if r["dir_a"] == "south"]
        self.assertEqual([(r["stretch"][0][0], r["stretch"][1][0], "kit_a" in r, r.get("bears", False)) for r in sorted(south, key=lambda r: r["stretch"])],
                         [(0.0, 0.5, False, False), (0.5, 1.0, True, True), (2.0, 3.0, True, True), (3.0, 4.0, False, False)])

    def test_what_already_closes_the_side_stands_in_place_of_the_fence(self):
        for terrain, text in (("FIELD", "A sheer cliff rises on the west side of the path."), ("WATER", "The river is wide here.")):
            closed = self.composed(terrain, text, beside_front=True)
            self.assertIn(side_compose.CATALOGUE[closed["blocker"]][0], side_compose.LAND_FAMILIES, text)
        self.assertTrue(side_compose.closed_already(["FIELD"], {}, {}, set(), pw.DROP_CLOSES))

    def test_a_street_past_a_neighbour_with_no_roof_wears_no_house_wall(self):
        for roofed, place, bare in ((False, "town", True), (True, "town", False), (False, "", False)):
            face = {"a": "1", "dir_a": "west", "b": "2", "kit_a": {"face_kit": "own", "inner": True, "culture": "elven"}, "kit_across": {"face_kit": "other", "roofed": roofed},
                    "closure_a": {"kind": "none"}, "runs_a": {"": {"side": {"place": place}, "still": {"kind": "stone"}}}}
            rest = side_frames.rest_edge("rest:west/1#0", (1, 0), 0.0, 4.0, [("1", "west", face)])
            self.assertEqual(("kit_a" not in rest, rest["closure_a"]["kind"]), (bare, "stone" if bare else "none"))

    def test_a_town_that_walls_the_stretch_keeps_the_wall_that_stands(self):
        self.assertEqual(self.rest({"face": {"face_kit": "plain"}, "low": {}})["kit_a"]["face_kit"], "grey_havens")


class Owners(unittest.TestCase):
    def judged(self, made, walls, side="west"):
        return wall_owners.WallOwners(made).judge("1", side, walls)

    def test_a_wall_as_long_as_its_house_is_owned(self):
        found = self.judged(table(), [(32.0, 48.0)])
        self.assertEqual((found["verdict"], [c.owner for c in found["claims"]]), (OWNED, [HOUSE]))

    def test_a_wall_past_its_house_is_too_long(self):
        found = self.judged(table(), [(0.0, 80.0)])
        self.assertEqual((found["verdict"], found["unowned"]), (TOO_LONG, 64.0))

    def test_a_wide_side_covered_on_one_face_owns_its_whole_length_there(self):
        for face, verdict, owners in (("a", OWNED, {HOUSE, wall_owners.COVERED}), ("b", TOO_LONG, {HOUSE})):
            with self.subTest(covered=face):
                made = table(edges=[door(discovery={"covered_a": face == "a", "covered_b": face == "b"})])
                found = self.judged(made, [(0.0, 80.0)])
                self.assertEqual((found["verdict"], {c.owner for c in found["claims"]}), (verdict, owners))
                self.assertEqual([(c.low, c.high) for c in found["claims"] if c.owner == HOUSE], [(32.0, 48.0)])

    def test_a_side_covered_on_one_face_is_as_long_as_the_wall_laid_there(self):
        for face in "ab":
            with self.subTest(covered=face):
                e = door(kind="drawn", way_kind="portal", exit_a=True, exit_b=True, kit_b={"roofed": True},
                         discovery={"covered_a": face == "a", "covered_b": face == "b"})
                made = table(edges=[e])
                laid = {one["key"]: one for one in side_portals.split(pw.make_world({}), made)}["1:west|"]
                whole = wall_owners.line(made["frames"][LANE]["rooms"]["1"], "west")
                p, q = laid.get("stretch") or whole
                along = [tuple((at[1] - whole[0][1]) * 16.0 for at in (p, q))]
                self.assertEqual(self.judged(made, along)["verdict"], OWNED)
                self.assertEqual("stretch" in laid, face == "b")

    def test_a_side_nothing_claims_has_no_owner(self):
        self.assertEqual(self.judged(table(edges=[]), [(0.0, 80.0)])["verdict"], NO_OWNER)

    def test_a_house_beside_and_one_entered_on_one_stretch_are_two_owners(self):
        self.assertEqual(self.judged(table(more={"3": row(9.0, 12.0, 1.0, 1.0, "roofed")}), [(32.0, 48.0)])["verdict"], TWO_OWNERS)

    def test_rooms_on_one_footprint_are_one_house(self):
        twins = {"3": row(9.0, 12.0, 1.0, 1.0, "roofed"), "4": row(9.0, 12.0, 1.0, 1.0, "underground")}
        self.assertEqual(self.judged(table(edges=[], more=twins), [(32.0, 48.0)])["verdict"], OWNED)

    def closed(self, **more):
        return dict({"key": "1:west|", "a": "1", "dir_a": "west", "b": "", "kind": "closed"}, **more)

    def test_a_wall_in_words_owns_the_whole_side(self):
        found = self.judged(table(edges=[self.closed(closure_a={"named": "wall"})]), [(0.0, 80.0)])
        self.assertEqual((found["verdict"], found["claims"][0].owner), (OWNED, WORDS))

    def test_a_side_that_rests_on_the_town_ground_alone_is_its_own_class(self):
        found = self.judged(table(edges=[self.closed(closure_a={"town_side": True})]), [(0.0, 80.0)])
        self.assertEqual(found["verdict"], TOWN_GROUND)
        beside = {"3": row(9.0, 10.0, 1.0, 5.0, "roofed")}
        found = self.judged(table(edges=[self.closed(closure_a={"town_side": True})], more=beside), [(0.0, 80.0)])
        self.assertEqual(found["verdict"], OWNED)

    def city(self, edge=None, rings=None, named=(), more=None, terrain=wall_owners.CITY):
        made = table(edges=[edge or self.closed()], more=more)
        made["frames"][LANE]["rooms"]["1"].append(terrain)
        found = wall_owners.WallOwners(made, rings={LANE: rings or []}, wall_named=named).judge("1", "west", [(0.0, 80.0)])
        return found["verdict"], [c.owner for c in found["claims"]]

    def test_the_outer_wall_of_a_walled_town_is_an_owner(self):
        self.assertEqual(self.city(), (OWNED, [RING]))
        self.assertEqual(self.city(rings=[(1, 9.0, 10.0, 11.0)]), (OWNED, [RING]))
        for rings, more in (([(1, 9.0, 10.0, 15.0)], None), (None, {"3": row(5.0, 11.0, 1.0, 1.0)})):
            self.assertEqual(self.city(rings=rings, more=more), (NO_OWNER, []))
        self.assertEqual(self.judged(table(edges=[self.closed()]), [(0.0, 80.0)])["verdict"], NO_OWNER)

    def test_the_outer_wall_needs_a_city_street_with_a_closed_side(self):
        self.assertEqual(self.city(terrain="FIELD"), (NO_OWNER, []))
        self.assertEqual(self.city(self.closed(dir_a="east")), (NO_OWNER, []))
        self.assertEqual(self.city(self.closed(kind="open")), (NO_OWNER, []))
        self.assertEqual(self.city(self.closed(b="2", dir_b="east")), (NO_OWNER, []))

    def test_the_outer_wall_off_the_main_storey_needs_the_rooms_words(self):
        above = {rid: row(x, 10.0, 1.0, 1.0, storey=1) for rid, x in (("3", 14.0), ("4", 16.0))}
        self.assertEqual(self.city(more=above), (NO_OWNER, []))
        self.assertEqual(self.city(more=above, named=["1"]), (OWNED, [RING]))

    def test_a_side_with_an_owner_of_its_own_is_not_the_outer_wall_too(self):
        self.assertEqual(self.city(self.closed(closure_a={"named": "wall"})), (OWNED, [WORDS]))

    def test_a_room_built_under_the_open_sky_is_its_own_class_and_never_right(self):
        built = self.closed(kit_a={"cause": "building", "built": True}, closure_a={"by": "1"})
        found = self.judged(table(edges=[built]), [(0.0, 80.0)])
        self.assertEqual((found["verdict"], found["claims"]), (BUILT_OPEN, []))
        self.assertEqual(self.city(built), (BUILT_OPEN, []))
        self.assertEqual(self.city(built, named=["1"]), (BUILT_OPEN, []))
        self.assertEqual(house_walls_census.faults({"1 west": dict(found, stepped=False)})["no_owner"], ["1 west"])
        by_another = self.closed(kit_a={"cause": "building", "built": True}, closure_a={"by": "7"})
        self.assertEqual(self.judged(table(edges=[by_another]), [(0.0, 80.0)])["verdict"], NO_OWNER)

    def test_a_side_not_built_or_built_for_another_cause_is_no_building_of_its_own(self):
        for kit in ({"cause": "building"}, {"cause": "building", "built": False}, {"built": True}, {"cause": "ground", "built": True}):
            side = self.closed(kit_a=kit, closure_a={"by": "1"})
            self.assertEqual(self.judged(table(edges=[side]), [(0.0, 80.0)])["verdict"], NO_OWNER, kit)
            self.assertEqual(self.city(side), (OWNED, [RING]), kit)

    def test_a_house_planned_on_a_street_owns_the_width_it_is_drawn_with(self):
        for plot, wide in (({}, 13.6), ({"inset_m": 2}, 10.2), ({"fill": True}, 16.0)):
            owners = self.planned(**plot)
            found = owners.judge("1", "west", [(0.0, 16.0)])
            self.assertEqual([c.owner for c in found["claims"]], [LOT])
            self.assertAlmostEqual(found["unowned"], 16.0 - wide)
            self.assertEqual(found["verdict"], OWNED if wide == 16.0 else TOO_LONG)
            self.assertEqual(owners.judge("1", "west", [(8.0 - wide / 2.0, 8.0 + wide / 2.0)])["verdict"], OWNED)

    def test_a_planned_house_owns_no_other_side_place_or_longer_street(self):
        self.assertEqual(self.planned().judge("1", "east", [(0.0, 16.0)])["verdict"], NO_OWNER)
        self.assertEqual(self.planned(frame=HOME).judge("1", "west", [(0.0, 16.0)])["verdict"], NO_OWNER)
        self.assertEqual(self.planned(deep=5.0).judge("1", "west", [(32.0, 48.0)])["verdict"], NO_OWNER)

    def planned(self, frame=LANE, deep=1.0, **plot):
        made = table(edges=[self.closed()], more={"1": row(10.0, 10.0, 0.5, deep)})
        return wall_owners.WallOwners(made, {("1", "west"): {"frame": frame, "side": "west", **plot}})

    def test_a_planned_house_says_so(self):
        found = self.judged(table(plots=[{"rooms": ["2"], "design": "house"}]), [(32.0, 48.0)])
        self.assertEqual(found["claims"][0].owner, PLANNED)

    def test_a_roofed_rooms_wall_is_its_own(self):
        made = wall_owners.WallOwners(table())
        self.assertEqual(made.judge("2", "north", [(0.0, 16.0)])["verdict"], OWNED)

    def test_a_roofless_building_owns_its_four_sides_and_an_open_street_beside_it_owns_none(self):
        edges = [
            dict(self.closed(key=f"1:{side}|", dir_a=side, kit_a={"cause": "building", "built": True}, closure_a={"by": "1"}))
            for side in pw.SIDES
        ] + [
            self.closed(key="3:south|", a="3", dir_a="south", kit_a={"cause": "building", "built": True}, closure_a={"by": "3"}),
        ]
        made = {
            "frames": {
                LANE: {
                    "rooms": {
                        "1": [*row(10.0, 10.0, 1.0, 1.0), wall_owners.INDOORS],
                        "3": [*row(12.0, 10.0, 1.0, 1.0), wall_owners.CITY],
                    }
                }
            },
            "edges": edges,
        }
        owners = wall_owners.WallOwners(made)
        for side in pw.SIDES:
            found = owners.judge("1", side, [(0.0, 16.0)])
            self.assertEqual((found["verdict"], found["claims"]), (OWNED, [wall_owners.Claim(wall_owners.OWN, "1", 0.0, 16.0)]), side)
        street = owners.judge("3", "south", [(0.0, 16.0)])
        self.assertEqual((street["verdict"], street["claims"]), (BUILT_OPEN, []))

    def test_earth_walls_of_a_fort_count_as_no_house_wall(self):
        self.assertIsNotNone(house_walls_census.EXEMPT.search("kit:look/earth/wall"))
        self.assertIsNotNone(house_walls_census.EXEMPT.search("kit:look/earth/wall_detail"))


class Level(unittest.TestCase):
    HOUSE = (wall_owners.Claim(HOUSE, "2", 0.0, 16.0),)

    def test_a_wall_that_climbs_with_the_path_is_stepped(self):
        climbing = [(4.0 * i, 4.0 * i + 4.0, 5.0 + 0.5 * i, "kit_wall") for i in range(4)]
        self.assertTrue(house_walls_census.stepped(climbing, self.HOUSE))
        self.assertFalse(house_walls_census.stepped([(low, high, 5.0, role) for low, high, _, role in climbing], self.HOUSE))

    def test_a_tall_gate_in_a_level_wall_is_no_step(self):
        wall = [(0.0, 6.0, 5.0, "kit_wall"), (6.0, 10.0, 7.0, "kit_door"), (10.0, 16.0, 5.0, "kit_wall")]
        self.assertFalse(house_walls_census.stepped(wall, self.HOUSE))


class Ring(unittest.TestCase):
    def runs(self, yaw, edge=0):
        head = {"tile": 8, "tiles": [[1, 3, 0, 1, 0, 0]], "edges": ["ring:town/1#0", "1:west|"]}
        rec = np.zeros(1, side_pieces_file.RECORD)
        rec["edge"], rec["yaw"], rec["w"] = edge, yaw, 1600
        return house_walls_census.ring_runs(head, rec, {"1": LANE})

    def test_a_piece_of_the_outer_wall_lies_where_it_stands_and_as_it_is_turned(self):
        for yaw in (0, 32768, 65535):
            self.assertEqual(self.runs(yaw), {LANE: [(0, 2.0, 0.5, 1.5)]}, yaw)
        for yaw in (16384, 49152):
            self.assertEqual(self.runs(yaw), {LANE: [(1, 1.0, 1.5, 2.5)]}, yaw)

    def test_a_slanting_piece_is_no_run_but_the_town_still_has_a_wall(self):
        self.assertEqual(self.runs(8192), {LANE: []})
        self.assertEqual(self.runs(0, edge=1), {})


class Outside(unittest.TestCase):
    def test_built_sides_outside_every_place_are_counted_and_growth_is_not(self):
        sky = {"indoor": False, "kit_roofed": False, "look_sky": "open"}
        rooms = {"1": sky, "2": sky, "3": sky, "4": dict(sky, indoor=True), "5": sky}
        head = {"edges": ["%s:west|" % rid for rid in "12345"], "meshes": ["fence", "thicket", "kit:town/wall"], "roles": ["side", "kit_wall"]}
        rec = np.array([(0, 0, 0), (1, 1, 0), (2, 2, 1), (3, 2, 1), (4, 2, 1)], dtype=[("edge", "i4"), ("mesh", "i4"), ("role", "i4")])
        built, house = house_walls_census.outside_places(head, rec, rooms, {"5"})
        self.assertEqual((built, house), ({("1", "west"), ("3", "west")}, {("3", "west")}))


class Ratchet(unittest.TestCase):
    def test_a_new_fault_is_named_and_a_mended_one_leaves(self):
        known = {"too_long": ["1 west", "2 east"]}
        self.assertEqual(house_walls_census.joined({"too_long": ["1 west", "3 north"]}, {"sides": known, "kept": {}, "kept_past_house": {}, "kept_stepped": {}}), {"too_long": ["3 north"]})
        self.assertEqual(house_walls_census.lowered({"too_long": ["1 west", "3 north"]}, known), {"too_long": ["1 west"]})

    def test_a_wall_its_words_own_is_no_fault_but_may_not_run_past_a_house(self):
        record = {"sides": {}, "kept": {"5 north": "its words name a wall"}, "kept_past_house": {}, "kept_stepped": {}}
        self.assertEqual(house_walls_census.joined({"no_owner": ["5 north"]}, record), {})
        self.assertEqual(house_walls_census.joined({"too_long": ["5 north"]}, record), {"too_long": ["5 north"]})

    def test_a_wall_kept_past_its_house_still_needs_a_house(self):
        record = {"sides": {}, "kept": {}, "kept_past_house": {"5 north": "the wing's front"}, "kept_stepped": {}}
        self.assertEqual(house_walls_census.joined({"too_long": ["5 north"]}, record), {})
        self.assertEqual(house_walls_census.joined({"no_owner": ["5 north"], "two_owners": ["5 north"]}, record), {"no_owner": ["5 north"], "two_owners": ["5 north"]})

    def test_a_wall_kept_past_its_house_may_not_step_unless_its_step_is_kept(self):
        record = {"sides": {}, "kept": {}, "kept_past_house": {"5 north": "the wing's front"}, "kept_stepped": {}}
        self.assertEqual(house_walls_census.joined({"stepped": ["5 north"]}, record), {"stepped": ["5 north"]})
        record["kept_stepped"]["5 north"] = "uneven earth"
        self.assertEqual(house_walls_census.joined({"stepped": ["5 north"]}, record), {})

    def test_every_kept_side_gives_its_reason(self):
        with open(RECORD, encoding="utf-8") as handle:
            record = json.load(handle)
        for part in ("kept", "kept_past_house", "kept_stepped"):
            self.assertEqual([side for side, why in record[part].items() if not why.strip()], [], part)
        self.assertEqual(set(record["kept"]) & set(record["kept_past_house"]), set())

    def test_a_side_kept_for_a_reason_stands_in_no_list_of_known_faults(self):
        with open(RECORD, encoding="utf-8") as handle:
            record = json.load(handle)
        known = {side for sides in record["sides"].values() for side in sides}
        for part in ("kept", "kept_past_house", "kept_stepped"):
            self.assertEqual(sorted(known & set(record[part])), [], part)

    def test_no_wall_the_record_keeps_past_its_house_may_lose_its_house(self):
        with open(RECORD, encoding="utf-8") as handle:
            record = json.load(handle)
        kept = sorted(record["kept_past_house"])
        self.assertEqual(house_walls_census.joined({"too_long": kept}, record), {})
        self.assertEqual(house_walls_census.joined({"no_owner": kept}, record), {"no_owner": kept})

    @unittest.skipUnless(os.path.exists(os.path.join(WORLD, "side_pieces.bin")), "no baked world here")
    def test_no_side_joins_the_walls_without_a_fitting_owner(self):
        with open(RECORD, encoding="utf-8") as handle:
            record = json.load(handle)
        now = house_walls_census.faults(house_walls_census.census(WORLD))
        self.assertEqual(house_walls_census.joined(now, record), {}, "these house walls had a fitting owner when the record was written: python3 -m bake.tools.house_walls_census --list FAULT")


if __name__ == "__main__":
    unittest.main()
