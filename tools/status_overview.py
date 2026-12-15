import datetime
import hashlib
import html
import re

import status_board
import status_messages
import status_followup
import status_store
import status_work


def e(value) -> str:
    return html.escape(str(value), quote=True)


def key(prefix: str, value: str) -> str:
    return prefix + "-" + hashlib.sha256(value.encode()).hexdigest()[:16]


def report_parts(entry: dict | None) -> dict:
    if not entry:
        return {}
    found = {name: entry[name] for name in ("done", "doing", "next", "blocked") if entry.get(name)}
    if not found:
        for line in re.split(r"\n| · ", entry.get("text", "")):
            name, colon, text = line.partition(" — ") if " — " in line else line.partition(":")
            if colon and name.casefold() in ("done", "doing", "next", "blocked"):
                found[name.casefold()] = text.strip()
    if not found and entry.get("text"):
        found["update"] = entry["text"]
    if not status_board.blocker({**entry, **found}):
        found.pop("blocked", None)
    return found


def report_fields(parts: dict, compact: bool = False) -> str:
    labels = {"done": "Done", "doing": "Now", "next": "Next", "blocked": "Blocked", "waiting": "Waiting on", "update": "Update"}
    out = []
    for name in ("doing", "done", "next", "blocked", "waiting", "update"):
        if parts.get(name):
            text = str(parts[name])
            shown = status_board.brief(text, 180 if compact else 420)
            out.append(f'<div class="report-field {"alert" if name == "blocked" else ""}"><b>{labels[name]}</b> {e(shown)}</div>')
    return "".join(out)


def topics(board: dict, now, compact: bool = False, live: bool = False) -> str:
    reports = status_board.topic_reports(board, now)
    if compact:
        reports = [r for r in reports if r["level"] == "goal" or r["sessions"]]
    scope = "summary" if compact else "topics"
    out = [f'<section id="{scope}-reports"><div class="section-head"><h2>{"Topic progress" if compact else "Topics and reports"}</h2>'
           '<span class="dim">Latest reports, owners and next steps</span></div><div class="topic-grid">']
    for row in reports:
        report = row.get("latest_report")
        parts = report_parts(report)
        state = (report or {}).get("state", "")
        active = row["sessions"]
        if not state:
            states = {one["status"] for one in active}
            state = next((name for name in ("blocked", "working", "waiting", "idle") if name in states), "unknown")
        if state == "working" and report and now - status_store.moment(report["at"]) > datetime.timedelta(minutes=30) and not any(s["status"] == "working" for s in active):
            state = "unknown"
        label = "Needs update" if state == "unknown" else state.capitalize()
        owners = ", ".join(status_board.session_name(one) for one in active) or "No session reporting"
        counts = row["counts"]
        out.append(f'<article class="topic-card" id="{key(scope, row["name"])}"><div class="section-head">'
                   f'<h3><a class="open-topic" href="#{key("focus", row["name"])}">{e(row["name"])} ↗</a></h3><span class="state state-{e(state)}">{e(label)}</span></div>'
                   f'<p class="dim">{e(owners)}</p>')
        if report:
            out.append(f'<p class="dim">Last report {e(status_board.relative(status_store.moment(report["at"]), now))}</p>')
        out.append(report_fields(parts, compact) if parts else '<p class="dim">No progress report yet.</p>')
        if not parts.get("next") and row.get("next"):
            out.append(f'<div class="report-field"><b>Planned next</b> {e(status_board.brief(row["next"], 180))}</div>')
        out.append(f'<p class="topic-counts">{counts["active"]} active · {counts["verification"]} to verify · {counts["done"]} done</p>')
        out.append(status_work.control(board, row["name"], live, closed=bool(row["tickets"]) and row["counts"]["done"] == len(row["tickets"])))
        if not compact:
            active_tickets = [t for t in row["tickets"] if t["column"] != "closed"]
            done = [t for t in row["tickets"] if t["column"] == "closed"]
            def tickets(items):
                return "".join(f'<div class="ticket-brief"><b>{e(t["id"])}</b> {e(status_board.ticket_title(t))} '
                               f'<span class="dim">· {e(t["column"])}</span></div>' for t in items)
            out.append(f'<details id="{key("topic-tickets", row["name"])}"><summary>Active tickets ({len(active_tickets)})</summary>{tickets(active_tickets)}</details>')
            out.append(f'<details class="archive" id="{key("topic-archive", row["name"])}"><summary>Done / Archive ({len(done)})</summary>{tickets(done)}</details>')
            if report:
                out.append(f'<details id="{key("topic-full-report", row["name"])}"><summary>Full report and source</summary>'
                           f'<p class="entry-text">{e(report.get("text", ""))}</p><p class="dim">'
                           f'{e(status_messages.sender_of(report))} · {e(report["at"])} · {e(report.get("id", ""))}</p></details>')
        out.append('</article>')
    if not reports:
        out.append('<p class="dim">No topics have been registered.</p>')
    return "".join(out) + '</div></section>'


def pulse(board: dict, now, decisions: int) -> str:
    sessions = status_board.current_sessions(status_board.sessions_of(board, now))
    working = sum(s["status"] == "working" for s in sessions)
    waiting = len(status_board.queue(board, now)["waiting"])
    issues = [i for i in status_board.attention(board, now) if not i.get("team")]
    service = board.get("service", {})
    state = service.get("state", "unmanaged")
    service_label = {"online": "Online", "starting": "Starting", "degraded": "Sync delayed", "offline": "Stopped",
                     "unmanaged": "Temporary server"}.get(state, "Unknown")
    coordinator = service.get("coordinator", {})
    dispatch = ("Enabled · " + coordinator.get("state", "idle")) if coordinator.get("enabled") else "Paused · manual coordinator"
    sync = service.get("last_sync")
    sync_label = status_board.relative(status_store.moment(sync), now) if sync else "not confirmed"
    return ('<section id="project-pulse"><div class="pulse-grid">'
            f'<a href="#sessions"><strong>{len(sessions)}</strong> sessions · {working} working</a>'
            f'<a href="#waits-on-you"><strong>{decisions}</strong> decisions / reviews</a>'
            f'<a href="#issues"><strong>{len(issues)}</strong> issues</a>'
            f'<a href="#landing"><strong>{waiting}</strong> waiting to land / run</a></div>'
            f'<p class="service-line"><b>Board service:</b> {e(service_label)} · last sync {e(sync_label)}'
            f' <span><b>Coordinator dispatch:</b> {e(dispatch)}. Other session wake-up is reported per session.</span></p></section>')


def issue_card(issue: dict, targets: dict, live: bool) -> str:
    out = [f'<div class="issue"><b>{e(issue["title"])}</b><p>{e(issue["text"])}</p>']
    assignment = issue.get("assignment") or {}
    resolution = assignment.get("resolution", {})
    state = resolution.get("state", "pending")
    if assignment:
        owner = assignment.get("address") or targets.get(assignment["to"], assignment["to"])
        out.append(f'<p>Investigation · {e(owner)} · {e(state)} · <code>{e(assignment["id"])}</code></p>')
        replies = assignment.get("responses", [])
        update = resolution.get("text") or (replies[-1]["text"] if replies else "")
        if update:
            out.append(f'<p>{e(status_board.brief(update, 260))}</p>')
    if live:
        out.append(f'<div class="alert-actions" id="alert-{issue["key"]}" data-alert="{issue["key"]}">')
        if issue["acknowledged"]:
            out.append('<span class="dim">Acknowledged</span>')
        else:
            out.append('<button type="button" class="quiet" data-alert-action="acknowledge">Acknowledge</button>')
        if not issue.get("investigation") and (not assignment or state in ("done", "superseded")):
            out.append('<select aria-label="Investigate with"><option value="">Choose session…</option>')
            out.extend(f'<option value="{e(ident)}">{e(name)}</option>' for ident, name in targets.items())
            out.append('</select><button type="button" data-alert-action="clarify">Clarify &amp; close</button>')
        out.append('<span role="status" class="dim"></span></div>')
    return "".join(out) + "</div>"


def issues(board: dict, now, live: bool = False) -> str:
    found = status_board.attention(board, now)
    team = [i for i in found if i.get("team")]
    found = [i for i in found if not i.get("team")]
    count = "1 needs attention" if len(found) == 1 else f"{len(found)} need attention"
    out = ['<section id="issues"><div class="section-head"><h2>Issues and blockers</h2>'
           f'<span class="dim">{count}</span></div>']
    if not found:
        out.append('<p class="dim">No reported blockers or outstanding alerts.</p>')
    targets = status_board.alert_targets(board, now) if live else {}
    cards = [issue_card(issue, targets, live) for issue in found]
    out.extend(cards[:8])
    if len(cards) > 8:
        out.append('<details id="more-issues"><summary>Other reported issues</summary>' + "".join(cards[8:]) + '</details>')
    out.append('</section><section id="team-followup"><h2>Team follow-up</h2>'
               '<p class="dim">The team owns these next steps. Questions for you appear under '
               '<a href="#waits-on-you">Waits on you</a>.</p>')
    if team:
        out.append(f'<details><summary>Waiting on the team ({len(team)})</summary>')
        for item in team:
            owner = item.get("owner")
            title = item["title"]
            if owner and owner != title and not title.casefold().endswith(" · " + owner.casefold()):
                title += " · " + owner
            out.append(f'<details><summary>{e(title)}</summary>{issue_card(item, targets, live)}</details>')
        out.append("</details>")
    messages = status_messages.Messages(board["events"])
    checks = status_followup.review_pairs(messages)
    if checks:
        remaining = sum(any(pair.get(side, {}).get("resolution", {}).get("state") not in ("done", "superseded")
                            for side in ("worker", "advisor")) for pair in checks.values())
        out.append(f'<details id="design-checks"><summary>Design checks · {remaining} open · {len(checks)-remaining} complete</summary>')
        def check_order(pair):
            open_check = any(item.get("resolution", {}).get("state") not in ("done", "superseded") for item in pair.values())
            return open_check, max(item["at"] for item in pair.values())
        for pair in sorted(checks.values(), key=check_order, reverse=True):
            first = next(iter(pair.values()))
            out.append(f'<div class="card"><b>{e(first["topic"])}</b> · {e(status_board.relative(status_store.moment(first["at"]), now))}')
            for side in ("worker", "advisor"):
                response = pair.get(side, {}).get("resolution", {})
                state = response.get("state", "pending")
                out.append(f'<p><b>{side.title()} · {e(state)}</b> {e(status_board.brief(response.get("text", ""), 260))}</p>')
            out.append("</div>")
        out.append("</details>")
    linked = {issue["assignment"]["id"] for issue in found + team if issue["assignment"]}
    requests = [status_board.request_summary(entry) for entry in messages.pending_requests()
                if entry["id"] not in linked and not entry.get("checkpoint") and entry.get("resolution", {}).get("state") != "blocked"]
    if requests:
        out.append(f'<details id="open-requests"><summary>Pending and in progress ({len(requests)})</summary>' + "".join(
            f'<p><b>{e(item["title"])} · {e(item["state"])}</b> {e(item["text"])}</p>' for item in requests) + '</details>')
    return "".join(out) + '</section>'
