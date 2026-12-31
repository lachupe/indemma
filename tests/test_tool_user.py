import os
import shutil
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
        for name in ("warm_up_stamp.json", "warm_up_stamp_note.json", "start_record.json"):
            (self.player / name).write_text("the player's")
        self.view()
        for name in ("warm_up_stamp.json", "warm_up_stamp_note.json", "start_record.json"):
            self.assertFalse((self.own / name).exists())
            (self.own / name).write_text("the tool's")
            self.assertEqual((self.player / name).read_text(), "the player's")

    def test_a_tools_save_holds_up_no_player(self):
        (self.player / "still-saving").mkdir()
        self.own.mkdir()
        (self.own / "still-saving").symlink_to(self.player / "still-saving")
        self.view()
        self.assertFalse((self.own / "still-saving").exists())
        (self.own / "still-saving").mkdir()
        (self.own / "still-saving/1-2.json").write_text("{}")
        self.view()
        self.assertTrue((self.own / "still-saving/1-2.json").exists())
        self.assertEqual(list((self.player / "still-saving").iterdir()), [])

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


    def test_a_missing_folder_is_linked_once_the_player_has_it(self):
        self.view()
        (self.player / "profiles").mkdir()
        self.view()
        self.assertTrue((self.own / "profiles").is_symlink())

    def test_tools_starting_at_once_all_get_the_view(self):
        for k in range(40):
            (self.player / f"file{k}").write_text(str(k))
        ran = shell("""
            for round in 1 2 3 4 5; do
              ln -sfn "$1/gone" "$2/gone" 2>/dev/null || true
              pids=()
              for k in 1 2 3 4 5 6 7 8; do tool_user_view "$1" "$2" & pids+=($!); done
              for pid in "${pids[@]}"; do wait "$pid"; done
            done""", self.player, self.own)
        self.assertEqual((ran.returncode, ran.stderr), (0, ""))
        self.assertTrue(all((self.own / f"file{k}").is_symlink() for k in range(40)))
        self.assertFalse((self.own / "gone").is_symlink())


class RunSh(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        root = Path(folder.name)
        self.home, self.tool, self.checkout = root / "home", root / "tool", root / "checkout"
        shutil.copytree(ROOT / "tools/lib", self.checkout / "tools/lib")
        for name in ("run.sh", "map.conf", "project.godot", "tools/machine.sh", "tools/env_names.sh",
                     "tools/stale_imports.py", "tools/import_cache.py"):
            if (ROOT / name).exists():
                shutil.copy(ROOT / name, self.checkout / name)
        engine = root / "engine"
        engine.write_text('#!/bin/sh\necho "DATA=$XDG_DATA_HOME"\necho "PLAYERS=$INDEMMA_PLAYERS_ROOT"\n')
        engine.chmod(0o755)
        name = next(line.split('"')[1] for line in (ROOT / "project.godot").read_text().splitlines()
                    if line.startswith("config/name="))
        self.player = self.home / ".local/share/godot/app_userdata" / name
        self.player.mkdir(parents=True)
        kept = {k: v for k, v in os.environ.items() if not k.startswith(("XDG_", "INDEMMA_", "GODOT_"))}
        self.env = {**kept, "HOME": str(self.home), "GODOT_BIN": str(engine), "INDEMMA_TOOL_DATA": str(self.tool),
                    "INDEMMA_MAP_CHECK": "0", "SCRATCH": str(root / "scratch"), "MUME_MAP": str(root)}

    def started(self, *args, **env):
        ran = subprocess.run(["bash", str(self.checkout / "run.sh"), *args], env={**self.env, **env},
                             capture_output=True, text=True, check=False, timeout=60)
        self.assertEqual(ran.returncode, 0, ran.stderr)
        said = dict(line.split("=", 1) for line in ran.stdout.splitlines() if "=" in line)
        return said["DATA"], said["PLAYERS"]

    def test_a_drawn_tool_gets_its_own_folder_and_the_guard_still_knows_the_players_files(self):
        data, players = self.started("--script", "tools/animation_lab.gd")
        self.assertEqual(data, str(self.tool))
        self.assertTrue((self.tool / "godot/app_userdata" / self.player.name / "vulkan").is_dir())
        self.assertEqual(players, str(self.tool / "godot/app_userdata"))

    def test_other_runs_keep_the_folder_they_had(self):
        for args in (["--headless", "--script", "tools/perf_probe.gd"], ["--headless", "--import"], []):
            self.assertEqual(self.started(*args), ("", ""), args)
        given = str(self.home / "given")
        self.assertEqual(self.started("--script", "tools/animation_lab.gd", XDG_DATA_HOME=given), (given, ""))
        self.assertFalse(self.tool.exists())

    def ends(self, *codes):
        starts = self.home / "starts"
        starts.unlink(missing_ok=True)
        Path(self.env["GODOT_BIN"]).write_text(
            f'#!/bin/bash\n[[ " $* " != *" --import "* ]] || exit 0\necho "$INDEMMA_AFTER_SAVES ${{INDEMMA_RESTARTED:-0}}" >> "{starts}"\n'
            f'codes=({" ".join(map(str, codes))})\nn=$(wc -l < "{starts}")\nexit "${{codes[n-1]:-${{codes[-1]}}}}"\n')
        config = self.player / "renderer.cfg"
        config.write_text('renderer/rendering_method="mobile"\n')
        ran = subprocess.run(["bash", str(self.checkout / "run.sh")], env=self.env, capture_output=True, text=True,
                             check=False, timeout=60)
        return ran.returncode, starts.read_text().splitlines(), "rendering_method" in config.read_text(), ran.stderr

    def test_a_start_after_the_save_keeps_the_players_renderer(self):
        code, starts, kept, said = self.ends(76, 139)
        self.assertEqual((code, starts, kept), (139, ["0 0", "1 0"], True), said)
        self.assertIn("finished saving", said)
        self.assertNotIn("switch renderer", said)

    def test_a_renderer_that_dies_at_once_is_still_taken_back(self):
        self.assertEqual(self.ends(75, 139)[:3], (139, ["0 0", "0 1"], False))
        self.assertEqual(self.ends(76, 75, 139)[:3], (139, ["0 0", "1 0", "1 1"], False))
        self.assertEqual(self.ends(75, 76, 139)[:3], (139, ["0 0", "0 1", "1 1"], True))

    def test_the_starts_have_an_end(self):
        self.assertEqual(len(self.ends(76)[1]), 3)
        self.assertEqual(len(self.ends(75)[1]), 2)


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
