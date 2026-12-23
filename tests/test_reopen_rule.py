"""A landed ticket is open again for unchanged rooms only where the landing baked and the ticket's work feeds the bake."""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "tools"), str(ROOT)]
import land_stages  # noqa: E402
import room_changes  # noqa: E402

WINDOW = "src/runtime/hud/group_window.gd"
LAYOUT = "data/overlays/layout_hand.json"


def bake_kind(path):
    return "bake" if path == LAYOUT else "not"


class ReopenRule(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.top = Path(folder.name)
        self.root = self.top / "repo"
        self.root.mkdir()
        self.out = self.top / "room-changes"
        self.git("init", "-q", "-b", "main")
        self.git("config", "user.email", "t@example.invalid")
        self.git("config", "user.name", "t")
        self.base = self.commit("start", {WINDOW: "0", LAYOUT: "0", land_stages.BAKED_WORLD: "0"})

    def git(self, *args):
        return subprocess.run(["git", "-C", str(self.root), *args], capture_output=True, text=True, check=True).stdout.strip()

    def commit(self, message, files):
        for name, text in files.items():
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        self.git("add", "-A")
        self.git("commit", "-qm", message)
        return self.git("rev-parse", "HEAD")

    def branch(self, name, ident, files):
        self.git("checkout", "-q", "-b", name, self.base)
        self.commit("work", files)
        self.git("commit", "-q", "--allow-empty", "-m", f"names\n\nFixes: {ident}")
        self.git("checkout", "-q", "main")
        self.git("merge", "-q", "--no-ff", "-m", f"Merge {name}", name)

    def judge(self, rooms_after):
        head = self.git("rev-parse", "HEAD")
        files = {"plan": {"base": self.base, "tickets": {"FIX.1": ["11"], "FIX.2": ["22"]}},
                 "before": {"11": ["a"], "22": ["b"]}, "after": rooms_after}
        for name, doc in files.items():
            (self.top / f"{name}.json").write_text(json.dumps(doc))
        feed = self.top / "feed.json"
        import landing_kind
        with patch.object(room_changes, "ROOT", self.root), patch.object(room_changes, "changes_dir", lambda: self.out), \
                patch.object(landing_kind, "bake_kinds", lambda root: bake_kind), patch("builtins.print"):
            code = room_changes.main(["judge", *(f"--{n}={self.top / n}.json" for n in files), f"--head={head}", f"--feed={feed}"])
        self.assertEqual(code, 0)
        return {ident: entry["changed"] for ident, entry in json.loads(feed.read_text())["fixes"].items()}

    def both(self):
        self.branch("fix/window", "FIX.1", {WINDOW: "1"})
        self.branch("fix/layout", "FIX.2", {LAYOUT: "1"})

    def test_a_landing_without_a_bake_judges_no_unchanged_room(self):
        self.both()
        self.assertEqual(self.judge({"11": ["a"], "22": ["b"]}), {})

    def test_a_baked_no_change_is_caught_and_client_work_beside_it_is_not(self):
        self.both()
        self.commit("bake", {land_stages.BAKED_WORLD: "1"})
        self.assertEqual(self.judge({"11": ["a"], "22": ["b"]}), {"FIX.2": False})
        self.assertIs(room_changes.changed("FIX.2", self.out), False)
        self.assertIsNone(room_changes.changed("FIX.1", self.out), "the picture check decides, no pass is refused")

    def test_no_word_removes_an_older_one(self):
        self.out.mkdir()
        (self.out / "FIX.1.json").write_text(json.dumps({"landed": "old", "changed": False, "rooms": {"11": False}}))
        self.both()
        self.judge({"11": ["a"], "22": ["b"]})
        self.assertIsNone(room_changes.changed("FIX.1", self.out))

    def test_a_changed_room_keeps_its_word_without_a_bake(self):
        self.both()
        self.assertEqual(self.judge({"11": ["new"], "22": ["b"]}), {"FIX.1": True})


if __name__ == "__main__":
    unittest.main()
