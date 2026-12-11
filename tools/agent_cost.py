#!/usr/bin/env python3
"""What the agents' sessions cost, read from Claude Code's transcripts (agent-efficiency plan E, FEAT.94).

    python3 tools/agent_cost.py                       # this checkout's project, sessions active in the last 24 h, with their workers
    python3 tools/agent_cost.py --glob='*mume*' --since=6h
    python3 tools/agent_cost.py --session=ID          # one session and its workers
    python3 tools/agent_cost.py FILE.jsonl ...        # given transcripts
    python3 tools/agent_cost.py --json
    python3 tools/agent_cost.py --reads [--since=2026-10-24] [--summary] [--order]   # what workers read before their first edit (AGT.10)

Each transcript (~/.claude/projects/<project>/<session>.jsonl, its workers in <session>/subagents/agent-*.jsonl) is read for the
`usage` of its model requests (one per message id; a message split into several events counts once):
- context: the prompt of the last request (input + cache read + cache write), the most it reached, and the compactions;
- turns: requests made; cache read and cache write tokens (the write split by its lifetime, 5 minutes or 1 hour), output;
- rebuilds: requests after a pause longer than the cache's lifetime that wrote most of the prompt again (the plan's "61 of 62
  worker turns after a pause rebuilt the whole cache"), and the tokens they wrote;
- units: a cost in input-token units (input 1, cache read 0.1, cache write 1.25 for 5 minutes and 2 for 1 hour, output 5): for
  comparing sessions, not a price.
--reads reads the tool calls instead of the usage: per transcript the step of the first task edit (Edit/Write outside scratch, /tmp and
memory; 'none' when there is none), the requests and context growth up to it, the result tokens (characters / 4) by category up to it
(entry chain, task folder, backlog, docs, code by the file's size band today, search), the files visited again, and over all of them the
read-cost order of the code files (see read_cost_order). With no transcript in this working directory's project it reads every project
folder of a mume checkout and prints which. --summary appends one line per transcript to <knowledge>/agent-cost/<machine>.tsv. Only file
paths and counts are read from a transcript, never its text.
A session whose context now passes --warn-at (250k) is flagged WARN: keep it for its problem only, or start a fresh one.
"""
from __future__ import annotations

import argparse
import collections
import datetime
import fnmatch
import json
import os
import re
import socket
import subprocess
import sys

WARN_AT = 250_000
PAUSE_5M, PAUSE_1H = 300, 3600
REBUILD_SHARE = 0.5          # a request that wrote at least this share of its prompt to the cache rebuilt it
UNITS = {"input": 1.0, "cache_read": 0.1, "write_5m": 1.25, "write_1h": 2.0, "output": 5.0}


def projects_root():
    return os.environ.get("CLAUDE_PROJECTS") or os.path.join(os.path.expanduser("~"), ".claude", "projects")


def project_slug(path):
    """Claude Code's folder name for a working directory: every character but letters, digits and '-' made '-'."""
    return "".join(c if c.isalnum() or c == "-" else "-" for c in os.path.abspath(path))


def parse_time(text):
    if not text:
        return None
    try:
        return datetime.datetime.fromisoformat(text.replace("Z", "+00:00")).timestamp()
    except ValueError:
        return None


def parse_since(text):
    """'24h', '90m', '2d', a number of hours or a date (2026-10-24) -> seconds back from now."""
    text = str(text).strip()
    if re.fullmatch(r"\d{4}-\d{2}-\d{2}", text):
        return max(0.0, datetime.datetime.now().timestamp() - datetime.datetime.fromisoformat(text).timestamp())
    unit = {"m": 60, "h": 3600, "d": 86400}.get(text[-1:])
    return float(text[:-1]) * unit if unit else float(text) * 3600


def read_transcript(path):
    """The requests (time, usage, model) and names of one transcript."""
    requests, seen, names, compactions = [], {}, {}, 0
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            try:
                event = json.loads(line)
            except ValueError:
                continue
            kind = event.get("type")
            if kind == "custom-title":
                names["title"] = event.get("customTitle")
            elif kind == "agent-name":
                names["name"] = event.get("agentName")
            elif kind == "system" and event.get("subtype") == "compact_boundary":
                compactions += 1
            if kind != "assistant":
                continue
            message = event.get("message") or {}
            usage = message.get("usage")
            if not usage:
                continue
            key = message.get("id") or event.get("requestId") or event.get("uuid")
            if key in seen:
                continue                     # one request's content blocks, each its own event with the same usage
            seen[key] = True
            creation = usage.get("cache_creation") or {}
            write = usage.get("cache_creation_input_tokens") or 0
            write_1h = creation.get("ephemeral_1h_input_tokens") or 0
            write_5m = creation.get("ephemeral_5m_input_tokens")
            if write_5m is None:
                write_5m = max(0, write - write_1h)
            requests.append({"at": parse_time(event.get("timestamp")), "model": message.get("model"),
                             "input": usage.get("input_tokens") or 0, "cache_read": usage.get("cache_read_input_tokens") or 0,
                             "write": write, "write_5m": write_5m, "write_1h": write_1h, "output": usage.get("output_tokens") or 0})
    return requests, names, compactions


def summarize(path, warn_at=WARN_AT, kind="session", label=None):
    requests, names, compactions = read_transcript(path)
    row = {"path": path, "kind": kind, "id": os.path.splitext(os.path.basename(path))[0], "label": label or names.get("name") or names.get("title"),
           "turns": len(requests), "context": 0, "peak_context": 0, "compactions": compactions, "input": 0, "cache_read": 0, "cache_write": 0,
           "write_5m": 0, "write_1h": 0, "output": 0, "rebuilds": 0, "rebuild_tokens": 0, "first": None, "last": None, "model": None}
    previous = None
    for request in requests:
        prompt = request["input"] + request["cache_read"] + request["write"]
        row["peak_context"] = max(row["peak_context"], prompt)
        row["context"] = prompt
        for key in ("input", "cache_read", "write_5m", "write_1h", "output"):
            row[key] += request[key]
        row["cache_write"] += request["write"]
        row["model"] = request["model"] or row["model"]
        if previous is not None and request["at"] is not None and previous["at"] is not None:
            gap = request["at"] - previous["at"]
            lifetime = PAUSE_1H if request["write_1h"] > request["write_5m"] else PAUSE_5M
            if gap > lifetime and prompt and request["write"] >= REBUILD_SHARE * prompt:
                row["rebuilds"] += 1
                row["rebuild_tokens"] += request["write"]
        previous = request
    times = [r["at"] for r in requests if r["at"] is not None]
    row["first"], row["last"] = (min(times), max(times)) if times else (None, None)
    row["units"] = round(sum(row[key] * UNITS[key] for key in UNITS))
    row["warn"] = row["context"] > warn_at
    return row


def workers_of(session_path):
    folder = os.path.join(os.path.splitext(session_path)[0], "subagents")
    if not os.path.isdir(folder):
        return []
    found = []
    for name in sorted(os.listdir(folder)):
        if not name.endswith(".jsonl"):
            continue
        meta = {}
        meta_path = os.path.join(folder, name[:-len(".jsonl")] + ".meta.json")
        if os.path.exists(meta_path):
            try:
                with open(meta_path) as handle:
                    meta = json.load(handle)
            except ValueError:
                meta = {}
        label = " ".join(part for part in (meta.get("agentType"), meta.get("description") and "(%s)" % meta["description"]) if part) or None
        found.append((os.path.join(folder, name), label))
    return found


def collect(args):
    """The transcripts to read: [(path, kind, label, parent id)]."""
    sessions = []
    if args.paths:
        for path in args.paths:
            if os.path.isdir(path):
                sessions.extend(os.path.join(path, n) for n in sorted(os.listdir(path)) if n.endswith(".jsonl"))
            else:
                sessions.append(path)
    else:
        root = projects_root()
        if args.glob:
            folders = [os.path.join(root, n) for n in sorted(os.listdir(root)) if fnmatch.fnmatch(n, args.glob)] if os.path.isdir(root) else []
        else:
            folders = [os.path.join(root, project_slug(os.getcwd()))]
        for folder in folders:
            if os.path.isdir(folder):
                sessions.extend(os.path.join(folder, n) for n in sorted(os.listdir(folder)) if n.endswith(".jsonl"))
    if args.session:
        sessions = [p for p in sessions if os.path.basename(p).startswith(args.session)]
    elif args.since and not args.paths:
        cutoff = datetime.datetime.now().timestamp() - parse_since(args.since)
        sessions = [p for p in sessions if os.path.getmtime(p) >= cutoff or any(os.path.getmtime(w) >= cutoff for w, _ in workers_of(p))]
    picked = []
    for path in sessions:
        sid = os.path.splitext(os.path.basename(path))[0]
        picked.append((path, "session", None, None))
        if not args.no_workers:
            picked.extend((w, "worker", label, sid) for w, label in workers_of(path))
    return picked


def ordered(rows):
    """Sessions by their last request, newest first, each followed by its workers (by their last request)."""
    sessions = sorted((r for r in rows if r["kind"] == "session"), key=lambda r: -(r["last"] or 0))
    out, placed = [], set()
    for session in sessions:
        out.append(session)
        for worker in sorted((r for r in rows if r.get("parent") == session["id"]), key=lambda r: -(r["last"] or 0)):
            out.append(worker)
            placed.add(worker["path"])
    out.extend(r for r in rows if r["kind"] != "session" and r["path"] not in placed)
    return out


def fmt_k(value):
    return "%.1fM" % (value / 1e6) if value >= 1e6 else "%dk" % round(value / 1e3)


def fmt_time(at):
    return datetime.datetime.fromtimestamp(at).strftime("%m-%d %H:%M") if at else "-"


def table(rows, warn_at):
    lines = ["%-4s %-40s %8s %8s %6s %8s %8s %6s %8s %11s  %s" % ("warn", "session / worker", "context", "peak", "turns", "c.read",
                                                                  "c.write", "rebld", "units", "last", "model")]
    for row in rows:
        name = (row["label"] or row["id"])[:38]
        if row["kind"] == "worker":
            name = "  " + name[:36]
        lines.append("%-4s %-40s %8s %8s %6d %8s %8s %6s %8s %11s  %s" % (
            "WARN" if row["warn"] else "", name, fmt_k(row["context"]), fmt_k(row["peak_context"]), row["turns"], fmt_k(row["cache_read"]),
            fmt_k(row["cache_write"]), "%d" % row["rebuilds"] if row["rebuilds"] else "", fmt_k(row["units"]), fmt_time(row["last"]),
            (row["model"] or "-").replace("claude-", "")))
    total = {k: sum(r[k] for r in rows) for k in ("turns", "cache_read", "cache_write", "rebuilds", "rebuild_tokens", "units")}
    lines.append("%d transcripts: %d turns, cache read %s, write %s (rebuilds after pauses %d, %s written), %s units; %d over %s context" % (
        len(rows), total["turns"], fmt_k(total["cache_read"]), fmt_k(total["cache_write"]), total["rebuilds"], fmt_k(total["rebuild_tokens"]),
        fmt_k(total["units"]), sum(1 for r in rows if r["warn"]), fmt_k(warn_at)))
    return "\n".join(lines)


# ---- --reads (AGT.10): what a worker reads before its first edit, and which files cost the most to find ----------------------------
# Tokens here are tool-result characters / 4 and a file's size is its line count today (the repository the tool runs in), not at the
# commit of the read: the ranking (code far above prose, a few big files far above the rest) survives both errors.
EDIT_TOOLS = ("Edit", "Write", "MultiEdit", "NotebookEdit")
NOT_TASK_EDIT = ("/tmp/", "/scratch", "scratchpad", "/.claude/projects/", "/memory/", "/storage/tmp/")   # a scratch or memory write is no task edit
CODE_EXT = (".gd", ".py", ".sh", ".cpp", ".h", ".c", ".gdshader", ".gdshaderinc", ".js", ".html", ".css")
BANDS = (("code<300", 0), ("code300-999", 300), ("code1000+", 1000))
CATEGORIES = ("entry", "task", "backlog", "docs") + tuple(b for b, _ in BANDS) + ("code?", "search", "other")
SHELL_READ = re.compile(r"\b(?:cat|sed|head|tail|nl|less|awk)\b[^|;&]*?\s([\w./~-]+\.(?:gd|py|sh|md|cpp|h|gdshader))\b")
SEARCH = re.compile(r"(?:^|[|;&(]\s*|\s)(?:grep|egrep|rg|ag|find|fd|locate)\s")
ENTRY_FILES = ("AGENTS.md", "CLAUDE.md", "CONTEXT.md")
ENTRY_PREFIXES = ("docs/agent-workflow.md", "docs/agents/", "docs/manual/", "docs/project-index.md", "docs/README.md")
REPO_PREFIX = re.compile(r"^.*?/(?:indemma|mume3d)/(?:\.claude/worktrees/[^/]+/)?")  # rename_repos: keep (the old folder too)
WORKTREE_PREFIX = re.compile(r"^.*?/\.claude/worktrees/[^/]+/")


def repo_relative(path):
    """A transcript's absolute file path as a path inside the Indemma checkout (any worktree), or the path unchanged."""
    for prefix in (REPO_PREFIX, WORKTREE_PREFIX):
        if prefix.match(path):
            return prefix.sub("", path, count=1)
    return path


def repo_root(start=None):
    try:
        out = subprocess.check_output(["git", "rev-parse", "--show-toplevel"], cwd=start or os.getcwd(), stderr=subprocess.DEVNULL)
        return out.decode().strip()
    except (OSError, subprocess.CalledProcessError):
        return os.path.abspath(start or os.getcwd())


class LineCounts:
    """Lines of a repo-relative file today: from the working tree, else from HEAD; None when neither has it."""

    def __init__(self, root):
        self.root, self.cache = root, {}

    def __call__(self, rel):
        if rel not in self.cache:
            count = None
            full = os.path.join(self.root, rel)
            try:
                if os.path.isfile(full):
                    with open(full, "rb") as handle:
                        count = handle.read().count(b"\n")
                else:
                    out = subprocess.check_output(["git", "show", "HEAD:" + rel], cwd=self.root, stderr=subprocess.DEVNULL)
                    count = out.count(b"\n")
            except (OSError, subprocess.CalledProcessError):
                count = None
            self.cache[rel] = count
        return self.cache[rel]


def band_of(lines):
    if lines is None:
        return "code?"
    return [name for name, low in BANDS if lines >= low][-1]


def result_chars(content):
    if isinstance(content, str):
        return len(content)
    if isinstance(content, list):
        return sum(len(b.get("text") or "") for b in content if isinstance(b, dict) and b.get("type") == "text")
    return 0


def categorize(name, tool_input, lines_of):
    """(category, repo-relative file or None) of one tool call."""
    command = (tool_input.get("command") or "") if name == "Bash" else ""
    shell_read = None if (name != "Bash" or SEARCH.search(" " + command + " ")) else SHELL_READ.search(command)
    if name == "Read" or shell_read:       # a `cat`/`sed -n`/`head` of a file in a shell counts as a read of it
        rel = repo_relative(tool_input.get("file_path") or "" if name == "Read" else shell_read.group(1))
        if os.path.basename(rel) in ENTRY_FILES or rel.startswith(ENTRY_PREFIXES):
            return "entry", rel
        if rel.startswith("docs/tasks/"):
            return "task", rel
        if os.path.basename(rel) in ("TODO.md", "CHANGELOG.md") or os.path.basename(rel).upper().startswith("BACKLOG") or rel.startswith("docs/backlog"):
            return "backlog", rel
        if rel.endswith(".md"):
            return "docs", rel
        if rel.endswith(CODE_EXT):
            return band_of(lines_of(rel)), rel
        return "other", rel
    if name in ("Grep", "Glob"):
        return "search", None
    if name == "Bash" and SEARCH.search(" " + (tool_input.get("command") or "") + " "):
        return "search", None
    return "other", None


def is_task_edit(name, tool_input):
    if name not in EDIT_TOOLS:
        return False
    path = tool_input.get("file_path") or tool_input.get("notebook_path") or ""
    return bool(path) and not any(mark in path for mark in NOT_TASK_EDIT)


def reads_of(path, lines_of, kind="session", label=None):
    """One transcript's steps, requests and context growth up to its first task edit, result tokens by category up to it, and every file read.

    Nothing of the transcript's text is kept: only tool names, file paths and result lengths.
    """
    calls = {}            # tool_use id -> (step, category, file)
    results = []          # (step, category, chars)
    visits = collections.Counter()
    visit_chars = collections.Counter()
    prompts, seen, step = [], set(), 0
    edit = None           # (step, requests so far, prompt then)
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            if '"tool_use"' not in line and '"tool_result"' not in line and '"usage"' not in line:
                continue
            try:
                event = json.loads(line)
            except ValueError:
                continue
            message = event.get("message") or {}
            kind_of = event.get("type")
            if kind_of == "assistant":
                usage = message.get("usage")
                key = message.get("id") or event.get("requestId") or event.get("uuid")
                if usage and key not in seen:
                    seen.add(key)
                    prompts.append((usage.get("input_tokens") or 0) + (usage.get("cache_read_input_tokens") or 0)
                                   + (usage.get("cache_creation_input_tokens") or 0))
                for block in message.get("content") or []:
                    if not isinstance(block, dict) or block.get("type") != "tool_use" or block.get("id") in calls:
                        continue
                    step += 1
                    tool_input = block.get("input") or {}
                    category, rel = categorize(block.get("name"), tool_input, lines_of)
                    calls[block["id"]] = (step, category, rel)
                    if rel:
                        visits[rel] += 1
                    if edit is None and is_task_edit(block.get("name"), tool_input):
                        edit = (step, len(prompts), prompts[-1] if prompts else 0)
            elif kind_of == "user" and isinstance(message.get("content"), list):
                for block in message["content"]:
                    if isinstance(block, dict) and block.get("type") == "tool_result" and block.get("tool_use_id") in calls:
                        number, category, rel = calls[block["tool_use_id"]]
                        chars = result_chars(block.get("content"))
                        results.append((number, category, chars))
                        if rel:
                            visit_chars[rel] += chars
    limit = edit[0] if edit else step + 1
    chars_by = collections.Counter()
    for number, category, chars in results:
        if number < limit:
            chars_by[category] += chars
    tokens = {c: chars_by[c] // 4 for c in CATEGORIES}
    names = read_transcript_names(path)
    return {"path": path, "kind": kind, "id": os.path.splitext(os.path.basename(path))[0], "label": label or names,
            "steps": step, "first_edit": edit[0] if edit else None,
            "requests": edit[1] if edit else len(prompts),
            "growth": (edit[2] - prompts[0]) if edit and prompts else ((prompts[-1] - prompts[0]) if prompts else 0),
            "tokens": tokens, "total": sum(tokens.values()),
            "visits": dict(visits), "visit_tokens": {k: v // 4 for k, v in visit_chars.items()},
            "repeats": sum(v - 1 for v in visits.values()),
            "repeat_top": sorted(((p, v - 1) for p, v in visits.items() if v > 1), key=lambda x: (-x[1], x[0]))[:10]}


def read_transcript_names(path):
    """The session's title or agent name (a label, not transcript text beyond it); cheap: only the lines that name it."""
    found = None
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            if '"agent-name"' in line or '"custom-title"' in line:
                try:
                    event = json.loads(line)
                except ValueError:
                    continue
                found = event.get("agentName") or event.get("customTitle") or found
    return found


def read_cost_order(rows, lines_of, min_lines=0):
    """Files ordered by what reading them cost: [{path, lines, workers, reads, repeats, tokens}], most tokens first.

    The one ordering AGT.8's size ratchet and ARCH.22's splits follow: tokens of tool results over every Read of the file in `rows`
    (the dicts reads_of returns), so a big file read in pieces by many workers comes first.
    """
    agg = {}
    for row in rows:
        for rel, count in row["visits"].items():
            entry = agg.setdefault(rel, {"path": rel, "workers": 0, "reads": 0, "repeats": 0, "tokens": 0})
            entry["workers"] += 1
            entry["reads"] += count
            entry["repeats"] += count - 1
            entry["tokens"] += row["visit_tokens"].get(rel, 0)
    out = []
    for entry in agg.values():
        entry["lines"] = lines_of(entry["path"])
        if entry["lines"] is not None and entry["lines"] >= min_lines and entry["path"].endswith(CODE_EXT):
            out.append(entry)
    return sorted(out, key=lambda e: (-e["tokens"], e["path"]))


def reads_folders(args):
    """The project folders --reads reads: the cwd's, and, when it holds no session, every project folder of a mume checkout (printed)."""
    root = projects_root()
    names = sorted(os.listdir(root)) if os.path.isdir(root) else []
    if args.glob:
        return [os.path.join(root, n) for n in names if fnmatch.fnmatch(n, args.glob)], None
    own = os.path.join(root, project_slug(os.getcwd()))
    if os.path.isdir(own) and any(n.endswith(".jsonl") for n in os.listdir(own)):
        return [own], None
    fallback = [os.path.join(root, n) for n in names if "mume" in n and os.path.isdir(os.path.join(root, n))]
    return fallback, "%s holds no session transcript; reading %d project folders matching '*mume*' under %s" % (own, len(fallback), root)


def main_reads(args):
    lines_of = LineCounts(args.repo or repo_root())
    note = None
    if args.paths:
        picks = collect(args)
    else:
        folders, note = reads_folders(args)
        args.paths = []
        sessions = []
        for folder in folders:
            sessions.extend(os.path.join(folder, n) for n in sorted(os.listdir(folder)) if n.endswith(".jsonl"))
        cutoff = datetime.datetime.now().timestamp() - parse_since(args.since)
        picks = []
        for path in sessions:
            sid = os.path.splitext(os.path.basename(path))[0]
            workers = [] if args.no_workers else workers_of(path)
            if os.path.getmtime(path) < cutoff and not any(os.path.getmtime(w) >= cutoff for w, _ in workers):
                continue
            picks.append((path, "session", None, None))
            picks.extend((w, "worker", label, sid) for w, label in workers)
    if note:
        print(note)
    rows = [row for row in (reads_of(p, lines_of, k, label) for p, k, label, _ in picks) if row["steps"]]
    order = read_cost_order(rows, lines_of, args.min_lines)
    editing = [r for r in rows if r["first_edit"]]
    if args.json:
        print(json.dumps({"rows": [{k: v for k, v in r.items() if k not in ("visits", "visit_tokens")} for r in rows], "order": order}, indent=1))
        return 0
    if args.order:
        print("path\tlines\tworkers\treads\trepeat_reads\ttokens")
        for e in order:
            print("%s\t%d\t%d\t%d\t%d\t%d" % (e["path"], e["lines"], e["workers"], e["reads"], e["repeats"], e["tokens"]))
        return 0
    if args.summary:
        added = append_summary(rows, args.summary_dir)
        print("%d lines appended to %s" % (added[0], added[1]))
    print(reads_table(rows, args.top))
    print(reads_totals(rows, editing, order, lines_of, args.top))
    return 0


def reads_table(rows, top):
    shown = sorted(rows, key=lambda r: -r["total"])[:top]
    head = "%-30s %5s %5s %7s" % ("transcript", "edit@", "reqs", "growth") + "".join(" %8s" % c[:8] for c in CATEGORIES)
    lines = ["Before the first task edit (edit@ = its step number, 'none' = no edit; tokens = result chars/4), the %d largest of %d transcripts:" % (len(shown), len(rows)), head]
    for r in shown:
        name = (r["label"] or r["id"])[:28]
        lines.append("%-30s %5s %5d %7s" % (name, r["first_edit"] if r["first_edit"] else "none", r["requests"], fmt_k(r["growth"]))
                     + "".join(" %8s" % fmt_k(r["tokens"][c]) for c in CATEGORIES))
    return "\n".join(lines)


def share(part, whole):
    return "%d%%" % round(100 * part / whole) if whole else "-"


def reads_totals(rows, editing, order, lines_of, top):
    out = []
    tot = collections.Counter()
    for r in editing:
        tot.update(r["tokens"])
    grand = sum(tot.values())
    out.append("\nResult tokens before the first edit, %d editing transcripts of %d, %s in all: " % (len(editing), len(rows), fmt_k(grand))
               + ", ".join("%s %s %s" % (c, fmt_k(tot[c]), share(tot[c], grand)) for c in CATEGORIES if tot[c]))
    out.append("Search (grep/rg/find/Glob) share of those tokens: %s; code share: %s" % (
        share(tot["search"], grand), share(sum(tot[b] for b, _ in BANDS) + tot["code?"], grand)))
    band = {b: [0, 0] for b, _ in BANDS}      # reads, repeat reads (all of every transcript)
    for r in rows:
        for rel, count in r["visits"].items():
            b = band_of(lines_of(rel)) if rel.endswith(CODE_EXT) else None
            if b in band:
                band[b][0] += count
                band[b][1] += count - 1
    out.append("File reads by size band (reads, repeat visits, repeat share): " + "; ".join(
        "%s %d, %d, %s" % (b, v[0], v[1], share(v[1], v[0])) for b, v in band.items()))
    again = collections.Counter()
    for r in rows:
        again.update(dict(r["repeat_top"]))
    out.append("Files visited again most (repeat reads): " + ", ".join("%s %d" % (p, n) for p, n in again.most_common(10)))
    out.append("\nRead-cost order, code files by tokens read (--order prints all; AGT.8's allowlist and ARCH.22 follow it):")
    out.append("%-44s %6s %7s %6s %7s %8s" % ("path", "lines", "workers", "reads", "repeats", "tokens"))
    for e in order[:top]:
        out.append("%-44s %6d %7d %6d %7d %8s" % (e["path"][:44], e["lines"], e["workers"], e["reads"], e["repeats"], fmt_k(e["tokens"])))
    return "\n".join(out)


def sibling_folder(beside, name):
    """<beside>/<name>, else the same checkout under its old name (bake/shared/paths.py sibling_checkout(), without its import)."""
    new, old = os.path.join(beside, name), os.path.join(beside, name.replace("indemma", "mume3d", 1))  # rename_repos: keep
    return old if not os.path.exists(new) and os.path.exists(old) else new


def append_summary(rows, directory=None):
    """One line per transcript (id, kind, date, machine, steps and tokens to the first edit, top three categories) in
    <knowledge>/agent-cost/<machine>.tsv; a transcript already in the file is not added again. Numbers only, no transcript text."""
    machine = os.environ.get("MUME_MACHINE") or socket.gethostname().split(".")[0]
    directory = directory or os.path.join(sibling_folder(os.path.dirname(repo_root()), "indemma-knowledge"), "agent-cost")
    os.makedirs(directory, exist_ok=True)
    path = os.path.join(directory, machine + ".tsv")
    known = set()
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            known = {line.split("\t", 1)[0] for line in handle}
    lines = []
    for r in rows:
        if r["id"] in known:
            continue
        top3 = sorted(((c, t) for c, t in r["tokens"].items() if t), key=lambda x: -x[1])[:3]
        day = datetime.datetime.fromtimestamp(os.path.getmtime(r["path"])).strftime("%Y-%m-%d")
        lines.append("\t".join([r["id"], r["kind"], day, machine, str(r["first_edit"] or "none"), str(r["steps"]), str(r["total"]),
                                " ".join("%s=%d" % x for x in top3)]))
    if lines:
        with open(path, "a", encoding="utf-8") as handle:
            if not known:
                handle.write("id\tkind\tdate\tmachine\tfirst_edit_step\tsteps\ttokens_before_edit\ttop3\n")
            handle.write("\n".join(lines) + "\n")
    return len(lines), path


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("paths", nargs="*", help="transcripts or project folders (default: this working directory's project)")
    parser.add_argument("--glob", default=None, help="project folders under ~/.claude/projects matching this pattern ('*mume*')")
    parser.add_argument("--session", default=None, help="only the session whose id starts with this, and its workers")
    parser.add_argument("--since", default="24h", help="sessions active within this long (24h, 90m, 2d; default 24h)")
    parser.add_argument("--no-workers", action="store_true", help="the sessions only")
    parser.add_argument("--warn-at", type=int, default=WARN_AT, help="flag a context over this many tokens (default %d)" % WARN_AT)
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--reads", action="store_true", help="what workers read before their first edit, and the read-cost order of the code files")
    parser.add_argument("--order", action="store_true", help="with --reads: print the whole read-cost order (path, lines, workers, reads, repeats, tokens) as TSV")
    parser.add_argument("--min-lines", type=int, default=0, help="with --reads: the order lists files of at least this many lines (1000 for the ratchet)")
    parser.add_argument("--top", type=int, default=10, help="with --reads: rows to show (default 10)")
    parser.add_argument("--repo", default=None, help="with --reads: the checkout whose files give the line counts (default: this one)")
    parser.add_argument("--summary", action="store_true", help="with --reads: append one line per transcript to <knowledge>/agent-cost/<machine>.tsv")
    parser.add_argument("--summary-dir", default=None, help="with --summary: the folder (default ../indemma-knowledge/agent-cost)")
    args = parser.parse_args(argv)
    if args.reads:
        return main_reads(args)
    rows = []
    for path, kind, label, parent in collect(args):
        row = summarize(path, args.warn_at, kind, label)
        row["parent"] = parent
        if row["turns"]:
            rows.append(row)
    rows = ordered(rows)
    if args.json:
        print(json.dumps({"warn_at": args.warn_at, "rows": rows}, indent=1))
    elif not rows:
        print("no transcripts with model requests (looked in %s)" % (args.paths or os.path.join(projects_root(), args.glob or project_slug(os.getcwd()))))
    else:
        print(table(rows, args.warn_at))
        for row in rows:
            if row["warn"]:
                print("WARN: %s %s at %s context (over %s): keep it to its problem or start a fresh one" % (
                    row["kind"], row["label"] or row["id"], fmt_k(row["context"]), fmt_k(args.warn_at)), file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
