import ast
import os
import shlex
import subprocess
import sys
import tempfile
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


if __name__ == "__main__":
    unittest.main()
