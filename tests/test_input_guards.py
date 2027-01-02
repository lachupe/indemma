"""The bake's input guards as one list the preflight runs (tools/input_guards.py, Fable's exits3 review R4 (a)): every module under bake/
that raises a refusal class (a SystemExit subclass defined there) has a guard in GUARDS, so a stage guard can never again fire only inside
the bake (exits3 attempt 2: found.json without facts.masonry, 13 minutes into the bake); and a guard refuses here what it refuses there.

    python3 -m unittest tests.test_input_guards
"""
import ast
import atexit
import functools
import gc
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import input_guards  # noqa: E402

BAKE = os.path.join(ROOT, "bake")


@functools.cache
def bake_modules():
    """{module name: parsed tree} of every Python file under bake/, parsed once."""
    gc.disable()
    atexit.register(gc.freeze)
    out = {}
    for folder, _dirs, files in os.walk(BAKE):
        for name in files:
            if name.endswith(".py"):
                path = os.path.join(folder, name)
                module = os.path.relpath(path, ROOT)[:-3].replace(os.sep, ".")
                with open(path, encoding="utf-8") as handle:
                    out[module] = ast.parse(handle.read(), path)
    return out


def base_names(node):
    return {b.id if isinstance(b, ast.Name) else b.attr for b in node.bases if isinstance(b, (ast.Name, ast.Attribute))}


def called_name(node):
    target = node.func if isinstance(node, ast.Call) else node
    return target.id if isinstance(target, ast.Name) else target.attr if isinstance(target, ast.Attribute) else ""


class TheClass(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.modules = bake_modules()
        classes = [(m, node) for m, tree in cls.modules.items() for node in ast.walk(tree) if isinstance(node, ast.ClassDef)]
        cls.refusals = {node.name for _m, node in classes if "SystemExit" in base_names(node)}
        grew = True
        while grew:
            more = {node.name for _m, node in classes if base_names(node) & cls.refusals}
            grew = not more <= cls.refusals
            cls.refusals |= more
        cls.classes = classes

    def test_the_refusal_classes_are_found(self):
        self.assertTrue({"NoRecord", "HandLayerError"} <= self.refusals, sorted(self.refusals))

    def test_every_module_that_refuses_an_input_has_a_guard(self):
        raising = set()
        for module, tree in self.modules.items():
            for node in ast.walk(tree):
                if isinstance(node, ast.Raise) and node.exc is not None and called_name(node.exc) in self.refusals:
                    raising.add(module)
        guarded = {module for _name, _stage, module, _check in input_guards.GUARDS}
        self.assertEqual(sorted(raising - guarded), [], "a module raises a refusal of an input but GUARDS calls none of its guards")
        self.assertEqual(sorted(guarded - set(self.modules)), [], "GUARDS names a module that is not under bake/")


NOT_INPUT_GUARDS = {
    "bake.place:place": "a release folder's own check: place.py copies a finished release, no tree input",
    "bake.world_bake:bake_from": "the command line's --from-stage needs a snapshot of an earlier run, no tree input",
    "bake.world_bake:hold_people": "reads the people step's output of this run",
    "bake.world_bake:planes_stage": "the planes step's own output",
    "bake.world_bake:hand_over": "reads the surface inputs pickled earlier in this run",
    "bake.edge_land.transform_edge_land:run_step": "reads the edges step's table in the store, made earlier in the release",
    "bake.far.far_levels:GodotDraw.__call__": "the far levels' Godot run failed: an output check",
    "bake.far.far_levels:GodotDraw.driver": "the far levels' Godot run failed: an output check",
    "bake.far.far_levels:picture_sums": "reads the ground picture made earlier in the release",
    "bake.far.far_rasters:harness": "the far rasters' Godot run failed: an output check",
    "bake.inputs.area_masks:run": "step 1m's rule check of the areas against the map, made by the step itself",
    "bake.inputs.ingest:_facts": "found_layer.view() keeps only the families FACT_SPEC names, so the file cannot bring another one",
    "bake.inputs.ingest:_read": "found.json missing: the guard `found bake section` refuses that first",
    "bake.inputs.room_reading:cmd_keys": "a reading-run command's arguments, no bake stage",
    "bake.inputs.room_reading:cmd_prepare": "a reading-run command's arguments, no bake stage",
    "bake.inputs.room_reading:prompt_version": "a reading-run prompt's heading, no bake stage",
    "bake.land.area_solve:_exact": "a rule the solve finds on the hand's rises, not a file check",
    "bake.land.area_solve:_facts": "a rule the solve finds on the hand's ties, not a file check",
    "bake.land.area_solve:tie_rooms": "a rule the solve finds on the hand's facts, not a file check",
    "bake.land.fit_stage:fit_stage": "the warp's folds, an output check",
    "bake.land.knowledge:load_layer": "reads step 1t's terrain facts and step 1m's masks in the store, made earlier in the release",
    "bake.land.knowledge:load_relief": "reads step 1r's relief piece in the store, made earlier in the release",
    "bake.land.land_stage:land_stage": "the ground and heights pictures of this run disagree, an output check",
    "bake.land.solve_regions:_all_solved": "a room that its own block's window never solved, an output check",
    "bake.land.heights_step:trial": "the solve stood a room off storey 0, an output check",
    "bake.land.read_stage:settle_of": "reads the settle step's output of this run",
    "bake.land.read_stage:read_stage": "the recipe's sources on this machine: tools/preflight.py map-bound and the store check own them",
    "bake.land.readings:read_reading_facts": "reads step 2's reading facts in the store, made earlier in the release",
    "bake.room_tiles.produce:run": "the room tiles' shards disagree, an output check",
    "bake.wall_facts.produce:run": "the wall facts' Godot run failed or wrote no file, an output check",
    "bake.shared.keys:require_map_lineage": "tools/preflight.py map-bound and map-lineage run it",
    "bake.shared.paths:require": "a run input missing on this machine, named by its caller",
    "bake.shared.step_record:entry_file": "a step's recorded code is missing, a recipe fault the recipe tests hold",
    "bake.shared.step_record:tool_file": "a step's recorded code is missing, a recipe fault the recipe tests hold",
    "bake.side_pieces.side_kits:mesh_index": "the side kits' mesh index overflows, an output check",
    "bake.side_pieces.side_pieces:extras": "the side pieces' rule failures, an output check",
    "bake.tools.doors_census:world_dir": "a census tool's argument, no bake stage",
    "bake.tools.edges_proof:edited_map": "a proof tool's own edit, no bake stage",
    "bake.tools.influence:measure": "a study tool's argument, no bake stage",
    "bake.tools.pieces_proof:edit_room": "a proof tool's own edit, no bake stage",
    "bake.tools.place_walls_census:world_dir": "a census tool's argument, no bake stage",
}


def exit_message(node):
    """The argument of a `sys.exit(...)` call or a `raise SystemExit(...)` other than an exit code, else None."""
    if isinstance(node, ast.Raise) and isinstance(node.exc, ast.Call) and called_name(node.exc) == "SystemExit" \
            and isinstance(node.exc.func, ast.Name):
        args = node.exc.args
    elif isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "exit" \
            and isinstance(node.func.value, ast.Name) and node.func.value.id == "sys":
        args = node.args
    else:
        return None
    if not args or isinstance(args[0], ast.Constant) and isinstance(args[0].value, int):
        return None
    return args[0]


def plain_exits(tree):
    """{"Class.function" or "function"} of the top-level functions of `tree` that exit with a message, `main` left out: the
    command's own outcome."""
    found = set()

    def visit(node, owner, holder):
        for child in ast.iter_child_nodes(node):
            here, cls = owner, holder
            if owner is None and isinstance(child, ast.ClassDef):
                cls = child.name
            if owner is None and isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef)):
                here = "%s.%s" % (cls, child.name) if cls else child.name
            if here is not None and here.rsplit(".", 1)[-1] != "main" and exit_message(child) is not None:
                found.add(here)
            visit(child, here, cls)

    visit(tree, None, None)
    return found


def calls_within(tree):
    """{top-level function: the names of the module's own top-level functions it calls}."""
    tops = {node.name: node for node in tree.body if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))}
    return {name: {called_name(n) for n in ast.walk(node) if isinstance(n, ast.Call)} & set(tops) for name, node in tops.items()}


def guarded_functions(modules):
    """{"module:function"} the guards of GUARDS call: each name the guard's code reads in its module, and what those call there."""
    out = set()
    for _name, _stage, module, check in input_guards.GUARDS:
        calls = calls_within(modules[module])
        todo = [name for name in check.__code__.co_names if name in calls]
        while todo:
            name = todo.pop()
            if "%s:%s" % (module, name) not in out:
                out.add("%s:%s" % (module, name))
                todo.extend(calls[name])
    return out


class PlainExits(unittest.TestCase):
    """FIX.875: a stage guard written as a plain `sys.exit("...")` or `raise SystemExit("...")` joins the contract too. Each function under
    bake/ that exits with a message outside `main()` is called by a guard of GUARDS or stands in NOT_INPUT_GUARDS with its reason; that
    list only shrinks (an entry whose function no longer exits so fails until it is removed)."""

    @classmethod
    def setUpClass(cls):
        modules = bake_modules()
        cls.exits = {"%s:%s" % (module, name) for module, tree in modules.items() for name in plain_exits(tree)}
        cls.guarded = guarded_functions(modules)

    def test_the_known_guards_are_found(self):
        self.assertTrue({"bake.inputs.spaces:found_bake", "bake.land.knowledge:load_relief",
                         "bake.land.readings:read_reading_facts"} <= self.exits, sorted(self.exits))

    def test_every_plain_exit_is_a_guard_or_named_with_its_reason(self):
        left = sorted(self.exits - self.guarded - set(NOT_INPUT_GUARDS))
        self.assertEqual(left, [], "a function under bake/ exits with a message: call it from a guard in tools/input_guards.py GUARDS, "
                                   "or, when it checks no input of the tree, name it in NOT_INPUT_GUARDS with the reason")

    def test_the_list_holds_only_plain_exits_no_guard_calls(self):
        self.assertEqual(sorted(set(NOT_INPUT_GUARDS) - self.exits), [], "NOT_INPUT_GUARDS names a function that no longer exits: remove it")
        self.assertEqual(sorted(set(NOT_INPUT_GUARDS) & self.guarded), [], "NOT_INPUT_GUARDS names a function a guard calls")
        self.assertTrue(all(why.strip() for why in NOT_INPUT_GUARDS.values()))

    def test_a_new_plain_guard_is_caught(self):
        tree = ast.parse("import sys\ndef load(p):\n    sys.exit('cannot read %s' % p)\ndef main():\n    sys.exit('usage')\n"
                         "class R:\n    def go(self):\n        raise SystemExit(f'no {1}')\n    def done(self):\n        raise SystemExit(0)\n")
        self.assertEqual(plain_exits(tree), {"load", "R.go"})


class Refuses(unittest.TestCase):
    """A guard run on a tree refuses what the bake would: the probe in a temporary tree with one input broken."""

    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="input-guards-")
        os.makedirs(os.path.join(self.root, "data", "overlays"))
        os.makedirs(os.path.join(self.root, "data", "world"))
        self.map = os.path.join(self.root, "map.xml")
        with open(self.map, "w") as handle:
            handle.write("<map/>")

    def tearDown(self):
        import shutil
        shutil.rmtree(self.root, ignore_errors=True)

    def write(self, rel, text):
        with open(os.path.join(self.root, rel), "w", encoding="utf-8") as handle:
            handle.write(text)

    def verdicts(self):
        return {name: why for name, _stage, why in input_guards.run(self.map, self.root)}

    def test_found_without_masonry_facts_is_refused_as_the_bake_would(self):
        self.write("data/overlays/found.json", json.dumps({"facts": {"sky": {}}, "bake": {}}))
        said = self.verdicts()
        self.assertIn("facts.masonry", said["found facts.masonry"])
        self.assertIn("facts.chamber", said["found facts.chamber"])
        self.assertIn("no `bake` section", said["found bake section"])

    def test_found_with_the_facts_passes_those_guards(self):
        self.write("data/overlays/found.json", json.dumps({"facts": {"masonry": {}, "chamber": []}}))
        said = self.verdicts()
        self.assertEqual(said["found facts.masonry"], "")
        self.assertEqual(said["found facts.chamber"], "")

    def test_a_broken_hand_layer_is_refused(self):
        self.write("data/overlays/heights_hand.json", '{"statements": [{"id": "a"}, {"id": "a"}]}')
        self.assertIn("heights_hand.json", self.verdicts()["hand layers"])

    def test_a_readings_mode_the_solve_does_not_know_is_refused(self):
        self.write("data/world/bake.json", json.dumps({"heights": {"readings": {"mode": "loud"}}}))
        self.assertIn("loud", self.verdicts()["bake.json heights.readings"])
        self.write("data/world/bake.json", json.dumps({"heights": {"readings": {"mode": "soft"}}}))
        self.assertEqual(self.verdicts()["bake.json heights.readings"], "")

    def test_no_hand_layer_at_all_passes(self):
        self.assertEqual(self.verdicts()["hand layers"], "")

    def made_up_spaces(self):
        os.makedirs(os.path.join(self.root, "data", "props"))
        self.write("data/overlays/found.json", json.dumps({"spaces": {"space:here": {}, "space:joined": {}}}))
        self.write("data/overlays/layout_hand.json", json.dumps({"spaces": {"space:joined": {"state": "rejected"},
                                                                           "space:hand": {"rooms": ["1"]}}}))

    def test_a_wave_list_naming_unknown_spaces_is_refused_with_every_name(self):
        self.made_up_spaces()
        self.write("data/cave_shell_waves.json", json.dumps({"waves": [{"frames": ["space:here", "space:gone"]},
                                                                       {"frames": ["space:hand", "space:joined"]}]}))
        said = "\n".join(why for why in self.verdicts().values() if "cave_shell_waves.json" in why)
        self.assertIn("space:gone", said)
        self.assertIn("space:joined", said)
        self.assertNotIn("space:here", said)
        self.assertNotIn("space:hand", said)

    def test_another_hand_list_naming_an_unknown_space_is_refused_the_same_way(self):
        self.made_up_spaces()
        self.write("data/props/wall_kits.json", json.dumps({"places": {"space:here": {}, "space:gone": {}}}))
        said = "\n".join(why for why in self.verdicts().values() if "wall_kits.json" in why)
        self.assertIn("space:gone", said)

    def test_the_trees_hand_lists_name_only_spaces_that_exist(self):
        self.assertEqual([why for _name, _stage, why in input_guards.run(self.map, input_guards.ROOT) if "space:" in why], [])


if __name__ == "__main__":
    unittest.main()
