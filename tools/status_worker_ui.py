import html
import time

import status_board
import status_providers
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
    if board.get("ticket_checks", {}).get(ticket["id"], ("ready",))[0] != "ready":
        return ""
    if live and ticket.get("status") == "open" and not ticket.get("stage") and ticket.get("owner") in (None, "", "unassigned"):
        return button(data, "queue", "Queue worker", ticket["id"], topic)
    return ""


def usage(job, now):
    if not job.get("started"):
        return ""
    minutes = max(0, int((job.get("finished", now) - job["started"]) / 60))
    estimate = f' · estimate {job["estimate"]} min' if job.get("estimate") else ""
    tokens = f' · {job.get("input", 0):,} fresh input · {job.get("output", 0):,} output · {job.get("cached", 0):,} cached' if job.get("metered") else ""
    return f'{e(job.get("nickname", job["provider"]))} ({e(job["provider"])}) · {e(job["model"])} · {minutes} min elapsed{estimate}{tokens}'


def limits(value, now):
    fields = []
    for period in ("5h", "weekly"):
        sample = value.get("windows", {}).get(period)
        if not sample or sample["reset"] <= now:
            fields.append(f"{period} unknown")
            continue
        reset = time.strftime("%d %b %H:%M %Z", time.localtime(sample["reset"]))
        age = int(max(0, now - sample["at"]) / 60)
        fields.append(f'{period} {100 - sample["used"]:g}% left · resets {reset} · {age}m ago')
    return "<br>".join(fields)


def providers(data, live, now, run):
    routes = status_providers.preferences(data)
    disabled = "" if live else " disabled"
    out = ['<div id="provider-order"><h3>Accounts</h3>',
           '<p>Choose the order for each role. If the first choice is unavailable, the next account is tried. '
           'Off excludes an account from that role.</p>']
    if run.get("provider"):
        out.append(f'<p>Coordinator · {e(status_providers.account_name(data, run["provider"]))} · {e(run.get("state", ""))}</p>')
    if "routing" not in data:
        out.append('<p class="dim">Changing the order enables quota checks for coordinator runs. Other edits keep the current assignment.</p>')
    out.append('<div class="provider-settings" id="worker-accounts">')
    for name in status_providers.LABELS:
        title = e(status_providers.account_name(data, name))
        value = data.get("capacity", {}).get(name, {})
        row = data.get("allowances", {}).get(name, status_providers.WORKER_LIMITS)
        count = sum(j["state"] in status_workers.ACTIVE and j["provider"] == name for j in data["jobs"])
        starts, topics = status_providers.worker_usage(data, name, now)
        why = status_providers.worker_status(data, name, value, now, count) if value else "Checking usage"
        if name not in routes["workers"]:
            why = "Off"
        elif not why and row["topics"] is not None and len(topics) >= row["topics"]:
            why = "Existing topics only"
        out.append(f'<article class="provider"><div class="section-head"><h4><b>{title}</b> ({name})</h4>'
                   f'<span class="state">Workers · {e(why or "Available")}</span></div>'
                   f'<div class="dim">{e(status_providers.model(name, value))} · {count} active · {starts} starts · {len(topics)} topics in 5h</div>')
        if value.get("groups"):
            for group, windows in value["groups"].items():
                label = "Gemini" if group == "gemini" else "Claude and GPT"
                out.append(f'<p>{label} · {limits(dict(windows=windows), now)}</p>')
        else:
            out.append(f'<p>{limits(value, now)}</p>')
        out.append('<div class="account-fields">')
        for role in status_providers.ROLES:
            names = routes[role]
            current = names.index(name)+1 if name in names else 0
            out.append(f'<label>{role.title()}<select aria-label="{title} {role}" data-role="{role}" data-name="{name}"{disabled}>')
            for n, label in enumerate(("Off", "First choice", "Second choice", "Third choice", "Fourth choice")):
                out.append(f'<option value="{n}"{" selected" if n == current else ""}>{label}</option>')
            out.append("</select></label>")
        changes = [f'{label} {row[k]}{suffix}' for k, label, suffix in
                   (("parallel", "parallel", ""), ("starts", "starts", ""), ("topics", "topics", ""), ("reserve", "reserve", "%"))
                   if row[k] != status_providers.WORKER_LIMITS[k]]
        summary = " · ".join(changes) or "Shared defaults"
        out.append(f'</div><details id="profile-{name}"><summary>Worker limits and nickname · {summary}</summary>'
                   '<p class="dim">The shared parallel limit still applies. Zero starts pauses this account. '
                   'Leave starts or topics blank for no extra cap. Blank reserve uses the shared default.</p><div class="account-fields">')
        for key, label, maximum in (("parallel", "Max at once", status_providers.MAX_PARALLEL), ("starts", "Starts / 5h", 999),
                                    ("topics", "Topics / 5h", 999), ("reserve", "Reserve override %", 100)):
            number = "" if row[key] is None else row[key]
            placeholder = "Default" if key == "reserve" else "No cap"
            out.append(f'<label>{label}<input type="number" min="0" max="{maximum}" name="{key}" data-account="{name}" '
                       f'aria-label="{title} {label}" value="{number}" placeholder="{placeholder}"'
                       + (" required" if key == "parallel" else "") + disabled + "></label>")
        out.append(f'<label>Nickname<input required maxlength="32" data-nickname="{name}" value="{title}"{disabled}></label>'
                   '</div></details></article>')
    return "".join(out) + "</div></div>"


def topic_jobs(data, now):
    found = {}
    for job in data.get("jobs", []):
        state = job["state"]
        if state in status_workers.ACTIVE:
            group, text = "working", job.get("nickname", job["provider"]) + " · " + state
        elif state == "queued":
            reason = controller_reason(data, now)
            if job.get("hold"):
                reason = job["hold"] + (" · " + reason if reason != "Capacity available" and reason != job["hold"] else "")
            group, text = "queued", "Queued · " + reason
        elif state == "review":
            group, text = "waiting", "Worker report awaiting review"
        else:
            continue
        found.setdefault(job["topic"], []).append((group, job["ticket"] + " · " + text))
    return found


def controller_reason(data, now):
    return data.get("reason", "Starting") if now - data.get("checked", 0) < 120 else "Controller has no recent check"


def panel(board, live):
    data = board.get("workers")
    if not data:
        return '<section id="worker-limits"><h2>Workers</h2>Controls are available on the local Arch service.</section>'
    settings = data["settings"]
    now = time.time()
    active = [j for j in data["jobs"] if j["state"] in status_workers.ACTIVE]
    queued = [j for j in data["jobs"] if j["state"] == "queued"]
    external = status_workers.external_workers(board.get("machines", []), status_store.now())
    reason = controller_reason(data, now)
    used = status_workers.consumed(data["jobs"], now)
    budget = f'{settings["budget"]:,}' if settings["budget"] else "No limit"
    out = [f'<section id="worker-limits"><h2>Workers</h2><p><b>{len(active)} managed · {len(external)} other workers · '
           f'{settings["limit"]} limit</b> · {e(reason)}</p><p>{used:,} / {budget} tokens spent or reserved over five hours'
           f' · {data.get("free_gb", "—")} GB free</p>']
    if not active and not external:
        out.append('<p><b>No workers running</b></p>')
    for job in active:
        out.append(f'<p><b>{e(job.get("nickname", job["provider"]))} · {e(job["state"])}</b> · '
                   f'<a href="#assignment-{e(job["id"])}">{e(job["ticket"])} · {e(job["topic"])}</a>'
                   f' · {e(job["model"])} · worker-{e(job["id"])}</p>')
    for session in external.values():
        out.append(f'<p><b>External worker · {e(status_board.session_name(session))}</b> · '
                   f'{e(session["id"][:8])} · {e(session.get("doing") or ", ".join(session.get("topics", [])))}</p>')
    out.append(f'<p><a href="#worker-jobs">{len(queued)} queued</a> · <a href="#sessions">All sessions, including coordinator and advisors</a></p>')
    out.append('<p class="dim">In <a href="#topics">Topics</a>, open a topic and choose <b>Queue worker</b> to authorize one run.</p></section>'
               '<section id="worker-config" class="worker-settings">')
    if live:
        out.append('<h2>Shared limits</h2><div class="shared-controls">')
        for name, label, options in (("limit", "Parallel workers across all accounts", list(range(status_providers.MAX_PARALLEL + 1))), ("reserve", "Default reserve (%)", [10, 20, 30, 40, 50]),
                                     ("budget", "Five-hour token budget", [0, 50000, 100000, 200000, 400000, 800000])):
            out.append(f'<label>{label}<select name="{name}">')
            for option in sorted(set(options + [settings[name]])):
                shown = f"{option:,}" if option else ("No limit" if name == "budget" else "Pause new work")
                selected = " selected" if settings[name] == option else ""
                out.append(f'<option value="{int(option)}"{selected}>{shown}</option>')
            out.append("</select></label>")
        out.append('</div><p class="dim">Limits apply to new starts. No limit removes local token caps only. '
                   'Provider quotas and time limits still apply.</p>')
    out.append(providers(data, live, now, board.get("service", {}).get("coordinator", {})))
    if live:
        out.append(button(data, "configure", "Save changes"))
    out.append("</section>")
    out.append('<section id="worker-jobs"><h2>Assignments</h2>')
    history = sorted([j for j in data["jobs"] if j.get("state") in ("cancelled", "reviewed")], key=lambda j:j["finished"], reverse=True)
    jobs = active + queued + [j for j in data["jobs"] if j["state"] == "review"] + history[:10]
    if not jobs:
        out.append('<p class="dim">No assignments yet.</p>')
    for job in jobs:
        state = job["state"]
        out.append(f'<article class="card" id="assignment-{e(job["id"])}"><b>{e(job["ticket"])} · {e(job["topic"])}</b> · {e(state)}'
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
.shared-controls {display:flex;align-items:end;gap:.8rem;flex-wrap:wrap}
.worker-settings input,.worker-settings select {display:block;background:var(--wash);color:var(--ink);border:1px solid var(--line);border-radius:6px;padding:.5rem;font:inherit;min-height:44px;max-width:100%}
.provider-settings {display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,24rem),1fr));gap:.8rem;margin-bottom:.75rem}
.provider {min-width:0;border:1px solid var(--line);border-radius:10px;padding:.85rem;overflow-wrap:anywhere}
.provider h4 {font-size:1rem;margin:0;font-weight:400}
.provider .state {white-space:normal}
.provider .dim {font-size:.87rem}
.provider details {border-top:1px solid var(--line);margin-top:.7rem;padding-top:.7rem}
.account-fields {display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,10rem),1fr));gap:.6rem}
.account-fields input,.account-fields select {width:100%;min-width:0}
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
document.addEventListener("input", ev => {
  if (ev.target.matches("input[data-account],input[data-nickname]")) ev.target.closest(".worker-settings").dataset.editing = "yes";
});
const orderedProviders = (form,role) => [...form.querySelectorAll("select[data-role]")].filter(s=>s.dataset.role===role && Number(s.value)).sort((a,b)=>a.value-b.value);
document.addEventListener("change", ev => {
  const box = ev.target.closest(".worker-settings");
  if (box) box.dataset.editing = "yes";
  const picked=ev.target;
  if (!box || !picked.dataset.role) return;
  const order=orderedProviders(box,picked.dataset.role).filter(s=>s!==picked);
  if (Number(picked.value)) order.splice(Number(picked.value)-1,0,picked);
  order.forEach((s,i)=>s.value=String(i+1));
});
document.addEventListener("click", async ev => {
  const b = ev.target.closest("[data-worker]");
  if (!b) return;
  const d = b.dataset, note = b.parentElement.querySelector("[role=status]");
  const payload = {token:token(), action:d.worker, revision:Number(d.revision), id:d.job, topic:d.scope, ticket:d.job};
  const form = b.closest(".worker-settings");
  if (d.worker==="configure") {
    payload.nicknames={};
    payload.allowances={};
    for (const field of form.querySelectorAll("input")) {
      if (!field.validity.valid) {
        field.closest("details").open=true;
        field.reportValidity();
        return;
      }
      if (field.dataset.nickname) payload.nicknames[field.dataset.nickname]=field.value.trim();
      else (payload.allowances[field.dataset.account] ??= {})[field.name]=field.value==="" ? null : field.valueAsNumber;
    }
    payload.routing=Object.fromEntries(["workers","coordinator"].map(role=>[role,orderedProviders(form,role).map(s=>s.dataset.name)]));
    payload.settings=Object.fromEntries([...form.querySelectorAll("select[name]")].map(s=>[s.name,Number(s.value)]));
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
