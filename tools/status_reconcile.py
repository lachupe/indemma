"""Reconcile live ticket assignments (the records branch) against main without granting landing or worker authority."""
import hashlib
import json
import re

import status_messages
import status_store as store
import task_index

WORK = task_index.WORK_STAGES
HOUR = 3600


def key(*parts):
    return hashlib.sha256(json.dumps(parts, sort_keys=True).encode()).hexdigest()[:24]


def applicable(row, event):
    return not event.get("basis") or event["basis"] == row.get("record_blob") or (
        event.get("pickup") and event["pickup"] == row.get("assignment") and event.get("branch") == row.get("branch"))


def activity(row, events):
    active = {}
    for event in events:
        if event.get("ticket") != row["id"]:
            continue
        if row.get("released") and event.get("action") == "released" and event.get("scope") == row["released"]:
            active = {}
            continue
        if event["kind"] != "stage" and not event.get("pickup"):
            continue
        if not applicable(row, event):
            if (not row.get("assignment") and active.get("pickup") and event.get("relinquish") == active["pickup"]
                    and event.get("assigned_branch") == active.get("branch")):
                active = {}
            continue
        pickup = active.get("pickup") or row.get("assignment")
        branch = active.get("branch") or row.get("branch")
        if pickup and event.get("stage") in (None, "", "none"):
            if event.get("relinquish"):
                if event["relinquish"] != pickup or event.get("assigned_branch") != branch:
                    continue
            elif event.get("session") != pickup.get("session") or event.get("branch") != branch:
                continue
        if pickup and event.get("continuing") and event["pickup"] != pickup:
            continue
        active = event
    return active


def handoff_hold(ticket, events):
    import status_board
    handoff = next((e for e in reversed(events) if e.get("handoff") and e.get("about") == ticket), {})
    return status_board.blocker(handoff)


def held(row, events):
    status = next((e.get("status") for e in reversed(events)
                   if e["kind"] == "status" and e.get("ticket") == row["id"]), "open")
    return bool(status != "open" or handoff_hold(row["id"], events) or
                activity(row, events).get("stage") not in (None, "", "none"))


def scope(row):
    return key(row["id"], row.get("record_blob"), row.get("assignment"), row.get("branch"), row.get("stage"))


def assignment_id(row):
    return key(row["id"], row.get("assignment"), row.get("branch"))


def issue_id(event):
    return event.get("assignment_id") or event["scope"]


def assignments(records, events):
    changes = {}
    for event in events:
        if event.get("ticket") and (event["kind"] == "stage" or event.get("pickup")):
            changes.setdefault(event["ticket"], []).append(event)
    for row in records:
        stage = task_index.canonical_stage(row.get("stage"))
        if row.get("status") != "open" or stage not in (*WORK, None):
            continue
        event = activity(row, changes.get(row["id"], []))
        ev_stage = task_index.canonical_stage(event.get("stage"))
        if ev_stage == "none" and event.get("basis") and event.get("relinquish"):
            prior = event.get("relinquish") or row.get("assignment") or {}
            for field in ("stage", "branch", "worktree", "stage_note", "assignment"):
                row.pop(field, None)
            if prior and row.get("owner") in {prior.get("name"), prior.get("session")}:
                row["owner"] = "unassigned"
            continue
        if event.get("pickup") and ev_stage in WORK:
            pickup = event["pickup"]
            row["_projected"] = row.get("assignment") != pickup or stage != ev_stage
            row.update(assignment=pickup, branch=event["branch"], stage=ev_stage)
            if wt := pickup.get("worktree") or event.get("worktree"):
                row["worktree"] = wt
            if pickup.get("name"):
                row["owner"] = pickup["name"]
            elif row.get("owner") in (None, "", "unassigned") and pickup.get("session"):
                row["owner"] = pickup["session"]
        if task_index.canonical_stage(row.get("stage")) in WORK:
            yield row


def project(board, now=None):
    now = now or store.now()
    events = board["events"]
    latest = {issue_id(e): e for e in events if e.get("reconciliation") and e.get("scope")}
    issues = []
    current = set()
    for row in assignments(board["records"], events):
        ident = assignment_id(row)
        current.update((ident, scope(row)))
        event = latest.get(ident) or latest.get(scope(row))
        if event and event["action"] == "released" and event["scope"] == scope(row):
            prior = row.get("assignment") or {}
            for field in ("stage", "branch", "worktree", "stage_note", "assignment"):
                row.pop(field, None)
            if prior and row.get("owner") in {prior.get("name"), prior.get("session")}:
                row["owner"] = "unassigned"
            row["released"] = event["scope"]
    messages = status_messages.Messages(events)
    for request in messages.pending_requests():
        if request.get("reconciliation") and latest[issue_id(request)]["action"] != "released":
            latest[issue_id(request)] = request
    resolved = {m["id"] for m in messages.entries if m.get("reconciliation")
                and m.get("resolution", {}).get("state") in ("done", "superseded")}
    for ident, event in latest.items():
        released = event["action"] == "released"
        if released and (now - store.moment(event["at"])).total_seconds() >= 24 * HOUR:
            continue
        if not released and (ident not in current or event.get("id") in resolved or event["action"] == "resumed"):
            continue
        issues.append(dict(source="assignment:" + ident, title=event["ticket"] + " · " + event["action"],
                           about=event["ticket"], text=event["text"], investigation=bool(event.get("request"))))
    board["reconciliation"] = issues
    return board


def protections(row, events, machines, jobs, now):
    ticket = row["id"]
    assignment = row.get("assignment") or {}
    owner = assignment.get("session")
    branch = row.get("branch", "").split("@")[0]
    def related(item):
        text = item.get("text", "")
        return (item.get("about") == ticket or item.get("ticket") == ticket or
                re.search(rf"\b{re.escape(ticket)}\b", text) or
                (branch and (item.get("branch") == branch or branch in text)))
    if any(row.get(k) for k in ("hold", "blocked_on", "questions", "asked_user", "dependency_notes", "depends", "depends_on", "covered_by")):
        return "ticket hold"
    if re.search(r"\b(hold|held|blocked|paused)\b", row.get("stage_note", ""), re.I):
        return "ticket hold"
    if any(j["state"] in ("starting", "running", "queued", "review") and related(j) for j in jobs):
        return "worker or pending review"
    if handoff_hold(ticket, events):
        return "handover hold"
    for message in status_messages.Messages(events).pending_requests():
        if message.get("reconciliation"):
            if issue_id(message) in (assignment_id(row), scope(row)) and message.get("resolution", {}).get("state") in ("working", "blocked"):
                return "coordinator hold"
        elif related(message):
            return "pending request or handover"
    state = next((e.get("status") for e in reversed(events) if e["kind"] == "status" and e.get("ticket") == ticket), "open")
    if state != "open":
        return "status hold"
    if not owner or not branch or not assignment.get("started"):
        return "unknown assignee or branch"
    report = next((e for e in reversed(events) if e["kind"] == "session" and e.get("session") == owner), {})
    if report.get("state") == "blocked" or report.get("blocked"):
        return "session hold"
    if report.get("state") in ("working", "waiting") and (now - store.moment(report["at"])).total_seconds() <= 1800:
        return "live session"
    machine = next((m for m in machines if m.get("machine") == assignment.get("machine")), None)
    if not machine or not machine.get("at") or not machine.get("worktrees_at") or "worktrees" not in machine:
        return "missing machine evidence"
    if any(not 0 <= (now - store.moment(machine[k])).total_seconds() <= limit for k, limit in (("at", 600), ("worktrees_at", 2100))):
        return "stale machine evidence"
    for m in machines:
        if any(s.get("id") == owner and (s.get("status") in ("working", "waiting", "blocked", "busy")
               or s.get("observed_jobs")) for s in m.get("sessions", [])):
            return "live session"
        if any(j.get("session") == owner or related(j) for j in m.get("jobs", [])):
            return "active job"
        if any(branch in str(line) or ticket in str(line) for line in [*m.get("queue", []), m.get("package", "")]):
            return "queued for landing"
        if any(w.get("branch") == branch and w.get("dirty", True) for w in m.get("worktrees", [])):
            return "uncommitted work"
    return ""


def decide(row, events, machines, jobs, branches, now):
    active = row.get("assignment") or {}
    owner = active.get("session")
    branch = row.get("branch", "").split("@")[0]
    tip = branches.get(branch, {})
    latest = max([tip.get("committed", 0), store.moment(active["started"]).timestamp() if active.get("started") else 0] +
                 [store.moment(e["at"]).timestamp() for e in events if e.get("session") == owner and owner
                  and e.get("branch") == branch and e["kind"] in ("session", "stage", "gate", "handover", "note")])
    age = (now.timestamp() - latest) / HOUR
    ident = assignment_id(row)
    prior = [e for e in events if e.get("reconciliation") and issue_id(e) in (ident, scope(row))
             and (e["action"] != "released" or e.get("scope") == scope(row))]
    if prior and prior[-1]["action"] == "released":
        return None
    last = prior[-1]["action"] if prior else ""
    reason = protections(row, events, machines, jobs, now)
    closed = next((e.get("state") == "closed" for e in reversed(events)
                   if owner and e.get("session") == owner and e["kind"] == "session"), False)
    merged = tip.get("merged", False) and not row.get("_projected")
    if not reason and tip.get("unsafe"):
        reason = tip["unsafe"]
    if reason in ("live session", "active job", "queued for landing", "worker or pending review", "pending request or handover"):
        action = "resumed"
    elif merged and not reason and task_index.canonical_stage(row.get("stage")) == "handed-over":
        action = "released"
        reason = "Branch merged without a completion marker. Remaining work stays open."
    elif closed or age >= 72 or merged:
        if not reason and age >= 72:
            action = "released"
            reason = "No activity for 72 hours. Work remains open."
        else:
            action = "check assignment"
            reason = (reason or "session closed with unfinished work") + ". Check ownership, remaining work and proof."
    elif age >= 24 and owner:
        action = "inactive"
        reason = "No activity for 24 hours. Update the ticket, hand it over or release the assignment."
    else:
        action = "resumed"
    if action == last or (action == "resumed" and not last):
        return None
    if action in ("inactive", "check assignment") and any(e["action"] == action for e in prior):
        return None
    fields = dict(reconciliation=True, action=action, scope=scope(row), assignment_id=ident,
                  actor="tool", name="Ticket reconciliation",
                  ticket=row["id"], about=row["id"], text=f"{row['id']} · {branch or 'no branch'} · {reason}")
    if action in ("inactive", "check assignment"):
        fields.update(id=status_messages.ident(), to=owner if action == "inactive" else "coordinator",
                      request=action == "check assignment")
    return fields


def branch_state(root, main, rows):
    listing = store.git(root, "for-each-ref", "--format=%(refname) %(objectname) %(committerdate:unix)",
                        "refs/heads", "refs/remotes/origin")
    if listing.returncode:
        raise ValueError("Cannot check current branches")
    refs = {name: (sha, int(at)) for name, sha, at in (line.split() for line in listing.stdout.splitlines())}
    worktrees = store.git(root, "worktree", "list", "--porcelain", "-z")
    if worktrees.returncode:
        raise ValueError("Cannot check local worktrees")
    local = [dict(line.split(" ", 1) for line in block.split("\0") if " " in line)
             for block in worktrees.stdout.split("\0\0")]
    result = {}
    for branch in {row.get("branch", "").split("@")[0] for row in rows} - {""}:
        tips = [refs[p + branch] for p in ("refs/heads/", "refs/remotes/origin/") if p + branch in refs]
        if tips:
            merged = all(store.git(root, "merge-base", "--is-ancestor", sha, main).returncode == 0 for sha, _ in tips)
            result[branch] = dict(committed=max(at for _, at in tips), merged=merged, tips=tips)
            if not merged and "refs/heads/" + branch in refs:
                remote = refs.get("refs/remotes/origin/" + branch)
                if not remote or store.git(root, "merge-base", "--is-ancestor", tips[0][0], remote[0]).returncode:
                    result[branch]["unsafe"] = "unpublished local commits"
        for tree in local:
            if tree.get("branch") == "refs/heads/" + branch:
                status = store.git(tree["worktree"], "status", "--porcelain", "--untracked-files=normal")
                if status.returncode or status.stdout:
                    result.setdefault(branch, {})["unsafe"] = "uncommitted or inaccessible worktree"
    for row in rows:
        branch = row.get("branch", "").split("@")[0]
        if (row.get("assignment") or {}).get("machine") != store.machine():
            result.setdefault(branch, {})["unsafe"] = "local changes cannot be checked on another machine"
    return result


class Changed(Exception):
    pass


def run(root, main, events, jobs, now):
    import status_board
    import status_workers
    ledger = store.git(root, "rev-parse", status_board.records.REF).stdout.strip()
    listed = status_board.records_at(root, ledger)
    held = task_index.by_id(listed)
    said = held.events(events)
    rows = list(assignments(listed, said))
    branches = branch_state(root, main, rows)
    machines = store.read_machines()
    count = 0
    for row in rows:
        result = decide(row, said, machines, jobs, branches, now)
        if not result:
            continue
        def confirm(current):
            if current != events or store.git(root, "rev-parse", "origin/main", status_board.records.REF).stdout.split() != [main, ledger]:
                raise Changed
            if result["action"] == "released":
                branch = row["branch"].split("@")[0]
                if (branch_state(root, main, [row]).get(branch) != branches.get(branch) or
                        protections(row, held.events(current), store.read_machines(), status_workers.read()["jobs"], store.now())):
                    raise Changed
            return result
        kind = "message" if result.get("to") else "reconcile"
        saved = store.append(kind, confirm, root=root, push=False)
        if saved:
            events.append(saved)
            count += 1
    current = {ident: scope(row) for row in rows for ident in (assignment_id(row), scope(row))}
    for entry in status_messages.Messages(events).pending_requests():
        if entry.get("reconciliation") and (issue_id(entry) not in current or any(
                e.get("scope") == current[issue_id(entry)] and e.get("action") == "released" for e in events)):
            store.append("message_state", dict(of=entry["id"], state="superseded",
                         text="The assignment was replaced, completed or released."), root=root, push=False)
    return count


def tick(root, previous, now):
    import status_workers
    main = store.git(root, "rev-parse", "--verify", "origin/main").stdout.strip()
    if not main:
        raise ValueError("No current main for reconciliation")
    events = store.read_events()
    jobs = status_workers.read()["jobs"]
    changes = [(e["at"], e.get("session"), e.get("ticket"), e.get("state"), e.get("stage"))
               for e in events if e["kind"] in ("stage", "status", "message_state", "handover")
               or (e["kind"] == "session" and e.get("state") == "closed") or e.get("pickup") or e.get("handoff")]
    import records
    fingerprint = key(main, store.git(root, "rev-parse", records.REF).stdout.strip(), changes, [(j["id"], j["state"]) for j in jobs])
    if previous.get("key") == fingerprint and 0 <= now.timestamp() - previous.get("checked", 0) < 900:
        return previous
    try:
        count = run(root, main, events, jobs, now)
    except Changed:
        return {}
    return dict(key=fingerprint, checked=now.timestamp(), main=main, corrections=count)


def clear_released(root, rows):
    if not any(task_index.canonical_stage(row.get("stage")) in WORK and row.get("assignment") for row in rows):
        return []
    if not store.live(root) or not store.ready(store.store_root()):
        return []
    events = store.read_events()
    said = task_index.by_id(rows).events(events)
    latest = {event["ticket"]: event for event in said if event.get("ticket")
              and (event["kind"] == "stage" or event.get("pickup") or event.get("reconciliation"))}
    changed = []
    for row in rows:
        prior = latest.get(row["id"], {})
        if task_index.canonical_stage(row.get("stage")) not in WORK or row.get("status") != "open" or prior.get("action") != "released":
            continue
        blob = store.git(root, "hash-object", "--", row["path"]).stdout.strip()
        if not blob or prior.get("scope") != scope({**row, "record_blob": blob}):
            continue
        import status_workers
        tip = branch_state(root, "HEAD", [row]).get(row["branch"].split("@")[0], {})
        if tip.get("unsafe") or tip.get("committed", 0) > store.moment(prior["at"]).timestamp():
            continue
        with store.locked(store.store_root()):
            if store.read_events() != events or store.git(root, "hash-object", "--", row["path"]).stdout.strip() != blob:
                continue
            if protections(row, said, store.read_machines(), status_workers.read()["jobs"], store.now()):
                continue
            task_index.set_stage(root, row, "none")
            changed.append(row)
    return changed
