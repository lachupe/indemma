import datetime
import re
from collections import defaultdict

import status_board
import status_timeline
import status_timeline_view
import status_overview
import status_priority
import status_work
import status_worker_ui
from status_overview import e


def group(ticket):
    if ticket["column"] == "closed":
        return "Done / Archive"
    if ticket.get("status") in ("blocked", "needs-decision", "parked"):
        return "On hold"
    if ticket["column"] in ("shots", "user", "live") or ticket.get("status") in ("needs-review", "needs-verification"):
        return "To verify"
    if ticket["column"] in ("in-progress", "handed-over", "baking", "package"):
        return "In progress"
    return "Backlog"


def hours(value):
    return "—" if value is None else f"{round(value, 2):g} h"


def effort(items, field):
    values = [t[field] for t in items if field in t]
    if not values:
        return "Unreported"
    return f"{hours(sum(values))} · {len(values)}/{len(items)} tickets"


def dependency(ticket, records, ids, prefix):
    links = []
    for ident in ticket.get("depends", []):
        target = records.get(ident)
        name = f'{ident} · {target["status"] if target else "unknown"}'
        if target:
            name += " · " + status_board.ticket_title(target)
        links.append(f'<a href="#{prefix}-{ident}">{e(name)}</a>' if ident in ids else e(name))
    links.extend(e(note) for note in ticket.get("dependency_notes", []))
    return '<div class="requires">Depends on ' + " · ".join(links) + '</div>' if links else ""


def details(board, now, live):
    index = status_timeline.build_index(board["events"], board.get("timeline_extra"))
    records = {t["id"]: t for t in board["records"]}
    branches = status_board.slices(board["events"])
    runtimes = defaultdict(int)
    for event in board["events"]:
        if event["kind"] == "gate" and re.fullmatch(r"[0-9]{1,9}", str(event.get("seconds"))):
            runtimes[event.get("branch")] += int(event["seconds"])
    out = []
    for row in status_board.topic_reports(board, now, assigned=True):
        prefix = status_overview.key("focus", row["name"])
        items = row["tickets"]
        for item in items:
            jobs = [job for job in board.get("workers", {}).get("jobs", []) if job["ticket"] == item["id"] and job.get("started")]
            estimates = [job["estimate"] for job in jobs if job.get("estimate")]
            if estimates:
                item.setdefault("planned", estimates[0] / 60)
            if jobs:
                item.setdefault("spent", sum(max(0, job.get("finished", now.timestamp()) - job["started"]) for job in jobs) / 3600)
        ids = {t["id"] for t in items}
        groups = defaultdict(list)
        for t in items:
            check = board.get("ticket_checks", {}).get(t["id"], ("", ""))[0]
            groups["On hold" if check == "held" else group(t)].append(t)
        out.append(f'<section hidden class="topic-focus" id="{prefix}"><a href="#topics">← All topics</a>'
                   f'<h2 tabindex="-1">{e(row["name"])}</h2>')
        out.append(status_work.control(board, row["name"], live, closed=bool(row["tickets"]) and row["counts"]["done"] == len(row["tickets"])))
        if live:
            out.append('<p class="dim">Requests go to the coordinator. Do next selects one eligible ticket. Withdrawing leaves running jobs intact.</p>')
        summary = [("In progress", len(groups["In progress"])), ("To verify", len(groups["To verify"])),
                   ("On hold", len(groups["On hold"])), ("Backlog", len(groups["Backlog"])),
                   ("Closed", f'{len(groups["Done / Archive"])} / {len(items)}')]
        out.append('<div class="topic-metrics">')
        for label, value in summary:
            group_name = "Done / Archive" if label == "Closed" else label
            anchor = prefix + "-group-" + group_name.split()[0]
            text = f'{label}<strong>{value}</strong>'
            out.append(f'<a href="#{anchor}">{text}</a>' if groups[group_name] else f'<div>{text}</div>')
        out.append("</div>")
        activity, signals = status_overview.topic_activity(board, row)
        out.append(f'<h3>{status_overview.GROUPS[activity]}</h3>{signals}')
        out.append(status_overview.report_history(row, now, "focus"))
        if row.get("next"):
            out.append(f'<p>Planned next · {e(row["next"])}</p>')
        if not items:
            out.append('<p>No tickets linked to this topic in the goals list.</p></section>')
            continue
        timeline = status_timeline.rows(items, board["events"], board.get("created", {}), now, records, index)
        linked = {name for name, branch in branches.items() if ids.intersection(branch.get("tickets", []))}
        seconds = sum(runtimes[name] for name in linked)
        out.append(f'<div class="effort"><b>Planned</b> {effort(items, "planned")} · <b>Spent</b> {effort(items, "spent")}')
        if seconds:
            out.append(f' · Gate runtime on linked branches {int(seconds // 60)}m {int(seconds % 60)}s')
        out.append('</div>' + status_timeline_view.section(prefix, timeline, now, board.get("timeline_extra")))
        out.append('<p class="dim">Hours use explicit records or managed worker estimates and elapsed run time.</p>')
        for label in ("In progress", "To verify", "On hold", "Backlog", "Done / Archive"):
            rows = groups[label]
            if not rows:
                continue
            out.append(f'<div class="topic-group" id="{prefix}-group-{label.split()[0]}"><h3>{label} · {len(rows)}</h3></div>')
            for t in sorted(rows, key=lambda x: x.get("priority") or "Z"):
                ident = t["id"]
                state = t.get("status", "unknown") if t["column"] in ("closed", "open") else status_board.stage_label(t["column"])
                plan = " – ".join(t.get("schedule", ()))
                control = status_work.control(board, row["name"], live, ident) if t["column"] not in ("closed", "unknown") else ""
                check, reason = board.get("ticket_checks", {}).get(ident, ("", ""))
                if check == "held":
                    control += f'<div class="dim">{e(reason)}</div>'
                control += status_worker_ui.ticket_control(board, row["name"], t, live)
                out.append(f'<article class="topic-row" id="{prefix}-{ident}"><div><b>{ident}</b> {e(status_board.ticket_title(t) or "Not on main")}'
                           f'<div class="dim">{e(state)} · {e(t.get("owner") or "unassigned")}</div>{dependency(t, records, ids, prefix)}</div>'
                           f'<div>{status_priority.control(t, live and t["column"] not in ("closed", "unknown"))}{control}</div>'
                           f'<div>Planned {hours(t.get("planned"))}<br>Spent {hours(t.get("spent"))}'
                           f'{"<br><small>Plan " + plan + "</small>" if plan else ""}</div></article>')
        out.append("</section>")
    return "".join(out)
