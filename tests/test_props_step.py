"""Release step `props` (FEAT.606): the props decisions as pieces, on a made-up map.

Rules any correct data meets: the step is registered before its consumers, declares what it reads and the pieces it writes; a run puts
every room's piece; the same inputs again compute nothing; a hand entry, a reading or a registry-driven decision reaches the room it is
about and no other; the word rules (a Python port of RoomProps.derive()) answer from the rules' data; the overlay takes the pieces as the
layer it used to read from a file, under the hand layers; no props layer is read, baked or committed.

    python3 -m unittest tests.test_props_step
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake import bake_inputs, recipe, step_folders  # noqa: E402
from bake.inputs import ingest, transform  # noqa: E402
from bake.shared import overlay_defaults  # noqa: E402
from bake.props import kinds, prop_queue, transform_props, word_rules  # noqa: E402
from bake.props.kinds import REPORT, REPORT_KEY, ROOM, WHY  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.overlay import PROPS_AFTER, Overlay  # noqa: E402
from bake.shared.store import Store  # noqa: E402
import map_import  # noqa: E402
from tests import test_ingest  # noqa: E402

WELL_TEXT = "A stone well stands in the middle of the village green."
ROOMS = [
    (1, "9001", "A Village Green", (0, 0, 0), [("area", "Testland"), ("terrain", "FIELD"), ("description", WELL_TEXT + "\n")], []),
    (2, "9002", "A Small Shop", (1, 0, 0), [("area", "Testland"), ("terrain", "INDOORS"), ("mobflag", "SHOP"), ("description", "A tidy shop.\n")], []),
    (3, "9003", "A Bare Field", (2, 0, 0), [("area", "Testland"), ("terrain", "FIELD"), ("description", "Grass.\n")], []),
]
KEYS = {1: "mume:9001", 2: "mume:9002", 3: "mume:9003"}
WELL_READING = {"key": KEYS[1], "props": [{"kind": "well", "what": "a stone well", "where": "in the middle", "e": WELL_TEXT.rstrip(".")}]}


class Registered(unittest.TestCase):
    def test_props_is_a_step_before_every_consumer(self):
        steps = step_folders.order()
        self.assertIn("props", steps)
        for consumer in ("3l", "3", "3r", "5", "6w", "8s", "8", "8t"):
            self.assertLess(steps.index("props"), steps.index(consumer), consumer)

    def test_it_reads_pieces_writes_only_its_kinds_and_starts_no_godot(self):
        code = recipe.RELEASE_STEPS["props"]
        self.assertEqual({entry[1] for entry in code.writes}, set(kinds.KINDS + prop_queue.PRIVATE) | {"props.code"})
        self.assertTrue(all(isinstance(entry, tuple) and entry[0] == "store" for entry in code.writes))
        self.assertEqual(code.godot, ())
        self.assertNotIn(recipe.GODOT_RUN, code.files)
        self.assertTrue({"room.rr", "reading", "entry", "people"} <= set(step_folders.kind_reads("props")))

    def test_the_steps_that_lay_the_overlay_read_the_pieces(self):
        for tag in ("3", "3r", "6w", "8s"):
            self.assertIn(("store", ROOM), recipe.RELEASE_STEPS[tag].reads, tag)

    def test_the_rules_data_it_reads_is_declared(self):
        from bake.props import amounts, contents, registry
        from bake.shared import manifest
        named = set(recipe.RELEASE_STEPS["props"].data) | set(manifest.step_row("props").data)
        for path in (registry.REGISTRY, amounts.RR7, amounts.AMOUNT_WORDS) + tuple(
                os.path.join(ROOT, rel) for rel in contents.INPUTS) + (os.path.join(ROOT, word_rules.OBJECTS),):
            self.assertIn(os.path.relpath(path, ROOT), named, path)

    def test_no_props_layer_is_an_input_of_the_bake_or_the_ingest(self):
        self.assertFalse([rel for rel in overlay_defaults.DEFAULTS if rel.endswith("props.json.gz")])
        self.assertFalse([rel for rel in ingest.LAYERS if rel.endswith("props.json.gz")])
        self.assertFalse([rel for rel in bake_inputs.INPUTS if rel.endswith("props.json.gz")])
        self.assertFalse(os.path.exists(os.path.join(ROOT, "data", "overlays", "props.json.gz")))

    def test_no_landing_path_bakes_or_commits_a_props_layer(self):
        for rel in ("tools/land.sh", "tools/land_package.sh", "tools/preview_bake.sh"):
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                text = handle.read()
            self.assertNotIn("props_bake", text, rel)
            self.assertNotIn("git add data/overlays/props", text, rel)
        for gone in ("tools/props_bake.sh", "tools/props_bake.py", "tools/bake_props.gd", "tools/lib/props_dump.gd"):
            self.assertFalse(os.path.exists(os.path.join(ROOT, gone)), gone)


class Run(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.map = os.path.join(self.tmp.name, "map.xml")
        with open(self.map, "w", encoding="utf-8") as handle:
            handle.write(test_ingest.xml(ROOMS))
        self.seed = map_import.fresh_seed(self.map)
        self.project = os.path.join(self.tmp.name, "project")
        os.makedirs(os.path.join(self.project, "data", "overlays"))
        self.readings = os.path.join(self.tmp.name, "readings")
        os.makedirs(self.readings)
        self.write_readings([WELL_READING, {"key": KEYS[2]}, {"key": KEYS[3]}])
        self.write_layer("found.json", {"spaces": {}, "facts": {}})
        self.store = Store(os.path.join(self.tmp.name, "pieces.sqlite"))
        transform_props.RUN["map"] = self.seed

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def write_readings(self, rows):
        with open(os.path.join(self.readings, "r.jsonl"), "w") as handle:
            handle.write("".join(json.dumps(row) + "\n" for row in rows))

    def write_layer(self, name, doc):
        with open(os.path.join(self.project, "data", "overlays", name), "w") as handle:
            json.dump(doc, handle)

    def run_step(self):
        lines = []
        counts = transform.run(transform_props, self.store, self.seed, self.readings, project=self.project, say=lines.append)
        with self.store.tx() as tx:
            rooms = {key: tx.get(ROOM, key) for key in tx.keys(ROOM)}
        return counts, rooms

    def names(self, rooms, key):
        return [item["prop"] for item in rooms[key]["baked_props"]]

    def test_a_run_puts_a_piece_for_every_room_and_a_report(self):
        counts, rooms = self.run_step()
        self.assertEqual(set(rooms), set(KEYS.values()))
        self.assertIn("well", self.names(rooms, KEYS[1]))
        with self.store.tx() as tx:
            self.assertEqual(set(tx.keys(WHY)), set(KEYS.values()))
            self.assertEqual(tx.keys(REPORT), [REPORT_KEY])
            self.assertEqual(tx.get(REPORT, REPORT_KEY)["rooms baked"], len(KEYS))

    def test_the_same_inputs_again_compute_nothing(self):
        self.run_step()
        counts, _ = self.run_step()
        self.assertEqual((counts["computed"], counts["changed"]), (0, 0))

    def test_placing_moving_and_unplacing_a_room_compute_no_props(self):
        _, before = self.run_step()
        for rooms in ({KEYS[1]: {"local": {"at": [2, 0, 1]}}},
                      {KEYS[1]: {"local": {"at": [3, 0, 1]}}}, {}):
            self.write_layer("layout_hand.json", {"rooms": rooms})
            counts, after = self.run_step()
            self.assertEqual((counts["woken"], counts["computed"], counts["changed"]), (0, 0, 0))
            self.assertEqual(before, after)

    def test_placement_keeps_other_layers_and_removing_a_suppression_restores_the_prop(self):
        self.write_layer("readings.json", {"rooms": {KEYS[1]: {"suppress": ["well"]}}})
        _, before = self.run_step()
        self.assertNotIn("well", self.names(before, KEYS[1]))
        self.write_layer("layout_hand.json", {"rooms": {KEYS[1]: {"local": {"at": [2, 0, 1]}}}})
        counts, _ = self.run_step()
        self.assertEqual(counts["computed"], 0)
        self.write_layer("readings.json", {"rooms": {}})
        _, after = self.run_step()
        self.assertIn("well", self.names(after, KEYS[1]))

    def test_removing_a_hand_rule_but_keeping_its_placement_reconsiders_the_room(self):
        placement = {"local": {"at": [2, 0, 1]}}
        self.write_layer("layout_hand.json", {"rooms": {KEYS[1]: dict(placement, suppress=["well"])}})
        _, before = self.run_step()
        self.assertNotIn("well", self.names(before, KEYS[1]))
        self.write_layer("layout_hand.json", {"rooms": {KEYS[1]: placement}})
        _, after = self.run_step()
        self.assertIn("well", self.names(after, KEYS[1]))

    def test_a_room_the_cave_shell_draws_gets_no_archway_and_a_built_one_underground_keeps_it(self):
        text = "A stone archway has been hewn here."
        rooms = [(i, str(9000 + i), "A Hewn Way", (i, 0, 0), [("area", "Testland"), ("terrain", terrain), ("description", text + "\n")], [])
                 for i, terrain in ((1, "CAVERN"), (2, "TUNNEL"), (3, "INDOORS"))]
        path = os.path.join(self.tmp.name, "caves.xml")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(test_ingest.xml(rooms))
        self.seed = transform_props.RUN["map"] = map_import.fresh_seed(path)
        self.write_readings([{"key": KEYS[i], "props": [{"kind": "archway", "what": "a stone archway", "where": "north", "e": text.rstrip(".")}]}
                             for i in KEYS])
        for shell in ((1,), (2, 3), ()):
            self.write_layer("found.json", {"spaces": {}, "facts": {"masonry": {KEYS[i]: {"drawer": "shell"} for i in shell}}})
            _, after = self.run_step()
            drawn = {i for i in KEYS if any(name.startswith("archway") for name in self.names(after, KEYS[i]))}
            self.assertEqual(drawn, set(KEYS) - set(shell))

    def test_a_hand_entry_reaches_its_room_and_no_other(self):
        _, before = self.run_step()
        self.write_layer("readings.json", {"schema": 3, "world": "mume", "rooms": {KEYS[1]: {"suppress": ["well"]}}})
        counts, after = self.run_step()
        self.assertNotIn("well", self.names(after, KEYS[1]))
        for key in (KEYS[2], KEYS[3]):
            self.assertEqual(after[key], before[key])
        self.assertTrue(counts["changed"] >= 1)

    def test_suppress_and_restore_update_one_contribution_and_equal_fresh_runs(self):
        from unittest.mock import patch
        from bake.shared.store import Tx
        self.run_step()
        for n, hand in enumerate(({KEYS[1]: {"suppress": ["well"]}}, {})):
            self.write_layer("readings.json", {"rooms": hand})
            with patch.object(Tx, "all", side_effect=AssertionError), patch.object(transform_props, "whole", side_effect=AssertionError):
                counts, _ = self.run_step()
            self.assertEqual(counts["woken"], 1)
            cold = Store(os.path.join(self.tmp.name, "new%d.sqlite" % n))
            try:
                transform.run(transform_props, cold, self.seed, self.readings, project=self.project, say=lambda _: None)
                for kind in kinds.KINDS + prop_queue.PRIVATE:
                    self.assertEqual(self.store.reader().all(kind), cold.reader().all(kind), kind)
            finally:
                cold.close()

    def test_a_changed_reading_reaches_its_room_and_no_other(self):
        _, before = self.run_step()
        self.write_readings([{"key": KEYS[1]}, {"key": KEYS[2]}, {"key": KEYS[3]}])
        _, after = self.run_step()
        self.assertNotIn("well", self.names(after, KEYS[1]))
        for key in (KEYS[2], KEYS[3]):
            self.assertEqual(after[key], before[key])

    def test_removing_the_far_well_wakes_its_observer_and_undo_restores_the_report(self):
        rooms = list(ROOMS)
        rooms[0] = (*rooms[0][:-1], [("south", ["3"], ["EXIT"], [], None)])
        rooms[2] = (3, "9003", "At the Well", (0, -1, 0), rooms[0][4], [])
        path = os.path.join(self.tmp.name, "linked.xml")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(test_ingest.xml(rooms))
        self.seed = transform_props.RUN["map"] = map_import.fresh_seed(path)
        observer = dict(WELL_READING, props=[dict(WELL_READING["props"][0], where="south")])
        well = dict(WELL_READING, key=KEYS[3])
        self.write_readings([observer, well])
        _, before = self.run_step()
        original = {kind: self.store.reader().all(kind) for kind in kinds.KINDS + prop_queue.PRIVATE}
        self.assertNotIn("well", self.names(before, KEYS[1]))
        self.assertIn("well", self.names(before, KEYS[3]))
        self.write_readings([observer])
        counts, after = self.run_step()
        self.assertEqual(counts["woken"], 2)
        self.assertTrue(any("well" in item for item in self.names(after, KEYS[1])))
        self.write_readings([observer, well])
        counts, _ = self.run_step()
        self.assertEqual(counts["woken"], 2)
        for kind, expected in original.items():
            self.assertEqual(self.store.reader().all(kind), expected, kind)

    def test_a_found_fact_no_prop_rule_reads_computes_nothing_and_a_sky_or_a_drawer_runs_again(self):
        self.run_step()
        self.write_layer("found.json", {"spaces": {}, "facts": {"chamber": [KEYS[1]]}})
        counts, _ = self.run_step()
        self.assertEqual((counts["woken"], counts["computed"], counts["changed"]), (0, 0, 0), "a chamber fact woke the props")
        self.write_layer("found.json", {"spaces": {}, "facts": {"chamber": [KEYS[1]], "masonry": {KEYS[1]: {"drawer": "shell"}}}})
        counts, _ = self.run_step()
        self.assertGreater(counts["computed"], 0, "who draws a room did not reach the props")
        self.write_layer("found.json", {"spaces": {}, "facts": {"chamber": [KEYS[1]], "sky": {KEYS[1]: "roofed"}}})
        counts, _ = self.run_step()
        self.assertGreater(counts["computed"], 0, "a sky fact is read by the props")

    def test_a_ruined_house_keeps_what_the_reading_names_and_gains_the_ruin_props(self):
        path = os.path.join(self.tmp.name, "ruin.xml")
        rooms = list(ROOMS)
        rooms[0] = (rooms[0][0], rooms[0][1], "Ruined Farmhouse", *rooms[0][3:])
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(test_ingest.xml(rooms))
        self.seed = transform_props.RUN["map"] = map_import.fresh_seed(path)
        self.write_readings([WELL_READING])
        _, after = self.run_step()
        self.assertLessEqual({"well", "rubble", "lumber:broken"}, set(self.names(after, KEYS[1])))

    def test_a_room_without_a_reading_gets_no_props_but_a_piece(self):
        self.write_readings([WELL_READING])
        _, rooms = self.run_step()
        self.assertEqual(rooms[KEYS[3]], {"baked_props": []})

    def test_one_and_four_workers_write_identical_bytes(self):
        from unittest.mock import patch
        rooms = [
            (1, "9001", "A Village Green", (0, 0, 0), [("area", "Testland"), ("terrain", "FIELD"), ("description", WELL_TEXT + "\n")],
             [("south", ["2"], ["EXIT"], [], None)]),
            (2, "9002", "At the Well", (0, -1, 0), [("area", "Testland"), ("terrain", "FIELD"), ("description", WELL_TEXT + "\n")], []),
        ]
        for rid in range(3, 13):
            rooms.append((rid, str(9000 + rid), "Room %d" % rid, (rid, 0, 0),
                          [("area", "Testland"), ("terrain", "INDOORS" if rid % 2 else "FIELD"),
                           ("description", "A stone bench stands here.\n" if rid % 3 == 0 else "Grass.\n")], []))
        path = os.path.join(self.tmp.name, "workers.xml")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(test_ingest.xml(rooms))
        seed = transform_props.RUN["map"] = map_import.fresh_seed(path)
        self.write_readings([
            dict(WELL_READING, key="mume:9001", props=[dict(WELL_READING["props"][0], where="south")]),
            dict(WELL_READING, key="mume:9002"),
        ] + [{"key": "mume:%d" % (9000 + rid)} for rid in range(3, 13)])
        stores = {}
        try:
            for workers in ("1", "4"):
                store = Store(os.path.join(self.tmp.name, "workers_%s.sqlite" % workers))
                stores[workers] = store
                with patch.dict(os.environ, {"BAKE_PIECE_WORKERS": workers}):
                    transform.run(transform_props, store, seed, self.readings, project=self.project, say=lambda _: None)
            r1, r4 = stores["1"].reader(), stores["4"].reader()
            self.assertEqual(r1.step(transform_props.NAME), r4.step(transform_props.NAME))
            for kind in kinds.KINDS + prop_queue.PRIVATE:
                keys1, keys4 = r1.keys(kind), r4.keys(kind)
                self.assertEqual(keys1, keys4, kind)
                for key in keys1:
                    self.assertEqual(r1.get_bytes(kind, key), r4.get_bytes(kind, key), (kind, key))
        finally:
            for store in stores.values():
                store.close()

    def test_partial_run_keeps_list_report_rows_and_survives_next_change(self):
        rooms = list(ROOMS)
        desc = "An iron portcullis hangs to the north. " + WELL_TEXT + "\n"
        rooms[0] = (1, "9001", "A Village Green", (0, 0, 0), [("area", "Testland"), ("terrain", "FIELD"), ("description", desc)], [])
        path = os.path.join(self.tmp.name, "portcullis.xml")
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(test_ingest.xml(rooms))
        self.seed = transform_props.RUN["map"] = map_import.fresh_seed(path)
        portcullis = {"kind": "portcullis", "what": "an iron portcullis", "where": "north", "e": "An iron portcullis hangs to the north"}
        well = WELL_READING["props"][0]
        self.write_readings([{"key": KEYS[1], "props": [portcullis]}])
        self.run_step()
        first = self.store.reader().get(kinds.REPORT, kinds.REPORT_KEY)
        self.assertTrue(first["way-only kinds in no gateway"])
        self.write_readings([{"key": KEYS[1], "props": [portcullis, well]}])
        self.run_step()
        second = self.store.reader().get(kinds.REPORT, kinds.REPORT_KEY)
        self.assertEqual(second["way-only kinds in no gateway"], first["way-only kinds in no gateway"])
        self.write_readings([{"key": KEYS[1], "props": []}])
        self.run_step()
        third = self.store.reader().get(kinds.REPORT, kinds.REPORT_KEY)
        self.assertEqual(third["way-only kinds in no gateway"], [])
        cold = Store(os.path.join(self.tmp.name, "cold_portcullis.sqlite"))
        try:
            transform.run(transform_props, cold, self.seed, self.readings, project=self.project, say=lambda _: None)
            for kind in kinds.KINDS + prop_queue.PRIVATE:
                self.assertEqual(self.store.reader().all(kind), cold.reader().all(kind), kind)
        finally:
            cold.close()

    def test_lazy_catalogue_raises_on_unbuilt_lookups(self):
        cat = Catalogue.lazy(self.seed)
        self.assertEqual(cat.name("1"), "A Village Green")
        for fn in (lambda: cat.cells["x"], lambda: cat.keys["1"], lambda: cat.ids[KEYS[1]],
                   cat.streets, cat.lineage, lambda: cat.room_of_key(KEYS[1])):
            with self.assertRaises(RuntimeError):
                fn()


class WordRules(unittest.TestCase):
    def catalogue(self, name, description, terrain="FIELD", contents=""):
        room = {"room_id": "1", "server_id": "1", "name": name, "key": "mume:1", "coord": (0, 0, 0), "exits": {},
                "fields": {"terrain": [terrain], "description": [description], "contents": [contents]}}
        return Catalogue({"1": room})

    def test_a_ruined_house_takes_broken_furniture_and_rubble_with_a_roof_and_without_one(self):
        for name, description, terrain in (("Ruined Farmhouse", "You enter the remains of a farmhouse.", "FIELD"),
                                           ("A Ruined Cottage", "The walls are bare.", "INDOORS"),
                                           ("Grassland", "You stand in the ruins of an old house.", "FIELD")):
            with self.subTest(name=name):
                made = word_rules.derive(self.catalogue(name, description, terrain), "1")
                self.assertEqual([(r["kind"], r["appearance"], r.get("fill")) for r in made if r["rule"] == "ruined-house"],
                                 [("rubble", "", True), ("lumber", "broken", True)])

    def test_a_house_whose_walls_or_name_say_it_is_wrecked_is_a_ruin(self):
        for name, description in (("A Ruined Home", "This hut is more or less completely burned down to the ground."),
                                  ("Burned Hut", "The remains of a small hut are still visible."),
                                  ("A Dilapidated Hut", "Most of the walls have been razed."),
                                  ("Abandoned Inn", "The walls have all decayed away."),
                                  ("Dilapidated Cottage", "The walls look close to collapse."),
                                  ("Inside a Deserted Hut", "One of the stone walls has started to crumble."),
                                  ("At an Abandoned Farmhouse", "Only the rock walls and a rotten door remains."),
                                  ("A Demolished Hut", "A small table lies in pieces."),
                                  ("A Solemn Hut", "The southern wall is gone, collapsed by the heat.")):
            with self.subTest(name=name):
                made = word_rules.derive(self.catalogue(name, description), "1")
                self.assertEqual([r["kind"] for r in made if r["rule"] == "ruined-house"], ["rubble", "lumber"])

    def test_a_house_that_is_only_old_or_abandoned_is_no_ruin(self):
        for name, description in (("Abandoned Farmhouse", "This crickety barn does not look like it will last much longer. The paint has peeled off."),
                                  ("Inside an Abandoned House", "The walls show much wear but remain very sturdy."),
                                  ("Inside a Small Cabin", "The interior is dilapidated, but this place sees frequent use."),
                                  ("Dilapidated Hut", "Sturdy log columns keep the roof standing."),
                                  ("The Fishnet Inn", "It is a wonder this place has not burned down."),
                                  ("A Path to the Inn", "The walls have all decayed away.")):
            with self.subTest(name=name):
                self.assertNotIn("ruined-house", [r["rule"] for r in word_rules.derive(self.catalogue(name, description), "1")])

    def test_a_whole_house_and_a_ruin_seen_from_beside_it_take_no_ruin_props(self):
        for name, description in (("A Farmhouse", "A sturdy house."), ("Outside a Ruined Cottage", "The door hangs open."),
                                  ("A Musty Cellar", "This must be the cellar of the ruined farmhouse."),
                                  ("Grassland", "Far off you see the remains of a house."), ("Ruined Tower", "Stones.")):
            with self.subTest(name=name):
                self.assertNotIn("ruined-house", [r["rule"] for r in word_rules.derive(self.catalogue(name, description), "1")])

    def test_a_landmark_the_name_says_is_a_record_with_its_rule_and_evidence(self):
        records = word_rules.derive(self.catalogue("The Old Well", "Grass."), "1")
        self.assertIn("well", [r["kind"] for r in records])
        record = next(r for r in records if r["kind"] == "well")
        self.assertEqual(record["source"], "name")
        self.assertIn("well", record["evidence"])

    def test_a_room_with_no_word_of_a_kind_has_none(self):
        self.assertEqual(word_rules.derive(self.catalogue("A Bare Field", "Grass."), "1"), [])

    def test_the_answer_is_deterministic_and_closed(self):
        catalogue = self.catalogue("The Old Well", WELL_TEXT)
        first = word_rules.answer(catalogue, "1")
        self.assertEqual(first, word_rules.answer(catalogue, "1"))
        self.assertEqual(set(first), {"words", "tally", "variant", "doors", "open"})
        self.assertIsInstance(first["variant"], int)

    def test_a_rule_taken_away_takes_its_records_away(self):
        book = word_rules.Rules()
        catalogue = self.catalogue("The Old Well", "Grass.")
        self.assertIn("well", [r["kind"] for r in word_rules.derive(catalogue, "1", book)])
        book.rules = [rule for rule in book.rules if "well" not in rule["props"]]
        self.assertNotIn("well", [r["kind"] for r in word_rules.derive(catalogue, "1", book)])

    def test_a_branch_reset_appearance_is_read_as_group_one(self):
        pattern, reset = word_rules.compile_appearance(r"(?|a(x)|b(y))")
        self.assertEqual(word_rules.capture(pattern.search("by"), reset), "y")
        self.assertEqual(word_rules.capture(pattern.search("ax"), reset), "x")

    def test_string_searches_match_godots_from_argument(self):
        self.assertEqual(word_rules.rfind("a.b.c", ".", 3), 3)
        self.assertEqual(word_rules.rfind("a.b.c", ".", 2), 1)
        self.assertEqual(word_rules.rfind("abc", ".", 2), -1)


class OverlayPieces(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.project = self.tmp.name
        os.makedirs(os.path.join(self.project, "data", "overlays"))
        self.catalogue = Catalogue({"1": {"room_id": "1", "server_id": "9", "name": "x", "key": "mume:9", "coord": (0, 0, 0), "exits": {},
                                          "fields": {}}})

    def tearDown(self):
        self.tmp.cleanup()

    def layer(self, rel, rooms):
        with open(os.path.join(self.project, rel), "w") as handle:
            json.dump({"schema": 3, "world": "mume", "rooms": rooms}, handle)

    def load(self, props):
        return Overlay.load(self.catalogue, self.project, layers=(PROPS_AFTER, "data/overlays/readings.json"), props=props)

    def test_the_pieces_are_a_layer_under_the_hand_layers(self):
        self.layer(PROPS_AFTER, {})
        self.layer("data/overlays/readings.json", {"1": {"suppress": ["well"]}})
        overlay = self.load({"1": {"baked_props": [{"prop": "well"}], "variant": 2}})
        room = overlay.data["rooms"]["1"]
        self.assertEqual(room["baked_props"], [{"prop": "well"}])
        self.assertEqual(room["variant"], 2)
        self.assertEqual(room["suppress"], ["well"])

    def test_a_room_that_holds_no_prop_and_nothing_else_is_no_entry(self):
        self.layer(PROPS_AFTER, {})
        self.layer("data/overlays/readings.json", {})
        self.assertNotIn("1", self.load({"1": {"baked_props": []}}).data["rooms"])

    def test_no_pieces_no_layer(self):
        self.layer(PROPS_AFTER, {})
        self.layer("data/overlays/readings.json", {})
        self.assertNotIn("1", self.load(None).data["rooms"])


if __name__ == "__main__":
    unittest.main()
