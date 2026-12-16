import hashlib
import html

import status_board
import status_messages
import status_store


def requests(events):
    result = {}
    for entry in status_messages.Messages(events).entries:
        action = entry.get("work_action")
        if (entry.get("actor") == "user" and entry.get("request") and entry.get("to") == "coordinator"
                and action in ("topic", "next")):
            result[(action, entry.get("about") if action == "next" else entry.get("topic"))] = entry
    return result


def active(entry):
    return entry and entry.get("resolution", {}).get("state") not in ("done", "superseded")


def revision(entry):
    return hashlib.sha256(repr((entry.get("id"), entry.get("resolution", {}).get("state"))).encode()).hexdigest()[:16]


def apply(board, data, write):
    action, topic, ticket = (data.get(key, "") for key in ("action", "topic", "ticket"))
    if action not in ("topic", "next") or not isinstance(topic, str) or not isinstance(ticket, str):
        return 400, "Invalid work request"
    if not topic or (action == "next") != bool(ticket):
        return 400, "Select a topic or ticket"
    if not isinstance(data.get("withdraw", False), bool):
        return 400, "Invalid action"
    withdraw = data.get("withdraw") is True
    key = (action, ticket or topic)
    def fields(events):
        current = requests(events)
        prior = current.get(key, {})
        if revision(prior) != data.get("revision"):
            raise ValueError("Request changed. Refresh and check its status.")
        author = status_messages.author(True)
        if withdraw:
            if not active(prior) or prior.get("topic") != topic:
                raise ValueError("This request is no longer active.")
            return {**author, "of": prior["id"], "state": "superseded",
                    "text": "Priority request withdrawn. Leave work already running intact."}
        if active(prior):
            raise ValueError("Already requested.")
        if action == "next" and any(k[0] == "next" and active(v) for k, v in current.items()):
            raise ValueError("Another ticket is already next. Withdraw it on Overview first.")
        rows = status_board.topic_reports({**board, "events": events}, status_store.now())
        row = next((r for r in rows if r["name"] == topic), None)
        if not row:
            raise ValueError("Topic no longer listed.")
        if row["tickets"] and all(t["column"] == "closed" for t in row["tickets"]):
            raise ValueError("This topic has no open tickets.")
        target = next((t for t in row["tickets"] if t["id"] == ticket), None)
        if ticket and (not target or target["column"] in ("closed", "unknown")):
            raise ValueError("Ticket no longer open on this topic.")
        task = f"Do {ticket} next when eligible" if ticket else f"Prioritize the next eligible work on {topic}"
        text = (task + ". Coordinate with the owner. Respect dependencies, current approvals and running jobs. "
                "Check the request is still open before acting. Report working or blocked with a reason. "
                "Resolve with evidence when the agreed work is taken up. Use only the managed worker queue for new assignments.")
        return {**author, "id": status_messages.ident(), "to": "coordinator", "work_action": action,
                "topic": topic, "about": ticket, "request": True, "text": text}

    try:
        written = write("message_state" if withdraw else "message", fields)
    except ValueError as error:
        return 409, str(error)
    if not written:
        return 500, "Could not save your request"
    return 200, "Withdrawn" if withdraw else "Sent to coordinator"


def control(board, topic, live, ticket="", closed=False):
    action = "next" if ticket else "topic"
    entry = board.get("work", {}).get((action, ticket or topic), {})
    pending = active(entry)
    label = "Do next" if ticket else "Prioritize topic"
    resolution = entry.get("resolution", {})
    state = resolution.get("state", "pending")
    status = {"pending": "Requested", "working": "Coordinator handling request", "blocked": "Blocked ticket request" if ticket else "Pickup delayed",
              "done": "Handled", "superseded": "Withdrawn"}.get(state, state)
    escape = html.escape
    text = ""
    if entry:
        note = status_board.brief(resolution.get("text", ""), 180)
        text = f'<span><b>{escape(status)}</b> {escape(note)}</span>'
    if not live or (closed and not pending):
        return text
    if pending:
        label = "Withdraw"
        topic = entry["topic"]
    return (f'<div class="work-control">{text}<button type="button" data-work="{action}" data-topic="{escape(topic)}" '
            f'data-item="{escape(ticket)}" data-revision="{revision(entry)}" data-withdraw="{int(bool(pending))}">{label}</button>'
            '<span role="status"></span></div>')


def overview(board, live, focus_key):
    rows = list(board.get("work", {}).values())
    if not rows:
        return ""
    rows.sort(key=lambda r: (bool(active(r)), r.get("resolution", r)["at"]), reverse=True)
    visible = [r for r in rows if active(r)] + [r for r in rows if not active(r)][:3]
    out = ['<section id="work-requests"><h2>Your priorities</h2>']
    for entry in visible:
        topic = entry["topic"]
        ticket = entry.get("about", "")
        name = f"Next · {ticket} · {topic}" if ticket else f"Prioritize · {topic}"
        anchor = focus_key("focus", topic) + ("-" + ticket if ticket else "")
        out.append(f'<div class="work-line"><a href="#{html.escape(anchor)}">{html.escape(name)}</a>'
                   f'{control(board, topic, live, ticket, closed=True)}</div>')
    return "".join(out) + '</section>'
