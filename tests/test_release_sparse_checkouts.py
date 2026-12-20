# guards: .github/workflows/*.yml .github/workflows/*.yaml tools/*.py bake/*.py
import os
import re
import shlex
import sys
import tempfile
import unittest
from dataclasses import dataclass
from fnmatch import fnmatchcase
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from pick_tests import python_import_closure  # noqa: E402
import gate_lists  # noqa: E402


WORKFLOWS = ROOT / ".github/workflows"
SHELL_TOKEN = re.compile(
    r"(?P<comment>\#[^\n]*)|(?P<redirect>\d*(?:<<<|<<-?|>>|<>|>&|<&|>\||[<>]))|(?P<separator>[;&|()\n]+)|"
    r"""(?P<word>(?:[^ \t\r\n;&|()<>'"\\]+|'[^']*'|"(?:\\.|[^"\\])*"|\\.)+)"""
)
ASSIGNMENT = re.compile(r"[A-Za-z_]\w*=")
MODULE = re.compile(r"[\w-]+(?:\.[\w-]+)*")
COMMAND_PREFIXES = {"if", "elif", "then", "else", "while", "until", "do", "exec", "!", "env"}


@dataclass(frozen=True)
class SparseCheckout:
    path: Path
    entries: tuple[str, ...]
    cone_mode: bool
    nested_paths: tuple[Path, ...] = ()


def sparse_checkouts(steps):
    checkouts = []
    for step in steps:
        if step.get("uses", "").startswith("actions/checkout@"):
            inputs = step.get("with") or {}
            checkouts.append((Path(os.path.normpath(inputs.get("path") or ".")), inputs))
    for path, inputs in checkouts:
        if "repository" in inputs and inputs["repository"] != "${{ github.repository }}":
            continue
        sparse = inputs.get("sparse-checkout") or ""
        if sparse.strip():
            cone_mode = str(inputs.get("sparse-checkout-cone-mode", True)).lower() == "true"
            nested = tuple(other for other, _ in checkouts if other != path and other.is_relative_to(path))
            yield SparseCheckout(path, tuple(sparse.splitlines()), cone_mode, nested)


def cone_directories(entries):
    return tuple(Path(entry.strip().lstrip("/")) for entry in entries if entry.strip())


def match_path(parts, pattern):
    if not pattern:
        return not parts
    if not parts:
        return False
    if pattern[0] == "**":
        return len(pattern) == 1 or any(match_path(parts[index:], pattern[1:]) for index in range(len(parts)))
    return fnmatchcase(parts[0], pattern[0]) and match_path(parts[1:], pattern[1:])


def non_cone_contains(source, entries):
    for candidate in (source, *source.parents[:-1]):
        for entry in reversed(entries):
            pattern = entry.rstrip()
            if not pattern or pattern.startswith("#"):
                continue
            excluded = pattern.startswith("!")
            if excluded:
                pattern = pattern[1:]
            if pattern.endswith("/") and candidate == source:
                continue
            pattern = pattern.rstrip("/")
            if pattern.startswith((r"\#", r"\!")):
                pattern = pattern[1:]
            if "/" in pattern:
                matches = match_path(candidate.parts, pattern.lstrip("/").split("/"))
            else:
                matches = fnmatchcase(candidate.name, pattern)
            if matches:
                return not excluded
    return False


def sparse_contains(source, checkout):
    if not checkout.cone_mode:
        return non_cone_contains(source, checkout.entries)
    return any(folder.is_relative_to(source.parent) or (folder.parts and source.is_relative_to(folder))
               for folder in cone_directories(checkout.entries))


def shell_commands(run):
    words = []
    redirect = False
    for token in SHELL_TOKEN.finditer(run.replace("\\\n", "")):
        if token.lastgroup == "comment":
            continue
        if token.lastgroup == "redirect":
            redirect = True
        elif token.lastgroup == "word":
            if not redirect:
                words.append(shlex.split(token[0])[0])
            redirect = False
        else:
            if words:
                yield words
            words = []
            redirect = False
    if words:
        yield words


def command_args(words):
    return next((words[index:] for index, word in enumerate(words)
                 if word not in COMMAND_PREFIXES and not ASSIGNMENT.match(word)), [])


def python_target(args):
    args = iter(args)
    for arg in args:
        if arg == "-m":
            return next(args, ""), True
        if arg == "--":
            return next(args, ""), False
        if arg.startswith("-c") or arg == "-":
            break
        if arg in {"-W", "-X", "--check-hash-based-pycs"}:
            next(args, None)
        elif not arg.startswith("-"):
            return arg, False
    return "", False


def checkout_relative(cwd, target, checkout):
    path = Path(os.path.normpath(cwd / target))
    if path.is_absolute() or path.parts[:1] == ("..",) or not path.is_relative_to(checkout.path):
        return None
    if any(path.is_relative_to(nested) for nested in checkout.nested_paths):
        return None
    return path.relative_to(checkout.path)


def python_scripts(run, root, checkout, cwd, wrappers=frozenset()):
    for words in shell_commands(run):
        args = command_args(words)
        if not args:
            continue
        command, *args = args
        executable = Path(command).name
        if executable in {"python", "python3"}:
            target, as_module = python_target(args)
        elif command.endswith(".py"):
            target, as_module = command, False
        else:
            shell = command
            if executable in {"bash", "sh"}:
                shell, _ = python_target(args)
            if shell.endswith(".sh"):
                wrapper = checkout_relative(cwd, shell, checkout)
                if wrapper is not None and wrapper not in wrappers and (root / wrapper).is_file():
                    yield from python_scripts((root / wrapper).read_text(encoding="utf-8"), root, checkout,
                                              cwd, wrappers | {wrapper})
            continue
        module_root = None
        if as_module:
            if not MODULE.fullmatch(target):
                continue
            package = checkout_relative(cwd, target.replace(".", "/"), checkout)
            if package is None:
                continue
            directory = root / package
            if (directory / "__init__.py").is_file() or (directory / "__main__.py").is_file():
                script = package / "__main__.py"
            else:
                script = package.with_suffix(".py")
                if not (root / script).is_file():
                    continue
            module_root = checkout_relative(cwd, ".", checkout) or Path(".")
        elif target.endswith(".py"):
            script = checkout_relative(cwd, target, checkout)
        else:
            continue
        if script is not None:
            yield script, module_root, wrappers


def sparse_job_issues(root, steps, job_path, working_directory="."):
    for checkout in sparse_checkouts(steps):
        if checkout.cone_mode:
            invalid = [folder for folder in cone_directories(checkout.entries) if not (root / folder).is_dir()]
            if invalid:
                for folder in invalid:
                    yield f"{job_path}: cone-mode sparse-checkout entry {folder} is not a directory"
                continue
        calls = set()
        for step in steps:
            cwd = Path(step.get("working-directory", working_directory))
            calls.update(python_scripts(step.get("run") or "", root, checkout, cwd))
        for script, module_root, wrappers in sorted(calls, key=lambda call: (call[0], str(call[1]), sorted(call[2]))):
            if not (root / script).is_file():
                yield f"{job_path}: script {script} is missing from the repository"
                continue
            sources = {Path(path) for path in python_import_closure(script.as_posix(), root, module_root=module_root)}
            for source in sorted(sources | wrappers):
                if not sparse_contains(source, checkout):
                    yield f"{job_path}: {source} required by {script} is outside sparse-checkout"


class ReleaseSparseCheckouts(unittest.TestCase):
    def test_sparse_jobs_include_python_import_closure(self):
        missing = []
        for workflow in sorted((*WORKFLOWS.glob("*.yml"), *WORKFLOWS.glob("*.yaml"))):
            definition = yaml.safe_load(workflow.read_text(encoding="utf-8"))
            workflow_default = definition.get("defaults", {}).get("run", {}).get("working-directory", ".")
            for name, job in definition["jobs"].items():
                directory = job.get("defaults", {}).get("run", {}).get("working-directory", workflow_default)
                missing.extend(sparse_job_issues(ROOT, job.get("steps", []), f"{workflow.name} job {name}", directory))
        self.assertEqual(missing, [], "\n".join(missing))

    def test_python_and_workflow_changes_pick_the_guard(self):
        for path in (".github/workflows/future.yml", ".github/workflows/future.yaml",
                     "tools/release/future/tool.py", "bake/shared/future/step.py"):
            with self.subTest(path=path):
                picked, _ = gate_lists.select([path], "land", "python", ROOT)
                self.assertIn("tests.test_release_sparse_checkouts", picked)


class SparseCheckoutHelpers(unittest.TestCase):
    def setUp(self):
        working_tree = self.enterContext(tempfile.TemporaryDirectory())
        self.root = Path(working_tree)

    def write(self, name, contents=""):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(contents, encoding="utf-8")

    def check(self, patterns, command="python3 tools/release/task.py", **inputs):
        steps = [{"uses": "actions/checkout@v5", "with": {"sparse-checkout": patterns, **inputs}}, {"run": command}]
        return list(sparse_job_issues(self.root, steps, "test.yaml job sparse"))

    def test_missing_direct_import(self):
        self.write("tools/release/task.py", "from bake.shared import support")
        self.write("bake/shared/support.py")
        self.assertEqual(self.check("tools/release"), [
            "test.yaml job sparse: bake/shared/support.py required by tools/release/task.py is outside sparse-checkout"
        ])

    def test_missing_transitive_import(self):
        self.write("tools/release/task.py", "import helper")
        self.write("tools/release/helper.py", 'import importlib\nimportlib.import_module("bake.shared.support")')
        self.write("bake/shared/support.py")
        self.assertEqual(self.check("tools/release"), [
            "test.yaml job sparse: bake/shared/support.py required by tools/release/task.py is outside sparse-checkout"
        ])

    def test_sibling_import(self):
        self.write("tools/release/task.py", 'def run():\n    __import__("helper")')
        self.write("tools/release/helper.py")
        self.assertEqual(python_import_closure("tools/release/task.py", self.root),
                         {"tools/release/task.py", "tools/release/helper.py"})
        self.assertEqual(self.check("tools/release"), [])

    def test_cone_includes_parent_initializer_and_follows_its_imports(self):
        self.write("tools/release/task.py", "from bake.shared import support")
        self.write("bake/__init__.py", "from bake.shared import config")
        self.write("bake/shared/support.py")
        self.write("bake/shared/config.py")
        self.assertEqual(python_import_closure("tools/release/task.py", self.root),
                         {"tools/release/task.py", "bake/__init__.py", "bake/shared/support.py", "bake/shared/config.py"})
        self.assertEqual(self.check("tools/release\nbake/shared"), [])

    def test_cone_file_entry_is_an_error(self):
        self.write("tools/release/task.py")
        self.assertEqual(self.check("tools/release/task.py"), [
            "test.yaml job sparse: cone-mode sparse-checkout entry tools/release/task.py is not a directory"
        ])

    def test_cone_root_entry_includes_only_root_files(self):
        checkout = SparseCheckout(Path("."), (".",), True)
        self.assertTrue(sparse_contains(Path("task.py"), checkout))
        self.assertFalse(sparse_contains(Path("tools/task.py"), checkout))

    def test_non_cone_patterns_can_exclude_and_reinclude(self):
        checkout = SparseCheckout(Path("."), (
            "tools/release/*.py", "!tools/release/private*.py", "tools/release/private_api.py", "# *.sh"
        ), False)
        for path, present in (("tools/release/task.py", True), ("tools/release/private_config.py", False),
                              ("tools/release/private_api.py", True), ("tools/release/sub/task.py", False),
                              ("tools/release/task.sh", False)):
            with self.subTest(path=path):
                self.assertEqual(sparse_contains(Path(path), checkout), present)

    def test_non_cone_recursive_patterns_match_directories_and_descendants(self):
        checkout = SparseCheckout(Path("."), ("!tools/**/secret.py", "/tools/", "/tools/secret.py"), False)
        self.assertTrue(sparse_contains(Path("tools/secret.py"), checkout))
        self.assertFalse(sparse_contains(Path("tools/nested/secret.py"), checkout))
        self.assertTrue(sparse_contains(Path("tools/nested/task.py"), checkout))
        self.assertFalse(sparse_contains(Path("vendor/tools/nested/task.py"), checkout))

    def test_foreign_checkout_and_checkout_without_sparse_entries_are_ignored(self):
        steps = [
            {"uses": "actions/checkout@v5", "with": None},
            {"uses": "actions/checkout@v5", "with": {"sparse-checkout": " \n "}},
            {"uses": "actions/checkout@v5", "with": {"repository": "org/other", "sparse-checkout": "vendor"}},
            {"uses": "third-party/action@v1", "with": {"sparse-checkout": "vendor"}},
        ]
        self.assertEqual(list(sparse_checkouts(steps)), [])

    def test_scripts_are_resolved_relative_to_the_checkout_path(self):
        self.write("tools/release/task.py", "import helper")
        self.write("tools/release/helper.py")
        self.assertEqual(self.check("tools/release", "python3 source/tools/release/task.py",
                                    repository="${{ github.repository }}", path="source"), [])
        self.assertEqual(self.check("tools/release", "python3 source/tools/release/typo.py", path="source"), [
            "test.yaml job sparse: script tools/release/typo.py is missing from the repository"
        ])

    def test_scripts_in_nested_foreign_checkouts_are_ignored(self):
        self.write("tools/release/task.py")
        steps = [
            {"uses": "actions/checkout@v5", "with": {"sparse-checkout": "tools/release"}},
            {"uses": "actions/checkout@v5", "with": {"repository": "org/other", "path": "vendor"}},
            {"run": "python3 vendor/tool.py; python3 tools/release/task.py"},
        ]
        self.assertEqual(list(sparse_job_issues(self.root, steps, "test.yaml job sparse")), [])

    def test_module_call_in_checkout_working_directory_includes_initializer(self):
        self.write("tools/__init__.py")
        self.write("tools/release/__init__.py")
        self.write("tools/release/task.py")
        steps = [
            {"uses": "actions/checkout@v5", "with": {
                "path": "source", "sparse-checkout": "tools/release/task.py", "sparse-checkout-cone-mode": False
            }},
            {"run": "python3 -u -m release.task", "working-directory": "source/tools"},
        ]
        self.assertEqual(list(sparse_job_issues(self.root, steps, "test.yaml job sparse")), [
            "test.yaml job sparse: tools/release/__init__.py required by tools/release/task.py is outside sparse-checkout"
        ])

    def test_python_invocations_ignore_shell_comments(self):
        self.write("tools/release/second.py")
        run = """# note; python3 ignored.py
FOO="two words" python3 -u -B "tools/release/first script.py" # note; python ignored.py
if python -X dev -m tools.release.second; then ./tools/release/third.py; fi
echo 'text; python3 ignored.py' > ignored.py
python3 -m pip install build
"""
        checkout = SparseCheckout(Path("."), (), True)
        calls = list(python_scripts(run, self.root, checkout, Path(".")))
        self.assertEqual([(script.as_posix(), module_root) for script, module_root, _ in calls], [
            ("tools/release/first script.py", None), ("tools/release/second.py", Path(".")),
            ("tools/release/third.py", None)
        ])

    def test_shell_wrapper_invocations_are_checked(self):
        self.write("tools/release/task.py", "import bake.shared.support")
        self.write("bake/shared/support.py")
        self.write("tools/release/run.sh", "# note; python3 ignored.py\npython -B tools/release/task.py\n")
        self.assertEqual(self.check("tools/release", "bash -e tools/release/run.sh"), [
            "test.yaml job sparse: bake/shared/support.py required by tools/release/task.py is outside sparse-checkout"
        ])


if __name__ == "__main__":
    unittest.main()
