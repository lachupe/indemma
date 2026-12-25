import html

import status_board
import status_workers
import status_reports
import status_store


def e(value):
    return html.escape(str(value))


def button(data, action, label, ident="", topic=""):
    return (f'<span class="worker-action"><button type="button" data-worker="{action}" data-revision="{data["revision"]}" '
            f'data-job="{e(ident)}" data-scope="{e(topic)}">{e(label)}</button><span role="status"></span></span>')


def ticket_control(board, topic, ticket, live):
    data = board.get("workers")
    if not data:
        return ""
    jobs = [j for j in data["jobs"] if j["ticket"] == ticket["id"]]
    pending = next((j for j in jobs if j["state"] in (*status_workers.ACTIVE, "queued", "review")), None)
    if pending:
        return f'Worker · {e(pending["state"])}'
    if board.get("ticket_checks", {}).get(ticket["id"], ("ready",))[0] != "ready":
        return ""
    if live and ticket.get("status") == "open" and not ticket.get("stage") and ticket.get("owner") in (None, "", "unassigned"):
        return button(data, "queue", "Queue worker", ticket["id"], topic)
    return ""


def topic_jobs(data, now):
    found = {}
    for job in data.get("jobs", []):
        state = job["state"]
        if state in status_workers.ACTIVE:
            group, text = "working", "running"
        elif state == "queued":
            group, text = "queued", "queued"
        elif state == "review":
            group, text = "waiting", "awaiting review"
        else:
            continue
        found.setdefault(job["topic"], []).append((group, job["ticket"] + " · worker " + text))
    return found


def journal(board):
    items = []
    records = {r["id"]: r for r in board.get("records", [])}
    reports = status_reports.linked(board["events"], board.get("main_graph", ""))
    shown = set()
    for event in board["events"]:
        when = status_store.moment(event["at"]).astimezone().strftime("%d %b · %H:%M %Z")
        kind = event["kind"]
        if event.get("worker_run") and kind == "note":
            label = "Worker report"
        elif kind == "topic" or event.get("handoff") and event.get("topic") != "coordinator":
            label = "Progress"
        elif kind in ("answered", "delegated", "verdict"):
            label = "Decision"
        elif kind == "landed":
            sha = event.get("sha")
            if board.get("main_graph") and (sha not in reports or sha in shown):
                continue
            shown.add(sha)
            items.append(status_reports.landing(event, reports.get(sha, []), records, when))
            continue
        else:
            continue
        name = event.get("topic") or event.get("ticket") or event.get("branch", "")
        text = event.get("text") or event.get("landed", "")
        if kind == "verdict":
            label = e(event.get("verdict", "Decision").capitalize())
            name = event.get("ticket", name)
            if name in records and (title := status_board.ticket_title(records[name])):
                name += " · " + title
        details = ""
        if label == "Progress" and (event.get("done") or event.get("doing")):
            text = event.get("done") or event["doing"]
            extra = [("Now", event.get("doing") if event.get("done") else ""), ("Next", event.get("next")),
                     ("Reported blocker", status_board.blocker(event))]
            lines = "".join(f'<p><b>{title}</b> {e(value)}</p>' for title, value in extra if value)
            if lines:
                details = f'<details><summary>Team notes at the time</summary>{lines}</details>'
        body = f'<p class="entry-text">{e(text)}</p>' if text else ""
        items.append(f'<article class="card"><div class="dim">{e(when)} · {label}</div><b>{e(name)}</b>'
                     f'{body}{details}</article>')
    return '<section id="journal-feed"><h2>Project journal</h2>' + ("".join(reversed(items[-40:])) or "<p>No updates yet.</p>") + "</section>"


STYLE = """
.worker-action {display:inline-flex;flex-wrap:wrap;gap:.4rem;align-items:center;margin:.25rem .4rem .25rem 0;max-width:100%}
.worker-action button {min-height:44px}
.worker-action [role=status] {overflow-wrap:anywhere}
.report img {display:block;width:min(100%,32rem);height:auto;margin:.6rem 0;border-radius:.5rem}
.report {padding:.6rem 0}
.report + .report {border-top:1px solid var(--line)}
.report h3 {margin:.3rem 0}
#journal-feed {overflow-wrap:anywhere}
"""

SCRIPT = """
document.addEventListener("click", async ev => {
  const b = ev.target.closest("[data-worker]");
  if (!b) return;
  const d = b.dataset, note = b.parentElement.querySelector("[role=status]");
  const payload = {token:token(), action:d.worker, revision:Number(d.revision), id:d.job, topic:d.scope, ticket:d.job};
  b.disabled = true;
  try {
    const reply = await boardFetch("/workers", {method:"POST", headers:{"Content-Type":"application/json"}, body:JSON.stringify(payload)});
    note.textContent = await reply.text();
    if (reply.ok) {
      await again();
    }
  } catch { note.textContent = "Check the board before retrying."; }
  finally { b.disabled = false; }
});
"""
