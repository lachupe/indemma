# preflight: change-only
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import gate_lists  # noqa: E402


class RealGateLists(unittest.TestCase):
    def test_real_lists_are_valid_and_bounded(self):
        self.assertEqual(gate_lists.check(REAL), [])
        quick = gate_lists.parse_list(REAL / gate_lists.QUICK_LIST)
        land = gate_lists.parse_list(REAL / gate_lists.LAND_LIST)
        self.assertLessEqual(sum(1 for name, _ in quick if name.endswith(".py")), 15)
        self.assertLessEqual(sum(1 for name, _ in quick if name.endswith("_smoke")), 5)
        self.assertLessEqual(sum(1 for name, _ in land if name.endswith(".py")), 44)
        self.assertLessEqual(sum(1 for name, _ in land if name.endswith("_smoke")), 10)

    def test_a_map_edit_wakes_the_stale_readings_test(self):
        for path in ("data/map/rooms/000.txt", "data/world/readings/eregion.jsonl.gz", "bake/shared/exit_rule.py", "bake/shared/mapxml.py"):
            picked, _ = gate_lists.select([path], "quick", "python", REAL)
            self.assertIn("tests.test_readings_stale", picked, path)

    def test_a_map_edit_alone_wakes_the_places_test_at_landing(self):
        picked, _ = gate_lists.select(["data/map/rooms/000.txt"], "land", "python", REAL)
        self.assertIn("tests.test_hand_layers", picked)

    def test_quick_gate_never_calls_pick_tests(self):
        script = (REAL / "tools/quick_gate.sh").read_text(encoding="utf-8")
        self.assertNotIn("pick_tests", script)
        self.assertFalse((REAL / "tools/pick_walks.py").exists())
        self.assertFalse((REAL / "tests/landing_python.txt").exists())

    def test_scope_selection_for_real_scenarios(self):
        self.assertEqual(gate_lists.select(["docs/agents/skills.md"], "quick", "python", REAL), ([], []))
        self.assertEqual(gate_lists.select(["docs/agents/skills.md"], "quick", "godot", REAL), ([], []))
        self.assertEqual(gate_lists.select(["docs/agents/skills.md"], "land", "python", REAL), ([], []))
        self.assertEqual(gate_lists.select(["docs/agents/skills.md"], "land", "godot", REAL), ([], []))

        qp, _ = gate_lists.select(["data/overlays/layout_hand.json"], "quick", "python", REAL)
        qg, _ = gate_lists.select(["data/overlays/layout_hand.json"], "quick", "godot", REAL)
        lp, _ = gate_lists.select(["data/overlays/layout_hand.json"], "land", "python", REAL)
        lg, _ = gate_lists.select(["data/overlays/layout_hand.json"], "land", "godot", REAL)
        self.assertIn("overlay_source_smoke", qg)
        self.assertLessEqual(len(qp), 10)
        self.assertTrue({"architecture_smoke", "overlay_source_smoke"} <= set(lg))
        self.assertLessEqual(len(lp), 25)

        for drawn in ("data/house_kit/whole_houses.json", "data/house_kit/old_kit_exceptions.json", "data/house_kit/outer/homes.json",
                      "data/world/side_pieces.bin", "data/world/edges.json.gz", "data/model_doors.json", "data/props/imported_pieces.json",
                      "bake/side_pieces/side_stretches.py", "tools/old_kit.py", "tools/house_drawers.py"):
            self.assertIn("tests.test_old_kit_list", gate_lists.select([drawn], "land", "python", REAL)[0], drawn)

        store_py, _ = gate_lists.select(["data/store.json"], "land", "python", REAL)
        self.assertTrue({"tests.test_store_check", "tests.test_store_reads"} <= set(store_py))
        self.assertLessEqual(len(store_py), 20)

        status_py, _ = gate_lists.select(["tools/status_workers.py"], "land", "python", REAL)
        status_gd, _ = gate_lists.select(["tools/status_workers.py"], "land", "godot", REAL)
        self.assertIn("tests.test_status_store", status_py)
        self.assertEqual(status_gd, [])
        self.assertLessEqual(len(status_py), 15)

        wf_py, _ = gate_lists.select([".github/workflows/ci.yml"], "land", "python", REAL)
        self.assertIn("tests.test_release_sparse_checkouts", wf_py)

        cave_q, cave_qd = gate_lists.select(["bake/cave_shell/field.py", "tests/test_cave_shell.py"], "quick", "python", REAL)
        cave_l, _ = gate_lists.select(["bake/cave_shell/field.py", "tests/test_cave_shell.py"], "land", "python", REAL)
        self.assertIn("tests.test_cave_shell", cave_l)
        self.assertLessEqual(len(cave_q) + len(cave_qd), 10)
        self.assertLessEqual(len(cave_l), 36)


    def test_a_gate_script_brings_the_test_of_its_own_and_no_other_change_does(self):
        for path, module in (("tools/godot_slot.sh", "test_godot_slot"), ("tools/land.sh", "test_landing"), ("tools/changelog_split.py", "test_landing"),
                             ("tests/run_all.sh", "test_quick_gate_gate"), ("tools/place_by_hand.py", "test_place_by_hand")):
            self.assertIn("tests." + module, gate_lists.select([path], "land", "python", REAL)[0], path)
        plain, _ = gate_lists.select(["tools/status_workers.py", "bake/land/pits.py"], "land", "python", REAL)
        self.assertEqual({"tests.test_godot_slot", "tests.test_landing", "tests.test_quick_gate_gate"} & set(plain), set())

    def test_every_file_a_scope_names_exists(self):
        for scope, files in gate_lists.SCOPE_FILES.items():
            for name in files:
                self.assertTrue(list(REAL.glob(name)), "%s names %s" % (scope, name))
        for path in sorted(gate_lists.WARM_KINDS_DATA | gate_lists.WARM_KINDS_EXTRA_CODE):
            self.assertTrue((REAL / path).is_file(), "warm_kinds names %s" % path)

    def test_warm_kinds_picks_every_real_source_and_skips_unrelated(self):
        must_pick = (
            "data/creature_catalogue.json",
            "data/players/body-plan.json",
            "assets/house_parts/bree_line/wall-a.glb",
            "data/render/warm_kinds.json",
            "data/props/imported_pieces.json",
            "data/house_kit/bree_crowns.json",
            "src/runtime/world/shaders/terrain_water.gdshader",
            "src/runtime/world/shaders/fbm_tile.gdshaderinc",
            "src/runtime/world/waterfalls.gd",
            "src/runtime/houses/house_kit_crown.gd",
            "src/runtime/houses/street_dressing.gd",
            "src/runtime/app/world_hover.gd",
            "src/runtime/render/shader_warmup.gd",
            "src/runtime/render/graphics_settings.gd",
            "src/runtime/rooms/room_ways_builder.gd",
            "src/runtime/bodies/rig_pool.gd",
            "src/runtime/world/cover_settle.gd",
            "src/shared/rooms/ground_producer.gd",
            "src/runtime/core/gpu_readback.gd",
            "tools/warm_kinds_census.gd",
            "src/runtime/world/deleted_former_owner.gd",
        )
        for path in must_pick:
            picked, _ = gate_lists.select([path], "land", "godot", REAL)
            self.assertIn("warm_kinds_smoke", picked, path)

        must_skip = (
            "docs/agents/skills.md",
            "bake/cave_shell/field.py",
            "tools/status_workers.py",
            "src/runtime/launcher/launcher_window.gd",
            "assets/house_parts/bree_line/green.png",
        )
        for path in must_skip:
            picked, _ = gate_lists.select([path], "land", "godot", REAL)
            self.assertNotIn("warm_kinds_smoke", picked, path)


class GateListRules(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="gate-lists-"))
        self.addCleanup(shutil.rmtree, self.root, True)
        (self.root / "tests").mkdir(parents=True)

    def write(self, rel, text):
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def test_a_changed_shader_picks_the_compile_smoke_and_the_facts_check_at_landing(self):
        for path in ("src/runtime/world/shaders/made_up.gdshader", "src/shared/world/shaders/made_up.gdshaderinc"):
            self.assertIn("shader_compile_smoke", gate_lists.select([path], "land", "godot", REAL)[0], path)
            self.assertIn("tests.test_fact_owners", gate_lists.select([path], "land", "python", REAL)[0], path)
        self.assertNotIn("shader_compile_smoke", gate_lists.select(["src/runtime/world/made_up.gd"], "land", "godot", REAL)[0])

    def test_deferred_headers_wait_for_landing(self):
        self.write("tests/quick_tests.txt", "test_fast.py py\n")
        self.write("tests/land_tests.txt", "test_world.py py\n")
        self.write("tests/test_fast.py", "")
        self.write("tests/test_world.py", "# reads: world\n")
        self.write("tests/test_slot.py", "# runs: godot\n")
        changed = ["tools/x.py", "tests/test_world.py", "tests/test_slot.py"]
        qp, qd = gate_lists.select(changed, "quick", "python", self.root)
        lp, ld = gate_lists.select(changed, "land", "python", self.root)
        self.assertEqual(qp, ["tests.test_fast"])
        self.assertEqual(qd, ["test_slot.py", "test_world.py"])
        self.assertEqual(lp, ["tests.test_fast", "tests.test_slot", "tests.test_world"])
        self.assertEqual(ld, [])

    def test_malformed_list_raises_list_error(self):
        self.write("tests/quick_tests.txt", "test_ok.py bogus\n")
        with self.assertRaises(gate_lists.ListError):
            gate_lists.parse_list(self.root / "tests/quick_tests.txt")
        self.write("tests/quick_tests.txt", "not_a_test.py py\n")
        with self.assertRaises(gate_lists.ListError):
            gate_lists.parse_list(self.root / "tests/quick_tests.txt")


if __name__ == "__main__":
    unittest.main()
