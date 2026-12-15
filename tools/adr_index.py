#!/usr/bin/env python3
"""docs/adr/INDEX.md: the entry lines are written by hand (one per ADR, in their section), the "By tag" lists are generated.

    tools/adr_index.py build     rewrite the "By tag" lists from the tags on the entry lines
    tools/adr_index.py check     check tags and coverage of current and archived records
    tools/adr_index.py reserve "title"   the next ADR number, reserved on origin for everyone (refs/tickets/ADR.NNNN, the tickets'
                                 own atomic counter: a number pushed once is never handed out again); prints NNNN-kebab-title.md
    tools/adr_index.py dupes     exit 1 when two ADR files share a number across origin/main and this checkout (the gate's check)
    tools/adr_index.py merge     in a repository mid-merge with INDEX.md unmerged: three-way merge it (tools/land.sh and
                                 tools/land_package.sh call this; the caller does `git add`)

Parallel branches each add an entry and tag numbers; git cannot merge those lines. merge takes the text around the lists
three-way (git merge-file), the entry lines three-way by ADR number (each in its section; a new one goes before the first
entry with a greater number), and rebuilds the tag lists. Exit 0 merged, 1 something needs a hand (nothing written).
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path

INDEX = "docs/adr/INDEX.md"
ENTRY = re.compile(r"^- \[(\d{4}) — ")
TAGLINE = re.compile(r"^- \*\*(.+?)\*\*: ")
ENTRIES, TAGS = "@@ENTRIES@@", "@@TAGS@@"


def tags_of(line):
    return [t.strip() for t in line.rsplit(" · ", 1)[1].split(",") if t.strip()]


def tag_lines(entry_lines):
    by = {}
    for line in entry_lines:
        num = ENTRY.match(line)[1]
        for tag in tags_of(line):
            by.setdefault(tag, []).append(num)
    return [f"- **{tag}**: {', '.join(sorted(set(nums)))}" for tag, nums in sorted(by.items())]


def split(text):
    """(skeleton lines with one marker per run of entries / tag lines, {number: (section, line)})."""
    skeleton, entries, section, last = [], {}, "", None
    for line in text.split("\n"):
        if line.startswith("## "):
            section = line
        if ENTRY.match(line):
            entries[ENTRY.match(line)[1]] = (section, line)
            if last != ENTRIES:
                skeleton.append(ENTRIES)
            last = ENTRIES
        elif TAGLINE.match(line):
            if last != TAGS:
                skeleton.append(TAGS)
            last = TAGS
        else:
            skeleton.append(line)
            last = None
    return skeleton, entries


def render(skeleton, entries):
    """entries: {number: (section, line)} in wanted order; fills the markers of the skeleton."""
    out, section = [], ""
    for line in skeleton:
        if line.startswith("## "):
            section = line
        if line == ENTRIES:
            out += [l for s, l in entries.values() if s == section]
        elif line == TAGS:
            out += tag_lines([l for _, l in entries.values()])
        else:
            out.append(line)
    return "\n".join(out)


def rebuild(text):
    skeleton, entries = split(text)
    return render(skeleton, entries)


def three_way(base, ours, theirs, what):
    if ours == theirs:
        return ours
    if base == ours:
        return theirs
    if base == theirs:
        return ours
    raise ValueError(f"{what} changed on both sides")


def merge_texts(base, ours, theirs):
    parts = [split(t) for t in (base, ours, theirs)]
    with tempfile.TemporaryDirectory() as tmp:
        files = []
        for name, (skeleton, _) in zip(("base", "ours", "theirs"), parts):
            path = Path(tmp) / name
            path.write_text("\n".join(skeleton))
            files.append(str(path))
        merged = subprocess.run(["git", "merge-file", "-p", files[1], files[0], files[2]], capture_output=True, text=True)
        if merged.returncode != 0:
            raise ValueError("the text around the entries conflicts")
    (_, b), (_, o), (_, t) = parts
    order = list(o)
    for num in t:
        if num not in o:
            later = [n for n in order if n > num]
            order.insert(order.index(later[0]) if later else len(order), num)
    result = {}
    for num in order:
        value = three_way(b.get(num), o.get(num), t.get(num), f"ADR {num}")
        if value is not None:
            result[num] = value
    return render(merged.stdout.split("\n"), result)


def stage(n):
    out = subprocess.run(["git", "show", f":{n}:{INDEX}"], capture_output=True, text=True)
    return out.stdout if out.returncode == 0 else None


ADR_FILE = re.compile(r"^(\d{4})-[\w.-]+\.md$")


def numbered_files(names):
    """{number: sorted file names} of the ADR files among `names` (bare file names)."""
    by = {}
    for name in names:
        m = ADR_FILE.match(name)
        if m:
            by.setdefault(int(m[1]), set()).add(name)
    return {num: sorted(files) for num, files in by.items()}


def coverage_errors(folder):
    records = {}
    errors = []
    for directory, index in ((folder, "INDEX.md"), (folder / "archive", "README.md")):
        files = {path.name for path in directory.glob("*.md") if ADR_FILE.fullmatch(path.name)}
        listed = set()
        page = directory / index
        lines = page.read_text().splitlines() if page.is_file() else []
        for line in lines:
            if match := ENTRY.match(line):
                number = match[1]
                target = re.search(r"\]\(([^)]+)\) · ", line)
                if not target or target[1] not in files or not target[1].startswith(number + "-"):
                    errors.append(f"{page}: invalid target for ADR {number}")
                    continue
                if number in records:
                    errors.append(f"{page}: duplicate ADR {number}")
                records[number] = line
                listed.add(target[1])
        for name in sorted(files - listed):
            errors.append(f"{page}: missing {name}")
    for number, line in records.items():
        for successor in successors(line):
            if successor not in records:
                errors.append(f"ADR {number}: missing successor {successor}")
    return errors


def successors(line):
    status = line.partition(" · ")[2].partition(" · ")[0]
    return re.findall(r"\b\d{4}\b", status.partition(" by ")[2])


def origin_files(ref="origin/main"):
    out = subprocess.run(["git", "ls-tree", "-r", "--name-only", f"{ref}:docs/adr"], capture_output=True, text=True)
    return [Path(name).name for name in out.stdout.splitlines()] if out.returncode == 0 else []


def branch_files(ref="origin/main"):
    """The ADR files this checkout adds over `ref`: added since the merge base (committed or not) and untracked. Files main renamed
    since the branch left it are not the branch's, so they never count as a clash."""
    base = subprocess.run(["git", "merge-base", "HEAD", ref], capture_output=True, text=True).stdout.strip()
    added = subprocess.run(["git", "diff", "--name-only", "--diff-filter=A", base, "--", "docs/adr"], capture_output=True,
                           text=True).stdout.split() if base else []
    untracked = subprocess.run(["git", "ls-files", "--others", "--exclude-standard", "--", "docs/adr"], capture_output=True,
                               text=True).stdout.split()
    return [Path(p).name for p in added + untracked]


def duplicates(names):
    """{number: files} where two different ADR files share a number (a renamed file shows once: the same name on both sides)."""
    return {num: files for num, files in numbered_files(names).items() if len(files) > 1}


def kebab(title):
    return re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")[:70].strip("-") or "decision"


def reserve(title):
    """The next ADR number, reserved on origin (tools/task_index.py reserve(): an atomic ref per number), past every ADR file on
    every origin branch and here and every number reserved before. Returns the file name to write."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import task_index
    local = [p.name for p in Path("docs/adr").rglob("*.md")]

    def candidate(reserved):
        taken = set(numbered_files(origin_files() + local)) | set(reserved) | set(task_index.remote_numbers("ADR", Path.cwd()))
        return max(taken, default=0) + 1

    number = task_index.reserve("ADR", [], Path.cwd(), candidate=candidate)
    return f"{number:04d}-{kebab(title)}.md"


def main(argv):
    mode = argv[1] if len(argv) > 1 else ""
    path = Path(INDEX)
    if mode in ("build", "check"):
        text = path.read_text()
        new = rebuild(text)
        if mode == "check":
            errors = coverage_errors(path.parent)
            if new != text:
                errors.append(f"{INDEX} needs `tools/adr_index.py build`")
            for error in errors:
                print(f"adr_index: {error}", file=sys.stderr)
            return int(bool(errors))
        path.write_text(new)
        return 0
    if mode == "reserve":
        if len(argv) < 3:
            print('usage: tools/adr_index.py reserve "title"', file=sys.stderr)
            return 2
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import task_index
        try:
            print(f"docs/adr/{reserve(argv[2])}")
        except task_index.Offline as error:
            print(f"adr_index: origin unreachable, no number reserved ({error}); reserve when online", file=sys.stderr)
            return 1
        return 0
    if mode == "dupes":
        subprocess.run(["git", "fetch", "-q", "origin", "main"], capture_output=True)
        dupes = duplicates(origin_files() + branch_files())
        for num, files in sorted(dupes.items()):
            print(f"adr_index: ADR {num:04d} is taken twice: {', '.join(files)}; renumber yours "
                  f"(python3 tools/adr_index.py reserve \"title\")", file=sys.stderr)
        return 1 if dupes else 0
    if mode == "merge":
        unmerged = subprocess.run(["git", "diff", "--name-only", "--diff-filter=U"], capture_output=True, text=True).stdout.split()
        if INDEX not in unmerged:
            print(f"adr_index: {INDEX} is not unmerged; nothing to do")
            return 0
        base, ours, theirs = stage(1) or "", stage(2), stage(3)
        if ours is None or theirs is None:
            print(f"adr_index: {INDEX} is deleted on one side; resolve it by hand", file=sys.stderr)
            return 1
        try:
            path.write_text(merge_texts(base, ours, theirs))
        except ValueError as error:
            print(f"adr_index: {error}; resolve {INDEX} by hand", file=sys.stderr)
            return 1
        print(f"adr_index: {INDEX} merged")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
