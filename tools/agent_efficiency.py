"""Measure local Codex usage alongside Indemma delivery outcomes."""
import argparse
import collections
import contextlib
import datetime
import io
import json
import math
import os
import re
import sqlite3
import subprocess
from pathlib import Path

import agent_cost
import records as ledger
import status_store as store
import task_index


def rollouts(home, since):
    databases = sorted(home.glob("state_*.sqlite"), reverse=True)
    if not databases:
        raise FileNotFoundError
    with contextlib.closing(sqlite3.connect(databases[0].as_uri() + "?mode=ro", uri=True, timeout=1)) as db:
        rows = db.execute("SELECT id, rollout_path, cwd FROM threads WHERE updated_at >= ?", (int(since),))
        return {ident: path for ident, path, cwd in rows if ident and cwd and store.ours(cwd)}


def stage_windows(events, end):
    pending, spans = {}, collections.defaultdict(list)
    for event in events:
        if event.get("kind") != "stage":
            continue
        session = event.get("harness_session") or event.get("session")
        ticket = event.get("ticket")
        if not session or not ticket:
            continue
        key = session, ticket, event.get("branch")
        when = store.moment(event["at"]).timestamp()
        ev_stage = task_index.canonical_stage(event.get("stage"))
        if ev_stage == "in-progress":
            pending.setdefault(key, when)
        elif key in pending:
            matched = ticket if ev_stage == "handed-over" and event.get("branch") else None
            spans[session].append((pending.pop(key), when, matched))
    for (session, _, _), start in pending.items():
        spans[session].append((start, end, None))
    return spans


def counts(data):
    fields = ("input_tokens", "cached_input_tokens", "output_tokens")
    values = tuple(data[key] for key in fields)
    if not all(type(v) is int and v >= 0 for v in values) or values[1] > values[0]:
        raise ValueError
    return values


def measure(lines, start, end, windows, ident=None):
    previous = None
    previous_at = None
    found_meta = False
    usage = collections.Counter()
    tickets = collections.Counter()
    for line in lines:
        if not any(field in line for field in (b'"token_count"', b'"compacted"', b'"task_complete"', b'"session_meta"')):
            continue
        try:
            event = json.loads(line)
            at = datetime.datetime.fromisoformat(event["timestamp"]).timestamp()
            if event["type"] == "session_meta":
                meta = event["payload"]
                if ident and not found_meta and meta.get("id") == ident:
                    found_meta = True
                    start = max(start, datetime.datetime.fromisoformat(meta.get("timestamp") or event["timestamp"]).timestamp())
                    usage.clear()
                    tickets.clear()
                continue
            if at > end:
                continue
            if event["type"] == "compacted":
                usage["compactions"] += int(at >= start)
                continue
            if event["type"] != "event_msg":
                continue
            payload = event["payload"]
            if payload["type"] == "task_complete" and at >= start:
                duration = payload["duration_ms"]
                if type(duration) is not int or duration < 0:
                    raise ValueError
                usage["turn_ms"] += min(duration, int((at - start) * 1000))
                usage["completed_turns"] += 1
            if payload["type"] != "token_count" or not payload.get("info"):
                continue
            info = payload["info"]
            total = counts(info["total_token_usage"])
            if total == previous:
                continue
            base, previous = previous, total
            baseline_at, previous_at = previous_at, at
            if at < start:
                continue
            last = counts(info["last_token_usage"])
            delta = total if base is None else tuple(a - b for a, b in zip(total, base))
            if delta != last:
                usage["discontinuities"] += 1
                if baseline_at is None or baseline_at < start or any(a < b for a, b in zip(delta, last)):
                    delta = last
            incoming, cached, outgoing = delta
            if cached > incoming:
                raise ValueError
            usage.update(input=incoming, cached_input=cached, output=outgoing, tokens=incoming + outgoing)
            active = [ticket for left, right, ticket in windows if left <= at < right]
            if len(active) == 1 and active[0]:
                tickets[active[0]] += last[0] + last[2]
        except (ValueError, KeyError, TypeError, OverflowError, AttributeError):
            usage["invalid_events"] += 1
    return usage, tickets


def local_usage(home, start, end, windows):
    stats = collections.Counter(dict.fromkeys(
        "tokens input cached_input output compactions completed_turns turn_ms invalid_events discontinuities".split(), 0))
    tickets = collections.Counter()
    rows = rollouts(home, start)
    seen = set()
    measured = missing = 0
    for ident, filename in rows.items():
        try:
            path = Path(filename).resolve()
            if path in seen or path.suffix != ".jsonl" or not path.is_file():
                raise ValueError
            if not any(path.is_relative_to(home / name) for name in ("sessions", "archived_sessions")):
                raise ValueError
            seen.add(path)
            with path.open("rb") as lines:
                usage, matches = measure(lines, start, end, windows.get(ident, ()), ident)
        except (OSError, ValueError, TypeError, RuntimeError):
            missing += 1
            continue
        stats.update(usage)
        tickets.update(matches)
        measured += int(usage["tokens"] > 0)
    return dict(stats, sessions=len(rows), measured=measured, missing=missing, by_ticket=dict(tickets),
                unassigned=stats["tokens"] - sum(tickets.values()))


def history(root, start, end):
    def git(*args, data=b""):
        return subprocess.run(["git", "-C", str(root), *args], input=data, capture_output=True,
                              check=True, timeout=30).stdout

    main = git("rev-parse", "--verify", ledger.REF).decode().strip()
    log = git("log", "--first-parent", "--no-renames", "--raw", "--no-abbrev", "--format=%ct",
              f"--since=@{int(start)}", f"--until=@{int(end)}", "--diff-filter=AMD", main, "--", "docs/tasks/backlog")
    commits = []
    at = None
    for line in log.splitlines():
        if line.isdigit():
            at = int(line)
            commits.append([])
        elif line.startswith(b":") and line.endswith(b".md") and start <= at <= end:
            commits[-1].append(line.split()[2:4])
    ids = sorted({oid for changes in commits for change in changes for oid in change if oid.strip(b"0")})
    blobs = io.BytesIO(git("cat-file", "--batch", data=b"".join(oid + b"\n" for oid in ids)))
    records = {}
    for oid in ids:
        size = int(blobs.readline().split()[-1])
        text = blobs.read(size).decode()
        blobs.read(1)
        if text.startswith("---\n"):
            records[oid] = task_index.front_of(text)
    result = {name: set() for name in ("done", "from_user", "added_done", "reopened", "returned")}
    for changes in commits:
        before = {records[prior]["id"]: records[prior] for prior, _ in changes if prior in records}
        for _, current in changes:
            if current not in records:
                continue
            new = records[current]
            ticket = new["id"]
            old = before.get(ticket, {})
            if new["status"] == "done" and old.get("status") != "done":
                result["done"].add(ticket)
                if old.get("stage") == "user":
                    result["from_user"].add(ticket)
                if not old:
                    result["added_done"].add(ticket)
            if new["status"] not in task_index.FINAL:
                if old.get("status") == "done":
                    result["reopened"].add(ticket)
                if old.get("stage") in ("user", "shots", "live") and task_index.canonical_stage(new.get("stage")) == "in-progress":
                    result["returned"].add(ticket)
    return dict(main=main[:10], **{name: sorted(values) for name, values in result.items()})


def gate_results(root, events):
    checks = [e for e in events if e["kind"] == "gate" and e.get("result") in ("passed", "failed")]
    ids = sorted({e["sha"] for e in checks if re.fullmatch(r"[a-f0-9]{40}", e.get("sha") or "")})
    types = subprocess.run(["git", "-C", str(root), "cat-file", "--batch-check=%(objecttype)"],
                           input="".join(sha + "\n" for sha in ids), text=True, capture_output=True,
                           timeout=15, check=True).stdout.splitlines()
    known = {sha for sha, kind in zip(ids, types) if kind == "commit"}
    totals = collections.Counter(e["result"] for e in checks if e.get("sha") in known)
    return dict(passed=totals["passed"], failed=totals["failed"], unknown=len(checks) - sum(totals.values()))


def report(seconds=86400, *, now=None, home=None, root=store.ROOT, events=None):
    now = now or store.now()
    since = now - datetime.timedelta(seconds=seconds)
    start, end = since.timestamp(), now.timestamp()
    warnings = []
    if events is None:
        try:
            events = store.read_events(since=since - datetime.timedelta(days=7))
        except (OSError, ValueError, KeyError):
            events = []
    recent = [e for e in events if store.stamp(since) <= e["at"] <= store.stamp(now)]
    try:
        gates = gate_results(root, recent) if recent else None
    except (OSError, subprocess.SubprocessError):
        warnings.append("Gate commits unavailable.")
        gates = None
    if not recent:
        warnings.append("No board events in this period. Gate and ticket coverage unknown.")
    windows = stage_windows([e for e in events if e["at"] <= store.stamp(now)], end)
    try:
        usage = local_usage((home or Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")).resolve(),
                            start, end, windows)
        if not usage["measured"]:
            warnings.append("No local Codex token measurements.")
        if usage["missing"] or usage["invalid_events"] or usage["discontinuities"]:
            warnings.append("Partial usage coverage. Some files or events were missing or discontinuous.")
    except (OSError, sqlite3.Error):
        usage = None
        warnings.append("Codex session metadata unavailable.")
    try:
        delivery = history(root, start, end)
    except (OSError, ValueError, KeyError, IndexError, subprocess.SubprocessError):
        delivery = None
        warnings.append("Main ticket history unavailable.")
    ratio = None
    if delivery and delivery["done"] and usage and usage["tokens"]:
        ratio = round(usage["tokens"] / len(delivery["done"]))
    return dict(since=store.stamp(since), until=store.stamp(now), usage=usage, delivery=delivery,
                gates=gates,
                period_tokens_per_done=ratio, warnings=warnings)


def summary(data):
    usage, delivery, gates = data["usage"], data["delivery"], data["gates"]
    lines = [f'{data["since"]} to {data["until"]}', *data["warnings"]]
    if usage:
        tokens = usage["tokens"]
        share = f'{1 - usage["unassigned"] / tokens:.1%}' if tokens else "unknown"
        lines.extend(["", f'Local Codex · {usage["measured"]} of {usage["sessions"]} project sessions with usage',
                      f'{tokens:,} tokens · {usage["input"]:,} input including {usage["cached_input"]:,} cached · {usage["output"]:,} output',
                      f'{usage["turn_ms"] / 3600000:.2f} hours across {usage["completed_turns"]} completed turns · {usage["compactions"]} compactions',
                      f'{share} inside unique in-progress-to-handed-over windows · {usage["unassigned"]:,} tokens unassigned'])
    if delivery:
        lines.extend(["", f'Main {delivery["main"]} · {len(delivery["done"])} tickets reached done',
                      f'{len(delivery["from_user"])} from user stage · {len(delivery["added_done"])} created done · '
                      f'{len(delivery["reopened"])} reopened · {len(delivery["returned"])} returned to in-progress from verification'])
    if gates:
        lines.append(f'Gate runs · {gates["passed"]} passed · {gates["failed"]} failed · {gates["unknown"]} excluded with unknown commit')
    ratio = data["period_tokens_per_done"]
    lines.extend(["", f'Local tokens per project ticket reaching done · {ratio:,}' if ratio is not None
                  else "Local tokens per project ticket reaching done · unavailable",
                  "Period average includes work in progress and cached input. Individual costs and billing are unknown."])
    return "\n".join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--since", default="24h", help="e.g. 90m, 24h, 7d or YYYY-MM-DD")
    parser.add_argument("--json", action="store_true", help="include ticket IDs and coverage diagnostics")
    args = parser.parse_args(argv)
    try:
        seconds = agent_cost.parse_since(args.since)
        if not math.isfinite(seconds) or seconds < 1:
            raise ValueError
        if seconds > store.now().timestamp():
            raise ValueError
    except (OverflowError, ValueError):
        parser.error("use a positive duration or a past date")
    data = report(seconds)
    print(json.dumps(data, indent=2, sort_keys=True) if args.json else summary(data))


if __name__ == "__main__":
    main()
