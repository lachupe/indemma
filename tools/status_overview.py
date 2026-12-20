import hashlib
import html
import re

import status_board
import status_messages
import status_followup
import status_store
import status_priority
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


GROUPS = {"decision": "Needs your decision", "working": "Working now", "queued": "Queued",
          "waiting": "Waiting on agents", "inactive": "Inactive"}


def topic_activity(board, row):
    name = row["name"]
    ids = {t["id"] for t in row["tickets"]}
    decisions = sorted(ids.intersection(board.get("decision_ids", ())))
    questions = []
    for question in board.get("user_questions", ()):
        topic = (question.get("topic") or "").casefold()
        if question.get("about") in ids or board.get("aliases", {}).get(topic, topic) == name.casefold():
            questions.append(question)
    lines = []
    signals = set()
    if questions:
        signals.add("decision")
        lines.append(f'<a href="#waits-on-you">Answer on Overview</a> · {e(status_board.brief(questions[0]["text"], 140))}')
    if decisions:
        signals.add("decision")
        lines.append(f'<a href="#accept">Review or decide</a> · {e(", ".join(decisions))}')
    for session in row["sessions"]:
        state = session["status"]
        if state not in ("working", "waiting", "blocked"):
            continue
        signals.add("working" if state == "working" else "waiting")
        detail = (session.get("blocked") if state != "working" else "") or session.get("current", "")
        lines.append(f'<b>{e(status_board.session_name(session))}</b> · {e(state)}'
                     + (f' · {e(status_board.brief(detail, 160))}' if detail and detail != "unknown" else ""))
    for state, description in board.get("topic_jobs", {}).get(name, []):
        signals.add(state)
        lines.append(f'<a href="#workers">{e(description)}</a>')
    for request in board.get("work", {}).values():
        if request.get("topic") != name or not status_work.active(request):
            continue
        signals.add("waiting")
        next_ticket = request.get("about") if request["work_action"] == "next" else ""
        label = "Do next · " + next_ticket if next_ticket else "Prioritized topic"
        lines.append(f'<a href="#work-requests"><b>{e(label)}</b></a>')
        if next_ticket:
            result = request.get("resolution", {})
            lines.append(e(status_board.brief(result.get("text") or "Awaiting coordinator pickup", 180)))
    group = next((key for key in GROUPS if key in signals), "inactive")
    checks = board.get("ticket_checks", {})
    remaining = [t for t in row["tickets"] if t["column"] != "closed"]
    ready = sorted((t for t in remaining if checks.get(t["id"], ("",))[0] == "ready"),
                   key=lambda t: t.get("priority") or "Z")
    held = [t for t in remaining if checks.get(t["id"], ("",))[0] == "held"]
    if ready:
        links = [f'<a href="#{key("focus", name)}-{e(t["id"])}">{e(t.get("priority") or "")} {e(t["id"])}</a>'
                 for t in ready[:4]]
        lines.append(f'<b>Ready for pickup · {len(ready)}</b> ' + " · ".join(links))
    if held:
        label = "Track blocked" if len(held) == len(remaining) and "working" not in signals else "Tickets on hold"
        lines.append(f'<b>{label} · {len(held)}</b> ' + " · ".join(
            f'<a href="#{key("focus", name)}-{e(t["id"])}">{e(t["id"])}</a> {e(checks[t["id"]][1])}' for t in held[:3]))
    priorities = [t.get("priority") for t in row["tickets"] if t["column"] != "closed"]
    spread = " · ".join(f"{p} × {priorities.count(p)}" for p in status_priority.LEVELS if p in priorities)
    if not lines:
        lines.append('No current work reported' if priorities or not row["tickets"] else 'All listed tickets closed')
    lines.append(f'<span class="dim">Open priorities</span> {spread or "—"}')
    return group, "".join(f'<div class="topic-signal">{line}</div>' for line in lines)


def report_history(row, now, scope):
    report = row.get("latest_report")
    if not report:
        return ""
    age = status_board.relative(status_store.moment(report["at"]), now)
    parts = report_parts(report)
    fields = report_fields(parts) if "update" not in parts else ""
    return (f'<details id="{key(scope + "-history", row["name"])}"><summary>Report history · {e(age)}</summary>'
            f'{fields}<p class="entry-text">{e(report.get("text", ""))}</p>'
            f'<p class="dim">{e(status_messages.sender_of(report))} · {e(report["at"])} · {e(report.get("id", ""))}</p></details>')


def topic_card(board, row, now, scope, group, signals, live):
    name = row["name"]
    counts = row["counts"]
    out = [f'<article class="topic-card" id="{key(scope, name)}"><div class="section-head">'
           f'<h3><a class="open-topic" href="#{key("focus", name)}">{e(name)} ↗</a></h3>'
           f'<span class="state state-{group}">{GROUPS[group]}</span></div>', signals,
           f'<p class="topic-counts">{counts["active"] + counts["verification"]} unfinished ({counts["verification"]} to verify) · {counts["done"]} done</p>',
           status_work.control(board, name, live, closed=bool(row["tickets"]) and counts["done"] == len(row["tickets"]))]
    if scope == "topics":
        for closed, label in ((False, "Unfinished tickets"), (True, "Done / Archive")):
            items = [t for t in row["tickets"] if (t["column"] == "closed") == closed]
            if not items:
                continue
            anchor = key("topic-archive" if closed else "topic-tickets", name)
            out.append(f'<details id="{anchor}"><summary>{label} ({len(items)})</summary>')
            for t in sorted(items, key=lambda x: x.get("priority") or "Z"):
                out.append(f'<div class="ticket-brief"><a href="#{key("focus", name)}-{e(t["id"])}">'
                           f'{e(t.get("priority") or "—")} · {e(t["id"])}</a> {e(status_board.ticket_title(t))} '
                           f'<span class="dim">· {e(status_board.stage_label(t["column"]))}</span></div>')
            out.append('</details>')
    out.append(report_history(row, now, scope))
    return "".join(out) + '</article>'


def topics(board: dict, now, compact: bool = False, live: bool = False) -> str:
    scope = "summary" if compact else "topics"
    groups = {name: [] for name in GROUPS}
    for row in status_board.topic_reports(board, now):
        group, signals = topic_activity(board, row)
        if compact and row["level"] != "goal" and group == "inactive":
            continue
        groups[group].append(topic_card(board, row, now, scope, group, signals, live))
    out = [f'<section id="{scope}-reports"><h2>{"Topic progress" if compact else "Topics"}</h2>']
    if not compact:
        out.append('<p>Open a topic to change ticket priorities. P0 is highest. Prioritize topic asks for one pickup. '
                   '<a href="#waits-on-you">Check all decisions</a></p><div class="topic-jumps">')
        for group, cards in groups.items():
            label = f'{GROUPS[group]} · {len(cards)}'
            out.append(f'<a href="#topics-{group}">{label}</a>' if cards else f'<span class="dim">{label}</span>')
        out.append('</div>')
    for group, cards in groups.items():
        if cards:
            if not compact:
                out.append(f'<h3 id="topics-{group}">{GROUPS[group]} · {len(cards)}</h3>')
            out.append('<div class="topic-grid">' + "".join(cards) + '</div>')
    if not any(groups.values()):
        out.append('<p class="dim">No topics have been registered.</p>')
    return "".join(out) + '</section>'


def pulse(board: dict, now, decisions: int) -> str:
    sessions = status_board.current_sessions(status_board.sessions_of(board, now))
    working = sum(s["status"] == "working" for s in sessions)
    found = status_board.queue(board, now)
    waiting = sum(len(found[part]) for part in status_board.WAITING_PARTS)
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
