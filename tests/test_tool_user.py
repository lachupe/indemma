import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def shell(code, *args):
    return subprocess.run(["bash", "-euc", f"source {ROOT}/tools/lib/tool_user.sh\n{code}", "bash", *map(str, args)],
                          capture_output=True, text=True, check=False)


class ToolUserView(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.player = Path(folder.name) / "player folder"
        self.own = Path(folder.name) / "tool folder"
        (self.player / "vulkan").mkdir(parents=True)
        (self.player / "vulkan/pipelines.cache").write_text("the player's")
        (self.player / "logs").mkdir()
        (self.player / "graphics.cfg").write_text("full")

    def view(self):
        ran = shell('tool_user_view "$1" "$2"', self.player, self.own)
        self.assertEqual(ran.returncode, 0, ran.stderr)

    def test_a_tool_never_writes_the_players_pipeline_cache(self):
        self.view()
        self.assertFalse((self.own / "vulkan/pipelines.cache").exists())
        (self.own / "vulkan/pipelines.cache").write_text("the tool's")
        self.view()
        self.assertEqual((self.player / "vulkan/pipelines.cache").read_text(), "the player's")
        self.assertEqual((self.own / "vulkan/pipelines.cache").read_text(), "the tool's")

    def test_a_tool_never_vouches_for_the_players_start(self):
        for name in ("warm_up_stamp.json", "start_record.json"):
            (self.player / name).write_text("the player's")
        self.view()
        for name in ("warm_up_stamp.json", "start_record.json"):
            self.assertFalse((self.own / name).exists())
            (self.own / name).write_text("the tool's")
            self.assertEqual((self.player / name).read_text(), "the player's")

    def test_a_tool_reads_and_writes_the_rest_of_the_players_folder(self):
        self.view()
        self.assertEqual((self.own / "graphics.cfg").read_text(), "full")
        (self.own / "logs/run.log").write_text("line")
        self.assertEqual((self.player / "logs/run.log").read_text(), "line")

    def test_what_a_tool_saved_over_a_link_is_kept(self):
        self.view()
        saved = self.own / "graphics.cfg.tmp"
        saved.write_text("saved by the tool")
        saved.rename(self.own / "graphics.cfg")
        self.view()
        self.assertEqual((self.own / "graphics.cfg").read_text(), "saved by the tool")
        self.assertEqual((self.player / "graphics.cfg").read_text(), "full")

    def test_a_file_the_player_no_longer_has_leaves_the_view(self):
        self.view()
        (self.player / "graphics.cfg").unlink()
        self.view()
        self.assertFalse((self.own / "graphics.cfg").is_symlink())


class DrawsAsTool(unittest.TestCase):
    def answer(self, *args):
        return shell('draws_as_tool "$@"', *args).returncode == 0

    def test_only_a_drawn_script_run_is_a_tool(self):
        self.assertTrue(self.answer("--script", "tools/animation_lab.gd", "--", "--headless"))
        self.assertTrue(self.answer("--display-driver", "x11", "--script=tools/capture_console.gd"))
        self.assertFalse(self.answer("--headless", "--script", "tools/perf_probe.gd"))
        self.assertFalse(self.answer("--headless", "--import"))
        self.assertFalse(self.answer("--rendering-method", "mobile", "--", "--script"))
        self.assertFalse(self.answer())


if __name__ == "__main__":
    unittest.main()
