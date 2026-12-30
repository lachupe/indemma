import os
import sys
import unittest
from types import SimpleNamespace
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import houses, kit_face  # noqa: E402
from bake.layout_py import map_buildings
from bake.layout_py.overlay_check import MODEL_BUILT  # noqa: E402
from bake.room_rules.model_pool import godot_hash  # noqa: E402
from bake.room_rules.side_records import door_models, kit_house, plot_house  # noqa: E402
from tests.test_edges_doors import piece, way, world  # noqa: E402

HALL = "res://made-up/hall.glb"
BARN = "res://made-up/barn.glb"
FRONT = {"room": "1", "dir": "east", "to": "2", "door": True}
POOL = {"cabin_a": {"path": "res://made-up/cabin_a.glb", "entrance": {"looks": ["cabin"]}},
        "cabin_b": {"path": "res://made-up/cabin_b.glb", "entrance": {"looks": ["cabin"]}},
        "cabin_c": {"path": "res://made-up/cabin_c.glb", "entrance": {"looks": ["cabin"]}},
        "mill_a": {"path": "res://made-up/mill_a.glb", "entrance": {"looks": ["mill"]}},
        "chapel_a": {"path": "res://made-up/chapel_a.glb", "entrance": {"looks": ["chapel"]}}}


EVERY_FACE = ["back", "front", "left", "right"]
ONE_DOOR = "res://made-up/cabin_a.glb"
MILL = "res://made-up/mill_a.glb"
THROUGH = "res://made-up/cabin_b.glb"
DOORWAYS = {ONE_DOOR: ["front"], THROUGH: ["back", "front"], "res://made-up/cabin_c.glb": ["front"]}


def installed(path, project=None):
    return path.startswith("res://made-up/")


def stood(step, rooms, key="", front=None):
    for rid in rooms:
        piece(step, rid).update(house=list(rooms), house_key=key, house_front=dict(front or {}))


def town(count, hand=None, said=None, names=None):
    rooms = {str(n): {} for n in range(1, count + 1)}
    for n in range(1, count):
        rooms[str(n)]["east"] = way([str(n + 1)])
        rooms[str(n + 1)]["west"] = way([str(n)])
    step = world(rooms, [(str(n), "east", str(n + 1)) for n in range(1, count)], said=said, hand=hand)
    for rid, name in (names or {}).items():
        step.catalogue.rooms[rid]["name"] = name
        step.catalogue.rooms[rid]["fields"]["name"] = [name]
    return step


class Made(unittest.TestCase):
    def setUp(self):
        for name, stand_in in (("exists", installed), ("pieces", lambda project=None: POOL)):
            patch = mock.patch.object(door_models, name, stand_in)
            patch.start()
            self.addCleanup(patch.stop)
        for name, stand_in in (("doorways", lambda file: DOORWAYS.get(file, EVERY_FACE)),
                               ("standing_house", lambda file: {"size": [9.0, 8.0, 9.0]} if file.startswith(kit_house.FOLDER) else {})):
            patch = mock.patch.object(door_models.model_doors, name, stand_in)
            patch.start()
            self.addCleanup(patch.stop)


class WhichRoomsAreAHouse(Made):
    def test_a_room_the_layout_stands_no_house_on_is_no_house_whatever_the_hand_names(self):
        self.assertEqual(houses.records(town(2, hand={"1": {"house_model": HALL}})), [])

    def test_a_standing_house_with_no_model_is_no_record(self):
        step = town(2)
        stood(step, ["1"], "1", FRONT)
        self.assertEqual(houses.records(step), [])

    def test_a_standing_house_with_a_model_is_one_record_with_its_rooms_model_and_front(self):
        step = town(2, hand={"1": {"house_model": HALL}})
        stood(step, ["1"], "1", FRONT)
        self.assertEqual(houses.records(step), [{"rooms": ["1"], "model": HALL, "front": FRONT}])

    def test_a_house_with_no_way_out_has_no_front(self):
        step = town(2, hand={"1": {"house_model": HALL}})
        stood(step, ["1"], "1")
        self.assertEqual(houses.records(step), [{"rooms": ["1"], "model": HALL}])

    def test_a_building_of_several_rooms_is_one_record(self):
        step = town(4, hand={"2": {"house_model": HALL}})
        stood(step, ["2", "3"], "2", FRONT)
        self.assertEqual(houses.records(step), [{"rooms": ["2", "3"], "model": HALL, "front": FRONT}])

    def test_the_model_of_any_room_of_the_building_is_the_buildings(self):
        step = town(4, hand={"3": {"house_model": HALL}})
        stood(step, ["2", "3"], "2")
        self.assertEqual(houses.records(step), [{"rooms": ["2", "3"], "model": HALL}])

    def test_the_first_room_of_the_plan_that_names_a_model_gives_it(self):
        step = town(4, hand={"2": {"house_model": BARN}, "3": {"house_model": HALL}})
        stood(step, ["3", "2"], "2")
        self.assertEqual(houses.records(step)[0]["model"], HALL)

    def test_two_buildings_side_by_side_are_two_records(self):
        step = town(4, hand={"1": {"house_model": HALL}, "2": {"house_model": BARN}})
        stood(step, ["1"], "1")
        stood(step, ["2"], "2")
        self.assertEqual([house["model"] for house in houses.records(step)], [HALL, BARN])

    def test_a_legends_home_has_no_building_key_and_is_a_house_of_its_own(self):
        step = town(3, hand={"1": {"house_model": HALL}, "2": {"house_model": BARN}})
        stood(step, ["1"])
        stood(step, ["2"])
        self.assertEqual([(house["rooms"], house["model"]) for house in houses.records(step)], [(["1"], HALL), (["2"], BARN)])

    def test_the_houses_stand_in_the_order_of_their_rooms_numbers(self):
        step = town(11, hand={"9": {"house_model": HALL}, "10": {"house_model": BARN}})
        stood(step, ["9"], "9")
        stood(step, ["10"], "10")
        self.assertEqual([house["rooms"] for house in houses.records(step)], [["9"], ["10"]])

    def test_a_legend_homes_entrance_room_alone_is_asked_for_a_plot_design(self):
        step = town(2)
        found = {"rooms": ["1"], "kind": "house", "wall": "stone", "state": "kept", "people": "dunedain", "storeys": 2, "key": "mume:1", "fronts": [], "windowless": []}
        with mock.patch.object(plot_house, "legend_setup", return_value=({"parent": "space:town"}, {"wall": "stone"})) as setup, \
                mock.patch.object(plot_house, "part", return_value=found) as part:
            self.assertEqual(houses.part(step, "1"), {"key": "", "record": {}, "inside": [], "plot": found})
        setup.assert_called_once_with(step, ["1"])
        part.assert_called_once_with(step, ["1"])


class WhichModelStands(Made):
    def house(self, step, rooms=("1",)):
        stood(step, list(rooms), rooms[0])
        return houses.records(step)

    def test_a_named_model_whose_file_is_not_installed_is_no_model(self):
        self.assertEqual(self.house(town(2, hand={"1": {"house_model": "res://nowhere/hall.glb"}})), [])

    def test_a_house_in_place_takes_a_piece_of_the_look_its_words_make_by_its_name(self):
        step = town(2, hand={"1": {"house_in_place": {"with": "the old mill", "icon": "house"}}}, names={"1": "The Water Mill"})
        self.assertEqual(self.house(step)[0]["model"], "res://made-up/mill_a.glb")

    def test_the_piece_of_a_pool_is_picked_by_the_buildings_name(self):
        picked = set()
        for name in ("a", "b", "c", "d", "e", "f", "g", "h"):
            step = town(2, hand={"1": {"house_in_place": {"with": name, "icon": "house"}}})
            pool = sorted(piece_name for piece_name, row in POOL.items() if "cabin" in row["entrance"]["looks"])
            wanted = POOL[pool[godot_hash(name) % len(pool)]]["path"]
            self.assertEqual(self.house(step)[0]["model"], wanted, name)
            picked.add(wanted)
        self.assertGreater(len(picked), 1)

    def test_in_place_hash_only_sees_models_that_fit_the_storey_span(self):
        tall = {"path": "res://made-up/mill_b.glb", "entrance": {"looks": ["mill"], "storeys": 2}}
        with mock.patch.dict(POOL, {"mill_b": tall}):
            for levels in ((0, 0), (3, 4)):
                picked = set()
                for seed in ("a", "b"):
                    said = {"with": seed, "icon": "house"}
                    step = town(3, hand={"1": {"house_in_place": said}, "2": {"house_in_place": said}}, names={"1": "The Mill"})
                    for rid, level in zip(("1", "2"), levels):
                        piece(step, rid)["cell"][2] = level
                    picked.add(self.house(step, ("1", "2"))[0]["model"])
                expected = {POOL["mill_a"]["path"]}
                if levels[0] != levels[1]:
                    expected.add(tall["path"])
                self.assertEqual(picked, expected)

    def test_the_rooms_of_one_house_in_place_are_read_together(self):
        said = {"with": "the mill", "icon": "house"}
        step = town(3, hand={"1": {"house_in_place": said}, "2": {"house_in_place": said}}, names={"2": "The Mill Race"})
        self.assertEqual(self.house(step, ("1", "2"))[0]["model"], "res://made-up/mill_a.glb")

    def test_a_room_of_another_house_in_place_is_not_read_with_it(self):
        step = town(3, hand={"1": {"house_in_place": {"with": "the hut", "icon": "house"}},
                             "2": {"house_in_place": {"with": "the mill", "icon": "house"}}}, names={"2": "The Mill Race"})
        self.assertIn("cabin", self.house(step)[0]["model"])

    def test_the_icon_of_a_house_in_place_goes_before_its_words(self):
        step = town(2, hand={"1": {"house_in_place": {"with": "the mill", "icon": "chapel"}}}, names={"1": "The Water Mill"})
        self.assertEqual(self.house(step)[0]["model"], "res://made-up/chapel_a.glb")

    def test_a_look_with_no_installed_piece_stands_no_model(self):
        step = town(2, hand={"1": {"house_in_place": {"with": "the barn", "icon": "house"}}}, names={"1": "The Old Barn"})
        self.assertEqual(self.house(step), [])

    def test_a_named_model_goes_before_a_house_in_place(self):
        step = town(2, hand={"1": {"house_model": HALL, "house_in_place": {"with": "the mill", "icon": "house"}}})
        self.assertEqual(self.house(step)[0]["model"], HALL)

    def test_a_dunlendings_named_building_is_a_hut_and_its_name_says_which(self):
        for name, model in (("A Round Hut", door_models.DUNLAND_HUT), ("The Chieftain's Hall", door_models.DUNLAND_HALL),
                            ("A Longhouse", door_models.DUNLAND_LODGE)):
            step = town(2, names={"1": name})
            step.catalogue.rooms["1"]["fields"]["terrain"] = ["INDOORS"]
            with mock.patch.object(door_models, "exists", return_value=True), \
                    mock.patch.object(step.people, "kit_culture", return_value=door_models.DUNLAND_CULTURE):
                self.assertEqual(self.house(step)[0]["model"], model, name)

    def test_a_tent_and_a_room_under_the_sky_are_no_hut(self):
        for name, terrain in (("A Tent by the Hut", "INDOORS"), ("A Round Hut", "FIELD")):
            step = town(2, names={"1": name})
            step.catalogue.rooms["1"]["fields"]["terrain"] = [terrain]
            with mock.patch.object(door_models, "exists", return_value=True), \
                    mock.patch.object(step.people, "kit_culture", return_value=door_models.DUNLAND_CULTURE):
                self.assertEqual(self.house(step), [], name)

    def test_a_house_in_place_goes_before_a_hut(self):
        step = town(2, hand={"1": {"house_in_place": {"with": "the mill", "icon": "chapel"}}}, names={"1": "A Round Hut"})
        step.catalogue.rooms["1"]["fields"]["terrain"] = ["INDOORS"]
        with mock.patch.object(step.people, "kit_culture", return_value=door_models.DUNLAND_CULTURE):
            self.assertEqual(self.house(step)[0]["model"], "res://made-up/chapel_a.glb")


class TheRoomAHandStandsTheModelOn(Made):
    ROOMS = ("1", "2", "3")

    def town(self, stands):
        hand = {"1": {"house_model": THROUGH}}
        for rid in stands:
            hand.setdefault(rid, {})["house_stands"] = True
        step = town(5, hand=hand)
        step.catalogue.rooms["4"]["fields"]["terrain"] = ["FIELD"]
        return step

    def record(self, stands, front):
        step = self.town(stands)
        stood(step, list(self.ROOMS), "1", front)
        return houses.records(step)[0]

    def test_a_house_no_line_stands_on_a_room_names_no_rooms_for_its_model(self):
        self.assertNotIn("house_stands", self.record((), FRONT))

    def test_the_record_names_the_rooms_the_model_stands_on_and_keeps_every_room_of_the_house(self):
        record = self.record(("2",), {"room": "2", "dir": "east", "to": "3", "door": False})
        self.assertEqual((record["rooms"], record["house_stands"]), (list(self.ROOMS), ["2"]))

    def test_the_front_is_a_way_out_of_a_room_the_model_stands_on(self):
        rooms_of = {"1": {"exits": {"north": {"flags": ["EXIT", "DOOR"], "outgoing": ["9"]}}},
                    "2": {"exits": {"north": {"flags": ["EXIT"], "outgoing": ["8"]}}}, "8": {}, "9": {}}
        cells = [(0, 0, 0), (1, 0, 0)]
        whole = map_buildings.house_plan(rooms_of, ["1", "2"], cells)["front"]
        stood_on = map_buildings.house_plan(rooms_of, ["1", "2"], cells, ["2"])["front"]
        self.assertEqual((whole[4], stood_on[4]), ("1", "2"))


class AModelThatDoesNotStand(Made):
    PLACES: ClassVar[dict] = {"the land": map_buildings.ml.WORLD, "a frame": "space:made-up"}

    def roof(self, model, name="", place="the land", said=None):
        line = {"house_model": model, **(said or {})} if model else dict(said or {})
        step = town(3, hand={"2": line}, names={"2": name} if name else None)
        way_out = [(0, 0, 0), 2, "3", True, "2"]
        plan = {"rooms": ["2"], "front": way_out}
        layout = mock.Mock(rooms=step.catalogue.rooms)
        with mock.patch.object(map_buildings, "ways_out", return_value=[way_out]), \
                mock.patch.object(map_buildings, "house_plan", return_value=plan), \
                mock.patch.object(map_buildings.ml, "space_of", return_value=self.PLACES[place]), \
                mock.patch.object(map_buildings, "domes", return_value=[]), \
                mock.patch.object(map_buildings.presentation, "is_smial", return_value=False), \
                mock.patch.object(map_buildings.presentation, "nearest_named", return_value=""):
            roof = map_buildings.roof_facts(step, layout.rooms, ["2"], [(0, 0, 0)], ["2"])
            return {**roof, "unwalled": map_buildings.unwalled(step, layout, ["2"], roof)}

    def test_a_ruin_keeps_its_inside_under_a_made_model_and_under_a_kit_house(self):
        refused = "res://made-up/mill_a.glb"
        with mock.patch.dict(DOORWAYS, {refused: ["front"]}):
            for place in self.PLACES:
                with self.subTest(place=place):
                    self.assertTrue(self.roof(THROUGH, "A Ruin", place)["keeps_inside"])
                    built = self.roof(refused, "A Ruin", place)
                    self.assertTrue(built["keeps_inside"] and built["model_over"])
                    self.assertTrue(built["house"]["model"].startswith(kit_house.FOLDER + "ruin-"))

    def test_a_hands_open_inside_needs_a_standing_model_too(self):
        said = {"house_inside": True}
        self.assertTrue(self.roof(THROUGH, said=said)["keeps_inside"])
        self.assertFalse(self.roof("", said=said)["keeps_inside"])

    def test_a_refused_house_has_its_lid_where_kit_walls_carry_it_and_nowhere_else(self):
        refused = "res://made-up/mill_a.glb"
        with mock.patch.dict(DOORWAYS, {refused: ["front"]}):
            self.assertTrue(self.roof(refused, "", "the land")["unwalled"])
            self.assertFalse(self.roof(refused, "", "a frame")["unwalled"])
            self.assertFalse(self.roof(refused, "A Barn", "the land")["unwalled"])

    def test_a_standing_model_and_a_building_that_asks_for_none_are_not_unwalled(self):
        self.assertFalse(self.roof(THROUGH)["unwalled"])
        self.assertFalse(self.roof("")["unwalled"])


class WhichRoomsStandAsOneBuilding(Made):
    def index(self, step, shelled=()):
        rooms = {rid: {**room, "map_position_enu": [at * 5, 0, 0]} for at, (rid, room) in enumerate(step.catalogue.rooms.items())}
        frames = SimpleNamespace(frame_of={}, group_of={}, spaces={})
        rects = SimpleNamespace(sizes={}, centres={}, scales={}, realised={}, authored={})
        layout = SimpleNamespace(rooms=rooms, frames=frames, rects=rects, places=SimpleNamespace(local={}), cells={}, _world_cells={}, props={},
                                 ground=SimpleNamespace(land=SimpleNamespace(source=map_buildings.choice.NONE)), lifted=SimpleNamespace(lifts={}, subs={}),
                                 land=SimpleNamespace(elevation={}))
        index = map_buildings.MapBuildings(step, layout, shelled)
        settings = mock.patch.object(map_buildings.rule_settings, "of", return_value=SimpleNamespace(house_max_rooms=6))
        settings.start()
        self.addCleanup(settings.stop)
        return index

    def under(self, step, *indoors):
        for rid in indoors:
            step.catalogue.rooms[rid]["fields"]["terrain"] = ["INDOORS"]
        return self.index(step)

    def test_a_ruin_under_the_sky_is_housed_when_a_model_is_asked_for_it_and_not_by_its_name_alone(self):
        for hand, name, key in (({"1": {"house_model": HALL}}, "Old Ruins", "1"), ({}, "Old Ruins", ""), ({"1": {"house_model": HALL}}, "A Field", "")):
            with self.subTest(name=name, asked=bool(hand)):
                index = self.under(town(2, hand=hand, names={"1": name}))
                self.assertEqual((index.housed("1"), index.key_of("1")), (bool(key), key))
                self.assertEqual((index.housed("2"), index.key_of("2")), (False, ""))

    def test_a_roofed_ruin_is_a_building_when_a_model_is_asked_for_it(self):
        for hand, key in (({"2": {"house_model": HALL}}, "1"), ({}, "")):
            with self.subTest(asked=bool(hand)):
                index = self.under(town(3, hand=hand, names={"1": "A Ruined Kitchen"}), "1", "2")
                self.assertTrue(index.housed("1") and index.housed("2"))
                self.assertEqual([index.key_of(rid) for rid in ("1", "2", "3")], [key, key, ""])

    def test_a_roofed_house_that_is_no_ruin_is_a_building_whoever_asks(self):
        index = self.under(town(3, names={"1": "A Kitchen"}), "1", "2")
        self.assertEqual([index.key_of(rid) for rid in ("1", "2", "3")], ["1", "1", ""])

    def test_a_web_tunnel_up_a_tree_is_no_building_and_a_home_a_person_names_there_is(self):
        for said, key in (({}, ""), ({"building": True}, "1")):
            with self.subTest(said=said):
                step = town(2, hand={"1": {"sky": "roofed", "up_a_tree": True, **said}}, names={"1": "Dark-grey Tunnels"})
                step.catalogue.rooms["1"]["fields"]["terrain"] = ["TUNNEL"]
                self.assertEqual(self.index(step).key_of("1"), key)

    def test_a_room_the_cave_shell_hollows_is_no_building_and_one_a_person_calls_a_building_is(self):
        for said, shelled, keys in (({}, (), ["1", "1"]), ({}, ("1",), ["", "2"]), ({}, ("1", "2"), ["", ""]), ({"building": True}, ("1", "2"), ["1", "1"])):
            with self.subTest(said=said, shelled=shelled):
                step = town(2, hand={rid: {"sky": "roofed", **said} for rid in ("1", "2")})
                index = self.index(step, shelled)
                self.assertEqual([index.key_of(rid) for rid in ("1", "2")], keys)

    def test_a_cellar_cave_on_the_ground_is_asked_as_before(self):
        step = town(2, hand={"1": {"sky": "underground"}}, names={"1": "A Cave under the House"})
        step.catalogue.rooms["1"]["fields"]["terrain"] = ["CAVERN"]
        with mock.patch.object(map_buildings.MapBuildings, "encloses", return_value=True):
            self.assertTrue(self.index(step).housed("1"))


class TheRoomsUnderAModel(Made):
    def test_every_room_of_every_house_is_under_its_houses_model(self):
        step = town(5, hand={"1": {"house_model": HALL}, "4": {"house_model": BARN}})
        stood(step, ["1", "2"], "1")
        stood(step, ["4"], "4")
        self.assertEqual(houses.models(houses.records(step)), {"1": HALL, "2": HALL, "4": BARN})

    def test_the_rooms_of_a_model_the_layout_keeps_inside_are_listed_and_no_other(self):
        step = town(5, hand={"1": {"house_model": HALL}, "4": {"house_model": BARN}})
        stood(step, ["1", "2"], "1")
        stood(step, ["4"], "4")
        for rid in ("1", "2", "5"):
            piece(step, rid).update(keeps_inside=True)
        self.assertEqual(houses.models_inside(houses.parts(step), houses.models(houses.records(step))), ["1", "2"])

    def test_no_house_no_rooms(self):
        step = town(2)
        piece(step, "1").update(keeps_inside=True)
        self.assertEqual(houses.models([]), {})
        self.assertEqual(houses.models_inside(houses.parts(step), {}), [])


class AModelOffersADoorwayOnEveryExit(Made):
    def house(self, model, front, hand=False):
        step = town(3, hand={"2": {"house_model": model, "house_model_by_hand": hand}})
        stood(step, ["2"], "2", front)
        return step

    def test_a_model_with_a_doorway_on_every_side_its_house_has_an_exit_stands_as_asked(self):
        front = {"room": "2", "dir": "east", "to": "3", "door": True}
        self.assertEqual(door_models.standing(self.house(THROUGH, front), "2"), {"model": THROUGH, "front": front, "by": "asked"})

    def test_a_model_short_of_a_doorway_gives_way_to_one_of_its_family_that_has_them(self):
        front = {"room": "2", "dir": "east", "to": "3", "door": True}
        found = door_models.standing(self.house(ONE_DOOR, front), "2")
        self.assertEqual((found["model"], found["front"], found["by"]), (THROUGH, front, "family"))

    def test_roof_and_edges_choose_the_same_short_through_model(self):
        front = {"room": "2", "dir": "east", "to": "3", "door": True}
        plan = {"rooms": ["2"], "front": [(0, 0, 0), 2, "3", True, "2"]}
        tall = {"path": "res://made-up/cabin_d.glb", "entrance": {"looks": ["cabin"], "storeys": 2}}
        with mock.patch.dict(POOL, {"cabin_d": tall}):
            step = self.house(ONE_DOOR, front)
            roof = map_buildings.house_record(step, plan, [plan["front"]])
            self.assertEqual(roof["model"], THROUGH)
            self.assertEqual(roof["front"], plan["front"])
            self.assertEqual(door_models.standing(step, "2")["model"], THROUGH)
            with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]):
                built = map_buildings.house_record(step, plan, [plan["front"]])
                self.assertEqual(built["model"], door_models.standing(step, "2")["model"])
                self.assertEqual((built["front"], built["masonry_foundation"]), (plan["front"], True))
                self.assertTrue(built["model"].startswith(kit_house.FOLDER))

    def test_turned_roof_uses_the_exposed_cell_of_the_selected_exit(self):
        plan = {"rooms": ["2"], "front": [(4, 0, 0), 2, "3", True, "2"]}
        west = [(1, 0, 0), 0, "1", False, "2"]
        step = town(2, hand={"2": {"house_model": ONE_DOOR}})
        stood(step, ["2"], "2", map_buildings.house_front_of(plan))
        roof = map_buildings.house_record(step, plan, [plan["front"], west])
        self.assertEqual(roof["front"], west)
        self.assertEqual(map_buildings.house_front_of(roof), door_models.standing(step, "2")["front"])

    def test_a_house_no_model_of_its_family_fits_is_built_of_its_kit(self):
        front = {"room": "2", "dir": "east", "to": "3", "door": True}
        step = self.house(ONE_DOOR, front)
        with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]):
            found = door_models.standing(step, "2")
            self.assertEqual((found["front"], found["by"]), (front, "kit"))
            design = kit_house.Design.read(os.path.basename(found["model"]).removesuffix(".json"))
            self.assertEqual((design.kind, design.cells), ("cabin", {(0, 0): ("front", "back")}))
            self.assertEqual(houses.records(step)[0]["model"], found["model"])

    def test_a_house_no_model_fits_asks_for_its_plot_before_a_kit_house_is_fitted_into_its_room(self):
        step = self.house(ONE_DOOR, {"room": "2", "dir": "east", "to": "3", "door": True})
        with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]):
            for footing, model, by in ((plot_house.PLOT, False, "plot"), (plot_house.FITTED, True, "kit"), ("", True, "kit")):
                with mock.patch.object(door_models.plot_house, "asked", return_value={"footing": footing} if footing else {}):
                    found = door_models.standing(step, "2")
                    self.assertEqual((bool(found["model"]), found["by"]), (model, by), footing)
        with mock.patch.object(door_models.plot_house, "asked", return_value={"footing": plot_house.PLOT}):
            self.assertEqual(door_models.standing(self.house(THROUGH, {"room": "2", "dir": "east", "to": "3", "door": True}), "2")["model"], THROUGH)

    def test_a_look_with_no_kit_house_is_refused(self):
        step = self.house("res://made-up/mill_a.glb", {"room": "2", "dir": "east", "to": "3", "door": True})
        with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]):
            self.assertEqual(door_models.standing(step, "2")["model"], "")
            self.assertEqual(houses.records(step), [])

    def test_a_design_nobody_built_stops_the_step_and_says_how_to_build_it(self):
        step = self.house(ONE_DOOR, {"room": "2", "dir": "east", "to": "3", "door": True})
        with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]), \
                mock.patch.object(door_models.model_doors, "standing_house", return_value={}), \
                self.assertRaisesRegex(kit_house.NotBuilt, "plain_houses.py cabin-"):
            door_models.standing(step, "2")

    def test_a_way_of_an_upper_storey_asks_for_no_doorway(self):
        step = town(3, hand={"2": {"house_model": ONE_DOOR}})
        stood(step, ["2", "3"], "2", {"room": "2", "dir": "west", "to": "1", "door": True})
        step.catalogue.rooms["3"]["exits"]["north"] = way(["1"])
        with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]), \
                mock.patch.object(step.layout, "authored_storey", lambda rid: int(rid == "3")):
            self.assertEqual(door_models.standing(step, "2")["model"], ONE_DOOR)

    def test_the_ground_storey_is_the_one_with_the_ways_out_and_not_a_cellar(self):
        front = {"room": "2", "dir": "west", "to": "1", "door": True}
        for cellar_way, sky in (({}, "FIELD"), ({"south": way(["4"])}, "INDOORS"), ({"south": way(["4"])}, "CAVERN")):
            with self.subTest(cellar_way=bool(cellar_way), sky=sky):
                step = town(4, hand={"2": {"house_model": ONE_DOOR}})
                step.catalogue.rooms["3"]["exits"] = {"up": way(["2"]), **cellar_way}
                step.catalogue.rooms["2"]["exits"]["north"] = way(["1"])
                step.catalogue.rooms["4"]["fields"]["terrain"] = [sky]
                stood(step, ["2", "3"], "2", front)
                with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]), \
                        mock.patch.object(step.layout, "authored_storey", lambda rid: -int(rid == "3")):
                    ways = kit_house.exit_ways(step, ["2", "3"])
                    self.assertEqual(kit_house.ground_rooms(step, ["2", "3"], ways), ["2"])
                    found = door_models.standing(step, "2")
                    self.assertEqual(found["by"], "kit")
                    self.assertEqual(sorted(kit_house.Design.read(os.path.basename(found["model"]).removesuffix(".json")).cells), [(0, 0)])

    def test_a_model_is_turned_to_the_exit_before_another_is_taken(self):
        step = town(2, hand={"2": {"house_model": ONE_DOOR}})
        stood(step, ["2"], "2", {"room": "2", "dir": "north", "to": "", "door": False})
        with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]):
            found = door_models.standing(step, "2")
        self.assertEqual((found["model"], found["front"]["dir"], found["front"]["to"], found["by"]), (ONE_DOOR, "west", "1", "asked turned"))

    def test_a_hands_model_stands_whatever_its_doorways(self):
        front = {"room": "2", "dir": "east", "to": "3", "door": True}
        self.assertEqual(door_models.standing(self.house(ONE_DOOR, front, hand=True), "2")["by"], "hand")

    def test_the_ways_between_a_houses_own_rooms_ask_for_no_doorway(self):
        step = town(3, hand={"2": {"house_model": ONE_DOOR}})
        stood(step, ["2", "3"], "2", {"room": "2", "dir": "west", "to": "1", "door": True})
        self.assertEqual(door_models.standing(step, "2")["model"], ONE_DOOR)

    def test_a_way_into_another_building_of_an_instance_asks_for_no_doorway_when_nothing_has_them_all(self):
        front = {"room": "2", "dir": "west", "to": "1", "door": True}
        for space, terrain, model in (("space:made-up", "INDOORS", MILL), ("space:made-up", "FIELD", ""), (map_buildings.ml.WORLD, "INDOORS", "")):
            with self.subTest(space=space, terrain=terrain):
                step = town(3, hand={"2": {"house_model": MILL}})
                stood(step, ["2"], "2", front)
                step.catalogue.rooms["3"]["fields"]["terrain"] = [terrain]
                for rid in ("2", "3"):
                    piece(step, rid)["space"] = space
                with mock.patch.object(door_models.model_doors, "doorways", return_value=["front"]):
                    self.assertEqual(door_models.standing(step, "2")["model"], model)


if __name__ == "__main__":
    unittest.main()


class TakenOffModels(Made):
    def taken_off_house(self, **said):
        step = town(2, hand={"1": {"house_model": HALL}})
        stood(step, ["1"], "1", FRONT)
        piece(step, "1").update(said)
        return step

    def test_every_bordered_face_of_a_room_whose_model_is_taken_off_is_a_built_wall(self):
        step = self.taken_off_house()
        for kind in ("stone", "rock"):
            with mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": kind, "town_side": True}):
                faces = [kit_face.stated(step, "1", side) for side in range(4)]
            self.assertTrue(all(f.get("built") and f.get("cause") == "building" and "town" not in f for f in faces), (kind, faces))

    def test_a_model_kept_inside_is_not_taken_off_and_its_rooms_are_the_tables_models_inside(self):
        step = self.taken_off_house(keeps_inside=True)
        self.assertFalse(kit_face.taken_off(step, "1"))
        parts = houses.parts(step)
        self.assertEqual(houses.models_inside(parts, houses.models(houses.joined(parts))), ["1"])

    def test_a_house_with_no_model_is_not_taken_off(self):
        step = town(2)
        stood(step, ["1"], "1", FRONT)
        self.assertFalse(kit_face.taken_off(step, "1"))

    def test_a_house_with_no_key_and_a_standing_model_is_taken_off_as_the_table_lists_it(self):
        step = town(2, hand={"1": {"house_model": HALL}})
        stood(step, ["1"], "", FRONT)
        self.assertEqual(houses.models(houses.records(step)), {"1": HALL})
        self.assertTrue(kit_face.taken_off(step, "1"))

    def test_a_side_with_no_border_of_a_room_whose_model_is_taken_off_is_a_wall_only_round_its_exit(self):
        step = self.taken_off_house()
        with mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "none"}):
            faces = {SIDE: kit_face.stated(step, "1", n) for n, SIDE in enumerate(kit_face.SIDES)}
        self.assertTrue(faces["east"].get("built"), faces)
        self.assertEqual([faces[s] for s in ("north", "south", "west")], [{}, {}, {}])

    def test_a_den_under_a_taken_off_model_is_walled_where_it_is_bordered_and_a_den_with_no_model_never(self):
        step = self.taken_off_house(family="den")
        bare = town(2)
        piece(bare, "1").update(family="den")
        with mock.patch.object(kit_face.boundary, "boundary", return_value={"kind": "stone"}):
            self.assertTrue(all(kit_face.stated(step, "1", side).get("built") for side in range(4)))
            self.assertEqual([kit_face.stated(bare, "1", side) for side in range(4)], [{}, {}, {}, {}])


SHELL = "res://made-up/inn.glb"


def miniature(step, front, rooms, model=SHELL, display="miniature", side="east", space="space:inn"):
    for rid in rooms:
        piece(step, rid).update(space=space, own_space={"space": space, "display": display, "front": front, "members": list(rooms)})
    piece(step, front)["portals"] = [{"by": "front", "dir": side, "space": space, "model": model, "look": "window"}]


class ABuiltHouseIsNoHole(Made):
    def smial(self, model="", said="A table and four chairs.", rooms=1, name=""):
        step = town(rooms, hand={"1": {"house_model": model}} if model else None, said={"1": said}, names={"1": name} if name else None)
        with mock.patch.object(map_buildings.presentation, "region_around", return_value="shire"):
            return map_buildings.presentation.is_smial(step, [str(n) for n in range(1, rooms + 1)])

    def test_a_shire_home_of_no_telling_word_is_a_hole_until_a_house_plan_is_named_for_it(self):
        self.assertTrue(self.smial())
        self.assertTrue(self.smial(model=HALL))
        for folder in door_models.model_doors.PLANS:
            with self.subTest(folder=folder):
                self.assertFalse(self.smial(model=folder + "cottage.json"))
                self.assertFalse(self.smial(model=folder + "cottage.json", rooms=3))

    def test_a_kennel_is_no_hole(self):
        for said in ("This building is simply a big doghouse.", "The dog house smells.", "A row of kennels."):
            with self.subTest(said=said):
                self.assertFalse(self.smial(said=said))

    def test_round_doors_alone_make_no_hole_of_a_house_called_an_inn(self):
        said = "Two rows of round doors stretch off."
        self.assertTrue(self.smial(said=said))
        self.assertFalse(self.smial(said=said, name="The Inn's Rooms"))
        for dug in ("A hobbit hole.", "A smial.", "It is dug into the hill."):
            with self.subTest(dug=dug):
                self.assertTrue(self.smial(said=f"{said} {dug}", name="The Inn's Rooms"))

    def test_words_that_say_a_hole_hold_against_a_named_plan(self):
        self.assertTrue(self.smial(model=door_models.model_doors.HOBBIT + "cottage.json", said="A hobbit hole dug into the hill."))


class ShellOfAMiniature(unittest.TestCase):
    def test_every_room_of_a_miniature_with_a_model_is_under_its_shell(self):
        step = town(4)
        miniature(step, "1", ["2", "3"])
        found = {rid: houses.miniature_shell(step, rid) for rid in ("1", "2", "3", "4")}
        self.assertEqual(found["2"], {"space": "space:inn", "model": SHELL})
        self.assertEqual(found["3"], found["2"])
        self.assertEqual((found["1"], found["4"]), ({}, {}))
        self.assertEqual(houses.shells(found), {"space:inn": {"model": SHELL, "rooms": ["2", "3"]}})

    def test_a_miniature_without_a_model_of_its_own_has_no_shell(self):
        for model, display, side in (("", "miniature", "east"), (MODEL_BUILT, "miniature", "east"), (SHELL, "portal", "east"), (SHELL, "miniature", "up")):
            step = town(3)
            miniature(step, "1", ["2"], model=model, display=display, side=side)
            self.assertEqual(houses.miniature_shell(step, "2"), {}, (model, display, side))

    def test_a_miniature_shell_carries_its_placement_fields(self):
        step = town(3)
        miniature(step, "1", ["2", "3"])
        piece(step, "1")["portals"][0]["into"] = {"at": [10.5, -4.5], "fit": [32.0, 32.0], "facing": 180.0,
                                                   "model_height": 24.0, "model_shift": [4.0, 0.0]}
        found = {rid: houses.miniature_shell(step, rid) for rid in ("2", "3")}
        self.assertEqual(houses.shells(found), {
            "space:inn": {"model": SHELL, "rooms": ["2", "3"], "at": [10.5, -4.5], "fit": [32.0, 32.0],
                          "facing": 180.0, "model_height": 24.0, "model_shift": [4.0, 0.0]},
        })
