import hashlib
import html
import re

import status_board
import status_messages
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


ISSUES_SHOWN = 5
GROUPS = {"decision": "Needs your decision", "working": "Working now", "queued": "Queued",
          "waiting": "Waiting on agents", "inactive": "Inactive"}


def topic_activity(board, row, compact=False):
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
        lines.append(f'<a href="#waits-on-you">Answer on For you</a> · {e(status_board.brief(questions[0]["text"], 140))}')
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
        lines.append(e(description))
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
    if ready and not compact:
        links = [f'<a href="#{key("focus", name)}-{e(t["id"])}">{e(t.get("priority") or "")} {e(t["id"])}</a>'
                 for t in ready[:4]]
        lines.append(f'<b>Ready for pickup · {len(ready)}</b> ' + " · ".join(links))
    if held and not compact:
        label = "Track blocked" if len(held) == len(remaining) and "working" not in signals else "Tickets on hold"
        lines.append(f'<b>{label} · {len(held)}</b> ' + " · ".join(
            f'<a href="#{key("focus", name)}-{e(t["id"])}">{e(t["id"])}</a> {e(checks[t["id"]][1])}' for t in held[:3]))
    priorities = [t.get("priority") for t in row["tickets"] if t["column"] != "closed"]
    spread = " · ".join(f"{p} × {priorities.count(p)}" for p in status_priority.LEVELS if p in priorities)
    if compact and not lines and (ready or held):
        lines.append(f"{len(ready)} ready for pickup · {len(held)} on hold")
    if not lines:
        lines.append('No current work reported' if priorities or not row["tickets"] else 'All listed tickets closed')
    if not compact:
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
           f'<p class="topic-counts">{counts["active"] + counts["verification"]} unfinished ({counts["verification"]} to verify) · {counts["done"]} done</p>'
           if row["tickets"] else ""]
    if scope == "summary":
        return "".join(out) + '</article>'
    out += [status_work.control(board, name, live, closed=bool(row["tickets"]) and counts["done"] == len(row["tickets"]))]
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
    resting = 0
    for row in status_board.topic_reports(board, now):
        group, signals = topic_activity(board, row, compact)
        if compact and group == "inactive":
            resting += 1
            continue
        groups[group].append(topic_card(board, row, now, scope, group, signals, live))
    rest = f'<a href="#topics" class="dim">{resting} inactive on the Topics tab</a>' if compact and resting else ""
    out = [f'<section id="{scope}-reports"><div class="section-head"><h2>{"Topics being worked on" if compact else "Topics"}</h2>{rest}</div>']
    if not compact:
        out.append('<div class="topic-jumps">')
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
        out.append('<p class="dim">No topic is being worked on right now.</p>' if resting else '<p class="dim">No topics have been registered.</p>')
    return "".join(out) + '</section>'


def service_line(board: dict, now, decisions: int) -> str:
    service = board.get("service", {})
    state = service.get("state", "unmanaged")
    service_label = {"online": "Online", "starting": "Starting", "degraded": "Sync delayed", "offline": "Stopped",
                     "unmanaged": "Temporary server"}.get(state, "Unknown")
    coordinator = service.get("coordinator", {})
    dispatch = ("automatic, " + coordinator.get("state", "idle")) if coordinator.get("enabled") else "manual"
    sync = service.get("last_sync")
    sync_label = status_board.relative(status_store.moment(sync), now) if sync else "not confirmed"
    wanted = (f'<a class="wants-you" href="#acceptance"><strong>{decisions}</strong> for you to check or decide</a>' if decisions
              else '<span class="dim">Nothing waits on you</span>')
    return (f'<section id="project-pulse"><p class="service-line">{wanted} · Board {e(service_label.lower())}, '
            f'synced {e(sync_label)} · Coordinator {e(dispatch)}</p></section>')


SESSION_STATES = ("working", "waiting", "blocked", "idle")


def session_stats(board: dict, now) -> str:
    found = status_board.sessions_of(board, now)
    current = status_board.current_sessions(found)
    places = sorted({one["place"] for one in current}) or ["—"]
    table = {place: dict.fromkeys(SESSION_STATES, 0) for place in places}
    agents: dict[str, int] = {}
    for one in current:
        state = one.get("status", "idle")
        table[one["place"]][state if state in SESSION_STATES else "idle"] += 1
        agent = status_board.session_agent(one).split(" · ")[0] or "unknown agent"
        agents[agent] = agents.get(agent, 0) + 1
    head = "".join(f'<th scope="col" class="number">{e(state.capitalize())}</th>' for state in SESSION_STATES)
    rows = "".join(f'<tr><th scope="row">{e(place)}</th>' + "".join(f'<td class="number">{counts[state]}</td>' for state in SESSION_STATES)
                   + f'<td class="number"><b>{sum(counts.values())}</b></td></tr>' for place, counts in table.items())
    total = "".join(f'<td class="number"><b>{sum(row[state] for row in table.values())}</b></td>' for state in SESSION_STATES)
    unknown = sum(one.get("status") == "unknown" for one in found)
    closed = sum(one.get("status") == "closed" for one in found)
    by_agent = " · ".join(f"{e(name)} {count}" for name, count in sorted(agents.items(), key=lambda pair: -pair[1]))
    return (f'<section id="session-stats"><div class="section-head"><h2>Sessions</h2>'
            f'<span class="dim">{len(current)} open · {sum(one.get("status") == "working" for one in current)} working</span></div>'
            '<div class="table-wrap"><table aria-label="Sessions by machine and state"><thead><tr><th scope="col">Machine</th>'
            f'{head}<th scope="col" class="number">Open</th></tr></thead><tbody>{rows}'
            f'<tr class="total"><th scope="row">All</th>{total}<td class="number"><b>{len(current)}</b></td></tr></tbody></table></div>'
            f'<p class="dim">{by_agent or "No session reports"} · {unknown} unconfirmed · {closed} archived</p></section>')


NEEDS_USER = re.compile(r"\b(?:needs?|waiting on|waits? (?:on|for)|asks?|for)\s+(?:a\s+|the\s+)?user(?:'s)?\b|^\s*user\s*:", re.I)


def needs_user(issue: dict) -> bool:
    return bool(NEEDS_USER.search(issue.get("text", "")))


def issue_card(issue: dict, targets: dict, live: bool) -> str:
    assignment = issue.get("assignment") or {}
    resolution = assignment.get("resolution", {})
    state = resolution.get("state", "pending")
    out = [f'<details class="issue" id="issue-{issue["key"]}"><summary><b>{e(issue["title"])}</b> '
           f'<span class="dim">{e(status_board.brief(issue["text"], 110))}</span></summary><p>{e(issue["text"])}</p>']
    if assignment:
        owner = assignment.get("address") or targets.get(assignment["to"], assignment["to"])
        out.append(f'<p>With {e(owner)} · {e(state)}</p>')
        replies = assignment.get("responses", [])
        update = resolution.get("text") or (replies[-1]["text"] if replies else "")
        if update:
            out.append(f'<p>{e(status_board.brief(update, 260))}</p>')
    if live:
        out.append(f'<div class="alert-actions" id="alert-{issue["key"]}" data-alert="{issue["key"]}">')
        out.append('<span class="dim">Seen</span>' if issue["acknowledged"] else
                   '<button type="button" class="quiet" data-alert-action="acknowledge">Mark seen</button>')
        if not issue.get("investigation") and (not assignment or state in ("done", "superseded")):
            out.append('<select aria-label="Hand to"><option value="">Hand to…</option>')
            out.extend(f'<option value="{e(ident)}">{e(name)}</option>' for ident, name in targets.items())
            out.append('</select><button type="button" data-alert-action="clarify">Send</button>')
        out.append('<span role="status" class="dim"></span></div>')
    return "".join(out) + "</details>"


def user_blockers(board: dict, now) -> list[dict]:
    return [issue for issue in status_board.attention(board, now) if needs_user(issue)]


def issues(board: dict, now, live: bool = False, found: list[dict] | None = None) -> str:
    def seen(issue):
        return issue["acknowledged"] and ((issue.get("assignment") or {}).get("resolution") or {}).get("state") != "blocked"

    found = sorted(user_blockers(board, now) if found is None else found, key=lambda i: 2 if seen(i) else 0 if i["acknowledged"] else 1)
    if not found:
        return ""
    fresh = [i for i in found if not seen(i)]
    out = [f'<section id="issues"><div class="section-head"><h2>Blocked on your input</h2><span class="dim">{len(fresh)} new · {len(found)} open</span></div>']
    targets = status_board.alert_targets(board, now) if live else {}
    cards = [issue_card(issue, targets, live) for issue in found]
    first = min(len(fresh), ISSUES_SHOWN)
    out.extend(cards[:first])
    if cards[first:]:
        out.append(f'<details id="more-issues"><summary>{len(fresh) - first} new · {len(found) - len(fresh)} seen</summary>' + "".join(cards[first:]) + '</details>')
    return "".join(out) + '</section>'
