import inspect
import os
import sys
import types
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edge_land import answered_edges
from bake.edges import step as edges  # noqa: E402
from bake.edges import land_ask, land_if, records as records_mod, way_sides  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod, reads  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.side_records import boundary, geometry  # noqa: E402
from tests import way_kinds  # noqa: E402

OFFSETS = ((-1, 0), (0, 1), (1, 0), (0, -1))


def made_up(rooms, elevation=False, answers=None):
    made, pieces, at = {}, {}, {}
    for rid, given in rooms.items():
        at[tuple(given["cell"])] = rid
    for rid, given in rooms.items():
        door = given.get("door", "")
        exits = {direction: {"outgoing": [to] if to else [], "flags": ["EXIT", "DOOR"] if door else ["EXIT"], "door_flags": [], "door_name": door}
                 for direction, to in given.get("exits", {}).items()}
        x, y, z = given["cell"]
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": {"terrain": [given.get("terrain", "FIELD")]}, "exits": exits,
                     "coord": (x, y, z), "key": "mm:" + rid}
        pieces[rid] = {"frame": WORLD, "space": WORLD, "cell": [x, y, z], "centre": [x, y], "size": [1.0, 1.0],
                       "beside": [[at[(x + dx, y + dy, z)]] if (x + dx, y + dy, z) in at else [] for dx, dy in OFFSETS],
                       "ways": way_kinds.of_exits(exits)}
        pieces[rid].update(given.get("piece", {}))
    layout = Layout(pieces, True, elevation)
    for rid in rooms:
        pieces[rid]["edge_rooms"] = [[[at[cell]] if cell in at else [] for cell in geometry.edge_cells(layout, rid, side)] for side in range(4)]
    step = edges.Step(Catalogue(made), overlay_mod.Overlay(overlay_mod.empty(), {}), People({}), layout)
    step.land = land_ask.Asked(answers)
    step.prepare()
    return step


def table_of(step):
    held, made, records, sides = edges.decided(step)
    return {"edges": records, "sides": sides, "land_if": edges.asked_land(held, made, records, sides["rows"])}


def on_land(rooms, elevation, answers):
    held, made, records, sides = edges.decided(made_up(rooms, elevation, answers))
    return records, sides["rows"]


def no_land_answers(table):
    return {question: land_ask.no_land(question) for entry in table["land_if"].values() for question in entry["questions"]}


def closure(record):
    return record["closure_a"]


def realised(rooms):
    return {rid: {**given, "piece": {**given.get("piece", {}), "realised": True}} for rid, given in rooms.items()}


FIELD = {"1": {"cell": [0, 0, 0]}}
LAKE = {"1": {"cell": [0, 0, 0], "terrain": "WATER"}}
PEAK = {"1": {"cell": [0, 0, 0], "terrain": "MOUNTAINS"}}
RAISED = {"1": {"cell": [0, 0, 0], "piece": {"raised_face": [True, False, False, False]}}}
ROAD = {"1": {"cell": [0, 0, 0], "exits": {"east": "2"}}, "2": {"cell": [1, 0, 0], "exits": {"west": "1"}}}
ONE_WAY = {"1": {"cell": [0, 0, 0], "exits": {"east": "2"}}, "2": {"cell": [1, 0, 0]}}
NOWHERE = {"1": {"cell": [0, 0, 0], "exits": {"east": ""}}}
CLOSED = {"1": {"cell": [0, 0, 0], "terrain": "MOUNTAINS"}, "2": {"cell": [1, 0, 0], "terrain": "MOUNTAINS"}}
SHORE = {"1": {"cell": [0, 0, 0], "terrain": "WATER", "exits": {"east": "2"}}, "2": {"cell": [1, 0, 0], "exits": {"west": "1"}},
         "3": {"cell": [0, 1, 0], "terrain": "HILLS"}}
HEDGE_DOOR = {"1": {"cell": [0, 0, 0], "exits": {"east": "2"}, "door": "bushes"}, "2": {"cell": [1, 0, 0], "exits": {"west": "1"}, "door": "bushes"}}
TOUCHING = {"1": {"cell": [0, 0, 0], "piece": {"beside": [[], [], ["2", "3"], []]}}, "2": {"cell": [1, 0, 0]},
            "3": {"cell": [1, 1, 0], "piece": {"beside": [["1"], [], [], []]}}}
LAND_RULES = ("boundary", "local_boundary", "side_style", "quay_sides", "edge_styles", "town_fence", "town_wall_kind", "shore_kind",
              "words_over_bar")
MAPS = {"hedge door": (realised(HEDGE_DOOR), True), "touching": (realised(TOUCHING), True), "field": (FIELD, False), "field on relief": (realised(FIELD), True), "field on the ground": (FIELD, True), "lake": (LAKE, False), "lake on relief": (realised(LAKE), True), "peak": (PEAK, False),
        "raised": (realised(RAISED), True), "road": (realised(ROAD), True), "one way": (realised(ONE_WAY), True), "nowhere": (realised(NOWHERE), True), "closed": (CLOSED, False),
        "closed on relief": (realised(CLOSED), True), "shore": (realised(SHORE), True)}


class TheLandsQuestions(unittest.TestCase):
    def setUp(self):
        self.step = made_up(realised(RAISED), True)
        self.land = land_ask.Asked()

    def test_with_nothing_supposed_every_answer_is_no_land(self):
        self.assertEqual(self.land.bank(self.step, "1", 2), "")
        self.assertFalse(self.land.land_at(self.step, "1", 2, (1, 0, 0)))
        self.assertFalse(self.land.sea_at(self.step, "1", 2, (1, 0, 0)))
        self.assertTrue(self.land.face(self.step, "1", 0))
        self.assertFalse(self.land.face(self.step, "1", 1))

    def test_a_question_names_its_kind_room_side_and_place(self):
        self.land.begin()
        self.land.bank(self.step, "1", 2)
        self.land.land_at(self.step, "1", 3, (4, -5, 0))
        self.land.sea_at(self.step, "1", 0, (-1, 0, 0))
        self.land.face(self.step, "1", 0)
        self.land.face(self.step, "1", 1)
        self.assertEqual(self.land.end(), ["bank|1|2", "face|1|0|1", "face|1|1|0", "land|1|3|4,-5", "sea|1|0|-1,0"])

    def test_a_room_on_the_ground_shows_no_face_and_asks_nothing(self):
        step = made_up(RAISED, True)
        self.land.begin()
        self.assertFalse(self.land.face(step, "1", 0))
        self.assertEqual(self.land.end(), [])

    def test_a_room_upstairs_in_a_frame_or_realised_asks(self):
        for piece in ({"cell": [0, 0, 1]}, {"frame": "space:x"}, {"realised": True}):
            step = made_up({"1": {"cell": [0, 0, 0], "piece": piece}}, True)
            self.land.begin()
            self.land.face(step, "1", 1)
            self.assertEqual(self.land.end(), ["face|1|1|0"], piece)

    def test_a_supposed_answer_is_the_answer_only_while_supposed(self):
        with self.land.supposing({"bank|1|2": "cut", "sea|1|0|-1,0": True, "face|1|0|1": False}):
            self.assertEqual(self.land.bank(self.step, "1", 2), "cut")
            self.assertTrue(self.land.sea_at(self.step, "1", 0, (-1, 0, 0)))
            self.assertFalse(self.land.face(self.step, "1", 0))
            self.assertFalse(self.land.sea_at(self.step, "1", 1, (0, 1, 0)))
        self.assertEqual(self.land.bank(self.step, "1", 2), "")
        self.assertTrue(self.land.face(self.step, "1", 0))

    def test_what_a_record_asked_while_another_was_made_is_both_records(self):
        self.land.begin()
        self.land.sea_at(self.step, "1", 0, (-1, 0, 0))
        self.land.begin()
        self.land.bank(self.step, "1", 2)
        self.assertEqual(self.land.end(), ["bank|1|2"])
        self.assertEqual(self.land.end(), ["bank|1|2", "sea|1|0|-1,0"])

    def test_a_question_asked_for_no_record_is_kept_nowhere(self):
        self.land.sea_at(self.step, "1", 0, (-1, 0, 0))
        self.land.begin()
        self.assertEqual(self.land.end(), [])

    def test_the_first_answer_of_a_question_is_no_land(self):
        self.assertEqual(land_ask.answers_of("bank|1|2"), ["", "cut", "bar"])
        self.assertEqual(land_ask.answers_of("land|1|2|1,0"), [False, True])
        self.assertEqual(land_ask.answers_of("sea|1|2|1,0"), [False, True])
        self.assertEqual(land_ask.answers_of("face|1|2|0"), [False, True])
        self.assertEqual(land_ask.answers_of("face|1|2|1"), [True, False])
        for question in ("bank|1|2", "land|1|2|1,0", "sea|1|2|1,0", "face|1|2|0", "face|1|2|1"):
            self.assertEqual(land_ask.no_land(question), answered_edges.no_land_answer(question))


class EveryAnswerSet(unittest.TestCase):
    def test_every_answer_of_every_question_is_combined_the_first_question_slowest(self):
        found = land_if.combinations(["bank|1|2", "sea|1|2|1,0"])
        self.assertEqual(found, [{"bank|1|2": bank, "sea|1|2|1,0": sea} for bank in ("", "cut", "bar") for sea in (False, True)])

    def test_an_answer_set_names_only_the_answers_that_are_not_no_land(self):
        self.assertEqual(land_if.supposed({"bank|1|2": "", "sea|1|2|1,0": True, "face|1|0|1": True, "face|1|1|1": False}),
                         {"sea|1|2|1,0": True, "face|1|1|1": False})


def asker(land):
    return types.SimpleNamespace(land=land)


class OneRecordsAlternatives(unittest.TestCase):
    def setUp(self):
        self.land = land_ask.Asked()
        self.step = asker(self.land)

    def entry(self, questions, remake, record=None, row=None):
        return land_if.entry(self.step, "k", questions, {"kind": "none"} if record is None else record, {} if row is None else row, remake)

    def test_an_answer_set_that_changes_the_record_is_an_alternative_one_that_does_not_is_base(self):
        def remake(key):
            bank = self.land.bank(None, "1", 2)
            return {"kind": "open" if bank == "cut" else "none"}, {}
        made = self.entry(["bank|1|2"], remake)
        self.assertEqual(made, {"questions": ["bank|1|2"], "if": [{"answers": {"bank|1|2": "cut"}, "record": {"kind": "open"}, "row": {}}],
                                "base": [{"bank|1|2": "bar"}]})

    def test_a_changed_side_row_alone_is_an_alternative(self):
        def remake(key):
            return {"kind": "none"}, {"kind": "door"} if self.land.sea_at(None, "1", 2, (1, 0, 0)) else {}
        made = self.entry(["sea|1|2|1,0"], remake)
        self.assertEqual(made["if"], [{"answers": {"sea|1|2|1,0": True}, "record": {"kind": "none"}, "row": {"kind": "door"}}])
        self.assertEqual(made["base"], [])

    def test_a_record_no_answer_changes_has_no_entry(self):
        def remake(key):
            self.land.sea_at(None, "1", 2, (1, 0, 0))
            return {"kind": "none"}, {}
        self.assertIsNone(self.entry(["sea|1|2|1,0"], remake))

    def test_the_questions_stay_sorted_when_one_joins(self):
        def remake(key):
            kind = "none"
            if self.land.bank(None, "1", 2):
                kind = "open" if self.land.sea_at(None, "1", 2, (1, 0, 0)) else "rock"
            return {"kind": kind}, {}
        made = self.entry(["bank|1|2"], remake)
        self.assertEqual(made["questions"], ["bank|1|2", "sea|1|2|1,0"])
        self.assertEqual(len(made["if"]), 4)
        self.assertEqual(made["base"], [{"sea|1|2|1,0": True}])

    def test_a_question_asked_only_under_an_answer_joins_the_questions(self):
        def remake(key):
            kind = "none"
            if self.land.sea_at(None, "1", 2, (1, 0, 0)):
                kind = "open" if self.land.bank(None, "1", 2) else "rock"
            return {"kind": kind}, {}
        made = self.entry(["sea|1|2|1,0"], remake)
        self.assertEqual(made["questions"], ["bank|1|2", "sea|1|2|1,0"])
        self.assertEqual([found["answers"] for found in made["if"]],
                         [{"sea|1|2|1,0": True}, {"bank|1|2": "cut", "sea|1|2|1,0": True}, {"bank|1|2": "bar", "sea|1|2|1,0": True}])
        self.assertEqual(made["base"], [{"bank|1|2": "cut"}, {"bank|1|2": "bar"}])

    def test_only_consulted_answers_matter_even_when_more_questions_join(self):
        calls = []

        def remake(key):
            bank = self.land.bank(None, "1", 2)
            sea = bank == "bar" and self.land.sea_at(None, "1", 2, (1, 0, 0))
            calls.append((bank, sea))
            if not bank:
                return {"kind": "none"}, {}
            return {"kind": bank, "side": [sea]}, {"door": [bank]}

        made = self.entry(["bank|1|2"], remake)
        self.assertEqual(calls, [("", False), ("cut", False), ("bar", False), ("", False), ("bar", True)])
        self.assertEqual(made["base"], [{"sea|1|2|1,0": True}])
        first, second, dry, wet = made["if"]
        self.assertEqual(first["answers"], {"bank|1|2": "cut"})
        self.assertEqual(second["answers"], {"bank|1|2": "cut", "sea|1|2|1,0": True})
        self.assertEqual([dry["record"]["side"], wet["record"]["side"]], [[False], [True]])
        first["record"]["side"].clear()
        first["row"]["door"].clear()
        self.assertEqual(second["record"]["side"], [False])
        self.assertEqual(second["row"]["door"], ["cut"])

    def test_even_an_entry_without_alternatives_keeps_its_own_reads(self):
        def remake(key):
            bank = self.land.bank(None, "1", 2)
            reads.touch(room + bank)
            if bank == "bar":
                reads.touch(room + str(self.land.sea_at(None, "1", 2, (1, 0, 0))))
            return {"kind": "none"}, {}

        for room in ("one", "two"):
            made, tokens = reads.apart(lambda: self.entry(["bank|1|2"], remake))
            self.assertIsNone(made)
            self.assertEqual(tokens, {room + suffix for suffix in ("", "cut", "bar", "False", "True")})

    def test_growth_rechecks_the_table_even_if_the_no_land_path_was_seen(self):
        base = iter(["none", "mismatch"])

        def remake(key):
            if self.land.sea_at(None, "1", 2, (1, 0, 0)):
                self.land.bank(None, "1", 2)
                return {"kind": "open"}, {}
            return {"kind": next(base)}, {}

        with self.assertRaisesRegex(land_if.LandIfError, "made again under no land differs"):
            self.entry(["sea|1|2|1,0"], remake)

    def test_more_questions_than_the_most_stop_the_step(self):
        def remake(key):
            for side in range(land_if.MAX_QUESTIONS + 1):
                if not self.land.sea_at(None, "1", side, (side, 0, 0)):
                    break
            return {"kind": "none"}, {}
        with self.assertRaises(land_if.LandIfError):
            self.entry(["sea|1|0|0,0"], remake)

    def test_a_record_that_cannot_be_made_again_stops_the_step(self):
        with self.assertRaises(land_if.LandIfError):
            self.entry(["sea|1|2|1,0"], lambda key: None)

    def test_a_record_made_again_under_no_land_that_is_not_the_tables_stops_the_step(self):
        with self.assertRaises(land_if.LandIfError):
            self.entry(["sea|1|2|1,0"], lambda key: ({"kind": "rock"}, {}))

    def test_nothing_stays_supposed_or_asked_after_the_section(self):
        def remake(key):
            return {"kind": "open" if self.land.sea_at(None, "1", 2, (1, 0, 0)) else "none"}, {}
        made = land_if.section(self.step, {"k": ["sea|1|2|1,0"], "gone": ["sea|9|2|1,0"]}, {"j": {"kind": "none"}, "k": {"kind": "none"}}, {}, remake)
        self.assertEqual(list(made), ["k"])
        self.assertEqual(self.land.supposed, {})
        self.assertEqual(self.land.stack, [])


class WhatARecordAsked(unittest.TestCase):
    def test_what_two_makings_of_a_record_asked_is_kept_together(self):
        held = records_mod.Records(made_up(FIELD))
        held.note("k", ["sea|1|2|1,0"])
        held.note("k", ["bank|1|2"])
        held.note("k", [])
        held.note("", ["sea|1|0|-1,0"])
        self.assertEqual(held.questions, {"k": ["bank|1|2", "sea|1|2|1,0"]})

    def test_a_closed_sides_making_is_noted_under_its_key(self):
        held = records_mod.Records(made_up(FIELD))
        held.sides()
        self.assertEqual(held.questions["1:east|"], ["sea|1|2|1,0"])

    def test_a_ways_making_is_noted_under_its_key(self):
        step = made_up(ROAD)
        decide = step.decide

        def asking(edge, *more):
            step.land.sea_at(step, edge["a"], 2, (9, 9, 0))
            return decide(edge, *more)
        held = records_mod.Records(step)
        with mock.patch.object(step, "decide", asking):
            held.sides()
        self.assertEqual(held.questions["1:east|2:west"], ["sea|1|2|9,9"])

    def test_a_side_rows_making_is_noted_under_its_records_key(self):
        held = records_mod.Records(made_up(ROAD))
        for made in held.paired():
            held.emitted(made)
        before = dict(held.questions)
        row = way_sides.row

        def asking(on, record):
            on.land.sea_at(on, record["a"], 2, (9, 9, 0))
            return row(on, record)
        with mock.patch.object(way_sides, "row", asking):
            edges.side_rows(held)
        self.assertNotIn("sea|1|2|9,9", before.get("1:east|2:west", []))
        self.assertIn("sea|1|2|9,9", held.questions["1:east|2:west"])

    def test_every_rule_of_the_step_asks_the_steps_own_land(self):
        def held_to(rule, land):
            names = list(inspect.signature(rule).parameters)

            def checked(*given, **named):
                asked = named["land"] if "land" in named else given[names.index("land")] if len(given) > names.index("land") else None
                self.assertIs(asked, land, rule.__name__)
                return rule(*given, **named)
            return checked
        for name, (rooms, elevation) in MAPS.items():
            step = made_up(rooms, elevation)
            with mock.patch.multiple(boundary, **{rule: held_to(getattr(boundary, rule), step.land) for rule in LAND_RULES}):
                self.assertTrue(len(table_of(step)["edges"]), name)


class MadeUpMaps(unittest.TestCase):
    def every_entry(self):
        for name, (rooms, elevation) in MAPS.items():
            table = table_of(made_up(rooms, elevation))
            self.assertTrue(len(table["land_if"]), name)
            for key, entry in table["land_if"].items():
                yield name, rooms, elevation, table, key, entry

    def test_the_table_the_lands_answers_pick_is_the_table_made_on_that_land(self):
        for name, rooms, elevation, table, key, entry in self.every_entry():
            for combination in land_if.combinations(entry["questions"]):
                answers = dict(no_land_answers(table), **combination)
                picked, _changed = answered_edges.answered(table, answers)
                records, rows = on_land(rooms, elevation, land_if.supposed(answers))
                self.assertEqual(picked["edges"], records, "%s %s %s" % (name, key, combination))
                self.assertEqual(picked["sides"]["rows"], rows, "%s %s %s" % (name, key, combination))

    def test_with_every_question_answered_other_than_no_land_at_once(self):
        for name, (rooms, elevation) in MAPS.items():
            table = table_of(made_up(rooms, elevation))
            for pick in (1, -1):
                answers = {question: land_ask.answers_of(question)[pick] for question in no_land_answers(table)}
                picked, changed = answered_edges.answered(table, answers)
                records, rows = on_land(rooms, elevation, answers)
                self.assertTrue(changed, name)
                self.assertEqual(picked["edges"], records, name)
                self.assertEqual(picked["sides"]["rows"], rows, name)

    def test_every_answer_set_is_an_alternative_or_base_and_never_both(self):
        for name, _rooms, _elevation, table, key, entry in self.every_entry():
            listed = [found["answers"] for found in entry["if"]] + entry["base"]
            wanted = [answers for answers in map(land_if.supposed, land_if.combinations(entry["questions"])) if answers]
            self.assertEqual(sorted(map(repr, listed)), sorted(map(repr, wanted)), "%s %s" % (name, key))

    def test_an_alternative_is_another_record_of_the_same_key(self):
        for name, _rooms, _elevation, table, key, entry in self.every_entry():
            record = next(found for found in table["edges"] if found["key"] == key)
            row = table["sides"]["rows"].get(key, {})
            self.assertTrue(entry["if"], "%s %s" % (name, key))
            for found in entry["if"]:
                self.assertEqual(found["record"]["key"], key)
                self.assertTrue(found["record"] != record or found["row"] != row, "%s %s %s" % (name, key, found["answers"]))

    def test_the_questions_are_sorted_single_and_few(self):
        for name, _rooms, _elevation, _table, key, entry in self.every_entry():
            self.assertEqual(entry["questions"], sorted(set(entry["questions"])), "%s %s" % (name, key))
            self.assertLessEqual(len(entry["questions"]), land_if.MAX_QUESTIONS)

    def test_only_a_record_that_asked_the_land_has_an_entry(self):
        for name, (rooms, elevation) in MAPS.items():
            step = made_up(rooms, elevation)
            held, made, records, sides = edges.decided(step)
            asked = edges.asked_land(held, made, records, sides["rows"])
            self.assertLessEqual(set(asked), set(held.questions), name)
            self.assertLessEqual(set(asked), {record["key"] for record in records}, name)

    def test_making_the_section_leaves_the_table_as_it_was(self):
        for name, (rooms, elevation) in MAPS.items():
            step = made_up(rooms, elevation)
            held, made, records, sides = edges.decided(step)
            before = repr((records, sides))
            edges.asked_land(held, made, records, sides["rows"])
            self.assertEqual(repr((records, sides)), before, name)
            again = edges.decided(made_up(rooms, elevation))
            self.assertEqual(repr((again[2], again[3])), before, name)


class EachQuestionsRule(unittest.TestCase):
    def entry(self, rooms, key, elevation=False):
        table = table_of(made_up(rooms, elevation))
        return table["land_if"].get(key), next(record for record in table["edges"] if record["key"] == key)

    def alternative(self, entry, answers):
        return next(found["record"] for found in entry["if"] if found["answers"] == answers)

    def test_a_land_rooms_free_side_asks_the_sea_and_closes_on_a_shore(self):
        entry, record = self.entry(FIELD, "1:east|")
        self.assertEqual(entry["questions"], ["sea|1|2|1,0"])
        self.assertEqual(closure(record)["kind"], "none")
        self.assertNotEqual(closure(self.alternative(entry, {"sea|1|2|1,0": True}))["kind"], "none")

    def test_a_water_rooms_free_side_asks_the_land_and_gets_a_bank_on_it(self):
        entry, record = self.entry(LAKE, "1:north|")
        self.assertEqual(entry["questions"], ["land|1|1|0,1"])
        self.assertEqual(closure(record)["kind"], "none")
        self.assertEqual(closure(self.alternative(entry, {"land|1|1|0,1": True}))["kind"], "hedge")

    def test_a_side_closed_by_rock_asks_the_rivers_bank_and_opens_on_one(self):
        entry, _record = self.entry(PEAK, "1:west|")
        self.assertEqual(entry["questions"], ["bank|1|0", "sea|1|0|-1,0"])
        self.assertEqual(closure(self.alternative(entry, {"sea|1|0|-1,0": True}))["kind"], "rock")
        for bank in ("cut", "bar"):
            opened = closure(self.alternative(entry, {"bank|1|0": bank, "sea|1|0|-1,0": True}))
            self.assertEqual((opened["kind"], opened["bank"], opened["open_by"]), ("none", bank, "bank"))
        self.assertEqual(entry["base"], [{"bank|1|0": "cut"}, {"bank|1|0": "bar"}])

    def test_a_side_with_a_room_across_asks_no_sea(self):
        table = table_of(made_up(CLOSED, False))
        self.assertNotIn("1:east|2:west", table["land_if"])
        for entry in table["land_if"].values():
            self.assertFalse([question for question in entry["questions"] if question.startswith(("sea|1|2|", "sea|2|0|"))])

    def test_a_free_side_asks_the_raised_face_only_where_the_layout_has_heights(self):
        flat, _record = self.entry(FIELD, "1:north|")
        self.assertEqual(flat["questions"], ["sea|1|1|0,1"])
        entry, record = self.entry(realised(FIELD), "1:north|", True)
        self.assertEqual(entry["questions"], ["face|1|1|0", "sea|1|1|0,1"])
        self.assertEqual(closure(record)["kind"], "none")
        self.assertEqual(closure(self.alternative(entry, {"face|1|1|0": True}))["kind"], "rock")

    def test_a_face_the_layout_raises_stands_until_the_land_says_no(self):
        entry, record = self.entry(realised(RAISED), "1:west|", True)
        self.assertEqual(entry["questions"], ["face|1|0|1", "sea|1|0|-1,0"])
        self.assertEqual(closure(record)["kind"], "rock")
        self.assertEqual(closure(self.alternative(entry, {"face|1|0|1": False}))["kind"], "none")
        self.assertEqual(entry["base"], [{"sea|1|0|-1,0": True}])

    def test_a_closed_side_between_two_rooms_asks_for_both_its_faces(self):
        entry, _record = self.entry(realised(CLOSED), "1:east|2:west", True)
        self.assertEqual(entry["questions"], ["face|1|2|0", "face|2|0|0"])
        self.assertEqual(len(entry["if"]), 3)

    def test_each_kind_of_record_is_made_again(self):
        for name, rooms, key in (("a way", ONE_WAY, "1:east|2:west"), ("a way with both exits", SHORE, "1:east|2:west"),
                                 ("an exit to nowhere", NOWHERE, "1:east|"), ("a closed side of two rooms", CLOSED, "1:east|2:west"),
                                 ("a free side", FIELD, "1:south|"), ("a side whose room across is taken", TOUCHING, "3:west|")):
            table = table_of(made_up(realised(rooms), True))
            self.assertIn(key, set(table["land_if"]), name)

    def test_a_side_whose_room_across_is_taken_keeps_the_room_it_touches(self):
        entry, record = self.entry(realised(TOUCHING), "3:west|", True)
        self.assertEqual(record["beside"], "1")
        for found in entry["if"]:
            self.assertEqual(found["record"]["beside"], "1")


if __name__ == "__main__":
    unittest.main()
