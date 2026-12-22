"""BAKE.10 C3, G1: the Godot steps' reach (bake/shared/manifest.py godot_reach(): class names, extends, preload and load at every level) and
its guard. A script in the reach that loads a script by a computed path cannot be followed, so the reach would miss code the steps run:
such a load must be on ALLOWED, with the reason it loads no script.

    python3 -m unittest tests.test_godot_reach
"""
# reads: world
import os
import re
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake.shared import manifest, way_shape  # noqa: E402
from bake import bake_inputs  # noqa: E402

# Dynamic loads in the reach, by file: models, textures, shaders, JSON and scene pieces of assets/ and data/ (no script is loaded by a
# path the code computes: scripts are named by class_name or a literal, which the reach follows). A new file here needs a reason.
ASSETS = "loads asset models, textures, shaders or data (assets/, data/) by a computed path; none carries code"
# ARCH.22b S0: the loaders of models and textures (BodyModel, MaterialLibrary, NatureKit ...) left the reach with the four cut links, so none is listed.
ALLOWED = {f: ASSETS for f in ()}
# a dynamic-load call: load( / ResourceLoader.load*( whose argument is no res:// literal; not a method (config.load, file.load, X.load) nor a declaration
_CALL = re.compile(r'(?<![.\w])load\(|\bResourceLoader\.(?:load|load_threaded_request)\(|\bset_script\(|\bGDScript\.new\(|\bget_node\(\s*"/root'
                   r'|\bEngine\.get_singleton\(|\bClassDB\.instantiate\(|\.source_code\b')
_LITERAL = re.compile(r'(?:preload|load|ResourceLoader\.load)\(\s*"res://[^"]+"\s*\)|ClassDB\.instantiate\(\s*&?"\w+"\s*\)')


def dynamic_loads(path, root=ROOT):
    """[(line number, line)] of the loads in the script at `path` that no literal names."""
    with open(os.path.join(root, path), encoding="utf-8", errors="replace") as handle:
        code = manifest._gd_strip(handle.read(), True)
    found = []
    for number, line in enumerate(code.splitlines(), 1):
        if re.match(r"\s*(?:static\s+)?func\s", line):
            continue
        rest = _LITERAL.sub("", line)
        if _CALL.search(rest):
            found.append((number, line.strip()))
    return found


class Reach(unittest.TestCase):
    def test_the_reach_follows_class_names_at_every_level(self):
        """A script two class_name hops from an entry point is in the reach (the old rule stopped after one)."""
        with tempfile.TemporaryDirectory() as root:
            def put(rel, text):
                os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
                with open(os.path.join(root, rel), "w") as handle:
                    handle.write(text)
            put("tools/entry.gd", "extends SceneTree\nfunc _init():\n\tHubA.go()\n")
            put("src/hub_a.gd", "class_name HubA\nfunc go():\n\tHubB.go()  # HubZ in a comment\n\tvar s := \"HubY in a string\"\n")
            put("src/hub_b.gd", "class_name HubB\nconst L = preload(\"res://src/leaf.gd\")\nfunc go():\n\tDeep.go()\n")
            put("src/deep.gd", "class_name Deep\nfunc go():\n\tpass\n")
            put("src/leaf.gd", "extends RefCounted\n")
            put("src/hub_z.gd", "class_name HubZ\n")
            put("src/hub_y.gd", "class_name HubY\n")
            put("src/unused.gd", "class_name Unused\n")
            put("project.godot", "[autoload]\n\nTheLog=\"*res://src/log.gd\"\n")
            put("src/log.gd", "extends Node\nconst P = preload(\"res://src/hub_z.gd\")\n")
            reach = manifest.gd_files("tools/entry.gd", root=root)
            self.assertEqual(reach, ["src/deep.gd", "src/hub_a.gd", "src/hub_b.gd", "src/hub_z.gd", "src/leaf.gd", "src/log.gd", "tools/entry.gd"])

    def test_a_shader_file_is_a_file_of_the_reach_never_a_script(self):
        with tempfile.TemporaryDirectory() as root:
            def put(rel, text):
                os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
                with open(os.path.join(root, rel), "w") as handle:
                    handle.write(text)
            put("tools/entry.gd", "extends SceneTree\n")
            put("src/look.gdshaderinc", "float look(float GroundRule) { return GroundRule; } // HubA\n")
            put("src/ground_rule.gd", "class_name GroundRule\n")
            put("src/hub_a.gd", "class_name HubA\n")
            reach = manifest.gd_files("tools/entry.gd", "src/look.gdshaderinc", root=root)
            self.assertEqual(reach, ["src/look.gdshaderinc", "tools/entry.gd"])

    def test_a_boot_resource_counts_only_by_the_scripts_it_carries(self):
        with tempfile.TemporaryDirectory() as root:
            def put(rel, text):
                os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
                with open(os.path.join(root, rel), "w") as handle:
                    handle.write(text)
            put("tools/entry.gd", "extends SceneTree\n")
            put("project.godot", "[application]\n\nboot_splash/image=\"res://assets/splash.png\"\n\n[gui]\n\n"
                "theme/custom=\"res://assets/theme.tres\"\n")
            put("assets/splash.png", "png")
            put("assets/theme.tres", "[gd_resource type=\"Theme\" format=3]\n\n[resource]\ndefault_font_size = 14\n")
            self.assertEqual(manifest.gd_files("tools/entry.gd", root=root), ["tools/entry.gd"])
            put("assets/theme.tres", "[gd_resource type=\"Theme\" format=3]\n\n[ext_resource type=\"Script\" path=\"res://src/themed.gd\" id=\"1\"]\n")
            put("src/themed.gd", "extends RefCounted\n")
            self.assertEqual(manifest.gd_files("tools/entry.gd", root=root), ["src/themed.gd", "tools/entry.gd"])

    def test_the_reach_holds_the_data_files_a_script_names(self):
        """A data file a reached script reads by a res:// literal is in the reach's data (review 2026-11-10 item 2: a word table's edit had
        landed with no bake), never its code; a folder by its files, a file of data/world/ the bake does not write; a bake output and a
        literal in a comment are not."""
        with tempfile.TemporaryDirectory() as root:
            def put(rel, text):
                os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
                with open(os.path.join(root, rel), "w") as handle:
                    handle.write(text)
            put("tools/entry.gd", 'extends SceneTree\nconst W := "res://data/vocab/words.json"\nconst F := "res://data/world/edges.json.gz"\n'
                                  'const R := "res://data/world/rule_settings.json"\n'
                                  'const D := "res://data/kits/"\n# "res://data/vocab/old.json"\n')
            for rel in ("data/vocab/words.json", "data/vocab/old.json", "data/world/edges.json.gz", "data/world/rule_settings.json",
                        "data/kits/a.json", "data/kits/b/c.json"):
                put(rel, "{}")
            self.assertEqual(manifest.gd_files("tools/entry.gd", root=root), ["tools/entry.gd"])
            self.assertEqual(manifest.gd_data("tools/entry.gd", root=root), ["data/kits/a.json", "data/kits/b/c.json", "data/vocab/words.json",
                                                                              "data/world/rule_settings.json"])

    def test_the_real_reach_is_deep_and_holds_the_entries(self):
        reach = manifest.godot_reach()
        for rel in ("bake/room_tiles/produce.gd", "bake/steps/far_tiles.gd", "project.godot"):
            self.assertIn(rel, reach)
        for rel in ("data/vocab/room_words.json", "data/props/rules.json", way_shape.TABLE):
            self.assertIn(rel, reach, "the room tiles and far steps read it")
        self.assertGreater(len(reach), 100, "the one-level rule found 44; the full reach is the layout's whole closure")
        self.assertFalse([r for r in reach if r.startswith("tests/")], "the bake must not reach a test script")
        self.assertTrue(reach - set(manifest.STEP_CODE["room_tiles"].godot))

    def test_every_script_shader_and_include_of_a_step_wakes_the_bake(self):
        triggers, reach = bake_inputs.trigger_paths(), manifest.godot_reach()
        named = {rel for row in manifest.STEP_CODE.values() for rel in row.godot}
        self.assertTrue({rel for rel in named if rel.endswith(".gdshaderinc")}, "a step draws with a shader and its includes")
        self.assertEqual(sorted(rel for rel in named if bake_inputs.kind_of_path(rel, triggers, reach) == "not"), [],
                         "the step runs again when one of these changes, and the gate and the landing would not say so")

    def test_the_kinds_are_apart(self):
        self.assertEqual(bake_inputs.kind_of_path("bake/room_tiles/room_emit.gd"), "godot")
        self.assertEqual(bake_inputs.kind_of_path("bake/world_bake.py"), "bake")
        self.assertEqual(bake_inputs.kind_of_path("tools/world_bake.py"), "not")
        self.assertEqual(bake_inputs.kind_of_path("src/runtime/hud/hud.gd"), "not")


class Guard(unittest.TestCase):
    def test_no_script_in_the_reach_loads_by_a_computed_path_unlisted(self):
        bad = {}
        seen = set()
        for rel in sorted(manifest.godot_reach()):
            if not rel.endswith(".gd"):
                continue
            found = dynamic_loads(rel)
            if found:
                seen.add(rel)
            if found and rel not in ALLOWED:
                bad[rel] = found[:3]
        self.assertFalse(bad, "a load the reach cannot follow (add the script it loads to the reach by a literal, or list the file in ALLOWED "
                              "with the reason it loads no script): %r" % bad)
        self.assertFalse(set(ALLOWED) - seen, "ALLOWED lists files with no dynamic load (or outside the reach): %s" % sorted(set(ALLOWED) - seen))

    def test_the_lint_sees_a_computed_load(self):
        with tempfile.TemporaryDirectory() as root:
            with open(os.path.join(root, "a.gd"), "w") as handle:
                handle.write('func f(p):\n\tvar a = load("res://x.gd")\n\tvar b = load(p)\n\tvar c = x.load(p)  # load(q)\n'
                             '\tvar d = ResourceLoader.load("res://" + p)\nstatic func load(a):\n\tpass\n')
            self.assertEqual([n for n, _ in dynamic_loads("a.gd", root)], [3, 5])


if __name__ == "__main__":
    unittest.main()
