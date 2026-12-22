from __future__ import annotations

import json
import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import status_play  # noqa: E402

SESSION = "20261221-220000-play"


class PlayLog(unittest.TestCase):
    def setUp(self):
        self.storage = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.storage)
        folder = self.storage / "play-server" / SESSION
        folder.mkdir(parents=True)
        self.record = folder / "wire.jsonl"
        self.write({"n": 1, "t": 1, "from": "mume", "text": "<script>alert(1)</script>"})

    def write(self, *entries, end="\n"):
        with open(self.record, "a", encoding="utf-8") as handle:
            handle.write("\n".join(json.dumps(e) for e in entries) + end)

    def ask(self, path, query=""):
        return status_play.answer(self.storage, path, query)

    def test_lines_come_once_and_a_half_written_one_waits(self):
        first = json.loads(self.ask(f"/play/{SESSION}/lines", "since=-1")[1])
        self.assertEqual([e["n"] for e in first["lines"]], [1])
        self.write({"n": 2, "t": 2, "from": "core"}, end="")
        waiting = json.loads(self.ask(f"/play/{SESSION}/lines", f"since={first['next']}")[1])
        self.assertEqual((waiting["lines"], waiting["next"]), ([], first["next"]))
        self.write(end="\n")
        self.assertEqual([e["n"] for e in json.loads(self.ask(f"/play/{SESSION}/lines", f"since={first['next']}")[1])["lines"]], [2])

    def test_only_a_session_of_the_play_server_is_served(self):
        for path in ("/play/..", "/play/../lines", "/play/20261221-220000-none", "/play/%2e%2e/lines", f"/play/{SESSION}/client.log"):
            self.assertEqual(self.ask(path, "since=0")[0], 404, path)
        self.assertEqual(self.ask(f"/play/{SESSION}/lines", "since=x")[0], 404)
        os.symlink("/", self.storage / "play-server" / "20261221-230000-link")
        self.assertEqual([r["id"] for r in status_play.sessions(self.storage)], [SESSION])

    def test_the_words_of_players_never_enter_the_page_as_markup(self):
        self.assertNotIn(b"alert(1)", self.ask(f"/play/{SESSION}")[1])
        for word in ("innerHTML", "insertAdjacentHTML", "document.write"):
            self.assertNotIn(word, status_play.SCRIPT)
        self.assertIn(SESSION.encode(), self.ask("/play")[1])


if __name__ == "__main__":
    unittest.main()
