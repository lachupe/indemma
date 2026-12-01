"""asset_jobs: the job folder, the task record and the newest successful task, as Meshy and Tripo keep them."""
from pathlib import Path
import json
import os
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import asset_jobs


class AssetJobsTest(unittest.TestCase):
    def test_job_dir_is_made(self):
        with tempfile.TemporaryDirectory() as store:
            path = asset_jobs.job_dir(store, "orc")
            self.assertTrue(os.path.isdir(path))
            self.assertEqual(path, os.path.join(store, "orc"))

    def test_log_appends_one_line_a_task_and_keeps_text(self):
        with tempfile.TemporaryDirectory() as store:
            asset_jobs.log(store, "orc", {"step": "preview", "note": "é"})
            asset_jobs.log(store, "orc", {"step": "refine"})
            with open(os.path.join(store, "orc", "tasks.jsonl"), encoding="utf-8") as handle:
                rows = [json.loads(line) for line in handle]
            self.assertEqual([r["step"] for r in rows], ["preview", "refine"])
            self.assertEqual(rows[0]["note"], "é")

    def test_last_task_is_the_newest_success_of_a_listed_step(self):
        with tempfile.TemporaryDirectory() as store:
            for entry in ({"step": "a", "status": "success", "id": 1}, {"step": "b", "status": "failed", "id": 2},
                          {"step": "b", "status": "success", "id": 3}, {"step": "c", "status": "success", "id": 4},
                          {"step": "a", "status": "success", "id": 5}):
                asset_jobs.log(store, "j", entry)
            self.assertEqual(asset_jobs.last_task(store, "j", ("a", "b"), "success", "tripo.py")["id"], 5)
            self.assertEqual(asset_jobs.last_task(store, "j", ("b",), "success", "tripo.py")["id"], 3)

    def test_last_task_exits_naming_the_tool(self):
        with tempfile.TemporaryDirectory() as store:
            with self.assertRaises(SystemExit) as caught:
                asset_jobs.last_task(store, "j", ("a", "b"), "success", "tripo.py")
            self.assertEqual(str(caught.exception), "tripo.py: job j has no successful a or b step yet")
            with self.assertRaises(SystemExit) as caught:
                asset_jobs.last_task(store, "j", ("preview",), "SUCCEEDED", "meshy.py", "preview")
            self.assertEqual(str(caught.exception), "meshy.py: job j has no successful preview step yet")


if __name__ == "__main__":
    unittest.main()
