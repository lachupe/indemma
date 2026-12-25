import datetime

import status_harnesses
import status_store

STATES = {"working", "waiting", "blocked", "idle", "closed", "unknown"}
TOPIC_STATES = STATES | {"done"}
WAKE = {"manual", "poll", "adapter"}
FRESH_MINUTES = 30
SAID_HOURS = 6
SAID = ("doing", "next")
FIELDS = ("name", "role", "topics", "state", "doing", "next", "blocked", "harness", "wake")


def report(named: dict, root=status_store.ROOT, write=status_store.append) -> dict | None:
    if not status_store.session()["session"]:
        raise ValueError("set INDEMMA_SESSION_ID or a harness session ID before registering")
    state = named.get("state", "")
    if state and state not in STATES:
        raise ValueError("state must be working, waiting, blocked, idle, closed or unknown")
    wake = named.get("wake", "manual")
    if wake not in WAKE:
        raise ValueError("wake must be manual, poll or adapter")
    fields = {key: named[key] for key in FIELDS if key in named}
    if isinstance(fields.get("topics"), str):
        fields["topics"] = [s.strip() for s in fields["topics"].split(",") if s.strip()]
    for key in ("doing", "next", "blocked"):
        if key in fields and (not isinstance(fields[key], str) or len(fields[key]) > 600):
            raise ValueError(f"{key} must fit in 600 characters")
    fields.setdefault("harness", status_harnesses.current())
    fields.setdefault("wake", wake)
    return write("session", {**fields, **status_store.place()}, root=root)


def current(row: dict) -> bool:
    return row.get("status") in {"working", "waiting", "blocked", "idle"}


def sessions(events: list[dict], machine: str, discovered: list[dict], now: datetime.datetime,
             jobs: list[dict] | None = None) -> list[dict]:
    found = {row["id"]: dict(row) for row in discovered if row.get("id")}
    cutoff = now - datetime.timedelta(hours=36)
    for event in sorted(events, key=lambda event: event["at"]):
        ident = event.get("session")
        if not ident or event.get("machine") != machine or event.get("actor") == "tool":
            continue
        native = event.get("harness_session")
        if native and native != ident and native in found:
            found[ident] = {**found.pop(native), **found.get(ident, {}), "id": ident}
        moment = status_store.moment(event["at"])
        if moment < cutoff:
            continue
        if ident not in found and event["kind"] not in ("hello", "session"):
            continue
        row = found.setdefault(ident, {"id": ident, "status": "unknown", "wake": "manual"})
        row["updated"] = max(float(row.get("updated") or 0), moment.timestamp())
        if event["kind"] in ("hello", "session"):
            if event.get("state") in ("working", "waiting", "idle", "closed"):
                row.pop("blocked", None)
            if any(key in event for key in SAID):
                for key in SAID:
                    row.pop(key, None)
                row["said_at"] = event["at"]
            row.update({key: event[key] for key in FIELDS if key in event and
                        (key != "name" or event[key] != ident[:8] or not row.get("name"))})
            row["reported_at"] = event["at"]
        if event.get("session_state"):
            row["state"] = event["session_state"]
        if event.get("name") and (event["name"] != ident[:8] or not row.get("name")):
            row["name"] = event["name"]
    for row in found.values():
        said = row.get("said_at")
        if not said or now - status_store.moment(said) > datetime.timedelta(hours=SAID_HOURS):
            for key in SAID:
                row.pop(key, None)
        seen = float(row.get("updated") or 0)
        if row.get("state") and row.get("reported_at"):
            seen = status_store.moment(row["reported_at"]).timestamp()
        row["stale"] = not seen or now.timestamp() - seen > FRESH_MINUTES * 60
        state = row.get("state") or {"busy": "working"}.get(row.get("status"), row.get("status", "unknown"))
        if row.get("live_idle") and row["stale"] and state != "closed":
            state = "idle"
            row["stale"] = False
        active = [j for j in jobs or [] if j.get("session") == row["id"]]
        if active and state not in ("closed", "blocked"):
            state = "waiting" if all(j.get("waiting") for j in active) else "working"
            row["observed_jobs"] = [j["name"] for j in active]
            row["stale"] = False
        row["status"] = "unknown" if row["stale"] and state != "closed" else state
        row.setdefault("wake", "manual")
        row.setdefault("name", row["id"][:8])
    return sorted(found.values(), key=lambda row: (row.get("status") == "closed", row.get("name", "").casefold()))
