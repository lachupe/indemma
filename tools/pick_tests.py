#!/usr/bin/env python3
"""Picks the tests a change needs, by the files it touches (TODO T.12; tools/land.sh uses it).

    tools/pick_tests.py [--base=REV] [--head=REV] [--files=a,b,...] [--explain] [--format=names|land]
                        [--map-budget=SECONDS]
    tools/pick_tests.py --record=FILE.strace          (run_all.sh --record-deps: what a test opened)
    tools/pick_tests.py --python-modules [--files=a,b,... | --files-from=FILE]   (tools/quick_gate.sh: the Python test
                                                           modules a change needs)
    tools/pick_tests.py --always                      (the ALWAYS tests, one a line: the gate runs them too)
    tools/pick_tests.py --covers=src/x.gd             (the smokes that exercise a file, nearest first, and the method)
    tools/pick_tests.py --index [--out=PATH]          (the tests index on stdout, or into PATH; generated on demand, not committed)
    tools/pick_tests.py --index --durations           (prints tier, last seconds and size per test; writes nothing)

--covers answers from the recorded opens (the common git directory's test-deps/NAME.txt) for each test that has a record,
and from the static code graph (preload/load/extends/res:// paths, class_name uses, scenes and shaders, at any depth,
the steps shown) for the others; each line says which ("recorded" or "static"). The index is static only (tests'
direct uses, one step; the reverse table likewise), so it does not change with a run's timings or the machine; the
durations are printed on demand.

The changed files are those that differ between BASE (origin/main by default) and HEAD, or those --files names.
Each kind of file picks tests its own way:

- Text (docs, *.md, pictures, .import/.uid files): no test.
- The tests' own machinery (CORE_FILES: test_support, the runners, tiers.txt, run.sh, project.godot ...): every fast
  test.
- A test itself: that test.
- Code (.gd, shaders, scenes, .tres): the tests within DEPTH steps of it in the code graph, where a step is a res://
  path written in a file (extends, preload, load, a constant, a shader's #include, a scene's ext_resource) or a
  class_name named in a script; and, so that the file is always compiled by some test, the NEAREST tests that reach
  it at all. A test reaches nearly every script within a few steps (most name MapExplorer or Protocol, which name
  everything), so all of them would be every test: the deep reaches are left to the fast tier run on main.
- Data (anything else: data/**/*.json, .bin, .xml, models, textures): the tests that opened it, as recorded by
  tests/run_all.sh --record-deps (the common git directory's test-deps/NAME.txt, from strace: touched() below, which
  tools/test_cache.py also makes a test's cache key from); for a test never
  recorded, the files its code graph names, at any depth, and the folders it names ("res://data/world/readings/").
  Data written as code constants reaches almost every test through the graph; what a test opens does not.

The fast tests picked, with the fixed core (ALWAYS), are printed one a line (--format=land: one comma-separated
line), python_unittests where a Python file changed; then the map-tier tests the change reaches, after
"# suggested (map tier): ", which a landing does not run unless it names them. --explain (on stderr) says which
changed file picked each test, and which reached none. Nothing here runs Godot or changes a file.

--python-modules selects the worker checks using test edits, direct imports, exact paths and literal guards.
--python-modules --landing expands the selection to the merged branch's Python checks
(tools/py_tests.sh runs them, a process each): a changed tests/test_x.py; every test module whose reach holds the
changed file, where reach is what the module imports (ast: `import`, `from ... import`, importlib.import_module,
resolved against the importer's folder, tools/, tests/, the project (the package bake) and the folders under tools/ that sys.path.insert names), what
it runs or loads by a written path (subprocess.run(["python3", "tools/x.py"]), spec_from_file_location(name,
ROOT / "tools/x.py"); in a tool only a path a call takes, in a test any), and so on through those files and the shell
scripts they run (a script's paths outside its comments), at any depth (PythonGraph); a data or doc file is needed by
a module whose reach writes its path (os.path.join(HERE, "..", "data", "x.json") counts) or a folder above it. A
module that guards more says so in lines "# guards: data/*.json tools/x.py" (fnmatch, where * crosses folders; several
globs a line); a guard line that does not parse fails the picker (exit 2), since then nobody knows what it guards.
A module also needs the files its own code walks by pattern (tools/pick_walks.py reads, from its AST, Path.glob/rglob,
glob.glob, os.walk/listdir/iterdir and `git ls-files` pathspecs, with their roots worked out from the module's
assignments, parameter defaults and loops over constant tuples): src/*.gd picks a test that rglobs src for .gd. The
module's own walks count, and those of the files it imports or runs directly, not of files further off. A walk whose
root is computed, or that lists the whole tree, picks nothing by itself and is listed by `--unresolved`; the guard line
then says what it covers. A walk of a temporary tree is not the repository's.
Words never pick: a stem in a comment, a docstring or a longer path reaches nothing. A changed tools/ or tests/ script
that no module reaches (but by a guard with a wildcard, a lint) is named on stderr. The whole of python_unittests stays the verifier's, with the fast tier.

--map-budget=SECONDS (the dev-speed report, measure 4; tools/verifier.sh gives 900) caps the map-tier tests: they are
taken nearest first (a changed test itself and a test that opened a changed data file count as 0 steps, then one step
before two, a data file only named by folder last), the shorter first among equals by the last run's seconds (the
common git directory's test-durations; 60 for a test never timed), while they fit the budget; a test too long for
what is left is passed over for the shorter ones behind it. A changed test itself is kept whatever it costs. Those
kept follow "# suggested (map tier): " in that order, the others "# left to the nightly run: ".
"""
from __future__ import annotations

import argparse
import ast
import collections
import fnmatch
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from collections.abc import Iterable
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import pick_walks  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
CORE_FILES = {
    "tests/test_support.gd", "tests/shared_runner.gd", "tests/shared_split.py", "tests/run_all.sh",
    "tests/tiers.txt", "tests/leaks.txt", "run.sh", "project.godot", "tools/godot_slot.sh", "tools/land.sh",
    "tools/pick_tests.py", "tools/pick_walks.py", "tools/test_cache.py", "export_presets.cfg", "map.conf", "tests/map_source.gd",
}
ALWAYS = ["architecture_smoke", "overlay_source_smoke"]
RULES_HASH = "tools/found_gd/layout/rules_hash.gd"
RULE_TESTS = ["found_fresh_smoke", "found_equivalence_smoke"]
MERGE_CODE = {"src/shared/map/overlay_compiled.gd", "src/shared/map/overlay_io.gd", "bake/layout_py/overlay_bake.py", "tools/found_gd/layout/overlay_merge.gd",
              "src/shared/map/map_overlay.gd", "src/shared/map/overlay_keys.gd", "src/shared/map/overlay_schema.gd",
              "src/shared/map/space_schema.gd", "src/shared/map/space_ids.gd", "tools/found_gd/layout/found_layer.gd",
              "src/shared/map/overlay_provenance.gd", "src/shared/map/room_key.gd", "src/shared/map/map_catalogue.gd",
              "src/shared/map/prop_names.gd", "src/shared/core/json_file.gd"}
MERGE_TESTS = ["overlay_compiled_smoke"]
DEPTH = 2
NEAREST = 3
TEXT = re.compile(r"(^docs/|\.md$|^\.claude/|^\.gitignore$|\.png$|\.jpg$|\.svg$|\.import$|\.uid$|^CHANGELOG|^TODO)")
SCAN_DIRS = ("src", "bake", "tests", "tools", "scenes")
CODE_SUFFIXES = {".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc"}
RES = re.compile(r'res://([^"\'\s)]+)')
CLASS_NAME = re.compile(r"^class_name\s+(\w+)", re.M)
IDENT = re.compile(r"\b([A-Z]\w+)\b")
COMMENT = re.compile(r"#.*$", re.M)
IMPORTED = re.compile(r"^\.godot/imported/(.+)-[0-9a-f]{32}\.\w+$")


def rule_code_files(root: Path = ROOT) -> set[str]:
    """The repository paths of RulesHash.SOURCES, read from the script, plus the script (its constants are rule values)."""
    path = root / RULES_HASH
    if not path.is_file():
        return set()
    match = re.search(r"const SOURCES[^=]*=\s*\[(.*?)\]", path.read_text(), re.S)
    return {RULES_HASH} | set(re.findall(r'"res://([^"]+)"', match.group(1) if match else ""))


def merge_code_files(root: Path = ROOT) -> set[str]:
    return {path for path in MERGE_CODE if (root / path).is_file()}


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout


def deps_dir() -> Path:
    common = Path(git("rev-parse", "--git-common-dir").strip())
    return (common if common.is_absolute() else ROOT / common) / "test-deps"


def tiers() -> dict[str, str]:
    result: dict[str, str] = {}
    for line in (ROOT / "tests/tiers.txt").read_text().splitlines():
        if line.strip() and not line.startswith("#"):
            words = line.split()
            result[words[0]] = words[1] if len(words) > 1 else "map"
    return result


def build_graph() -> tuple[dict[str, set[str]], dict[str, set[str]]]:
    """Each code file's direct dependencies: files (repository paths) and folders ("data/world/readings/")."""
    texts: dict[str, str] = {}
    for folder in SCAN_DIRS:
        base = ROOT / folder
        if base.is_dir():
            for p in base.rglob("*"):
                if p.suffix in CODE_SUFFIXES and ".godot" not in p.parts:
                    texts[str(p.relative_to(ROOT))] = p.read_text(errors="replace")
    classes: dict[str, str] = {}
    for path, text in texts.items():
        if path.endswith(".gd"):
            for name in CLASS_NAME.findall(text):
                classes[name] = path
    edges: dict[str, set[str]] = {}
    folders: dict[str, set[str]] = {}
    for path, text in texts.items():
        found: set[str] = set()
        named: set[str] = set()
        for target in RES.findall(text):
            target = target.rstrip(".,;:")
            if target.endswith("/") or "%" in target or "{" in target:
                named.add(target.split("%")[0].split("{")[0])
            else:
                found.add(target)
        if path.endswith(".gd"):
            for name in set(IDENT.findall(COMMENT.sub("", text))):
                if name in classes and classes[name] != path:
                    found.add(classes[name])
        edges[path] = found
        folders[path] = named
    return edges, folders


def depths(start: str, edges: dict[str, set[str]]) -> dict[str, int]:
    seen = {start: 0}
    queue = collections.deque([start])
    while queue:
        here = queue.popleft()
        for there in edges.get(here, ()):
            if there not in seen:
                seen[there] = seen[here] + 1
                queue.append(there)
    return seen


FILE_CALL = re.compile(r'^(?:\[pid\s+\d+\]\s+|\d+\s+)?(\w+)\((AT_FDCWD|\d+)?,?\s*"((?:[^"\\]|\\.)*)"(.*)$')
OPENS = {"open", "openat", "openat2", "execve", "execveat"}
ASKS = {"stat", "lstat", "newfstatat", "statx", "access", "faccessat", "faccessat2", "readlink", "readlinkat"}
DEPS_VERSION = "2"


def touched(text: str, root: Path = ROOT) -> list[tuple[str, str]]:
    """What a traced run (strace -f -e trace=%file) touched inside the repository, as (kind, path): `f` a file it
    opened, whether or not it was there; `d` a folder it opened to list; `e` a path it only asked about (stat,
    access), where being there or not is all that can matter. A path under .git/ or .godot/ is nobody's input here;
    for an asset's .import file the asset itself is added, since the engine reads the imported copy under .godot/ and
    never the source."""
    base = os.path.normpath(str(root))
    kinds: dict[str, set[str]] = {}
    for line in text.splitlines():
        match = FILE_CALL.match(line)
        if not match:
            continue
        call, folder, path, rest = match.groups()
        if call in OPENS:
            kind = "d" if "O_DIRECTORY" in rest else "f"
        elif call in ASKS:
            kind = "e"
        else:
            continue
        if not path.startswith("/"):
            if folder not in (None, "AT_FDCWD"):
                continue
            path = os.path.join(base, path)
        path = os.path.normpath(path)
        if not path.startswith(base + "/"):
            continue
        path = path[len(base) + 1:]
        if path.split("/", 1)[0] in (".git", ".godot") or "__pycache__" in path:
            continue
        kinds.setdefault(path, set()).add(kind)
        if kind == "f" and path.endswith(".import"):
            kinds.setdefault(path[:-len(".import")], set()).add("f")
    entries: list[tuple[str, str]] = []
    for path, found in kinds.items():
        if "f" in found or "d" in found:
            found.discard("e")
        entries.extend((kind, path) for kind in found)
    return sorted(entries)


def record(strace: str) -> int:
    """Prints a traced run's list: a first line `# deps VERSION`, then `kind path` a line (touched())."""
    print(f"# deps {DEPS_VERSION}")
    for kind, path in touched(Path(strace).read_text(errors="replace")):
        print(f"{kind} {path}")
    return 0


PY_DIRS = ("bake", "tools", "tests")
NOT_WALKERS = {"tools/pick_tests.py", "tools/pick_walks.py"}
GUARD_LINE = re.compile(r"^#\s*guards?\b.*$", re.M)
GUARD = re.compile(r"^# guards: (\S+(?: \S+)*)$")
SH_COMMENT = re.compile(r"(^|\s)#.*$")
SH_PATH = re.compile(r"(?<![\w$])((?:\.\./|\./)*(?:[\w.-]+/)+[\w.-]+|[\w-]+\.(?:py|sh))(?![\w/])")


class PickError(Exception):
    """A `# guards:` line that does not parse: the picker cannot say what the module guards, so it says nothing."""


def _divided(here: ast.BinOp) -> list[str]:
    parts: list[str] = []
    side: ast.AST = here
    while isinstance(side, ast.BinOp) and isinstance(side.op, ast.Div):
        if isinstance(side.right, ast.Constant) and isinstance(side.right.value, str):
            parts.insert(0, side.right.value)
        side = side.left
    if isinstance(side, ast.Constant) and isinstance(side.value, str):
        parts.insert(0, side.value)
    return parts


def _scan_python(tree: ast.AST) -> tuple[list[tuple[int, str]], list[tuple[str, bool]]]:
    """One walk of a module: its imports, as (level, dotted name), where `from a import b` gives a and a.b (b may be a
    module); and the path-like texts it writes, each with whether a call takes it (an argument at any depth, as in
    subprocess.run(["python3", "tools/x.py"]) or spec_from_file_location(name, ROOT / "tools/x.py")): a string
    constant (not a docstring, a bare string statement or an f-string's pieces), and the constant parts of a call or a
    `/` chain put together with "/" (os.path.join(ROOT, "tools", "x.py"), ROOT / "data" / "x.json");
    `importlib.import_module("x")` as an import."""
    imports: list[tuple[int, str]] = []
    found: list[tuple[str, bool]] = []
    stack: list[tuple[ast.AST, bool]] = [(tree, False)]
    while stack:
        here, called = stack.pop()
        if isinstance(here, ast.Import):
            imports.extend((0, alias.name) for alias in here.names)
            continue
        if isinstance(here, ast.ImportFrom):
            base = here.module or ""
            if base:
                imports.append((here.level, base))
            imports.extend((here.level, f"{base}.{alias.name}" if base else alias.name) for alias in here.names
                           if alias.name != "*")
            continue
        if isinstance(here, ast.Expr) and isinstance(here.value, ast.Constant):
            continue
        if isinstance(here, ast.JoinedStr):
            continue
        if isinstance(here, ast.Constant):
            if isinstance(here.value, str):
                found.append((here.value, called))
            continue
        if isinstance(here, ast.Call):
            parts = [a.value for a in here.args if isinstance(a, ast.Constant) and isinstance(a.value, str)]
            if len(parts) >= 2:
                found.append(("/".join(parts), True))
            name = here.func.attr if isinstance(here.func, ast.Attribute) else getattr(here.func, "id", "")
            if name in ("import_module", "__import__") and parts:
                imports.append((0, parts[0]))
            stack.append((here.func, called))
            stack.extend((n, True) for n in here.args)
            stack.extend((k.value, True) for k in here.keywords)
            continue
        if isinstance(here, ast.BinOp) and isinstance(here.op, ast.Div):
            parts = _divided(here)
            if len(parts) >= 2:
                found.append(("/".join(parts), called))
        stack.extend((n, called) for n in ast.iter_child_nodes(here))
    return imports, found


LANDING_HEADERS = {"# runs: godot", "# reads: world"}
PROP_RULES = "data/props/rules.json"


def prop_transforms_only(before: dict, after: dict) -> bool:
    def policy(document):
        result = dict(document)
        result["kinds"] = {}
        for name, spec in document["kinds"].items():
            if not isinstance(spec, dict) or not isinstance(spec.get("pieces", []), list):
                raise ValueError(name)
            kind = dict(spec)
            if "pieces" in kind:
                kind["pieces"] = [
                    {key: value for key, value in piece.items()
                     if key not in {"yaw", "width", "height", "dx", "dy", "dz"} or type(value) not in (int, float)}
                    for piece in kind["pieces"]
                ]
            result["kinds"][name] = kind
        return json.dumps(result, sort_keys=True)

    try:
        return before != after and policy(before) == policy(after)
    except (AttributeError, KeyError, TypeError, ValueError):
        return False


def prop_edit(base: str, head: str | None) -> bool:
    try:
        after = git("show", f"{head}:{PROP_RULES}") if head else (ROOT / PROP_RULES).read_text()
        return prop_transforms_only(json.loads(git("show", f"{base}:{PROP_RULES}")), json.loads(after))
    except (OSError, ValueError, subprocess.CalledProcessError):
        return False


class PythonGraph:
    """What each Python and shell file under bake/, tools/ and tests/ reaches: the files it imports (resolved as sys.path
    would: its own folder, tools/, tests/, the project, else any folder under tools/ that a sys.path.insert may name), the scripts
    and data files whose paths its code writes, and the folders it names. Words never count: a stem in a comment or a
    docstring, or a name inside a longer path, reaches nothing."""

    def __init__(self, root: Path = ROOT, *, imports_only: bool = False, worker: bool = False):
        self.worker = worker
        self.root = root
        self.imports_only = imports_only
        self.files: set[str] = set()
        for folder in PY_DIRS:
            base = root / folder
            if base.is_dir():
                for p in base.rglob("*"):
                    if p.suffix in (".py", ".sh") and p.is_file() and "__pycache__" not in p.parts:
                        self.files.add(p.relative_to(root).as_posix())
        self.package_dirs = sorted({os.path.dirname(f) for f in self.files if f.endswith(".py")})
        self.edges: dict[str, set[str]] = {}
        self.named: dict[str, set[str]] = {}
        self.guards: dict[str, list[str]] = {}
        self.walks: dict[str, list[str]] = {}
        self.unresolved: dict[str, list[tuple[int, str]]] = {}
        if imports_only:
            return
        slow = root / "tests/landing_python.txt"
        deferred = set(slow.read_text().splitlines()) if worker and slow.is_file() else set()
        cache = self._cache_path()
        version = hashlib.sha256(Path(__file__).read_bytes() + Path(pick_walks.__file__).read_bytes()
                                 + sys.version.encode() + "\0".join(sorted(self.files)).encode()).hexdigest()
        previous = self._cached_rows(cache, version)
        rows = {}
        for f in sorted(self.files):
            is_test = f.startswith("tests/test_") and f.endswith(".py")
            if worker and not is_test:
                continue
            text = (root / f).read_text(errors="replace")
            if is_test:
                self.guards[f] = self._guards(f, text)
                if worker and (Path(f).name in deferred or LANDING_HEADERS.intersection(text.splitlines())):
                    continue
            digest = hashlib.sha256(text.encode()).hexdigest()
            row = previous.get(f)
            if row and row[0] == digest:
                _, edges, named, walks, unresolved = row
                self.edges[f] = set(edges)
                self.named[f] = set(named)
                if walks:
                    self.walks[f] = walks
                if unresolved:
                    self.unresolved[f] = [tuple(item) for item in unresolved]
            else:
                self.edges[f], self.named[f] = self._scan(f, text)
                row = [digest, sorted(self.edges[f]), sorted(self.named[f]), self.walks.get(f), self.unresolved.get(f)]
            rows[f] = row
        if cache and rows != previous:
            self._save_rows(cache, version, rows)

    def _cache_path(self) -> Path | None:
        if not (self.root / ".git").exists():
            return None
        try:
            folder = subprocess.check_output(["git", "rev-parse", "--absolute-git-dir"], cwd=self.root, text=True)
            return Path(folder.strip()) / ("python-worker-graph.json" if self.worker else "python-test-graph.json")
        except (OSError, subprocess.CalledProcessError):
            return None

    @staticmethod
    def _cached_rows(path: Path | None, version: str) -> dict:
        if path:
            try:
                checksum, content = path.read_bytes().split(b"\n", 1)
                if hashlib.sha256(content).hexdigest().encode() == checksum:
                    saved = json.loads(content)
                    if saved["version"] == version:
                        return saved["rows"]
            except (OSError, ValueError, KeyError, TypeError):
                pass
        return {}

    @staticmethod
    def _save_rows(path: Path, version: str, rows: dict) -> None:
        content = json.dumps({"version": version, "rows": rows}).encode()
        try:
            with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as handle:
                handle.write(hashlib.sha256(content).hexdigest().encode() + b"\n" + content)
            os.replace(handle.name, path)
        except OSError:
            pass

    def _guards(self, f: str, text: str) -> list[str]:
        globs: list[str] = []
        for line in GUARD_LINE.findall(text):
            match = GUARD.match(line)
            if not match:
                raise PickError(f"{f}: a guard line that does not parse: {line!r} (want '# guards: GLOB [GLOB ...]')")
            globs.extend(match.group(1).split())
        return globs

    def _paths(self, f: str, text: str) -> set[str]:
        """The repository paths a written text may mean: from the file's folder, from the root (leading ../ taken
        off), never outside the repository."""
        if text.startswith("res://") or "\n" in text or len(text) > 300:
            return set()
        text = text.strip()
        if "/" not in text or text.startswith(("/", "~", "http")):
            return set()
        result: set[str] = set()
        for start in (os.path.dirname(f), ""):
            p = os.path.normpath(os.path.join(start, text)).replace(os.sep, "/")
            if p != "." and not p.startswith(".."):
                result.add(p)
        stripped = re.sub(r"^(\.\.?/)+", "", text)
        if stripped:
            result.add(os.path.normpath(stripped).replace(os.sep, "/"))
        return result

    def _initializers(self, folders: Iterable[Path]) -> set[str]:
        initializers = (folder / "__init__.py" for folder in folders if folder.parts)
        return {source.as_posix() for source in initializers if (self.root / source).is_file()}

    def _module(self, f: str, level: int, dotted: str) -> set[str]:
        parts = dotted.split(".") if dotted else []
        if any(not part or "/" in part or "\\" in part for part in parts):
            return set()
        if level:
            base = os.path.dirname(f)
            for _ in range(level - 1):
                base = os.path.dirname(base)
            bases = [base]
        else:
            bases = [os.path.dirname(f), "tools", "tests", ""]
        tails = ["/".join(parts) + ".py", "/".join(parts + ["__init__.py"])] if parts else ["__init__.py"]
        candidates = [f"{b}/{t}" if b else t for b in bases for t in tails]
        hits = {path for path in candidates if path in self.files or
                (self.imports_only and (self.root / path).is_file())}
        if not hits and not level and (not parts or parts[0] not in sys.stdlib_module_names):
            hits = {f"{b}/{t}" for b in self.package_dirs for t in tails if f"{b}/{t}" in self.files}
        for path in tuple(hits):
            source = Path(path)
            parent_count = len(parts) - 1
            if parent_count > 0:
                first = int(source.name == "__init__.py")
                hits |= self._initializers(source.parents[first:first + parent_count])
        return hits - {f}

    def _resolve_imports(self, f: str, imports: list[tuple[int, str]]) -> set[str]:
        return {target for level, dotted in imports for target in self._module(f, level, dotted)}

    def _scan(self, f: str, text: str) -> tuple[set[str], set[str]]:
        edges: set[str] = set()
        named: set[str] = set()
        if f.endswith(".py"):
            try:
                tree = ast.parse(text, filename=f)
            except (SyntaxError, ValueError):
                print(f"pick_tests: {f} does not parse; it reaches nothing", file=sys.stderr)
                return edges, named
            walks, unresolved = pick_walks.walked(tree, f) if not self.worker and f not in NOT_WALKERS else ([], [])
            if walks:
                self.walks[f] = walks
            if unresolved:
                self.unresolved[f] = unresolved
            imports, strings = _scan_python(tree)
            edges |= self._resolve_imports(f, imports)
            is_test = f.startswith("tests/test_")
            for written, called in strings:
                paths = self._paths(f, written)
                named |= paths
                if is_test or called:
                    edges |= {p for p in paths if p in self.files and p != f}
            return edges, named
        else:
            for line in text.splitlines():
                line = SH_COMMENT.sub("", line)
                for written in SH_PATH.findall(line):
                    paths = self._paths(f, written) if "/" in written else {f"{os.path.dirname(f)}/{written}"}
                    named |= paths
        edges |= {p for p in named if p in self.files and p != f}
        return edges, named

    def closure(self, start: str, *, module_root: Path | None = None) -> set[str]:
        seen = {start}
        if module_root is not None:
            seen |= self._initializers(parent for parent in Path(start).parents
                                       if parent != module_root and parent.is_relative_to(module_root))
        stack = list(seen)
        while stack:
            here = stack.pop()
            if self.imports_only:
                tree = ast.parse((self.root / here).read_bytes(), filename=here)
                imports, _ = _scan_python(tree)
                edges = self._resolve_imports(here, imports)
            else:
                edges = self.edges.get(here, set())
            stack.extend(edges - seen)
            seen |= edges
        return seen

    def reaches(self, closure: set[str], changed: str, test: str = "") -> str:
        """Why a test whose closure this is needs the changed file, or ""."""
        if changed in closure:
            return "imports" if changed.endswith(".py") else "runs"
        near = {test} | self.edges.get(test, set()) if test else closure
        for f in sorted(near):
            for glob in self.walks.get(f, ()):
                if fnmatch.fnmatchcase(changed, glob):
                    return f"walks: {glob}" + (f" (via {f})" if f != test else "")
        if changed in self.files:
            return ""
        for f in closure:
            for p in self.named.get(f, ()):
                if p == changed:
                    return f"named by {f}"
                if p.count("/") >= 1 and changed.startswith(p.rstrip("/") + "/") and (self.root / p).is_dir():
                    return f"folder {p} named by {f}"
        return ""


def python_import_closure(script: str, root: Path = ROOT, *, module_root: Path | None = None) -> set[str]:
    """Files reached by repository-relative script, with module_root denoting the search root for a -m invocation."""
    return PythonGraph(root, imports_only=True).closure(script, module_root=module_root)


def python_reach(changed: list[str], root: Path = ROOT, graph: PythonGraph | None = None,
                 *, worker: bool = False, prop_transforms: bool = False) -> tuple[dict[str, list[str]], list[str]]:
    graph = graph or PythonGraph(root, worker=worker)
    worker = graph.worker
    tests = sorted(t for t in graph.guards if t in graph.edges)
    direct = {t: {t} | graph.edges[t] for t in tests}
    closures = {} if worker else {t: graph.closure(t) for t in tests}
    demand = root / "tests/python_on_demand.txt"
    outside = set(demand.read_text().splitlines()) if prop_transforms and demand.is_file() else set()
    picked: dict[str, list[str]] = {}
    unreached: list[str] = []
    for f in changed:
        if TEXT.search(f) and not f.startswith("docs/"):
            continue
        reached = False
        for t in tests:
            if f == t:
                why = "changed"
            elif worker:
                if f in direct[t]:
                    why = "direct dependency"
                elif f in graph.named[t]:
                    why = "direct reference"
                elif f in graph.guards[t]:
                    why = f"guards: {f}"
                else:
                    continue
            else:
                near = prop_transforms and f == PROP_RULES and Path(t).name not in outside
                why = graph.reaches(direct[t] if near else closures[t], f, t)
                if not why:
                    why = next((f"guards: {g}" for g in graph.guards[t] if fnmatch.fnmatch(f, g)), "")
            if why:
                picked.setdefault(Path(t).stem, []).append(f"{f} ({why})")
                reached = reached or not (why.startswith("guards: ") and "*" in why)
        if not reached and f.split("/")[0] in PY_DIRS and f.endswith((".py", ".sh")):
            unreached.append(f)
    return picked, unreached


def python_modules(changed: list[str], root: Path = ROOT, graph: PythonGraph | None = None) -> list[str]:
    """The Python test modules the changed files need (the header)."""
    picked, _ = python_reach(changed, root, graph)
    return [f"tests.{m}" for m in sorted(picked)]


def durations() -> dict[str, int]:
    path = deps_dir().parent / "test-durations"
    result: dict[str, int] = {}
    if path.is_file():
        for line in path.read_text().splitlines():
            words = line.split()
            if len(words) == 2 and words[1].isdigit():
                result.setdefault(words[0], int(words[1]))
    return result


def within_budget(steps: dict[str, int], budget: int, seconds: dict[str, int] | None = None) -> tuple[list[str], list[str]]:
    """The map tests to run and those left out: nearest first, the shorter first among equals, while they fit; a
    changed test itself (-1 steps) always."""
    seconds = durations() if seconds is None else seconds
    kept: list[str] = []
    left: list[str] = []
    spent = 0
    for test in sorted(steps, key=lambda t: (steps[t], seconds.get(t, 60), t)):
        cost = seconds.get(test, 60)
        if steps[test] < 0 or spent + cost <= budget:
            kept.append(test)
            spent += cost
        else:
            left.append(test)
    return kept, left


USED = ("src/", "scenes/")


def smoke_names() -> list[str]:
    return sorted(p.stem for p in (ROOT / "tests").glob("*_smoke.gd"))


def recorded_deps() -> dict[str, set[str]]:
    result: dict[str, set[str]] = {}
    for t in smoke_names():
        path = deps_dir() / f"{t}.txt"
        if path.is_file():
            result[t] = {line.split()[-1] for line in path.read_text().splitlines() if line.strip() and not line.startswith("#")}
    return result


def covers(target: str) -> tuple[list[tuple[str, str, int]], list[str]]:
    """The smokes that exercise `target`: (test, method, steps) nearest first; steps is -1 for a recorded open. Also
    the methods used, for the header."""
    edges, _ = build_graph()
    recorded = recorded_deps()
    found: list[tuple[str, str, int]] = []
    for t in smoke_names():
        if t in recorded:
            if target in recorded[t]:
                found.append((t, "recorded", -1))
            continue
        steps = depths(f"tests/{t}.gd", edges)
        if target in steps:
            found.append((t, "static", steps[target]))
    found.sort(key=lambda x: (x[2], x[0]))
    return found, sorted({m for _, m, _ in found})


def class_names(paths: list[str]) -> dict[str, str]:
    result: dict[str, str] = {}
    for path in paths:
        if path.endswith(".gd") and (ROOT / path).is_file():
            for name in CLASS_NAME.findall((ROOT / path).read_text(errors="replace")):
                result[path] = name
    return result


def index_data() -> tuple[dict[str, list[str]], dict[str, list[str]]]:
    """Per smoke its direct (one step) uses under src/ and scenes/; and the reverse, file -> smokes."""
    edges, _ = build_graph()
    direct: dict[str, list[str]] = {}
    reverse: dict[str, list[str]] = {}
    for t in smoke_names():
        uses = sorted(f for f in edges.get(f"tests/{t}.gd", ()) if f.startswith(USED) and (ROOT / f).is_file())
        direct[t] = uses
        for f in uses:
            reverse.setdefault(f, []).append(t)
    return direct, reverse


def render_index() -> str:
    direct, reverse = index_data()
    known = tiers()
    names = class_names(list(reverse))
    lines = [
        "# Tests index (generated)",
        "",
        "Generated on demand by `tools/pick_tests.py --index`; not committed.",
        "Static: what each smoke names directly (a `res://` path, an `extends`, a `class_name` in its text), one step.",
        "Deeper reach: `tools/pick_tests.py --covers=src/x.gd`. Tier and last duration: `tools/pick_tests.py --index --durations`",
        "(the durations change with every run, so they are not in the index).",
        "",
        "## Tests",
        "",
    ]
    for t in sorted(direct):
        uses = ", ".join(f[4:] if f.startswith("src/") else f for f in direct[t]) or "-"
        lines.append(f"- `{t}` [{known.get(t, 'map')}]: {uses}")
    lines += ["", "## Source file to tests", ""]
    for f in sorted(reverse):
        label = f"`{f}`" + (f" ({names[f]})" if f in names else "")
        lines.append(f"- {label}: " + ", ".join(reverse[f]))
    return "\n".join(lines) + "\n"


def durations_table() -> str:
    known = tiers()
    seconds = durations()
    direct, _ = index_data()
    rows = [f"{t}\t{known.get(t, 'map')}\t{seconds.get(t, '-')}\t{len(direct[t])}" for t in sorted(direct)]
    return "test\ttier\tlast_seconds\tdirect_src_files\n" + "\n".join(rows)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--head")
    parser.add_argument("--files", default="")
    parser.add_argument("--files-from", default="", help="a file naming the changed files, one a line")
    parser.add_argument("--explain", action="store_true")
    parser.add_argument("--format", choices=("names", "land"), default="names")
    parser.add_argument("--record", default="")
    parser.add_argument("--map-budget", type=int, default=0)
    parser.add_argument("--python-modules", action="store_true")
    parser.add_argument("--landing", action="store_true", help="include indirect Python dependencies and integration suites")
    parser.add_argument("--always", action="store_true")
    parser.add_argument("--unresolved", action="store_true", help="the walks (glob, os.walk, ls-files) of a module whose root is computed")
    parser.add_argument("--covers", default="", help="a source file: the smokes that exercise it")
    parser.add_argument("--index", action="store_true", help="print the tests index (or write it to --out)")
    parser.add_argument("--out", default="", help="with --index: write the index to this file (relative: under the scratch folder)")
    parser.add_argument("--durations", action="store_true", help="with --index: print the durations table instead")
    args = parser.parse_args()
    if args.index:
        if args.durations:
            print(durations_table())
            return 0
        text = render_index()
        if not args.out:
            sys.stdout.write(text)
            return 0
        out = Path(args.out)
        if not out.is_absolute():
            sys.path.insert(0, str(ROOT))
            from bake.shared import paths as store_paths
            out = Path(store_paths.scratch()) / out
        out.write_text(text)
        print(f"wrote {out} ({len(text)} bytes)")
        return 0
    if args.covers:
        target = args.covers.removeprefix("res://")
        found, methods = covers(target)
        print(f"# {target}: {len(found)} smokes; method: " + (", ".join(methods) or "none matched (recorded where a test-deps record exists, else static)"))
        for t, method, steps in found:
            print(f"{t}\t{method}\t" + ("opened" if steps < 0 else f"{steps} steps"))
        return 0 if found else 1
    if args.unresolved:
        graph = PythonGraph(ROOT)
        for f, items in sorted(graph.unresolved.items()):
            for line, what in items:
                print(f"{f}:{line}: {what}")
        return 0
    if args.always:
        print("\n".join(ALWAYS))
        return 0
    if args.record:
        return record(args.record)
    if args.files_from:
        with open(args.files_from, encoding="utf-8") as handle:
            args.files = ",".join(line.strip() for line in handle if line.strip())
    changed = ([f for f in args.files.split(",") if f] if args.files
               else [f for f in git("diff", "--name-only", args.base, args.head or "HEAD").splitlines() if f])
    if args.python_modules:
        try:
            head = args.head if args.files else args.head or "HEAD"
            transforms = args.landing and PROP_RULES in changed and prop_edit(args.base, head)
            picked, unreached = python_reach(changed, worker=not args.landing, prop_transforms=transforms)
        except PickError as error:
            print(f"pick_tests: {error}", file=sys.stderr)
            return 2
        if picked:
            print("\n".join(f"tests.{m}" for m in sorted(picked)))
        if args.explain:
            for module in sorted(picked):
                print(f"#   {module}: {'; '.join(picked[module][:3])}", file=sys.stderr)
        if unreached:
            prefix = "no Python test reaches" if args.landing else "no direct worker test for"
            print(f"pick_tests: {prefix} " + ", ".join(unreached), file=sys.stderr)
        return 0
    known = tiers()
    tests = sorted(p.stem for p in (ROOT / "tests").glob("*_smoke.gd"))
    fast = [t for t in tests if known.get(t, "map") == "fast"]
    mapped = [t for t in tests if known.get(t, "map") == "map"]
    picked: dict[str, set[str]] = {t: {"always"} for t in ALWAYS if t in fast}
    suggested: dict[str, set[str]] = {}
    unreached: list[str] = []

    steps: dict[str, int] = {}

    def pick(test: str, why: str, distance: int = DEPTH) -> None:
        if test in fast:
            picked.setdefault(test, set()).add(why)
        elif test in mapped:
            suggested.setdefault(test, set()).add(why)
            steps[test] = min(steps.get(test, distance), distance)

    python = any(f.endswith(".py") and f.split("/")[0] in ("bake", "tools", "tests") for f in changed)
    core = [f for f in changed if f in CORE_FILES]
    if core:
        python = True
        for test in fast:
            pick(test, "core: " + ", ".join(core))
    rule_code = sorted(rule_code_files() & set(changed))
    for test in RULE_TESTS:
        if rule_code and test in tests:
            picked.setdefault(test, set()).add("rule code: " + ", ".join(rule_code))
    merge_code = sorted(merge_code_files() & set(changed))
    for test in MERGE_TESTS:
        if merge_code and test in mapped:
            picked.setdefault(test, set()).add("overlay merge code: " + ", ".join(merge_code))
    rest = [f for f in changed if f not in CORE_FILES and not TEXT.search(f) and not f.endswith(".py")]
    if rest:
        edges, folders = build_graph()
        graph = {t: depths(f"tests/{t}.gd", edges) for t in fast + mapped}
        recorded = {}
        for t in fast + mapped:
            path = deps_dir() / f"{t}.txt"
            if path.is_file():
                recorded[t] = {line.split()[-1] for line in path.read_text().splitlines() if line.strip()}
        for f in rest:
            reached = False
            name = Path(f).stem
            if f.startswith("tests/") and name in graph:
                pick(name, f, -1)
                reached = True
            if Path(f).suffix in CODE_SUFFIXES:
                near = sorted((graph[t][f], t) for t in graph if f in graph[t])
                for distance, t in near:
                    if distance <= DEPTH:
                        pick(t, f"{f} ({distance})", distance)
                        reached = True
                for distance, t in [n for n in near if n[1] in fast][:NEAREST]:
                    pick(t, f"{f} ({distance}, nearest)")
                    reached = True
            else:
                imported = "imported:" + Path(f).name
                for t in graph:
                    if t in recorded:
                        hit = f in recorded[t] or imported in recorded[t]
                    else:
                        tree = graph[t]
                        hit = f in tree or any(f.startswith(d) for p in tree for d in folders.get(p, ()))
                    if hit:
                        pick(t, f + (" (opened)" if t in recorded else " (named)"), 0 if t in recorded else DEPTH + 1)
                        reached = True
            if not reached:
                unreached.append(f)
    names = sorted(picked) + (["python_unittests"] if python else [])
    print(",".join(names) if args.format == "land" else "\n".join(names))
    for test in picked:
        suggested.pop(test, None)
    kept = sorted(suggested)
    left: list[str] = []
    if args.map_budget > 0 and suggested:
        kept, left = within_budget(steps, args.map_budget)
    if kept:
        print("# suggested (map tier): " + ",".join(kept))
    if left:
        print("# left to the nightly run: " + ",".join(left))
    if args.explain:
        print(f"# {len(changed)} changed files; {len(picked)} of {len(fast)} fast tests picked, {len(suggested)} map-tier"
              f" tests suggested", file=sys.stderr)
        for test in sorted(picked):
            print(f"#   {test}: {', '.join(sorted(picked[test])[:3])}", file=sys.stderr)
        for test in sorted(suggested):
            print(f"#   (map) {test}: {', '.join(sorted(suggested[test])[:3])}", file=sys.stderr)
        if unreached:
            print("# reached no test: " + ", ".join(unreached), file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
