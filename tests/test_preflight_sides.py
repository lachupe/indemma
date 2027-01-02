"""The preflight's side probe (tools/preflight.py sides, Fable's exits3 review R4 (b)): the world it runs the side stage on is the
release's, completed from the probe's own copy of the bake-only files (by bake key) by the manifest's recorded sums, never by a file of
other bytes; a world it cannot complete is said (NOT RUN, never a pass), and a rule failure or a crash of the stage is a red. Its line
names the world it ran on (F4).

    python3 -m unittest tests.test_preflight_sides
"""
import gzip
import hashlib
import json
import os
import shutil
import struct
import sys
import tempfile
import unittest
import zlib
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import preflight  # noqa: E402


def sha(data):
    return hashlib.sha256(data).hexdigest()


class KeptWorld(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="preflight-sides-")
        self.world = os.path.join(self.tmp, "world")
        self.store = os.path.join(self.tmp, "preflight-sides")
        os.makedirs(self.world)
        self.plan, self.check = b'{"plan": 1}', b"rock"
        outputs = {"heights.json": {"sha256": sha(b"{}")}, "sides.json": {"sha256": sha(self.plan)}, "rock.bin": {"sha256": sha(self.check)}}
        self.put(self.world, "heights.json", b"{}")
        self.put(self.world, "manifest.json", json.dumps({"key": "K1", "outputs": outputs}).encode())

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def put(self, folder, name, data):
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, name), "wb") as handle:
            handle.write(data)

    def test_probe_can_rewrite_its_copy_of_read_only_release_and_kept_files(self):
        stored = os.path.join(self.store, "K1")
        self.put(stored, "sides.json", self.plan)
        out = os.path.join(self.tmp, "out")
        inputs = [(self.world, "heights.json", b"{}"), (stored, "sides.json", self.plan)]
        for folder, name, _ in inputs:
            os.chmod(os.path.join(folder, name), 0o444)
        preflight.kept_world(self.world, out, self.store)
        for folder, name, original in inputs:
            self.assertTrue(os.stat(os.path.join(out, name)).st_mode & 0o200)
            self.put(out, name, b"probe")
            source = os.path.join(folder, name)
            self.assertFalse(os.stat(source).st_mode & 0o222)
            with open(source, "rb") as handle:
                self.assertEqual(handle.read(), original)

    def test_a_missing_bake_file_comes_from_the_store_with_the_recorded_bytes(self):
        self.put(os.path.join(self.store, "K1"), "sides.json", self.plan)
        left = preflight.kept_world(self.world, os.path.join(self.tmp, "out"), self.store)
        self.assertEqual(left, ["rock.bin"])
        with open(os.path.join(self.tmp, "out", "sides.json"), "rb") as handle:
            self.assertEqual(handle.read(), self.plan)

    def test_a_stored_file_of_other_bytes_is_never_taken(self):
        self.put(os.path.join(self.store, "K1"), "sides.json", b'{"plan": "an earlier stage"}')
        left = preflight.kept_world(self.world, os.path.join(self.tmp, "out"), self.store)
        self.assertIn("sides.json", left)
        self.assertFalse(os.path.exists(os.path.join(self.tmp, "out", "sides.json")))

    def test_a_verified_release_saves_its_bake_only_files_and_two_keys_stay(self):
        from bake.shared import manifest
        self.assertEqual(manifest.OUTPUTS["sides.json"][0], "bake")
        self.put(self.world, "sides.json", self.plan)
        self.put(self.world, "rock.bin", self.check)
        with mock.patch.object(preflight, "sides_store", return_value=self.store):
            self.assertEqual(preflight.save_sides(self.world), 1, "sides.json; rock.bin is check-only")
            for key, when in (("K2", 1.1e9), ("K3", 1e9)):      # two older bakes' folders
                os.makedirs(os.path.join(self.store, key))
                os.utime(os.path.join(self.store, key), (when, when))
            preflight.save_sides(self.world)
        self.assertEqual(sorted(os.listdir(self.store)), ["K1", "K2"])

    def test_the_line_names_the_world(self):
        record = json.load(open(os.path.join(self.world, "manifest.json")))
        self.put(self.world, "sides.json", self.plan)
        self.assertEqual(preflight.world_named(self.world, record), "the release K1")
        self.put(self.world, "heights.json", b'{"a failed bake": 1}')
        self.assertIn("as the failed bake left it (1 files", preflight.world_named(self.world, record))

    def test_no_copy_of_the_bake_files_is_not_run_never_a_pass(self):
        with mock.patch.object(preflight, "kept_world", return_value=["sides.json"]), mock.patch("builtins.print") as said:
            self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), preflight.NOT_RUN)
        self.assertIn("sides: NOT RUN", " ".join(str(c) for c in said.call_args_list))

    def test_the_copy_wears_this_codes_kit_table_and_nothing_else_changes(self):
        old = {"hall": {"base": "worked", "files": {"gate": "../old/gate.glb", "wall": "wall.glb"}}, "cave": {"files": {"gate": "../old/gate.glb"}}}
        new = {"hall": {"base": "worked", "files": {"gate": "../new/gate.glb", "wall": "wall.glb"}}, "cave": {"files": {"gate": "../old/gate.glb"}}}
        way = {"kit": "hall", "piece": "gate", "file": "old/gate", "drawn": "old/gate", "arch": "old/gate"}
        wide = {"kit": "hall", "piece": "hung", "of": "gate", "file": "look/x/gate", "arch": "old/gate"}
        other = {"kit": "cave", "piece": "gate", "file": "old/gate"}
        path = os.path.join(self.world, "edges.json.gz")
        with gzip.open(path, "wt") as handle:
            json.dump({"kit_table": old, "edges": [{"a": "1", "doorway": way}, {"a": "2", "doorway_a": wide, "doorway": other}]}, handle)
        with mock.patch("bake.room_rules.wall_kits.kit_path", side_effect=lambda own: own), \
                mock.patch("bake.edges.kit_face.model_file", side_effect=lambda own: own.replace("../", "").replace(".glb", "")):
            self.assertEqual(preflight.renew_kits(self.world, new), (1, 4))
            with gzip.open(path, "rt") as handle:
                doc = json.load(handle)
            self.assertEqual(preflight.renew_kits(self.world, new), (0, 0), "a copy with this code's table is left")
        self.assertEqual(doc["kit_table"], new)
        self.assertEqual(doc["edges"][0]["doorway"], {**way, "file": "new/gate", "drawn": "new/gate", "arch": "new/gate"})
        self.assertEqual(doc["edges"][1]["doorway_a"], {**wide, "arch": "new/gate"})
        self.assertEqual(doc["edges"][1]["doorway"], other)

    def test_a_rule_failure_or_a_crash_is_red(self):
        with mock.patch.object(preflight, "kept_world", return_value=[]), mock.patch("builtins.print"), \
                mock.patch.object(preflight, "layout_changes", return_value=[]), \
                mock.patch.object(preflight, "world_named", return_value="the release K1"), \
                mock.patch.object(preflight, "renew_kits", return_value=(0, 0)):
            with mock.patch.object(preflight, "side_rules", return_value=({"T10": 90}, 0, "  T10 failures: 90\n")):
                self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), 1)
            with mock.patch.object(preflight, "side_rules", side_effect=KeyError("dress:x:top")):
                self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), 1)
            with mock.patch.object(preflight, "side_rules", return_value=({}, 0, "")):
                self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), 0)

    def complete_record(self, **drop):
        from bake.shared import manifest
        outputs = {name: {"sha256": "x"} for name in manifest.OUTPUTS if name != "manifest.json" and name not in drop}
        return {"key": "K1", "outputs": outputs}

    def edges(self, schema, plan=None):
        import gzip
        from bake.side_pieces import side_compose
        with gzip.open(os.path.join(self.world, "edges.json.gz"), "wt", encoding="utf-8") as handle:
            json.dump({"schema": schema, "edges": []}, handle)
        self.put(self.world, "sides.json", json.dumps({"schema": side_compose.SCHEMA if plan is None else plan, "off": []}).encode())

    def test_a_kept_world_with_every_output_this_code_writes_has_no_layout_change(self):
        from bake.edges import edge_pieces
        self.edges(edge_pieces.SCHEMA)
        self.assertEqual(preflight.layout_changes(self.world, self.complete_record()), [])

    def test_an_output_the_kept_world_never_had_is_a_layout_change_and_the_side_stage_never_runs(self):
        from bake.edges import edge_pieces
        from bake.shared import manifest
        new = next(n for n in sorted(manifest.OUTPUTS) if n != "manifest.json" and n not in manifest.CHECK_ONLY)
        self.edges(edge_pieces.SCHEMA)
        record = self.complete_record(**{new: 1})
        self.assertEqual([c.split(" ")[0] for c in preflight.layout_changes(self.world, record)], [new])
        self.put(self.world, "manifest.json", json.dumps(record).encode())
        with mock.patch.object(preflight, "kept_world", return_value=[]), mock.patch("builtins.print") as said, \
                mock.patch.object(preflight, "side_rules") as rules:
            self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), preflight.LAYOUT)
        rules.assert_not_called()
        self.assertIn("sides: LAYOUT CHANGED: the kept world predates " + new, " ".join(str(c) for c in said.call_args_list))

    def test_side_rules_computes_shell_from_folder_edges_without_a_piece_store(self):
        from bake.cave_shell import shell_members
        from bake.side_pieces import side_frames, side_pieces
        missing_store = os.path.join(self.tmp, "missing-store", "pieces.sqlite")
        fake_shell = {"rooms": ["1"], "frames": ["f1"]}
        facts = {"1": {"watery": False, "sky": "underground"}}
        self.put(self.world, "rooms.json.gz", gzip.compress(json.dumps({"rooms": facts}).encode()))
        with mock.patch.dict(os.environ, {"MUME_BAKE_STORE": missing_store}), \
                mock.patch.object(shell_members, "shell_record", return_value=fake_shell) as record, \
                mock.patch.object(side_pieces, "stage", return_value=({"failures": {}}, {}, "ok")) as stage, \
                mock.patch.object(side_frames, "failures", return_value=[]):
            failures, frame_bad, text = preflight.side_rules("map.xml", self.world)
        record.assert_called_once_with(os.path.join(self.world, "edges.json.gz"), "map.xml")
        self.assertEqual((stage.call_args[0][3], stage.call_args[1]["facts"]), (fake_shell, facts))
        self.assertEqual((failures, frame_bad, text), ({}, 0, "ok"))

    def test_a_check_only_output_the_kept_world_lacks_is_no_layout_change(self):
        from bake.edges import edge_pieces
        from bake.shared import manifest
        self.edges(edge_pieces.SCHEMA)
        for name in manifest.CHECK_ONLY:
            self.assertEqual(preflight.layout_changes(self.world, self.complete_record(**{name: 1})), [])

    def test_an_edge_table_of_another_schema_is_a_layout_change(self):
        from bake.edges import edge_pieces
        self.edges(edge_pieces.SCHEMA - 1)
        changes = preflight.layout_changes(self.world, self.complete_record())
        self.assertEqual(len(changes), 1)
        self.assertTrue(changes[0].startswith("edges.json.gz"))

    def test_side_pieces_or_way_records_of_another_schema_are_a_layout_change_for_the_checks_alone(self):
        from bake.edges import edge_pieces
        from bake.side_pieces import side_pieces_file
        from bake.verification import shipped_checks
        from bake.ways import way_records
        self.edges(edge_pieces.SCHEMA)
        for name, current, written in (("side_pieces.bin", side_pieces_file.SCHEMA, lambda schema: self.side_pieces(schema)),
                                       (way_records.NAME, way_records.SCHEMA, lambda schema: gzip.compress(json.dumps({"schema": schema, "ends": {}}).encode()))):
            with self.subTest(name):
                self.put(self.world, name, written(current))
                self.assertEqual(shipped_checks.layout_changes(self.world), [])
                self.put(self.world, name, written(current - 1))
                self.put(self.world, "manifest.json", json.dumps(self.complete_record()).encode())
                with mock.patch.object(preflight, "kept_world", return_value=[]), mock.patch("builtins.print") as said:
                    codes = [preflight.probe_copy(part, "they", self.world, self.tmp)[2] for part in ("sides", "checks")]
                self.assertEqual(codes, [0, preflight.LAYOUT])
                self.assertIn("%s of schema %d (" % (name, current - 1), said.call_args[0][0])
                os.remove(os.path.join(self.world, name))

    def test_a_frame_land_of_other_water_rules_is_a_layout_change_for_the_checks(self):
        from bake.side_pieces import frame_land
        from bake.verification import shipped_checks
        now = {"schema": frame_land.SCHEMA, "water_rules": frame_land.WATER_RULES}
        for head, told in ((now, None), ({**now, "water_rules": frame_land.WATER_RULES - 1}, "water_rules"), ({"schema": frame_land.SCHEMA}, "water_rules"),
                           ({**now, "schema": frame_land.SCHEMA - 1}, "schema")):
            with self.subTest(head):
                self.put(self.world, "frame_land.bin", self.frame_land(head))
                changes = shipped_checks.layout_changes(self.world)
                self.assertEqual(len(changes), 0 if told is None else 1)
                if told:
                    self.assertIn("frame_land.bin of %s " % told, changes[0])

    def side_pieces(self, schema):
        head = json.dumps({"schema": schema, "count": 0}).encode()
        return b"SIDE" + struct.pack("<I", len(head)) + head

    def frame_land(self, head):
        head = json.dumps({**head, "frames": {}}).encode()
        return b"D" + zlib.compress(b"FLND" + struct.pack("<I", len(head)) + head)

    def test_a_side_plan_of_another_schema_is_a_layout_change_and_the_side_stage_never_runs(self):
        from bake.edges import edge_pieces
        from bake.side_pieces import side_compose
        self.edges(edge_pieces.SCHEMA, plan=side_compose.SCHEMA - 1)
        record = self.complete_record()
        changes = preflight.layout_changes(self.world, record)
        self.assertEqual(changes, ["sides.json of schema %d (this code's side plan writes %d)" % (side_compose.SCHEMA - 1, side_compose.SCHEMA)])
        self.put(self.world, "manifest.json", json.dumps(record).encode())
        with mock.patch.object(preflight, "kept_world", return_value=[]), mock.patch("builtins.print") as said, \
                mock.patch.object(preflight, "side_rules") as rules:
            self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), preflight.LAYOUT)
        rules.assert_not_called()
        self.assertIn("sides.json of schema", " ".join(str(c) for c in said.call_args_list))


if __name__ == "__main__":
    unittest.main()
