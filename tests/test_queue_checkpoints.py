import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from queue_checkpoints import checkpoints


class CheckpointTest(unittest.TestCase):
    request = 'T # vital-request {"id":"sheet-a","verb":"info","marked":true,"auto":true}'

    def reply(self, **changes):
        body = dict(id="sheet-a", text="info", status="done", complete=True, paged=False,
                    sheet={"hp": 42}, checkpoint=11, wireThrough=14)
        return "U gmcp MMapper.Input.Reply " + json.dumps(body | changes)

    def test_only_own_first_reply(self):
        rows = [self.request, self.reply(id="sheet-b"), self.reply(), self.reply()]
        self.assertEqual(list(checkpoints(rows)), [("U", 11, 3)])

    def test_godot_numbers(self):
        rows = [self.request, self.reply(checkpoint=11.0, wireThrough=11.0)]
        self.assertEqual(list(checkpoints(rows)), [("U", 11, 0)])

    def test_missing_or_untrusted(self):
        for change in (dict(checkpoint=None), dict(checkpoint=True), dict(checkpoint=2.5), dict(wireThrough=10),
                       dict(complete=False), dict(sheet={}), dict(paged=True), dict(status="failed")):
            with self.subTest(change=change):
                self.assertFalse(list(checkpoints([self.request, self.reply(**change), self.reply()])))

    def test_session_boundary(self):
        for boundary in ["T # link disconnected", "T # all-log of Indemma"]:
            self.assertFalse(list(checkpoints([self.request, boundary, self.reply()])))
