import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

from bake.room_tiles import kinds, produce
from bake.shared import game_file, keyed_table, paths
from bake.shared.store import Store


class Shards(unittest.TestCase):
    def setUp(self):
        self.home = Path(self.enterContext(tempfile.TemporaryDirectory()))
        self.store = Store(str(self.home / "pieces.sqlite"))
        self.addCleanup(self.store.close)
        self.enterContext(patch.object(paths, "handover_root", return_value=str(self.home)))
        self.enterContext(patch.object(kinds, "code_stamp", return_value={}))
        self.enterContext(patch.object(produce, "world_sums", return_value={}))
        self.enterContext(patch.object(produce, "step_data", return_value="data"))
        self.enterContext(patch.object(produce, "whole_parts", return_value=[]))
        self.enterContext(patch.object(produce, "POLL_S", 0))
        self.enterContext(patch.object(keyed_table, "RECORDERS", ()))
        self.calls = []
        self.logs = []
        self.children = []
        self.enterContext(patch.object(subprocess, "Popen", self.start))
        self.folder = Path(paths.handover(produce.STEP).path)

    def start(self, command, **kwargs):
        self.logs.append(kwargs["stdout"])
        child = self.calls.pop(0)
        if isinstance(child, BaseException):
            raise child
        self.children.append(child)
        return child

    def live(self):
        child = Mock(returncode=None)
        child.poll.return_value = None
        child.wait.side_effect = lambda **kwargs: self.assertTrue(self.folder.exists())
        self.calls.append(child)
        return child

    def run_shards(self):
        return produce.run(str(self.home), "map", len(self.calls), self.store, lambda line: None)

    def check_stopped(self):
        self.assertFalse(self.folder.exists())
        self.assertTrue(all(log.closed for log in self.logs))
        for child in self.children:
            child.terminate.assert_called_once()
            child.wait.assert_called()
        self.assertTrue(self.store.reader().get(kinds.HELD, "pending"))
        self.assertFalse(self.store.reader().step(produce.STEP)["code"])

    def test_second_launch_fails(self):
        self.live()
        self.calls.append(OSError("launch"))
        with self.assertRaisesRegex(OSError, "launch"):
            self.run_shards()
        self.assertEqual(len(self.logs), 2)
        self.check_stopped()

    def test_poll_interrupted(self):
        self.live().poll.side_effect = KeyboardInterrupt
        self.live()
        with self.assertRaises(KeyboardInterrupt):
            self.run_shards()
        self.check_stopped()

    def test_chunk_failure_preserved_while_stopping_siblings(self):
        slow = self.live()
        slow.wait.side_effect = [subprocess.TimeoutExpired("slot", 1), -9]
        self.live().terminate.side_effect = ProcessLookupError
        failure = ValueError("chunk")
        with patch.object(produce, "take_chunks", side_effect=failure), self.assertRaises(ValueError) as raised:
            self.run_shards()
        self.assertIs(raised.exception, failure)
        self.check_stopped()
        slow.kill.assert_called_once()
        self.assertEqual(slow.wait.call_count, 2)

    def test_cleanup_error_leaves_primary_error_and_reaps_other_children(self):
        self.live().terminate.side_effect = OSError("stop failed")
        self.live()
        self.calls.append(OSError("launch"))
        with self.assertRaisesRegex(OSError, "launch") as raised:
            self.run_shards()
        self.assertIn("stop failed", raised.exception.__notes__[0])
        self.check_stopped()

    def test_success_commits_and_closes_logs(self):
        def complete():
            (self.folder / produce.ORDER).write_bytes(game_file.encode(game_file.Strings(["11", "12"]), native=True))
            (self.folder / "shard_0.dial").write_text("dial")
            (self.folder / produce.FEET).write_bytes(game_file.encode([], native=True))
            (self.folder / "parts" / (keyed_table.PARTS_FILE + "1.txt")).touch()
            return 0

        child = Mock(returncode=0)
        child.poll.side_effect = complete
        self.calls.append(child)
        self.assertEqual(self.run_shards(), 0)
        self.assertFalse(self.folder.exists())
        self.assertTrue(self.logs[0].closed)
        child.terminate.assert_not_called()
        self.assertFalse(self.store.reader().get(kinds.HELD, "pending"))
        self.assertTrue(self.store.reader().step(produce.STEP)["code"])
