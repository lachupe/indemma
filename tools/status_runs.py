import datetime
import html
import re
from pathlib import Path

import status_store

RUN = re.compile(r"[0-9a-f]{12}")
COMMIT = re.compile(r"[0-9a-f]{10,40}")


def run_id(row: dict) -> str:
    session = row.get("session", "")
    return session.removeprefix("coordinator-") if session.startswith("coordinator-") else ""


def index(folder: Path, events: list[dict], active: dict) -> dict:
    runs = {}
    for path in folder.glob("*.log"):
        if not RUN.fullmatch(path.stem) or path.is_symlink() or not path.is_file():
            continue
        try:
            at = datetime.datetime.fromtimestamp(path.stat().st_mtime, datetime.timezone.utc)
        except OSError:
            continue
        runs[path.stem] = {"at": at.strftime(status_store.STAMP), "state": "Recorded", "commits": [], "packages": []}
    for event in events:
        if event.get("name") == "Coordinator service" and event.get("actor") == "tool":
            match = re.match(r"Coordinator run ([0-9a-f]{12}):", event.get("text", ""))
            if match and match[1] in runs:
                runs[match[1]]["state"] = "Failed" if event["kind"] == "message" else "Finished"
        row = runs.get(run_id(event))
        if not row:
            continue
        if event["kind"] == "hello":
            row["at"] = event["at"]
        if event["kind"] == "package" and event.get("package") and event["package"] not in row["packages"]:
            row["packages"].append(event["package"])
        if event["kind"] == "landed" and COMMIT.fullmatch(event.get("landed", "")):
            row["commits"].append(event["landed"])
    if active.get("run") in runs and active.get("state") in ("running", "failed"):
        runs[active["run"]]["state"] = active["state"].capitalize()
    return runs


def related(runs: dict, landing: dict) -> list[str]:
    return [ident for ident, row in runs.items()
            if any(landing["sha"].startswith(commit) for commit in row["commits"])
            or landing.get("package") in row["packages"]]


def activity(event: dict) -> str:
    kind = event["kind"]
    if kind == "package":
        return f'{event.get("package", "")} · {event.get("step", "")}'
    if kind == "landed" and COMMIT.fullmatch(event.get("landed", "")):
        return f'Landed {event["landed"]} · {event.get("branch", "")}'
    if kind in ("gate", "handover") and len(event.get("sha", "")) >= 10:
        return f'{kind.capitalize()} · {event.get("branch", "")} · {event.get("result", "")}'
    if kind == "session":
        return " · ".join(event[key] for key in ("state", "doing", "next", "blocked") if event.get(key))
    if kind == "message_state":
        return f'Request {event.get("of", "")} · {event.get("state", "")} · {event.get("text", "")}'
    if kind == "note" and event.get("handoff"):
        return event.get("text", "")
    return ""


def report(folder: Path, ident: str, row: dict, events: list[dict]) -> bytes:
    if not RUN.fullmatch(ident):
        raise ValueError("Invalid run ID")
    result = folder / f"{ident}.result"
    summary = ""
    if not result.is_symlink() and result.is_file():
        try:
            with result.open(encoding="utf-8", errors="replace") as stream:
                summary = stream.read(64000).strip()
        except OSError:
            pass
    escape = html.escape
    items = []
    for event in events:
        if run_id(event) == ident and (line := activity(event)):
            items.append(f'<li><time>{escape(event["at"])}</time><div>{escape(line)}</div></li>')
    return (f'<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
            f'<title>Coordinator · {ident}</title><style>body{{font:16px/1.5 system-ui;max-width:52rem;margin:auto;'
            'padding:1rem;overflow-wrap:anywhere;color-scheme:light dark}div{white-space:pre-wrap}li{margin-bottom:1rem}'
            'time{font-size:.85rem;opacity:.8}ol{padding-left:1.5rem}</style><a href="/#landed">Landings</a>'
            f'<h1>Coordinator · {ident}</h1><p>{escape(row["state"])} · {escape(row["at"])}</p>'
            f'<h2>Run report</h2><div>{escape(summary or "No final report recorded yet.")}</div>'
            '<h2>Activity log</h2><p>Times are UTC. Jobs can finish after the coordinator exits.</p>'
            f'<ol>{"".join(items)}</ol>').encode()
