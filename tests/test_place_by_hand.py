"""Checks tools/place_by_hand.py apply (FIX.256): a spec re-applied over a hand layer never drops newer hand work.

    python3 -m unittest tests/test_place_by_hand.py
"""
import contextlib
import copy
import io
import json
import os
import pathlib
import sys
import tempfile
import types
import unittest
from unittest import mock

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import place_by_hand as pbh  # noqa: E402

TAG = "(tools/place_by_hand.py, made-up)"
SPEC = {"name": "made-up", "who": "the user", "queries": [],
        "rooms": [{"room": "map:1", "frame": "space:s", "at": [2.5, 3, 0], "size": [0.5, 1],
                   "evidence": "R: east half"}],
        "spaces": {"space:s2": {"rooms": ["map:1"], "display": "miniature", "evidence": "S: a miniature"}}}


def layer_of(path):
    with open(path) as handle:
        return json.load(handle)


class MadeUpLayer(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.dir.name, "layout_hand.json")
        with open(self.path, "w") as handle:
            json.dump({"schema": 4, "world": "mume", "rooms": {}, "spaces": {}}, handle)
        self.saved = (pbh.LAYER, pbh.stable_keys, pbh.APPLIED, pbh.bases, pbh.guard, pbh.probe)
        pbh.LAYER = self.path
        pbh.stable_keys = lambda ids: {id: "mume:" + id for id in ids} | {"1": "mume:1"}
        pbh.APPLIED = os.path.join(self.dir.name, "applied")
        # The layout's base of each room (tools/place_by_hand_probe.gd `base`), and no lost line or clash once written.
        pbh.bases = lambda ids: {id: {"base": [int(id) + 1, 3, 0], "frame": "space:s"} for id in ids}
        pbh.guard = lambda spec, *layers: []
        # The layout's dead lines of the spaces' rooms (tools/place_by_hand_probe.gd `dead`): none, unless a test says.
        self.dead = {}
        pbh.probe = lambda ids: {"rooms": {id: {"dead": self.dead.get(id, [])} for id in ids}}

    def tearDown(self):
        pbh.LAYER, pbh.stable_keys, pbh.APPLIED, pbh.bases, pbh.guard, pbh.probe = self.saved
        self.dir.cleanup()

    def apply(self, force=False):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            pbh.apply(copy.deepcopy(SPEC), "", False, force)
        return out.getvalue()

    def apply_spec(self, spec, force=False):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            pbh.apply(copy.deepcopy(spec), "", False, force)
        return out.getvalue()

    def room_spec(self, name, room_id):
        return {"name": name, "who": "the user", "rooms": [{
            "room": "map:%d" % room_id, "frame": "space:s", "at": [2.5, room_id, 0],
            "size": [0.5, 1], "evidence": "R%d: a line" % room_id}]}

    def write_specs(self, *specs):
        paths = []
        for spec in specs:
            path = os.path.join(self.dir.name, spec["name"] + ".json")
            with open(path, "w") as handle:
                json.dump(spec, handle)
            paths.append(path)
        return paths

    def held_probe(self, changed=None, lost=None):
        calls = []
        changed = changed or {}
        lost = lost or {}

        def layout(ids):
            calls.append(set(ids))
            rooms = {}
            for id in ids:
                rooms[id] = {"key": "mume:" + id, "base": changed.get(id, [int(id) + 1, 3, 0]),
                             "base_frame": "space:s", "at": [0.0, 0.0, 0.0], "lost": lost.get(id, []), "clashes": [], "dead": []}
            return {"rooms": rooms}

        pbh.probe = layout
        return calls

    def test_all_held_specs_use_one_probe_and_leave_the_layer_bytes(self):
        specs = [self.room_spec("one", 1), self.room_spec("two", 2)]
        paths = self.write_specs(*specs)
        for spec in specs:
            self.apply_spec(spec, force=True)
        with open(self.path, "rb") as handle:
            before = handle.read()
        calls = self.held_probe()
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            pbh.apply_files(paths, "", False, True)
        self.assertEqual(calls, [{"1", "2"}])
        with open(self.path, "rb") as handle:
            self.assertEqual(handle.read(), before)
        for path in paths:
            self.assertIn("%s: held already" % path, out.getvalue())
        self.assertNotIn(": applied", out.getvalue())

    def test_a_moved_base_makes_exactly_that_spec_apply(self):
        specs = [self.room_spec("one", 1), self.room_spec("two", 2)]
        paths = self.write_specs(*specs)
        for spec in specs:
            self.apply_spec(spec, force=True)
        before = layer_of(self.path)
        calls = self.held_probe(changed={"1": [9, 3, 0]}, lost={"1": ["the base of the room moved"]})
        pbh.bases = lambda ids: {id: {"base": [9, 3, 0] if id == "1" else [int(id) + 1, 3, 0], "frame": "space:s"} for id in ids}
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            pbh.apply_files(paths, "", False, True)
        self.assertEqual(calls, [{"1", "2"}, {"2"}], "asked again only because the first was applied")
        self.assertIn("%s: applied" % paths[0], out.getvalue())
        self.assertIn("%s: held already" % paths[1], out.getvalue())
        after = layer_of(self.path)
        self.assertEqual(after["rooms"]["mume:1"]["local"]["was"], [9.0, 3.0, 0.0])
        self.assertEqual(after["rooms"]["mume:2"], before["rooms"]["mume:2"])

    def one_by_one(self, paths):
        with contextlib.redirect_stdout(io.StringIO()):
            for path in paths:
                with open(path) as handle:
                    pbh.apply(json.load(handle), "", False, True)

    def test_a_held_spec_is_judged_after_the_ones_before_it_moved_its_base(self):
        held = self.room_spec("held", 1)
        self.apply_spec(held, force=True)
        with open(self.path, "rb") as handle:
            initial = handle.read()
        house = {"name": "house", "who": "the user", "spaces": {"space:house": {"rooms": ["map:8"], "display": "miniature", "evidence": "H: a house"}}}
        paths = self.write_specs(house, held)
        asked = []

        def layout(ids):
            asked.append(set(ids))
            base = [9, 3, 0] if "space:house" in layer_of(pbh.LAYER)["spaces"] else [2, 3, 0]
            return {"rooms": {id: {"key": "mume:" + id, "base": base, "base_frame": "space:s", "at": [0.0, 0.0, 0.0], "lost": [], "clashes": [], "dead": []}
                              for id in ids}}
        pbh.probe = layout
        pbh.bases = lambda ids: {id: {"base": room["base"], "frame": room["base_frame"]} for id, room in layout(ids)["rooms"].items()}
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            pbh.apply_files(paths, "", False, True)
        self.assertIn("%s: applied" % paths[1], out.getvalue())
        self.assertEqual(layer_of(self.path)["rooms"]["mume:1"]["local"]["was"], [9.0, 3.0, 0.0])
        with open(self.path, "rb") as handle:
            batch = handle.read()
        with open(self.path, "wb") as handle:
            handle.write(initial)
        self.one_by_one(paths)
        with open(self.path, "rb") as handle:
            self.assertEqual(handle.read(), batch)

    def test_a_spec_is_applied_where_its_room_stands_wrong_or_no_record_holds_it(self):
        spec = self.room_spec("one", 1)
        self.apply_spec(spec, force=True)
        room = {"key": "mume:1", "base": [2, 3, 0], "base_frame": "space:s", "at": [0.0, 0.0, 0.0], "lost": [], "clashes": [], "dead": []}
        self.assertEqual(pbh.why_not_held(spec, "", lambda: {"rooms": {"1": room}}), "")
        for other in ({"base": [3, 3, 0]}, {"base_frame": "space:other"}, {"lost": ["its base moved"]}, {"clashes": ["1 and 9"]}, {"error": "no such room"}):
            self.assertIn("another base or frame", pbh.why_not_held(spec, "", lambda other=other: {"rooms": {"1": dict(room, **other)}}), other)
        self.assertIn("not judged: the probe failed", pbh.why_not_held(spec, "", lambda: sys.exit("the probe failed")))
        with self.assertRaises(SystemExit):
            pbh.why_not_held(spec, "", lambda: sys.exit(143))
        os.unlink(os.path.join(pbh.APPLIED, "one.json"))
        self.assertIn("not all of it was applied", pbh.why_not_held(spec, "", lambda: {"rooms": {"1": room}}))

    def test_a_spec_whose_space_leaves_an_older_line_dead_is_not_held(self):
        spec = {"name": "house", "who": "the user", "spaces": {"space:house": {"rooms": ["map:8"], "display": "miniature", "evidence": "H: a house"}}}
        self.apply_spec(spec, force=True)
        room = {"key": "mume:8", "base": [9, 3, 0], "base_frame": "space:house", "at": [0.0, 0.0, 0.0], "lost": [], "clashes": [], "dead": []}
        self.assertEqual(pbh.why_not_held(spec, "", lambda: {"rooms": {"8": room}}), "")
        layer = layer_of(self.path)
        layer["rooms"]["mume:8"] = {"position": {"at": [1, 1, 0], "was": [1, 1, 0], "evidence": "an older line"}}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        dead = [{"field": "position", "frame": "", "reason": "it stands in a miniature now"}]
        self.assertIn("dead", pbh.why_not_held(spec, "", lambda: {"rooms": {"8": dict(room, dead=dead)}}))

    def test_a_malformed_spec_still_puts_back_the_layer_a_kill_left_half_written(self):
        with open(self.path) as handle:
            whole = handle.read()
        with open(pbh.backup_path(), "w") as handle:
            handle.write(whole)
        with open(self.path, "w") as handle:
            handle.write("{}")
        broken = os.path.join(self.dir.name, "broken.json")
        with open(broken, "w") as handle:
            handle.write("{")
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()), self.assertRaises(ValueError):
            pbh.apply_files([broken], "", False, True)
        with open(self.path) as handle:
            self.assertEqual(handle.read(), whole)

    def test_the_keys_come_from_the_map_and_a_missing_room_stops(self):
        real, seed = self.saved[1], types.SimpleNamespace(rooms=[types.SimpleNamespace(id=1, key="mume:77"), types.SimpleNamespace(id=2, key="mm:2")])
        with mock.patch.object(pbh.map_seed, "read_cached", return_value=seed):
            self.assertEqual(real({"1", "2"}), {"1": "mume:77", "2": "mm:2"})
            with self.assertRaisesRegex(SystemExit, "No room 3 in this map"):
                real({"1", "3"})

    def test_the_order_stays_and_the_layer_bytes_equal_the_old_loop(self):
        specs = [self.room_spec("one", 1), self.room_spec("two", 2), self.room_spec("three", 3), self.room_spec("four", 4)]
        paths = self.write_specs(*specs)
        for spec in specs[:1] + specs[2:3]:
            self.apply_spec(spec, force=True)
        with open(self.path, "rb") as handle:
            initial = handle.read()
        order = [paths[1], paths[0], paths[3], paths[2]]
        self.held_probe()
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            pbh.apply_files(order, "", False, True)
        lines = [line for line in out.getvalue().splitlines() if line.endswith(": applied") or line.endswith(": held already")]
        self.assertEqual(lines, [order[0] + ": applied", order[1] + ": held already", order[2] + ": applied", order[3] + ": held already"])
        with open(self.path, "rb") as handle:
            batch = handle.read()
        with open(self.path, "wb") as handle:
            handle.write(initial)
        self.one_by_one(order)
        with open(self.path, "rb") as handle:
            self.assertEqual(handle.read(), batch)

    def test_a_failure_in_the_middle_leaves_the_layer_before_that_spec(self):
        specs = [self.room_spec("first", 1), self.room_spec("middle", 2), self.room_spec("last", 3)]
        paths = self.write_specs(*specs)
        with open(self.path, "rb") as handle:
            initial = handle.read()
        self.held_probe()
        pbh.apply(copy.deepcopy(specs[0]), "", False, True)
        with open(self.path, "rb") as handle:
            after_first = handle.read()
        with open(self.path, "wb") as handle:
            handle.write(initial)
        normal = pbh.bases

        def failing(ids):
            if "2" in ids:
                raise SystemExit("the base probe failed")
            return normal(ids)

        pbh.bases = failing
        with self.assertRaises(SystemExit):
            pbh.apply_files(paths, "", False, True)
        with open(self.path, "rb") as handle:
            self.assertEqual(handle.read(), after_first)
        self.assertFalse(os.path.exists(pbh.backup_path()))

    def test_every_spec_that_cannot_be_applied_is_named_and_nothing_after_the_first_stays(self):
        specs = [self.room_spec("first", 1), self.room_spec("middle", 2), self.room_spec("good", 3), self.room_spec("last", 4)]
        paths = self.write_specs(*specs)
        self.held_probe()
        normal, applied = pbh.bases, pbh.APPLIED

        def failing(ids):
            if {"2", "4"} & set(ids):
                raise SystemExit("no base for " + " ".join(sorted(ids)))
            return normal(ids)

        pbh.bases = failing
        out = io.StringIO()
        with contextlib.redirect_stdout(out), self.assertRaises(SystemExit) as stop:
            pbh.apply_files(paths, "", False, True)
        for path in (paths[1], paths[3]):
            self.assertIn(path + ": FAILED: no base for", out.getvalue())
            self.assertIn(path, str(stop.exception.code))
        self.assertNotIn(paths[2] + ": applied", out.getvalue())
        self.assertEqual(set(layer_of(self.path)["rooms"]) & {"mume:1", "mume:2", "mume:3", "mume:4"}, {"mume:1"})
        self.assertEqual(pbh.APPLIED, applied)
        self.assertEqual(os.listdir(applied), ["first.json"])
        self.assertFalse(os.path.exists(pbh.trial_path()))

    def test_a_kill_during_the_trials_is_undone_by_the_next_apply(self):
        with open(self.path) as handle:
            whole = handle.read()
        with open(pbh.trial_path(), "w") as handle:
            handle.write(whole)
        with open(self.path, "w") as handle:
            handle.write("{}")
        pbh.apply_files([], "", False, True)
        with open(self.path) as handle:
            self.assertEqual(handle.read(), whole)

    def test_a_signal_stops_at_once_and_tries_nothing_more(self):
        paths = self.write_specs(self.room_spec("one", 1), self.room_spec("two", 2))
        self.held_probe()

        def stopped(ids):
            sys.exit(143)

        pbh.bases = stopped
        out = io.StringIO()
        with contextlib.redirect_stdout(out), self.assertRaises(SystemExit) as stop:
            pbh.apply_files(paths, "", False, True)
        self.assertEqual(stop.exception.code, 143)
        self.assertNotIn(paths[1], out.getvalue())

    def test_first_apply_and_a_plain_re_apply_refuse_nothing(self):
        self.assertNotIn("refused", self.apply())
        first = layer_of(self.path)
        self.assertTrue(first["rooms"]["mume:1"]["local"]["evidence"].endswith(TAG))
        self.assertNotIn("refused", self.apply())
        self.assertEqual(layer_of(self.path), first)

    def test_a_line_a_hand_rewrote_is_kept_without_force(self):
        self.apply()
        layer = layer_of(self.path)
        layer["rooms"]["mume:1"]["local"]["at"] = [9, 9, 0]
        layer["rooms"]["mume:1"]["local"]["evidence"] = "a later hand note (the user, 2026-10-22)"
        layer["spaces"]["space:s2"]["frame"] = {"base": [1, 1, 0]}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        report = self.apply()
        self.assertIn("rooms mume:1 local", report)
        self.assertIn("spaces space:s2", report)
        kept = layer_of(self.path)
        self.assertEqual(kept["rooms"]["mume:1"]["local"], layer["rooms"]["mume:1"]["local"])
        self.assertEqual(kept["spaces"]["space:s2"], layer["spaces"]["space:s2"])
        # what the hand did not touch is still the spec's to rewrite
        self.assertEqual(kept["rooms"]["mume:1"]["size"]["cells"], [0.5, 1.0])

    def test_force_takes_them(self):
        self.apply()
        layer = layer_of(self.path)
        layer["rooms"]["mume:1"]["local"]["evidence"] = "a later hand note"
        layer["spaces"]["space:s2"]["frame"] = {"base": [1, 1, 0]}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        self.assertNotIn("refused", self.apply(force=True))
        taken = layer_of(self.path)
        self.assertTrue(taken["rooms"]["mume:1"]["local"]["evidence"].endswith(TAG))
        self.assertEqual(taken["spaces"]["space:s2"]["frame"], {"base": [1, 1, 0]})  # FIX.681: a key the line does not name stays

    def test_an_entry_a_hand_removed_is_not_brought_back(self):
        self.apply()
        layer = layer_of(self.path)
        del layer["spaces"]["space:s2"]
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        self.assertIn("spaces space:s2", self.apply())
        self.assertNotIn("space:s2", layer_of(self.path)["spaces"])

    def test_into_a_rekey_wrote_is_kept_and_an_unchanged_re_apply_is_a_no_op(self):
        spec = copy.deepcopy(SPEC)
        spec["spaces"]["space:s2"]["front"] = "mume:1 west"
        self.apply_spec(spec)
        layer = layer_of(self.path)
        layer["spaces"]["space:s2"]["into"] = "mume:2"
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        report = self.apply_spec(spec)
        self.assertNotIn("refused", report)
        self.assertEqual(layer_of(self.path)["spaces"]["space:s2"]["into"], "mume:2")

    def test_a_field_the_spec_no_longer_states_is_put_back_and_listed(self):
        self.apply()
        spec = copy.deepcopy(SPEC)
        del spec["rooms"][0]["size"]
        report = self.apply_spec(spec)
        self.assertIn("rooms mume:1 size (dropped)", report)
        self.assertIn("size", layer_of(self.path)["rooms"]["mume:1"])
        self.assertNotIn("(dropped)", self.apply_spec(spec, force=True))
        self.assertNotIn("size", layer_of(self.path)["rooms"]["mume:1"])

    def test_force_keeps_the_fields_a_spec_does_not_name(self):
        # A space whose rooms, note, floor and name came from retired Pandora (plain hand-layer fields now), as MAPEDIT.79's.
        layer = layer_of(self.path)
        layer["spaces"]["space:s2"] = {"rooms": ["map:1", "map:2"], "note": "kept", "floor": 3, "name": "Barrow",
                                       "display": "miniature", "origin": "hand", "evidence": "old " + TAG}
        layer["rooms"]["mume:1"] = {"name": "Barrow door", "note": "mine"}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        spec = copy.deepcopy(SPEC)
        spec["spaces"]["space:s2"] = {"display": "miniature", "evidence": "S: a miniature"}
        for force in (False, True):
            self.apply_spec(spec, force=force)
            space = layer_of(self.path)["spaces"]["space:s2"]
            for field in ("rooms", "note", "floor", "name"):
                self.assertEqual(space[field], layer["spaces"]["space:s2"][field], (force, field))
            self.assertEqual(layer_of(self.path)["rooms"]["mume:1"]["note"], "mine")
            self.assertEqual(layer_of(self.path)["rooms"]["mume:1"]["name"], "Barrow door")

    def test_force_keeps_what_another_wrote_on_a_space_the_spec_takes_over(self):
        # FIX.593: a forced apply over a space an earlier tool wrote took its way in (the Dunland village) and its model at
        # the stairwell (the catacomb at 4574), which the spec never named.
        layer = layer_of(self.path)
        layer["spaces"]["space:s2"] = {"rooms": ["map:1"], "display": "miniature", "front": "mume:9 west",
                                       "stairwell_model": "res://x.glb", "origin": "hand", "evidence": "MAPEDIT.593 arrows (other tool)"}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        spec = copy.deepcopy(SPEC)
        spec["spaces"]["space:s2"] = {"rooms": ["map:1"], "display": "instance", "evidence": "S: an instance"}
        self.apply_spec(spec, force=True)
        space = layer_of(self.path)["spaces"]["space:s2"]
        self.assertEqual((space["display"], space["front"], space["stairwell_model"]), ("instance", "mume:9 west", "res://x.glb"))

    def test_a_specs_space_takes_its_rooms_dead_lines_out(self):
        # FIX.593: MAPEDIT.854's legend homes left their rooms' places in Rivendell's frame, lost on every load.
        layer = layer_of(self.path)
        layer["rooms"]["mume:1"] = {"local": {"space": "space:old", "at": [1, 1, 0], "evidence": "FIX.52 (other spec)"},
                                    "boundaries": {"north": "rock"}}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        self.dead = {"1": [{"field": "local", "frame": "space:old", "reason": "room_not_in_frame"}]}
        spec = copy.deepcopy(SPEC)
        spec["rooms"] = []
        out = self.apply_spec(spec)
        room = layer_of(self.path)["rooms"]["mume:1"]
        self.assertNotIn("local", room)
        self.assertEqual(room["boundaries"], {"north": "rock"})
        self.assertIn("took out 1 older lines", out)

    def test_check_accepts_float_and_string_watch_ids(self):
        self.assertEqual([pbh.room_id(value) for value in (8172, 8172.0, "8172", "8172.0", "map:8172")], ["8172"] * 5)
        self.assertEqual(pbh.rooms_checked({"rooms": [], "watch": [8172.0, "9", 3]}), {"8172", "9", "3"})

    def specs_and_layout(self):
        specs = {"one": {"rooms": [{"room": "map:1"}], "watch": [2]},
                 "two": {"spaces": {"space:b": {"rooms": ["map:3", "mume:77"]}}},
                 "three": {"watch": [2, 4]}}
        paths = []
        for name, spec in specs.items():
            paths.append(os.path.join(self.dir.name, name + ".json"))
            with open(paths[-1], "w") as handle:
                json.dump(spec, handle)
        room = {"name": "A Room", "at": [1, 2], "size": [1, 1], "frame": "world", "space": "world", "sub_storey": None,
                "exits": [], "clashes": [], "stale": [], "lost": []}
        rooms = {"1": dict(room, frame="space:a", space="space:a", clashes=["1 and 9"]), "2": dict(room, stale=["its frame is gone"]),
                 "3": dict(room, frame="space:b", space="space:b",
                           exits=[{"dir": "east", "to": "9", "name": "B Room", "at": [5, 5], "frame": "world", "meets": False}]),
                 "4": {"error": "no such room"}}
        asked = []

        def layout(ids):
            asked.append(set(ids))
            return {"rooms": {id: rooms[id] for id in ids},
                    "spaces": {rooms[id]["space"]: "a record" for id in ids if rooms[id].get("space", "world") != "world"},
                    "warnings": ["Space c says something"], "unbound": ["space:gone"]}
        pbh.probe = layout
        return paths, asked

    def test_many_specs_ask_for_one_layout_and_report_as_each_alone(self):
        paths, asked = self.specs_and_layout()
        alone, problems = {}, 0
        for path in paths:
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                problems += pbh.check_files([path])
            alone[os.path.basename(path)[:-len(".json")]] = out.getvalue()
        self.assertEqual(asked, [{"1", "2"}, {"3"}, {"2", "4"}])
        asked.clear()
        logs = os.path.join(self.dir.name, "logs")
        self.assertEqual(pbh.check_files(paths, logs), problems)
        self.assertEqual(asked, [{"1", "2", "3", "4"}])
        together = {}
        for name in alone:
            with open(os.path.join(logs, "check-%s.log" % name)) as handle:
                together[name] = handle.read()
        self.assertEqual(together, alone)
        self.assertEqual(len(os.listdir(logs)), len(paths))

    def test_two_specs_of_one_name_are_refused(self):
        paths, asked = self.specs_and_layout()
        other = os.path.join(self.dir.name, "other")
        os.makedirs(other)
        with open(os.path.join(other, "one.json"), "w") as handle:
            json.dump({"watch": [4]}, handle)
        with self.assertRaisesRegex(SystemExit, "two specs are named one"):
            pbh.check_files([*paths, os.path.join(other, "one.json")], os.path.join(self.dir.name, "logs"))
        self.assertEqual(asked, [])

    def test_a_layout_that_fails_leaves_no_report(self):
        paths, _asked = self.specs_and_layout()
        pbh.probe = lambda ids: sys.exit("the probe failed")
        logs = os.path.join(self.dir.name, "logs")
        with self.assertRaises(SystemExit):
            pbh.check_files(paths, logs)
        self.assertFalse(os.path.exists(logs) and os.listdir(logs))

    # One rule for which lost line counts (pbh.known_lost()): check() says a known lost place (data/lost_places_known.json) and
    # does not count it, as apply's guard() does; a new lost line, a stale line and a clash count (bake1204b's preflight, 37926).
    def test_check_and_guard_read_the_known_lost_list_alike(self):
        known = os.path.join(self.dir.name, "known.json")
        with open(known, "w") as handle:
            json.dump({"rooms": {"mume:70": "moved_by_map", "71": "room_not_in_frame"}}, handle)
        moved = "the base of the room moved from (106, -205, -6) to (91, -233, 0) in space:a; the hand's position still applies"
        room = {"name": "A Room", "at": [1, 2], "size": [1, 1], "frame": "space:a", "space": "space:a", "sub_storey": None,
                "exits": [], "clashes": []}
        rooms = {"70": dict(room, key="mume:70", stale=[], lost=[moved]),
                 "71": dict(room, key="mume:71", stale=["its place was made in space:b"], lost=["its place was made in space:b"]),
                 "72": dict(room, key="mume:72", stale=[], lost=[moved]),
                 "73": dict(room, key="mume:73", stale=["its place was made in space:b"], lost=[]),
                 "74": dict(room, key="mume:74", stale=[], lost=[], clashes=["A Room and B at 1, 2, 0"])}
        saved = (pbh.KNOWN_LOST, pbh.probe)
        spec = {"rooms": [], "watch": [70, 71, 72, 73, 74]}
        pbh.KNOWN_LOST = known
        pbh.probe = lambda ids: {"rooms": {id: rooms[id] for id in ids}, "spaces": {}, "warnings": []}
        out = io.StringIO()
        try:
            with contextlib.redirect_stdout(out):
                bad = pbh.check(spec, pbh.probe(pbh.rooms_checked(spec)))
            guarded = self.saved[4]({"rooms": [{"room": "map:" + id} for id in rooms]})  # the real guard(); setUp stubs it
        finally:
            pbh.KNOWN_LOST, pbh.probe = saved
        text = out.getvalue()
        self.assertEqual(bad, 3, text)
        self.assertEqual(text.count("KNOWN LOST"), 3, text)
        self.assertEqual(len([line for line in text.splitlines() if line.lstrip().startswith(("STALE", "LOST OR CLASH"))]), 3, text)
        self.assertEqual(guarded, ["lost: " + moved, "clash: A Room and B at 1, 2, 0"])

    # FIX.407: what a spec's applies wrote is listed (pbh.APPLIED), so an entry new to an applied spec is added while an entry a
    # hand removed is still refused.
    def extended(self):
        spec = copy.deepcopy(SPEC)
        spec["spaces"]["space:s3"] = {"rooms": ["map:2"], "display": "miniature", "evidence": "S3: a second miniature"}
        spec["rooms"][0]["fields"] = {"house_model": "res://made-up.glb"}
        spec["rooms"].append({"room": "map:2", "frame": "space:s", "at": [4.5, 3, 0],
                              "evidence": "R2: a new line"})
        return spec

    def test_entries_new_to_an_applied_spec_are_added_without_force(self):
        self.apply()
        out = self.apply_spec(self.extended())
        self.assertNotIn("refused", out)
        layer = layer_of(self.path)
        self.assertIn("space:s3", layer["spaces"])
        self.assertEqual(layer["rooms"]["mume:1"].get("house_model"), "res://made-up.glb")
        self.assertIn("local", layer["rooms"]["mume:2"])
        self.assertIn("spaces space:s3", pbh.written_by(SPEC))

    def test_a_hand_removal_is_refused_beside_an_added_entry(self):
        self.apply()
        layer = layer_of(self.path)
        del layer["spaces"]["space:s2"]
        layer["rooms"]["mume:1"]["local"]["grow"] = "ne"
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        out = self.apply_spec(self.extended())
        self.assertIn("spaces space:s2", out)
        self.assertNotIn("space:s3", out.split("wrote")[0])
        layer = layer_of(self.path)
        self.assertNotIn("space:s2", layer["spaces"])
        self.assertIn("space:s3", layer["spaces"])
        self.assertEqual(layer["rooms"]["mume:1"]["local"].get("grow"), "ne")

    def test_force_never_puts_back_what_a_hand_removed(self):
        self.apply()
        layer = layer_of(self.path)
        del layer["spaces"]["space:s2"]
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        self.assertIn("spaces space:s2", self.apply(force=True))
        self.assertNotIn("space:s2", layer_of(self.path)["spaces"])

    def test_a_spec_applied_before_the_list_keeps_fix_256s_rule(self):
        self.apply()
        os.remove(os.path.join(pbh.APPLIED, "made-up.json"))
        out = self.apply_spec(self.extended())
        self.assertIn("spaces space:s3", out)
        self.assertNotIn("space:s3", layer_of(self.path)["spaces"])

    def test_drift_and_a_dry_run_list_nothing_as_written(self):
        pbh.drift(copy.deepcopy(SPEC), "")
        with contextlib.redirect_stdout(io.StringIO()):
            pbh.apply(copy.deepcopy(SPEC), "", True)
        self.assertIsNone(pbh.written_by(SPEC))

    def test_drift_lists_where_layer_and_spec_disagree_and_leaves_the_layer(self):
        self.apply()
        layer = layer_of(self.path)
        layer["rooms"]["mume:1"]["local"]["grow"] = "ne"
        layer["spaces"]["space:s2"]["frame"] = {"base": [1, 1, 0]}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        with open(self.path) as handle:
            text = handle.read()
        self.assertEqual(sorted(pbh.drift(copy.deepcopy(SPEC), "")),
                         [("differs", "rooms", "mume:1", "local")])  # FIX.681: the space's `frame` is no drift
        with open(self.path) as handle:
            self.assertEqual(handle.read(), text)
        self.assertEqual(pbh.LAYER, self.path)

    def test_was_is_the_layouts_base_never_a_line_or_spec_of_its_own(self):
        # FIX.501: `was` is the room's base as the layout gives it (RoomPositions.base_cell()), not an earlier line's `was`
        # nor its `at` (MAPEDIT.569 wrote the Blue Mountains stair's old `at` as its base, and the line was lost at once).
        with open(self.path, "w") as handle:
            json.dump({"schema": 4, "world": "mume", "spaces": {}, "rooms": {"mume:1": {"local": {
                "at": [2, 3, 0], "was": [2, 5, 0], "space": "space:s", "origin": "hand", "evidence": "earlier"}}}}, handle)
        self.apply_spec(copy.deepcopy(SPEC), force=True)
        self.assertEqual(layer_of(self.path)["rooms"]["mume:1"]["local"]["was"], [2.0, 3.0, 0.0])

    def test_a_lines_frame_is_the_spaces_id_as_the_layer_keys_it(self):
        # FIX.501: a space renamed in data/overlays/space_ids.json (space:mume:6745393 -> space:camp-in-the-rolling-hills) takes
        # its rooms' lines along; they named the old id and were lost
        ids = os.path.join(self.dir.name, "space_ids.json")
        with open(ids, "w") as handle:
            json.dump({"ids": {"space:mume:9": "space:camp"}}, handle)
        saved = pbh.IDS
        pbh.IDS = ids
        pbh.bases = lambda wanted: {id: {"base": [1, 3, 0], "frame": "space:camp"} for id in wanted}
        try:
            spec = copy.deepcopy(SPEC)
            spec["rooms"][0]["frame"] = "space:map:9"
            spec["spaces"] = {}
            saved_keys = pbh.stable_keys
            pbh.stable_keys = lambda wanted: {id: "mume:" + id for id in wanted} | {"1": "mume:1"}
            self.apply_spec(spec)
            pbh.stable_keys = saved_keys
        finally:
            pbh.IDS = saved
        self.assertEqual(layer_of(self.path)["rooms"]["mume:1"]["local"]["space"], "space:camp")

    def test_a_was_a_spec_states_is_ignored(self):
        # The specs written before FIX.501 still state `was`; the layout's base wins over it.
        spec = copy.deepcopy(SPEC)
        spec["rooms"][0]["was"] = [7, 7, 0]
        self.apply_spec(spec)
        self.assertEqual(layer_of(self.path)["rooms"]["mume:1"]["local"]["was"], [2.0, 3.0, 0.0])

    def test_a_line_read_in_another_frame_is_refused(self):
        pbh.bases = lambda ids: {id: {"base": [1, 1, 0], "frame": ""} for id in ids}
        with self.assertRaises(SystemExit):
            self.apply()

    def test_a_dry_run_refuses_the_exit_an_apply_would_refuse(self):
        line = lambda x: {"local": {"at": [x, 0, 0], "space": "space:s", "was": [x, 0, 0]}}
        with open(self.path, "w") as handle:
            json.dump({"schema": 4, "world": "mume", "rooms": {"mume:2": line(1)}, "spaces": {}}, handle)
        held = pathlib.Path(self.path).read_text()
        rooms = {id: pbh.hand_exits_meet.Room(id, "mume:" + id, x, 0, 0, ((way, (to,)),))
                 for id, x, way, to in (("1", 0, "east", "2"), ("2", 1, "west", "1"))}
        pbh.bases = lambda ids: {id: {"base": [0, 0, 0], "frame": "space:s"} for id in ids}
        spec = lambda at: {"name": "made-up", "who": "the user", "rooms": [{
            "room": "map:1", "frame": "space:s", "at": at, "evidence": "R: moved"}]}
        with mock.patch.object(pbh.hand_exits_meet, "map_rooms", return_value=rooms), \
                mock.patch.object(pbh.hand_exits_meet, "space_members", return_value={"mume:1": {"space:s"}}), \
                contextlib.redirect_stdout(io.StringIO()):
            pbh.apply(spec([0, 0, 0]), "", True)
            with self.assertRaises(SystemExit) as stop:
                pbh.apply(spec([1, 1, 0]), "", True)
        self.assertIn("separated: 1 2 east", str(stop.exception.code))
        self.assertEqual(pathlib.Path(self.path).read_text(), held)

    def test_lines_left_lost_or_clashing_put_the_layer_back(self):
        with open(self.path) as handle:
            text = handle.read()
        pbh.guard = lambda spec, *layers: ["clash: Narrow Pier (110713) and Shallow Shoreline (110704) at 51, -87, 0 in the world"]
        with self.assertRaises(SystemExit):
            self.apply()
        with open(self.path) as handle:
            self.assertEqual(json.loads(handle.read()), json.loads(text))

    def test_an_explicit_replacement_checks_the_held_line(self):
        earlier = dict(copy.deepcopy(SPEC), who="the user, 2026-12-08")
        self.apply_spec(earlier)
        before = layer_of(self.path)
        held = before["rooms"]["mume:1"]
        draft = {
            "name": "layout_editor_example",
            "who": earlier["who"],
            "rooms": [{"room": "map:1", "frame": "space:s", "at": [2.25, 4, 1], "size": [0.25, 1],
                       "supersedes": held, "evidence": "Verbatim user text for map:999999"}],
        }
        original_keys = pbh.stable_keys
        requested = []

        def keys(ids):
            requested.extend(ids)
            return original_keys(ids)

        changed = copy.deepcopy(before)
        changed["rooms"]["mume:1"]["local"]["evidence"] = "Changed by a hand after export"
        with open(self.path, "w") as handle:
            json.dump(changed, handle)
        with self.assertRaisesRegex(SystemExit, "changed since export"):
            self.apply_spec(draft, force=True)
        self.assertEqual(layer_of(self.path), changed)
        with open(self.path, "w") as handle:
            json.dump(before, handle)

        pbh.stable_keys = keys
        self.assertNotIn("refused", self.apply_spec(draft, force=True))
        entry = layer_of(self.path)["rooms"]["mume:1"]
        self.assertEqual(requested, ["1"])
        self.assertEqual(set(entry), {"local", "size"})
        self.assertEqual(entry["local"]["at"], [2.25, 4, 1])
        self.assertTrue(entry["local"]["evidence"].endswith(pbh.tag_of(draft)))
        self.assertEqual(entry["size"]["cells"], [0.25, 1])
        self.assertNotIn("refused", self.apply_spec(draft, force=True))

        changed = layer_of(self.path)
        changed["rooms"]["mume:1"]["local"]["evidence"] = "Changed by a hand after export"
        with open(self.path, "w") as handle:
            json.dump(changed, handle)
        self.assertIn("refused", self.apply_spec(draft, force=True))
        self.assertEqual(layer_of(self.path), changed)

    def test_an_older_spec_never_takes_a_newer_line_even_forced(self):
        """FIX.560: a package applies every spec it changed with --force; an older spec re-applied after a newer one took the
        newer's line (the castle keep's model, 2026-11-18). Forced or not, a line newer than the spec stays; a newer spec
        takes an older one's line."""
        def spec(name, date, display):
            return {"name": name, "who": "the user, %s" % date, "rooms": [],
                    "spaces": {"space:s2": {"rooms": ["map:1"], "display": display, "evidence": name}}}
        self.apply_spec(spec("old", "2026-11-07", "miniature"), force=True)
        self.apply_spec(spec("new", "2026-11-16", "instance"), force=True)
        self.assertTrue(layer_of(self.path)["spaces"]["space:s2"]["evidence"].endswith("(tools/place_by_hand.py, new)"))
        report = self.apply_spec(spec("old", "2026-11-07", "miniature"), force=True)
        self.assertIn("spaces space:s2 (newer: 2026-11-16", report)
        held = layer_of(self.path)["spaces"]["space:s2"]
        self.assertEqual((held["display"], held["evidence"][-len("new)"):]), ("instance", "new)"))

    def test_a_newer_hand_note_on_a_specs_own_line_stays_forced(self):
        """FIX.560: a hand note that added a model and its way in to a line of an old spec (the Eregion tent camp, 11-17, on
        a space of arrows.json, 10-10) is kept when that spec is forced again."""
        old = dict(copy.deepcopy(SPEC), who="the user, 2026-10-10")
        self.apply_spec(old, force=True)
        layer = layer_of(self.path)
        layer["spaces"]["space:s2"]["model"] = "res://camp.glb"
        layer["spaces"]["space:s2"]["portals"] = {"mume:1 east": {"evidence": "a hand note (the user, 2026-11-17)"}}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        self.assertIn("spaces space:s2 (newer: 2026-11-17", self.apply_spec(old, force=True))
        self.assertEqual(layer_of(self.path)["spaces"]["space:s2"]["model"], "res://camp.glb")

    def test_only_foreign_work_of_the_specs_day_or_later_is_kept(self):
        spec = {"name": "me", "who": "the user, 2026-11-07"}
        mine = "a line (the user, 2026-11-07) (tools/place_by_hand.py, me)"
        self.assertIsNone(pbh.newer({"evidence": mine, "frame": {"base": [1, 1, 0]}}, {"evidence": mine}, spec))
        self.assertIsNone(pbh.newer({"evidence": "undated hand note"}, {"evidence": mine}, spec))
        self.assertIsNone(pbh.newer({"evidence": "older (the user, 2026-10-01)"}, {"evidence": mine}, spec))
        self.assertEqual(pbh.newer({"evidence": mine + " a hand note (the user, relayed 2026-11-07)"}, {"evidence": mine}, spec),
                         "2026-11-07")
        self.assertEqual(pbh.newer({"evidence": mine, "portals": {"k": {"evidence": "hand, 2026-11-17"}}}, {"evidence": mine}, spec),
                         "2026-11-17")

    def test_an_interrupted_apply_leaves_the_layer_as_it_was(self):
        """FIX.567: the layer is written part-way (the spec's lines out) while the probes run; whatever stops the apply
        there, a failure, an interrupt or a kill, must not leave other lines of the spec gone."""
        spec = copy.deepcopy(SPEC)
        spec["rooms"].append({"room": "map:2", "frame": "space:s", "at": [4.5, 3, 0], "size": [0.5, 1], "evidence": "R2: east half"})
        self.apply_spec(spec)
        with open(self.path) as handle:
            text = handle.read()
        for stop in (KeyboardInterrupt, SystemExit, RuntimeError):
            def die(ids, stop=stop):
                raise stop()
            pbh.stable_keys = die
            with self.assertRaises(stop):
                self.apply_spec(spec)
            with open(self.path) as handle:
                self.assertEqual(handle.read(), text)
            self.assertFalse(os.path.exists(pbh.backup_path()))
            pbh.stable_keys = lambda ids: {id: "mume:" + id for id in ids}

    def test_the_next_apply_puts_back_what_a_killed_one_left(self):
        spec = copy.deepcopy(SPEC)
        self.apply_spec(spec)
        with open(self.path) as handle:
            text = handle.read()
        with open(pbh.backup_path(), "w") as handle:  # a kill: the half written file and the backup beside it
            handle.write(text)
        with open(self.path, "w") as handle:
            json.dump({"schema": 4, "world": "mume", "rooms": {}, "spaces": {}}, handle)
        self.apply_spec(spec)
        self.assertEqual(layer_of(self.path), json.loads(text))
        self.assertFalse(os.path.exists(pbh.backup_path()))

    def test_a_one_line_spec_change_changes_only_that_room(self):
        spec = copy.deepcopy(SPEC)
        for number in (2, 3):
            spec["rooms"].append({"room": "map:%d" % number, "frame": "space:s", "at": [4.5, number, 0], "size": [0.5, 1],
                                  "evidence": "R%d: east half" % number})
        self.apply_spec(spec)
        first = layer_of(self.path)
        self.apply_spec(spec)
        self.assertEqual(layer_of(self.path), first)  # unchanged spec: nothing changes
        spec["rooms"][2]["at"] = [4.5, 7, 0]
        self.apply_spec(spec)
        after = layer_of(self.path)
        changed = [id for id in set(first["rooms"]) | set(after["rooms"]) if first["rooms"].get(id) != after["rooms"].get(id)]
        self.assertEqual(changed, ["mume:3"])
        self.assertEqual(after["spaces"], first["spaces"])

    def full_space(self):
        layer = layer_of(self.path)
        layer["spaces"]["space:s2"] = {"rooms": ["map:1", "map:2"], "display": "instance", "front": "mume:9 west",
                                       "icon": "castle", "town_gate": "mume:9", "origin": "hand", "number": 7,
                                       "evidence": "months of the user's work (2026-09-25)"}
        with open(self.path, "w") as handle:
            json.dump(layer, handle)
        return copy.deepcopy(layer["spaces"]["space:s2"])

    def test_a_line_with_only_remove_and_evidence_edits_only_those_keys(self):
        # FIX.681: Fornost Erain lost display, front, icon, gate and its evidence to such a line.
        held = self.full_space()
        spec = dict(copy.deepcopy(SPEC), who="the user, 2026-11-28")
        spec["spaces"]["space:s2"] = {"remove": ["map:2"], "evidence": "S: a cellar out"}
        self.apply_spec(spec, force=True)
        space = layer_of(self.path)["spaces"]["space:s2"]
        self.assertEqual(space["remove"], ["mume:2"])
        for key in ("rooms", "display", "front", "icon", "town_gate", "number"):
            self.assertEqual(space[key], held[key], key)
        self.assertTrue(space["evidence"].startswith(held["evidence"]))
        self.assertEqual(space["evidence"].count("S: a cellar out"), 1)
        self.assertTrue(space["evidence"].endswith(TAG))

    def test_a_re_apply_does_not_repeat_the_evidence_line(self):
        self.full_space()
        spec = dict(copy.deepcopy(SPEC), who="the user, 2026-11-28")
        spec["spaces"]["space:s2"] = {"remove": ["map:2"], "evidence": "S: a cellar out"}
        self.apply_spec(spec, force=True)
        once = layer_of(self.path)
        self.apply_spec(spec, force=True)
        self.assertEqual(layer_of(self.path), once)

    def test_replace_writes_the_whole_record(self):
        self.full_space()
        spec = dict(copy.deepcopy(SPEC), who="the user, 2026-11-28")
        spec["spaces"]["space:s2"] = {"display": "miniature", "replace": True, "evidence": "S: whole"}
        self.apply_spec(spec, force=True)
        space = layer_of(self.path)["spaces"]["space:s2"]
        self.assertEqual(space["display"], "miniature")
        for key in ("front", "icon", "town_gate", "replace"):
            self.assertNotIn(key, space, key)
        self.assertNotIn("months", space["evidence"])

    def test_an_apply_that_would_drop_display_or_evidence_exits_naming_the_space(self):
        held = self.full_space()
        self.assertEqual(pbh.lost_from_space(held, {"rooms": [], "evidence": "other"}), ["display", "front", "evidence"])
        self.assertEqual(pbh.lost_from_space(held, dict(held, evidence=held["evidence"] + "; more")), [])
        spec = dict(copy.deepcopy(SPEC), who="the user, 2026-11-28")
        spec["spaces"]["space:s2"] = {"remove": ["map:2"], "evidence": "S: a cellar out"}
        before = layer_of(self.path)
        saved = pbh.merged_space
        pbh.merged_space = lambda held, written: written  # the old whole replace
        try:
            with self.assertRaises(SystemExit) as stop:
                self.apply_spec(spec, force=True)
        finally:
            pbh.merged_space = saved
        self.assertIn("space:s2", str(stop.exception))
        self.assertEqual(layer_of(self.path), before)

    def test_the_one_rule(self):
        mine = {"at": [1, 1, 0], "evidence": "x " + TAG}
        self.assertFalse(pbh.refuses(None, mine, TAG, False))
        self.assertTrue(pbh.refuses(None, mine, TAG, True))
        self.assertFalse(pbh.refuses(mine, {"at": [2, 2, 0], "evidence": "y " + TAG}, TAG, True))
        self.assertTrue(pbh.refuses(dict(mine, evidence="hand"), mine, TAG, True))
        self.assertTrue(pbh.refuses(dict(mine, grow="ne"), mine, TAG, True))
        self.assertTrue(pbh.refuses(["no evidence"], ["changed"], TAG, True))

    def test_a_drop_takes_out_only_the_value_it_names_and_a_plain_re_apply_of_its_stater_leaves_it_out(self):
        side = {"wall_kits_by_side": {"south": "a_wall"}}
        stater = {"name": "stater", "who": "the user 2026-01-01", "rooms": [{"room": "map:1", "frame": "space:s", "fields": side, "evidence": "R1: a wall"},
                                                                          self.room_spec("stater", 2)["rooms"][0]]}
        self.apply_spec(stater)
        other = dict(stater, name="other", who="the user 2026-01-02",
                     rooms=[{"room": "map:1", "frame": "space:s", "drop": {"wall_kits_by_side": {"south": "another"}}, "evidence": "R1: no wall"}])
        self.assertIn("holds another value than the spec drops", self.apply_spec(other, force=True))
        self.assertEqual(layer_of(self.path)["rooms"]["mume:1"]["wall_kits_by_side"], side["wall_kits_by_side"])
        other["rooms"][0]["drop"] = side
        self.apply_spec(other, force=True)
        self.assertNotIn("wall_kits_by_side", layer_of(self.path)["rooms"].get("mume:1", {}))
        self.assertIn("rooms mume:1 wall_kits_by_side", self.apply_spec(stater))
        self.assertNotIn("wall_kits_by_side", layer_of(self.path)["rooms"].get("mume:1", {}))


class StripOwn(unittest.TestCase):
    """FIX.435: re-applying a spec takes out only what it alone wrote; a space another spec made and this one amended stays (the
    legend homes' re-apply deleted space:elven-village, made by grey-havens, 2026-11-09)."""

    def test_a_space_another_spec_made_stays(self):
        made = "made by hand (tools/place_by_hand.py, grey-havens)"
        layer = {"spaces": {"space:village": {"evidence": made + "; amended (tools/place_by_hand.py, legend-homes)"},
                            "space:own": {"evidence": "a home (tools/place_by_hand.py, legend-homes)"}},
                 "rooms": {}}
        pbh.strip_own(layer, {"name": "legend-homes"})
        self.assertIn("space:village", layer["spaces"])
        self.assertNotIn("space:own", layer["spaces"])


class FrontPortalModel(unittest.TestCase):
    """A place's main way takes its model from the space's own `model`: the layout reads no `model` on the front portal
    (SpaceSchema.front_said()). Twelve places stood with no model drawn for it (2026-11-18)."""

    def test_a_model_on_the_front_portal_is_named(self):
        spec = {"name": "made-up", "spaces": {
            "space:a": {"front": "map:1 north", "portals": {"map:1 north": {"at": [1.0, 2.0], "model": "res://m.glb"}}},
            "space:b": {"front": "map:2 east", "model": "res://m.glb", "portals": {"map:2 east": {"at": [1.0, 2.0]}}},
            "space:c": {"front": "map:3 east", "portals": {"map:4 west": {"model": "res://m.glb"}}}}}
        self.assertEqual(pbh.front_models(spec), ["space:a"])

    def test_apply_refuses_it(self):
        spec = {"name": "made-up", "spaces": {"space:a": {"front": "map:1 north", "evidence": "E",
                                                         "portals": {"map:1 north": {"model": "res://m.glb"}}}}}
        with self.assertRaises(SystemExit) as stop:
            pbh.apply(spec, "", True)
        self.assertIn("space:a", str(stop.exception))

    def test_no_spec_and_no_layer_entry_keeps_one(self):
        folder = os.path.join(ROOT, "tools", "place_by_hand")
        wrong = []
        for name in sorted(os.listdir(folder)):
            if name.endswith(".json"):
                with open(os.path.join(folder, name)) as handle:
                    spec = json.load(handle)
                if isinstance(spec, dict):
                    wrong += ["%s %s" % (name, id) for id in pbh.front_models(spec)]
        with open(os.path.join(ROOT, "data", "overlays", "layout_hand.json")) as handle:
            wrong += ["layout_hand.json %s" % id for id in pbh.front_models(json.load(handle))]
        self.assertEqual(wrong, [])


class SpaceKinds(unittest.TestCase):
    """FIX.797 step 4: a hand line's settlement family and its icon agree (SpaceKind.agrees(), data/vocab/space_kinds.json); the
    hand's icon wins where they disagree (SpaceKind.of()'s top rung; the user, 2026-12-05), so check --kinds lists them and passes."""

    KINDS = {"settlement_families": {"village": "village", "town": "town"},
             "agrees": {"village": ["village", "town"], "town": ["town", "village"]}}

    def test_disagreement_is_a_settlement_family_with_another_icon(self):
        layer = {"spaces": {"space:a": {"family": "village", "icon": "house"}, "space:b": {"family": "village", "icon": "village"},
                            "space:c": {"family": "village"}, "space:d": {"family": "house", "icon": "cave"},
                            "space:e": {"icon": "hut"}, "space:f": {"family": "town", "icon": "hut"}}}
        self.assertEqual(pbh.kind_disagreements(layer, self.KINDS), [("space:a", "village", "house"), ("space:f", "town", "hut")])

    def test_disagreement_is_listed_not_failed(self):
        layer = {"spaces": {"space:a": {"family": "village", "icon": "house"}}}
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(pbh.check_kinds(layer), 0)
        self.assertIn("HAND ICON WINS space:a", out.getvalue())

    def test_placement_word_without_a_field_is_named(self):
        layer = {"spaces": {"space:a": {"evidence": "the L house in the north-west corner"},
                            "space:b": {"evidence": "the L house in the north-west corner", "portals": {}}}}
        self.assertEqual(pbh.unfielded_placements(layer), [("spaces", "space:a", "north-west")])

    def test_kinds_file_is_what_the_game_reads(self):
        with open(pbh.SPACE_KINDS) as handle:
            kinds = json.load(handle)
        for family, icon in kinds["settlement_families"].items():
            self.assertIn(icon, kinds["agrees"][family], family)


class SignedLines(unittest.TestCase):
    def test_the_layer_takes_the_signer_a_spec_writes(self):
        from bake.layout_py import overlay_check
        layer = {"rooms": {"mm:1": {"house_model": "res://x.front.json"}}, "spaces": {}}
        pbh.sign_models(layer, {"name": "a-spec", "who": "the user, 2026-12-26 (FEAT.633)", "rooms": [{"room": "map:1"}]}, {"1": "mm:1"})
        self.assertEqual(layer["rooms"]["mm:1"]["by"], "the user")
        for fields in (overlay_check.FIELDS, overlay_check.SPACE_FIELDS):
            self.assertEqual(fields.get("by"), "text")


if __name__ == "__main__":
    unittest.main()
