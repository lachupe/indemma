import json
import os
import shutil
import subprocess
import tempfile
import threading
import unittest
from pathlib import Path

from bake.shared import paths as store_paths

ROOT = Path(store_paths.ROOT)
SCRIPT = str(ROOT / "tools" / "headless_gpu_run.sh")


def write_executable(path: Path, content: str) -> None:
    path.write_text(content, encoding="utf-8")
    path.chmod(0o755)


def audio_drivers(args):
    named = [args[i + 1] for i, word in enumerate(args) if word == "--audio-driver"]
    return named + [word.split("=", 1)[1] for word in args if word.startswith("--audio-driver=")]


class RunShAudioTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        root = Path(folder.name)
        self.checkout = root / "checkout"
        shutil.copytree(ROOT / "tools" / "lib", self.checkout / "tools" / "lib")
        for name in ("run.sh", "map.conf", "project.godot", "tools/machine.sh", "tools/env_names.sh",
                     "tools/stale_imports.py", "tools/import_cache.py"):
            if (ROOT / name).exists():
                shutil.copy(ROOT / name, self.checkout / name)
        engine = root / "engine"
        write_executable(engine, "#!/usr/bin/env bash\nprintf '%s\\n' \"$@\" > \"$0.args\"\n")
        self.seen = Path(f"{engine}.args")
        kept = {k: v for k, v in os.environ.items() if not k.startswith(("XDG_", "INDEMMA_", "GODOT_"))}
        self.env = {**kept, "HOME": str(root / "home"), "GODOT_BIN": str(engine), "INDEMMA_MAP_CHECK": "0",
                    "SCRATCH": str(root / "scratch"), "MUME_MAP": str(root)}

    def engine_args(self, *args):
        ran = subprocess.run(["bash", str(self.checkout / "run.sh"), *args], env=self.env, capture_output=True,
                             text=True, check=False, timeout=60)
        self.assertEqual(ran.returncode, 0, ran.stderr)
        return self.seen.read_text(encoding="utf-8").splitlines()

    def test_a_script_run_names_the_silent_audio_driver(self):
        for args in (["--script", "tools/capture_console.gd"], ["--script=tools/capture_console.gd"],
                     ["-s", "tools/capture_console.gd"], ["--headless", "--script", "tools/play_driver.gd"],
                     ["--script", "tools/capture_console.gd", "--", "--audio-driver", "ALSA"]):
            with self.subTest(args=args):
                seen = self.engine_args(*args)
                before = seen[: seen.index("--")] if "--" in seen else seen
                self.assertEqual(audio_drivers(before), ["Dummy"])

    def test_a_callers_audio_driver_is_passed_once_and_unchanged(self):
        for given in (["--audio-driver", "ALSA"], ["--audio-driver=ALSA"]):
            with self.subTest(given=given):
                seen = self.engine_args(*given, "--script", "tools/capture_console.gd")
                self.assertEqual(audio_drivers(seen), ["ALSA"])

    def test_a_script_run_that_asks_for_sound_keeps_the_desktops_driver(self):
        seen = self.engine_args("--script", "tools/sound_replay.gd", "--", "--map=data/map", "--sound")
        self.assertEqual(audio_drivers(seen), [])

    def test_a_game_start_names_no_audio_driver(self):
        for args in ([], ["--", "--link=embedded"], ["--rendering-method", "mobile", "--", "--script"]):
            with self.subTest(args=args):
                self.assertEqual(audio_drivers(self.engine_args(*args)), [])


class HeadlessGpuRunTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="headless-gpu-test-"))
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.x11 = self.root / "x11"
        (self.x11 / ".X11-unix").mkdir(parents=True)
        self.proc_unix = self.root / "proc_unix"
        self.proc_unix.write_text("", encoding="utf-8")
        self.conf = self.root / "machine.conf"
        self.conf.write_text("", encoding="utf-8")
        self.project = self.root / "proj"
        (self.project / ".godot").mkdir(parents=True)
        (self.project / "project.godot").write_text('config/name="TestProj"\n', encoding="utf-8")
        (self.project / ".godot" / "global_script_class_cache.cfg").write_text("list=[]\n", encoding="utf-8")
        self.node = self.root / "renderD128"
        self.node.write_text("", encoding="utf-8")
        self.icd = self.root / "icd.json"
        self.icd.write_text("{}", encoding="utf-8")
        self.egl = self.root / "egl.json"
        self.egl.write_text("{}", encoding="utf-8")
        self.record = self.root / "record.jsonl"
        self.godot = self.bin / "fake-godot"
        write_executable(
            self.godot,
            "#!/usr/bin/env bash\n"
            "printf '%s\\n' \"$@\" > \"$0.args\"\n"
            "echo 'Vulkan 1.3.274 - Forward+ - Using Device #0: Fake - FakeGPU'\n"
            "echo 'CHECK ok'\n",
        )
        self.xwayland = self.bin / "Xwayland"
        write_executable(self.xwayland, "#!/usr/bin/env bash\nexit 0\n")
        write_executable(self.bin / "wlr-randr", "#!/usr/bin/env bash\nexit 0\n")
        write_executable(
            self.bin / "bwrap",
            "#!/usr/bin/env python3\n"
            "import json, os, sys\n"
            "args = sys.argv[1:]\n"
            "with open(os.environ['TEST_RECORD'], 'a', encoding='utf-8') as f:\n"
            "    f.write(json.dumps({'tool': 'bwrap', 'args': args, "
            "'DISPLAY': os.environ.get('DISPLAY'), "
            "'WAYLAND_DISPLAY': os.environ.get('WAYLAND_DISPLAY'), "
            "'WLR_XWAYLAND': os.environ.get('WLR_XWAYLAND')}) + '\\n')\n"
            "sep = args.index('--')\n"
            "cmd = args[sep + 1:]\n"
            "os.execvp(cmd[0], cmd)\n",
        )
        write_executable(
            self.bin / "cage",
            "#!/usr/bin/env python3\n"
            "import json, os, sys\n"
            "args = sys.argv[1:]\n"
            "with open(os.environ['TEST_RECORD'], 'a', encoding='utf-8') as f:\n"
            "    f.write(json.dumps({'tool': 'cage', 'args': args, "
            "'DISPLAY': os.environ.get('DISPLAY'), "
            "'WAYLAND_DISPLAY': os.environ.get('WAYLAND_DISPLAY'), "
            "'WLR_XWAYLAND': os.environ.get('WLR_XWAYLAND')}) + '\\n')\n"
            "sep = args.index('--')\n"
            "cmd = args[sep + 1:]\n"
            "os.execvp(cmd[0], cmd)\n",
        )
        write_executable(
            self.bin / "xvfb-run",
            "#!/usr/bin/env python3\n"
            "import json, os, subprocess, sys, time\n"
            "from pathlib import Path\n"
            "args = sys.argv[1:]\n"
            "with open(os.environ['TEST_RECORD'], 'a', encoding='utf-8') as f:\n"
            "    f.write(json.dumps({'tool': 'xvfb-run', 'args': args, "
            "'DISPLAY': os.environ.get('DISPLAY'), "
            "'WAYLAND_DISPLAY': os.environ.get('WAYLAND_DISPLAY')}) + '\\n')\n"
            "num = None\n"
            "i = 0\n"
            "while i < len(args):\n"
            "    if args[i] == '-n':\n"
            "        num = args[i + 1]\n"
            "        i += 2\n"
            "    elif args[i] == '-s':\n"
            "        i += 2\n"
            "    elif args[i].startswith('-'):\n"
            "        i += 1\n"
            "    else:\n"
            "        break\n"
            "cmd = args[i:]\n"
            "lock = None\n"
            "if num is not None and os.environ.get('TEST_XVFB_LOCK'):\n"
            "    lock = Path(os.environ['HEADLESS_GPU_X11_DIR']) / f'.X{num}-lock'\n"
            "    lock.write_text('1234\\n', encoding='utf-8')\n"
            "    if os.environ.get('TEST_XVFB_HOLD'):\n"
            "        time.sleep(float(os.environ['TEST_XVFB_HOLD']))\n"
            "try:\n"
            "    rc = subprocess.call(cmd)\n"
            "finally:\n"
            "    if lock is not None and lock.exists():\n"
            "        lock.unlink()\n"
            "sys.exit(rc)\n",
        )

    def tearDown(self):
        shutil.rmtree(self.root, ignore_errors=True)

    def base_env(self, extra=None):
        env = dict(os.environ)
        for key in list(env):
            if key.startswith(("HEADLESS_GPU_", "MUME_MACHINE_", "TEST_XVFB_")):
                del env[key]
        env.update(
            PATH=f"{self.bin}:{env['PATH']}",
            GODOT_SLOT_HELD="1",
            MUME_MACHINE_CONF=str(self.conf),
            SCRATCH=str(self.root / "scratch"),
            HEADLESS_GPU_X11_DIR=str(self.x11),
            HEADLESS_GPU_PROC_UNIX=str(self.proc_unix),
            HEADLESS_GPU_XWAYLAND_BIN=str(self.xwayland),
            TEST_RECORD=str(self.record),
            DISPLAY=":1",
            WAYLAND_DISPLAY="wayland-1",
            WLR_XWAYLAND="/custom/Xwayland",
        )
        if extra:
            env.update(extra)
        return env

    def run_helper(self, out: Path, extra_args=None, env=None, engine_args=()):
        cmd = [
            SCRIPT,
            f"--out={out}",
            "--method=forward_plus",
            f"--render-node={self.node}",
            f"--vk-icd={self.icd}",
            f"--egl-vendor={self.egl}",
            f"--project={self.project}",
            f"--godot={self.godot}",
            "--timeout=30",
        ]
        if extra_args:
            cmd.extend(extra_args)
        cmd.append("--")
        cmd.extend(engine_args)
        return subprocess.run(cmd, env=env or self.base_env(), capture_output=True, text=True)

    def engine_args(self, display, *args):
        result = self.run_helper(self.root / "out-audio", [f"--display={display}"], engine_args=args)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        return Path(f"{self.godot}.args").read_text(encoding="utf-8").splitlines()

    def records(self):
        if not self.record.exists():
            return []
        return [json.loads(line) for line in self.record.read_text(encoding="utf-8").splitlines() if line.strip()]

    def test_unattended_runs_name_the_silent_audio_driver(self):
        for display in ("cage", "xvfb", "window"):
            with self.subTest(display=display):
                seen = self.engine_args(display, "--script", "tools/play_driver.gd", "--", "--audio-driver", "ALSA")
                before = seen[: seen.index("--")]
                self.assertEqual(audio_drivers(before), ["Dummy"])

    def test_a_callers_audio_driver_is_passed_once_and_unchanged(self):
        for display in ("cage", "xvfb", "window"):
            for given in (["--audio-driver", "ALSA"], ["--audio-driver=ALSA"]):
                with self.subTest(display=display, given=given):
                    seen = self.engine_args(display, *given, "--script", "tools/perf_probe.gd")
                    self.assertEqual(audio_drivers(seen), ["ALSA"])

    def test_a_run_that_asks_for_sound_keeps_the_desktops_driver(self):
        seen = self.engine_args("xvfb", "--script", "tools/perf_probe.gd", "--", "--sound")
        self.assertEqual(audio_drivers(seen), [])

    def test_cage_masks_xwayland_and_strips_display_env(self):
        lock1 = self.x11 / ".X1-lock"
        sock1 = self.x11 / ".X11-unix" / "X1"
        lock1.write_text("desktop\n", encoding="utf-8")
        sock1.write_text("sock\n", encoding="utf-8")

        result = self.run_helper(self.root / "out-cage", ["--display=cage"])
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

        recs = self.records()
        bwrap_rec = next(r for r in recs if r["tool"] == "bwrap")
        cage_rec = next(r for r in recs if r["tool"] == "cage")
        self.assertEqual(
            bwrap_rec["args"][:7],
            ["--dev-bind", "/", "/", "--ro-bind", "/dev/null", str(self.xwayland), "--"],
        )
        self.assertIsNone(bwrap_rec["DISPLAY"])
        self.assertIsNone(bwrap_rec["WAYLAND_DISPLAY"])
        self.assertIsNone(bwrap_rec["WLR_XWAYLAND"])
        self.assertIsNone(cage_rec["DISPLAY"])
        self.assertIsNone(cage_rec["WAYLAND_DISPLAY"])
        self.assertIsNone(cage_rec["WLR_XWAYLAND"])
        self.assertEqual(lock1.read_text(encoding="utf-8"), "desktop\n")
        self.assertEqual(sock1.read_text(encoding="utf-8"), "sock\n")

    def test_cage_without_xwayland_runs_directly(self):
        env = self.base_env({"HEADLESS_GPU_XWAYLAND_BIN": ""})
        result = self.run_helper(self.root / "out-no-xw", ["--display=cage"], env=env)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        tools = [r["tool"] for r in self.records()]
        self.assertEqual(tools, ["cage"])

    def test_cage_refuses_when_xwayland_present_and_bwrap_missing(self):
        minimal_bin = self.root / "minbin"
        minimal_bin.mkdir()
        for name in ("cage", "wlr-randr", "fake-godot", "Xwayland"):
            os.symlink(self.bin / name, minimal_bin / name)
        for name in (
            "bash", "sh", "python3", "sed", "grep", "awk", "env", "setsid", "timeout",
            "nice", "pkill", "readlink", "git", "date", "cat", "mkdir", "chmod",
            "basename", "dirname", "head", "sort", "comm", "tr", "sleep", "kill", "cp",
        ):
            found = shutil.which(name)
            if found:
                os.symlink(found, minimal_bin / name)
        env = self.base_env({"PATH": str(minimal_bin)})
        result = self.run_helper(self.root / "out-no-bwrap", ["--display=cage"], env=env)
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("bwrap is not installed", result.stderr)
        self.assertEqual(self.records(), [])

    def test_xvfb_picks_high_free_display_skipping_locks_sockets_and_proc_unix(self):
        (self.x11 / ".X200-lock").write_text("1\n", encoding="utf-8")
        (self.x11 / ".X11-unix" / "X201").write_text("", encoding="utf-8")
        self.proc_unix.write_text(
            f"0000: 00000002 00000000 00010000 0001 01 1 {self.x11}/.X11-unix/X202\n"
            f"0000: 00000002 00000000 00010000 0001 01 2 @{self.x11}/.X11-unix/X203\n",
            encoding="utf-8",
        )
        out = self.root / "out-xvfb"
        result = self.run_helper(out, ["--display=xvfb"])
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

        xvfb_rec = next(r for r in self.records() if r["tool"] == "xvfb-run")
        self.assertNotIn("-a", xvfb_rec["args"])
        idx = xvfb_rec["args"].index("-n")
        self.assertEqual(xvfb_rec["args"][idx + 1], "204")
        meta = (out / "meta.txt").read_text(encoding="utf-8")
        self.assertIn("display xvfb\n", meta)
        self.assertIn("xvfb_display :204\n", meta)

    def test_xvfb_never_picks_caller_display_even_without_lock_or_socket(self):
        self.conf.write_text("XVFB_DISPLAY_MIN=1\n", encoding="utf-8")
        result = self.run_helper(self.root / "out-xvfb-caller", ["--display=xvfb"])
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        xvfb_rec = next(r for r in self.records() if r["tool"] == "xvfb-run")
        idx = xvfb_rec["args"].index("-n")
        self.assertEqual(xvfb_rec["args"][idx + 1], "2")

    def test_xvfb_honors_explicit_xvfb_number(self):
        result = self.run_helper(self.root / "out-xvfb-explicit", ["--display=xvfb", "--xvfb-number=247"])
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        xvfb_rec = next(r for r in self.records() if r["tool"] == "xvfb-run")
        idx = xvfb_rec["args"].index("-n")
        self.assertEqual(xvfb_rec["args"][idx + 1], "247")

    def test_concurrent_cage_and_xvfb_never_touch_desktop_display(self):
        lock1 = self.x11 / ".X1-lock"
        sock1 = self.x11 / ".X11-unix" / "X1"
        lock1.write_text("desktop\n", encoding="utf-8")
        sock1.write_text("sock\n", encoding="utf-8")

        results = {}
        env_xvfb1 = self.base_env({"TEST_XVFB_LOCK": "1", "TEST_XVFB_HOLD": "0.6"})
        env_xvfb2 = self.base_env({"TEST_XVFB_LOCK": "1"})

        def run_one(key, out_name, args, env):
            results[key] = self.run_helper(self.root / out_name, args, env=env)

        t_cage = threading.Thread(target=run_one, args=("cage", "out-c1", ["--display=cage"], self.base_env()))
        t_x1 = threading.Thread(target=run_one, args=("x1", "out-x1", ["--display=xvfb"], env_xvfb1))
        t_cage.start()
        t_x1.start()

        lock200 = self.x11 / ".X200-lock"
        for _ in range(50):
            if lock200.exists():
                break
            threading.Event().wait(0.05)

        t_x2 = threading.Thread(target=run_one, args=("x2", "out-x2", ["--display=xvfb"], env_xvfb2))
        t_x2.start()

        for t in (t_cage, t_x1, t_x2):
            t.join()

        for key, res in results.items():
            self.assertEqual(res.returncode, 0, f"{key}: {res.stdout}{res.stderr}")

        xvfb_nums = []
        for rec in self.records():
            if rec["tool"] == "xvfb-run":
                idx = rec["args"].index("-n")
                xvfb_nums.append(rec["args"][idx + 1])
        self.assertEqual(sorted(xvfb_nums), ["200", "201"])
        self.assertNotIn("1", xvfb_nums)
        self.assertEqual(lock1.read_text(encoding="utf-8"), "desktop\n")
        self.assertEqual(sock1.read_text(encoding="utf-8"), "sock\n")

    def test_real_cage_starts_no_x_server_and_leaves_display_one_untouched(self):
        if not (shutil.which("cage") and shutil.which("wlr-randr") and shutil.which("bwrap")):
            self.skipTest("cage, wlr-randr, or bwrap not installed")
        render_nodes = sorted(Path("/dev/dri").glob("renderD*"))
        if not render_nodes:
            self.skipTest("no DRM render node")
        node = next((p for p in render_nodes if os.access(p, os.R_OK | os.W_OK)), None)
        if node is None:
            self.skipTest("no accessible DRM render node")

        sys_x11 = Path(os.path.join(os.sep, "tmp"))
        lock1 = sys_x11 / ".X1-lock"
        sock1 = sys_x11 / ".X11-unix" / "X1"
        before = (
            lock1.stat().st_ino if lock1.exists() else None,
            sock1.stat().st_ino if sock1.exists() else None,
        )

        probe_out = self.root / "real_cage_env.json"
        probe_godot = self.root / "probe-godot"
        write_executable(
            probe_godot,
            "#!/usr/bin/env python3\n"
            "import json, os\n"
            f"with open({str(probe_out)!r}, 'w', encoding='utf-8') as f:\n"
            "    json.dump({'DISPLAY': os.environ.get('DISPLAY'), 'WAYLAND_DISPLAY': os.environ.get('WAYLAND_DISPLAY')}, f)\n"
            "print('Vulkan 1.3.274 - Forward+ - Using Device #0: Fake - FakeGPU')\n"
            "print('CHECK ok')\n",
        )
        env = dict(os.environ)
        for key in list(env):
            if key.startswith(("HEADLESS_GPU_", "MUME_MACHINE_")):
                del env[key]
        env.update(
            GODOT_SLOT_HELD="1",
            MUME_MACHINE_CONF=str(self.conf),
            SCRATCH=str(self.root / "scratch"),
            DISPLAY=":1",
            WAYLAND_DISPLAY="wayland-1",
            WLR_XWAYLAND="/usr/bin/Xwayland",
        )
        cmd = [
            SCRIPT,
            f"--out={self.root / 'out-real-cage'}",
            "--display=cage",
            "--method=forward_plus",
            f"--render-node={node}",
            f"--vk-icd={self.icd}",
            f"--egl-vendor={self.egl}",
            f"--project={self.project}",
            f"--godot={probe_godot}",
            "--timeout=30",
            "--",
        ]
        result = subprocess.run(cmd, env=env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

        after = (
            lock1.stat().st_ino if lock1.exists() else None,
            sock1.stat().st_ino if sock1.exists() else None,
        )
        self.assertEqual(before, after)
        seen = json.loads(probe_out.read_text(encoding="utf-8"))
        self.assertIsNone(seen["DISPLAY"])
        self.assertTrue(seen["WAYLAND_DISPLAY"])


if __name__ == "__main__":
    unittest.main()
