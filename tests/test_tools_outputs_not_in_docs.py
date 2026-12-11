"""D2b (docs/tasks/optimize/PLAN.md): tools read their inputs from data/ and write their reports to storage, never docs/."""
# reads: world
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402


class Reports(unittest.TestCase):
    def test_model_writeup_reads_the_coverage_list_from_the_reports_folder(self):
        import model_writeup
        with tempfile.TemporaryDirectory() as tmp, mock.patch.dict(os.environ, {"MUME_STORAGE": tmp}):
            self.assertEqual(model_writeup.coverage_rows(), {})
            folder = os.path.join(tmp, "reports", "model-coverage")
            os.makedirs(folder)
            with open(os.path.join(folder, "model-coverage-mobs.md"), "w") as f:
                f.write("## model (1)\n\n| mob | archetype | model | how |\n| --- | --- | --- | --- |\n| orc | orc | orc.glb | own |\n")
            self.assertTrue(model_writeup.coverage_rows())

    def test_special_places_defaults_its_report_to_storage(self):
        import special_places
        with tempfile.TemporaryDirectory() as tmp, mock.patch.dict(os.environ, {"MUME_STORAGE": tmp}):
            with mock.patch.object(special_places.rr, "load", side_effect=SystemExit):
                with self.assertRaises(SystemExit):
                    special_places.main(["--map", "none.xml"])
            self.assertTrue(os.path.isdir(os.path.join(tmp, "reports", "special-places")))

    def test_report_defaults_are_not_in_docs(self):
        import place_readings_apply, readings_dryrun_common
        with tempfile.TemporaryDirectory() as tmp, mock.patch.dict(os.environ, {"MUME_STORAGE": tmp}):
            for path in (place_readings_apply.OUT_DOC, readings_dryrun_common.DISAGREEMENTS):
                self.assertNotIn(os.sep + "docs" + os.sep, os.path.abspath(path) + os.sep, path)
                self.assertIn(os.sep + "reports" + os.sep, path)

    def test_a_missing_run_input_says_where_to_read(self):
        import readings_skies
        self.assertTrue(readings_skies.CLASSES.endswith(os.path.join("proofreading", "final", "classes.json")))
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(SystemExit) as stop:
                store_paths.require(os.path.join(tmp, "classes.json"))
            self.assertIn("missing input:", str(stop.exception))
            self.assertIn("PLAN.md M1", str(stop.exception))


if __name__ == "__main__":
    unittest.main()
