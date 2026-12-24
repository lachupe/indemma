#!/usr/bin/env python3
"""List canonical Markdown tasks or rebuild their generated indexes.

    python3 tools/task_index.py list                       # compact: P0 and open P1, counts of the rest
    python3 tools/task_index.py list --kind=mapedit --priority=P1   # filtered: every match, tab separated
    python3 tools/task_index.py list --title=word          # records whose title holds the word (any case); combines with the rest
    python3 tools/task_index.py find TEXT                  # id, former ids, title and body: id, status, path
    python3 tools/task_index.py show MAPEDIT.28
    python3 tools/task_index.py new --kind=mapedit --title="Place and requested change"   # reserves the ID through origin
    python3 tools/task_index.py route ID --verify="scenario=Observed outcome" --topic-plan=self --fast="check" --deep="integration check"
    python3 tools/task_index.py set FIX.12 needs-verification   # status; clears the owner of a finished record
    python3 tools/task_index.py close FIX.12 [ID...] --quote="the user's exact words" --day=2026-12-21 --source="where he said it"
    python3 tools/task_index.py set FIX.12 --priority=P1   # the priority (tools/status.py priorities --apply writes the page's)
    python3 tools/task_index.py pickup FIX.12 [--branch=fix/x] [--worktree=wt] [--name="Session"] [--note="..."]
    python3 tools/task_index.py handover FIX.12 [--branch=fix/x@abc1234] [--note="ready for coordinator"]
    python3 tools/task_index.py release FIX.12
    python3 tools/task_index.py rename PERF.48 FIX.1003 --kind=bake [--dry-run]   # new ids; the old ones keep finding them
    python3 tools/task_index.py supersede FIX.12 --by=FIX.99 --why="replaced by FIX.99"
    python3 tools/task_index.py note FIX.12 [--heading="Audit 2026-12-20"] "What changed"
    python3 tools/task_index.py stage FIX.1 FIX.2 shots    # several IDs at once; `stage ID none` clears it
    python3 tools/task_index.py stage FIX.1 ask-user --why="the user decided 2026-12-08 ..." [--question="..."]   # ADR 0294
    python3 tools/task_index.py assign FIX.12 --track="House kit"   # the track that owns the ticket; --clear removes it
    python3 tools/task_index.py rebuild
    python3 tools/task_index.py check [--strict]

The records own ticket state and live on the records branch (tools/records.py, ADR 0400): every command that changes a
record publishes it there at once, one commit and a push; readers sync it first. The views (TODO.md, pipeline.md and the
category READMEs) are written into the records copy after each sync and write, never committed. The next number of a kind
is reserved by pushing the tag-like ref refs/tickets/<ID> to origin (atomic: it fails when the ref exists).
"""
from __future__ import annotations

import argparse
import collections
import contextlib
import datetime
import hashlib
import io
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import indemma_libs
import records
import status_store
import ticket_ids
import verification_routes as routes

ROOT = Path(__file__).resolve().parent.parent
BACKLOG = ROOT / "docs/tasks/backlog"
FINAL = {"done", "superseded"}
TODO_LINES = 80
CLOSED_FIELD = "closed"
HIDDEN_LIST = ".rgignore"
HIDE_AFTER_DAYS = 14
STAGES = {
    "in-progress": "picked up by a session; work is underway",
    "handed-over": "finished and gated; handed over to the coordinator to land",
    "package": "queued in a landing package",
    "baking": "in a running package",
    "shots": "landed, awaiting picture verification or the recorded prove_by checks",
    "live": "awaiting a scenario, measurement, live check, review or user decision",
    "user": "waiting for the user's own check",
}
WORK_STAGES = ("in-progress", "handed-over")
STAGE_ALIASES = {
    "fixing": "in-progress",
    "in_progress": "in-progress",
    "gate": "handed-over",
    "handed_over": "handed-over",
}
STAGE_FIELDS = ("stage", "branch", "worktree", "stage_note", "assignment")


def canonical_stage(stage: str | None) -> str | None:
    return STAGE_ALIASES.get(stage, stage) if isinstance(stage, str) else stage


def clean_worktree(value: str | None) -> str | None:
    if not value:
        return None
    return Path(str(value).replace("\\", "/").rstrip("/")).name or None
ASSIGNED = "assigned"
STORED_STATUSES = {"open", "needs-review", "needs-verification", "needs-decision", "blocked", "parked", *FINAL}
STATUSES = {*STORED_STATUSES, ASSIGNED}


def clean_track(value: object) -> str:
    if not isinstance(value, str):
        return ""
    text = " ".join(value.split())
    return "" if not text or text.casefold() == "unassigned" else text


def explicit_track(row: dict) -> str:
    return clean_track(row.get("track"))


def owner_track(row: dict) -> str:
    assignment = row.get("assignment") if isinstance(row.get("assignment"), dict) else {}
    for value in (assignment.get("name"), assignment.get("session"), row.get("owner")):
        if track := clean_track(value):
            return track
    return ""


def assigned_track(row: dict, tracked: dict | None = None) -> str:
    if track := explicit_track(row):
        return track
    if tracked and (track := clean_track(tracked.get(row.get("id", "")))):
        return track
    return owner_track(row)


def category(row: dict, tracked: dict | None = None) -> str:
    status = str(row.get("status", "open"))
    if status != "open":
        return status
    if canonical_stage(row.get("stage")) in STAGES:
        return "open"
    return ASSIGNED if assigned_track(row, tracked) else "open"


def table_track_map(goals: str, bake: str = "") -> dict[str, str]:
    found: dict[str, str] = {}
    head: list[str] = []
    for line in goals.splitlines():
        if not line.startswith("|"):
            head = []
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if not head:
            head = [name.split("(")[0].strip().lower() for name in cells]
            continue
        if set("".join(cells)) <= set("-: ") or len(cells) != len(head):
            continue
        said = dict(zip(head, cells))
        key = next((name for name in ("goal", "topic", "group") if name in said), "")
        if not key:
            continue
        bold = re.search(r"\*\*(.+?)\*\*", said[key])
        name = (bold.group(1) if bold else said[key]).split("(")[0].strip(" :*")
        for ident in ticket_ids.TICKET.findall(ticket_ids.spelled(said.get("tickets", ""))):
            found.setdefault(ident, name)
    for ident in ticket_ids.TICKET.findall(ticket_ids.spelled(bake)):
        found.setdefault(ident, "bake track")
    return found


def track_map_for(root: Path, rows: list[dict]) -> dict[str, str]:
    goals, bake = root / "docs/plan/goals.md", root / "docs/plan/bake-track.md"
    found = table_track_map(goals.read_text() if goals.is_file() else "", bake.read_text() if bake.is_file() else "")
    for row in rows:
        ident = row.get("id")
        if not ident:
            continue
        if track := explicit_track(row):
            found[ident] = track
        elif ident not in found and (track := owner_track(row)):
            found[ident] = track
    return found


def read_title(text: str) -> str:
    heading = re.search(r"^# (.+)$", text, re.M)
    return heading[1] if heading else ""


def encoded(value: object) -> str:
    return json.dumps(value).replace("---", r"\u002d\u002d\u002d")


def front_of(text: str) -> dict:
    front = text.split("---", 2)[1]
    row = {k: json.loads(v) for k, v in (line.split(":", 1) for line in front.strip().splitlines())}
    row.setdefault("legacy_id", row["id"])
    return row


def load(root: Path = ROOT, strange: dict[str, str] | None = None) -> list[dict]:
    """Every ticket record; the ones of a kind added later go into `strange` (id -> path) instead."""
    records = []
    strange = {} if strange is None else strange
    seen = set()
    for path in sorted((root / "docs/tasks/backlog").glob("*/*.md")):
        text = path.read_text()
        if not text.startswith("---\n"):
            continue
        row = front_of(text)
        row["path"] = path.relative_to(root).as_posix()
        if ticket_ids.later_kind(row, row["path"]):
            strange[row["id"]] = row["path"]
            continue
        row["title"] = read_title(text)
        if not row["title"]:
            raise ValueError(f"missing task title: {path}")
        if row["id"] in seen:
            raise ValueError(f"duplicate task ID: {row['id']}")
        if row["status"] not in STATUSES:
            raise ValueError(f"invalid task metadata: {path}")
        if row["priority"] not in {"P0", "P1", "P2", "P3"}:
            raise ValueError(f"invalid priority: {path}")
        seen.add(row["id"])
        records.append(row)
    def natural(value):
        return [int(part) if part.isdigit() else part for part in re.split(r"(\d+)", value)]
    ticket_ids.leave_out(list(strange))
    return sorted(records, key=lambda r: (r["priority"], natural(r["id"])))


def by_id(rows: list[dict]) -> ticket_ids.ById:
    return ticket_ids.ById(rows)


def remote_record_names(root: Path = ROOT, fetch: bool = False, remote: str = "origin") -> list[str]:
    """The file names of every ticket record and ADR on every `refs/remotes/<remote>/*` branch (as last fetched, or after a
    best-effort `git fetch`): the one place that knows which numbers an unlanded branch already holds. [] without git."""
    try:
        if fetch:
            subprocess.run(["git", "fetch", "-q", "--no-write-fetch-head", remote], cwd=root, capture_output=True, timeout=60)
        refs = subprocess.run(["git", "for-each-ref", "--format=%(refname)", f"refs/remotes/{remote}"], cwd=root,
                              capture_output=True, text=True, timeout=30)
        if refs.returncode != 0:
            return []
        names: set[str] = set()
        for ref in refs.stdout.split():
            out = subprocess.run(["git", "ls-tree", "-r", "--name-only", ref, "docs/tasks/backlog", "docs/adr"], cwd=root,
                                 capture_output=True, text=True, timeout=30)
            if out.returncode == 0:
                names.update(name.rsplit("/", 1)[-1] for name in out.stdout.splitlines())
        return sorted(names)
    except (OSError, subprocess.SubprocessError):
        return []


def remote_numbers(prefix: str, root: Path = ROOT, fetch: bool = False) -> list[int]:
    """The numbers of `prefix.N` records on any remote branch (`prefix` "ADR": the NNNN-*.md files of docs/adr)."""
    pattern = r"(\d{4})-.+\.md" if prefix == "ADR" else rf"{prefix}\.(\d+)\.md"
    return [int(m[1]) for name in remote_record_names(root, fetch) if (m := re.fullmatch(pattern, name))]


def next_number(prefix: str, rows: list[dict], root: Path = ROOT, remote: bool = True, fetch: bool = False,
                reserved: list[int] = ()) -> int:
    """The next free number: from the kind's first one on, above every local record, `reserved` ones and, with `remote`, every
    record on any origin branch."""
    numbers = [int(m[1]) for r in rows if (m := re.fullmatch(rf"{prefix}\.(\d+)", r["id"]))] + list(reserved)
    if remote:
        numbers += remote_numbers(prefix, root, fetch=fetch)
    return max(numbers + [ticket_ids.FIRST.get(prefix, 1) - 1]) + 1


TICKET_REFS = "refs/tickets"


class Offline(Exception):
    """origin cannot be reached (or there is none): no number can be reserved."""


def git_out(root: Path, *args: str, env: dict | None = None) -> subprocess.CompletedProcess:
    return subprocess.run(["git", *args], cwd=root, capture_output=True, text=True, timeout=60,
                          env={**os.environ, **(env or {})})


def reserved_numbers(prefix: str, root: Path = ROOT, remote: str = "origin") -> list[int]:
    """The numbers of `prefix.N` already reserved as refs/tickets/<prefix>.<N> on `remote`; Offline if it is unreachable."""
    try:
        out = git_out(root, "ls-remote", remote, f"{TICKET_REFS}/{prefix}.*")
    except (OSError, subprocess.SubprocessError) as error:
        raise Offline(str(error)) from error
    if out.returncode != 0:
        raise Offline(out.stderr.strip() or "git ls-remote failed")
    return [int(m[1]) for line in out.stdout.splitlines()
            if (m := re.fullmatch(rf"\S+\s+{TICKET_REFS}/{prefix}\.(\d+)", line.strip()))]


def reserve(prefix: str, rows: list[dict], root: Path = ROOT, remote: str = "origin", candidate=None) -> int:
    """Reserve the next number of `prefix` on `remote` and return it. One push of a fresh commit to the new ref
    refs/tickets/<prefix>.<N>: git refuses it when that ref exists (the commit is never an ancestor of another
    reservation's), so two clones never get the same N; the loser tries N+1. The commit is a child of origin/main
    with its tree, so the push sends one commit object. Raises Offline when `remote` cannot be reached."""
    try:
        subprocess.run(["git", "fetch", "-q", "--no-write-fetch-head", remote, "main"], cwd=root, capture_output=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        pass
    for attempt in range(50):
        reserved = reserved_numbers(prefix, root, remote)
        number = candidate(reserved) if candidate else next_number(prefix, rows, root, fetch=False, reserved=reserved)
        ident = f"{prefix}.{number}"
        parent = git_out(root, "rev-parse", "--verify", "-q", f"{remote}/main^{{commit}}")
        parent = parent.stdout.strip() if parent.returncode == 0 else git_out(root, "rev-parse", "HEAD").stdout.strip()
        if not parent:
            raise Offline("no commit to hang the reservation on")
        who = {"GIT_AUTHOR_NAME": "task_index", "GIT_AUTHOR_EMAIL": "task-index@localhost",
               "GIT_COMMITTER_NAME": "task_index", "GIT_COMMITTER_EMAIL": "task-index@localhost"}
        commit = git_out(root, "commit-tree", f"{parent}^{{tree}}", "-p", parent, "-m",
                         f"reserve {ident} ({os.uname().nodename} pid {os.getpid()} {time.time_ns()})", env=who)
        if commit.returncode != 0:
            raise Offline(commit.stderr.strip())
        ref = f"{TICKET_REFS}/{ident}"
        pushed = git_out(root, "push", "-q", f"--force-with-lease={ref}:", remote, f"{commit.stdout.strip()}:{ref}")
        if pushed.returncode == 0:
            return number
        if number in reserved_numbers(prefix, root, remote):
            continue
        raise Offline(pushed.stderr.strip() or "git push failed")
    raise Offline(f"no free {prefix} number after 50 attempts")


def matches(row: dict, args, tracked: dict | None = None) -> bool:
    """Whether a record passes the `list` filters (kind, status, priority, case-insensitive title substring)."""
    if any(getattr(args, k) is not None and row[k] != getattr(args, k) for k in ("kind", "priority")):
        return False
    if args.status is not None and category(row, tracked) != args.status:
        return False
    return args.title is None or args.title.lower() in row["title"].lower()


def link(row: dict, relative: str = "") -> str:
    title = row["title"].replace("|", "/").replace("[", "(").replace("]", ")")
    if title.startswith(row["legacy_id"]):
        title = title[len(row["legacy_id"]):].strip(" .:")
    return f"[{row['id']} — {title}]({relative}{row['path']})"


def short_title(row: dict, limit: int = 100) -> str:
    """The title without a repeated ID or leading dashes, cut to `limit` characters."""
    title = row["title"].replace("|", "/").replace("[", "(").replace("]", ")")
    for ident in (row["id"], row["legacy_id"]):
        while title.startswith(ident):
            title = title[len(ident):].strip(" .:—-")
    title = title.strip(" —-")
    return title if len(title) <= limit else title[:limit - 1].rstrip() + "…"


def table(rows: list[dict], relative: str, tracked: dict | None = None) -> str:
    result = "| Task | Status | Priority |\n|---|---|---|\n"
    for row in rows:
        result += f"| {link(row, relative)} | {category(row, tracked)} | {row['priority']} |\n"
    return result


def todo_lines(rows: list[dict], relative: str = "", tracked: dict | None = None) -> str:
    """One bullet per task for the generated TODO.md: ID, cut title, status and priority."""
    return "".join(f"- [{r['id']}]({relative}{r['path']}) {short_title(r)} ({category(r, tracked)}, {r['priority']})\n"
                   for r in rows)


def compact_list(rows: list[dict], limit: int = 30, tracked: dict | None = None) -> str:
    """Unfiltered `list`: active P0, then open P1 (up to `limit` lines), then counts of the rest."""
    active = [r for r in rows if r["status"] not in FINAL]
    statuses = {r["id"]: category(r, tracked) for r in active}
    covered = [r for r in active if r["priority"] == "P1" and statuses[r["id"]] == "open" and r.get("covered_by")]
    shown = [r for r in active if r["priority"] == "P0"] + \
            [r for r in active if r["priority"] == "P1" and statuses[r["id"]] == "open" and not r.get("covered_by")]
    lines = [f"{r['id']}\t{r['priority']}\t{statuses[r['id']]}\t{short_title(r, 70)}" for r in shown[:limit]]
    if len(shown) > limit:
        lines.append(f"... {len(shown) - limit} more P0/open P1; use --priority=P1 --status=open")
    by_root = collections.defaultdict(list)
    for r in covered:
        by_root[str(r["covered_by"])].append(r["id"])
    if covered:
        lines.append(f"{len(covered)} open P1 covered by root tickets: " +
                     "; ".join(f"{root} {', '.join(ids)}" for root, ids in sorted(by_root.items())))
    counts = collections.Counter((r["priority"], statuses[r["id"]]) for r in active if r not in shown and r not in covered)
    lines.append(f"{len(shown)} P0/open-P1 of {len(rows)} records; {len(active) - len(shown) - len(covered)} other active, "
                 f"{len(rows) - len(active)} done/superseded.")
    lines.append("Other active: " + ", ".join(f"{p} {s} {n}" for (p, s), n in sorted(counts.items())))
    lines.append("Filter: --kind --priority --status --title; read one task with `show ID`.")
    return "\n".join(lines)


def pipeline_view(rows: list[dict], tracked: dict | None = None) -> str:
    """docs/tasks/pipeline.md: counts, then one section per stage in pipeline order, one line per ticket."""
    staged = [r for r in rows if r["status"] not in FINAL and canonical_stage(r.get("stage")) in STAGES]
    text = "# Ticket pipeline\n\n<!-- Generated by tools/task_index.py from the records' `stage` fields; run `task_index.py pickup/handover/stage`, then rebuild. -->\n\n"
    text += "See [verification and closure](../agents/issue-tracker.md#evidence-and-closure) for who moves each stage and the required evidence.\n\n"
    text += "Counts: " + ", ".join(f"{name} {sum(1 for r in staged if canonical_stage(r['stage']) == name)}" for name in STAGES) + \
            f" ({len(staged)} in flight).\n\n"
    for name, meaning in STAGES.items():
        members = [r for r in staged if canonical_stage(r["stage"]) == name]
        text += f"## {name} ({len(members)}) — {meaning}\n\n"
        for r in members:
            note = " ".join(str(r.get("stage_note", "")).split())
            assigned = r.get("owner") or (r.get("assignment") or {}).get("name") or "unassigned"
            wt = r.get("worktree") or (r.get("assignment") or {}).get("worktree") or "no worktree"
            text += f"- [{r['id']}](../../{r['path']}) {short_title(r, 70)} ({category(r, tracked)}, {r['priority']}) — " \
                    f"{assigned} — {wt} — {r.get('branch') or 'no branch'} — {note or 'no note'}\n"
        text += "\n" if members else "none\n\n"
    return text.rstrip() + "\n"


def indexes(rows: list[dict], tracked: dict | None = None) -> dict[str, str]:
    active = [r for r in rows if r["status"] not in FINAL]
    statuses = {r["id"]: category(r, tracked) for r in active}
    counts = collections.Counter(category(r, tracked) for r in rows)
    root = "# Ticket priorities\n\n"
    root += "<!-- Generated by tools/task_index.py from task metadata. -->\n\n"
    root += "[Current goals](docs/plan/goals.md) set the order. [Priority rules](skills/tickets/indemma-prioritize/SKILL.md) apply across all kinds.\n\n"
    root += "Indexes: [map edits](docs/tasks/backlog/mapedits/README.md) · [fixes](docs/tasks/backlog/fixes/README.md) · [features](docs/tasks/backlog/features/README.md) · [performance](docs/tasks/backlog/perf/README.md) · [bake](docs/tasks/backlog/bake/README.md) · [decisions](docs/decisions/current-project-decisions.md) · [contracts](docs/contracts/README.md) · [workflow](docs/agent-workflow.md) · [pipeline](docs/tasks/pipeline.md) · [accounting](docs/tasks/backlog/README.md)\n\n"
    root += "## Active P0 and open P1\n\n"
    focus = [r for r in active if r["priority"] == "P0"]
    focus += [r for r in active if r["priority"] == "P1" and statuses[r["id"]] == "open" and not r.get("covered_by")]
    room = max(0, TODO_LINES - root.count("\n") - 4)
    root += todo_lines(focus[:room], tracked=tracked)
    root += f"\nShowing {min(room, len(focus))} of {len(focus)}. Cases covered by a root ticket are grouped in `tools/task_index.py list`.\n\n"
    root += f"Accounting: {len(rows)} records; " + "; ".join(f"{k}={v}" for k, v in sorted(counts.items())) + ".\n"
    return {"TODO.md": root.rstrip() + "\n", "docs/tasks/pipeline.md": pipeline_view(rows, tracked)}


def local_indexes(rows: list[dict], tracked: dict | None = None) -> dict[str, str]:
    """The category READMEs: git-ignored views, written by `rebuild` (TODO.md and the docs link to them)."""
    result = {}
    for kind, directory in ((name, kind.folder) for name, kind in ticket_ids.KINDS.items()):
        selected = [r for r in rows if r["kind"] == kind]
        text = f"# {directory.title()}\n\n<!-- Generated; edit task records, then run tools/task_index.py rebuild. -->\n\n"
        text += "[Current priorities](../../../../TODO.md) · [decisions](../../../decisions/current-project-decisions.md) · [contracts](../../../contracts/README.md)\n\n"
        for status_group, values in (("Active and awaiting acceptance", [r for r in selected if r["status"] not in FINAL]),
                                     ("Done or superseded — retained evidence", [r for r in selected if r["status"] in FINAL])):
            text += f"## {status_group}\n\n" + table(values, "../../../../", tracked) + "\n"
        result[f"docs/tasks/backlog/{directory}/README.md"] = text
    return {path: text.rstrip() + "\n" for path, text in result.items()}


def hidden_list(rows: list[dict], today: datetime.date | None = None) -> str:
    """The checkout's .rgignore: the records closed more than HIDE_AFTER_DAYS ago, left out of a plain `rg`. A closed record
    without a `closed` day stays visible."""
    cutoff = ((today or datetime.date.today()) - datetime.timedelta(days=HIDE_AFTER_DAYS)).isoformat()
    old = sorted(r["path"] for r in rows if r["status"] in FINAL
                 and re.fullmatch(r"\d{4}-\d\d-\d\d", str(r.get(CLOSED_FIELD) or "")) and r[CLOSED_FIELD] < cutoff)
    return (f"# Generated by tools/task_index.py: tickets closed more than {HIDE_AFTER_DAYS} days ago; `rg -uu` searches them.\n"
            + "".join(f"/{records.COPY}/{path}\n" for path in old))


def write_indexes(rows: list[dict], root: Path = ROOT) -> None:
    """Write the generated views: TODO.md, pipeline.md, the category READMEs and the .rgignore (never committed)."""
    tracked = track_map_for(root, rows)
    for path, text in {**indexes(rows, tracked), **local_indexes(rows, tracked), HIDDEN_LIST: hidden_list(rows)}.items():
        target = root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)


DONE_LIKE = {"done", "superseded", "needs-verification"}


def changed_records(root: Path, base: str = records.REF) -> set[str] | None:
    """Record paths the records copy of `root` holds changed against `base` (edited by hand, not yet published); None
    without such a copy or base."""
    copy = records.copy_of(root)
    if not (copy / ".git").exists() or git_out(copy, "rev-parse", "--verify", "-q", base).returncode != 0:
        return None
    paths = set(git_out(copy, "diff", "--name-only", base, "--", "docs/tasks/backlog").stdout.split())
    paths |= set(git_out(copy, "ls-files", "--others", "--exclude-standard", "--", "docs/tasks/backlog").stdout.split())
    return {p for p in paths if not only_moved_paths(root, base, p)}


def only_moved_paths(root: Path, base: str, path: str) -> bool:
    """True when `path` differs from `base` only by tools/moved_paths.json's rewrites (a folder move, not an edit)."""
    mapping_file, now = root / "tools" / "moved_paths.json", root / path
    if not mapping_file.is_file() or not now.is_file():
        return False
    before = git_out(root, "show", f"{base}:{path}")
    if before.returncode != 0:
        return False
    import move_paths  # noqa: PLC0415 (a sibling tool, only needed once a move map exists)
    return move_paths.rewrite_text(before.stdout, json.loads(mapping_file.read_text()))[0] == now.read_text()


def problems(rows: list[dict], root: Path = ROOT) -> list[tuple[str, str]]:
    """(path, what) for every record that breaks a rule of AGT.1: a former ID that is another record's live ID,
    a body `Status:` line (the frontmatter is the one status), an owner on a finished record."""
    live = {r["id"] for r in rows}
    claimed = collections.Counter(old for r in rows for old in r.get("renamed_from", []))
    found = []
    for r in rows:
        if "verification" in r and r.get("stage") in routes.READY and r["status"] not in FINAL:
            issue = routes.readiness(root, r, (root / r["path"]).read_text())
            if issue:
                found.append((r["path"], f"{r['id']}: {issue}"))
        if "verification" in r and r["status"] == "done" and not (r.get("review") or routes.user_word(r)):
            found.append((r["path"], f"{r['id']}: closed without a review or the user's word"))
        if "verification" in r and r["status"] not in FINAL and r.get("stage") == "user" and routes.review_problem(root, r):
            found.append((r["path"], f"{r['id']}: at the user without {routes.review_problem(root, r)}"))
        for old in ticket_ids.former(r):
            if old in live:
                found.append((r["path"], f"{r['id']} names the former ID {old}, which is a live record"))
            elif claimed[old] > 1:
                found.append((r["path"], f"{r['id']} names the former ID {old}, and so does another record"))
        body = (root / r["path"]).read_text().split("---", 2)[2]
        if re.search(r"^Status:", body, re.M):
            found.append((r["path"], f"{r['id']} has a body `Status:` line; the frontmatter status is the only one"))
        if r["status"] in DONE_LIKE and r.get("owner", "unassigned") != "unassigned":
            found.append((r["path"], f"{r['id']} is {r['status']} but still names an owner ({r['owner']})"))
        found += [(r["path"], f"{r['id']}: {what}") for what in mmapper_problems(body)]
        if r["status"] in FINAL and any(k in r for k in STAGE_FIELDS):
            leftover = ", ".join(k for k in STAGE_FIELDS if k in r)
            found.append((r["path"], f"{r['id']} is {r['status']} but still has stage fields ({leftover})"))
        if "stage" in r and canonical_stage(r["stage"]) not in STAGES:
            found.append((r["path"], f"{r['id']} has the unknown stage {r['stage']!r}; one of {', '.join(STAGES)}"))
        for field in ("branch", "stage_note", "landed", "proven", "verified_before", ASKED_FIELD):
            if field in r and not isinstance(r[field], str):
                found.append((r["path"], f"{r['id']}: `{field}` must be a string"))
        if "track" in r and not clean_track(r["track"]):
            found.append((r["path"], f"{r['id']}: `track` must name a track, not {r['track']!r}"))
        if "worktree" in r and (not isinstance(r["worktree"], str) or not r["worktree"] or "/" in r["worktree"] or "\\" in r["worktree"]):
            found.append((r["path"], f"{r['id']}: `worktree` must be a folder basename, not {r['worktree']!r}"))
        if r["status"] not in FINAL and canonical_stage(r.get("stage")) in WORK_STAGES:
            missing = []
            if not r.get("branch"):
                missing.append("branch")
            if not (r.get("worktree") or (isinstance(r.get("assignment"), dict) and r["assignment"].get("worktree"))):
                missing.append("worktree")
            if r.get("owner", "unassigned") in ("unassigned", "", None):
                missing.append("owner")
            assign = r.get("assignment")
            if not isinstance(assign, dict) or not assign.get("session") or not assign.get("name"):
                missing.append("assignment(session, name)")
            if missing:
                found.append((r["path"], f"{r['id']} is {r['stage']} without {', '.join(missing)} (use task_index.py pickup/handover)"))
        if ASKED_FIELD in r and isinstance(r[ASKED_FIELD], str) and not asked_user_sealed(r):
            found.append((r["path"], f"{r['id']}: `{ASKED_FIELD}: {r[ASKED_FIELD][:60]}` is not the one task_index.py stage"
                                     " ask-user wrote (`<day> <landed sha> <seal> <why>`; a hand edit breaks the seal, ADR 0294)"))
    return found


def evidence_problems(rows: list[dict], root: Path = ROOT) -> list[tuple[str, str]]:
    """(path, what) for every active record at a landed stage without a landing's evidence, or with a sweep's note
    (FIX.791)."""
    found = []
    for r in rows:
        if r["status"] in FINAL:
            continue
        if r.get("stage") == "user" and r.get("verified_before") == VERIFIED_BEFORE:
            pass
        elif r.get("stage") in LANDED_STAGES:
            problem = landed_problem(root, r)
            if problem:
                found.append((r["path"], f"{r['id']} is at stage {r['stage']} but {problem} (FIX.791)"))
        if SWEEP_NOTE.search(str(r.get("stage_note", ""))):
            found.append((r["path"], f"{r['id']}: its stage_note is a sweep's word, no evidence (FIX.791)"))
    return found


def missing_routes(root: Path, rows: list[dict], changed: set[str] | None, base: str = records.REF) -> list:
    if changed is None:
        return []
    missing = []
    for row in rows:
        path = row["path"]
        if path not in changed or "verification" in row:
            continue
        before = git_out(root, "show", f"{base}:{path}")
        if before.returncode or "verification" in front_of(before.stdout):
            missing.append((path, "new tickets require verification. Use task_index.py route before work"))
    return missing


def stage_moved(root: Path, paths: set[str], base: str = records.REF) -> set[str]:
    """Of `paths`, the records whose pipeline fields (stage, stage_note, landed) differ from `base`'s: the ones this
    branch MOVED, so the evidence rule binds them and not a record it only appended an outcome to."""
    fields = (*STAGE_FIELDS, "landed", ASKED_FIELD)

    def pipeline(text: str) -> list[str]:
        front = text.split("---", 2)[1] if text.startswith("---\n") else ""
        return sorted(l for l in front.splitlines() if l.split(":", 1)[0] in fields)

    moved = set()
    for path in paths:
        now = root / path
        before = git_out(root, "show", f"{base}:{path}")
        if now.is_file() and pipeline(now.read_text()) != pipeline(before.stdout if before.returncode == 0 else ""):
            moved.add(path)
    return moved


MMAPPER_FIELD = re.compile(r"^MMapper: [a-z][a-z0-9+.-]*://\S+ \S+ [0-9a-f]{7,40}$")
MMAPPER_SHA = re.compile(r"\b(?=[0-9a-f]*[0-9])(?=[0-9a-f]*[a-f])[0-9a-f]{8,40}\b")


def mmapper_problems(body: str) -> list[str]:
    found = []
    for line in body.splitlines():
        if line.startswith("MMapper:"):
            if not MMAPPER_FIELD.match(line.rstrip()):
                found.append(f"`{line.strip()}` is not `MMapper: <URL> <branch> <SHA>` (all three; a URL, not a remote alias)")
        elif "mmapper" in line.lower() and MMAPPER_SHA.search(line):
            found.append(f"`{line.strip()[:90]}` names an MMapper SHA outside the `MMapper:` field")
    return found


def find(rows: list[dict], text: str, root: Path = ROOT) -> list[dict]:
    """Records whose id, former ids, title or body hold `text` (any case)."""
    needle = text.lower()
    result = []
    for r in rows:
        head = " ".join([r["id"], r["legacy_id"], *r.get("renamed_from", []), r["title"]])
        if needle in head.lower() or needle in (root / r["path"]).read_text().lower():
            result.append(r)
    return result


def fresh(root: Path, row: dict) -> dict:
    return {**{k: row[k] for k in ("path", "title") if k in row}, **front_of((root / row["path"]).read_text())}


def settle(root: Path, row: dict, note: str = "") -> list[str]:
    """Close the record when nothing is missing, else leave it at the stage that waits for the missing part and say so."""
    row = fresh(root, row)
    gaps = routes.missing(root, row)
    if not gaps:
        set_status(root, row, "done")
    elif row.get("stage") != "user":
        text = (root / row["path"]).read_text()
        pictures = routes.PICTURES in gaps and not ("verification" in row and routes.readiness(root, row, text))
        said = routes.to_close(row, gaps)
        set_stage(root, row, "shots" if pictures else "live", note=f"{note} · {said}" if note and pictures else said)
    return gaps


def set_user_word(root: Path, row: dict, quote: str, day: str, source: str) -> dict:
    quote, source = " ".join((quote or "").split()), " ".join((source or "").split())
    if not re.search(r"\w", quote) or not re.search(r"\w", source):
        raise StageRefused(f"{row['id']}: the user's word needs the exact quote and its source")
    try:
        said = datetime.date.fromisoformat(day or "")
    except ValueError:
        raise StageRefused(f"{row['id']}: the user's word needs its day as YYYY-MM-DD") from None
    if said > datetime.date.today():
        raise StageRefused(f"{row['id']}: the user's word cannot be of a day to come ({day})")
    word = {"quote": quote, "day": said.isoformat(), "source": source,
            "recorded_by": status_store.session().get("session") or "unregistered"}
    set_field(root, row, "user_word", word)
    return word


def close_by_user(root: Path, row: dict, quote: str, day: str, source: str) -> None:
    if row["status"] in FINAL:
        raise StageRefused(f"{row['id']} is already {row['status']}")
    if any(str(value or "").strip().startswith("<") for value in (quote, source)):
        raise StageRefused(f"{row['id']}: replace the placeholder with the user's exact words and their source")
    word = set_user_word(root, row, quote, day, source)
    unset_field(root, row, BLOCKED_FIELD)
    path = root / row["path"]
    path.write_text(path.read_text().rstrip("\n") + f"\n\n## Closed by the user, {word['day']}\n\n> {word['quote']}\n\n"
                    f"Source: {word['source']}. Recorded by {word['recorded_by']}.\n")
    set_status(root, row, "done", word)


def set_status(root: Path, row: dict, status: str, word: dict | None = None) -> None:
    """Write the frontmatter status; a finished record (done, superseded, needs-verification) loses its owner, and
    done/superseded also drop all pipeline stage fields and gain the day they closed (`closed`; a reopened record
    loses it). `done` asks routes.missing(), the one closing rule, and is
    StageRefused with what is missing, unless the caller hands over the user's `word` it was just given. A landed
    record reopened to needs-verification stands at the stage of its missing part, and is refused when none is missing."""
    if status == "done" and not routes.user_word({"user_word": word}):
        gaps = routes.missing(root, fresh(root, row))
        if gaps:
            raise StageRefused(f"{row['id']} may not close, missing: {'; '.join(gaps)}")
    held = fresh(root, row)
    settles = status == "needs-verification" and held["status"] in FINAL and landed_problem(root, held) is None
    if settles and not routes.missing(root, {**held, "status": status}):
        raise StageRefused(f"{row['id']} is {held['status']} and nothing is missing to close it: "
                           "set it open, then note what is wrong under --heading=\"Reopened DAY\", or it closes again on its old evidence")
    path = root / row["path"]
    head, front, rest = path.read_text().split("---", 2)
    lines = front.split("\n")
    dropped = (*(STAGE_FIELDS if status in FINAL else ()), *(() if status == "done" and word else ("user_word",)))
    lines = [line for line in lines if line.split(":", 1)[0] not in dropped]
    was_final = front_of(f"---{front}---")["status"] in FINAL
    if status not in FINAL or not was_final:
        lines = [line for line in lines if line.split(":", 1)[0] != CLOSED_FIELD]
    if status in FINAL and not was_final:
        lines.insert(len(lines) - 1, f"{CLOSED_FIELD}: {json.dumps(time.strftime('%Y-%m-%d'))}")
    for i, line in enumerate(lines):
        if line.startswith("status:"):
            lines[i] = f"status: {json.dumps(status)}"
        if status in DONE_LIKE and line.startswith("owner:"):
            lines[i] = 'owner: "unassigned"'
    path.write_text(head + "---" + "\n".join(lines) + "---" + rest)
    if settles:
        settle(root, row)


def set_priority(root: Path, row: dict, priority: str) -> None:
    path = root / row["path"]
    head, front, rest = path.read_text().split("---", 2)
    lines = [f"priority: {json.dumps(priority)}" if line.startswith("priority:") else line for line in front.split("\n")]
    path.write_text(head + "---" + "\n".join(lines) + "---" + rest)


class StageRefused(ValueError):
    """A stage move without the evidence a tool wrote (FIX.791)."""


LANDED_STAGES = ("shots", "live", "user")
BLOCKED_FIELD = "blocked_on"
QUESTION_HEADING = "## Question for the user"
SWEEP_NOTE = re.compile(r"^\s*(triage|likely[- ]?fixed)|names it|already on main", re.I)
LANDED_FIELD = re.compile(rf"^({indemma_libs.COMMIT}) (\d{{4}}-\d\d-\d\d)$")
PROVEN_FIELD = re.compile(r"^([0-9a-f]{7,40}) (\d{4}-\d\d-\d\d) (\S+)$")


def is_ancestor(root: Path, sha: str, ref: str = "HEAD") -> bool | None:
    """Whether `sha` is an ancestor of `ref`; None outside a git checkout (a test's scratch folder: only the form counts).
    A commit of the shared libraries is asked in their repository, against their main."""
    if indemma_libs.named(sha) or indemma_libs.named(ref):
        return indemma_libs.is_ancestor(sha, ref)
    inside = subprocess.run(["git", "-C", str(root), "rev-parse", "--is-inside-work-tree"], capture_output=True, text=True)
    if inside.returncode != 0:
        return None
    return subprocess.run(["git", "-C", str(root), "merge-base", "--is-ancestor", sha, ref], capture_output=True).returncode == 0


VERIFIED_BEFORE = "2026-12-02"


def proven(root: Path, row: dict, ref: str = "HEAD") -> bool:
    """The record carries a test proof (verify_tickets.py prove) on an ancestor of `ref`, and is no map edit."""
    match = PROVEN_FIELD.match(str(row.get("proven", "")))
    return bool(match) and row.get("kind") != "mapedit" and is_ancestor(root, match[1], ref) is not False


def landed_problem(root: Path, row: dict, ref: str = "HEAD") -> str | None:
    """Why the record's `landed:` is no evidence (None when it is): missing, malformed, or naming no ancestor of `ref`.
    Outside a git checkout (a test's scratch folder) only the form is checked."""
    value = row.get("landed")
    if not value:
        if proven(root, row, ref):
            return None
        return ("has no `landed:` (only a landed commit's `Fixes:` trailer sets it: tools/land_stages.py) nor a test proof"
                " (`proven:`, tools/verify_tickets.py prove)")
    match = LANDED_FIELD.match(str(value))
    if not match:
        return f"`landed: {value}` is not `<sha> <day>`"
    if indemma_libs.named(match[1]) and indemma_libs.repo() is None:
        return f"`landed: {value}` is unknown here: no indemma-libs checkout on this machine"
    return None if is_ancestor(root, match[1], ref) is not False else f"`landed: {value}` names no ancestor of {ref}"


def stage_refusal(root: Path, row: dict, stage: str, note: str | None, pictures: list[str] | None) -> str | None:
    """Why `stage` may not be set on the record (None when it may): FIX.791's gate."""
    if row.get(BLOCKED_FIELD) == "user":
        return "blocked_on: user (it waits for the user's answer); no stage until task_index.py unblock"
    if "verification" in row and stage in routes.READY:
        issue = routes.readiness(root, row, (root / row["path"]).read_text())
        if issue:
            return issue
        waiting = routes.pending(row)
        if stage == "user" and any(k in routes.OBSERVED for k in waiting):
            return "record the outstanding scenario, measurement or live checks first"
        if stage == "user" and routes.review_problem(root, row):
            return f"missing {routes.review_problem(root, row)}"
        if stage == "user" and "test" in waiting:
            return "a test-only ticket needs proof, not user acceptance"
        if stage == "user" and "visual" not in waiting and not asked_user(row):
            return "no visual route, use ask-user only with a dated decision"
    if note and SWEEP_NOTE.search(note):
        return f"the note {note[:60]!r} is a sweep's word (triage, likely-fixed, names it, already on main): no evidence"
    if stage == "user" and row.get("verified_before") == VERIFIED_BEFORE:
        return None
    if stage in LANDED_STAGES:
        problem = landed_problem(root, row)
        if problem:
            return f"stage {stage} {problem}"
    if stage == "user" and not pictures and not asked_user(row):
        return ("stage user only from tools/verify_tickets.py apply (a pass verdict with its pictures)"
                " or task_index.py stage ID ask-user --why=..."
                " (the user's word, ADR 0294)")
    return None


ASKED_FIELD = "asked_user"
ASKED_VALUE = re.compile(rf"^(\d{{4}}-\d\d-\d\d) ({indemma_libs.COMMIT}) ([0-9a-f]{{16}}) (.+)$")
ASK_WHY = re.compile(r"(?=.*\buser\b)(?=.*\b\d{4}-\d\d-\d\d\b)", re.I | re.S)
ASK_FROM = ("shots", "live")
ASK_USER = "ask-user"


def asked_user_seal(ident: str, day: str, landed: str, why: str) -> str:
    return hashlib.sha256(f"{ASKED_FIELD}\n{ident}\n{day}\n{landed}\n{why}".encode()).hexdigest()[:16]


def asked_user_sealed(row: dict) -> bool:
    match = ASKED_VALUE.match(str(row.get(ASKED_FIELD, "")))
    return bool(match) and ASK_WHY.match(match[4]) is not None and \
        match[3] == asked_user_seal(row["id"], match[1], match[2], match[4])


def asked_user(row: dict) -> bool:
    """The record carries the ask-user verb's field for its current landing: it stands for the pictures at stage user."""
    landed = LANDED_FIELD.match(str(row.get("landed", "")))
    return asked_user_sealed(row) and bool(landed) and ASKED_VALUE.match(row[ASKED_FIELD])[2] == landed[1]


def asked_user_why(row: dict) -> tuple[str, str] | None:
    """(day, why) of a record's ask-user field when it stands for its current landing, else None."""
    return ASKED_VALUE.match(row[ASKED_FIELD]).group(1, 4) if asked_user(row) else None


def ask_user(root: Path, row: dict, why: str, question: str | None, day: str) -> None:
    """ADR 0294: a landed ticket waiting for pictures goes to the user's acceptance page on the user's word, without
    pictures: `asked_user: "<day> <landed sha> <seal> <why>"` and stage user, the question (if any) as its stage note.
    StageRefused (nothing written) without a why naming the user and the day of the word, off stage shots or live, or
    when the guard refuses stage user for any other reason."""
    why = " ".join((why or "").split())
    if not ASK_WHY.match(why):
        raise StageRefused(f"{row['id']}: ask-user needs --why quoting the user's decision (it names the user and the day)")
    if row.get("stage") not in ASK_FROM:
        raise StageRefused(f"{row['id']}: ask-user takes a landed ticket waiting for pictures (stage "
                           f"{' or '.join(ASK_FROM)}), not stage {row.get('stage') or 'none'}")
    landed = LANDED_FIELD.match(str(row.get("landed", "")))
    if not landed:
        raise StageRefused(f"{row['id']}: ask-user needs the landing's `landed:` (tools/land_stages.py)")
    value = f"{day} {landed[1]} {asked_user_seal(row['id'], day, landed[1], why)} {why}"
    note = " ".join(question.split()) if question and question.strip() else None
    refusal = stage_refusal(root, {**row, ASKED_FIELD: value}, "user", note, None)
    if refusal:
        raise StageRefused(f"{row['id']}: {refusal}")
    set_field(root, row, ASKED_FIELD, value)
    set_stage(root, next(r for r in load(root) if r["id"] == row["id"]), "user", note=note)


def return_to_backlog(root: Path, row: dict, evidence: str = "") -> None:
    path = root / row["path"]
    head, front, body = path.read_text().split("---", 2)
    discard = {*STAGE_FIELDS, *routes.outdated(fresh(root, row)), ASKED_FIELD, CLOSED_FIELD, "prove_by", "verified_before"}
    lines = [line for line in front.strip("\n").splitlines() if line.split(":", 1)[0] not in discard]
    lines = ['status: "open"' if line.startswith("status:") else line for line in lines]
    prior = row.get("assignment") or {}
    if prior and row.get("owner") in {prior.get("name"), prior.get("session")}:
        lines = ['owner: "unassigned"' if line.startswith("owner:") else line for line in lines]
    if evidence and evidence not in body:
        body = body.rstrip("\n") + "\n" + evidence
    path.write_text(head + "---\n" + "\n".join(lines) + "\n---" + body)


def set_stage(root: Path, row: dict, stage: str, branch: str | None = None, note: str | None = None,
              pictures: list[str] | None = None, *, worktree: str | None = None, owner: str | None = None,
              assignment: dict | None = None, clear_owner: bool = False) -> None:
    """Write the pipeline fields. `none` clears all stage fields (and session-assigned owner, or any owner when
    `clear_owner` is set). `in-progress` and `handed-over` (legacy aliases `fixing` and `gate`) record branch, worktree,
    assignment and assigned owner. StageRefused (nothing written) when the move lacks its evidence: shots, live and user
    need `landed:` naming an ancestor of HEAD, user also the verdict's pictures; a sweep's note is refused at any stage
    (FIX.791)."""
    if stage != "none":
        stage = str(canonical_stage(stage))
        refusal = stage_refusal(root, row, stage, note, pictures)
        if refusal:
            raise StageRefused(f"{row['id']}: {refusal}")
    path = root / row["path"]
    head, front, rest = path.read_text().split("---", 2)
    discard = STAGE_FIELDS
    if stage in WORK_STAGES:
        waiting = stage == "handed-over" and not routes.review_of(row).get("landed")
        discard = (*STAGE_FIELDS, *routes.outdated(row, ("review",) if waiting else ()))
    lines = [l for l in front.strip("\n").split("\n") if l.split(":", 1)[0] not in discard]
    if stage == "none":
        prior = row.get("assignment") or {}
        if clear_owner or (prior and row.get("owner") in {prior.get("name"), prior.get("session")}):
            lines = ['owner: "unassigned"' if l.startswith("owner:") else l for l in lines]
    else:
        if stage in LANDED_STAGES:
            keep_branch = branch
            keep_worktree = None
        else:
            keep_branch = branch if branch is not None else row.get("branch")
            keep_worktree = clean_worktree(worktree if worktree is not None else (
                row.get("worktree") or (row.get("assignment") or {}).get("worktree")))
        if stage in WORK_STAGES:
            session = status_store.session()
            authors = {v for k, v in session.items() if k in ("session", "harness_session") and v}
            if assignment:
                authors.update(v for k in ("session", "name") if (v := assignment.get(k)))
            if not authors and "verification" in row:
                raise StageRefused("register the implementing session before moving to in-progress or handed-over")
            authors.update(row.get("implementers", []))
            lines = [line for line in lines if not line.startswith("implementers:")]
            if authors:
                lines.append("implementers: " + json.dumps(sorted(authors)))
        fields = {"stage": stage, "branch": keep_branch or None, "worktree": keep_worktree,
                  "stage_note": " ".join(note.split()) if note else None}
        if stage in (*WORK_STAGES, "package", "baking"):
            keep_assignment = assignment if assignment is not None else row.get("assignment")
            if keep_assignment:
                fields["assignment"] = keep_assignment
        if stage in WORK_STAGES:
            assigned = status_store.clean_name(owner or (assignment or {}).get("name") or (assignment or {}).get("session"))
            if assigned:
                if any(l.startswith("owner:") for l in lines):
                    lines = [f"owner: {encoded(assigned)}" if l.startswith("owner:") else l for l in lines]
                else:
                    lines.append(f"owner: {encoded(assigned)}")
        lines += [f"{k}: {encoded(v)}" for k, v in fields.items() if v]
    path.write_text(head + "---\n" + "\n".join(lines) + "\n---" + rest)


def handed_on(row: dict, stage: str) -> str | None:
    """The session that took the ticket over when this session, an earlier assignee, moves it to handed-over or none."""
    stage = str(canonical_stage(stage))
    who = status_store.session().get("session")
    holder = (row.get("assignment") or {}).get("session")
    if stage not in ("handed-over", "none") or not who or not holder or holder == who:
        return None
    names = {row["id"], *ticket_ids.former(row)}
    earlier = any(e.get("ticket") in names and (e.get("pickup") or {}).get("session") == who
                  for e in status_store.read_events())
    return holder if earlier else None


def append_note(root: Path, row: dict, text: str, heading: str) -> None:
    body_text = " ".join(text.split())
    if not body_text:
        raise ValueError("note requires text")
    path = root / row["path"]
    path.write_text(path.read_text().rstrip("\n") + f"\n\n## {heading}\n\n{body_text}\n")


def set_field(root: Path, row: dict, field: str, value: object) -> None:
    path = root / row["path"]
    head, front, rest = path.read_text().split("---", 2)
    lines = [l for l in front.strip("\n").split("\n") if l.split(":", 1)[0] != field]
    lines.append(f"{field}: {encoded(value)}")
    path.write_text(head + "---\n" + "\n".join(lines) + "\n---" + rest)


def block(root: Path, row: dict, question: str) -> None:
    """The ticket waits on the user: `blocked_on: user`, its stage cleared, the question under `## Question for the user`
    (appended to the section when there is one). The acceptance page shows the question (tools/accept.py)."""
    if not question.strip():
        raise ValueError("block needs the question for the user")
    set_stage(root, row, "none")
    set_field(root, row, BLOCKED_FIELD, "user")
    path = root / row["path"]
    text = path.read_text()
    bullet = "- " + " ".join(question.split()) + "\n"
    if QUESTION_HEADING in text:
        start = text.index(QUESTION_HEADING)
        end = text.find("\n## ", start + len(QUESTION_HEADING))
        end = len(text) if end < 0 else end + 1
        section = text[start:end].rstrip("\n") + "\n" + bullet + "\n"
        text = text[:start] + section + text[end:]
    else:
        text = text.rstrip("\n") + f"\n\n{QUESTION_HEADING}\n\n" + bullet
    path.write_text(text)


def unblock(root: Path, row: dict) -> None:
    """The user answered: `blocked_on` goes (the answer is written by tools/accept.py apply, or by hand beside the question)."""
    path = root / row["path"]
    head, front, rest = path.read_text().split("---", 2)
    lines = [l for l in front.strip("\n").split("\n") if l.split(":", 1)[0] != BLOCKED_FIELD]
    path.write_text(head + "---\n" + "\n".join(lines) + "\n---" + rest)


def supersede(root: Path, row: dict, by: str, why: str, day: str) -> None:
    """The record is closed as superseded by `by` (a newer ticket carries its ask): status superseded, `superseded_by: ID`,
    no stage, and a section saying why. Never "done": it was not done (FIX.791 step 6)."""
    set_stage(root, row, "none")
    set_status(root, row, "superseded")
    set_field(root, row, "superseded_by", by)
    path = root / row["path"]
    path.write_text(path.read_text().rstrip("\n") + f"\n\n## Superseded {day} by {by}\n\n{' '.join(why.split())}\n")


def close_proven(root: Path, row: dict, value: str) -> None:
    """Write `proven: "<sha> <day> <tests>"`, the named tests that passed on main (tools/verify_tickets.py prove), then
    settle the record by the one closing rule. A map edit never: its room is no test's matter."""
    if row.get("kind") == "mapedit":
        raise StageRefused(f"{row['id']} is a map edit: tests do not prove its room")
    set_proven(root, row, value)
    unset_field(root, row, "prove_by")
    set_status(root, row, "needs-verification")
    settle(root, row)


def set_proven(root: Path, row: dict, value: str) -> None:
    if not PROVEN_FIELD.match(value):
        raise ValueError(f"proven {value!r} is not `<sha> <day> <tests>`")
    set_field(root, row, "proven", value)
    if row.get("landed"):
        set_field(root, row, "proof_landing", row["landed"])


def unset_field(root: Path, row: dict, field: str) -> None:
    path = root / row["path"]
    head, front, rest = path.read_text().split("---", 2)
    lines = [l for l in front.strip("\n").split("\n") if l.split(":", 1)[0] != field]
    path.write_text(head + "---\n" + "\n".join(lines) + "\n---" + rest)


def set_landed(root: Path, row: dict, value: str) -> None:
    """Write `landed: "<sha> <day>"`, the evidence that a landed commit's `Fixes:` trailer names this record (FIX.791).
    Only tools/land_stages.py writes it; `stage none` keeps it (a landing happened even when the stage is taken back)."""
    set_field(root, row, "landed", value)


def resolve_work_fields(root: Path, row: dict, stage: str, args: argparse.Namespace, place: dict,
                        sess: dict) -> tuple[str, str, str, dict, bool]:
    existing = row.get("assignment") or {}
    who = args.session or sess.get("session") or (existing.get("session") if stage == "handed-over" else "") or ""
    raw_name = args.name or sess.get("name") or (existing.get("name") if stage == "handed-over" and who == existing.get("session") else "") or ""
    if not raw_name and who and status_store.live(root):
        for event in reversed(status_store.read_events()):
            if event.get("kind") == "hello" and event.get("session") == who and event.get("name"):
                raw_name = event["name"]
                break
    name = status_store.clean_name(raw_name, fallback=who)
    session_id = who or name
    if not session_id or not name:
        raise StageRefused(f"{row['id']}: {stage} requires a session (register with tools/status.py hello or pass --session and --name)")
    same_holder = stage == "handed-over" and existing.get("session") == session_id
    if same_holder:
        branch = args.branch or row.get("branch") or place.get("branch")
        worktree = clean_worktree(args.worktree) or clean_worktree(row.get("worktree") or existing.get("worktree")) or clean_worktree(place.get("worktree"))
    else:
        branch = args.branch or place.get("branch") or (row.get("branch") if stage == "handed-over" else None)
        worktree = clean_worktree(args.worktree) or clean_worktree(place.get("worktree")) or (
            clean_worktree(row.get("worktree") or existing.get("worktree")) if stage == "handed-over" else None)
    if not branch or branch == "HEAD":
        raise StageRefused(f"{row['id']}: {stage} requires a branch name (not detached HEAD); pass --branch=BRANCH")
    if not worktree:
        raise StageRefused(f"{row['id']}: {stage} requires a worktree folder name; pass --worktree=NAME")
    continuing = row.get("branch") == branch and existing.get("session") == session_id
    started = existing.get("started") if continuing else None
    assignment = {"session": session_id, "name": name, "machine": status_store.machine(),
                  "worktree": worktree, "branch": branch, "started": started or status_store.stamp()}
    return branch, worktree, name, assignment, continuing


def apply_stage_cli(root: Path, rows: list[dict], ids: list[str], stage: str, args: argparse.Namespace) -> list[str]:
    held = by_id(rows)
    refused = []
    day = time.strftime("%Y-%m-%d")
    canonical = stage if stage in ("none", ASK_USER) else str(canonical_stage(stage))
    for ident in ids:
        try:
            if canonical == ASK_USER:
                ask_user(root, held[ident], args.why, args.question, day)
                status_store.append("stage", {**status_store.place(root), "ticket": ident, "stage": "user"}, root=root)
                print(f"{ident}: stage user (asked the user, no pictures)")
                continue
            row = held[ident]
            if holder := handed_on(row, canonical):
                raise StageRefused(f"{ident}: {holder} took it over from this session; its stage stands")
            place = status_store.place(root)
            sess = status_store.session()
            branch = args.branch
            worktree = clean_worktree(args.worktree)
            owner = None
            assignment = None
            continuing = False
            if canonical in WORK_STAGES:
                branch, worktree, owner, assignment, continuing = resolve_work_fields(root, row, canonical, args, place, sess)
                place.update(branch=branch, worktree=worktree, name=owner, pickup=assignment)
                if continuing:
                    place["continuing"] = True
            if row.get("assignment") and (canonical == "none" or (assignment and not continuing)):
                place.update(relinquish=row["assignment"], assigned_branch=row.get("branch"))
            basis = git_out(root, "rev-parse", "--verify", records.REF + ":" + row["path"])
            if basis.returncode == 0:
                place["basis"] = basis.stdout.strip()
            set_stage(root, row, canonical, branch, args.note, worktree=worktree, owner=owner,
                      assignment=assignment, clear_owner=(canonical == "none" and args.command == "release"))
            status_store.append("stage", {**place, "ticket": ident, "stage": canonical}, root=root)
            print(f"{ident}: stage {canonical}" + (f" ({owner}, {worktree}, {branch})" if assignment else ""))
        except StageRefused as error:
            refused.append(str(error))
    return refused


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("list", "show", "find", "new", "route", "set", "stage", "pickup",
                                             "handover", "release", "close", "rename", "supersede", "note", "block",
                                             "unblock", "assign", "rebuild", "check"))
    parser.add_argument("id", nargs="?", help="a task ID (show, set) or the text to find")
    parser.add_argument("value", nargs="?", help="set: the new status; note: the note text")
    parser.add_argument("more", nargs="*", help="stage/pickup/handover/release: further IDs, then stage for `stage`")
    parser.add_argument("--branch", help="stage/pickup/handover: name or name@sha of the branch carrying the work")
    parser.add_argument("--worktree", help="stage/pickup/handover: worktree folder basename")
    parser.add_argument("--session", help="stage/pickup/handover: session ID overriding environment")
    parser.add_argument("--name", help="stage/pickup/handover: human-readable session name")
    parser.add_argument("--note", help="stage/pickup/handover: one line, why or what it waits on")
    parser.add_argument("--by", help="supersede: replacement ticket ID")
    parser.add_argument("--heading", help="note: section heading (defaults to Note YYYY-MM-DD)")
    parser.add_argument("--question", help="block: the question for the user (written under `## Question for the user`);"
                                           f" {ASK_USER}: the question the page shows (the stage note)")
    parser.add_argument("--why", help=f"stage ... {ASK_USER} | supersede: reason (names user and day for ask-user; ADR 0294)")
    parser.add_argument("--quote", help="close: the user's exact words, never a session's own opinion")
    parser.add_argument("--day", help="close: the day the user said them, YYYY-MM-DD")
    parser.add_argument("--source", help="close: where the user said them (chat, board event, results file)")
    parser.add_argument("--kind", choices=tuple(ticket_ids.KINDS))
    parser.add_argument("--dry-run", action="store_true", help="rename: show what would change, reserve and write nothing")
    parser.add_argument("--status", choices=sorted(STATUSES))
    parser.add_argument("--priority", choices=("P0", "P1", "P2", "P3"))
    parser.add_argument("--title")
    parser.add_argument("--topic-plan", help="shared docs path containing ## Topic acceptance, or self")
    parser.add_argument("--fast", help="focused regression check")
    parser.add_argument("--deep", help="thorough check, or why one is unnecessary")
    parser.add_argument("--verify", action="append", default=[], metavar="METHOD=RESULT",
                        help="new or route ID: repeat for combined verification, " + ", ".join(routes.METHODS))
    parser.add_argument("--request", action="append", default=[], metavar="ID",
                        help="new or set: add the player request (32 hex digits) or the ticket this one comes from")
    parser.add_argument("--drop-request", action="append", default=[], metavar="ID",
                        help="set, with --note=WHY: this request or ticket is not where this one comes from (only quoted, or"
                             " linked by mistake); names the camera it gives up")
    parser.add_argument("--worker-size", help="new, route or set: estimated worker size (small, medium, large)")
    parser.add_argument("--track", help="assign: the track that owns the ticket")
    parser.add_argument("--clear", action="store_true", help="assign: remove the track field")
    parser.add_argument("--strict", action="store_true", help="check: every record, not only those edited by hand and not published")
    args = parser.parse_args()
    if args.dry_run and args.command != "rename":
        parser.error("--dry-run requires rename")
    if args.command == "rename":
        import ticket_rename
        ticket_rename.run(parser, args, ROOT)
    elif args.command in WRITERS:
        what = " ".join(w for w in (args.command, args.id, args.value, *args.more) if w)
        output = io.StringIO()
        with records.write(f"task_index.py {what}"[:200], ROOT), contextlib.redirect_stdout(output):
            failure = run(parser, args, load())
        sys.stdout.write(output.getvalue())
        if failure:
            parser.exit(1, failure)
    else:
        records.fresh(ROOT)
        run(parser, args, load())


def own_requests(given: list[str], rows: list[dict], ident: str = "", shortest: int = 32) -> list[str]:
    wanted = list(dict.fromkeys(part for item in given for part in re.split(r"[,\s]+", item) if part))
    held = by_id(rows)
    wrong = [i for i in wanted if not re.fullmatch(rf"[0-9a-f]{{{shortest},32}}", i) and i not in held]
    if wrong:
        raise ValueError(f"name a request by its {shortest} to 32 hex digits or a ticket that exists, not {', '.join(wrong)}")
    if ident and ident in wanted:
        raise ValueError(f"{ident} cannot come from itself")
    return wanted


def link_requests(root: Path, row: dict, given: list[str], drop: list[str], note: str, rows: list[dict]) -> str:
    """Add links to the ticket's requests; `drop` takes one away or sets a quoted one aside, and names the camera it held."""
    import request_cameras
    added, dropped = own_requests(given, rows, row["id"]), own_requests(drop, rows, shortest=8)
    if dropped and not note.strip():
        raise ValueError("--drop-request needs --note=WHY")
    if both := set(added) & set(dropped):
        raise ValueError(f"both linked and dropped: {', '.join(sorted(both))}")
    links = [i for i in dict.fromkeys([*(row.get("requests") or []), *added]) if not any(request_cameras.same(i, d) for d in dropped)]
    aside = [i for i in dict.fromkeys([*(row.get("dropped_requests") or []), *dropped]) if not any(request_cameras.same(i, a) for a in added)]
    set_field(root, row, "requests", links)
    if aside or row.get("dropped_requests"):
        set_field(root, row, "dropped_requests", aside)
    said = [f"requests {', '.join(links) or 'none'}"]
    for name in dropped:
        held = request_cameras.of_name(root, name, set())
        what = [f"camera in room {c.room or 'unknown'} at {c.pose or 'an unknown pose'}" for c in held.cameras]
        what += ["requests of its own that are not settled there"] if held.unclear else []
        said.append(f"dropped {name}, which held {'; '.join(what) or 'no camera'}")
    if note.strip():
        append_note(root, row, f"{note} ({'. '.join(said)})", f"Request link {time.strftime('%Y-%m-%d')}")
    return ". ".join(said)


WRITERS = ("new", "route", "set", "stage", "pickup", "handover", "release", "close", "supersede", "note", "block", "unblock", "assign")


MANY = ("stage", "pickup", "handover", "release", "close", "assign")


def current_ids(args: argparse.Namespace, rows: list[dict]) -> None:
    """Put today's id for every former one the command names as a ticket."""
    held = by_id(rows)

    def now(word: str | None) -> str | None:
        if word and (ident := held.current(word)) != word:
            print(f"{word} is {ident} now", file=sys.stderr)
            return ident
        return word
    if args.command not in ("find", "list", "new"):
        args.id, args.by = now(args.id), now(args.by)
    if args.command in MANY:
        args.value, args.more = now(args.value), [now(word) for word in args.more]


def run(parser: argparse.ArgumentParser, args: argparse.Namespace, rows: list[dict]) -> str | None:
    current_ids(args, rows)
    tracked = track_map_for(ROOT, rows)
    try:
        plan = routes.parse(args.verify)
    except ValueError as error:
        parser.error(str(error))
    if args.verify and args.command not in ("new", "route"):
        parser.error("--verify requires new or route")
    refinement = {"verification": plan}
    if args.worker_size is not None:
        import agent_types
        if args.command not in ("new", "route", "set") or args.worker_size not in agent_types.windows():
            parser.error("--worker-size requires new, route or set and a valid worker size")
        refinement["worker_size"] = args.worker_size
    for key, value in (("topic_plan", args.topic_plan), ("fast_check", args.fast), ("deep_check", args.deep)):
        if value:
            if "---" in value or "\n" in value:
                parser.error(f"invalid {key}")
            refinement[key] = value.strip()
    if args.request or args.drop_request:
        if args.command not in ("new", "set") or (args.command == "set" and (args.value or args.priority or args.worker_size)):
            parser.error("--request requires new, or set ID with no other change; --drop-request requires set ID")
        if args.drop_request and (args.command == "new" or not (args.note or "").strip()):
            parser.error("--drop-request requires set ID and --note=WHY")
    if args.command == "new" and args.request:
        try:
            refinement["requests"] = own_requests(args.request, rows)
        except ValueError as error:
            parser.error(str(error))
    if args.command == "set" and (args.request or args.drop_request):
        row = next((r for r in rows if r["id"] == args.id), None)
        if not row or row["status"] in FINAL:
            parser.error("set ID --request=ID requires one active ticket")
        try:
            print(f"{args.id}: {link_requests(ROOT, row, args.request, args.drop_request, args.note or '', rows)}")
        except ValueError as error:
            parser.error(str(error))
    elif args.command == "route":
        row = next((r for r in rows if r["id"] == args.id), None)
        if not row or not plan or row["status"] in FINAL or row.get("stage") in LANDED_STAGES:
            parser.error("route ID --verify METHOD=RESULT requires an active ticket before landing")
        issue = routes.readiness(ROOT, {**row, **refinement}, (ROOT / row["path"]).read_text())
        if issue:
            parser.error(issue)
        for key, value in refinement.items():
            set_field(ROOT, row, key, value)
        print(f"{row['id']}: {', '.join(plan)}")
    elif args.command == "new":
        if not args.kind or not args.title or not args.title.strip() or "\n" in args.title:
            parser.error("new requires --kind and a single-line --title")
        prefix, directory = ticket_ids.KINDS[args.kind].prefix, ticket_ids.KINDS[args.kind].folder
        try:
            ident = f"{prefix}.{reserve(prefix, rows, ROOT)}"
        except Offline as error:
            parser.exit(1, f"Cannot reserve a {prefix} number through origin ({error}); retry online.\n")
        metadata = {"id": ident, "kind": args.kind, "status": "open",
                    "priority": args.priority or ("P1" if args.kind == "mapedit" else "P2"),
                    "area": "geometry/presentation" if args.kind == "mapedit" else args.kind,
                    "renamed_from": [], "owner": "unassigned"}
        metadata.update(refinement)
        front = "---\n" + "".join(f"{k}: {encoded(v)}\n" for k, v in metadata.items()) + "---\n\n"
        template = ROOT / "tools/ticket_templates" / ("MAPEDIT-TEMPLATE.md" if args.kind == "mapedit" else "TEMPLATE.md")
        body = template.read_text().split("\n", 1)[1]
        if args.kind != "mapedit":
            body = "## Goal and scope" + body.split("## Goal and scope", 1)[1]
        path = BACKLOG / directory / f"{ident}.md"
        path.parent.mkdir(exist_ok=True)
        with path.open("x") as file:
            file.write(front + f"# {ident} — {args.title.strip()}\n" + body)
        if args.request and args.note:
            append_note(ROOT, {"path": path.relative_to(ROOT).as_posix()}, args.note, f"Request link {time.strftime('%Y-%m-%d')}")
        status_store.append("ticket", {"ticket": ident, "title": args.title.strip()}, root=ROOT)
        print(path.relative_to(ROOT))
    elif args.command == "set" and args.worker_size:
        row = next((r for r in rows if r["id"] == args.id), None)
        if not row or row["status"] in FINAL or args.value or args.priority:
            parser.error("set ID --worker-size=SIZE requires one active ticket and no other change")
        set_field(ROOT, row, "worker_size", args.worker_size)
        print(f"{args.id}: {args.worker_size}")
    elif args.command == "set" and args.priority and args.value is None:
        matched = [r for r in rows if r["id"] == args.id]
        if len(matched) != 1:
            parser.error("set ID --priority=PN: one existing ID")
        set_priority(ROOT, matched[0], args.priority)
        print(f"{args.id}: {args.priority}")
    elif args.command == "assign":
        held = by_id(rows)
        ids = [w for w in (args.id, args.value, *args.more) if w]
        if not ids or any(i not in held for i in ids) or bool(args.track) == bool(args.clear):
            parser.error("assign ID [ID...] --track=NAME | --clear: existing IDs and one of --track or --clear")
        if args.clear:
            for ident in ids:
                if "track" in held[ident]:
                    unset_field(ROOT, held[ident], "track")
                print(f"{ident}: track cleared")
        else:
            label = clean_track(args.track)
            if not label:
                parser.error("assign --track needs a track name, not empty or unassigned")
            for ident in ids:
                set_field(ROOT, held[ident], "track", label)
                print(f"{ident}: track {label}")
    elif args.command == "set":
        matched = [r for r in rows if r["id"] == args.id]
        if args.value == ASSIGNED:
            parser.error("assigned is derived from a track assignment; use assign ID --track=NAME")
        if len(matched) != 1 or args.value not in STORED_STATUSES:
            parser.error("set ID STATUS: one existing ID and one of " + ", ".join(sorted(STORED_STATUSES)))
        try:
            set_status(ROOT, matched[0], args.value)
        except StageRefused as error:
            parser.exit(1, f"refused: {error}\n")
        status_store.append("status", {**status_store.place(ROOT), "ticket": args.id, "status": args.value}, root=ROOT)
        print(f"{args.id}: {args.value}")
    elif args.command in ("block", "unblock"):
        matched = [r for r in rows if r["id"] == args.id]
        if len(matched) != 1 or (args.command == "block" and not (args.question or "").strip()):
            parser.error("block ID --question=TEXT | unblock ID: one existing ID")
        if args.command == "block":
            block(ROOT, matched[0], args.question)
        else:
            unblock(ROOT, matched[0])
        print(f"{args.id}: {'blocked on the user' if args.command == 'block' else 'unblocked'}")
    elif args.command in ("pickup", "handover", "release"):
        ids = [w for w in (args.id, args.value, *args.more) if w]
        held = by_id(rows)
        if not ids or any(i not in held for i in ids):
            parser.error(f"{args.command} ID [ID...]: one or more existing IDs")
        target = {"pickup": "in-progress", "handover": "handed-over", "release": "none"}[args.command]
        refused = apply_stage_cli(ROOT, rows, ids, target, args)
        if refused:
            return "refused:\n" + "\n".join(refused) + "\n"
    elif args.command == "close":
        ids = [w for w in (args.id, args.value, *args.more) if w]
        held = by_id(rows)
        if not ids or any(i not in held for i in ids):
            parser.error("close ID [ID...] --quote=WORDS --day=YYYY-MM-DD --source=WHERE: existing IDs")
        refused = []
        for ident in ids:
            try:
                close_by_user(ROOT, held[ident], args.quote, args.day, args.source)
            except StageRefused as error:
                refused.append(str(error))
                continue
            status_store.append("status", {**status_store.place(ROOT), "ticket": ident, "status": "done"}, root=ROOT)
            print(f"{ident}: done by the user's word of {args.day}")
        if refused:
            return "refused:\n" + "\n".join(refused) + "\n"
    elif args.command == "supersede":
        held = by_id(rows)
        if args.id not in held or args.by not in held or args.id == args.by or not (args.why or "").strip():
            parser.error("supersede ID --by=OTHER --why=TEXT: two distinct existing IDs and a reason")
        supersede(ROOT, held[args.id], args.by, args.why, time.strftime("%Y-%m-%d"))
        status_store.append("status", {**status_store.place(ROOT), "ticket": args.id, "status": "superseded"}, root=ROOT)
        print(f"{args.id}: superseded by {args.by}")
    elif args.command == "note":
        held = by_id(rows)
        text = " ".join(w for w in (args.value, *args.more) if w)
        if args.id not in held or not text.strip():
            parser.error("note ID [--heading=TITLE] TEXT: one existing ID and note text")
        heading = (args.heading or f"Note {time.strftime('%Y-%m-%d')}").strip()
        append_note(ROOT, held[args.id], text, heading)
        print(f"{args.id}: noted under ## {heading}")
    elif args.command == "stage":
        words = [w for w in (args.id, args.value, *args.more) if w]
        ids, stage = words[:-1], (words[-1] if words else "")
        held = by_id(rows)
        known = stage in ("none", ASK_USER) or stage in STAGES or stage in STAGE_ALIASES
        if not ids or not known or any(i not in held for i in ids):
            parser.error("stage ID [ID...] VALUE: existing IDs, then one of " + ", ".join(STAGES) + ", none or "
                         f"{ASK_USER} --why=TEXT [--question=TEXT]")
        if stage == ASK_USER and (args.note or args.branch):
            parser.error(f"{ASK_USER} takes --why and --question, not --note or --branch")
        refused = apply_stage_cli(ROOT, rows, ids, stage, args)
        if refused:
            return "refused (FIX.791: a stage moves only on evidence a tool wrote):\n" + "\n".join(refused) + "\n"
    elif args.command == "find":
        if not args.id:
            parser.error("find requires the text to look for")
        for row in find(rows, args.id):
            print(f"{row['id']}\t{row['status']}\t{row['path']}")
    elif args.command == "show":
        matched = [r for r in rows if r["id"] == args.id]
        if len(matched) != 1:
            parser.error("name one existing canonical ID; reused legacy IDs have explicit suffixes")
        print((ROOT / matched[0]["path"]).read_text())
    elif args.command == "rebuild":
        write_indexes(rows, ROOT)
        print(f"Task indexes rebuilt: {len(rows)} records")
    elif args.command == "check":
        edited = changed_records(ROOT)
        changed = None if args.strict else edited
        found = problems(rows, ROOT) + missing_routes(ROOT, rows, edited)
        broken = [(p, w) for p, w in found if changed is None or p in changed]
        moved = None if changed is None else stage_moved(ROOT, changed)
        evidence = evidence_problems(rows, ROOT)
        found += evidence
        broken += [(p, w) for p, w in evidence if moved is None or p in moved]
        strange: dict[str, str] = {}
        load(ROOT, strange)
        broken += [(p, f"{ident} is of a kind this checkout does not know") for ident, p in strange.items() if p in (edited or ())]
        old = len(found) - len(broken)
        message = "".join(f"{path}: {what}\n" for path, what in broken)
        if message:
            parser.exit(1, message)
        print(f"Records checked: {len(rows)} records" +
              (f"; {old} older rule violations in records not edited here (check --strict lists them)" if old else "") +
              (f"; {ticket_ids.left_out(list(strange))}" if strange else ""))
    else:
        if args.kind is None and args.status is None and args.priority is None and args.title is None:
            print(compact_list(rows, tracked=tracked))
            return
        for row in rows:
            if matches(row, args, tracked):
                print(f"{row['id']}\t{category(row, tracked)}\t{row['priority']}\t{row['path']}")


if __name__ == "__main__":
    main()
