import hashlib
import html
from pathlib import Path
import re

import status_accept
import status_board
import status_messages
import status_store


def picture_digest(name, data):
    return hashlib.sha256(name.encode() + b"\0" + data).hexdigest()


def picture_data(name):
    from bake.shared import paths
    keep = Path(paths.keep())
    return (keep / name).read_bytes()


def publish(root, named, rest):
    fields = ("topic", "tickets", "change", "effect", "remaining")
    if rest or set(named) - {*fields, "sha", "picture"} or not all(
            isinstance(named.get(k), str) and named[k].strip() for k in fields):
        raise ValueError("report --topic=NAME --tickets=ID[,ID] --change=TEXT --effect=TEXT --remaining=TEXT [--sha=SHA] [--picture=ID:INDEX]")
    form = {k: " ".join(named[k].split()) for k in fields}
    if any(len(v) > 200 for v in form.values()) or len(form["topic"]) > 80:
        raise ValueError("Keep the topic within 80 characters and each answer within 200")
    ids = list(dict.fromkeys(i.strip() for i in form.pop("tickets").split(",")))
    if not all(status_board.TICKET.fullmatch(i) for i in ids):
        raise ValueError("Use ticket IDs separated by commas")
    ref = named.get("sha", "HEAD")
    if not isinstance(ref, str) or not re.fullmatch(r"HEAD|[a-f0-9]{7,40}", ref):
        raise ValueError("Use the exact commit ID")
    revision = status_store.git(root, "rev-parse", "--verify", ref + "^{commit}")
    if revision.returncode:
        raise ValueError("Commit unavailable")
    sha = revision.stdout.strip()
    records = status_board.task_index.by_id(status_board.records_at(root))
    if missing := [i for i in ids if i not in records]:
        raise ValueError("Missing on the records branch: " + ", ".join(missing))
    if "picture" in named:
        ident, _, index = str(named["picture"]).partition(":")
        if ident not in ids or not re.fullmatch("[0-9]{1,4}", index):
            raise ValueError("Choose a listed ticket and a zero-based picture number")
        name = status_accept.picture_name([records[ident]], ident, index)
        if not name:
            raise ValueError("Picture is absent from the ticket")
        data = picture_data(name)
        if not data:
            raise ValueError("Selected picture is empty")
        form.update(picture=name, pictured=ident, digest=picture_digest(name, data))
    event = status_store.append("report", {**status_store.place(root), **form, "sha": sha, "tickets": ids,
                                           "id": status_messages.ident()}, root=root)
    if not event:
        return 1
    print(f'Report {event["id"]} saved for {sha[:10]}')
    return 0


def linked(events, graph):
    parents = {}
    for line in graph.splitlines():
        sha, *refs = line.split()
        parents[sha] = refs
    reports = {}
    for event in events:
        if event["kind"] == "report":
            reports.setdefault(event["sha"], {})[event.get("session") or event["id"]] = event
    seen = set()
    result = {}
    for event in events:
        tip = event.get("sha")
        if event["kind"] != "landed" or tip not in parents or tip in seen:
            continue
        found = []
        todo = [tip]
        while todo:
            sha = todo.pop()
            if sha not in seen:
                seen.add(sha)
                found.extend(reports.get(sha, {}).values())
                todo.extend(parents.get(sha, []))
        result[tip] = found
    return result


def card(report, records):
    e = html.escape
    tickets = []
    for ident in report["tickets"]:
        title = records.get(ident, {}).get("title", "")
        tickets.append(e(title if title.startswith(ident) else f"{ident} {title}".strip()))
    author = report.get("name") or report.get("session", "")[:8]
    out = [f'<div class="report"><b>{e(report["topic"])}</b><h3>{e(report["change"])}</h3>',
           f'<p>{e(report["effect"])}</p><p><strong>Remaining</strong> {e(report["remaining"])}</p>',
           '<div class="dim">' + "<br>".join(tickets) + f' · {e(author[:60])}</div>']
    ident = report.get("pictured")
    if ident in report["tickets"]:
        record = records.get(ident, {})
        for index, pic in enumerate(record.get("pictures", [])):
            if (pic["name"] == report.get("picture") and status_accept.picture_name([record], ident, str(index))
                    and re.fullmatch("[0-9a-f]{64}", report.get("digest", ""))):
                url = f'/pic/{ident}/{index}/{report["digest"]}'
                label = e(f'{ident} · {pic["label"]}')
                out.append(f'<a href="{url}" target="_blank" rel="noopener"><img loading="lazy" src="{url}" alt="Screenshot unavailable">{label}</a>')
                break
        else:
            out.append('<p>Selected screenshot unavailable.</p>')
    return "".join(out) + "</div>"


def landing(event, reports, records, when):
    e = html.escape
    content = "".join(card(report, records) for report in reports)
    if not content:
        content = '<b>Session report missing</b>'
    return (f'<article class="card"><div class="dim">{e(when)} · Landed</div>{content}'
            f'<details><summary>Commit details</summary>{e(event.get("branch", ""))} · {e(event["landed"])}</details></article>')
