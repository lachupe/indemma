"""BAKE.2 / SS-2: the bake's code is its entries' import graph (bake/manifest.py), and the quick tile cache
(world_bake.py --surface-cache) misses when the code or anything a tile reads changes."""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake

from bake import manifest, stale  # noqa: E402


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as handle:
        handle.write(text)
    # a new mtime even on a coarse clock: the per-process cache keys on (mtime, size)
    stat = os.stat(path)
    os.utime(path, ns=(stat.st_atime_ns, stat.st_mtime_ns + 1_000_000_000))


class CodeKey(unittest.TestCase):
    def tree(self, root):
        write(os.path.join(root, "pkg", "__init__.py"), "")
        write(os.path.join(root, "pkg", "entry.py"), "from pkg import near\n\ndef late():\n    from pkg.far import x\n    return x\n")
        write(os.path.join(root, "pkg", "near.py"), "import numpy\nY = 1\n")
        write(os.path.join(root, "pkg", "far.py"), "from .deep import z\nx = z\n")
        write(os.path.join(root, "pkg", "deep.py"), "z = 2\n")
        write(os.path.join(root, "pkg", "report.py"), "R = 1\n")

    def test_the_graph_follows_late_and_relative_imports_and_stops_outside(self):
        with tempfile.TemporaryDirectory() as root:
            self.tree(root)
            names = [os.path.relpath(p, root) for p in manifest.code_files("pkg.entry", root=root)]
            self.assertEqual(sorted(names), sorted(os.path.join("pkg", n) for n in
                                                   ("__init__.py", "entry.py", "near.py", "far.py", "deep.py")))

    def test_an_imported_file_changes_the_key_and_another_does_not(self):
        with tempfile.TemporaryDirectory() as root:
            self.tree(root)
            key = manifest.code_key("pkg.entry", root=root)
            write(os.path.join(root, "pkg", "report.py"), "R = 2  # a comment\n")
            self.assertEqual(manifest.code_key("pkg.entry", root=root), key)
            write(os.path.join(root, "pkg", "deep.py"), "z = 3\n")
            self.assertNotEqual(manifest.code_key("pkg.entry", root=root), key)

    def test_a_comment_or_docstring_edit_keeps_the_key(self):
        with tempfile.TemporaryDirectory() as root:
            self.tree(root)
            key = manifest.code_key("pkg.entry", root=root)
            write(os.path.join(root, "pkg", "deep.py"), '"""What z is."""\n# the depth\nz = 2  # two\n')
            self.assertEqual(manifest.code_key("pkg.entry", root=root), key)

    def test_the_tile_runs_the_recipe_and_not_the_verifier(self):
        names = {manifest.module_name(p) for p in manifest.code_files("bake.surface_tile")}
        self.assertIn("bake/surface_recipe.py", names)
        self.assertIn("bake/surface_blades.py", names)
        self.assertIn("bake/mountain.py", names)
        self.assertNotIn("bake/verify.py", names)


class NoBytes(unittest.TestCase):
    """C1 (bake speed): bake/manifest.py and bake/verify.py describe and check a bake after the fact and shape no baked byte, so no
    bake code key and no cache's code graph holds them (manifest.NO_BYTES): an edit of either starts no stage and misses no cache."""

    # what a file of the keys' graphs may take from the two modules: records and read-backs of the bake, never a value a byte is made of
    ALLOWED = {"bake.verify": {"verify_fine", "statement_faults", "STATEMENT_SHORT"},
               "manifest": {"ARGUMENT_INPUTS", "input_sums", "write", "NO_BYTES", "code_files", "code_key", "source_bytes",
                            "INPUTS", "knobs", "PROJECT", "_file_sha", "_kernels",   # the last five: what bake/story_cache.py's key holds
                            "CODE_STOP", "CODE"},    # the piece store's step code keys (ADR 0256, D8): which modules a key holds, no byte
               # FIX.680: the snapshot runs' folder and their retention (bake/snapshots.py takes these and is itself counted)
               "snapshot_retention": {"STATE_FILES", "keep_count", "resumable", "named_runs", "needed_runs", "parents", "prune", "runs", "runs_root"}}

    def graphs(self):
        graphs = {step: manifest.code_files(*entries, stop=manifest.CODE_STOP[step]) for step, entries in manifest.CODE.items()}
        for name, entries in (("surface", ("bake.surface_bake", "bake.water_bake", "bake.fine_stage")), ("mountain", ("bake.mountain",)),
                              ("arda", ("bake.arda", "bake.arda_cache")), ("tile", ("bake.surface_tile",))):
            graphs[name] = manifest.code_files(*entries, stop=manifest.NO_BYTES)
        return graphs

    def test_no_key_graph_holds_the_record_or_the_verifier(self):
        for name, files in self.graphs().items():
            held = {os.path.basename(f) for f in files}
            self.assertFalse({"manifest.py", "verify.py", "snapshot_retention.py"} & held, name)

    def test_the_keys_really_leave_them_out(self):
        from bake import surface_resume
        self.assertEqual(manifest.NO_BYTES, ("bake.manifest", "bake.verify", "bake.snapshot_retention"))
        names = {os.path.basename(f) for f in surface_resume.surface_code()}
        self.assertNotIn("manifest.py", names)
        for step in manifest.CODE:
            self.assertTrue(set(manifest.NO_BYTES) <= set(manifest.CODE_STOP[step]), step)
        self.assertIn("bake/manifest.py", manifest.trigger_paths())     # the gate still runs the bake's checks for them
        self.assertIn("bake/verify.py", manifest.trigger_paths())
        self.assertIn("bake/snapshot_retention.py", manifest.trigger_paths())

    def test_the_code_in_the_keys_takes_only_records_from_them(self):
        import ast
        used = set()
        for files in self.graphs().values():
            for path in files:
                for node in ast.walk(ast.parse(open(path, encoding="utf-8").read())):
                    if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) and node.value.id == "manifest":
                        if node.attr != "get":              # room_reading.py's own `manifest` dict, not the module
                            used.add(("manifest", node.attr, os.path.basename(path)))
                    elif isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) and node.value.id == "snapshot_retention":
                        used.add(("snapshot_retention", node.attr, os.path.basename(path)))
                    elif isinstance(node, ast.ImportFrom) and node.module == "bake.snapshot_retention":
                        used.update(("snapshot_retention", a.name, os.path.basename(path)) for a in node.names)
                    elif isinstance(node, ast.ImportFrom) and node.module in ("bake.verify", "bake.manifest"):
                        used.update(("bake.verify" if node.module.endswith("verify") else "manifest", a.name, os.path.basename(path))
                                    for a in node.names)
        for module, name, path in sorted(used):
            self.assertIn(name, self.ALLOWED[module], "%s takes %s.%s: if it shapes a baked byte it belongs in the keys" % (path, module, name))

    def test_pixels_and_the_restart_count_and_the_retention_does_not(self):
        """The Codex review (2026-11-28): bake.snapshots was in NO_BYTES, so an edit of Pixels (the terrain reading's sampler) or of
        the restart's loading changed the terrain with the world step still fresh. Its code is in the world key; the retention is not."""
        world = [os.path.relpath(f, manifest.PROJECT).replace(os.sep, "/")
                 for f in manifest.code_files(*manifest.CODE["world"], stop=manifest.CODE_STOP["world"])]
        self.assertIn("bake/snapshots.py", world)
        self.assertNotIn("bake/snapshot_retention.py", world)
        real = manifest.source_bytes

        def key_with(edited):
            manifest._KEYS.clear()
            manifest.source_bytes = lambda path, root=manifest.ROOTS: real(path, root) + (b"#edit" if path.endswith(edited) else b"")
            try:
                return manifest.code_key(*manifest.CODE["world"], stop=manifest.CODE_STOP["world"])
            finally:
                manifest.source_bytes = real
                manifest._KEYS.clear()

        base = key_with("no-such-file.py")
        self.assertNotEqual(base, key_with("bake/snapshots.py"), "an edit of Pixels must make the world step stale")
        self.assertEqual(base, key_with("bake/snapshot_retention.py"), "an edit of the retention must start no stage")


class Declaration(unittest.TestCase):
    """BAKE.2's acceptance on the declaration: the gate's kind, the world pack, freshness and --from-stage's held inputs."""

    def test_every_kernel_native_py_compiles_is_code(self):
        """A C++ kernel counts like a C one: an edit of mountain_kernels.cpp must change every key that holds native.py."""
        kernels = {os.path.basename(k) for k in manifest._kernels(manifest.code_files("world_bake"))}
        self.assertTrue({"story_sweeps.c", "mountain_kernels.cpp"} <= kernels, kernels)

    def test_the_kind_of_a_change(self):
        triggers = manifest.trigger_paths()
        for path in ("data/overlays/heights_hand.json", "data/overlays/land_hand.json", "data/overlays/found.json", "bake/water_bake.py",
                     "data/overlays/instances_hand.json", "bake/sites.py", "bake/instance_rules.py",
                     "bake/planes_faces.py", "bake/verify.py", "bake/story_sweeps.c", "bake/mountain_kernels.cpp", "data/sides/barrier_words.json",
                     "data/world/readings/bree.jsonl.gz"):
            self.assertTrue(manifest.is_bake(path, triggers), path)
        # BAKE.10 G1: the Godot reach is its own kind, not a bake trigger
        for path in ("bake/ground/ground_ways.gd", "bake/steps/bake_load.gd", "src/shared/map/map_overlay.gd", "project.godot"):
            self.assertFalse(manifest.is_bake(path, triggers), path)
            self.assertEqual(manifest.kind_of_path(path, triggers), "godot", path)
        for path in ("data/world/exits.json", "data/world/world.json", "data/world/height_fine.bin", "bake/stale.py",
                     "src/runtime/hud/hud.gd", "docs/current/bake-pipeline.md", "tests/map_source.gd"):
            self.assertFalse(manifest.is_bake(path, triggers), path)
        self.assertTrue(manifest.is_bake("data/overlays/readings_light.json", triggers))
        self.assertTrue(manifest.is_bake("data/overlays/readings_sides.json", triggers))

    def test_the_sites_hand_is_an_input_of_the_read_stage(self):
        # FEAT.224 package 5: the hand's sites are read by bake/sites.py, which writes sites.json; since O1 at the start of the read stage,
        # with the people of every room (bake/folk.py), so the land's fronts read this bake's sites and people
        self.assertEqual(manifest.INPUTS.get("data/overlays/instances_hand.json"), "read")
        self.assertEqual(manifest.OUTPUTS["sites.json"], ("git", False))

    def test_an_input_is_listed_no_later_than_the_first_stage_whose_code_names_it(self):
        import ast
        import fnmatch
        from bake import code_stages
        order = stale.WORLD

        def listed(rel):
            if rel in manifest.INPUTS:
                return manifest.INPUTS[rel]
            for name, stage in manifest.INPUTS.items():
                if name.endswith("/") and rel.startswith(name) or "*" in name and fnmatch.fnmatch(rel, name):
                    return stage
            return None

        def data_in(node):
            return {n.value for n in ast.walk(node) if isinstance(n, ast.Constant) and isinstance(n.value, str)
                    and n.value.startswith("data/") and n.value.endswith((".json", ".json.gz"))}

        late, seen = [], set()
        for file, reached in code_stages.symbol_stages().items():
            if not file.endswith(".py"):
                continue
            with open(file, encoding="utf-8") as handle:
                tree = ast.parse(handle.read())
            held = {}
            for node in tree.body:
                if isinstance(node, (ast.Assign, ast.AnnAssign)) and data_in(node):
                    held.update({n.id: data_in(node) for n in ast.walk(node) if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Store)})
            for node in tree.body:
                if not isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) or reached.get(node.name) not in order:
                    continue
                named = data_in(node).union(*[held[n.id] for n in ast.walk(node) if isinstance(n, ast.Name) and n.id in held])
                for rel in named:
                    stage = listed(rel)
                    if stage in order:
                        seen.add(rel)
                        if order.index(stage) > order.index(reached[node.name]):
                            late.append((os.path.relpath(file, ROOT), node.name, reached[node.name], rel, stage))
        self.assertIn("data/props/wall_kits.json", seen)
        self.assertEqual(late, [])

    def test_every_input_and_every_entry_is_there(self):
        import glob
        for rel in manifest.INPUTS:
            self.assertTrue(glob.glob(os.path.join(ROOT, rel)), rel)
        for entries in manifest.CODE.values():
            for name in entries:
                self.assertIsNotNone(manifest.module_file(name), name)
        for scripts in manifest.GODOT_CODE.values():
            for rel in scripts:
                self.assertTrue(os.path.isfile(os.path.join(ROOT, rel)), rel)

    def test_the_world_pack_is_the_outputs_kept_there(self):
        import store_check
        world = dict((p[0], p[2]) for p in store_check.PACKS)["world"]
        self.assertEqual(tuple(world), manifest.pack_files("world"))
        self.assertIn("height_fine.bin", world)               # the grid is a file of the world pack (FIX.327)
        self.assertIn("height_fine.bin", manifest.OUTPUTS)

    def test_every_file_world_json_names_is_an_output(self):
        # water_sheet.bin was written and named in world.json but missing here, so the world pack shipped without it and a
        # pulled checkout drew its water flat (2026-11-01). Any .bin world.json names is an output the manifest sums.
        with open(os.path.join(ROOT, "data/world/world.json"), encoding="utf-8") as handle:
            world = json.load(handle)
        named = set()
        def walk(value):
            if isinstance(value, dict):
                for v in value.values():
                    walk(v)
            elif isinstance(value, list):
                for v in value:
                    walk(v)
            elif isinstance(value, str) and value.endswith(".bin") and "/" not in value:
                named.add(value)
        walk(world)
        self.assertIn("water_sheet.bin", named)
        for name in sorted(named):
            self.assertIn(name, manifest.OUTPUTS, name)

    def test_the_world_pack_lists_no_check_only_output(self):
        self.assertEqual(manifest.CHECK_ONLY, {"corridors.bin", "rock.bin", "far_rivers.bin"})
        for name in manifest.CHECK_ONLY:
            self.assertIn(name, manifest.OUTPUTS)                      # still declared, so the manifest sums it
            self.assertEqual(manifest.OUTPUTS[name], ("bake", False), name)
            self.assertNotIn(name, manifest.pack_files("world"), name)
            self.assertNotIn(name, manifest.release_commits(), name)

    def test_fresh_then_stale_with_the_input_named(self):
        with tempfile.TemporaryDirectory() as project:
            for rel in manifest.INPUTS:
                path = os.path.join(project, rel)
                if rel.endswith("/"):
                    write(os.path.join(path, "a.jsonl"), "{}\n")
                else:
                    write(path, "{}\n")
            out = os.path.join(project, "trial")
            write(os.path.join(out, "height.bin"), "x")
            write(os.path.join(out, "stray.txt"), "x")
            record = manifest.write(out, {"map": None}, project=project)
            self.assertEqual(record["undeclared"], ["stray.txt"])
            self.assertIn("height.bin", record["outputs"])
            self.assertTrue(stale.status(out, project=project)["fresh"])
            write(os.path.join(out, "height.bin"), "y")                # an output is not an input
            self.assertTrue(stale.status(out, project=project)["fresh"])
            write(os.path.join(project, "data", "overlays", "heights_hand.json"), '{"statements": []}\n')
            result = stale.status(out, project=project)
            self.assertFalse(result["fresh"])
            self.assertEqual(result["changed"], ["data/overlays/heights_hand.json"])

    def test_a_found_rewrite_of_the_header_time_leaves_the_bake_fresh(self):
        """BAKE.16 step 1: found.json holds no land stamp and no placement answer (found_land.json is a bake output), so only the header's
        time and the words the bake does not read may change under a fresh bake; a change of the `bake` section is stale."""
        import json
        from bake.spaces import found_read, found_bake
        found = {"found": {"made": "2026-10-29T01:19:36", "map": {"sha256": "m"}, "rules": "r",
                           "layers": {"layout_inputs": "L", "placements": "P", "bake": "L"}},
                 "bake": {"layers": "L", "spaces": {"s": 1}}, "spaces": {"a": {"name": 1}}}
        with tempfile.TemporaryDirectory() as project:
            for rel in manifest.INPUTS:
                path = os.path.join(project, rel)
                write(os.path.join(path, "a.jsonl") if rel.endswith("/") else path, "{}\n")
            path = os.path.join(project, "data", "overlays", "found.json")
            write(path, json.dumps(found))
            out = os.path.join(project, "trial")
            write(os.path.join(out, "height.bin"), "x")
            manifest.write(out, {"map": None}, project=project)
            pass2 = json.loads(json.dumps(found))
            pass2["found"]["made"] = "2026-10-29T10:15:00"
            pass2["spaces"]["a"]["name"] = 2
            write(path, json.dumps(pass2))
            self.assertTrue(stale.status(out, project=project)["fresh"], stale.status(out, project=project))
            self.assertEqual(found_read(found), found_read(pass2))
            bake = json.loads(json.dumps(pass2))
            bake["bake"]["spaces"]["s"] = 2
            write(path, json.dumps(bake))
            self.assertEqual(stale.status(out, project=project)["changed"], ["data/overlays/found.json"])
            # world.json's `found` (found_bake()'s record) carries no land stamp
            _bake, said = found_bake("map.xml", path)
            self.assertNotIn("land", said["layers"])
            self.assertEqual(said["layers"]["bake"], "L")

    def test_from_fine_field_holds_what_was_read_before_it_and_not_the_ledges(self):
        held = stale.read_before("fine_field")
        for name in ("data/overlays/found.json", "data/overlays/heights_hand.json", "arg:map", "arg:settle", "arg:readings"):
            self.assertIn(name, held)
        self.assertNotIn("arg:ledges", held)
        self.assertIn("arg:ledges", stale.read_before("write"))


class OutputsOff(unittest.TestCase):
    def test_a_bake_kept_output_may_be_absent_but_its_sum_counts_when_present(self):
        import hashlib
        good = hashlib.sha256(b"x").hexdigest()
        with tempfile.TemporaryDirectory() as folder:
            outputs = {"side_kinds.json": {"sha256": good}, "ground.bin": {"sha256": good}}
            self.assertEqual(manifest.outputs_off(folder, outputs), ["ground.bin missing"])
            for name in outputs:
                with open(os.path.join(folder, name), "wb") as handle:
                    handle.write(b"x")
            self.assertEqual(manifest.outputs_off(folder, outputs), [])
            with open(os.path.join(folder, "side_kinds.json"), "wb") as handle:
                handle.write(b"y")
            self.assertEqual(manifest.outputs_off(folder, outputs), ["side_kinds.json"])


class QuickStamp(unittest.TestCase):
    """BAKE.10: the quick world's stamp holds the Godot steps' outputs (their recorded sums), not their script keys."""

    def project(self, root, sums):
        write(os.path.join(root, "data", "world", "manifest.json"), json.dumps({"inputs": {"arg:" + n: v for n, v in sums.items()}}))

    def test_a_godot_output_sum_moves_the_stamp_and_godot_code_does_not(self):
        with tempfile.TemporaryDirectory() as root:
            self.project(root, {"settle": "a", "census": "b", "ledges": "c"})
            held = manifest.stamp_code(root)
            self.assertEqual([held["godot " + n] for n in ("settle", "census", "ledges")], ["a", "b", "c"])
            with mock.patch.object(manifest, "code_keys", side_effect=AssertionError("the stamp must not hold the Godot code keys")):
                self.assertEqual(manifest.stamp_code(root), held)
            self.project(root, {"settle": "a", "census": "b", "ledges": "d"})
            self.assertNotEqual(manifest.stamp_code(root), held)

    def test_no_manifest_is_missing_not_an_error(self):
        with tempfile.TemporaryDirectory() as root:
            self.assertEqual(manifest.stamp_code(root)["godot ledges"], "missing")
        for step in manifest.GODOT_CODE:
            self.assertNotIn(step, manifest.stamp_code(root))


class RecipeInputOnly(unittest.TestCase):
    """BAKE.3 step 3: bake.json is the recipe, an input only: no bake writes it (its `artifacts` went; the outputs' sums are
    manifest.json's, which --verify holds the files to), and the committed world.json carries no run's clock."""

    def test_no_tool_writes_the_recipe(self):
        import json
        import subprocess
        with open(os.path.join(ROOT, "data", "world", "bake.json")) as handle:
            self.assertNotIn("artifacts", json.load(handle))
        files = subprocess.run(["git", "ls-files", "tools/*.py", "tools/**/*.py", "bake/*.py"], cwd=ROOT, capture_output=True, text=True).stdout.split()
        for rel in files:
            with open(os.path.join(ROOT, rel)) as handle:
                text = handle.read()
            self.assertNotIn("record_artifact", text, rel)
            self.assertNotIn('dump("bake.json"', text, rel)
        self.assertNotIn("data/world/bake.json", manifest.release_commits())

    def test_world_json_has_no_clock(self):
        with open(os.path.join(ROOT, "tools", "world_bake.py")) as handle:
            self.assertNotIn('"timings": timings', handle.read())


class TileCache(unittest.TestCase):
    """SS-2: a tile is read from --surface-cache only when its code and every input it reads are the same."""

    @staticmethod
    def inputs(land=32.0):
        from bake import surface_bake as sb

        def room(i, x, y, terrain, f, exits=()):
            return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": list(exits), "sides": "FFFF", "name": "room"}
        box = {"west": 0, "east": 15, "south": 0, "north": 9}
        rooms = [room("1", 4, 5, "MOUNTAINS", 30.0, [("east", ["2"], [])]), room("2", 5, 5, "MOUNTAINS", 36.0, [("west", ["1"], [])]),
                 room("3", 6, 5, "FIELD", 31.0), room("4", 4, 4, "FIELD", 29.0), room("5", 9, 6, "WATER", 25.0)]
        made = sb.synthetic(box, rooms, land=land)
        made["ledges"] = []
        return made

    @staticmethod
    def cached(out):
        import pickle
        timing = out["document"]["timing"]
        return timing["tiles"], timing["tiles_cached"], pickle.dumps(out["fine"])

    def test_same_code_and_inputs_hit_with_the_same_bytes_and_a_change_misses(self):
        from bake import surface_bake as sb
        quiet = lambda m: None
        with tempfile.TemporaryDirectory() as folder:
            tiles, hits, first = self.cached(sb.build(self.inputs(), "quick", 2, quiet, cache=folder))
            self.assertGreater(tiles, 0)
            self.assertEqual(hits, 0)
            tiles, hits, again = self.cached(sb.build(self.inputs(), "quick", 2, quiet, cache=folder))
            self.assertEqual(hits, tiles)
            self.assertEqual(again, first)
            real = manifest.code_key
            with mock.patch.object(manifest, "code_key", lambda *e, **k: real(*e, **k) + "-edited"):
                _, hits, _ = self.cached(sb.build(self.inputs(), "quick", 2, quiet, cache=folder))
            self.assertEqual(hits, 0)                                 # a code edit: every tile solved again
            _, hits, _ = self.cached(sb.build(self.inputs(land=33.0), "quick", 2, quiet, cache=folder))
            self.assertEqual(hits, 0)                                 # an input every tile reads

    def test_a_field_the_old_hand_list_left_out_changes_the_digest(self):
        import numpy as np
        from bake import surface_bake as sb
        C = sb.build_constraints(self.inputs(), 1, lambda m: None)
        (ty, tx), idx = next((t, e) for t, e in C.reg.items() if e.get("plates"))
        full = {k: list(idx.get(k, ())) for k in ("plates", "corridors", "cuts", "areas", "summits", "covers")}
        win = (0, 40, 0, 40)
        B = np.zeros((40, 40))
        wet = np.zeros((40, 40), np.float32)
        T = np.full((40, 40), 0.5)
        base = sb.tile_digest(C, win, full, B, "quick", wet, T)
        self.assertEqual(sb.tile_digest(C, win, full, B, "quick", wet, T), base)
        plate = C.plates[full["plates"][0]]
        plate["along"] = "y" if plate.get("along") != "y" else "x"      # SS-2: a bridge's strip axis
        self.assertNotEqual(sb.tile_digest(C, win, full, B, "quick", wet, T), base)
        del plate["along"]
        wet2 = wet.copy()
        wet2[3, 3] = 0.9
        changed = sb.tile_digest(C, win, full, B, "quick", wet2, T)
        self.assertNotEqual(changed, sb.tile_digest(C, win, full, B, "quick", wet, T))
        T2 = T.copy()
        T2[0, 0] = 0.2
        self.assertNotEqual(sb.tile_digest(C, win, full, B, "quick", wet, T2), sb.tile_digest(C, win, full, B, "quick", wet, T))


if __name__ == "__main__":
    unittest.main()
