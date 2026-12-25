import ast
import os
import shlex
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

STRICT_PARSE = r'''
import argparse, os, runpy, sys
mark, kind, target = sys.argv[1], sys.argv[2], sys.argv[3]
original = argparse.ArgumentParser.parse_args
def parsed(self, args=None, namespace=None):
    original(self, args, namespace)
    with open(mark, "w") as handle:
        handle.write("parsed")
    os._exit(0)
argparse.ArgumentParser.parse_args = parsed
sys.argv = [target] + sys.argv[4:]
if kind == "module":
    runpy.run_module(target, run_name="__main__", alter_sys=True)
else:
    sys.path.insert(0, os.path.dirname(os.path.abspath(target)))
    runpy.run_path(target, run_name="__main__")
os._exit(3)
'''


def release_commands():
    text = subprocess.run(["bash", "bake/release.sh"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    for line in text.splitlines():
        if "python3 " not in line:
            continue
        words = shlex.split(line.strip())
        at = words.index("python3")
        if words[at + 1] == "-m":
            yield "module", words[at + 2], words[at + 3:]
        else:
            yield "script", words[at + 1], words[at + 2:]


def source_path(kind, target):
    if kind == "script":
        return os.path.join(ROOT, target)
    base = os.path.join(ROOT, *target.split("."))
    return base + ".py" if os.path.exists(base + ".py") else os.path.join(base, "__main__.py")


def imported(path):
    with open(path, encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    names = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            names.update(alias.name for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            names.add(node.module or "")
            names.update("%s.%s" % (node.module or "", alias.name) for alias in node.names)
    return names


class ReleaseStepArguments(unittest.TestCase):
    def test_every_release_python_command_is_strictly_parsed_by_its_step(self):
        commands = list(release_commands())
        self.assertTrue(commands)
        for kind, target, argv in commands:
            with self.subTest(target=target):
                names = imported(source_path(kind, target))
                self.assertTrue("argparse" in names or "bake.inputs.transform" in names,
                                "%s reads its command line without argparse" % target)
                with tempfile.TemporaryDirectory() as scratch:
                    mark = os.path.join(scratch, "parsed")
                    env = dict(os.environ, PYTHONHASHSEED="0", MUME_BAKE_STORE=os.path.join(scratch, "pieces.sqlite"))
                    done = subprocess.run([sys.executable, "-c", STRICT_PARSE, mark, kind, target] + argv, cwd=ROOT, env=env,
                                          capture_output=True, text=True, timeout=300)
                    self.assertTrue(os.path.exists(mark), "%s %s never reached a strict parse_args (exit %d): %s"
                                    % (target, " ".join(argv), done.returncode, done.stderr.strip()[-400:]))
                    self.assertEqual(done.returncode, 0, "%s %s: %s" % (target, " ".join(argv), done.stderr.strip()[-400:]))


SERVER = r"""#!/usr/bin/env python3
import os, signal, socket, sys
number, at = sys.argv[1][1:], os.environ["HEADLESS_GPU_X11_DIR"]
if number in os.environ.get("REFUSED", "").split():
    sys.exit("cannot open the socket of " + number)
lock, path = at + "/.X%s-lock" % number, at + "/.X11-unix/X" + number
if os.path.exists(path):
    os.unlink(path)
listener = socket.socket(socket.AF_UNIX)
listener.bind(path)
with open(lock, "w") as handle:
    handle.write("%10d\n" % os.getpid())
def leave(*_):
    os.unlink(path)
    os.unlink(lock)
    os._exit(0)
signal.signal(signal.SIGTERM, leave)
while True:
    signal.pause()
"""


class ExportDisplay(unittest.TestCase):
    def setUp(self):
        self.scratch = tempfile.mkdtemp(prefix="xvfb-", dir="/tmp")
        self.addCleanup(shutil.rmtree, self.scratch, True)
        self.x11 = os.path.join(self.scratch, "x11")
        self.work = os.path.join(self.scratch, "work")
        os.makedirs(os.path.join(self.x11, ".X11-unix"))
        os.makedirs(self.work)
        self.binary = os.path.join(self.scratch, "Xvfb")
        with open(self.binary, "w", encoding="utf-8") as handle:
            handle.write(SERVER)
        os.chmod(self.binary, 0o755)
        self.proc = os.path.join(self.scratch, "proc_unix")
        self.served = "0000: 00000002 00000000 00010000 0001 01 1 %s/.X11-unix/X202\n" % self.x11
        with open(self.proc, "w", encoding="utf-8") as handle:
            handle.write(self.served)
        self.env = dict(os.environ, XVFB_BIN=self.binary, TMPDIR=self.work, HEADLESS_GPU_X11_DIR=self.x11, HEADLESS_GPU_PROC_UNIX=self.proc,
                        HEADLESS_GPU_XVFB_MIN="200", XVFB_WAIT_S="5", XVFB_STOP_S="1", DISPLAY=":0")

    def tree(self):
        return {os.path.join(folder, name): os.lstat(os.path.join(folder, name)).st_ino for folder, _, names in os.walk(self.x11) for name in names}

    def under(self, *command, **env):
        before = self.tree()
        done = subprocess.run(["bash", os.path.join(ROOT, "tools/xvfb.sh"), "-s", "-screen 0 64x64x24", *command],
                              env=dict(self.env, **env), capture_output=True, text=True, timeout=30)
        self.assertEqual(self.tree(), before, "what stood there before still stands, and nothing is left behind")
        self.assertEqual([name for name in os.listdir(self.work) if name.startswith("xvfb.")], [])
        return done

    def test_a_display_somebody_holds_is_never_touched(self):
        with open(os.path.join(self.x11, ".X200-lock"), "w", encoding="utf-8") as handle:
            handle.write("    999999\n")
        listener = socket.socket(socket.AF_UNIX)
        self.addCleanup(listener.close)
        listener.bind(os.path.join(self.x11, ".X11-unix/X201"))
        done = self.under("sh", "-c", "echo $DISPLAY")
        self.assertEqual((done.returncode, done.stdout.strip()), (0, ":203"),
                         "a lock without a server, a server without a lock, one known only to the kernel: " + done.stderr)

    def test_a_display_that_will_not_start_is_followed_by_the_next(self):
        done = self.under("sh", "-c", "echo $DISPLAY", REFUSED="200")
        self.assertEqual((done.returncode, done.stdout.strip()), (0, ":201"), done.stderr)

    def test_the_commands_own_exit_code_is_the_answer(self):
        self.assertEqual(self.under("sh", "-c", "exit 7").returncode, 7)
        done = self.under("sh", "-c", "kill $(cat %s/.X200-lock); exit 0" % self.x11)
        self.assertEqual(done.returncode, 0, "a server that is gone at the end fails no clean run")

    def test_a_display_that_cannot_start_is_said_and_runs_nothing(self):
        done = self.under("echo", "ran", REFUSED=" ".join(str(n) for n in range(200, 220)))
        self.assertEqual((done.returncode, done.stdout), (69, ""))
        self.assertIn("the display could not start", done.stderr)
        self.assertIn("cannot open the socket", done.stderr)

    def test_a_time_limit_ends_a_command_that_ignores_it(self):
        mark = os.path.join(self.scratch, "pid")
        subprocess.run(["timeout", "-k", "10", "2", "bash", os.path.join(ROOT, "tools/xvfb.sh"), "bash", "-c",
                        "trap '' TERM; echo $$ > %s; while :; do sleep 0.1; done" % mark], env=self.env, capture_output=True, timeout=30)
        with open(mark, encoding="utf-8") as handle:
            pid = handle.read().strip()
        time.sleep(0.3)
        self.assertFalse(os.path.exists("/proc/" + pid), "the command outlived its limit")

    def test_no_tool_probes_locks_for_its_display(self):
        found = subprocess.run(["git", "grep", "-n", "xvfb-run " + "-a", "--", "*.sh", "*.gd", "*.py", "docs/manual", "docs/current"],
                               cwd=ROOT, capture_output=True, text=True).stdout
        self.assertEqual(found, "", "use tools/xvfb.sh")


if __name__ == "__main__":
    unittest.main()
