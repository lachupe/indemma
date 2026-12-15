import fcntl
import io
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import status_disk as disk


class Disk(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.lock = self.root / "bake.lock"
        self.lock.touch()
        self.trial = self.root / "perf/old"
        self.file = self.trial / "data/godot/app_userdata/Indemma/vulkan/pipelines.forward_plus.gpu.cache"
        self.make(self.file)
        self.audit = io.StringIO()
        self.now = 2000000000

    def make(self, path):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("test data")

    def check(self, paths=()):
        with patch.object(disk, "active_paths", return_value=paths):
            return disk.clean(self.root, self.lock, self.now, self.audit)

    def test_only_disposable_cache_files(self):
        gpu = self.trial / "cache/nv/GLCache" / ("a" * 32) / ("b" * 16) / ("c" * 16 + ".bin")
        self.make(gpu)
        keep = [self.file.with_name("world.bin"), self.trial / "pieces.sqlite", self.trial / "take.rgb",
                self.trial / "evidence.md", self.trial / "report.png", self.trial / "pipelines.test.cache"]
        keep.extend(self.root / area / "test" / self.file.relative_to(self.trial)
                    for area in ("releases", "keep", "bake-store", "cache", "perf/keep"))
        for path in keep:
            self.make(path)
        self.assertGreater(self.check()[0], 0)
        self.assertFalse(self.file.exists() or gpu.exists())
        self.assertTrue(all(path.exists() for path in keep))
        self.assertIn(gpu.name, self.audit.getvalue())
        self.assertEqual(self.check()[0], 0)

    def test_busy_recent_and_locked(self):
        with self.lock.open("w") as handle:
            fcntl.flock(handle, fcntl.LOCK_EX)
            self.assertIn("Deferred", self.check()[1])
        self.assertEqual(self.check([str(self.file)])[0], 0)
        with patch.object(disk, "active_paths", side_effect=PermissionError):
            with self.assertRaises(PermissionError):
                disk.clean(self.root, self.lock, self.now, self.audit)
        sibling = self.trial / "job"
        self.make(sibling)
        os.utime(sibling, (self.now, self.now))
        self.assertEqual(self.check()[0], 0)
        self.assertTrue(self.file.exists())

    def test_no_link_traversal_or_replaced_files(self):
        old = self.file.stat()
        self.file.write_text("changed")
        self.assertEqual(disk.remove(self.file, old, self.root), 0)
        alias = self.root / "protected"
        alias.hardlink_to(self.file)
        (self.root / "shots").symlink_to(self.root / "perf")
        self.assertEqual(self.check()[0], 0)
        alias.unlink()
        self.trial.rename(alias)
        self.trial.symlink_to(alias)
        self.assertEqual(self.check()[0], 0)
        self.assertTrue(self.file.exists())

    def test_daily_summary_and_alert_transitions(self):
        with patch.object(disk, "publish") as send, patch.object(disk, "clean", return_value=(0, "OK")), \
                patch.object(disk.shutil, "disk_usage") as usage:
            for i, gib in enumerate([100, 100, 59, 57, 24, 100]):
                usage.return_value.free = gib * disk.GIB
                disk.cycle(self.root, self.lock, self.root, self.now + i)
            self.assertEqual(send.call_count, 6)
            self.assertEqual(sum(bool(c.kwargs.get("alert")) for c in send.call_args_list), 2)
            disk.cycle(self.root, self.lock, self.root, self.now + 6 + disk.DAY)
            self.assertEqual(send.call_count, 7)

    def test_cleanup_report_retries_after_board_failure(self):
        with patch.object(disk, "publish", side_effect=RuntimeError), patch.object(disk, "active_paths", return_value=[]):
            with self.assertRaises(RuntimeError):
                disk.cycle(self.root, self.lock, self.root, self.now)
        with patch.object(disk, "publish") as send:
            disk.cycle(self.root, self.lock, self.root, self.now + 1)
            self.assertIn("Removed", send.call_args_list[0].args[0])
        self.assertFalse((self.root / "pending.json").exists())


if __name__ == "__main__":
    unittest.main()
