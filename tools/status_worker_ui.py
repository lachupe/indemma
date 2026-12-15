import html
import time

import status_capacity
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
        return f'<a href="#workers">Worker · {e(pending["state"])}</a>'
    if live and ticket.get("status") == "open" and not ticket.get("stage") and ticket.get("owner") in (None, "", "unassigned"):
        return button(data, "queue", "Queue worker", ticket["id"], topic)
    return ""


def usage(job, now):
    if not job.get("started"):
        return ""
    minutes = max(0, int((job.get("finished", now) - job["started"]) / 60))
    estimate = f' · estimate {job["estimate"]} min' if job.get("estimate") else ""
    tokens = f' · {job.get("input", 0):,} fresh input · {job.get("output", 0):,} output · {job.get("cached", 0):,} cached' if job.get("metered") else ""
    return f'{e(job["provider"])} · {e(job["model"])} · {minutes} min elapsed{estimate}{tokens}'


def panel(board, live):
    data = board.get("workers")
    if not data:
        return '<section id="worker-limits"><h2>Workers</h2>Controls are available on the local Arch service.</section>'
    settings = data["settings"]
    now = time.time()
    active = sum(j["state"] in status_workers.ACTIVE for j in data["jobs"])
    reason = data.get("reason", "Starting") if now - data.get("checked", 0) < 120 else "Controller has no recent check"
    used = status_workers.consumed(data["jobs"], now)
    out = [f'<section id="worker-limits"><h2>Workers</h2><p><b>{active} managed · {data.get("external", 0)} other workers · '
           f'{settings["limit"]} limit</b> · {e(reason)}</p><p>{used:,} / {settings["budget"]:,} tokens spent or reserved over five hours'
           f' · {data.get("free_gb", "—")} GB free</p>']
    for provider, value in data.get("capacity", {}).items():
        out.append(f'<p class="dim">{e(status_capacity.describe(provider, value, now))}</p>')
    if live:
        out.append('<div class="worker-settings">')
        for name, label, options in (("limit", "Parallel workers", [0, 1, 2]), ("reserve", "Provider reserve (%)", [10, 20, 30, 40, 50]),
                                     ("budget", "Five-hour token budget", [50000, 100000, 200000, 400000, 800000]),
                                     ("claude", "Providers", [False, True])):
            out.append(f'<label>{label}<select name="{name}">')
            for option in sorted(set(options + [settings[name]])):
                shown = ("Codex + Claude" if option else "Codex") if name == "claude" else ("Pause new work" if not option else f"{option:,}")
                selected = " selected" if settings[name] == option else ""
                out.append(f'<option value="{int(option)}"{selected}>{shown}</option>')
            out.append("</select></label>")
        out.append(button(data, "settings", "Apply limits") + "</div>")
    out.append('<p class="dim">Limits apply to new starts. Cached reads are separate. Missing usage reserves the full allocation. '
               'A Codex weekly reading alone allows at most one Codex worker. Select an open ticket in <a href="#topics">Topics</a> to queue work.</p></section>')
    out.append('<section id="worker-jobs"><h2>Assignments</h2>')
    history = sorted([j for j in data["jobs"] if j.get("state") in ("cancelled", "reviewed")], key=lambda j:j["finished"], reverse=True)
    jobs = [j for j in data["jobs"] if j["state"] in (*status_workers.ACTIVE, "queued", "review")] + history[:10]
    if not jobs:
        out.append('<p class="dim">No assignments yet.</p>')
    for job in jobs:
        state = job["state"]
        out.append(f'<article class="card"><b>{e(job["ticket"])} · {e(job["topic"])}</b> · {e(state)}'
                   f'<div class="dim">{usage(job, now)}</div>')
        if job.get("branch"):
            out.append(f'<code>{e(job["branch"])}</code>')
        if state == "queued" and job.get("hold"):
            out.append(f'<p class="alert">{e(job["hold"])}</p>')
        if job.get("report") or job.get("stop"):
            out.append(f'<p class="entry-text">{e(job.get("stop") or job["report"])}</p>')
        if live and state == "queued":
            out.append(button(data, "first", "Move first", job["id"]) + button(data, "cancel", "Remove", job["id"]))
        if live and state == "review":
            out.append(button(data, "reviewed", "Archive report", job["id"]))
        out.append("</article>")
    return "".join(out) + "</section>"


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
        elif kind == "message_state" and event.get("state") == "blocked":
            label = "Blocked"
        else:
            continue
        name = event.get("topic") or event.get("ticket") or event.get("branch", "")
        text = event.get("text") or event.get("landed", "")
        items.append(f'<article class="card"><div class="dim">{e(when)} · {label}</div><b>{e(name)}</b>'
                     f'<p class="entry-text">{e(text)}</p></article>')
    return '<section id="journal-feed"><h2>Project journal</h2>' + ("".join(reversed(items[-40:])) or "<p>No updates yet.</p>") + "</section>"


STYLE = """
.worker-settings {display:flex;align-items:end;gap:.8rem;flex-wrap:wrap}
.worker-settings select {display:block;background:var(--wash);color:var(--ink);border:1px solid var(--line);border-radius:6px;padding:.5rem;font:inherit;min-height:44px}
.worker-action {display:inline-flex;flex-wrap:wrap;gap:.4rem;align-items:center;margin:.25rem .4rem .25rem 0;max-width:100%}
.worker-action button {min-height:44px}
.worker-action [role=status] {overflow-wrap:anywhere}
.report img {display:block;width:min(100%,32rem);height:auto;margin:.6rem 0;border-radius:.5rem}
.report {padding:.6rem 0}
.report + .report {border-top:1px solid var(--line)}
.report h3 {margin:.3rem 0}
#journal-feed, #worker-jobs {overflow-wrap:anywhere}
"""

SCRIPT = """
document.addEventListener("change", ev => {
  const box = ev.target.closest(".worker-settings");
  if (box) box.dataset.editing = "yes";
});
document.addEventListener("click", async ev => {
  const b = ev.target.closest("[data-worker]");
  if (!b) return;
  const d = b.dataset, note = b.parentElement.querySelector("[role=status]");
  const payload = {token:token(), action:d.worker, revision:Number(d.revision), id:d.job, topic:d.scope, ticket:d.job};
  const form = b.closest(".worker-settings");
  if (form) {
    payload.settings = Object.fromEntries([...form.querySelectorAll("select")].map(s=>[s.name,Number(s.value)]));
    payload.settings.claude = Boolean(payload.settings.claude);
  }
  b.disabled = true;
  try {
    const reply = await boardFetch("/workers", {method:"POST", headers:{"Content-Type":"application/json"}, body:JSON.stringify(payload)});
    note.textContent = await reply.text();
    if (reply.ok) {
      if (form) delete form.dataset.editing;
      await again();
    }
  } catch { note.textContent = "Check Workers before retrying."; }
  finally { b.disabled = false; }
});
"""
