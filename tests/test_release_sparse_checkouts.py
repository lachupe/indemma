import ast
from pathlib import Path
import re
import unittest

import yaml


ROOT = Path(__file__).resolve().parents[1]
WORKFLOWS = ROOT / ".github/workflows"
SCRIPT_CALL = re.compile(
    r"""(?:^|[;&|(])[ \t]*(?:(?:if|elif|then|do|exec|!)\s+)*python3[ \t]+"""
    r"""(?:"([^"\n]+\.py)"|'([^'\n]+\.py)'|([\w./-]+\.py))(?=$|[\s;&|<>()])""",
    re.MULTILINE,
)


def python_scripts(steps):
    for step in steps:
        run = step.get("run", "").replace("\\\n", "")
        for match in SCRIPT_CALL.finditer(run):
            yield Path(next(path for path in match.groups() if path is not None))


def imported_names(source):
    package = source.parent.parts
    tree = ast.parse((ROOT / source).read_bytes(), filename=str(source))
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            yield from (alias.name for alias in node.names)
        elif isinstance(node, ast.ImportFrom) and node.level <= len(package):
            prefix = package[:len(package) - node.level + 1] if node.level else ()
            parts = (*prefix, node.module) if node.module else prefix
            module = ".".join(parts)
            if module:
                yield module
            stem = module + "." if module else ""
            yield from (stem + alias.name for alias in node.names if alias.name != "*")


def module_files(name):
    module = Path(*name.split("."))
    for source in (module / "__init__.py", module.with_suffix(".py")):
        if (ROOT / source).is_file():
            yield source
            break
    else:
        if not (ROOT / module).is_dir():
            return
    for parent in module.parents[:-1]:
        initializer = parent / "__init__.py"
        if (ROOT / initializer).is_file():
            yield initializer


def import_closure(script):
    pending = [script]
    seen = {script}
    while pending:
        for name in imported_names(pending.pop()):
            for source in module_files(name):
                if source not in seen:
                    seen.add(source)
                    pending.append(source)
    return seen


def sparse_contains(source, paths, cone_mode):
    return any(source.is_relative_to(path) or (cone_mode and path.is_relative_to(source.parent)) for path in paths)


def sparse_checkouts(steps):
    for step in steps:
        inputs = step.get("with", {})
        if "sparse-checkout" in inputs:
            paths = [Path(line.strip().lstrip("/")) for line in inputs["sparse-checkout"].splitlines() if line.strip()]
            cone_mode = str(inputs.get("sparse-checkout-cone-mode", True)).lower() == "true"
            yield paths, cone_mode


class ReleaseSparseCheckouts(unittest.TestCase):
    def test_sparse_jobs_include_python_import_closure(self):
        missing = []
        for workflow in sorted(WORKFLOWS.glob("*.yml")):
            jobs = yaml.safe_load(workflow.read_text(encoding="utf-8"))["jobs"]
            for name, job in jobs.items():
                steps = job.get("steps", [])
                for paths, cone_mode in sparse_checkouts(steps):
                    for script in sorted(set(python_scripts(steps))):
                        job_path = f"{workflow.name} job {name}"
                        if not (ROOT / script).is_file():
                            missing.append(f"{job_path}: script {script} is missing from the repository")
                            continue
                        for source in sorted(import_closure(script)):
                            if not sparse_contains(source, paths, cone_mode):
                                missing.append(f"{job_path}: {source} required by {script} is outside sparse-checkout")
        if missing:
            self.fail("\n".join(missing))
