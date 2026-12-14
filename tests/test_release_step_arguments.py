import os
import shlex
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

PARSE_ONLY = r'''
import argparse, os, runpy, sys
original = argparse.ArgumentParser.parse_args
def parsed(self, args=None, namespace=None):
    original(self, args, namespace)
    os._exit(0)
argparse.ArgumentParser.parse_args = parsed
sys.argv = sys.argv[1:]
runpy.run_module(sys.argv[0], run_name="__main__", alter_sys=True)
os._exit(3)
'''

PARSERS = ("argparse", "arguments(", "transform.main(")


def release_commands():
    text = subprocess.run(["bash", "bake/release.sh"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    for line in text.splitlines():
        if " -m " not in line:
            continue
        try:
            words = shlex.split(line.strip())
        except ValueError:
            continue
        if "-m" in words:
            at = words.index("-m")
            yield words[at + 1], words[at + 2:]


def source_of(module):
    base = os.path.join(ROOT, *module.split("."))
    for path in (base + ".py", os.path.join(base, "__main__.py")):
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                return handle.read()
    return ""


class ReleaseStepArguments(unittest.TestCase):
    def test_every_release_command_parses_with_its_step(self):
        commands = list(release_commands())
        self.assertTrue(commands)
        for module, argv in commands:
            if not any(word in source_of(module) for word in PARSERS):
                continue
            with self.subTest(module=module), tempfile.TemporaryDirectory() as scratch:
                env = dict(os.environ, PYTHONHASHSEED="0", MUME_BAKE_STORE=os.path.join(scratch, "pieces.sqlite"))
                done = subprocess.run([sys.executable, "-c", PARSE_ONLY, module] + argv, cwd=ROOT, env=env,
                                      capture_output=True, text=True, timeout=300)
                self.assertEqual(done.returncode, 0, "%s %s: %s" % (module, " ".join(argv), done.stderr.strip()[-400:]))


if __name__ == "__main__":
    unittest.main()
