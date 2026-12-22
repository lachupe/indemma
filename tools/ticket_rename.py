"""`tools/task_index.py rename ID [ID...] --kind=KIND [--dry-run]`: give tickets ids of another kind (ADR 0522).

One commit on the records branch moves each record, puts the old id into `renamed_from`, and writes the new id where a plan,
an active ticket or a link field names the ticket today. The user's quotes, dated lines, a ticket's dated sections, code blocks, decisions and
finished tickets keep the old id, which every tool resolves (tools/ticket_ids.py). Links to a moved record follow it everywhere.
The dry run prints each line that would change and, for plans, each line that keeps an old id.
"""
from __future__ import annotations

import argparse
import difflib
import re
import signal
import subprocess
import sys
from pathlib import Path

import records
import status_store
import task_index
import ticket_ids

LINK_FIELDS = ("covered_by", "superseded_by", "depends_on", "blocked_on", "follows")
DATE = re.compile(r"\b20\d\d-\d\d-\d\d\b")
QUOTED = re.compile(r"(?<!\w)\"(?=\S)[^\"]*(?<=\S)\"(?!\w)|\u201c[^\u201d]*\u201d|\u201e[^\u201c\u201d\"]*[\u201c\u201d\"]|\u00ab[^\u00bb]*\u00bb"
                    r"|\u2018(?:[^\u2019]|\u2019(?=\w))*\u2019(?!\w)|(?<![\w'])'(?=\S)(?:[^']|(?<=\w)'(?=\w))*(?<=\S)'(?!\w)")
ITEM = re.compile(r"\s*(?:[-*+]|\d+[.)])\s")


def moves(rows: list[dict], ids: list[str], kind: str) -> list[dict]:
    held = task_index.by_id(rows)
    chosen = []
    for ident in ids:
        if ident not in held:
            raise ValueError(f"{ident}: no such ticket")
        row = held[ident]
        if row["kind"] == kind:
            print(f"{ident}: already {row['id']}")
        elif row["status"] in task_index.FINAL:
            raise ValueError(f"{ident} is {row['status']}: a finished ticket keeps its id")
        elif row not in chosen:
            chosen.append(row)
    return chosen


def new_path(ident: str, kind: str) -> str:
    return f"docs/tasks/backlog/{ticket_ids.KINDS[kind].folder}/{ident}.md"


def relink(text: str, moved: dict[str, tuple[str, str]], home: str = "") -> str:
    """Links and paths to a moved record; `home`: the backlog folder of the file, for a link to a file beside it."""
    for old, (new, path) in moved.items():
        folder = path.split("/")[-2]
        text = re.sub(rf"\b(?:{'|'.join(k.folder for k in ticket_ids.KINDS.values())})/{re.escape(old)}\.md\b", f"{folder}/{new}.md", text)
        if home:
            text = text.replace(f"]({old}.md", f"]({new}.md" if home == folder else f"](../{folder}/{new}.md")
    return text


def replaced(text: str, names: dict[str, str]) -> str:
    """`text` with the old ids replaced; "PERF.1, 2" and "PERF.1-3" are spelled out where one of them is renamed."""
    def spell(match: re.Match) -> str:
        whole = ticket_ids.spelled(match[0])
        if not set(names).intersection(ticket_ids.TICKET.findall(whole)):
            return match[0]
        return whole.replace(" ", ", ") if match.re is ticket_ids.RANGE else whole
    text = ticket_ids.BARE.sub(spell, ticket_ids.RANGE.sub(spell, text))
    alternatives = "|".join(re.escape(old) for old in sorted(names, key=len, reverse=True))
    return re.sub(rf"(?<![\w.-])(?<![a-z>]/)(?:{alternatives})(?![\w-]|\.\w|/[a-z]|\u2013\d)", lambda m: names[m[0]], text)


def unquoted(text: str, names: dict[str, str], quotes: list[tuple[int, int]]) -> str:
    """replaced() outside the `quotes`, (start, end) places in the text."""
    out, at = [], 0
    for start, end in quotes:
        start, end = max(start, at), min(end, len(text))
        if start < end:
            out += [replaced(text[at:start], names), text[start:end]]
            at = end
    return "".join([*out, replaced(text[at:], names)])


def quotes_of(text: str) -> list[tuple[int, int]]:
    return [match.span() for match in QUOTED.finditer(text)]


def paragraph(lines: list[str], names: dict[str, str]) -> list[str]:
    """The lines of one paragraph. A quote may run over several of them; a `>` holds to the end; an indented line is a
    code block unless it belongs to a list."""
    quotes, at, out = quotes_of("\n".join(lines)), 0, []
    cited = listed = False
    for line in lines:
        cited |= line.lstrip().startswith(">")
        listed |= bool(ITEM.match(line))
        block = line.startswith(("    ", "\t")) and not listed
        if not (cited or block or DATE.search(line)):
            out.append(unquoted(line, names, [(start - at, end - at) for start, end in quotes if end > at]))
        else:
            out.append(line)
        at += len(line) + 1
    return out


def live_lines(body: str, names: dict[str, str], sections: bool) -> str:
    """The body with the old ids replaced where it speaks of today: no quote, code block, dated line or table cell and, with
    `sections`, no section under a dated heading (a ticket's history; a plan's dated heading says when it was measured)."""
    out: list[str] = []
    waiting: list[str] = []
    fence, dated = "", 0

    def flush() -> None:
        out.extend(paragraph(waiting, names))
        waiting.clear()
    for line in body.split("\n"):
        mark = re.match(r"\s*(```|~~~)", line)
        heading = re.match(r"(#+) ", line)
        if heading and not fence and (not dated or len(heading[1]) <= dated):
            dated = len(heading[1]) if sections and DATE.search(line) else 0
        if not (mark or fence or dated or heading or line.lstrip().startswith("|")) and line.strip():
            waiting.append(line)
            continue
        flush()
        if mark and fence in ("", mark[1]):
            fence = "" if fence else mark[1]
        elif not (mark or fence or dated):
            if heading:
                line = paragraph([line], names)[0]
            elif line.strip():
                line = "|".join(cell if DATE.search(cell) else unquoted(cell, names, quotes_of(cell)) for cell in line.split("|"))
        out.append(line)
    flush()
    return "\n".join(out)


def fields(front: str, names: dict[str, str]) -> str:
    return "\n".join(replaced(line, names) if line.split(":", 1)[0] in LINK_FIELDS else line for line in front.split("\n"))


def rewritten(path: str, text: str, row: dict | None, moved: dict[str, tuple[str, str]]) -> str:
    names = {old: new for old, (new, _) in moved.items()}
    home = path.split("/")[-2] if row else ""
    text = relink(text, moved, home)
    if row:
        head, front, body = text.split("---", 2)
        body = body if row["status"] in task_index.FINAL else live_lines(body, names, True)
        return "---".join((head, fields(front, names), body))
    if path.startswith("docs/adr/") or 'status: history' in text[:200]:
        return text
    return live_lines(text, names, False)


def moved_record(row: dict, text: str, new: str, kind: str) -> str:
    """The renamed ticket's own record: its id, kind, title and former ids; links to the files that stood beside it."""
    head, front, body = text.split("---", 2)
    values = {"id": new, "kind": kind, "renamed_from": [*row.get("renamed_from", []), row["id"]]}
    lines = [f"{key}: {task_index.encoded(values.pop(key))}" if (key := line.split(":", 1)[0]) in values else line
             for line in front.strip("\n").split("\n")]
    lines += [f"{key}: {task_index.encoded(value)}" for key, value in values.items()]
    old_folder, folder = row["path"].split("/")[-2], ticket_ids.KINDS[kind].folder
    body = re.sub(rf"^# {re.escape(row['id'])}\b", f"# {new}", body, count=1, flags=re.M)
    body = re.sub(rf"\]\(({ticket_ids.ID}\.md)", lambda m: f"](../{old_folder}/{m[1]}", body)
    return head + "---\n" + "\n".join(lines) + "\n---" + body.replace(f"](../{folder}/{new}.md", f"]({new}.md")


def plan(root: Path, rows: list[dict], numbers: dict[str, str], kind: str) -> tuple[dict[str, str | None], list[str]]:
    """Path -> new text (None: gone) of the whole rename, and the plan lines that keep an old id."""
    held = task_index.by_id(rows)
    moved = {old: (new, new_path(new, kind)) for old, new in numbers.items()}
    mention = re.compile(rf"(?<![\w.-])(?:{'|'.join(map(re.escape, numbers))})(?![\w-]|\.\d)")
    by_path = {row["path"]: row for row in rows}
    changed: dict[str, str | None] = {}
    left = []
    files = [p for folder in records.RECORD_PATHS for p in sorted((root / folder).rglob("*.md"))]
    for file in files:
        path = file.relative_to(root).as_posix()
        if records.is_view(path):
            continue
        before = file.read_text()
        row = by_path.get(path)
        after = rewritten(path, before, row, moved)
        if row and row["id"] in numbers:
            changed[path] = None
            new, path = moved[row["id"]]
            after = moved_record(held[row["id"]], after, new, kind)
        if after != before:
            changed[path] = after
        if path.startswith("docs/plan/"):
            left += [f"{path}:{n}: {line.strip()[:200]}" for n, line in enumerate(after.split("\n"), 1)
                     if mention.search(line)]
    return changed, left


def write(root: Path, changed: dict[str, str | None]) -> None:
    for path, text in changed.items():
        file = root / path
        if text is None:
            file.unlink()
        else:
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_text(text)


def show(root: Path, rows: list[dict], numbers: dict[str, str], changed: dict[str, str | None], left: list[str], kind: str) -> None:
    held = task_index.by_id(rows)
    source = {new_path(new, kind): held[old]["path"] for old, new in numbers.items()}
    for old, new in numbers.items():
        print(f"{old} -> {new}")
    for path, text in changed.items():
        if text is None:
            continue
        before, after = (root / source.get(path, path)).read_text().split("\n"), text.split("\n")
        for what, a, b, c, d in difflib.SequenceMatcher(None, before, after, autojunk=False).get_opcodes():
            if what != "equal":
                print(f"{source.get(path, path)}:{a + 1}:")
                print("\n".join([f"  - {line.strip()[:300]}" for line in before[a:b]] + [f"  + {line.strip()[:300]}" for line in after[c:d]]))
    print(f"{len(left)} plan lines keep an old id (a quote or a date):")
    for line in left:
        print(f"  {line}")


def run(parser: argparse.ArgumentParser, args: argparse.Namespace, root: Path) -> None:
    ids = [word for word in (args.id, args.value, *args.more) if word]
    if not ids or not args.kind:
        parser.error("rename ID [ID...] --kind=KIND [--dry-run]")
    prefix = ticket_ids.KINDS[args.kind].prefix
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    try:
        records.sync(root)
        rows = task_index.load(root)
        chosen = moves(rows, ids, args.kind)
        if not chosen:
            return
        if args.dry_run:
            first = task_index.next_number(prefix, rows, root, reserved=task_index.reserved_numbers(prefix, root))
            numbers = {row["id"]: f"{prefix}.{first + n}" for n, row in enumerate(chosen)}
            show(root, rows, numbers, *plan(root, rows, numbers, args.kind), args.kind)
            print("dry run: nothing reserved, nothing written")
            return
        numbers = {row["id"]: f"{prefix}.{task_index.reserve(prefix, rows, root)}" for row in chosen}
        with records.write(f"task_index.py rename --kind={args.kind}: " + ", ".join(f"{a} -> {b}" for a, b in numbers.items()),
                           root, whole=True):
            rows = task_index.load(root)
            moves(rows, list(numbers), args.kind)
            changed, left = plan(root, rows, numbers, args.kind)
            edited = sorted(set(changed).intersection(records.dirty(records.copy_of(root))))
            if edited:
                raise ValueError(f"unpublished edits in {', '.join(edited)}; publish them first (tools/records.py commit)")
            write(root, changed)
    except (ValueError, OSError, records.RecordsError, subprocess.SubprocessError, task_index.Offline) as error:
        parser.exit(1, f"rename: {error}\n")
    for old, new in numbers.items():
        status_store.append("ticket", {"ticket": new, "renamed_from": old}, root=root)
        print(f"{old} -> {new}")
    print(f"{len(changed) - 2 * len(numbers)} other records changed, {len(left)} plan lines keep an old id")
    in_work = [row["id"] for row in chosen if row.get("stage") or row.get("branch")]
    if in_work:
        print(f"in work or landed: {', '.join(in_work)}; a `Fixes:` trailer with the old id still reaches the ticket", file=sys.stderr)
