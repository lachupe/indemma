"""tools/meshy/meshy.py's key (2026-11-28): MESHY_API_KEY first, then ~/.config/indemma/meshy.env (where the user keeps it), then
the meshy MCP entry in ~/.claude.json. Sessions that found only the two others thought there was no key. No request is made: the
network is stubbed to fail the test if anything calls it (the user: no Meshy spending while away)."""
import importlib.util
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "meshy"))
spec = importlib.util.spec_from_file_location("meshy_tool", os.path.join(ROOT, "tools", "meshy", "meshy.py"))
meshy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(meshy)


def no_network(*_args, **_kwargs):
    raise AssertionError("meshy.py made a request while finding its key")


class Key(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.env_file = os.path.join(self.tmp.name, "meshy.env")
        patches = [mock.patch.object(meshy, "KEY_FILE", self.env_file),
                   mock.patch.dict(os.environ, {"HOME": self.tmp.name}, clear=False),
                   mock.patch.object(meshy.urllib.request, "urlopen", no_network)]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        os.environ.pop("MESHY_API_KEY", None)

    def write(self, text):
        with open(self.env_file, "w") as handle:
            handle.write(text)

    def test_the_env_file_holds_it(self):
        self.write("# the user's\nexport MESHY_STORE=/somewhere\nexport MESHY_API_KEY='msy_from_file'\n")
        self.assertEqual(meshy.key(), "msy_from_file")

    def test_the_environment_comes_first(self):
        self.write("MESHY_API_KEY=msy_from_file\n")
        with mock.patch.dict(os.environ, {"MESHY_API_KEY": "msy_from_env"}):
            self.assertEqual(meshy.key(), "msy_from_env")

    def test_no_key_anywhere_says_where_it_looked(self):
        with self.assertRaises(SystemExit) as stop:
            meshy.key()
        self.assertIn("meshy.env", str(stop.exception))


if __name__ == "__main__":
    unittest.main()
