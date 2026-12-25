import contextlib
import fcntl
import json
import os
import shutil
import subprocess
import sys
import time
import uuid

import status_board
import status_dispatch
import status_messages
import status_providers
import status_reconcile
import status_service
import status_store
import status_work
import task_index

DEFAULT = {"limit": 1, "reserve": 20, "budget": 0, "claude": False}
ACTIVE = ("starting", "running")
WINDOW = status_providers.WINDOW
PORTION = 50000


def folder():
    return status_store.store_root() / ".git/workers"


def read():
    path = folder() / "state.json"
    if not path.exists():
        return {"settings": dict(DEFAULT), "jobs": [], "revision": 0}
    data = json.loads(path.read_text())
    if not isinstance(data, dict) or type(data.get("revision")) is not int or not isinstance(data.get("jobs"), list) or not valid(data.get("settings")):
        raise ValueError("Invalid worker ledger. Dispatch stopped.")
    if "nicknames" in data and not status_providers.valid_names(data["nicknames"]):
        raise ValueError("Invalid account names")
    if "allowances" in data and not status_providers.valid_allowances(data["allowances"]):
        raise ValueError("Invalid worker allowances")
    if "routing" in data and not status_providers.valid(data["routing"]):
        raise ValueError("Invalid provider order")
    return data


@contextlib.contextmanager
def locked():
    home = folder()
    home.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (home / "lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        data = read()
        yield data
        status_dispatch.save(home / "state.json", data)


def valid(settings):
    return isinstance(settings, dict) and set(settings) == set(DEFAULT) and all(
        type(settings[key]) is type(value) for key, value in DEFAULT.items()) and (
        0 <= settings["limit"] <= status_providers.MAX_PARALLEL and 10 <= settings["reserve"] <= 80 and
        (settings["budget"] == 0 or 10000 <= settings["budget"] <= 2000000))


def consumed(jobs, now):
    return sum(max(j.get("tokens", 0), j["allowance"] if j["state"] in ACTIVE or not j.get("metered") else 0)
               for j in jobs if "allowance" in j and j.get("finished", now) > now - WINDOW)


def admission(data, capacity, now, free_gb, external=0):
    settings, jobs = data["settings"], data["jobs"]
    active = [j for j in jobs if j["state"] in ACTIVE]
    if not settings["limit"]:
        return None, "New starts paused"
    if len(active) + external >= settings["limit"]:
        return None, "Parallel limit reached"
    if free_gb < 20:
        return None, "Less than 20 GB free. Check safe cleanup candidates."
    left = settings["budget"] - consumed(jobs, now)
    if settings["budget"] and left < min(PORTION, settings["budget"]):
        return None, "Five-hour worker budget reserved or spent"
    if not status_providers.preferences(data)["workers"]:
        return None, "No worker providers selected"
    selected = status_providers.choose(data, "workers", capacity, now, active)
    if not selected:
        return None, "Check account limits, usage and reserves on Workers"
    return selected, "Capacity available"


def readiness(ticket, records, events):
    row = records.get(ticket)
    if not row:
        return "unknown", "Ticket missing"
    if row.get("status") in ("blocked", "parked", "needs-decision"):
        return "held", row.get("blocked_on") or row["status"]
    if row.get("status") != "open" or row.get("stage") or row.get("branch") or row.get("worktree") or row.get("assignment"):
        return "assigned", "Check existing work or verification"
    missing = [i for i in row.get("depends", []) if records.get(i, {}).get("status") != "done"]
    if missing:
        return "held", "Waiting for " + ", ".join(missing)
    if row.get("blocked_on") or row.get("hold"):
        return "held", "Explicit ticket hold"
    if row.get("asked_user") or row.get("questions") or row.get("dependency_notes") or row.get("covered_by"):
        return "held", "Check decisions and dependencies first"
    if row.get("owner") not in ("unassigned", None, ""):
        return "assigned", "Ticket already has an owner"
    if track := task_index.explicit_track(row):
        return "assigned", f"Ticket belongs to track {track}"
    if status_reconcile.handoff_hold(ticket, events):
        return "held", "Handover hold"
    if status_reconcile.held(row, events):
        return "assigned", "Board reports an active stage or hold"
    return "ready", ""


def eligible(ticket, records, events):
    return readiness(ticket, records, events)[1]


def ticket_checks(board, jobs):
    records = task_index.by_id(board["records"])
    listed = status_board.tracks(board.get("goals", ""), board["records"])
    ids = {t["id"] for r in listed for t in r["tickets"] if t["column"] != "closed"}
    events = {ticket: [] for ticket in ids}
    for event in board["events"]:
        for ticket in {event.get("ticket"), event.get("about")}.intersection(ids):
            events[ticket].append(event)
    checks = {ticket: readiness(ticket, records, events[ticket]) for ticket in ids}
    for job in jobs:
        ticket = job["ticket"]
        if ticket not in checks:
            continue
        if job["state"] in (*ACTIVE, "review"):
            checks[ticket] = "assigned", "Worker " + job["state"]
        elif job["state"] == "queued" and checks[ticket][0] == "ready":
            checks[ticket] = "queued", "Already queued"
    return checks


def control(action, board=None):
    cmd = action.get("action")
    with locked() as data:
        if type(action.get("revision")) is not int or action.get("revision") != data["revision"]:
            return 409, "Settings or queue changed. Refresh first."
        if cmd in ("configure", "settings", "nicknames", "allowances", "routing"):
            keys = ("settings", "nicknames", "allowances", "routing") if cmd == "configure" else (cmd,)
            changes = {key: action.get(key) for key in keys}
            settings = changes.get("settings", data["settings"])
            if not isinstance(settings, dict):
                return 400, "Invalid limits"
            settings = {**settings, "claude": data["settings"]["claude"]}
            if not valid(settings):
                return 400, "Invalid limits"
            if "nicknames" in changes and not status_providers.valid_names(changes["nicknames"]):
                return 400, "Use distinct names of 1–32 characters. Other CLI names are reserved."
            if "allowances" in changes and not status_providers.valid_allowances(changes["allowances"]):
                return 400, "Invalid account limits"
            if "routing" in changes:
                if not status_providers.valid(changes["routing"]):
                    return 400, "Choose unique providers and at least one coordinator"
                if cmd == "configure" and changes["routing"] == status_providers.preferences(data):
                    del changes["routing"]
                else:
                    settings["claude"] = "claude" in changes["routing"]["workers"]
            data.update(changes)
            data["settings"] = settings
        elif cmd == "queue":
            ticket, topic = action.get("ticket"), action.get("topic")
            if not isinstance(ticket, str) or not status_board.TICKET.fullmatch(ticket) or not isinstance(topic, str):
                return 400, "Choose a ticket and topic"
            ticket = task_index.by_id(board["records"]).current(ticket)
            tracks = status_board.tracks(board["goals"], board["records"])
            if not any(t["name"] == topic and ticket in {item["id"] for item in t["tickets"]} for t in tracks):
                return 409, "Ticket is no longer listed on this topic"
            if any(j["ticket"] == ticket and j["state"] in (*ACTIVE, "queued", "review") for j in data["jobs"]):
                return 409, "This ticket already has work or a review pending"
            if reason := eligible(ticket, {t["id"]: t for t in board["records"]}, board["events"]):
                return 409, reason
            item = dict(id=uuid.uuid4().hex[:12], ticket=ticket, topic=topic, state="queued", queued=time.time())
            if action.get("request"):
                item["request"] = action["request"]
                if not authorized(item, board["events"]):
                    return 409, "Assignment request changed"
            data["jobs"].append(item)
        elif cmd in ("cancel", "first", "reviewed"):
            job = next((j for j in data["jobs"] if j["id"] == action.get("id")), None)
            if not job or job["state"] != ("review" if cmd == "reviewed" else "queued"):
                return 409, "This job has changed"
            if cmd == "first":
                data["jobs"].remove(job)
                data["jobs"].insert(0, job)
            else:
                job["state"] = "cancelled" if cmd == "cancel" else "reviewed"
                job.setdefault("finished", time.time())
                release(job)
        else:
            return 400, "Unknown worker action"
        data["revision"] += 1
        return 200, "Saved"


def release(job):
    if job.get("pickup") and not job.get("released"):
        job["released"] = bool(status_store.append("stage", dict(
            ticket=job["ticket"], stage="none", basis=job.get("basis"), relinquish=job["pickup"],
            assigned_branch=job["branch"], worker_run=job["id"])))
    return bool(job.get("released"))


def mark_released(ident):
    with locked() as data:
        next(j for j in data["jobs"] if j["id"] == ident)["released"] = True


def authorized(job, events):
    if not job.get("request"):
        return True
    entry = status_messages.Messages(events).by_id.get(job["request"])
    if not entry or not entry.get("request") or entry.get("to") != "coordinator" or not status_work.active(entry):
        return False
    if entry.get("resolution", {}).get("state") == "blocked" or entry.get("topic") != job["topic"]:
        return False
    if entry.get("actor") == "user":
        return entry.get("work_action") == "topic" or (entry.get("work_action") == "next" and entry.get("about") == job["ticket"])
    return entry.get("actor") == "tool" and entry.get("followup_of") and entry.get("about") == job["ticket"]


def board_at(root):
    ref = status_store.git(root, "rev-parse", "--verify", "origin/main").stdout.strip()
    if not ref:
        raise ValueError("No main revision available")
    board = dict(main=ref, goals=status_store.git(root, "show", f"{status_board.records.REF}:{status_board.GOALS}").stdout,
                 records=status_board.records_at(root))
    board["events"] = task_index.by_id(board["records"]).events(status_store.read_events())
    return status_reconcile.project(board)


def launch(root, job):
    child = subprocess.Popen([sys.executable, str(root / "tools/status_worker_run.py"), job["id"]],
                             cwd=root, stdin=subprocess.DEVNULL, start_new_session=True)
    job.update(pid=child.pid, process_start=status_service.started(child.pid))
    return child


def external_workers(machines, now):
    return {s["id"]: s for m in machines if status_board.live_machine(m, now)
            for s in m.get("sessions", []) if s.get("status") == "working" and s.get("role") == "worker"
            and not s["id"].startswith("worker-")}


def tick(root, capacity=None):
    now = time.time()
    if capacity is None:
        capacity = status_providers.scan()
    free = shutil.disk_usage(root).free / 1e9
    machines = status_store.read_machines()
    external = external_workers(machines, status_store.now())
    health = status_service.health()
    ready = health["state"] == "online" and health.get("automatic_wake")
    board = board_at(root) if ready and any(j["state"] == "queued" for j in read()["jobs"]) else None
    with locked() as data:
        data.update(capacity=capacity, checked=now, free_gb=int(free), external=len(external))
        for job in data["jobs"]:
            if job["state"] in ACTIVE and (not job.get("process_start") or status_service.started(job["pid"]) != job["process_start"]):
                job.update(state="review", finished=now, report="Interrupted. Inspect preserved workspace before any retry.")
                data["revision"] += 1
        provider, reason = admission(data, capacity, now, free, len(external))
        data["reason"] = reason if ready else "Waiting for a synced board and enabled coordinator"
        if not board:
            return
        records = {t["id"]: t for t in board["records"]}
        tracks = status_board.tracks(board["goals"], board["records"])
        waiting = [j for j in data["jobs"] if j["state"] == "queued"]
        requests = status_work.requests(board["events"])
        def rank(job):
            next_ticket = requests.get(("next", job["ticket"]))
            topic = requests.get(("topic", job["topic"]))
            return (not status_work.active(next_ticket), not status_work.active(topic))
        for job in sorted(waiting, key=rank):
            if not authorized(job, board["events"]):
                job["hold"] = "Source request is blocked, withdrawn or resolved"
                continue
            job["hold"] = eligible(job["ticket"], records, board["events"])
            if not any(t["name"] == job["topic"] and job["ticket"] in {i["id"] for i in t["tickets"]} for t in tracks):
                job["hold"] = "Topic membership changed"
            if job["hold"] or not provider:
                continue
            selected = status_providers.choose(data, "workers", capacity, now,
                                               [j for j in data["jobs"] if j["state"] in ACTIVE], job["topic"])
            if not selected:
                job["hold"] = "Topic limit reached on available accounts"
                data["reason"] = job["hold"]
                continue
            provider = selected
            data["reason"] = "Capacity available"
            job.update(state="starting", worker_size=records[job["ticket"]].get("worker_size", "small"),
                       provider=provider, nickname=status_providers.account_name(data, provider),
                       model=status_providers.model(provider, capacity[provider]), started=now,
                       branch="worker/" + job["id"], main=board["main"], basis=records[job["ticket"]].get("record_blob"), allowance=min(PORTION, data["settings"]["budget"]))
            data["revision"] += 1
            return launch(root, job)


def supervise(root, stop):
    children = []
    capacity = {}
    refresh = 0
    while not stop.is_set():
        try:
            children = [child for child in children if child.poll() is None]
            if time.monotonic() >= refresh:
                capacity = status_providers.scan()
                refresh = time.monotonic() + status_providers.INTERVAL
            if stop.is_set():
                break
            child = tick(root, capacity)
            if child:
                children.append(child)
        except Exception as error:
            print(f"Worker supervision stopped this cycle: {error}", file=sys.stderr, flush=True)
        stop.wait(30)


def command(action, named, args):
    data = read()
    if action == "status":
        if named.get("brief"):
            jobs = [{k: row[k] for k in ("id", "ticket", "state", "topic", "provider") if k in row}
                    for row in data["jobs"] if row["state"] in (*ACTIVE, "queued", "review")]
            data = {**data, "jobs": jobs}
        print(json.dumps(data, indent=2))
        return 0
    if action == "ready" and named.get("topic"):
        board = board_at(status_store.ROOT)
        checks = ticket_checks(board, data["jobs"])
        row = next((r for r in status_board.tracks(board["goals"], board["records"]) if r["name"] == named["topic"]), None)
        if not row:
            raise ValueError("Unknown topic")
        for t in sorted(row["tickets"], key=lambda t: t.get("priority") or "Z"):
            if t["id"] in checks:
                state, reason = checks[t["id"]]
                print(t.get("priority") or "—", t["id"], state, reason or status_board.ticket_title(t))
        return 0
    if action == "queue" and len(args) == 1:
        code, message = control(dict(action="queue", ticket=args[0], topic=named.get("topic"), request=named.get("request"), revision=data["revision"]),
                                board_at(status_store.ROOT))
    elif action == "limit" and len(args) == 1:
        settings = {**data["settings"], "limit": int(args[0])}
        code, message = control(dict(action="settings", settings=settings, revision=data["revision"]))
    else:
        raise ValueError("workers status | ready --topic=NAME | queue ID --topic=NAME | limit 0..10")
    print(message)
    return int(code != 200)
