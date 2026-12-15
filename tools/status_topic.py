import datetime
import re
from collections import defaultdict

import status_board
import status_overview
import status_priority
import status_store
import status_work
import status_worker_ui
from status_overview import e


def history(board: dict):
    dates = defaultdict(set)
    for ident, timestamp in board.get("created", {}).items():
        dates[ident].add(datetime.datetime.fromtimestamp(timestamp, datetime.timezone.utc).date())
    for event in board["events"]:
        if event["kind"] in ("stage", "status", "ticket") and event.get("ticket") and (at := status_board.valid_day(event["at"][:10])):
            dates[event["ticket"]].add(at)
    for ticket in board["records"]:
        for field in ("landed", "proven"):
            match = re.search(r"\b\d{4}-\d\d-\d\d\b", str(ticket.get(field, "")))
            if match and (at := status_board.valid_day(match[0])):
                dates[ticket["id"]].add(at)
    return dates


def group(ticket):
    if ticket["column"] == "closed":
        return "Done / Archive"
    if ticket.get("status") in ("blocked", "needs-decision", "parked"):
        return "On hold"
    if ticket["column"] in ("shots", "user", "live") or ticket.get("status") in ("needs-review", "needs-verification"):
        return "To verify"
    if ticket["column"] in ("fixing", "gate", "baking", "package"):
        return "In progress"
    return "Backlog"


def hours(value):
    return "—" if value is None else f"{round(value, 2):g} h"


def effort(items, field):
    values = [t[field] for t in items if field in t]
    if not values:
        return "Unreported"
    return f"{hours(sum(values))} · {len(values)}/{len(items)} tickets"


def calendar(items, dates, today):
    days = {today}
    for ticket in items:
        days.update(dates[ticket["id"]])
        days.update(status_board.valid_day(d) for d in ticket.get("schedule", ()))
    start = min(min(days), today - datetime.timedelta(days=6))
    end = max(days)
    span = (end - start).days + 1
    def position(d):
        return 100 * (d - start).days / span
    def bar(kind, first, last):
        label = f"{kind} · {first}" + (f" to {last}" if first != last else "")
        return (f'<span class="period {kind}" role="img" aria-label="{label}" title="{label}" '
                f'style="left:{position(first):.3f}%;width:{100 * ((last - first).days + 1) / span:.3f}%"></span>')
    def lane(ticket):
        seen = sorted(dates[ticket["id"]])
        plan = ticket.get("schedule")
        bars = bar("scheduled", *map(status_board.valid_day, plan)) if plan else ""
        if seen:
            bars += bar("recorded", seen[0], seen[-1])
        return (f'<div class="periods" style="--today:{position(today):.3f}%">{bars or "No dates"}</div>')
    ticks = [start + datetime.timedelta(days=round((span - 1) * n / 4)) for n in range(5)]
    axis = '<div class="topic-axis">' + "".join(f'<small>{tick:%d %b}</small>' for tick in ticks) + '</div>'
    return f"{start:%d %b %Y} – {end:%d %b %Y}", lane, axis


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
    dates = history(board)
    records = {t["id"]: t for t in board["records"]}
    branches = status_board.slices(board["events"])
    runtimes = defaultdict(int)
    for event in board["events"]:
        if event["kind"] == "gate" and re.fullmatch(r"[0-9]{1,9}", str(event.get("seconds"))):
            runtimes[event.get("branch")] += int(event["seconds"])
    out = []
    for row in status_board.topic_reports(board, now):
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
            groups[group(t)].append(t)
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
        report = row.get("latest_report")
        for session in row["sessions"]:
            out.append(f'<p><b>{e(status_board.session_name(session))}</b> · {e(session["status"])} · {e(session.get("doing") or session.get("next") or session.get("current") or "No update")}</p>')
        if not row["sessions"]:
            out.append(f'<p class="dim">No current session · {e(row.get("who") or "No owner listed")}</p>')
        if report:
            out.append(f'<h3>Latest report · {e(status_board.relative(status_store.moment(report["at"]), now))}</h3>')
            out.append(status_overview.report_fields(status_overview.report_parts(report), False))
        elif row.get("next"):
            out.append(f'<p>Next · {e(row["next"])}</p>')
        if not items:
            out.append('<p>No tickets linked to this topic in the goals list.</p></section>')
            continue
        limits, lane, axis = calendar(items, dates, now.date())
        linked = {name for name, branch in branches.items() if ids.intersection(branch.get("tickets", []))}
        seconds = sum(runtimes[name] for name in linked)
        out.append(f'<div class="effort"><b>Planned</b> {effort(items, "planned")} · <b>Spent</b> {effort(items, "spent")}')
        if seconds:
            out.append(f' · Gate runtime on linked branches {int(seconds // 60)}m {int(seconds % 60)}s')
        out.append('</div><h3>Ticket timeline</h3>'
                   f'<p class="dim">{limits} · UTC · <b class="history-key">━</b> First to last record · '
                   '<b class="plan-key">┄</b> Scheduled · Vertical line marks today. Bars show calendar spans. Hours use explicit records or managed worker estimates and elapsed run time.</p>')
        for label in ("In progress", "To verify", "On hold", "Backlog", "Done / Archive"):
            rows = groups[label]
            if not rows:
                continue
            out.append(f'<div class="topic-group" id="{prefix}-group-{label.split()[0]}"><h3>{label} · {len(rows)}</h3>{axis}</div>')
            for t in sorted(rows, key=lambda x: x.get("priority") or "Z"):
                ident = t["id"]
                state = t.get("status", "unknown") if t["column"] in ("closed", "open") else t["column"]
                seen = sorted(dates[ident])
                span = f'{seen[0]} – {seen[-1]}' if len(seen) > 1 else str(seen[0]) if seen else ""
                plan = " – ".join(t.get("schedule", ()))
                control = status_work.control(board, row["name"], live, ident) if t["column"] not in ("closed", "unknown") else ""
                control += status_worker_ui.ticket_control(board, row["name"], t, live)
                out.append(f'<article class="topic-row" id="{prefix}-{ident}"><div><b>{ident}</b> {e(status_board.ticket_title(t) or "Not on main")}'
                           f'<div class="dim">{e(state)} · {e(t.get("owner") or "unassigned")}</div>{dependency(t, records, ids, prefix)}</div>'
                           f'<div>{status_priority.control(t, live and t["column"] not in ("closed", "unknown"))}{control}</div>'
                           f'<div>{lane(t)}<small>{span}{" · Plan " + plan if plan else ""}</small></div>'
                           f'<div>Planned {hours(t.get("planned"))}<br>Spent {hours(t.get("spent"))}</div></article>')
        out.append("</section>")
    return "".join(out)
