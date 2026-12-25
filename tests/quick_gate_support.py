"""The scratch repository the quick-gate, cache and verifier tests share (tests/test_quick_gate_cache.py, _gate.py, _verifier.py): a copy of the real shell tooling and a fake engine. Not a test module."""

# reads: world
import atexit
import concurrent.futures
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import unittest
from pathlib import Path

REAL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REAL / "tools"))
import pick_tests  # noqa: E402
import status_store  # noqa: E402
import test_cache  # noqa: E402
sys.path.insert(0, str(REAL))
from bake.shared import manifest  # noqa: E402

from tests.status_support import ROOT as STATUS_ROOT

COPIED = ["tests/run_all.sh", "tests/shared_split.py", "run.sh", "map.conf", "tools/godot_slot.sh", "tools/machine.sh", "tools/lib/machine.sh", "bake/shared/slot_charge.py", "tools/lib/gate_phase.sh", "tools/lib/gate_tokens.sh", "tools/lib/log_guard.py", "tools/gate_json.py", "tools/test_cache.py", "tools/part_cache.py",
          "tools/pick_tests.py", "tools/gate_lists.py", "tests/quick_tests.txt", "tests/land_tests.txt", "tools/gate_auto.py", "bake/__init__.py", "bake/shared/__init__.py", "bake/shared/paths.py", "bake/inputs/__init__.py", "bake/bake_inputs.py", "bake/shared/hand_layer_files.py", "bake/inputs/bed_cells_fault.py", "bake/inputs/curtain_spec.py", "bake/inputs/ditch_spec.py", "bake/shared/manifest.py", "bake/shared/reads.py", "bake/shared/step_rows.py", "bake/folders.json", "bake/shared/godot_variant.py", "bake/shared/found_layer.py", "bake/shared/keyed_table.py", "bake/shared/data_sums.py", "bake/shared/overlay_defaults.py", "bake/shared/found_facts.json", "bake/shared/godot_bytes.py", "bake/inputs/hand_layers.py", "bake/shared/keys.py", "bake/shared/exit_rule.py", "bake/shared/common.py", "bake/shared/vocab.py", "bake/shared/code_ran.py", "data/vocab/terrain_kinds.json", "data/vocab/step_words.json", "data/vocab/directions.json", "tools/gate_results.py", "tools/quick_gate.sh", "tools/verifier.sh", "tools/worktree_setup.sh", "tools/py_tests.sh", "tools/uid_check.py", "tools/status.py", "tools/status_store.py", "tools/status_messages.py", "tools/status_wake.py", "tools/ticket_ids.py"]
COPIED = list(dict.fromkeys(COPIED + [str(path.relative_to(STATUS_ROOT)) for folder, names in (("tools", "status*.py"), ("tools/lib", "*.sh"), ("bake/inputs", "*_spec.py"))
                                      for path in sorted((STATUS_ROOT / folder).glob(names))]))

ENGINE = r'''#!/bin/bash
script="" list="" previous=""
for a in "$@"; do
  [[ "$previous" == --script ]] && script="$a"
  [[ "$a" == --tests=* ]] && list="${a#--tests=}"
  previous="$a"
done
echo "Godot Engine v4.7.2.stable.official - https://godotengine.org"
if [[ "$script" == tests/shared_runner.gd ]]; then
  while read -r name; do
    [[ -z "$name" ]] && continue
    echo "$name" >> "$ENGINE_LOG"
    code=0; grep -q FAIL "tests/$name.gd" && code=1
    echo "@@shared begin $name"; sed -n 's/^# log: //p' "tests/$name.gd"; echo "@@shared end $name $code 0.1 0 $(grep -c '^# log: ERROR' "tests/$name.gd")"
  done < "$list"
  exit 0
fi
echo "$(basename "$script" .gd)" >> "$ENGINE_LOG"
sed -n 's/^# log: //p' "$script"
while read -r _ verb path; do
  case "$verb" in
    reads:) cat "$path" > /dev/null 2>&1 ;;
    lists:) ls "$path" > /dev/null 2>&1 ;;
    asks:) test -e "$path" ;;
  esac
done < <(grep -E '^# (reads|lists|asks): ' "$script")
[[ -z "${ENGINE_SLEEP:-}" ]] || { echo $$ > "$ENGINE_LOG.pid"; exec sleep "$ENGINE_SLEEP"; }
if [[ -n "${ENGINE_HOLD:-}" && "$(basename "$script" .gd)" == "${ENGINE_HOLD_TEST:-}" ]]; then
  until rm "$ENGINE_HOLD" 2>/dev/null; do sleep 0.05; done
fi
killed="$(sed -n 's/^# killed: //p' "$script")"
[[ -z "$killed" ]] || exit "$killed"
grep -q FAIL "$script" && exit 1
exit 0
'''
TIERS = """alpha_smoke fast
beta_smoke fast
gamma_smoke map
timed_smoke fast serial
scripts_compile_smoke fast
"""


_SCRATCH_LOCK = threading.Lock()
_SCRATCH_TEMPLATE = None


def _laid_scratch():
    global _SCRATCH_TEMPLATE
    with _SCRATCH_LOCK:
        if _SCRATCH_TEMPLATE is not None and _SCRATCH_TEMPLATE.is_dir():
            return _SCRATCH_TEMPLATE
        base = Path(tempfile.mkdtemp(prefix="quick-gate-tmpl-"))
        atexit.register(shutil.rmtree, base, True)
        repo = base / "repo"
        for folder in ("tests", "tools", "src", "data", "scenes", "assets", "bin", ".godot"):
            (repo / folder).mkdir(parents=True)
        shaders = {name for code in manifest.STEP_CODE.values() for name in code.godot if name.endswith((".gdshader", ".gdshaderinc"))}
        for name in COPIED + sorted(shaders - set(COPIED)):
            (repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(REAL / name, repo / name)
        for name in ("alpha_smoke", "beta_smoke", "gamma_smoke", "timed_smoke", "scripts_compile_smoke", "shared_runner",
                     "test_support"):
            (repo / "tests" / f"{name}.gd").write_text(f"# {name}\n")
        (repo / "tests/tiers.txt").write_text(TIERS)
        (repo / "bake/recipe.py").write_text("RELEASE_STEPS = {}\n")
        (repo / "tests/leaks.txt").write_text("")
        (repo / "src/thing.gd").write_text("# a script\n")
        (repo / "data/thing.json").write_text('{"a": 1}\n')
        (repo / "project.godot").write_text("; scratch\n")
        (repo / "tests/test_fine.py").write_text(
            "import unittest\nclass T(unittest.TestCase):\n    def test_it(self):\n        pass\n")
        (repo / ".gitignore").write_text(".godot/\n__pycache__/\n")
        engine = base / "engine.sh"
        engine.write_text(ENGINE)
        engine.chmod(0o755)
        profile = base / "bin"
        profile.mkdir()
        (profile / "powerprofilesctl").write_text("#!/bin/sh\necho balanced\n")
        (profile / "powerprofilesctl").chmod(0o755)
        (base / "map.xml").write_text("<map/>\n")
        git_env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        git_env.update(GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        for args in (("init", "-q", "-b", "main"), ("add", "-A"), ("commit", "-q", "-m", "first"),
                     ("update-ref", "refs/remotes/origin/main", "HEAD")):
            subprocess.run(["git", *args], cwd=repo, env=git_env, capture_output=True, text=True, check=True)
        _SCRATCH_TEMPLATE = base
        return _SCRATCH_TEMPLATE


class Scratch(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="quick-gate-test-"))
        shutil.copytree(_laid_scratch(), self.tmp, dirs_exist_ok=True)
        self.repo = self.tmp / "repo"
        engine = self.tmp / "engine.sh"
        profile = self.tmp / "bin"
        self.engine_log = self.tmp / "engine.log"
        self.env = status_store.scratch_env({k: v for k, v in os.environ.items()
                    if not k.startswith(("GODOT_SLOT", "VERIFIER", "TEST_CACHE", "MUME", "SHARED_GROUPS", "GIT_", "GATE_", "NICE", "SCRATCH", "STAGGER", "LANDING_", "TEST_RECORD"))}, self.tmp)
        self.env.update(
            PATH=f"{profile}:{self.env['PATH']}", GODOT_BIN=str(engine), ENGINE_LOG=str(self.engine_log),
            MUME_MAP=str(self.tmp / "map.xml"), MUME_MACHINE_CONF=str(self.tmp / "machine.conf"), INDEMMA_TEST_DATA=str(self.tmp / "user"), TMPDIR=str(self.tmp),
            GODOT_SLOT_DIR=str(self.tmp / "slots"), GODOT_SLOT_THERMAL_DIR=str(self.tmp / "none"),
            GODOT_SLOT_LOAD="100000", GODOT_SLOT_MEM_GB="0", GODOT_SLOT_GB="0", STAGGER="0", GODOT_SLOT_POLL="0.05",
            GODOT_SLOT_WAIT="30", VERIFIER_RECORD_BUDGET="0", VERIFIER_WORKTREE=str(self.tmp / "verifier-wt"), VERIFIER_REF="main",
            GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def git(self, *args, cwd=None):
        return subprocess.run(["git", *args], cwd=cwd or self.repo, env=self.env, capture_output=True, text=True,
                              check=True).stdout.strip()

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)
        return self.git("rev-parse", "HEAD")

    def run_in(self, *command, cwd=None, **env):
        return subprocess.run(command, cwd=cwd or self.repo, env={**self.env, **env}, capture_output=True, text=True,
                              timeout=120)

    def run_all(self, *args):
        out = self.tmp / f"out-{len(list(self.tmp.glob('out-*')))}"
        done = self.run_in("tests/run_all.sh", "--jobs=1", f"--out={out}", *args)
        results = {}
        for line in (out / "results.txt").read_text().splitlines():
            words = line.split()
            results[words[0]] = " ".join(w for w in words[1:] if not w.startswith("wait="))
        return done, results

    def engine_ran(self):
        ran = self.engine_log.read_text().split() if self.engine_log.exists() else []
        self.engine_log.unlink(missing_ok=True)
        return sorted(ran)

MANIFEST = "# alpha\n# reads: data/thing.json\n# lists: data/folder\n# asks: data/maybe.json\n"


class _CapturingResult(unittest.TestResult):
    def __init__(self):
        super().__init__()
        self.events = []

    def startTest(self, test):
        super().startTest(test)
        self.events.append(("startTest", (test,)))

    def stopTest(self, test):
        super().stopTest(test)
        self.events.append(("stopTest", (test,)))

    def addError(self, test, err):
        super().addError(test, err)
        self.events.append(("addError", (test, err)))

    def addFailure(self, test, err):
        super().addFailure(test, err)
        self.events.append(("addFailure", (test, err)))

    def addSuccess(self, test):
        super().addSuccess(test)
        self.events.append(("addSuccess", (test,)))

    def addSkip(self, test, reason):
        super().addSkip(test, reason)
        self.events.append(("addSkip", (test, reason)))

    def addExpectedFailure(self, test, err):
        super().addExpectedFailure(test, err)
        self.events.append(("addExpectedFailure", (test, err)))

    def addUnexpectedSuccess(self, test):
        super().addUnexpectedSuccess(test)
        self.events.append(("addUnexpectedSuccess", (test,)))

    def addSubTest(self, test, subtest, err):
        super().addSubTest(test, subtest, err)
        self.events.append(("addSubTest", (test, subtest, err)))


def _flatten_tests(suite):
    items = []
    for item in suite:
        if isinstance(item, unittest.TestSuite):
            items.extend(_flatten_tests(item))
        else:
            items.append(item)
    return items


class ParallelSuite(unittest.TestSuite):
    def __init__(self, tests=(), heavy=()):
        super().__init__(tests)
        self._heavy = set(heavy)

    def run(self, result, debug=False):
        tests = _flatten_tests(self)
        if debug or len(tests) <= 1:
            return super().run(result, debug=debug)
        _laid_scratch()
        ordered = sorted(tests, key=lambda t: 0 if getattr(t, "_testMethodName", "") in self._heavy else 1)
        workers = min(6, os.cpu_count() or 4)
        with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
            futures = [pool.submit(self._run_case, t) for t in ordered]
            for fut in futures:
                captured = fut.result()
                if result.shouldStop:
                    break
                for name, args in captured.events:
                    getattr(result, name)(*args)
        return result

    @staticmethod
    def _run_case(test):
        captured = _CapturingResult()
        test(captured)
        return captured
