#!/usr/bin/env python3
"""Read-only tracked-file inventory; no Godot, imports, tests or cleanup.

    python3 tools/project_audit.py [--json] [--top=10]

Counts physical lines, exact whole-file duplicates and effective smoke tiers, and lists
local Markdown links whose target is missing (UNREAD_AREAS, docs/history and docs/tasks, are not read: ticket records live
on the ledger branch and change all day, so no check here reads them), and `docs/….md` citations in src, tools
and tests whose file is missing (stale_citations), and whether docs/current/code-map.md equals a fresh
tools/code_map.py run (code_map_current: a WARN line, never a failure; the map is generated on demand and not committed).
Reference docs are held to the tree too (AGT.4, FEAT.135): a backticked `src/`, `tools/`, `tests/`, `data/` or `docs/`
path in the reference set (REFERENCE_DOCS) must exist or be git-ignored (generated or per machine; named_paths), a
`/home/` path in any tracked file under docs/ outside the ticket records (TICKET_AREA) is a hit (home_hits), and the reference set carries `status:` and
`checked:` front matter (front_matter_problems). The first two are a ratchet, tools/doc_paths_ratchet.json: today's count
per file is the most it may be, a file not in it may have none, and the audit exits 1 when a count rises (run with
--lower-ratchet after fixing to write the lower counts). Rule citations (AGT.3): `X.md §Section`, `X.md "Heading"` and `(X.md, Heading)` must name an existing heading of a
tracked file, a bare `*.md` name in an entry doc must exist (citation_problems), and a sentence of 60 characters or more
that stands in two of AGENTS.md, agent-workflow.md, setup.md, testing-and-tools.md and docs/manual/ is reported
(repeated_sentences); both exit 1.
It does not prove dependency boundaries, test equivalence or safe worktree removal.
"""
from __future__ import annotations

import argparse
import collections
import fnmatch
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

import code_map  # noqa: E402
import records  # noqa: E402
import ticket_ids  # noqa: E402


def git(*args: str) -> bytes:
    return subprocess.check_output(["git", *args], cwd=ROOT)


LINK = re.compile(r'''(?<!\\)\[[^\]\n]*\]\(\s*<?([^)\s>]+)>?(?:\s+["'][^)\n]*["'])?\s*\)''')
FENCE = re.compile(r"^\s*(```|~~~)")
INLINE_CODE = re.compile(r"`[^`\n]*`")
TICKET_AREA = "docs/tasks/"
UNREAD_AREAS = ("docs/history/", TICKET_AREA)


def broken_links(root: Path, md_files: list[str]) -> list[dict]:
    """Local Markdown links whose target file or folder is missing.

    Checks `[text](target)` in the given repo-relative .md files; skips code fences and inline code,
    URLs, mail links, pure `#anchors` and `archive:` pointers; ignores any #anchor or ?query of a
    target (headings are not checked). Files under UNREAD_AREAS are not read.
    """
    missing = []
    for rel in md_files:
        if not rel.endswith(".md") or rel.startswith(UNREAD_AREAS):
            continue
        file = root / rel
        if not file.is_file():
            continue
        in_fence = False
        for number, line in enumerate(file.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if FENCE.match(line):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            for match in LINK.finditer(INLINE_CODE.sub("", line)):
                target = match.group(1)
                if target.startswith(("#", "mailto:", "archive:")) or re.match(r"[A-Za-z][A-Za-z0-9+.-]*:", target):
                    continue
                path = re.split(r"[#?]", target, maxsplit=1)[0]
                if not path:
                    continue
                base = root if path.startswith("/") else file.parent
                if not Path(os.path.normpath(base / path.lstrip("/"))).exists():
                    missing.append({"file": rel, "line": number, "target": target,
                                    "_path": os.path.relpath(base / path.lstrip("/"), root)})
    # a generated view that is not committed (gitignored, made by its tool: AGT.1's backlog READMEs) is not broken
    ignored = git_ignored({m["_path"] for m in missing})
    return [{k: v for k, v in m.items() if k != "_path"} for m in missing if m["_path"] not in ignored]


# Stale citations: a `docs/….md` path named in a tracked file under src/, bake/, tools/ or tests/ must exist (D6, 2026-10-21:
# the old design docs went to the tag docs-archive-d6 and the current-state docs to docs/current/). A path right after
# `/`, `:` or a word character is not a citation: `git show docs-archive-d6:docs/x.md`, `res://docs/…`, `indemma/docs/…`.
CITE = re.compile(r"(?<![\w./:-])docs/[A-Za-z0-9_./-]*[A-Za-z0-9_-]\.md")
CITE_AREAS = ("src/", "bake/", "tools/", "tests/")
# Not checked: the task workspaces (D6 step 11) and the folders the 2026-10-21 archive moved out, whose citations
# resolve at the tag docs-archive-2026-10-21.
CITE_ARCHIVED = ("docs/tasks/", "docs/history/", "docs/readings-proposals/", "docs/proofreading/")
# (file glob, cited path glob) kept on purpose. Each is a string that is not a comment: changing it would change a
# generated output, a stamp or a fixture, so it stays as written and names its old doc (docs-archive-d6 holds it).
CITE_EXEMPT = (
    # Data strings written into generated files.
    ("tools/meshy/family.json", "*"),                                      # Meshy prompt families (data)
    ("src/runtime/session/item_database.gd", "docs/collector.md"),                 # ABOUT, written into items.json
    ("src/runtime/session/exit_database.gd", "docs/collector.md"),                 # ABOUT, written into exits.json
    ("bake/world_bake.py", "docs/terrain-facts.md"),                      # written into world.json
    ("tools/special_places.py", "docs/special-places.md"),                 # `about` of data/special_places.json
    # Stamp lines of generated layers, bakes and installs.
    ("tools/pandora_place.py", "docs/terrain-pandora-plan.md"),
    ("tools/relief_read.py", "docs/relief-reading.md"),
    ("tools/relief_read.py", "docs/ledge-design.md"),                      # the `_comment` it writes
    ("tools/readings_climbs.py", "docs/ledge-design.md"),                  # the `_comment` it writes
    ("bake/surface/surface_outputs.py", "docs/world-surface.md"),            # surface.json `what` (from surface_bake.py, B5)
    ("tools/meshy_kit/install.py", "docs/meshy-kits.md"),
    # Report strings that reach storage reports or are printed.
    ("tools/proofreading_rules.py", "docs/room-reading.md"),
    ("tools/proofreading_rules.py", "docs/readings-overview.md"),
    ("tools/relief_show.py", "docs/relief-reading.md"),
    ("tools/relief_show.py", "docs/ledge-design.md"),
    ("tools/special_places.py", "docs/durins-chimney-and-tower.md"),       # an ELSEWHERE report string
    # Fixtures: copies of generated files, and made-up paths of tool tests.
    ("tests/fixtures/ledge_hand*.json", "docs/ledge-design.md"),
    ("tests/fixtures/pandora_*.runs.json", "docs/terrain-pandora-plan.md"),
    ("tests/test_capture_review.py", "docs/menu-and-keys.md"),             # copied from data/ui/capture_wishlist.json
    ("tests/test_project_audit.py", "*"),
    ("tools/project_audit.py", "*"),                                       # this list
    ("tests/test_test_cache_inputs.py", "docs/task.md"),
    ("tests/test_records.py", "docs/adr/0001-x.md"),
)


def stale_citations(root: Path, files: list[str]) -> list[dict]:
    """`docs/….md` citations in the given repo-relative files under CITE_AREAS whose file is missing.

    Skips CITE_ARCHIVED paths, the (file, path) pairs in CITE_EXEMPT, and files that are not UTF-8 text.
    """
    missing = []
    for rel in files:
        if not rel.startswith(CITE_AREAS):
            continue
        file = root / rel
        if not file.is_file() or file.is_symlink():
            continue
        data = file.read_bytes()
        if b"\0" in data:
            continue
        try:
            text = data.decode("utf-8")
        except UnicodeDecodeError:
            continue
        for number, line in enumerate(text.splitlines(), 1):
            for match in CITE.finditer(line):
                path = match.group(0)
                if path.startswith(CITE_ARCHIVED) or (root / path).exists():
                    continue
                if any(fnmatch.fnmatchcase(rel, f) and fnmatch.fnmatchcase(path, p) for f, p in CITE_EXEMPT):
                    continue
                missing.append({"file": rel, "line": number, "cites": path})
    # a cited generated output that is not committed (gitignored, made by its tool: AGT.10's code map) is not stale
    ignored = git_ignored({m["cites"] for m in missing})
    return [m for m in missing if m["cites"] not in ignored]


# Rule citations (AGT.3): a section citation `X.md §Section`, `X.md "Heading"` or `(X.md, Heading)` must name an existing
# heading of an existing tracked file (the file by its path, or by its basename when one tracked file has it), and a bare
# `*.md` name in an entry doc must exist. The 2026-10-28 review found four cites of a `CLAUDE.md` section that was gone.
CITATION_AREAS = ("src/", "bake/", "tools/", "tests/", "docs/", ".claude/", "skills/", "AGENTS.md", "CLAUDE.md")
CITATION_SKIP = ("docs/tasks/", "docs/history/", "docs/readings-proposals/", "docs/proofreading/", "docs/reviews/",
                 "docs/references/", "tools/project_audit.py", "tests/test_project_audit.py")
ENTRY_DOCS = ("AGENTS.md", "CLAUDE.md", "docs/agent-workflow.md")
_NAME = r"[A-Za-z0-9_./-]*[A-Za-z0-9_-]\.md"
SECTION_CITE = re.compile(r"(?<![\w./:-])(" + _NAME + r")(?:\s*§\s*([^`)\n;]+?)\s*(?=[`)\n;]|$)|\s+\"([^\"\n]+)\")")
PAREN_CITE = re.compile(r"\((" + _NAME + r"), ([A-Za-z][^`)\n]*)\)")
BARE_MD = re.compile(r"(?<![\w./:#-])([A-Za-z0-9_-][A-Za-z0-9_.-]*\.md)\b(?![/(])")
HEADING = re.compile(r"^#{1,6}\s+(.+?)\s*#*\s*$")


def headings_of(text: str) -> list[str]:
    out, fenced = [], False
    for line in text.splitlines():
        if FENCE.match(line):
            fenced = not fenced
        elif not fenced and (m := HEADING.match(line)):
            out.append(re.sub(r"[`*_]", "", m.group(1)).strip().lower())
    return out


def citation_problems(root: Path, files: list[str]) -> list[dict]:
    """Section citations that name no heading or no file, and bare `*.md` names of the entry docs that name no file."""
    md = [f for f in files if f.endswith(".md")]
    by_base = collections.defaultdict(list)
    for f in md:
        by_base[Path(f).name].append(f)
    cache: dict[str, list[str]] = {}

    def resolve(name: str) -> str | None:
        if name in md:
            return name
        hits = by_base.get(Path(name).name, [])
        return hits[0] if len(hits) == 1 and "/" not in name else None

    def has_heading(target: str, section: str) -> bool:
        if target not in cache:
            cache[target] = headings_of(_text(root / target) or "")
        want = re.sub(r"[`*_]", "", section).strip().lower().rstrip(".")
        return any(h == want or h.startswith(want) for h in cache[target])

    problems = []
    for rel in files:
        if not rel.startswith(CITATION_AREAS) or rel.startswith(CITATION_SKIP) or rel in CITATION_SKIP:
            continue
        text = _text(root / rel)
        if text is None:
            continue
        fenced = False
        for number, line in enumerate(text.splitlines(), 1):
            if rel.endswith(".md") and FENCE.match(line):
                fenced = not fenced
            if fenced:
                continue
            for m in SECTION_CITE.finditer(line):
                name, section = m.group(1), m.group(2) or m.group(3)
                target = resolve(name)
                if target is None:
                    problems.append({"file": rel, "line": number, "cites": name, "why": "no such file"})
                elif not has_heading(target, section):
                    problems.append({"file": rel, "line": number, "cites": f"{name} {section}", "why": "no such heading"})
            for m in PAREN_CITE.finditer(line):
                name, section = m.group(1), m.group(2)
                if "/" in section or section.endswith(".md"):
                    continue  # a list of files, not a heading
                target = resolve(name)
                if target is None:
                    if (root / name).exists() or name in by_base:
                        continue
                    problems.append({"file": rel, "line": number, "cites": name, "why": "no such file"})
                elif not has_heading(target, section):
                    problems.append({"file": rel, "line": number, "cites": f"{name}, {section}", "why": "no such heading"})
            if rel in ENTRY_DOCS:
                for m in BARE_MD.finditer(line):
                    name = m.group(1)
                    if "*" in name or name in by_base or name in md:
                        continue
                    problems.append({"file": rel, "line": number, "cites": name, "why": "no such file"})
    return problems


# Sentences (60 characters or more) that stand in two of the entry docs: one home per rule, the other links to it.
REPEAT_DOCS = ("AGENTS.md", "docs/agent-workflow.md", "docs/setup.md", "docs/current/testing-and-tools.md")
REPEAT_GLOBS = ("docs/manual/",)
SENTENCE = re.compile(r"(?<=[.!?])\s+(?=[A-Z`\[(])")


def _sentences(text: str) -> set[str]:
    out = set()
    text = re.sub(r"\n(?=\s*(?:[-*]|\d+[.)])\s)", "\n\n", re.sub(r"```.*?```", "", text, flags=re.S))
    for para in re.split(r"\n\s*\n", text):
        for sentence in SENTENCE.split(" ".join(para.split())):
            plain = re.sub(r"^[-*0-9.)\s|]+", "", sentence).strip()
            if len(plain) >= 60 and " " in plain and not plain.startswith(("|", "#")):
                out.add(plain.lower())
    return out


def repeated_sentences(root: Path, files: list[str]) -> list[dict]:
    wanted = [f for f in files if f.endswith(".md") and (f in REPEAT_DOCS or f.startswith(REPEAT_GLOBS))]
    seen: dict[str, list[str]] = collections.defaultdict(list)
    for rel in wanted:
        text = _text(root / rel)
        for sentence in _sentences(text or ""):
            seen[sentence].append(rel)
    return [{"sentence": s[:90], "files": sorted(f)} for s, f in sorted(seen.items()) if len(f) > 1]


# Reference docs (AGT.4): every path they name exists, none names a home directory, each carries front matter.
REFERENCE_DOCS = ("docs/current/", "docs/manual/", "docs/decisions/", "docs/contracts/")
REFERENCE_FILES = ("docs/map-model.md", "docs/README.md", "docs/project-index.md", "docs/agent-workflow.md",
                   "docs/setup.md", "AGENTS.md")
# Generated pages whose generator is not this tool (a GDScript table in src/editor): the page cannot carry front matter yet.
FRONT_EXEMPT: tuple[str, ...] = ()
RATCHET = ROOT / "tools/doc_paths_ratchet.json"
HOME = re.compile(r"/home/")
STATUSES = ("current", "design", "history")
# A backticked path: `src/x.gd`, `tools/x.py:12`, `docs/x.md ...`. Placeholders and globs (`*`, `<`, `{`, `...`) are
# not paths; text after a space or `,;)` is not part of the path.
NAMED = re.compile(r"^((?:src|tools|tests|data|docs)/[A-Za-z0-9_./-]*[A-Za-z0-9_/-])(?::\d+(?:-\d+)?)?(?:[ ,;)].*)?$")


# Probes (AGT.8): a tools/ script named *probe*, *census* or *study* says in its first lines which ticket it serves
# (`# ticket: FIX.150`) or that it is a standing tool (`# tool`), so a finished one can be moved to indemma-knowledge/.
PROBE_NAME = re.compile(r"(probe|census|study)[^/]*\.(gd|py|sh)$")
PROBE_HEADER = re.compile(r"^#\s*(ticket:\s*(?P<ids>\S.*?)|tool)\s*$")


def probe_tickets(root: Path, files: list[str], finished: set[str] | dict[str, dict] | None = None) -> dict[str, list]:
    """Top-level tools/ probes with no `# ticket:` / `# tool` line in their first three lines, and those whose ticket is final."""
    missing, done = [], []
    for rel in sorted(files):
        if rel.count("/") != 1 or not rel.startswith("tools/") or not PROBE_NAME.search(rel):
            continue
        file = root / rel
        if not file.is_file() or file.is_symlink():
            continue
        head = file.read_text(encoding="utf-8", errors="replace").splitlines()[:3]
        found = [m for m in map(PROBE_HEADER.match, head) if m]
        if not found:
            missing.append(rel)
        elif finished:
            ids = ticket_ids.TICKET.findall(found[0].group("ids") or "")
            if ids and all(i in finished for i in ids):
                done.append({"path": rel, "tickets": ids})
    return {"missing": missing, "finished": done}


def finished_tickets() -> dict[str, dict]:
    try:
        import task_index
        return task_index.by_id(r for r in task_index.load(ROOT) if r["status"] in task_index.FINAL)
    except Exception:  # no task records (a bare checkout): nothing is known finished
        return {}


def is_reference(rel: str) -> bool:
    return rel.endswith(".md") and (rel.startswith(REFERENCE_DOCS) or rel in REFERENCE_FILES)


def _text(file: Path) -> str | None:
    if not file.is_file() or file.is_symlink():
        return None
    data = file.read_bytes()
    if b"\0" in data:
        return None
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        return None


def home_hits(root: Path, files: list[str]) -> dict[str, int]:
    """`/home/` occurrences per tracked text file under docs/ (and AGENTS.md); files with none and the ticket records are left out."""
    counts = {}
    for rel in files:
        if not (rel.startswith("docs/") or rel == "AGENTS.md") or rel.startswith(TICKET_AREA):
            continue
        text = _text(root / rel)
        if text is None:
            continue
        n = len(HOME.findall(text))
        if n:
            counts[rel] = n
    return counts


def named_paths(root: Path, files: list[str], ignored=lambda paths: set()) -> list[dict]:
    """Backticked repo paths in the reference docs whose file is missing and not git-ignored.

    `ignored(paths)` returns the subset of repo-relative paths git ignores (generated or per machine files a doc may
    name). A path in archive form (`archive: <topic>/<file> (tag)`) does not start with a repo folder and is not read.
    """
    found = []
    for rel in files:
        if not is_reference(rel):
            continue
        text = _text(root / rel)
        if text is None:
            continue
        for number, line in enumerate(text.splitlines(), 1):
            for span in INLINE_CODE.finditer(line):
                match = NAMED.match(span.group(0)[1:-1])
                if match and not (root / match.group(1)).exists():
                    found.append({"file": rel, "line": number, "path": match.group(1)})
    skip = ignored({f["path"] for f in found})
    return [f for f in found if f["path"] not in skip]


def front_matter(text: str) -> dict[str, str]:
    """The `key: value` lines of a leading `---` block; empty when there is none."""
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}
    meta = {}
    for line in lines[1:]:
        if line.strip() == "---":
            return meta
        key, sep, value = line.partition(":")
        if sep:
            meta[key.strip()] = value.strip()
    return {}


def front_matter_problems(root: Path, files: list[str], src_files: list[str] | None = None) -> list[dict]:
    """Reference docs without `status: current|design|history` and `checked: YYYY-MM-DD`, and a `design` doc cited from src/.

    AGENTS.md is not a docs page and is skipped. A bad value in any tracked doc is reported where front matter exists.
    """
    problems = []
    designs = []
    for rel in files:
        if not rel.endswith(".md") or not rel.startswith("docs/") or rel.startswith(("docs/tasks/", "docs/history/")):
            continue
        text = _text(root / rel)
        if text is None:
            continue
        meta = front_matter(text)
        if rel in FRONT_EXEMPT or (not meta and not is_reference(rel)):
            continue
        if meta.get("status") not in STATUSES:
            problems.append({"file": rel, "problem": "status must be one of " + "|".join(STATUSES)})
        if not re.fullmatch(r"\d{4}-\d\d-\d\d", meta.get("checked", "")):
            problems.append({"file": rel, "problem": "checked must be YYYY-MM-DD"})
        if meta.get("status") == "design":
            designs.append(rel)
    for rel in src_files or []:
        text = _text(root / rel)
        if text is None:
            continue
        for number, line in enumerate(text.splitlines(), 1):
            for match in CITE.finditer(line):
                if match.group(0) in designs:
                    problems.append({"file": rel, "problem": f"line {number} cites design doc {match.group(0)}"})
    return problems


def ratchet_violations(counts: dict[str, int], allowed: dict[str, int]) -> list[dict]:
    """Files whose count is above the ratchet's (absent from it means none allowed)."""
    return [{"file": f, "count": n, "allowed": allowed.get(f, 0)} for f, n in sorted(counts.items())
            if n > allowed.get(f, 0)]


def git_ignored(paths: set[str]) -> set[str]:
    if not paths:
        return set()
    paths = {p for p in paths if not p.startswith(tuple(f"{link}/" for link in records.LINKS))}
    out = subprocess.run(["git", "check-ignore", "--stdin", "-z"], cwd=ROOT, input="\0".join(sorted(paths)).encode(),
                         capture_output=True).stdout
    return {p.decode() for p in out.split(b"\0") if p}


def load_ratchet() -> dict:
    if not RATCHET.is_file():
        return {"home": {}, "missing": {}, "citations": {}}
    data = json.loads(RATCHET.read_text(encoding="utf-8"))
    return {"home": data.get("home", {}), "missing": data.get("missing", {}), "citations": data.get("citations", {})}


def records_files() -> list[str]:
    """The records of this checkout's records copy (tools/records.py, ADR 0400), by the paths the checkout links them at."""
    copy = ROOT / ".records"
    if not (copy / ".git").exists():
        return []
    listed = subprocess.check_output(["git", "ls-files", "-z", "--", *records.RECORD_PATHS], cwd=copy)
    views = [view for view in records.VIEWS if (ROOT / view).is_file()]
    return [p.decode("utf-8", "surrogateescape") for p in listed.split(b"\0") if p] + views


def tracked_files() -> list[str]:
    """main's tracked files and the records copy's, by the paths this checkout names them."""
    return [p.decode("utf-8", "surrogateescape") for p in git("ls-files", "-z").split(b"\0") if p] + records_files()


def inventory() -> dict:
    tracked = tracked_files()
    paths = set(tracked)
    code = {"src": [], "tools": [], "tests": []}
    identical = collections.defaultdict(list)
    for path in tracked:
        area = path.split("/", 1)[0]
        if area not in code or Path(path).suffix not in {".gd", ".py", ".sh"}:
            continue
        file = ROOT / path
        if not file.is_file() or file.is_symlink():
            continue
        data = file.read_bytes()
        count = len(data.splitlines())
        code[area].append({"path": path, "lines": count, "bytes": len(data)})
        if count >= 20:
            identical[hashlib.sha256(data).hexdigest()].append(path)
    for files in code.values():
        files.sort(key=lambda row: (-row["lines"], row["path"]))

    entries = {}
    duplicate_entries = []
    for number, line in enumerate((ROOT / "tests/tiers.txt").read_text().splitlines(), 1):
        words = line.split("#", 1)[0].split()
        if len(words) < 2:
            continue
        name, tier = words[:2]
        if name in entries:
            duplicate_entries.append({"name": name, "line": number})
        entries[name] = {"tier": tier, "metadata": words[2:]}
    smokes = sorted(Path(p).stem for p in paths
                    if p.startswith("tests/") and p.count("/") == 1
                    and p.endswith("_smoke.gd") and (ROOT / p).is_file())
    effective = collections.Counter(entries.get(n, {"tier": "map"})["tier"] for n in smokes)
    unlisted = [n for n in smokes if n not in entries]
    missing = sorted(n for n in entries if n != "python_unittests"
                     and f"tests/{n.split('@', 1)[0]}.gd" not in paths)
    orphans = sorted(p for p in paths if p.endswith((".gd.uid", ".gdshader.uid", ".gdshaderinc.uid"))
                     and p[:-4] not in paths)
    python_modules = sorted(p for p in paths if p.startswith("tests/test_") and p.endswith(".py"))
    docs = []
    for path in ("AGENTS.md", "CLAUDE.md", "TODO.md", "CHANGELOG.md", "README.md",
                 "docs/README.md", "docs/project-index.md"):
        file = ROOT / path
        if path in paths and file.is_file():
            data = file.read_bytes()
            docs.append({"path": path, "lines": len(data.splitlines()), "bytes": len(data)})
    md_files = sorted(p for p in paths if p.endswith(".md"))
    link_report = broken_links(ROOT, md_files)
    citations = stale_citations(ROOT, tracked)
    rule_citations = citation_problems(ROOT, tracked)
    repeats = repeated_sentences(ROOT, tracked)
    homes = home_hits(ROOT, tracked)
    missing_paths = named_paths(ROOT, tracked, git_ignored)
    missing_counts = dict(collections.Counter(m["file"] for m in missing_paths))
    ratchet = load_ratchet()
    citation_counts = dict(collections.Counter(c["file"] for c in rule_citations))
    front = front_matter_problems(ROOT, tracked, [p for p in tracked if p.startswith("src/")])
    probes = probe_tickets(ROOT, tracked, finished_tickets())
    worktrees = [line[9:] for line in git("worktree", "list", "--porcelain").decode().splitlines()
                 if line.startswith("worktree ")]
    return {
        "head": git("rev-parse", "HEAD").decode().strip(),
        "tracked_files": len(paths),
        "top_code": code,
        "documents": docs,
        "smoke_tests": len(smokes),
        "effective_tiers": dict(sorted(effective.items())),
        "explicit_variants": {n: row for n, row in sorted(entries.items()) if "@" in n},
        "unlisted_smokes": unlisted,
        "missing_manifest_tests": missing,
        "duplicate_manifest_entries": duplicate_entries,
        "python_modules": python_modules,
        "orphan_uids": orphans,
        "identical_code_files": sorted(sorted(group) for group in identical.values() if len(group) > 1),
        "broken_markdown_links": link_report,
        "stale_doc_citations": citations,
        "citation_problems": rule_citations,
        "repeated_sentences": repeats,
        "home_hits": homes,
        "missing_named_paths": missing_paths,
        "front_matter_problems": front,
        "ratchet_violations": {"home": ratchet_violations(homes, ratchet["home"]),
                               "missing": ratchet_violations(missing_counts, ratchet["missing"]),
                               "citations": ratchet_violations(citation_counts, ratchet["citations"])},
        "probes_without_ticket": probes["missing"],
        "probes_of_finished_tickets": probes["finished"],
        "code_map_current": code_map.check(str(ROOT)),
        "worktrees": worktrees,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", action="store_true", help="complete machine-readable inventory")
    parser.add_argument("--lower-ratchet", action="store_true",
                        help="write today's /home/ and missing-path counts into tools/doc_paths_ratchet.json (refused if one rose; the first run creates the file)")
    parser.add_argument("--top", type=int, default=10, help="largest files per area (default 10)")
    args = parser.parse_args()
    if args.top < 1:
        parser.error("--top must be positive")
    report = inventory()
    over = report["ratchet_violations"]
    if args.lower_ratchet:
        if (RATCHET.is_file() and (over["home"] or over["missing"] or over["citations"])) or report["front_matter_problems"]:
            print("refused: a count rose or front matter is wrong; fix it first", file=sys.stderr)
        else:
            missing_counts = dict(collections.Counter(m["file"] for m in report["missing_named_paths"]))
            citation_counts = dict(collections.Counter(c["file"] for c in report["citation_problems"]))
            RATCHET.write_text(json.dumps({"home": dict(sorted(report["home_hits"].items())),
                                           "missing": dict(sorted(missing_counts.items())),
                                           "citations": dict(sorted(citation_counts.items()))}, indent=1) + "\n",
                               encoding="utf-8")
            print(f"wrote {RATCHET.relative_to(ROOT)}")
            over = {"home": [], "missing": [], "citations": []}
    stale = not report["code_map_current"]
    if args.json:
        print(json.dumps(report, indent=2, ensure_ascii=True))
    print(f"HEAD {report['head'][:12]}; {report['tracked_files']} tracked files")
    print("Physical document lines: " + "; ".join(f"{d['path']}={d['lines']}" for d in report["documents"]))
    for area, rows in report["top_code"].items():
        print(f"Largest {area} code files:")
        for row in rows[:args.top]:
            print(f"  {row['lines']:5}  {row['path']}")
    print(f"Smokes: {report['smoke_tests']}; effective tiers: {report['effective_tiers']}; "
          f"explicit variants: {len(report['explicit_variants'])}; Python modules: {len(report['python_modules'])}")
    print(f"Unlisted smokes defaulting to map: {len(report['unlisted_smokes'])}")
    for key in ("missing_manifest_tests", "duplicate_manifest_entries", "orphan_uids", "identical_code_files",
                "broken_markdown_links", "stale_doc_citations", "citation_problems", "repeated_sentences",
                "probes_without_ticket", "probes_of_finished_tickets"):
        values = report[key]
        print(f"{key}: {len(values)}")
        for value in values[:args.top]:
            print(f"  {value}")
    print(f"home_hits: {sum(report['home_hits'].values())} in {len(report['home_hits'])} files (ratchet "
          f"{sum(load_ratchet()['home'].values())}); missing_named_paths: {len(report['missing_named_paths'])} "
          f"(ratchet {sum(load_ratchet()['missing'].values())}); front_matter_problems: {len(report['front_matter_problems'])}")
    for key, rows in (("rose, /home/", over["home"]), ("rose, missing path", over["missing"]),
                      ("rose, citation", over["citations"]),
                      ("front matter", report["front_matter_problems"])):
        for row in rows[:args.top]:
            print(f"FAIL {key}: {row}")
    for row in report["missing_named_paths"][:args.top]:
        print(f"  missing: {row}")
    print("code map: current" if not stale else "WARN code map: docs/current/code-map.md missing or stale (generated, not committed): run python3 tools/code_map.py")
    print(f"Registered worktrees: {len(report['worktrees'])} (ownership/dirty state must be checked before cleanup)")
    print("Static inventory only; no runtime test verdict or test-equivalence claim. Use --json for full lists.")
    if (over["home"] or over["missing"] or over["citations"] or report["front_matter_problems"]
            or report["repeated_sentences"]):
        sys.exit(1)


if __name__ == "__main__":
    main()
