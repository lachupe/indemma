"""A height window's problem (bake/land/solve_prepare.py) is all its solve (bake/land/window_solve.py) takes: solved from the cut problem a window
gives what it gives from the whole map, the solve opens no file, asks no store and runs nothing that prepares, it leaves the problem as it was, and
a room the problem does not hold stops it."""
import copy
import dataclasses
import json
import os
import pickle
import sys
import tempfile
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, TESTS)
sys.path.insert(0, ROOT)

import test_warm_read_back as warm  # noqa: E402

from bake.inputs.way_in import way_in_of  # noqa: E402
from bake.land import landform_field, solve_prepare, solve_regions, story, window_pieces, window_solve  # noqa: E402
from bake.land.held import Asked, Growing, Held, NotHeld  # noqa: E402
from bake.land.knowledge import LAYER_DEFAULTS  # noqa: E402
from bake.land.land_lay import prior_at  # noqa: E402
from bake.land.readings import readings_settings  # noqa: E402
from bake.land.room_heights import occupied_cells  # noqa: E402
from bake.shared import code_ran, native, reads, snapshots, solver, stage_clocks  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from bake.side_plan import side_hand  # noqa: E402
from bake.sockets import gem_nodes  # noqa: E402

WIDE, DEEP, EDGE = 16, 5, 8


def said(value):
    if isinstance(value, Asked):
        return ["asked", sorted(repr([said(k), said(v)]) for k, v in value.entries())]
    if isinstance(value, dict):
        return ["dict", [[said(k), said(v)] for k, v in value.items()]]
    if isinstance(value, (set, frozenset)):
        return ["set", sorted(repr(said(v)) for v in value)]
    if isinstance(value, (list, tuple)):
        return ["list", [said(v) for v in value]]
    if dataclasses.is_dataclass(value):
        return [[field.name, said(getattr(value, field.name))] for field in dataclasses.fields(value)]
    return value.hex() if isinstance(value, float) else repr(value)


class Everywhere:
    def __init__(self, prior_of):
        self.prior_of = prior_of

    def __getitem__(self, place):
        return self.prior_of(*place)


def uncut(rooms, begun, heights, prior_of, shifts, face_lines, cliffs):
    stood = frozenset(begun.solve_body - begun.solve_out)
    ids = [i for i, room in rooms.items() if i in stood and room["z"] == 0]
    return window_solve.Problem(
        rooms=rooms, stood=stood, body=stood.difference(begun.beds), heights=heights, prior=Everywhere(prior_of),
        occupied=occupied_cells(rooms, begun.layer["absent"]), seen=gem_nodes.seen_table(rooms, ids, begun.stand_in), way_in=begun.way_in,
        layer=begun.layer, readings=begun.readings, land=begun.land, faces_across=side_hand.faces_across(face_lines, rooms, set(ids)),
        story=begun.story, spaces=begun.spaces, shifts=shifts, sea_cliffs=frozenset(cliffs), sea_level=float(heights["height_curve"][0][1]))


def with_the_map_beside(payload, beside):
    payload["rh_height"].update(beside.prior)
    payload["height"].update(solver.on_grid(dict(beside.prior)))
    return payload


def comparable(payload):
    payload = copy.deepcopy(payload)
    forms = payload["solve"].pop("landform")
    payload["solve"]["hills"].pop("rooms")
    solved = payload["neighbours"].keys()
    return said([payload, {i: form for i, form in forms.items() if i in solved}])


def asks_no_store(*_args, **_kwargs):
    raise AssertionError("a window's solve asked the store")


def solved_and_watched(problem):
    native.story_sweeps()
    with (reads.recording() as made, code_ran.step("window solve") as ran, mock.patch.object(Store, "__init__", asks_no_store)):
        payload = window_solve.solve(problem)
    return payload, made.rows(), sorted(os.path.relpath(path, os.path.realpath(ROOT)) for path in ran.files)


def at(x, y):
    return str(100 * (y + 1) + x + 1)


CHASM, UNDER = at(1, 3), at(2, 3)
FALLS = [(at(4, 1), at(4, 2), 9.0, "LM.1"), (at(EDGE - 1, 1), at(EDGE, 1), 9.0, "LM.2")]
LIFTED = {"rooms": {"mume:" + at(4, 0): {"elevation": 9.0, "curated": True, "note": "test"}}}


def made_up_map():
    """A grid of WIDE x DEEP rooms: a river east along the middle row, a tunnel over the window's edge, room 950 of a space north of the top row, and
    CHASM, a fall cell with one room beside it that does not step in: the floor below it."""
    ways = (("east", (1, 0)), ("west", (-1, 0)), ("north", (0, 1)), ("south", (0, -1)))
    rooms = {}
    for y in range(DEEP):
        for x in range(WIDE):
            terrain = "WATER" if y == 2 else "TUNNEL" if y == 3 and x in (EDGE - 1, EDGE) else "HILLS" if y == 4 else "FIELD"
            exits = [(way, [at(x + dx, y + dy)], ["EXIT", "FLOW"] if y == 2 and way == "east" else ["EXIT"])
                     for way, (dx, dy) in ways if 0 <= x + dx < WIDE and 0 <= y + dy < DEEP]
            rooms[at(x, y)] = {"name": "River" if y == 2 else "Ground", "server": "", "terrain": terrain, "x": x, "y": y, "z": 0, "area": "",
                               "exits": exits, "desc": "The path climbs steeply to the east." if (x + y) % 5 == 0 else ""}
    rooms["950"] = {"name": "Cave", "server": "", "terrain": "TUNNEL", "x": 3, "y": DEEP, "z": 0, "area": "", "desc": "",
                    "exits": [("south", [at(3, 4)], ["EXIT"])]}
    rooms[at(3, 4)]["exits"].append(("north", ["950"], ["EXIT"]))
    rooms[at(1, 0)]["exits"].append(("up", [at(4, 0)], ["EXIT"]))
    rooms[UNDER]["exits"] = [row for row in rooms[UNDER]["exits"] if CHASM not in row[1]]
    return rooms


def fact(name, kind, a, b, value, **more):
    return dict({"id": name, "kind": kind, "a": a, "b": b, "value": value, "sigma": 0.8}, **more)


def relief_area(name, mask, heights, ring):
    relief = {"heights": heights, "ring": ring, "with": {}, "climbs": set(), "cues": [], "frame": {}, "file": "made up", "sha1": name, "schema": 1}
    return {"name": name, "kind": "surface", "draft": False, "mask": mask, "facts": [], "pins": {}, "veto": set(), "relief": relief,
            "settings": dict(LAYER_DEFAULTS, prior="relief")}


def made_up_layer(rooms):
    peak = fact("rd:1", "peak", at(5, 1), None, 0.0, source="room_desc", rank=6)
    rises = [fact("xd:1", "rise", at(6, 1), at(7, 1), 1.5, source="exit_desc", rank=3), fact("xd:2", "rise", at(9, 1), at(10, 1), 1.0, source="exit_desc", rank=3)]
    near = {"name": "near", "kind": "surface", "draft": False, "mask": {at(x, y) for x in range(5, 11) for y in (0, 1)}, "facts": [peak, *rises],
            "pins": {}, "veto": set(), "settings": dict(LAYER_DEFAULTS, climbs=[{"rooms": [at(14, 1), at(15, 1)], "limit": 5.0}],
                                                       drops=[{"room": at(13, 1), "side": "south", "depth": 4.0}])}
    far = {"name": "far", "kind": "surface", "draft": True, "mask": {at(x, 4) for x in range(12, WIDE)}, "facts": [], "pins": {}, "veto": {"xd:9"},
           "settings": dict(LAYER_DEFAULTS, drops=[{"room": at(EDGE, 1), "side": "west", "depth": 6.0}])}
    read = relief_area("read", {at(0, 1), at(1, 1), at(2, 1)}, {at(0, 1): 15.0, at(1, 1): 16.0}, {at(0, 0): 14.0})
    ring = relief_area("ring", {at(9, 3), at(10, 3)}, {at(9, 3): 20.0, at(10, 3): 21.0}, {at(6, 3): 19.0})
    surface = [near, far, read, ring]
    return {"areas": surface, "surface": surface, "absent": set(), "key_of": {i: "mume:" + i for i in rooms}, "report": {}}


def made_up_readings():
    said_so = {"basis": "stated", "rise": None, "from": ""}
    facts = [fact("a", "rise", at(2, 1), at(3, 1), 2.0, **said_so), fact("b", "rise", at(12, 1), at(13, 1), 2.0, **said_so),
             fact("c", "rise", at(4, 1), at(4, 0), 1.0, **said_so), fact("d", "rise", at(9, 0), at(11, 0), 1.0, **said_so),
             fact("e", "rise", at(EDGE - 1, 0), at(EDGE, 0), 1.0, **said_so)]
    return {"settings": readings_settings({"readings": {"mode": "soft"}}), "facts": facts, "veto": {"c"}, "report": {"file": "made up", "facts": 5}}


def made_up_land():
    def side(across):
        return {"edge": "face", "nb": across}
    rows = {at(x, 4): {"edges": {"s": side(at(x, 3))}} for x in (1, 2, 12, 13)}
    rows[at(2, 4)]["summit_sides"] = {at(2, 3): "below", at(1, 4): "below"}
    rows[at(EDGE - 1, 4)] = {"edges": {}, "summit_sides": {at(EDGE - 1, 3): "below"}}
    rows[at(EDGE, 4)] = {"edges": {}, "summit_sides": {at(EDGE - 1, 4): "level", at(EDGE + 1, 4): "level"}}
    rows[at(EDGE + 1, 4)] = {"edges": {}}
    hills = [{"members": [at(1, 4), at(2, 4)], "summits": [at(2, 4)]}, {"members": [at(EDGE - 1, 4), at(EDGE, 4)], "summits": [at(EDGE - 1, 4)]},
             {"members": [at(12, 4), at(13, 4)], "summits": [at(12, 4)]}]
    canyons = [{"members": [at(14, 0)], "rooms": {at(14, 0): {"depth": 3.0, "walls": {"n": "wall"}}}},
               {"members": [at(2, 0)], "rooms": {at(2, 0): {"depth": 2.0, "walls": {"s": "wall"}}}}]
    return landform_field.from_docs({"hill": hills, "trench": canyons}, {"rooms": rows})


def statement(name, kind, *rooms, **more):
    return dict({"id": name, "kind": kind, "rooms": list(rooms), "reason": "test", "author": "test", "made": "2026-12-22"}, **more)


SILENT = {"id": "HQ.1", "rooms": [at(5, 4)], "reason": "test", "author": "test", "made": "2026-12-22", "undo": "drop it"}


class MadeUp:
    """The window of the rooms west of EDGE on made_up_map(), begun as solve_prepare.begin() begins one."""

    def __init__(self, change=None):
        self.rooms = made_up_map()
        if change is not None:
            change(self.rooms)
        with open(os.path.join(ROOT, "tests", "fixtures", "bake_recipe.json"), encoding="utf-8") as handle:
            self.heights = dict(json.load(handle)["heights"], silent=[SILENT])
        spaces = {"space:cave": {"front": at(3, 4), "rooms": {"950"}, "stands_front": True}, "space:far": {"front": at(15, 4), "rooms": set()}}
        body, way_in, stand_in = {i for i, room in self.rooms.items() if room["x"] < EDGE}, way_in_of(spaces), gem_nodes.StandIn({})
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "heights_hand.json")
            with open(path, "w", encoding="utf-8") as handle:
                json.dump({"statements": [statement("HS.1", "above", at(5, 3), at(5, 4), by_at_least=2.0, by_at_most=3.0),
                                          statement("HS.2", "level", at(6, 0), at(6, 1), anchor=at(6, 0)),
                                          statement("HS.3", "above", at(0, 0), at(15, 0), by_at_least=2.0),
                                          statement("HS.4", "above", at(12, 0), at(13, 0), by_at_least=2.0)]}, handle)
            with open(os.path.join(folder, "readings.json"), "w", encoding="utf-8") as handle:
                json.dump(LIFTED, handle)
            begun = story.story_begin(self.rooms, body, {"950"}, path, folder, {"mume:" + i: i for i in self.rooms}, fall_cells=[CHASM],
                                      water_falls=FALLS, stand_in=stand_in, way_in=way_in)
        begun["settle_floors"] = {at(4, 3), at(14, 3)}
        self.begun = solve_prepare.Begun(
            layer=made_up_layer(self.rooms), in_spaces={"950"}, house_rooms=set(), spaces=spaces, solve_out={"950"}, way_in=way_in, beds={},
            stand_in=stand_in, solve_body=body, story=begun, readings=made_up_readings(), land=made_up_land())
        self.rest = ({at(1, 1): 0.5, at(14, 1): 2.0}, [(at(6, 4), "north", "down", 3.0, "FL.1")], {(at(0, 1), "west"), (at(15, 0), "north")})

    @staticmethod
    def prior_of(x, y):
        return 12.0 + 1.3 * ((3 * x + 5 * y) % 7) + 0.4 * x

    def cut(self):
        return solve_prepare.cut(self.rooms, self.begun, self.heights, self.prior_of, *self.rest)

    def whole(self):
        return uncut(self.rooms, self.begun, self.heights, self.prior_of, *self.rest)


class DryBed(unittest.TestCase):
    """A river's dry bed at the map's edge (FIX.1347): the window holds that it is one and the land beside it, so its bed is let down as in the whole map."""

    BED = at(3, 0)

    def test_a_dry_bed_is_let_down_in_the_window_as_in_the_whole_map(self):
        made = MadeUp(lambda rooms: rooms[self.BED].update(dry_ground="bed"))
        problem, beside = made.cut()
        payload = solve_prepare.completed(window_solve.solve(problem), beside)
        self.assertEqual(comparable(payload), comparable(with_the_map_beside(window_solve.solve(made.whole()), beside)))
        plain, _beside = MadeUp().cut()
        self.assertLess(payload["height"][self.BED], window_solve.solve(plain)["height"][self.BED])


class CutFromTheWhole(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.made = MadeUp()
        cls.problem, cls.beside = cls.made.cut()

    def test_the_cut_problem_gives_what_the_whole_map_gives(self):
        whole = with_the_map_beside(window_solve.solve(self.made.whole()), self.beside)
        payload = solve_prepare.completed(window_solve.solve(self.problem), self.beside)
        self.assertEqual(comparable(payload), comparable(whole))

    def heights_without(self, **parts):
        return window_solve.solve(dataclasses.replace(self.problem, **parts))["height"]

    def test_every_kind_of_fact_of_the_made_up_map_decides_a_height(self):
        story_, layer = self.problem.story, self.problem.layer
        height = window_solve.solve(self.problem)["height"]
        self.assertEqual([edge[:2] for edge in story_["water_fall_edges"]], [FALLS[0][:2]])
        self.assertEqual({edge[1] for edge in story_["statement_edges"] if edge[3] == "fall:" + CHASM}, {UNDER})
        self.assertEqual(story_["needs"][(at(4, 0), at(1, 0))]["need"], 9.0)
        parts = {"a waterfall": dict(story_, water_fall_edges=[]),
                 "a chasm": dict(story_, statement_edges=[edge for edge in story_["statement_edges"] if edge[3] != "fall:" + CHASM]),
                 "an elevation": dict(story_, needs={(at(4, 0), at(1, 0)): {"need": 2.0}})}
        for name, part in parts.items():
            self.assertNotEqual(self.heights_without(story=part), height, name)
        for area in ("read", "ring"):
            left = {"surface": [one for one in layer["surface"] if one["name"] != area], "key_of": layer["key_of"]}
            self.assertNotEqual(self.heights_without(layer=left), height, area)

    def test_the_payload_names_the_landform_of_rooms_beyond_the_window(self):
        forms = solve_prepare.completed(window_solve.solve(self.problem), self.beside)["solve"]["landform"]
        self.assertEqual(list(forms), list(landform_field.side_forms(self.made.begun.land)))
        self.assertEqual(forms[at(13, 4)], {"landform": "flank", "hill_lift": 0.0})

    def test_the_problem_holds_its_rooms_and_those_they_lead_to_in_the_maps_order(self):
        rooms, stood = self.problem.rooms, self.problem.stood
        self.assertEqual(list(rooms), [i for i in self.made.rooms if i in set(rooms)])
        reached = {t for i in stood for _way, targets, _flags in self.made.rooms[i]["exits"] for t in targets}
        self.assertLessEqual(stood | reached, rooms.keys())
        self.assertNotIn(at(13, 3), rooms.keys())

    def test_the_solve_reads_nothing_and_runs_nothing_that_prepares(self):
        _payload, read, ran = solved_and_watched(self.problem)
        self.assertEqual(read, [])
        self.assertIn("bake/land/window_solve.py", ran)
        self.assertEqual([path for path in ran if path.startswith(warm.PREPARING)], [])

    def test_a_second_solve_of_the_problem_is_the_first_and_leaves_it_as_it_was(self):
        before = said(self.problem)
        first = said(window_solve.solve(self.problem))
        self.assertEqual(said(window_solve.solve(self.problem)), first)
        self.assertEqual(said(self.problem), before)

    def test_a_problem_sent_to_another_process_is_the_same_problem(self):
        again = pickle.loads(pickle.dumps(self.problem))
        self.assertEqual(said(again), said(self.problem))
        with self.assertRaises(NotHeld):
            again.rooms.get(at(13, 3))

    def test_every_field_of_the_problem_moves_its_own_sum_and_no_other(self):
        before = window_pieces.problem_sums(self.problem)
        for field in dataclasses.fields(self.problem):
            after = window_pieces.problem_sums(dataclasses.replace(self.problem, **{field.name: ["another value"]} if field.name not in window_pieces.BY_PART
                                                                   else {field.name: {"another": "value"}}))
            moved = {name for name in before.keys() | after.keys() if before.get(name) != after.get(name)}
            self.assertIn(field.name, moved)
            self.assertEqual({name.split(".")[0] for name in moved}, {field.name})

    def test_a_moved_part_of_a_field_is_named(self):
        story_ = dict(self.problem.story, unions=[*self.problem.story["unions"], [at(1, 1), at(2, 1)]])
        before, after = (window_pieces.problem_sums(problem) for problem in (self.problem, dataclasses.replace(self.problem, story=story_)))
        self.assertEqual({name for name in before if before[name] != after[name]}, {"story.unions"})

    def test_the_sums_are_taken_before_the_solve_and_stand_after_it(self):
        before = window_pieces.window_sums(self.problem)
        window_pieces.recorded_solve(self.problem, before)
        self.assertEqual(window_pieces.window_sums(self.problem), before)

    def test_a_second_solve_in_the_same_process_names_the_same_code_and_files(self):
        sums = window_pieces.window_sums(self.problem)
        first, second = window_pieces.recorded_solve(self.problem, sums), window_pieces.recorded_solve(self.problem, sums)
        self.assertEqual(first, second)
        code, seen = first.code, first.files
        self.assertEqual([path for path in code if path.startswith(warm.PREPARING)], [])
        self.assertIn("bake/shared/story_sweeps.c" if native.kernel_status("story_sweeps")["kernel"] == "c" else "bake/shared/solver.py", code)
        self.assertTrue(seen)
        self.assertEqual([row[1] for row in seen if not row[1].startswith(warm.WORD_LISTS) and row[1] != warm.RECIPE], [])

    def test_each_adjustment_takes_a_clean_first_solve(self):
        def run(problem, **options):
            return window_pieces.recorded_solve(problem, window_pieces.window_sums(problem), **options)

        captured = run(dataclasses.replace(self.problem, shifts=None), capture=True)
        self.assertEqual(captured[:3], run(dataclasses.replace(self.problem, shifts=None))[:3])
        initial = pickle.loads(pickle.dumps(captured.initial))
        shifted = dataclasses.replace(self.problem, shifts=Asked("floor shifts", {at(4, 0): 2.5}, self.problem.stood))
        self.assertNotEqual(run(shifted).result, captured.result)
        for problem in (self.problem, shifted, self.problem):
            fresh = run(problem)
            with mock.patch.object(window_solve, "room_heights", side_effect=AssertionError("repeated first solve")):
                reused = run(problem, initial=initial, capture=True)
            self.assertTrue(reused.initial_reused)
            self.assertIsNone(reused.initial)
            self.assertEqual(reused[:3], fresh[:3])

    def test_only_shifts_may_change_between_uses(self):
        sums = window_pieces.window_sums(self.problem)
        initial = window_pieces.recorded_solve(self.problem, sums, capture=True).initial
        for name in ("rooms", "story.needs", "kernel", "switches", "python and numpy"):
            stale = initial._replace(sums={**initial.sums, name: "stale"})
            solved = window_pieces.recorded_solve(self.problem, sums, initial=stale)
            self.assertFalse(solved.initial_reused, name)
            self.assertIsNone(solved.initial, name)

    def test_a_field_of_a_room_the_problem_leaves_out_stops_the_solve(self):
        room = self.problem.rooms[at(1, 1)]
        self.assertEqual((room["terrain"], room.get("natural")), ("FIELD", None))
        for ask in (lambda: room["server"], lambda: room.get("server"), lambda: "server" in room, lambda: list(room), lambda: dict(room)):
            with self.assertRaises(NotHeld):
                ask()

    def test_what_the_problem_leaves_out_of_the_land_the_story_and_the_areas_stops_the_solve(self):
        problem = pickle.loads(pickle.dumps(self.problem))
        off = next(area for area in problem.layer["surface"] if area["name"] == "far")
        told = Growing(problem.story)
        told["solved"] = {}
        self.assertEqual(told.get("solved"), {})
        for ask in (lambda: list(problem.land.crests), lambda: problem.land.crests or [], lambda: len(problem.land.saddles), lambda: (problem.land.perches or {}).get("1"),
                    lambda: told.get("storeys"), lambda: told["world"], lambda: "clues" in told, lambda: problem.story["links"][0].get("exit"),
                    lambda: problem.story["needs"][(at(4, 0), at(1, 0))].get("origin"), lambda: problem.story["statements"][0].get("reason"),
                    lambda: problem.spaces["space:cave"].get("rooms"), lambda: problem.layer.get("absent"), lambda: problem.readings.get("orders"),
                    lambda: off.get("relief"), lambda: off["settings"].get("climbs")):
            with self.assertRaises(NotHeld):
                ask()

    def test_only_the_statements_a_solve_reads_are_in_the_problem(self):
        self.assertEqual([row["id"] for row in self.problem.story["statements"]], ["HS.1", "HS.2"])
        whole = dict(self.problem.story, statements=self.made.begun.story["statements"])
        self.assertGreater(len(whole["statements"]), 2)
        self.assertEqual(said(window_solve.solve(dataclasses.replace(self.problem, story=whole))), said(window_solve.solve(self.problem)))

    def test_a_room_left_out_stops_the_solve(self):
        short = Held("rooms", self.made.rooms, self.problem.stood)
        with self.assertRaises(NotHeld):
            window_solve.solve(dataclasses.replace(self.problem, rooms=short))

    def test_a_place_without_a_prior_stops_the_solve(self):
        with self.assertRaises(NotHeld):
            window_solve.solve(dataclasses.replace(self.problem, prior=Held("prior", {}, ())))

    def test_a_room_out_of_reach_changes_nothing_of_the_problem(self):
        def far_away(rooms):
            rooms[at(13, 3)].update(terrain="MOUNTAINS", name="Peak")
            rooms["999"] = dict(rooms[at(13, 3)], x=40, y=40, exits=[])
        problem, beside = MadeUp(far_away).cut()
        self.assertEqual(said(problem), said(self.problem))
        self.assertIn("999", beside.prior)


class HeldKeys(unittest.TestCase):
    def setUp(self):
        self.held = Held("rooms", {"1": "a", "2": "b", "3": "c"}, {"3", "1", "9"})

    def test_it_holds_what_is_in_reach_in_the_sources_order(self):
        self.assertEqual((list(self.held), len(self.held), self.held["1"], self.held.get("3")), (["1", "3"], 2, "a", "c"))

    def test_a_key_in_reach_the_source_lacks_is_absent(self):
        self.assertNotIn("9", self.held)
        self.assertEqual(self.held.get("9", "none"), "none")
        with self.assertRaises(KeyError):
            self.held["9"]

    def test_a_key_left_out_stops_every_question(self):
        for held in (self.held, self.held.copy(), copy.copy(self.held), copy.deepcopy(self.held), pickle.loads(pickle.dumps(self.held))):
            for ask in (lambda h: h["2"], lambda h: h.get("2"), lambda h: h.get("2", 0), lambda h: "2" in h):
                with self.assertRaises(NotHeld):
                    ask(held)

    def test_what_is_asked_by_key_alone_cannot_be_walked(self):
        asked = Asked("prior", {"1": "a", "2": "b"}, {"1", "9"})
        for held in (asked, copy.copy(asked), copy.deepcopy(asked), pickle.loads(pickle.dumps(asked))):
            self.assertEqual((held["1"], held.get("9"), len(held)), ("a", None, 1))
            for walk in (iter, list, sorted, dict, reversed, lambda h: h.keys(), lambda h: h.values(), lambda h: h.items(), lambda h: h.get("2")):
                with self.assertRaises(NotHeld):
                    walk(held)

    def test_it_is_not_to_be_changed(self):
        for change in (lambda h: h.update({"2": 1}), lambda h: h.setdefault("2", 1), lambda h: h.pop("1"), lambda h: h.__setitem__("1", 2)):
            with self.assertRaises(TypeError):
                change(self.held)


def compare(payload, held):
    ctx, body, block, beside = held
    heights, small = ctx.recipe["heights"], snapshots.Pixels(ctx.arda["small"])
    begun = solve_prepare.begin(ctx, solve_regions.window_body(ctx.rooms, body, block), stage_clocks.Laps())
    whole = uncut(ctx.rooms, begun, heights, lambda x, y: prior_at(ctx.grid, small, heights["sea_value"], heights["height_curve"], x, y),
                  ctx.story_shifts, [], set())
    return {"solved": len(payload["neighbours"]), "cut": comparable(solve_prepare.completed(payload, beside)),
            "whole": comparable(with_the_map_beside(window_solve.solve(whole), beside))}


class ThroughTheBake(warm.Fixture, unittest.TestCase):
    """The windows of the made-up map of test_warm_read_back.py, prepared by the bake's own prepare() in the bake's own workers."""

    @classmethod
    def setUpClass(cls):
        cls.start()
        cls.write_map({2: "HILLS", 3: "HILLS", 10: "WATER", 11: "WATER", 30: "TUNNEL", 31: "TUNNEL", 45: "MOUNTAINS"})
        real = solve_prepare.prepare

        def prepare(ctx, body, block):
            clean = copy.copy(ctx)
            clean.rooms = {i: dict(room) for i, room in ctx.rooms.items()}
            problem, beside = real(ctx, body, block)
            return problem, (clean, body, block, beside)
        with mock.patch.object(solve_prepare, "prepare", prepare), mock.patch.object(solve_prepare, "completed", cls.compared()):
            cls.baked = cls.bake()

    @staticmethod
    def compared():
        real = solve_prepare.completed

        def completed(payload, held):
            with mock.patch.object(solve_prepare, "completed", real):
                return compare(payload, held)
        return completed

    def test_every_window_from_its_cut_problem_is_the_one_from_the_whole_map(self):
        for name in warm.PASSES:
            self.assertGreater(len(self.baked[name][1]), 1, name)
            for block, row in self.baked[name][1].items():
                self.assertGreater(row["solved"], 0, (name, block))
                self.assertEqual(row["cut"], row["whole"], (name, block))


if __name__ == "__main__":
    unittest.main()
