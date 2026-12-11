#!/usr/bin/env python3
"""The code map: one line per source file, generated, so a worker finds the file and the function without grepping src/ from the root (AGT.10).

    python3 tools/code_map.py            # write docs/current/code-map.md (gitignored: generated on demand)
    python3 tools/code_map.py --check    # exit 1 when the generated map is missing or differs from a fresh run (project_audit.py reports it as WARN)
    python3 tools/code_map.py --stdout   # print it

Read from the tracked files only: `class_name` and the first comment block (.gd), the module docstring (.py, .sh: its first comment
block), the public entry points (`func name` without a leading underscore, `def name` at top level), and who loads the file: a `preload`/
`load` of its path, or a use of its `class_name`, in another file (.gd), an `import` of its module (.py). Grouped by `src/` module and
`tools/` stage. The map is an index to read first and then open the file; it states no behaviour of its own.
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
OUT = "docs/current/code-map.md"
AREAS = ("src", "bake", "tools")
EXTS = (".gd", ".py", ".sh")
MAX_DESC, MAX_ENTRY, MAX_USERS = 110, 3, 3

CLASS_NAME = re.compile(r"^class_name\s+(\w+)", re.M)
GD_FUNC = re.compile(r"^(?:static\s+)?func\s+([a-zA-Z]\w*)\s*\(", re.M)
PY_DEF = re.compile(r"^def\s+([a-zA-Z]\w*)\s*\(", re.M)
PRELOAD = re.compile(r"""\b(?:preload|load)\(\s*["']res://([^"']+)["']""")
PY_IMPORT = re.compile(r"^(?:from\s+([\w.]+)\s+import|import\s+([\w., ]+))", re.M)


def tracked(root):
    """Repo-relative source files under src/, bake/ and tools/: `git ls-files`, else a walk of the folder (a test's temporary tree)."""
    try:
        out = subprocess.check_output(["git", "ls-files", "-z", "--", *AREAS], cwd=root, stderr=subprocess.DEVNULL)
        names = [n.decode("utf-8", "surrogateescape") for n in out.split(b"\0") if n]
    except (OSError, subprocess.CalledProcessError):
        names = []
    if not names:
        for area in AREAS:
            for here, dirs, files in os.walk(os.path.join(root, area)):
                dirs[:] = sorted(d for d in dirs if not d.startswith("."))
                names.extend(os.path.relpath(os.path.join(here, f), root).replace(os.sep, "/") for f in files)
    return sorted(n for n in names if n.endswith(EXTS) and os.path.isfile(os.path.join(root, n)) and not os.path.islink(os.path.join(root, n)))


def first_sentence(text):
    text = " ".join(text.split())
    cut = re.search(r"(?<=[a-z0-9\)`])\.\s", text)
    if cut and cut.start() < MAX_DESC:
        text = text[:cut.start() + 1]
    if len(text) > MAX_DESC:
        text = text[:MAX_DESC - 1].rsplit(" ", 1)[0].rstrip(",;:") + "…"
    return text.replace("|", "/")


def describe(rel, text):
    """The file's first docstring (py) or comment block (gd, sh), cut to a sentence."""
    lines = text.splitlines()
    if rel.endswith(".py"):
        match = re.match(r'\s*(?:#![^\n]*\n)?\s*(?:"""|\'\'\')(.*?)(?:"""|\'\'\')', text, re.S)
        return first_sentence(match.group(1).strip().split("\n\n")[0]) if match else ""
    block = []
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("#!") or stripped.startswith("@tool") or re.match(r"(class_name|extends)\b", stripped) or not stripped:
            if block:
                break
            continue
        if stripped.startswith("#"):
            block.append(stripped.lstrip("#").strip())
        else:
            break
    return first_sentence(" ".join(b for b in block if b))


def module_name(rel):
    return os.path.splitext(os.path.basename(rel))[0]


def scan(root, files):
    """[{path, lines, desc, entry, users}] for the files, with `users` the sorted paths that load each."""
    info, texts = {}, {}
    for rel in files:
        with open(os.path.join(root, rel), encoding="utf-8", errors="replace") as handle:
            text = handle.read()
        texts[rel] = text
        entry = [] if rel.endswith(".sh") else (GD_FUNC if rel.endswith(".gd") else PY_DEF).findall(text)
        if rel.endswith(".py"):
            entry = sorted(set(entry), key=lambda n: (n != "main", entry.index(n)))
        cls = CLASS_NAME.search(text)
        info[rel] = {"path": rel, "lines": text.count("\n") + (0 if text.endswith("\n") or not text else 1), "desc": describe(rel, text),
                     "class": cls.group(1) if cls else None, "entry": entry[:MAX_ENTRY], "more": max(0, len(entry) - MAX_ENTRY), "users": set()}
    classes = {i["class"]: rel for rel, i in info.items() if i["class"]}
    class_re = re.compile(r"\b(" + "|".join(sorted(map(re.escape, classes), key=len, reverse=True)) + r")\b") if classes else None
    py_modules = {module_name(r): r for r in files if r.endswith(".py")}
    for rel, text in texts.items():
        if rel.endswith(".gd"):
            for target in PRELOAD.findall(text):
                if target in info and target != rel:
                    info[target]["users"].add(rel)
            if class_re:
                body = "\n".join(l for l in text.splitlines() if not l.lstrip().startswith("#"))
                for name in set(class_re.findall(body)):
                    if classes[name] != rel:
                        info[classes[name]]["users"].add(rel)
        elif rel.endswith(".py"):
            for a, b in PY_IMPORT.findall(text):
                for name in (a.split(".")[-1], *(n.strip().split(" ")[0] for n in b.split(",") if b)):
                    target = py_modules.get(name)
                    if target and target != rel:
                        info[target]["users"].add(rel)
    for i in info.values():
        i["users"] = sorted(i["users"])
    return list(info.values())


def group_of(rel):
    parts = rel.split("/")
    if len(parts) > 3 and parts[0] == "src" and parts[1] in ("shared", "runtime"):    # src/<top>/<layer> (ARCH.22b)
        return "/".join(parts[:3])
    return "/".join(parts[:2]) if len(parts) > 2 else parts[0] + "/ (top)"


def render(rows):
    groups = {}
    for row in rows:
        groups.setdefault(group_of(row["path"]), []).append(row)
    out = ["# Code map", "",
           "Generated by `python3 tools/code_map.py` (do not edit; `--check` fails when it is stale). One line per source file under `src/` and `tools/`:",
           "`path (lines)` — what the file says it is; `entry:` its first public functions; `used by:` files that load it (`preload`, its `class_name`, an import).",
           "Open the file after reading its line; the map is an index, not a description of behaviour.", ""]
    for group in sorted(groups):
        out += ["## " + group, ""]
        for row in sorted(groups[group], key=lambda r: r["path"]):
            name = os.path.basename(row["path"]) if "/" in row["path"] else row["path"]
            line = "- `%s` (%d)" % (row["path"], row["lines"])
            if row["class"]:
                line += " `%s`" % row["class"]
            if row["desc"]:
                line += " — " + row["desc"]
            if row["entry"]:
                line += " | entry: " + ", ".join(row["entry"]) + (" +%d" % row["more"] if row["more"] else "")
            if row["users"]:
                shown = [os.path.basename(u) for u in row["users"][:MAX_USERS]]
                line += " | used by: " + ", ".join(shown) + (" +%d" % (len(row["users"]) - MAX_USERS) if len(row["users"]) > MAX_USERS else "")
            out.append(line)
        out.append("")
    return "\n".join(out)


def build(root=ROOT):
    return render(scan(root, tracked(root)))


def check(root=ROOT):
    """True when the generated map equals a fresh run."""
    path = os.path.join(root, OUT)
    if not os.path.isfile(path):
        return False
    with open(path, encoding="utf-8") as handle:
        return handle.read() == build(root)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--check", action="store_true", help="exit 1 when the generated map is missing or stale")
    parser.add_argument("--stdout", action="store_true", help="print the map instead of writing it")
    parser.add_argument("--root", default=ROOT, help="the checkout to map (default: this one)")
    args = parser.parse_args(argv)
    if args.check:
        if check(args.root):
            print("%s is current" % OUT)
            return 0
        print("%s is stale: run `python3 tools/code_map.py`" % OUT, file=sys.stderr)
        return 1
    text = build(args.root)
    if args.stdout:
        sys.stdout.write(text)
        return 0
    target = os.path.join(args.root, OUT)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with open(target, "w", encoding="utf-8") as handle:
        handle.write(text)
    print("wrote %s (%d lines)" % (OUT, text.count("\n") + 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
