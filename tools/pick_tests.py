#!/usr/bin/env python3
"""Godot test selection, strace dep recording, coverage index, and sparse-checkout import closure."""
from __future__ import annotations

import argparse
import ast
import collections
import os
import re
import subprocess
import sys
from collections.abc import Iterable
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_cache import HANDLE, below, listable, plain, pyc_source  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
CORE_FILES = {
    "tests/test_support.gd", "tests/shared_runner.gd", "tests/shared_split.py", "tests/run_all.sh",
    "tests/tiers.txt", "tests/leaks.txt", "run.sh", "project.godot", "tools/godot_slot.sh", "tools/land.sh",
    "tools/pick_tests.py", "tools/gate_lists.py", "tests/quick_tests.txt", "tests/land_tests.txt",
    "tools/test_cache.py", "export_presets.cfg", "map.conf", "tests/map_source.gd",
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
PY_DIRS = ("bake", "tools", "tests")


def rule_code_files(root: Path = ROOT) -> set[str]:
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


FILE_CALL = re.compile(
    r'^(?:\[pid\s+\d+\]\s+|\d+\s+)?(\w+)\((?:(AT_FDCWD|-?\d+)(?:<((?:[^\\>]|\\.)*)>)?(?:\(deleted\))?,\s*)?'
    r'"((?:[^"\\]|\\.)*)"(.*)$')
MOVES_CWD = re.compile(r"^(?:\[pid\s+\d+\]\s+|\d+\s+)?(f?chdir)\(.*\)\s+= (-?\d+)")
CWD_STARTED = re.compile(r"^(?:\[pid\s+\d+\]\s+|\d+\s+)?f?chdir\(.*<unfinished")
CONNECTS = re.compile(r"^(?:\[pid\s+\d+\]\s+|\d+\s+)?(connect|sendto)\((.*)$")
OPENS = {"open", "openat", "openat2", "execve", "execveat"}
ASKS = {"stat", "lstat", "newfstatat", "statx", "access", "faccessat", "faccessat2", "readlink", "readlinkat"}
LINKS = re.compile(r"^(?:\[pid\s+\d+\]\s+|\d+\s+)?(symlink|symlinkat|link|linkat|rename|renameat|renameat2)\((.*)$")
NAMED = re.compile(r'(?:(AT_FDCWD|-?\d+)(?:<((?:[^\\>]|\\.)*)>)?(?:\(deleted\))?,\s*)?"((?:[^"\\]|\\.)*)"')
OPENED = re.compile(r"^(?:\[pid\s+\d+\]\s+|\d+\s+)?(?:(?:open|openat|openat2|creat)\(|<\.\.\. (?:open|openat|openat2|creat) resumed>)"
                    r".*\)\s+= \d+<((?:[^\\>]|\\.)*)>(?:\(deleted\))?$")
DEPS_VERSION = "2"
CALLED = re.compile(r"^(?:\[pid\s+\d+\]\s+|(\d+)\s+)?(?:(\w+)\(|<\.\.\. \w+ resumed>|(\+\+\+ (?:exited|killed)\b)|---)")
FINISHED = re.compile(r"\)\s+=\s+(?:-?\d+|\?)\b|<unfinished \.\.\.>$|\+\+\+|^\S*\s*---")
WRITES = re.compile(r"\bO_(WRONLY|RDWR|CREAT)\b")


def whole(text: str) -> str:
    if text and not text.endswith("\n"):
        return "the trace is cut off in its last line"
    started: set[str] = set()
    ended: set[str] = set()
    for line in text.splitlines():
        match = CALLED.match(line)
        if not match or not FINISHED.search(line):
            return f"a trace line that cannot be read: {line[:80]}"
        pid = match[1] or ""
        if match[3]:
            ended.add(pid)
            continue
        started.add(pid)
        if match[2] in OPENS | ASKS and "<unfinished" not in line:
            found = FILE_CALL.match(line)
            if not found or found[5].startswith("..."):
                return f"a trace line that cannot be read: {line[:80]}"
    gone = sorted(started - ended)
    return f"a process of the trace has no exit line ({gone[0] or 'the first'})" if gone else ""


def pyc_read(path: str, call: str, rest: str, root: str) -> str | None:
    if call in ASKS or WRITES.search(rest):
        return None
    if path.endswith("/__pycache__") or path == "__pycache__":
        return None
    source = pyc_source(path)
    if not source or not os.path.isfile(os.path.join(root, source)):
        raise ValueError(f"a compiled file with no source beside it: {path}")
    return source


def through_links(line: str, base: str, links: set[str], away: bool) -> None:
    """Take the names a line gives to links into `links`; a trace that swaps two names or leaves a new name open cannot be followed."""
    match = LINKS.match(line)
    if not match or re.search(r"\)\s+= -1 ", line):
        return
    call, words = match.groups()
    if "RENAME_EXCHANGE" in words:
        raise ValueError("it swaps two paths")
    names = []
    for folder, label, name in NAMED.findall(words):
        name, label = plain(name), plain(label)
        if not name.startswith("/") and not label.startswith("/") and (away or folder not in ("", "AT_FDCWD")):
            raise ValueError(f"a path below a folder the trace does not name: {line[:80]}")
        names.append(os.path.normpath(os.path.join(base, label, name)))
    if len(names) != 2:
        raise ValueError(f"a trace line that cannot be read: {line[:80]}")
    old, new = names
    if call.startswith("link") and below(old, base):
        raise ValueError(f"it gives a file of the repository a second name: {line[:80]}")
    if call.startswith("symlink"):
        links.add(new)
    else:
        links.update({new + link[len(old):] for link in links if below(link, old)})


def inside(base: str, path: str) -> str | None:
    if ".." in path.split("/"):
        folded, real = os.path.normpath(path), os.path.join(os.path.realpath(os.path.dirname(path)), os.path.basename(path))
        if os.path.realpath(folded) != os.path.realpath(real) and any(below(os.path.realpath(one), os.path.realpath(base)) for one in (folded, real)):
            raise ValueError(f"a path that turns back behind a link: {path}")
    path = os.path.normpath(path)
    if not path.startswith(base + "/"):
        real = os.path.join(os.path.realpath(os.path.dirname(path)), os.path.basename(path))
        if not real.startswith(base + "/"):
            return None
        path = real
    cut = base
    for part in path[len(base) + 1:].split("/"):
        cut = os.path.join(cut, part)
        if os.path.islink(cut):
            there = os.path.realpath(cut)
            if there != base and not there.startswith(base + "/"):
                raise ValueError(f"a path through a link that leads out of the repository: {cut}")
    return path[len(base) + 1:]


def touched(text: str, root: Path = ROOT) -> list[tuple[str, str]]:
    base = os.path.normpath(str(root))
    kinds: dict[str, set[str]] = {}
    away: set[str] = set()
    known: set[str] = set()
    late: set[str] = set()
    strayed = False
    links: set[str] = set()
    ground = os.path.realpath(base)

    def note(path: str, call: str, rest: str, kind: str) -> None:
        if not listable(path):
            raise ValueError(f"a path no list can hold: {path!r}")
        if path.split("/", 1)[0] == ".git":
            raise ValueError(f"it reads the git state: {path}")
        if path.split("/", 1)[0] == ".godot":
            return
        if "__pycache__" in path.split("/"):
            source = pyc_read(path, call, rest, base)
            if source:
                kinds.setdefault(source, set()).add("f")
            return
        kinds.setdefault(path, set()).add(kind)
        if kind == "f" and path.endswith(".import"):
            kinds.setdefault(path[:-len(".import")], set()).add("f")

    for line in text.splitlines():
        pid = re.match(r"(?:\[pid\s+)?(\d*)", line)[1]
        if strayed and pid not in known:
            late.add(pid)
        known.add(pid)
        if CWD_STARTED.match(line):
            away.add(pid)
        moved = MOVES_CWD.match(line)
        if moved and int(moved[2]) >= 0:
            target = re.search(r'\(.*?"((?:[^"\\]|\\.)*)"|<((?:[^\\>]|\\.)*)>', line)
            there = (target[1] or target[2]) if target else ""
            if there.startswith("/") and os.path.realpath(there) == os.path.realpath(base):
                away.discard(pid)
            else:
                away.add(pid)
        strayed = strayed or bool(away)
        through_links(line, base, links, bool(away) or pid in late)
        opened = OPENED.match(line)
        real = plain(opened[1]).removesuffix(" (deleted)") if opened else ""
        if real != ground and below(real, ground):
            note(real[len(ground) + 1:], "openat", line, "d" if os.path.isdir(real) else "f")
        net = CONNECTS.match(line)
        if net and "sa_family=" in net[2] and "sa_family=AF_UNIX" not in net[2]:
            raise ValueError("it reads the network")
        if net and "sa_family=AF_UNIX" in net[2]:
            socket = re.search(r'sun_path="((?:[^"\\]|\\.)*)"', net[2])
            if socket and inside(base, socket[1]) is not None:
                raise ValueError(f"it talks to a socket in the repository: {socket[1]}")
        match = FILE_CALL.match(line)
        if not match:
            called = CALLED.match(line)
            if called and called[2] in OPENS | ASKS:
                raise ValueError(f"a trace line that cannot be read: {line[:80]}")
            continue
        call, folder, label, path, rest = match.groups()
        if call in OPENS:
            kind = "d" if "O_DIRECTORY" in rest else "f"
        elif call in ASKS:
            kind = "e"
        else:
            continue
        path, label = plain(path), plain(label or "")
        if not path and folder not in (None, "AT_FDCWD"):
            continue
        if not path.startswith("/"):
            if label and label.startswith("/"):
                path = os.path.join(label, path)
            elif folder not in (None, "AT_FDCWD"):
                raise ValueError(f"a path below a folder the trace does not name: {line[:80]}")
            elif away or pid in late:
                raise ValueError(f"a relative path while the working directory is changed: {line[:80]}")
            else:
                path = os.path.join(base, path)
        handle = HANDLE.fullmatch(path)
        if handle and handle[1]:
            raise ValueError(f"it reads through a handle of a process: {path}")
        if any(below(path, link) or below(os.path.normpath(path), link) for link in links):
            raise ValueError(f"it reads through a link it made: {path}")
        path = inside(base, path)
        if path is not None:
            note(path, call, rest, kind)
    entries: list[tuple[str, str]] = []
    for path, found in kinds.items():
        if "f" in found or "d" in found:
            found.discard("e")
        entries.extend((kind, path) for kind in found)
    return sorted(entries)


def record(strace: str) -> int:
    text = Path(strace).read_text(errors="replace")
    try:
        reason = whole(text)
        entries = [] if reason else touched(text)
    except ValueError as error:
        reason = str(error)
    if reason:
        print(f"pick_tests.py: no list kept ({reason})", file=sys.stderr)
        return 1
    print(f"# deps {DEPS_VERSION}")
    for kind, path in entries:
        print(f"{kind} {path}")
    return 0


def _collect_imports(tree: ast.AST) -> list[tuple[int, str]]:
    imports: list[tuple[int, str]] = []
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            imports.extend((0, alias.name) for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            base = node.module or ""
            if base:
                imports.append((node.level, base))
            imports.extend(
                (node.level, f"{base}.{alias.name}" if base else alias.name)
                for alias in node.names if alias.name != "*"
            )
        elif isinstance(node, ast.Call):
            name = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
            if name in ("import_module", "__import__") and node.args:
                first = node.args[0]
                if isinstance(first, ast.Constant) and isinstance(first.value, str):
                    imports.append((0, first.value))
    return imports


def _initializers(root: Path, folders: Iterable[Path]) -> set[str]:
    sources = (folder / "__init__.py" for folder in folders if folder.parts)
    return {source.as_posix() for source in sources if (root / source).is_file()}


def _resolve_module(root: Path, files: set[str], package_dirs: list[str], source: str, level: int, dotted: str) -> set[str]:
    parts = dotted.split(".") if dotted else []
    if any(not part or "/" in part or "\\" in part for part in parts):
        return set()
    if level:
        base = os.path.dirname(source)
        for _ in range(level - 1):
            base = os.path.dirname(base)
        bases = [base]
    else:
        bases = [os.path.dirname(source), "tools", "tests", ""]
    tails = ["/".join(parts) + ".py", "/".join(parts + ["__init__.py"])] if parts else ["__init__.py"]
    candidates = [f"{b}/{t}" if b else t for b in bases for t in tails]
    hits = {path for path in candidates if path in files or (root / path).is_file()}
    if not hits and not level and (not parts or parts[0] not in sys.stdlib_module_names):
        hits = {f"{b}/{t}" for b in package_dirs for t in tails if f"{b}/{t}" in files}
    for path in tuple(hits):
        parent_count = len(parts) - 1
        if parent_count > 0:
            item = Path(path)
            first = int(item.name == "__init__.py")
            hits |= _initializers(root, item.parents[first:first + parent_count])
    return hits - {source}


def python_import_closure(script: str, root: Path = ROOT, *, module_root: Path | None = None) -> set[str]:
    files: set[str] = set()
    for folder in PY_DIRS:
        base = root / folder
        if base.is_dir():
            for p in base.rglob("*.py"):
                if p.is_file() and "__pycache__" not in p.parts:
                    files.add(p.relative_to(root).as_posix())
    package_dirs = sorted({os.path.dirname(f) for f in files})
    seen = {script}
    if module_root is not None:
        seen |= _initializers(root, (
            parent for parent in Path(script).parents
            if parent != module_root and parent.is_relative_to(module_root)
        ))
    stack = list(seen)
    while stack:
        here = stack.pop()
        tree = ast.parse((root / here).read_bytes(), filename=here)
        edges: set[str] = set()
        for level, dotted in _collect_imports(tree):
            edges |= _resolve_module(root, files, package_dirs, here, level, dotted)
        stack.extend(edges - seen)
        seen |= edges
    return seen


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
    parser.add_argument("--files-from", default="")
    parser.add_argument("--explain", action="store_true")
    parser.add_argument("--format", choices=("names", "land"), default="names")
    parser.add_argument("--record", default="")
    parser.add_argument("--map-budget", type=int, default=0)
    parser.add_argument("--always", action="store_true")
    parser.add_argument("--covers", default="")
    parser.add_argument("--index", action="store_true")
    parser.add_argument("--out", default="")
    parser.add_argument("--durations", action="store_true")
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
