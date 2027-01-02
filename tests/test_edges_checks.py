import copy
import json
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import edges_parity  # noqa: E402
from bake.edges import step as edges  # noqa: E402
from bake.edges import checks, kinds, per_room, records as records_mod  # noqa: E402
from bake.shared import gate_tower  # noqa: E402
from tests.test_edges_land_if import MAPS, NOWHERE, ONE_WAY, ROAD, made_up  # noqa: E402

CROSSED = {"1": {"cell": [1, 0, 0], "exits": {"west": "3"}}, "2": {"cell": [0, 0, 0], "exits": {"east": "1"}}, "3": {"cell": [5, 5, 0]}}
STAIR = {"1": {"cell": [0, 0, 0], "exits": {"up": "2"}}, "2": {"cell": [0, 0, 1], "exits": {"down": "1"}}}
OFF_MAP = {"1": {"cell": [0, 0, 0], "exits": {"east": "99"}}}
UNPLACED = {"1": {"cell": [0, 0, 0], "exits": {"unknown": "2", "east": "2"}}, "2": {"cell": [1, 0, 0], "exits": {"west": "1"}}}


def edge(key, **fields):
    made = records_mod.new_edge()
    first, second = key.split("|")
    made["key"] = key
    made["a"], made["dir_a"] = first.rsplit(":", 1)
    if second:
        made["b"], made["dir_b"] = second.rsplit(":", 1)
    made.update(kind=kinds.CLOSED, kind_by="no exit", class_pair="land>/none")
    made.update(fields)
    return made


def way(key, **fields):
    return edge(key, **dict({"exit_a": True, "exit_b": True, "kind": kinds.OPEN, "kind_by": "exit with nothing on the line", "passage": "level"},
                            **fields))


def decided(rooms, elevation=True):
    step = made_up(rooms, elevation)
    held, made, kept, sides = edges.decided(step)
    return step, held, made, kept


def found_on(rooms, change, elevation=True):
    step, held, made, kept = decided(rooms, elevation)
    made = copy.deepcopy(made)
    change({record["key"]: record for record in made}, made)
    return checks.found(step.catalogue, made, kept, held.clashes)


def lines_of(found, words):
    return [line for line in found if words in line]

SMALL = mock.patch.object(per_room.plots, "every_look_worn")


def setUpModule():
    SMALL.start()


def tearDownModule():
    SMALL.stop()


class GateTowers(unittest.TestCase):
    def found(self, lineage="same", rooms=("1",), doorway=None):
        named = mock.Mock(lineage=lambda: lineage, room_of_key=lambda key: "1" if "1" in rooms else "")
        with mock.patch.object(gate_tower, "GATES", {"mume:9": "east"}):
            made = [edge("1:east|2:west"), edge("2:north|")]
            return checks.gate_problems(named, made, [dict(made[0], **({"doorway": doorway} if doorway else {})), made[1]])

    def test_a_named_gate_with_its_tower_is_no_problem(self):
        self.assertEqual(self.found(doorway={"piece": gate_tower.KIND, "holds": "1"}), [])

    def test_the_games_map_without_the_room_or_the_gate_stops_the_bake(self):
        self.assertIn("not on the map", self.found(rooms=())[0])
        self.assertIn("no gate", self.found()[0])
        self.assertIn("no gate", self.found(doorway={"piece": "gate"})[0])

    def test_a_map_of_another_lineage_is_not_asked(self):
        for lineage in ("other", "unchecked"):
            self.assertEqual(self.found(lineage, rooms=()), [])


class CorrectMaps(unittest.TestCase):
    def test_every_made_up_map_passes_every_check(self):
        for name, (rooms, elevation) in dict(MAPS, crossed=(CROSSED, True), stair=(STAIR, True), off=(OFF_MAP, True), unplaced=(UNPLACED, True)).items():
            with self.subTest(name):
                step, held, made, kept = decided(rooms, elevation)
                self.assertEqual(checks.found(step.catalogue, made, kept, held.clashes), [])

    def test_the_run_of_a_correct_map_gives_its_table_and_its_report(self):
        table, report = edges.of_step(made_up(ROAD, True))
        self.assertEqual(report.split("\n")[0], "edges: %d" % len(table["edges"]))


class KindRules(unittest.TestCase):
    def test_a_kind_is_one_of_the_six(self):
        self.assertEqual(checks.of_edge(edge("1:west|", kind="wall")), ["1:west|: kind \"wall\" is none of the kinds"])
        for kind in checks.KINDS:
            self.assertEqual(lines_of(checks.of_edge(edge("1:west|", kind=kind)), "none of the kinds"), [])

    def test_a_key_stands_once(self):
        one = edge("1:west|")
        self.assertEqual(checks.problems([one, copy.deepcopy(one)]), ["1:west|: two edges with one key"])
        self.assertEqual(checks.problems([one, edge("1:north|")]), [])

    def test_a_through_way_is_never_closed(self):
        self.assertIn("1:east|2:west: a through-way is closed", checks.of_edge(way("1:east|2:west", through=True, kind=kinds.CLOSED)))
        self.assertEqual(checks.of_edge(way("1:east|2:west", through=True)), [])

    def test_a_side_a_way_crosses_is_never_closed(self):
        for flags in ({"exit_b": False}, {"exit_a": False}, {}):
            self.assertEqual(checks.of_edge(way("1:east|2:west", kind=kinds.CLOSED, **flags)), ["1:east|2:west: a way crosses the side and it is closed"])
        self.assertEqual(checks.of_edge(edge("1:east|2:west")), [])

    def test_a_side_no_way_crosses_is_no_opening_drawn_or_vertical(self):
        for kind in (kinds.OPENING, kinds.DRAWN, kinds.VERTICAL):
            self.assertEqual(checks.of_edge(edge("1:east|2:west", kind=kind)), ["1:east|2:west: no way crosses the side and it is %s" % kind])
        self.assertEqual(checks.of_edge(edge("1:east|2:west", kind=kinds.DRAWN, portal={"look": "house"})), [])

    def test_a_side_no_way_crosses_is_open_only_by_hand(self):
        self.assertEqual(checks.of_edge(edge("1:east|", kind=kinds.OPEN)), ["1:east|: no way crosses the side and it is open with no hand layer"])
        self.assertEqual(checks.of_edge(edge("1:east|", kind=kinds.OPEN, kind_by="hand layer: border off")), [])

    def test_a_way_up_or_down_is_vertical_or_void(self):
        self.assertEqual(checks.of_edge(way("1:up|2:down", passage="vertical")), ["1:up|2:down: a way up or down is open"])
        for kind in (kinds.VERTICAL, kinds.VOID):
            self.assertEqual(checks.of_edge(way("1:up|2:down", passage="vertical", kind=kind)), [])

    def test_a_way_into_a_space_is_drawn(self):
        key = "1:east|2:west"
        self.assertEqual(checks.of_edge(way(key, passage="into-space", kind=kinds.OPENING)), ["%s: a way into a space is opening, not drawn" % key])
        self.assertEqual(checks.of_edge(way(key, portal={"look": "house"})), ["%s: a way into a space is open, not drawn" % key])
        self.assertEqual(checks.of_edge(way(key, passage="into-space", kind=kinds.DRAWN)), [])
        self.assertEqual(checks.of_edge(way(key, passage="into-space", kind_by="hand layer: border off")), [])
        self.assertEqual(checks.of_edge(way(key, portal={"look": "none"})), [])
        self.assertEqual(checks.of_edge(way("1:up|2:down", passage="vertical", kind=kinds.VERTICAL, portal={"look": "house"})), [])

    def test_an_archway_never_stands_on_open_floor(self):
        key = "1:east|2:west"
        self.assertEqual(checks.of_edge(way(key, doorway_prop={"kind": "archway"})),
                         ["%s: an archway stands on a way that is open floor: no wall for it (FIX.530)" % key])
        self.assertEqual(checks.of_edge(way(key, doorway_prop={"kind": "archway", "dropped": True})), [])
        self.assertEqual(checks.of_edge(way(key, doorway_prop={"kind": "archway"}, door={"leaf": "kit"})), [])
        self.assertEqual(checks.of_edge(way(key, doorway_prop={"kind": "archway"}, kind=kinds.OPENING)), [])
        self.assertEqual(checks.of_edge(way(key, doorway_prop={"kind": "archway"}, passage="water")), [])
        self.assertEqual(checks.of_edge(way(key, doorway_prop={"kind": "archway"}, portal={"look": "none"})), [])

    def test_a_towns_closed_side_is_closed_by_a_face_or_says_why_it_is_open(self):
        said = "a town's side with no way out is closed by nothing and nothing says why (FIX.530)"
        self.assertEqual(checks.of_edge(edge("1:east|", class_pair="city>/none")), ["1:east|: " + said])
        self.assertEqual(checks.of_edge(edge("1:east|2:west", class_pair="land>city/none")), ["1:east|2:west: " + said])
        self.assertEqual(checks.of_edge(edge("1:east|", class_pair="city>/none", closure_a={"kind": "wall"})), [])
        self.assertEqual(checks.of_edge(edge("1:east|", class_pair="city>/none", closure_a={"kind": "none", "open_by": "quay"})), [])
        self.assertEqual(checks.of_edge(edge("1:east|2:west", class_pair="land>city/none", closure_b={"kind": "fence"})), [])
        self.assertEqual(checks.of_edge(edge("1:east|", class_pair="land>/none")), [])
        self.assertEqual(checks.of_edge(way("1:east|2:west", class_pair="city>city/level")), [])

    def test_a_face_across_does_not_count_on_a_one_face_record(self):
        self.assertTrue(checks.town_side_open(edge("1:east|", class_pair="city>/none", closure_b={"kind": "wall"})))


class Sides(unittest.TestCase):
    def test_every_side_of_a_room_is_a_face_of_a_record(self):
        made = [edge("1:west|"), edge("1:north|"), edge("1:east|2:west"), edge("1:south|")]
        self.assertEqual(checks.problems(made, ["1"]), [])
        self.assertEqual(checks.problems(made[:1] + made[2:], ["1"]), ["1:north: a side with no edge"])
        self.assertEqual(checks.problems(made, ["1", "2"]), ["2:north: a side with no edge", "2:east: a side with no edge", "2:south: a side with no edge"])

    def test_a_way_up_is_no_side(self):
        self.assertEqual(checks.problems([edge("1:up|")], ["1"]), ["1:%s: a side with no edge" % side for side in ("west", "north", "east", "south")])

    def test_a_record_dropped_from_a_made_map_leaves_its_sides_bare(self):
        def drop(by_key, made):
            made.remove(by_key["1:west|"])
        self.assertEqual(found_on(ROAD, drop), ["1:west: a side with no edge"])

    def test_only_the_rooms_asked_are_held(self):
        step, held, made, kept = decided(ROAD)
        made = [record for record in made if record["key"] != "2:east|"]
        self.assertEqual(checks.found(step.catalogue, made, kept, [], ["1"]), [])
        self.assertEqual(checks.found(step.catalogue, made, kept, [], ["2"]), ["2:east: a side with no edge"])
        self.assertEqual(checks.found(step.catalogue, [], kept, [], []), [])


class Exits(unittest.TestCase):
    def test_an_exit_is_flagged_on_one_record_naming_its_room(self):
        def unflag(by_key, made):
            by_key["1:east|2:west"]["exit_a"] = False
        self.assertEqual(found_on(ROAD, unflag), ["1:east: an exit to 2 is flagged on 0 records naming it () (FIX.833)"])

    def test_an_exit_flagged_twice_is_named_with_both_records(self):
        def twice(by_key, made):
            made.append(way("1:east|", far="2", exit_b=False, bent=True))
        self.assertEqual(found_on(ROAD, twice), ["1:east: an exit to 2 is flagged on 2 records naming it (1:east|2:west -> 2, 1:east| -> 2) (FIX.833)"])

    def test_a_record_naming_another_room_does_not_flag_it(self):
        def elsewhere(by_key, made):
            record = by_key["1:east|2:west"]
            record.update(b="", dir_b="", exit_b=False, far="7", key="1:east|")
            made.append(way("2:west|", far="1", exit_b=False))
        self.assertEqual(found_on(ROAD, elsewhere), ["1:east: an exit to 2 is flagged on 0 records naming it (1:east| -> 7) (FIX.833)"])

    def test_a_one_way_is_flagged_from_its_own_face_alone(self):
        def turned(by_key, made):
            record = by_key["1:east|2:west"]
            record["exit_a"], record["exit_b"] = False, True
        self.assertEqual(lines_of(found_on(ONE_WAY, turned), "flagged"), ["1:east: an exit to 2 is flagged on 0 records naming it () (FIX.833)"])

    def test_no_closed_record_on_a_face_with_an_exit(self):
        def close(by_key, made):
            made.append(edge("1:east|"))
        self.assertEqual(found_on(ROAD, close), ["1:east: an exit to 2 sits on the closed record 1:east| (FIX.833)"])

    def test_a_closed_way_is_named_by_both_rules(self):
        def close(by_key, made):
            by_key["1:east|2:west"]["kind"] = kinds.CLOSED
        self.assertEqual(found_on(ROAD, close), ["1:east|2:west: a way crosses the side and it is closed",
                                                 "1:east: an exit to 2 sits on the closed record 1:east|2:west (FIX.833)",
                                                 "2:west: an exit to 1 sits on the closed record 1:east|2:west (FIX.833)"])

    def test_a_void_with_an_exit_leads_to_no_room_of_the_map(self):
        def mapped(by_key, made):
            by_key["1:east|"]["unmapped"] = False
        self.assertEqual(found_on(NOWHERE, mapped), ["1:east|: a void with an exit that leads to a room of the map (FIX.833)"])
        self.assertEqual(found_on(NOWHERE, lambda by_key, made: None), [])

    def test_a_void_no_way_leaves_by_is_no_exit_problem(self):
        step, held, made, kept = decided(ROAD)
        self.assertEqual(checks.exit_problems(made + [edge("9:up|", kind=kinds.VOID, passage="vertical")], step.catalogue), [])

    def test_a_way_up_is_held_as_a_side_way_is(self):
        def unflag(by_key, made):
            by_key["1:up|2:down"]["exit_a"] = False
        self.assertEqual(found_on(STAIR, unflag), ["1:up: an exit to 2 is flagged on 0 records naming it () (FIX.833)"])

    def test_an_entry_that_is_no_exit_asks_no_record(self):
        step, held, made, kept = decided(ROAD)
        made = copy.deepcopy(made)
        next(record for record in made if record["key"] == "1:east|2:west")["exit_a"] = False
        self.assertEqual(len(checks.exit_problems(made, step.catalogue)), 1)
        step.catalogue.exits_of("1")["east"]["flags"] = ["DOOR"]
        self.assertEqual(checks.exit_problems(made, step.catalogue), [])

    def test_a_one_face_record_has_one_face(self):
        self.assertEqual(checks.faces_of(way("1:east|", far="2", exit_b=False)), [("1", "east")])
        self.assertEqual(checks.faces_of(way("1:east|2:west")), [("1", "east"), ("2", "west")])

    def test_an_exit_to_a_room_off_the_map_asks_no_record(self):
        def unflag(by_key, made):
            by_key["1:east|"]["exit_a"] = False
        self.assertEqual(lines_of(found_on(OFF_MAP, unflag), "flagged"), [])

    def test_with_no_rooms_named_every_room_of_the_map_is_held(self):
        step, held, made, kept = decided(ROAD)
        made = copy.deepcopy(made)
        next(record for record in made if record["key"] == "1:east|2:west")["exit_b"] = False
        self.assertEqual(checks.exit_problems(made, step.catalogue), ["2:west: an exit to 1 is flagged on 0 records naming it () (FIX.833)"])
        self.assertEqual(checks.exit_problems(made, step.catalogue, ["1"]), [])

    def test_the_far_room_of_a_face(self):
        bent = way("1:east|", far="2", exit_b=False)
        self.assertEqual(checks.far_of(bent, "1"), "2")
        pair = way("1:east|2:west", exit_b=False)
        self.assertEqual((checks.far_of(pair, "1"), checks.far_of(pair, "2"), checks.far_of(pair, "3")), ("2", "", ""))
        self.assertEqual(checks.far_of(way("1:east|2:west", exit_a=False), "2"), "1")


class Clashes(unittest.TestCase):
    def test_a_face_across_held_by_a_record_that_does_not_lead_there_is_a_clash(self):
        held, made = way("1:west|3:east", exit_b=False), way("1:west|2:east", exit_a=False)
        self.assertEqual(checks.clash(held, made, "2", "east"),
                         ["2:east: record() found its face across held by 1:west|3:east, which _pairs() gave to this exit (FIX.833)"])

    def test_no_clash_where_nothing_is_held_or_it_is_the_same_record_or_either_leads_otherwise(self):
        held, made = way("1:west|3:east", exit_b=False), way("1:west|2:east", exit_a=False)
        self.assertEqual(checks.clash(None, made, "2", "east"), [])
        self.assertEqual(checks.clash(way("1:west|2:east", exit_b=False), made, "2", "east"), [])
        self.assertEqual(checks.clash(way("1:west|2:east"), way("2:east|", far="1", exit_b=False), "2", "east"), [])
        self.assertEqual(checks.clash(held, way("1:west|2:east", exit_b=False), "2", "east"), [])

    def test_the_pairing_rule_gives_no_clash_and_a_broken_one_stops_the_step(self):
        step, held, made, kept = decided(CROSSED)
        self.assertEqual(held.clashes, [])
        with mock.patch.object(records_mod.Records, "pairs", lambda self, rid, direction, far: True):
            with self.assertRaises(checks.Problems) as stopped:
                edges.of_step(made_up(CROSSED, True))
        self.assertIn("2:east: record() found its face across held by 1:west|3:east, which _pairs() gave to this exit (FIX.833)", stopped.exception.lines)

    def test_a_one_face_record_holds_no_face_across(self):
        step, held, made, kept = decided(ROAD)
        self.assertIsNone(held.held_across(way("1:east|", far="2", exit_b=False)))
        self.assertEqual(held.held_across(way("1:east|2:west"))["key"], "1:east|2:west")
        self.assertEqual(held.held_across(way("2:west|9:east"))["key"], "1:east|2:west")
        self.assertEqual(held.held_across(way("0:east|1:east"))["key"], "1:east|2:west")
        self.assertIsNone(held.held_across(way("8:west|9:east")))


class Doorways(unittest.TestCase):
    def test_a_doorway_piece_has_its_measured_opening(self):
        said = "1:east|2:west: doorway piece kits/stone/door has no measured opening (data/doorway_openings.json: run tools/doorway_openings.py; FIX.922)"
        for opening in ({}, None, "wide"):
            self.assertEqual(checks.doorway_problems([{"key": "1:east|2:west", "doorway": {"file": "kits/stone/door", "opening": opening}}]), [said])
        self.assertEqual(checks.doorway_problems([{"key": "1:east|2:west", "doorway": {"file": "kits/stone/door"}}]), [said])
        self.assertEqual(checks.doorway_problems([{"key": "1:east|2:west", "doorway": {"file": "kits/stone/door", "opening": {"width": 1.0}}}]), [])

    def test_a_record_with_no_piece_asks_no_opening(self):
        self.assertEqual(checks.doorway_problems([{"key": "1:east|"}, {"key": "2:east|", "doorway": {"file": "", "piece": ""}}, {"key": "3:east|", "doorway": None}]), [])

    def test_a_piece_with_no_opening_stops_the_step(self):
        def bare(step, record):
            record["doorway"] = {"file": "kits/stone/door", "opening": {}}
        with mock.patch("bake.edges.kit_face.annotate", bare):
            with self.assertRaises(checks.Problems) as stopped:
                edges.of_step(made_up(ROAD, True))
        self.assertEqual(len(stopped.exception.lines), 7)


class Stops(unittest.TestCase):
    def test_no_problem_does_not_stop(self):
        checks.stop([])

    def test_any_problem_stops_with_its_count(self):
        with self.assertRaises(checks.Problems) as stopped:
            checks.stop(["a", "b"])
        self.assertEqual(stopped.exception.said(), ["a", "b", "2 problems, nothing written"])
        with self.assertRaises(checks.Problems):
            checks.stop(["a"])

    def test_at_most_forty_lines_are_said_and_all_are_counted(self):
        stopped = checks.Problems(["line %d" % n for n in range(55)])
        self.assertEqual(len(stopped.said()), 41)
        self.assertEqual(stopped.said()[-1], "55 problems, nothing written")
        self.assertEqual(len(stopped.lines), 55)

    def test_a_broken_kind_rule_stops_the_step_and_gives_no_table(self):
        with mock.patch("bake.edges.kinds.kind_from", lambda **given: (kinds.CLOSED, "no exit")):
            with self.assertRaises(checks.Problems) as stopped:
                edges.of_step(made_up(ROAD, True))
        self.assertIn("1:east|2:west: a way crosses the side and it is closed", stopped.exception.lines)

    def test_the_order_is_the_rules_then_the_clashes_then_the_doorways(self):
        step, held, made, kept = decided(ROAD)
        made = copy.deepcopy(made)
        made[0]["kind"] = "wall"
        kept = [{"key": "9:east|", "doorway": {"file": "f"}}]
        found = checks.found(step.catalogue, made, kept, ["a clash"])
        self.assertEqual((found[0].split(": ")[1], found[-2], found[-1].split(": ")[0]), ("kind \"wall\" is none of the kinds", "a clash", "9:east|"))

    def test_a_run_that_decided_no_room_still_holds_clashes_and_doorways(self):
        step, held, made, kept = decided(ROAD)
        self.assertEqual(checks.found(step.catalogue, [edge("1:east|", kind="wall")], [], ["a clash"], []), ["a clash"])

    def test_every_check_names_its_fact_and_the_fact_is_registered(self):
        with open(os.path.join(ROOT, "docs", "contracts", "facts.json"), encoding="utf-8") as handle:
            rows = {row["id"]: row for row in json.load(handle)["rows"]}
        self.assertEqual(set(checks.GUARDS), {"problems", "exit_problems", "clash", "doorway_problems"})
        for name, fact in checks.GUARDS.items():
            self.assertTrue(callable(getattr(checks, name)))
            if fact:
                listed = rows[fact].get("readers", []) + [mirror["file"] for mirror in rows[fact].get("mirrors", [])]
                self.assertIn("bake/edges/checks.py", listed, name)


class Report(unittest.TestCase):
    MADE = [way("1:east|2:west", through=True, kind_by="through-way (R2)"),
            way("2:east|3:west", through=True, door={"leaf": "kit"}, kind=kinds.OPENING, kind_by="door"),
            edge("1:west|"), edge("1:north|", closure_a={"kind": "hedge"}), edge("2:north|4:south", class_pair="land>land/none"),
            edge("3:north|5:south", class_pair="land>land/none", closure_b={"kind": "wall"})]

    def test_the_eight_lines(self):
        self.assertEqual(checks.report(self.MADE, [{"room": "7", "dir": "unknown", "to": ["8", "9"]}, {"room": "8", "dir": "unknown", "to": []}]).split("\n"), [
            "edges: 6",
            "by kind: {\"closed\":4,\"open\":1,\"opening\":1}",
            "by rule: {\"closed / no exit\":4,\"open / through-way (R2)\":1,\"opening / door\":1}",
            "through-ways: 2 (with a door: 1, kept as openings)",
            "T0 (report only): 4 closed edges, 2 read open today (no boundary on either face)",
            "  by class pair: {\"land>/none\":1,\"land>land/none\":1}",
            "  samples: 1:west|, 2:north|4:south",
            "counts.unplaced: 2 exits with no side (direction unknown), listed, not drawn: 7 unknown -> 8,9; 8 unknown -> "])

    def test_a_door_on_a_way_that_is_no_through_way_is_not_counted(self):
        made = [way("1:east|2:west", door={"leaf": "kit"}, kind=kinds.OPENING, kind_by="door")]
        self.assertEqual(checks.report(made).split("\n")[3], "through-ways: 0 (with a door: 0, kept as openings)")

    def test_an_empty_table(self):
        self.assertEqual(checks.report([]).split("\n"), [
            "edges: 0", "by kind: {}", "by rule: {}", "through-ways: 0 (with a door: 0, kept as openings)",
            "T0 (report only): 0 closed edges, 0 read open today (no boundary on either face)", "  by class pair: {}", "  samples: ",
            "counts.unplaced: 0 exits with no side (direction unknown), listed, not drawn: "])

    def test_at_most_twelve_samples_and_every_bare_closed_side_counted(self):
        looks = checks.closed_looks_open([edge("%d:west|" % n) for n in range(20)])
        self.assertEqual((looks["closed"], looks["open_looking"], len(looks["samples"]), looks["samples"][0]), (20, 20, 12, "0:west|"))

    def test_a_side_with_a_boundary_on_one_face_does_not_read_open(self):
        self.assertEqual(checks.closed_looks_open([edge("1:east|2:west", closure_b={"kind": "wall"})])["open_looking"], 0)
        self.assertEqual(checks.closed_looks_open([edge("1:east|", closure_b={"kind": "wall"})])["open_looking"], 1)
        self.assertEqual(checks.closed_looks_open([way("1:east|2:west")])["closed"], 0)

    def test_the_counts_of_a_made_map_add_up(self):
        for name, (rooms, elevation) in dict(MAPS, unplaced=(UNPLACED, True)).items():
            with self.subTest(name):
                table, report = edges.of_step(made_up(rooms, elevation))
                lines = report.split("\n")
                by_kind = json.loads(lines[1].split(": ", 1)[1])
                self.assertEqual(sum(by_kind.values()), len(table["edges"]))
                self.assertEqual(by_kind, table["counts"])
                self.assertEqual(sum(json.loads(lines[2].split(": ", 1)[1]).values()), len(table["edges"]))
                self.assertTrue(lines[4].startswith("T0 (report only): %d closed edges, " % by_kind.get("closed", 0)))
                self.assertTrue(lines[7].startswith("counts.unplaced: %d exits" % len(table["unplaced"])))

    def test_an_exit_with_no_side_is_listed(self):
        table, report = edges.of_step(made_up(UNPLACED, True))
        self.assertEqual(report.split("\n")[7], "counts.unplaced: 1 exits with no side (direction unknown), listed, not drawn: 1 unknown -> 2")

    def test_the_last_line_counts_edges_doors_and_land_askers(self):
        self.assertEqual(checks.summary({"edges": [1, 2, 3], "doors": {"a": 1}, "land_if": {}}), "3 edges, 1 doors, 0 asking the land")


class ReportParity(unittest.TestCase):
    LOG = ["WARNING: something", "edges: 2", "by kind: {}", "by rule: {}", "through-ways: 0 (with a door: 0, kept as openings)",
           "T0 (report only): 0 closed edges, 0 read open today (no boundary on either face)", "  by class pair: {}", "  samples: ",
           "counts.unplaced: 0 exits with no side (direction unknown), listed, not drawn: ",
           "bake_edges: 2 edges, 1 doors, 0 asking the land -> FILE (1.0 s; load 0.1, table 0.1, facts 0.1 (land_if 0.1), checks 0.1)", "ERROR: leaked"]

    def test_the_producers_log_gives_its_report_its_last_line_and_no_problem(self):
        said = edges_parity.said_by_godot(self.LOG)
        self.assertEqual(said, {"report": "\n".join(self.LOG[1:9]), "last": "2 edges, 1 doors, 0 asking the land", "problems": "none"})

    def test_a_stopped_producer_says_its_count_and_no_report(self):
        said = edges_parity.said_by_godot(["ERROR: bake_edges: 1:east|: a through-way is closed", "ERROR: bake_edges: 1 problems, nothing written"])
        self.assertEqual(said, {"report": None, "last": None, "problems": "1 problems, nothing written"})

    def test_equal_words_compare_equal_and_one_other_number_does_not(self):
        said = edges_parity.said_by_godot(self.LOG)
        self.assertEqual({found["state"] for found in edges_parity.compare_said(dict(said), said).values()}, {"EQUAL"})
        ours = dict(said, report=said["report"].replace("edges: 2", "edges: 3"), last="3 edges, 1 doors, 0 asking the land")
        found = edges_parity.compare_said(ours, said)
        self.assertEqual([found[part]["state"] for part in ("said.report", "said.last", "said.problems")], ["DIFFERENT", "DIFFERENT", "EQUAL"])
        self.assertEqual(found["said.report"]["samples"], ["edges: 3 against edges: 2"])

    def test_a_python_stop_the_producer_did_not_make_is_different(self):
        ours = {"report": None, "last": None, "problems": "1 problems, nothing written", "lines": ["x: a through-way is closed", "1 problems, nothing written"]}
        found = edges_parity.compare_said(ours, edges_parity.said_by_godot(self.LOG))
        self.assertEqual({found[part]["state"] for part in found}, {"DIFFERENT"})
        self.assertIn("x: a through-way is closed", found["said.problems"]["samples"])

    def test_the_port_says_what_the_step_says(self):
        with mock.patch.object(edges, "run", lambda map_folder, layout, people: edges.of_step(made_up(ROAD, True))):
            table, said = edges_parity.said_by_python("", {}, {})
        self.assertEqual((said["report"].split("\n")[0], said["last"], said["problems"]), ("edges: 7", "7 edges, 0 doors, 6 asking the land", "none"))
        with mock.patch.object(edges, "run", mock.Mock(side_effect=checks.Problems(["a"]))):
            table, said = edges_parity.said_by_python("", {}, {})
        self.assertEqual((table, said["problems"], said["lines"]), (None, "1 problems, nothing written", ["a", "1 problems, nothing written"]))


if __name__ == "__main__":
    unittest.main()
