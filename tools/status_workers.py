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
import status_capacity
import status_dispatch
import status_messages
import status_providers
import status_reconcile
import status_service
import status_store
import status_work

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
        0 <= settings["limit"] <= 2 and 10 <= settings["reserve"] <= 80 and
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


def eligible(ticket, records, events):
    row = records.get(ticket)
    if not row or row.get("status") != "open" or row.get("stage") or row.get("branch"):
        return "Ticket missing, closed, held or already in progress"
    if row.get("owner") not in ("unassigned", None, ""):
        return "Ticket already has an owner"
    if row.get("blocked_on") or row.get("hold") or row.get("assignment"):
        return "Ticket has a hold or active assignment"
    if row.get("asked_user") or row.get("questions") or row.get("dependency_notes") or row.get("covered_by"):
        return "Check decisions and dependencies first"
    if any(records.get(i, {}).get("status") != "done" for i in row.get("depends", [])):
        return "An explicit dependency is unfinished"
    if status_reconcile.held(row, events):
        return "Board reports an active stage or hold"
    return ""


def control(action, board=None):
    cmd = action.get("action")
    with locked() as data:
        if type(action.get("revision")) is not int or action.get("revision") != data["revision"]:
            return 409, "Settings or queue changed. Refresh first."
        if cmd == "nicknames":
            if not status_providers.valid_names(action.get("nicknames")):
                return 400, "Use distinct names of 1–32 characters. Other CLI names are reserved."
            data["nicknames"] = action["nicknames"]
        elif cmd == "allowances":
            if not status_providers.valid_allowances(action.get("allowances")):
                return 400, "Invalid account limits"
            data["allowances"] = action["allowances"]
        elif cmd == "routing":
            if not status_providers.valid(action.get("routing")):
                return 400, "Choose unique providers and at least one coordinator"
            data["routing"] = action["routing"]
            data["settings"]["claude"] = "claude" in data["routing"]["workers"]
        elif cmd == "settings":
            limits = action.get("settings")
            if not isinstance(limits, dict):
                return 400, "Invalid limits"
            settings = {**limits, "claude": data["settings"]["claude"]}
            if not valid(settings):
                return 400, "Invalid limits"
            data["settings"] = settings
        elif cmd == "queue":
            ticket, topic = action.get("ticket"), action.get("topic")
            if not isinstance(ticket, str) or not status_board.TICKET.fullmatch(ticket) or not isinstance(topic, str):
                return 400, "Choose a ticket and topic"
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
        else:
            return 400, "Unknown worker action"
        data["revision"] += 1
        return 200, "Saved"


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
    board = dict(main=ref, goals=status_store.git(root, "show", f"{ref}:{status_board.GOALS}").stdout,
                 records=status_board.records_at(root, ref), events=status_store.read_events())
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
        capacity = status_capacity.snapshot(status_store.ours)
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
        if not provider or not board:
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
            if job["hold"]:
                continue
            provider = status_providers.choose(data, "workers", capacity, now,
                                               [j for j in data["jobs"] if j["state"] in ACTIVE], job["topic"])
            if not provider:
                job["hold"] = "Topic limit reached on available accounts"
                data["reason"] = job["hold"]
                continue
            data["reason"] = "Capacity available"
            job.update(state="starting", provider=provider, nickname=status_providers.account_name(data, provider),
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
        print(json.dumps(data, indent=2))
        return 0
    if action == "queue" and len(args) == 1:
        code, message = control(dict(action="queue", ticket=args[0], topic=named.get("topic"), request=named.get("request"), revision=data["revision"]),
                                board_at(status_store.ROOT))
    elif action == "limit" and len(args) == 1:
        settings = {**data["settings"], "limit": int(args[0])}
        code, message = control(dict(action="settings", settings=settings, revision=data["revision"]))
    else:
        raise ValueError("workers status | queue ID --topic=NAME | limit 0|1|2")
    print(message)
    return int(code != 200)
