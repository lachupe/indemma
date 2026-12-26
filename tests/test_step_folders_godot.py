# runs: godot
"""Real cold Godot start inside bake/step_folders.py bwrap isolation, run through tools/godot_slot.sh."""
import os
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake import recipe, step_folders  # noqa: E402
from bake.shared import manifest  # noqa: E402
from tests import python_test_timeout  # noqa: E402
from tools.python_test_timeout import NoSlot  # noqa: E402


@python_test_timeout.skip_without_sandbox()
class ColdGodotUnderBwrap(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = tmp.name
        self.root = os.path.join(self.tmp, "root")
        self.project = os.path.join(self.root, "checkout")
        self.work = os.path.join(self.root, "storage", "work")
        self.store_dir = os.path.join(self.root, "storage", "bake-store")
        self.cache_dir = os.path.join(self.root, "storage", "cache")
        self.world = os.path.join(self.project, "data", "world")
        for folder in (self.project, self.work, self.store_dir, self.world):
            os.makedirs(folder)
        self.steps = {"b": recipe.Code(writes=("two.txt",))}
        self.sums = {"b": {"b.sh": "1"}}
        patches = [
            mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(self.store_dir, "pieces.sqlite"),
                                         "MUME_CACHE": self.cache_dir}),
            mock.patch.object(recipe, "RELEASE_STEPS", self.steps),
            mock.patch.object(manifest, "PROJECT", self.project),
            mock.patch.object(step_folders, "WORLD", self.world),
            mock.patch.object(step_folders, "static_sums", side_effect=lambda tag: dict(self.sums[tag])),
        ]
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)
        self.addCleanup(self.writable)
        self.run_sh = os.path.join(self.project, "run.sh")
        with open(self.run_sh, "w") as handle:
            handle.write("#!/usr/bin/env bash\nset -e\nexec bash -c \"$1\"\n")
        os.chmod(self.run_sh, 0o755)

    def writable(self):
        if os.path.isdir(self.tmp):
            subprocess.run(["chmod", "-R", "u+w", self.tmp], check=False)

    def log(self, tag):
        with open(os.path.join(self.work, tag, step_folders.LOG)) as handle:
            return handle.read()

    def test_real_cold_godot_import_and_class_name_run_passes_through_godot_slot(self):
        engine = step_folders.paths.machine("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
        if not engine or not os.path.isfile(engine):
            self.skipTest("no Godot binary configured")
        slot_sh = os.path.join(ROOT, "tools", "godot_slot.sh")
        with open(os.path.join(self.project, "project.godot"), "w") as handle:
            handle.write('config_version=5\n[application]\nconfig/name="b6cold"\n')
        with open(os.path.join(self.project, "demo.gd"), "w") as handle:
            handle.write("class_name B6ColdDemo\nextends RefCounted\n")
        with open(os.path.join(self.project, "probe.gd"), "w") as handle:
            handle.write(
                "extends SceneTree\n"
                "func _initialize() -> void:\n"
                "\tvar d := B6ColdDemo.new()\n"
                "\tvar out := OS.get_cmdline_user_args()[0]\n"
                "\tvar f := FileAccess.open(out, FileAccess.WRITE)\n"
                "\tf.store_string('ok:' + str(d != null) + '\\n')\n"
                "\tf.close()\n"
                "\tquit(0)\n"
            )
        script = (
            "%s %s --headless --path %s --import && "
            "%s %s --headless --path %s --script %s/probe.gd -- %s/b/out/two.txt"
        ) % (shlex.quote(slot_sh), shlex.quote(engine), shlex.quote(self.project),
             shlex.quote(slot_sh), shlex.quote(engine), shlex.quote(self.project),
             shlex.quote(self.project), shlex.quote(self.work))
        cold_home = os.path.join(self.tmp, "empty-home")
        os.makedirs(cold_home)
        env = {k: v for k, v in os.environ.items() if k not in ("XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_CONFIG_HOME", "INDEMMA_TOOL_LOGS")}
        env["HOME"] = cold_home
        common = step_folders.paths.common_dir()
        if not env.get("GODOT_SLOT_DIR") and common:
            env["GODOT_SLOT_DIR"] = os.path.join(common, "godot-slots")
        remaining, _ = signal.setitimer(signal.ITIMER_REAL, 0)
        try:
            with mock.patch.dict(os.environ, env, clear=True):
                code = step_folders.run("b", self.work, [self.run_sh, script])
        finally:
            signal.setitimer(signal.ITIMER_REAL, remaining)
        if code == 75:
            raise NoSlot("the cold Godot import or run got none, nothing is proved; run it again")
        self.assertEqual(code, 0, self.log("b"))
        self.assertTrue(os.path.isfile(os.path.join(self.project, ".godot", "global_script_class_cache.cfg")))
        with open(os.path.join(self.work, "b", "out", "two.txt")) as handle:
            self.assertEqual(handle.read(), "ok:true\n")
        self.assertEqual(os.listdir(cold_home), [])


if __name__ == "__main__":
    unittest.main()
