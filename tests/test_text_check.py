"""tools/text_check.py in small made-up repositories, one per kind of fault.

    python3 -m unittest tests.test_text_check
"""
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parents[1]
TOOLS = ("text_check.py", "architecture_scan.py", "lint_baseline.py", "ruff_check.py", "gdlint_check.py", "uid_check.py", "tiers.py", "facts.py")
RUFF = """#!{python}
import json, sys
hits = []
for name in [a for a in sys.argv[1:] if a.endswith(".py")]:
    for row, line in enumerate(open(name), 1):
        if "BADRUFF" in line:
            hits.append({{"filename": name, "code": "F1", "message": "bad", "location": {{"row": row}}}})
print(json.dumps(hits))
"""
GDLINT = """#!{python}
import sys
found = 0
for name in sys.argv[1:]:
    for row, line in enumerate(open(name), 1):
        if "BADLINT" in line:
            found = 1
            print(f"{{name}}:{{row}}: Error: bad thing (some-rule)")
sys.exit(found)
"""
SMOKE = r'''# tier: fast
const ROOTS: Array[String] = ["res://src", "res://bake", "res://tools"]
const LAYERS: Array[String] = ["core", "app"]
const UPWARD := "upward_edge"
const MISFILED := "misfiled"
const FORWARDER := "forwarder"
const OWNERS: Dictionary[String, String] = {
	"thread_new": "res://src/core/workers.gd",
}
const COUNTED_DIRS: Dictionary[String, Array] = {
	"json_read": ["res://src/"],
}
const TEST_KINDS: Array[String] = ["fake_link"]
const FOUND_KINDS: Array[String] = ["map_bake_read"]
const HEIGHT_IMPL: Array = [
	"res://src/core/height.gd",
]
const OWNER_DIRS: Dictionary[String, Array] = {
	"height_source": HEIGHT_IMPL,
}
const FAMILY_ROOTS: Array[Array] = [["res://tools", [".py"]]]
const FAMILY_SKIPPED: String = "res://tools/skipped/"
const KINDS: Dictionary[String, String] = {
	"thread_new": "\\bThread\\.new\\(",
	"json_read": "\\bread_json\\(", "static_var": "^\\s*static var\\b",
	"bake_read": "",
}
func kinds() -> Array[String]:
	all.append(UPWARD)
	all.append(MISFILED)
	all.append(FORWARDER)
'''


class TextCheck(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="text-check-test-"))
        self.addCleanup(shutil.rmtree, self.tmp, True)
        self.repo = self.tmp / "repo"
        for name in TOOLS:
            self.copy(f"tools/{name}")
        for name in ("__init__.py", "shared/__init__.py", "shared/paths.py", "shared/code_ran.py"):
            self.copy(f"bake/{name}")
        for name, body in (("ruff", RUFF), ("gdlint", GDLINT)):
            (self.tmp / name).write_text(body.format(python=sys.executable))
            (self.tmp / name).chmod(0o755)
        self.env = {**os.environ, "RUFF": str(self.tmp / "ruff"), "GDLINT": str(self.tmp / "gdlint"),
                    "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t",
                    "GIT_COMMITTER_EMAIL": "t@t", "PYTHONDONTWRITEBYTECODE": "1"}
        self.write("tests/architecture_smoke.gd", SMOKE)
        self.write("tests/architecture_smoke.gd.uid", "uid://a\n")
        self.write("tests/architecture_layers.txt", "src/core/* core\nsrc/app/* app\n")
        self.write("tests/architecture_allowlist.json", json.dumps({"enforce": True, "counts": {}}))
        self.write("tests/tiers.txt", "architecture_smoke fast\n")
        self.write("docs/contracts/facts.json", json.dumps({"rows": [
            {"id": "one.fact", "sees": "x", "stage": "s", "owner": "src/core/base.gd", "state": "settled", "ticket": "T",
             "forbid": [{"pattern": "COPIED_RULE", "sample": ["COPIED_RULE"]}]}]}, indent=1))
        self.script("src/core/base.gd", "class_name Base\n")
        self.script("src/app/top.gd", "class_name Top\n")
        self.git("init", "-q", "-b", "main")
        self.commit("first")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        self.git("checkout", "-q", "-b", "feat/x")

    def copy(self, rel):
        (self.repo / rel).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(REAL / rel, self.repo / rel)

    def write(self, rel, text):
        (self.repo / rel).parent.mkdir(parents=True, exist_ok=True)
        (self.repo / rel).write_text(text)

    def script(self, rel, text):
        self.write(rel, text)
        self.write(f"{rel}.uid", "uid://x\n")

    def git(self, *args):
        subprocess.run(["git", *args], cwd=self.repo, env=self.env, capture_output=True, check=True)

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)

    def check(self):
        done = subprocess.run([sys.executable, "tools/text_check.py"], cwd=self.repo, env=self.env, capture_output=True, text=True)
        return done.returncode, done.stdout + done.stderr

    def assert_fault(self, *wanted):
        self.commit("work")
        code, said = self.check()
        self.assertEqual(code, 1, said)
        for line in wanted:
            self.assertIn(line, said)
        return said

    def test_clean_branch(self):
        self.script("src/app/more.gd", "var base: Base\n")
        self.write("tools/fine.py", "x = 1\n")
        self.commit("work")
        code, said = self.check()
        self.assertEqual(code, 0, said)
        self.assertNotIn("FAULT", said)
        self.assertIn("8 of 8 checks ran", said)
        self.assertIn("forwarder", said)
        self.assertIn("this is not the gate", said)

    def test_every_fault_is_named_in_one_run(self):
        self.write("tools/bad.py", "x = 1\ny = 'BADRUFF'\nz = 'BADRUFF'\n")
        self.script("src/core/bad.gd", "var a = 1  # BADLINT\nvar b := Thread.new()\n")
        self.write("src/core/bare.gd", "pass\n")
        self.assert_fault("FAULT ruff: tools/bad.py:2: F1", "FAULT ruff: tools/bad.py:3: F1",
                          "FAULT gdlint: src/core/bad.gd:1: some-rule", "FAULT uid: src/core/bare.gd:1:",
                          "FAULT architecture: src/core/bad.gd:2: thread_new 1, allowed 0")

    def test_machine_path(self):
        self.write("notes.txt", "one\nat " + "/" + "home/someone/x\n")
        self.assert_fault("FAULT paths: notes.txt:2:")

    def test_uncommitted_and_untracked_files_are_checked(self):
        self.write("new.txt", "/" + "tmp/x\n")
        code, said = self.check()
        self.assertEqual(code, 1, said)
        self.assertIn("FAULT paths: new.txt:1:", said)

    def test_upward_edge(self):
        self.script("src/core/base.gd", "class_name Base\nvar top: Top\n")
        self.assert_fault("FAULT architecture: src/core/base.gd:2: upward_edge 1, allowed 0: core names Top")

    def test_smoke_and_local_check_share_new_receivers_and_multiline_loads(self):
        self.script("src/core/base.gd", """class_name Base
var top = load(
    'res://src/app/top.gd')
func run(): Other._secret()
""")
        self.assert_fault("base.gd:3: upward_edge", "base.gd:4: new private_reach: Other._secret")
        report = self.scan({"dynamic": {"bake_read": r'\bload\(\s*"res://src/app/(?:top|other)\.gd"\s*\)'}})
        self.assertEqual(report["hits"]["bake_read"]["res://src/core/base.gd"], [2])
        self.assertEqual(report["references"]["res://src/core/base.gd"], [["res://src/app/top.gd", "top.gd", 3]])
        self.assertEqual(report["extra"], ["src/core/base.gd:4: new private_reach: Other._secret"])

    def scan(self, settings):
        encoded = json.dumps(settings, ensure_ascii=False).encode().hex()
        command = f'"$1" "-B" "tools/architecture_scan.py" "." "{encoded}"'
        result = subprocess.run(["sh", "-c", command, "scan", sys.executable],
                                cwd=self.repo, env=self.env, check=True, capture_output=True, text=True)
        return json.loads(result.stdout)

    def test_typing_settings_survive_shell(self):
        report = self.scan({"rules": {"res://src/é (old)/": 0}, "roots": ["res://src"],
                            "warnings": ["unsafe_call_argument"],
                            "ceilings": {"directory_rules_excluded": 1, "unsafe_warning_ignores": 0}})
        self.assertEqual(report, {"excluded": 1, "ignores": 0, "problems": []})

    def test_file_without_layer(self):
        self.script("src/odd/thing.gd", "pass\n")
        self.assert_fault("FAULT architecture: src/odd/thing.gd:1: no layer")

    def test_tiers(self):
        self.script("tests/new_smoke.gd", "extends Node\n")
        self.assert_fault("FAULT tiers: tests/new_smoke.gd:1:")

    def test_facts_copy(self):
        self.write("tools/copy.py", "x = 1\ny = 'COPIED_RULE'\n")
        self.assert_fault("FAULT facts: tools/copy.py:2:")

    def test_missing_tool_is_a_skip_and_not_a_pass(self):
        self.write("tools/fine.py", "x = 1\n")
        self.commit("work")
        self.env["RUFF"] = ""
        self.env["PATH"] = os.path.dirname(shutil.which("git"))
        self.env["MUME_STORAGE"] = str(self.tmp / "none")
        code, said = self.check()
        if "SKIP ruff" not in said:
            self.skipTest("this machine finds ruff beside the made-up repository")
        self.assertEqual(code, 3, said)
        self.assertIn("INCOMPLETE", said)
        self.assertIn("not run (no pass): ruff", said)


class TheRealRules(unittest.TestCase):
    def test_the_architecture_smoke_still_reads_as_text(self):
        spec = importlib.util.spec_from_file_location("text_check_real", REAL / "tools" / "text_check.py")
        tool = importlib.util.module_from_spec(spec)
        sys.modules[spec.name] = tool
        spec.loader.exec_module(tool)
        rules = tool.Rules((REAL / tool.SMOKE).read_text(encoding="utf-8"))
        allowed = json.loads((REAL / tool.ALLOWLIST).read_text(encoding="utf-8"))["counts"]
        known = set(rules.kinds) | set(rules.uncounted) | {"upward_edge", "misfiled"}
        self.assertEqual(sorted(set(allowed) - known), [])
        for pattern in rules.kinds.values():
            tool.re.compile(pattern)
        for part in (rules.layers, rules.roots, rules.families, rules.counted, rules.owners, rules.owner_dirs):
            self.assertTrue(part)


if __name__ == "__main__":
    unittest.main()
