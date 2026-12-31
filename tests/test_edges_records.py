import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import step as edges  # noqa: E402
from bake.edges import accents, doors as door_rules, kinds, one_way, records  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402
from tests import way_kinds  # noqa: E402

SIDE = {"west": 0, "north": 1, "east": 2, "south": 3}


def way(to, flags=("EXIT",)):
    return {"outgoing": list(to), "flags": list(flags), "door_flags": [], "door_name": ""}


def step_of(rooms, beside=(), terrain="FIELD", spaces=None, gap=5):
    made, pieces = {}, {}
    for at, (rid, ways) in enumerate(sorted(rooms.items(), key=lambda kv: int(kv[0]))):
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": {"terrain": [terrain]}, "exits": ways, "coord": (at * gap, 0, 0),
                     "key": "mm:" + rid}
        space = (spaces or {}).get(rid, WORLD)
        pieces[rid] = {"frame": space, "space": space, "cell": [at * gap, 0, 0], "beside": [[], [], [], []], "ways": way_kinds.of_exits(ways)}
    for rid, direction, other in beside:
        pieces[rid]["beside"][SIDE[direction]].append(other)
        pieces[other]["beside"][(SIDE[direction] + 2) % 4].append(rid)
    step = edges.Step(Catalogue(made), overlay_mod.Overlay(overlay_mod.empty(), {}), People({}), Layout(pieces))
    step.prepare()
    return step


def keys_of(step):
    return [edge["key"] for edge in records.Records(step).sides()]


class AFlightBesideItsOtherEnd(unittest.TestCase):
    def made(self, terrain="INDOORS", flags=("EXIT",), kind="stairs", beside=True, origin="words"):
        step = step_of({"1": {"up": way(["2"], flags)}, "2": {"down": way(["1"], flags)}}, [("1", "east", "2")] if beside else [], terrain)
        for rid, direction in (("1", "up"), ("2", "down")):
            step.layout.rooms[rid]["ways"][direction].update(kind=kind, origin=origin)
        held = records.Records(step)
        found = {edge["key"]: edge for edge in held.sides()}
        return step, edges.emitted(held, found["1:east|2:west"]) if beside else found

    def test_the_shared_wall_is_pierced_where_a_walked_flight_leads_to_the_room_beside(self):
        for kind in ("stairs", "winding", "slope"):
            _step, made = self.made(kind=kind)
            self.assertEqual(made["kind"], kinds.OPENING, kind)
            for closure in (made["closure_a"], made["closure_b"]):
                self.assertTrue(closure["opening"] and not closure["door"], kind)
                self.assertNotEqual(closure["kind"], "none", "the wall stands around the opening")
            self.assertTrue(made["doorway"], kind)

    def test_each_room_names_the_side_its_open_flight_leaves_by(self):
        step, _made = self.made()
        self.assertEqual((boundary.flight_side(step, "1", "2"), boundary.flight_side(step, "2", "1")), (2, 0))
        for given in ({"kind": "ladder"}, {"origin": "terrain"}, {"terrain": "FIELD"}, {"beside": False}):
            step, _made = self.made(**given)
            self.assertEqual(boundary.flight_side(step, "1", "2"), -1, given)

    def test_the_pierced_wall_has_a_way_row_with_a_window_on_both_faces(self):
        for kind in ("stairs", "winding", "slope"):
            step, _made = self.made(kind=kind)
            held = records.Records(step)
            row = edges.row_of(held, next(listed for listed in held.paired() if listed["key"] == "1:east|2:west"))
            self.assertEqual({f: (face["dir"], face["stands"], face["far"], face["exit"]) for f, face in row["faces"].items()},
                             {"a": ("east", "up", "2", True), "b": ("west", "down", "1", True)}, kind)
            self.assertTrue(all(face["window"]["width"] > 0.0 for face in row["faces"].values()), kind)
            self.assertEqual((row["leaf"]["kind"], row["states"]), ("none", ["open"]), kind)

    def test_a_flight_only_the_terrain_defaults_to_pierces_no_wall(self):
        _step, made = self.made(origin="terrain")
        self.assertEqual(made["kind"], kinds.CLOSED)
        self.assertFalse(made["closure_a"]["opening"])

    def test_the_wall_stays_whole_for_a_climbed_way_a_door_and_open_country(self):
        for given in ({"kind": "ladder"}, {"kind": "hole"}, {"flags": ("EXIT", "DOOR"), "kind": "ladder"}, {"terrain": "FIELD"}):
            _step, made = self.made(**given)
            self.assertEqual(made["kind"], kinds.CLOSED, given)
            self.assertFalse(made["closure_a"]["opening"], given)


class ADooredFlightBesideItsOtherEnd(unittest.TestCase):
    def made(self, door_flags=("HIDDEN",), kind="stairs", origin="words"):
        ways = {}
        for rid, direction, to, name in (("1", "up", "2", "foothatch"), ("2", "down", "1", "headstone")):
            ways[rid] = {direction: {"outgoing": [to], "flags": ["EXIT", "DOOR"], "door_flags": list(door_flags), "door_name": name}}
        step = step_of(ways, [("1", "east", "2")], "INDOORS")
        for rid, direction in (("1", "up"), ("2", "down")):
            step.layout.rooms[rid]["ways"][direction].update(kind=kind, origin=origin)
        held = records.Records(step)
        found = {edge["key"]: edge for edge in held.sides()}
        return step, held, edges.emitted(held, found["1:east|2:west"])

    def test_the_shared_side_is_an_opening_that_carries_each_face_own_way_door(self):
        for kind in ("stairs", "winding", "slope"):
            _step, _held, made = self.made(kind=kind)
            self.assertEqual(made["kind"], kinds.OPENING, kind)
            self.assertEqual((made["flight_a"], made["flight_b"]), ("up", "down"), kind)
            self.assertEqual(made["door"]["names"], ["foothatch", "headstone"], kind)
            self.assertEqual((made["door"]["called"], made["door"]["face"]), ("foothatch", "a"), kind)
            self.assertFalse(made.get("exit_a", False) or made.get("exit_b", False), kind)
            for closure in (made["closure_a"], made["closure_b"]):
                self.assertTrue(closure["opening"] and closure["door"], kind)

    def test_a_hidden_door_of_the_flight_is_a_secret_of_both_faces_and_the_wall_is_whole_until_found(self):
        _step, _held, made = self.made()
        self.assertEqual(made["way_kind"], "hidden")
        self.assertEqual((made["discovery"]["secret_a"], made["discovery"]["secret_b"]), (True, True))
        for runs_of in (made["runs_a"], made["runs_b"]):
            hidden = runs_of["*"]["hidden"]
            self.assertFalse(hidden["opening"] or hidden["door"])

    def test_the_way_row_stands_each_face_for_its_up_or_down_exit_and_the_door_shuts(self):
        step, held, _made = self.made()
        row = edges.row_of(held, next(listed for listed in held.paired() if listed["key"] == "1:east|2:west"))
        self.assertEqual({f: (face["dir"], face["stands"], face["far"]) for f, face in row["faces"].items()},
                         {"a": ("east", "up", "2"), "b": ("west", "down", "1")})
        self.assertEqual(row["states"], ["open", "closed"])
        self.assertTrue(door_rules.mume_door(step, {"a": "1", "dir_a": "east", "flight_a": "up"}))

    def test_each_room_names_the_side_its_doored_flight_leaves_by(self):
        step, _held, _made = self.made()
        self.assertEqual((boundary.flight_side(step, "1", "2"), boundary.flight_side(step, "2", "1")), (2, 0))
        for given in ({"kind": "ladder"}, {"origin": "terrain"}):
            step, _held, _made = self.made(**given)
            self.assertEqual(boundary.flight_side(step, "1", "2"), -1, given)

    def test_a_climbed_way_or_a_terrain_default_keeps_the_doored_wall_whole(self):
        for given in ({"kind": "ladder"}, {"origin": "terrain"}):
            _step, _held, made = self.made(**given)
            self.assertEqual(made["kind"], kinds.CLOSED, given)
            self.assertNotIn("flight_a", made, given)


class Pairing(unittest.TestCase):
    def test_a_way_and_its_way_back_are_one_record_under_the_lower_room(self):
        step = step_of({"2": {"west": way(["1"])}, "1": {"east": way(["2"])}}, [("1", "east", "2")])
        self.assertEqual(keys_of(step).count("1:east|2:west"), 1)
        self.assertNotIn("2:west|1:east", keys_of(step))

    def test_a_one_way_takes_the_face_across_nobody_else_leads_from(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {}}, [("1", "east", "2")])
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertIn("1:east|2:west", made)
        self.assertTrue(made["1:east|2:west"]["one_way"])

    def test_a_way_whose_far_face_leads_elsewhere_is_its_own_bent_record(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["3"])}, "3": {"east": way(["2"])}}, [("1", "east", "2")])
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual((made["1:east|"]["far"], made["1:east|"]["bent"], made["1:east|"]["b"]), ("2", True, ""))
        self.assertIn("2:west|3:east", made)

    def test_a_way_back_into_its_own_room_is_one_face(self):
        step = step_of({"1": {"east": way(["1"])}})
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual((made["1:east|"]["far"], made["1:east|"]["bent"]), ("1", False))

    def test_every_face_of_every_room_is_in_one_record(self):
        step = step_of({"1": {"east": way(["2"]), "up": way(["3"])}, "2": {"west": way(["1"])}, "3": {}}, [("1", "east", "2")])
        faces = []
        for edge in records.Records(step).sides():
            faces.append((edge["a"], edge["dir_a"]))
            if edge["b"]:
                faces.append((edge["b"], edge["dir_b"]))
        self.assertEqual(len(faces), len(set(faces)))
        for rid in ("1", "2", "3"):
            for direction in SIDE:
                self.assertIn((rid, direction), faces)

    def test_two_rooms_side_by_side_with_no_way_share_one_closed_record(self):
        step = step_of({"1": {}, "2": {}}, [("1", "east", "2")])
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual(made["1:east|2:west"]["kind"], kinds.CLOSED)

    def test_an_exit_that_leads_to_no_room_of_the_map_is_void(self):
        step = step_of({"1": {"north": way(["99"])}})
        made = {edge["key"]: edge for edge in records.Records(step).sides()}
        self.assertEqual((made["1:north|"]["kind"], made["1:north|"]["exit_a"]), (kinds.VOID, True))

    def test_an_exit_to_no_room_keeps_its_face_though_a_lower_room_stands_across(self):
        """hunt ways: 21673 east, a closed side, took 21674's unmapped west exit as its closed partner (made before 21674's own face was
        kept), so the exit had no way row. Every exit's face is its own record, whatever room stands across it."""
        step = step_of({"1": {}, "2": {"west": way([], ("EXIT", "UNMAPPED"))}}, [("1", "east", "2")])
        found = keys_of(step)
        self.assertIn("2:west|", found)
        self.assertIn("1:east|", found)
        self.assertNotIn("1:east|2:west", found)

    def test_an_unmapped_door_is_a_door_and_its_secret_is_kept(self):
        """hunt ways: an exit to no room of the map with a DOOR was decided as a void with no door (its row open, no closed state) and no
        discovery (its secret lost)."""
        hidden = {"outgoing": [], "flags": ["EXIT", "DOOR", "UNMAPPED"], "door_flags": ["HIDDEN"], "door_name": ""}
        step = step_of({"1": {"north": hidden}})
        made = made_of(step)["1:north|"]
        self.assertTrue(made["door"])
        self.assertEqual((made["discovery"]["secret"], made["discovery"]["secret_a"]), (True, True))

    def test_the_ways_come_first_then_the_closed_sides_by_room(self):
        step = step_of({"1": {}, "2": {"east": way(["3"])}, "3": {"west": way(["2"])}}, [("2", "east", "3")])
        found = keys_of(step)
        self.assertEqual(found[0], "2:east|3:west")
        self.assertEqual([key.split(":")[0] for key in found[1:5]], ["1"] * 4)

    def test_the_file_leaves_out_what_is_empty(self):
        step = step_of({"1": {}})
        kept = records.compact(records.Records(step).sides()[0])
        self.assertNotIn("b", kept)
        self.assertNotIn("passage", kept)
        self.assertNotIn("bent", kept)

    def test_a_loop_keeps_its_far_room_and_says_nothing_of_bent_and_a_bent_way_says_bent(self):
        step = step_of({"1": {"east": way(["1"]), "north": way(["2"])}, "2": {"south": way(["3"])}, "3": {"north": way(["2"])}})
        kept = {edge["key"]: records.compact(edge) for edge in records.Records(step).sides()}
        self.assertEqual(kept["1:east|"]["far"], "1")
        self.assertNotIn("bent", kept["1:east|"])
        self.assertIs(kept["1:north|"]["bent"], True)

    def test_no_kept_record_holds_a_false_flag(self):
        step = step_of({"1": {"east": way(["1"]), "north": way(["2"])}, "2": {"south": way(["3"])}, "3": {"north": way(["2"])}})
        for edge in records.Records(step).sides():
            self.assertNotIn(False, [value for value in records.compact(edge).values() if isinstance(value, bool)], edge["key"])


class WorldFrame(unittest.TestCase):
    def test_a_room_of_the_world_has_no_edge_of_a_space(self):
        step = step_of({"1": {"north": way(["2"])}, "2": {"south": way(["1"])}})
        self.assertFalse(boundary.edge_of_space(step, "1", 1))

    def test_a_room_of_a_space_with_nothing_beside_is_at_its_edge(self):
        step = step_of({"1": {}}, spaces={"1": "space:hall"})
        self.assertTrue(boundary.edge_of_space(step, "1", 1))


class AcrossAFrame(unittest.TestCase):
    def step(self):
        step = step_of({"1": {"north": way(["2"]), "east": way(["3"])}, "2": {"south": way(["1"])}, "3": {"west": way(["1"])}})
        chains = {"1": ("space:cave", "space:swamp", ["space:swamp", "space:region", WORLD]), "2": ("space:swamp", "space:swamp", ["space:region", WORLD]),
                  "3": ("space:region", "space:region", [WORLD])}
        for rid, (space, frame, parents) in chains.items():
            step.layout.rooms[rid].update({"space": space, "frame": frame, "parents": parents})
        return step

    def test_a_room_of_my_own_frame_is_not_across_my_side(self):
        self.assertNotIn("2", boundary.across_side(self.step(), "1", SIDE["north"]))

    def test_a_room_of_a_frame_enclosing_mine_is_across_my_side(self):
        self.assertIn("3", boundary.across_side(self.step(), "1", SIDE["east"]))


WOOD_CITY = {"1": ("CITY", "Northern Wall"), "2": ("CITY", "The Shimmering Fountain"), "3": ("CITY", "The Gate of the City"), "4": ("FOREST", "Golden Forest"),
         "5": ("FOREST", "Golden Forest"), "6": ("FOREST", "Golden Forest"), "7": ("FOREST", "Golden Forest")}


class CityInAWood(unittest.TestCase):
    def step(self, wood):
        step = step_of({rid: {} for rid in WOOD_CITY}, spaces={rid: "space:city" for rid in WOOD_CITY})
        for rid, (terrain, name) in WOOD_CITY.items():
            step.catalogue.rooms[rid]["fields"]["terrain"] = [terrain if wood else "CITY"]
            step.catalogue.rooms[rid]["name"] = name
        return edges.Step(step.catalogue, step.overlay, step.people, step.layout)

    def closure(self, rid, wood=True):
        step = self.step(wood)
        step.prepare()
        return accents.closure(step, rid, SIDE["north"])

    def test_a_lawn_of_a_city_in_a_wood_says_why_its_side_is_open(self):
        for rid in ("1", "2"):
            self.assertEqual({key: self.closure(rid)[key] for key in ("kind", "open_by")}, {"kind": "none", "open_by": "lawn"}, rid)

    def test_a_built_room_of_it_and_a_city_with_no_wood_keep_their_wall(self):
        self.assertNotEqual(self.closure("3")["kind"], "none")
        self.assertNotEqual(self.closure("1", wood=False)["kind"], "none")


class RaisedFace(unittest.TestCase):
    def side(self, raised, has_elevation):
        step = step_of({"1": {}})
        step.layout.rooms["1"]["raised_face"] = [raised, False, False, False]
        step.layout.has_elevation = has_elevation
        return boundary.boundary(step, "1", 0)["kind"]

    def test_a_side_nobody_stated_under_a_raised_face_is_rock(self):
        self.assertEqual(self.side(True, True), "rock")

    def test_a_side_with_no_raised_face_stays_as_it_was(self):
        self.assertEqual(self.side(False, True), self.side(False, False))

    def test_a_map_with_no_elevation_raises_no_face(self):
        self.assertEqual(self.side(True, False), self.side(False, False))

    def test_the_way_through_a_portals_side_leads_into_a_space(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, [("1", "east", "2")])
        step.layout.rooms["1"]["portals"] = [{"dir": "east"}]
        edge = made_of(step)["1:east|2:west"]
        self.assertEqual((edge["passage"], edge["kind"]), ("into-space", kinds.DRAWN))


class Accents(unittest.TestCase):
    def test_a_field_side_is_a_hedge_or_a_fence_by_its_edge(self):
        step = step_of({"1": {}})
        self.assertIn(accents.accent_at(step, "1", 0, "hedge", "field", False, accents.edge_key(step, "1", 0), []), ("hedge", "fence"))

    def test_the_two_rooms_of_one_edge_name_it_alike(self):
        step = step_of({"1": {}, "2": {}})
        step.layout.rooms["2"]["cell"] = [1, 0, 0]
        step.layout.rooms["1"]["cell"] = [0, 0, 0]
        self.assertEqual(accents.edge_key(step, "1", 2), accents.edge_key(step, "2", 0))

    def test_a_town_side_takes_no_accent_nobody_named(self):
        self.assertEqual(accents.border_place_of("CITY"), "town")
        step = step_of({"1": {}}, terrain="CITY")
        self.assertEqual(accents.accent_at(step, "1", 0, "stone", "town", False, "v:0:0:0", []), "")

    def test_the_words_name_a_city_wall_or_a_rock_face_on_their_sides(self):
        west, north, east, south = range(4)
        wall = "Just to the north of here the city wall stretches some thirty feet into the air above you."
        self.assertEqual(accents.side_words_accent(wall, north), "city_wall")
        corner = ("You have now reached the northwestern corner of the once mighty city. The high city wall turns from the east to "
                  "the south here and to the east you see the back of a small house.")
        self.assertEqual([accents.side_words_accent(corner, side) for side in (north, west, east)], ["city_wall", "city_wall", ""])
        rock = "Sheer rock faces of smooth granite rise high to the north and east. A nondescript path leads to the west and south."
        self.assertEqual([accents.side_words_accent(rock, side) for side in range(4)], ["", "lip", "lip", ""])

    def test_a_palisade_stands_on_the_side_its_words_name_or_else_toward_the_town(self):
        class Catalogue:
            rooms = {"1": {"coord": (0, 0, 0)}, "2": {"coord": (1, 0, 0)}}
            cells = {(1, 0, 0): ["2"]}

            def field(self, rid, name, default=""):
                return "CITY" if rid == "2" else default

        class World:
            catalogue = Catalogue()
        named = "Just to the east, the wooden palisade rises, to protect the inhabitants of Fornost."
        self.assertEqual([accents.palisade_side(World(), "1", named, side) for side in range(4)], [False, False, True, False])
        unnamed = "Here, just behind the wooden wall, the scene is quite different. To the north, the old city wall still stands."
        self.assertEqual([accents.palisade_side(World(), "1", unnamed, side) for side in range(4)], [False, False, True, False])

    def test_open_water_is_bordered_by_rock_masses(self):
        self.assertEqual(accents.border_place_of("WATER"), "water")
        self.assertEqual(accents.border_place_of("RAPIDS"), "water")
        step = step_of({"1": {}}, terrain="WATER")
        self.assertEqual(accents.accent_at(step, "1", 2, "hedge", "water", False, "1:2", []), "rocks")

    def test_words_put_a_wall_on_the_side_they_name(self):
        self.assertEqual(accents.sides_in("to the north"), [1])


def made_of(step):
    return {edge["key"]: edge for edge in records.Records(step).sides()}


class Ways(unittest.TestCase):
    def test_a_way_on_level_land_is_open_and_level(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, [("1", "east", "2")])
        edge = made_of(step)["1:east|2:west"]
        self.assertEqual((edge["kind"], edge["passage"], edge["class_pair"]), (kinds.OPEN, "level", "land>land/level"))

    def test_a_way_up_is_vertical(self):
        step = step_of({"1": {"up": way(["2"])}, "2": {"down": way(["1"])}})
        edge = made_of(step)["1:up|2:down"]
        self.assertEqual((edge["kind"], edge["passage"]), (kinds.VERTICAL, "vertical"))

    def test_a_climb_on_either_face_makes_the_passage_a_climb(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["1"], ("EXIT", "CLIMB"))}}, [("1", "east", "2")])
        self.assertEqual(made_of(step)["1:east|2:west"]["passage"], "climb")

    def test_a_road_is_a_through_way(self):
        step = step_of({"1": {"east": way(["2"], ("EXIT", "ROAD"))}, "2": {"west": way(["1"], ("EXIT", "ROAD"))}}, [("1", "east", "2")])
        self.assertTrue(made_of(step)["1:east|2:west"]["through"])

    def test_a_plain_way_is_no_through_way(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, [("1", "east", "2")])
        self.assertFalse(made_of(step)["1:east|2:west"]["through"])

    def test_a_way_between_water_and_land_is_open(self):
        self.assertTrue(kinds.crosses_water("WATER", "FIELD"))
        self.assertFalse(kinds.crosses_water("WATER", "WATER"))
        self.assertTrue(kinds.crosses_water("SHALLOW", "SHALLOW"))
        self.assertEqual(kinds.way_kind_of("", True, ""), "open")
        self.assertEqual(kinds.way_kind_of("rocks", True, ""), "open")

    def test_the_kind_of_an_edge_follows_the_order_of_its_facts(self):
        self.assertEqual(kinds.kind_from()[0], kinds.CLOSED)
        self.assertEqual(kinds.kind_from(exit=True)[0], kinds.OPEN)
        self.assertEqual(kinds.kind_from(exit=True, opening=True)[0], kinds.OPENING)
        self.assertEqual(kinds.kind_from(exit=True, opening=True, through=True)[0], kinds.OPEN)
        self.assertEqual(kinds.kind_from(exit=True, through=True, void=True)[0], kinds.VOID)
        self.assertEqual(kinds.kind_from(exit=True, void=True, drawn=True)[0], kinds.DRAWN)
        self.assertEqual(kinds.kind_from(exit=True, drawn=True, vertical=True)[0], kinds.VERTICAL)
        self.assertEqual(kinds.kind_from(vertical=True, hand="none")[0], kinds.OPEN)
        self.assertEqual(kinds.kind_from(hand="closed", exit=True)[0], kinds.CLOSED)

    def test_every_barrier_has_its_opening_and_water_doors_and_spaces_overrule_it(self):
        expected = {"hedge": "gate", "fence": "gateway", "wall": "stile", "rocks": "cleft", "lip": "cleft", "cairns": "cleft",
                    "trees": "gap", "growth": "gap", "reeds": "ford", "city_wall": "stile", "palisade": "gateway"}
        for accent, opening in expected.items():
            self.assertEqual(kinds.way_kind_of(accent, False, ""), opening, accent)
            self.assertEqual(kinds.way_kind_of(accent, True, ""), "open", accent)
            self.assertEqual(kinds.way_kind_of(accent, True, "door"), "door", accent)
            self.assertEqual(kinds.way_kind_of(accent, False, "hidden"), "hidden", accent)
        self.assertEqual(kinds.way_kind_of("hedge", True, "hidden", True), "portal")
        self.assertEqual((kinds.way_kind_of("", False, ""), kinds.way_kind_of("", False, "door")), ("", "door"))
        self.assertFalse(kinds.crosses_water("FIELD", "FOREST"))
        self.assertFalse(kinds.crosses_water("WATER", "RAPIDS"))

    def test_an_archway_on_the_side_is_its_opening_unless_a_door_or_a_space_wins(self):
        self.assertEqual(kinds.way_kind_of("hedge", False, "", False, True), "arch")
        self.assertEqual(kinds.way_kind_of("rocks", True, "", False, True), "arch")
        self.assertEqual(kinds.way_kind_of("hedge", False, "door", False, True), "door")
        self.assertEqual(kinds.way_kind_of("hedge", False, "", True, True), "portal")
        self.assertEqual(kinds.way_kind_of("", False, "", False, True), "")

    def test_a_door_outranks_the_side_it_stands_in(self):
        self.assertEqual(kinds.way_kind_of("hedge", False, "door"), "door")
        self.assertEqual(kinds.way_kind_of("hedge", False, ""), "gate")
        self.assertEqual(kinds.way_kind_of("hedge", False, "door", True), "portal")

    def test_a_hidden_door_is_secret_on_the_face_that_has_it(self):
        hidden = {"outgoing": ["2"], "flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": ""}
        step = step_of({"1": {"east": hidden}, "2": {"west": way(["1"], ("EXIT", "DOOR"))}}, [("1", "east", "2")])
        found = made_of(step)["1:east|2:west"]["discovery"]
        self.assertEqual((found["secret"], found["secret_a"], found["secret_b"]), (True, True, False))


class OneWay(unittest.TestCase):
    def kind(self, flags=("EXIT",), terrain="FIELD", far=None):
        rooms = {"1": {"east": way(["2"], flags)}, "2": far or {}}
        step = step_of(rooms, [("1", "east", "2")], terrain=terrain, gap=1)
        return made_of(step)["1:east|2:west"]["one_way_kind"]

    def test_a_way_to_a_room_far_off_on_the_grid_is_a_jump(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {}}, [("1", "east", "2")], gap=5)
        self.assertEqual(made_of(step)["1:east|2:west"]["one_way_kind"], "far-jump")

    def test_a_way_with_a_way_back_has_no_one_way_kind(self):
        step = step_of({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, [("1", "east", "2")])
        self.assertEqual(made_of(step)["1:east|2:west"]["one_way_kind"], "")

    def test_nothing_said_is_silent(self):
        self.assertEqual(self.kind(), "silent")

    def test_the_flags_name_the_kind(self):
        self.assertEqual(self.kind(("EXIT", "FALL")), "drop-or-ledge")
        self.assertEqual(self.kind(("EXIT", "CLIMB")), "climb-one-side")
        self.assertEqual(self.kind(("EXIT", "RANDOM")), "random-or-special")
        self.assertEqual(self.kind(("EXIT", "DOOR")), "guarded-or-door")

    def test_rapids_carry_one_way(self):
        self.assertEqual(self.kind(terrain="RAPIDS"), "water-current")

    def test_a_strong_slide_word_outranks_a_fall(self):
        self.assertTrue(one_way.strong_slide(["scree"]))
        self.assertFalse(one_way.strong_slide(["slope"]))

    def said(self, here="", there="", direction="east", flags=(), reverse="none", deathtrap=False, maze=False,
             terrain=("FIELD", "FIELD"), dz=0):
        class Maze:
            def is_maze(self, origin):
                return maze

        class World:
            pass
        w = World()
        w.maze = Maze()
        wa = one_way.words_of(one_way.sentences(here))
        wb = one_way.words_of(one_way.sentences(there))
        return one_way.classify(w, "1", direction, flags, reverse, deathtrap, wa, wb, False, dz, False, terrain[0], terrain[1])

    def test_the_words_and_the_rooms_name_the_kind(self):
        self.assertEqual(self.said("A slippery slope of loose scree runs east.", terrain=("HILLS", "HILLS")), "slide-or-slope")
        self.assertEqual(self.said("The current sweeps everything east, downstream.", terrain=("WATER", "WATER")), "water-current")
        self.assertEqual(self.said("A dark chute opens in the floor and leads down.", direction="down", dz=-1), "trapdoor-or-chute")
        self.assertEqual(self.said("A shimmering portal stands to the east.", terrain=("INDOORS", "INDOORS")), "portal-or-magic")
        self.assertEqual(self.said(there="Thick undergrowth closes behind you.", terrain=("FIELD", "FOREST")), "growth-closes-behind")
        self.assertEqual(self.said(maze=True, terrain=("FOREST", "FOREST")), "maze")
        self.assertEqual(self.said(deathtrap=True), "into-deathtrap")
        self.assertEqual(self.said(reverse="unmapped"), "reverse-unmapped")
        self.assertEqual(self.said(reverse="elsewhere"), "bent-way")
        self.assertEqual(self.said(), "silent")

    def test_the_sentence_that_names_the_direction_is_the_cue(self):
        self.assertEqual(one_way.direction_sentences("A dark hall. A chute drops away to the east. Dust.", "east"),
                         ["A chute drops away to the east."])


class TheCounts(unittest.TestCase):
    def test_every_record_is_counted_once_under_its_kind(self):
        made = [{"kind": "open"}, {"kind": "closed"}, {"kind": "open"}, {"kind": "void"}]
        found = edges.counts(made)
        self.assertEqual(found, {"open": 2, "closed": 1, "void": 1})
        self.assertEqual(sum(found.values()), len(made))

    def test_no_record_no_count(self):
        self.assertEqual(edges.counts([]), {})


if __name__ == "__main__":
    unittest.main()
