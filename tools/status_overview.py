import datetime
import hashlib
import html
import re

import status_board
import status_messages
import status_store
import status_priority
import status_work
import status_accept


def e(value) -> str:
    return html.escape(str(value), quote=True)


def key(prefix: str, value: str) -> str:
    return prefix + "-" + hashlib.sha256(value.encode()).hexdigest()[:16]


def linked(text) -> str:
    return status_board.TICKET.sub(lambda m: f'<a href="/ticket/{m[0]}" target="_blank" rel="noopener">{m[0]}</a>', e(text))


def elapsed(at, now) -> str:
    return (f'<time datetime="{at.isoformat()}" title="{at.astimezone().strftime("%Y-%m-%d %H:%M %Z")}">'
            f'{status_board.relative(at, now)}</time>')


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
    for row in status_board.topic_reports(board, now):
        group, signals = topic_activity(board, row, compact)
        if compact and row["level"] != "goal" and group == "inactive":
            continue
        groups[group].append(topic_card(board, row, now, scope, group, signals, live))
    out = [f'<section id="{scope}-reports"><h2>{"Topic progress" if compact else "Topics"}</h2>']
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
        out.append('<p class="dim">No topics have been registered.</p>')
    return "".join(out) + '</section>'


def pulse(board: dict, now, decisions: int) -> str:
    sessions = status_board.current_sessions(status_board.sessions_of(board, now))
    working = sum(s["status"] == "working" for s in sessions)
    found = status_board.queue(board, now)
    waiting = sum(len(found[part]) for part in status_board.WAITING_PARTS)
    waiting += sum(len(package["rows"]) for package in status_board.where(board, now)["plan"])
    issues = [i for i in status_board.attention(board, now) if not i.get("team")]
    service = board.get("service", {})
    state = service.get("state", "unmanaged")
    service_label = {"online": "Online", "starting": "Starting", "degraded": "Sync delayed", "offline": "Stopped",
                     "unmanaged": "Temporary server"}.get(state, "Unknown")
    coordinator = service.get("coordinator", {})
    dispatch = ("automatic, " + coordinator.get("state", "idle")) if coordinator.get("enabled") else "manual"
    sync = service.get("last_sync")
    sync_label = status_board.relative(status_store.moment(sync), now) if sync else "not confirmed"
    return ('<section id="project-pulse"><div class="pulse-grid">'
            f'<a href="#sessions"><strong>{len(sessions)}</strong> sessions · {working} working</a>'
            f'<a href="#waits-on-you"><strong>{decisions}</strong> for you</a>'
            f'<a href="#issues"><strong>{len(issues)}</strong> issues</a>'
            f'<a href="#landing"><strong>{waiting}</strong> waiting to land</a></div>'
            f'<p class="service-line">Board {e(service_label.lower())}, synced {e(sync_label)} · Coordinator {e(dispatch)}</p></section>')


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


def issues(board: dict, now, live: bool = False) -> str:
    def seen(issue):
        return issue["acknowledged"] and ((issue.get("assignment") or {}).get("resolution") or {}).get("state") != "blocked"

    found = sorted((i for i in status_board.attention(board, now) if not i.get("team")), key=lambda i: 2 if seen(i) else 0 if i["acknowledged"] else 1)
    fresh = [i for i in found if not seen(i)]
    out = [f'<section id="issues"><div class="section-head"><h2>Blockers</h2><span class="dim">{len(fresh)} new · {len(found)} open</span></div>']
    if not found:
        out.append('<p class="dim">None reported.</p>')
    targets = status_board.alert_targets(board, now) if live else {}
    cards = [issue_card(issue, targets, live) for issue in found]
    first = min(len(fresh), ISSUES_SHOWN)
    out.extend(cards[:first])
    if cards[first:]:
        out.append(f'<details id="more-issues"><summary>{len(fresh) - first} new · {len(found) - len(fresh)} seen</summary>' + "".join(cards[first:]) + '</details>')
    return "".join(out) + '</section>'


STATE_RANK = {"waits on the user": 0, "baking": 1, "waiting for a gate": 2, "testing": 3, "waiting to land": 4,
              "being coded": 5, "waiting for a slot": 6, "waiting for a worker": 7, "waiting for review": 8}
STATE_CLASS = {"waits on the user": "blocked", "baking": "working", "waiting for a gate": "working",
               "testing": "working", "waiting to land": "queued", "being coded": "working",
               "waiting for a slot": "queued", "waiting for a worker": "queued", "waiting for review": "queued"}


def work_names(board: dict) -> dict[str, str]:
    names = {event["session"]: event["name"] for event in board.get("events", [])
             if event.get("session") and event.get("name")}
    for machine in board.get("machines", []) or []:
        for one in machine.get("sessions", []) or []:
            if one.get("id") and one.get("name"):
                names[one["id"]] = one["name"]
    return names


def record_since(board: dict, row: dict, stage, now) -> datetime.datetime | None:
    best = None
    for event in board.get("events", []):
        if event.get("ticket") != row["id"] or not event.get("at"):
            continue
        at = status_store.moment(event["at"])
        if event.get("kind") == "stage" and status_board.task_index.canonical_stage(event.get("stage")) == stage:
            best = at if best is None or at > best else best
        elif event.get("kind") == "status" and event.get("status") == row.get("status"):
            best = at if best is None or at > best else best
    if best:
        return best
    assignment = row.get("assignment") or {}
    if isinstance(assignment, dict) and assignment.get("started"):
        try:
            return status_store.moment(str(assignment["started"]))
        except (TypeError, ValueError):
            pass
    created = (board.get("created") or {}).get(row["id"])
    if created:
        return datetime.datetime.fromtimestamp(float(created), datetime.timezone.utc)
    return None


def ticket_work(board: dict, now) -> dict[str, dict]:
    records = board.get("records", [])
    rows = {row["id"]: row for row in records}
    events = board.get("events", [])
    names = work_names(board)
    found: dict[str, dict] = {}
    found_slices = status_board.slices(events)

    def add(ident: str, state: str, since, detail: str = "") -> None:
        row = rows.get(ident)
        if not row or row.get("status") in status_board.task_index.FINAL:
            return
        entry = found.setdefault(ident, {"state": state, "since": since, "details": []})
        if STATE_RANK[state] < STATE_RANK[entry["state"]]:
            entry["state"], entry["since"] = state, since
        elif state == entry["state"] and since and (entry["since"] is None or since > entry["since"]):
            entry["since"] = since
        if detail and detail not in entry["details"]:
            entry["details"].append(detail)

    def session_detail(raw, names_map) -> str:
        if not raw or raw == "unknown":
            return ""
        return "session " + names_map.get(raw, raw[:8])

    queued = status_board.queue(board, now)
    for part in ("waiting", status_board.BAKE_PART):
        for item in queued.get(part, []) or []:
            since = now - datetime.timedelta(hours=float(item.get("hours", 0)))
            detail = session_detail(item.get("session_id") or item.get("session"), names)
            for ident in item.get("tickets", []) or []:
                add(ident, "waiting to land", since, detail)
    for item in queued.get("job queue", []) or []:
        state = "waiting to land" if item.get("kind") == "landing" else "waiting for a slot"
        since = now - datetime.timedelta(hours=float(item.get("hours", 0)))
        detail = session_detail(item.get("session_id") or item.get("session"), names)
        for ident in item.get("tickets", []) or []:
            add(ident, state, since, detail)
    for item in queued.get("in progress", []) or []:
        kind, activity = item.get("kind", ""), item.get("activity", "")
        if activity == "Waiting":
            state = "waiting to land" if kind == "landing" else "waiting for a slot"
        elif activity == "Baking":
            state = "baking"
        elif activity in ("Testing", "Taking screenshots"):
            state = "testing"
        elif kind == "landing":
            state = "waiting to land"
        elif kind == "bake":
            state = "baking"
        elif kind in ("tests", "screenshots"):
            state = "testing"
        else:
            continue
        since = now - datetime.timedelta(hours=float(item.get("hours", 0)))
        detail = session_detail(item.get("session_id") or item.get("session"), names)
        for ident in item.get("tickets", []) or []:
            add(ident, state, since, detail)

    for machine in board.get("machines", []) or []:
        if not status_board.live_machine(machine, now):
            continue
        try:
            at = status_store.moment(machine["at"]) if machine.get("at") else now
        except (TypeError, ValueError):
            at = now
        for run in machine.get("runs", []) or []:
            if not isinstance(run, dict):
                continue
            branches = run.get("branches") or []
            ids = status_board.branch_tickets(board, found_slices, branches)
            if not ids:
                continue
            kind, waiting_for = run.get("kind", ""), run.get("for", "")
            seconds = run.get("wait_seconds") if waiting_for and "wait_seconds" in run else run.get("seconds", 0)
            try:
                since = at - datetime.timedelta(seconds=float(seconds or 0))
            except (TypeError, ValueError):
                since = at
            if waiting_for:
                if kind == "gate" or "gate" in str(waiting_for):
                    state = "waiting for a gate"
                elif kind == "package":
                    state = "waiting to land"
                elif kind in ("bake", "trial bake"):
                    state = "baking"
                elif kind in ("tests", "screenshots", "tool", "import", "preview"):
                    state = "testing"
                else:
                    state = "being coded"
            elif kind in ("bake", "trial bake", "package"):
                state = "baking"
            elif kind in ("gate", "tests", "screenshots", "import", "preview", "tool"):
                state = "testing"
            elif kind:
                state = "being coded"
            else:
                continue
            detail = session_detail(run.get("session"), names)
            for ident in ids:
                add(ident, state, since, detail)

    waits = status_board.waits_on_user(records)
    waiting = {row["id"]: row["id"] for rows in waits.values() for row in rows}
    question_since = {}
    for question in status_messages.Messages(events).open_questions():
        ident = question.get("about")
        if status_messages.waits_on_user(question) and ident in rows and question.get("at"):
            waiting.setdefault(ident, ident)
            at = status_store.moment(question["at"])
            if ident not in question_since or at < question_since[ident]:
                question_since[ident] = at
    for row in records:
        ident = row["id"]
        if row.get("status") in status_board.task_index.FINAL:
            continue
        stage = status_board.task_index.canonical_stage(row.get("stage"))
        column = status_board.column(row)
        if ident in waiting:
            state = "waits on the user"
        elif column == "baking":
            state = "baking"
        elif stage in ("handed-over", "package"):
            state = "waiting to land"
        elif stage == "in-progress":
            state = "being coded"
        elif stage == "user":
            state = "waits on the user"
        else:
            continue
        add(ident, state, question_since.get(ident) or record_since(board, row, stage, now))

    worker_states = {"queued": ("waiting for a worker", "worker queued"),
                     "review": ("waiting for review", "worker review")}
    for job in (board.get("workers") or {}).get("jobs", []) or []:
        state = job.get("state")
        base, label = worker_states.get(state, ("being coded", "worker running" if state in ("starting", "running") else ""))
        ident = job.get("ticket")
        if not label or ident not in rows:
            continue
        if ident in found:
            add(ident, found[ident]["state"], found[ident]["since"], label)
            continue
        stamp = job.get({"queued": "queued", "review": "finished"}.get(state, "started")) or job.get("queued") or job.get("started")
        since = None
        if stamp is not None:
            try:
                since = datetime.datetime.fromtimestamp(float(stamp), datetime.timezone.utc)
            except (TypeError, ValueError):
                since = None
        add(ident, base, since, label)
    for one in status_board.current_sessions(status_board.sessions_of(board, now)):
        linked = set()
        last = one.get("last") or {}
        for field in ("ticket", "about"):
            if last.get(field) in found:
                linked.add(last[field])
        if last.get("branch"):
            linked.update(ident for ident in status_board.branch_tickets(board, found_slices, [last["branch"]])
                          if ident in found)
        current = str(one.get("current", ""))
        for ident in status_board.TICKET.findall(current):
            if ident in found:
                linked.add(ident)
        linked.update(ticket["id"] for ticket in one.get("backlog", []) if ticket.get("id") in found)
        detail = "session " + status_board.session_name(one)
        for ident in linked:
            if detail not in found[ident]["details"]:
                found[ident]["details"].append(detail)
    for ident, entry in found.items():
        assignment = rows[ident].get("assignment") or {}
        if isinstance(assignment, dict):
            label = assignment.get("name") or assignment.get("session") or ""
            if label:
                detail = session_detail(label, names)
                if detail and detail not in entry["details"]:
                    entry["details"].append(detail)
    return found


def work_groups(board: dict, found: dict[str, dict]) -> list[tuple[str, list[str]]]:
    listed = status_board.tracks(board.get("goals", ""), board.get("records", []))
    goal_of, topic_of, order = {}, {}, {}
    for index, row in enumerate(listed):
        for ticket in row.get("tickets", []):
            ident = ticket.get("id")
            if not ident:
                continue
            if row["level"] == "goal":
                goal_of.setdefault(ident, row["name"])
                order.setdefault(("goal", row["name"]), index)
            else:
                topic_of.setdefault(ident, row["name"])
                order.setdefault(("topic", row["name"]), index)
    grouped: dict[tuple[str, str], list[str]] = {}
    for ident in found:
        goal, topic = goal_of.get(ident, ""), topic_of.get(ident, "")
        if goal and topic:
            key = (goal, topic)
        elif goal:
            key = (goal, "")
        elif topic:
            key = ("Topics", topic)
        else:
            key = ("Other work", "")
        grouped.setdefault(key, []).append(ident)
    def sort_key(pair):
        (goal, topic), _ = pair
        rank = order.get(("goal", goal), order.get(("topic", topic), 9999))
        return (rank, goal.casefold(), topic.casefold())
    return [(f"{goal} · {topic}" if topic else goal, sorted(ids, key=lambda i: (found[i]["state"] != "waits on the user",
                                                                             found[i]["state"], i)))
            for (goal, topic), ids in sorted(grouped.items(), key=sort_key)]


def work(board: dict, now, live: bool = False) -> str:
    found = ticket_work(board, now)
    rows = {row["id"]: row for row in board.get("records", [])}
    out = ['<section id="work"><div class="section-head"><h2>What is being worked on</h2>'
           f'<span class="dim">{len(found)} tickets</span></div>']
    if not found:
        out.append('<p class="dim">Nothing is being worked on.</p>')
    for label, ids in work_groups(board, found):
        out.append(f'<div class="work-group"><h3>{e(label)}</h3>')
        for ident in ids:
            row, entry = rows[ident], found[ident]
            since = entry.get("since")
            state = entry["state"]
            time = f' <span class="dim">since {elapsed(since, now)}</span>' if since else ' <span class="dim">since unknown</span>'
            detail = " · ".join(entry.get("details", []))
            out.append(f'<div class="work-item" id="{key("work", ident)}">'
                       f'<span class="chip">{linked(ident)}</span> '
                       f'{status_priority.control(row, False)} <span class="work-title">{e(status_board.ticket_title(row))}</span> '
                       f'<span class="state state-{STATE_CLASS[state]}">{e(state)}</span>{time}'
                       + (f' <span class="dim">· {e(detail)}</span>' if detail else "")
                       + f' {status_accept.goto(row.get("rooms", []))}'
                       + f'{status_accept.thumbs(ident, row.get("pictures", []), small=True)}</div>')
        out.append("</div>")
    out.append("</section>")
    sessions = status_board.current_sessions(status_board.sessions_of(board, now))
    shown = {detail for entry in found.values() for detail in entry.get("details", [])}
    loose = []
    for one in sorted(sessions, key=lambda s: (s.get("status") != "working", s.get("name") or "")):
        if "session " + status_board.session_name(one) in shown:
            continue
        loose.append(f'{e(status_board.session_name(one))} ({e(one.get("status", "unknown"))})')
    text = "Sessions without a ticket: " + (" · ".join(loose) if loose else "none")
    out.append(f'<section id="sessions"><p class="dim session-line">{text}</p></section>')
    return "".join(out)
