import datetime
import hashlib

import status_board
import status_messages
import status_store


def due(events, machines, now, since):
    messages = status_messages.Messages(events)
    yield from checkpoints(events, messages, machines, now, since)
    sent = {entry.get("followup_of") for entry in messages.entries}
    coordinators = {e.get("session") for e in events if e.get("role") == "coordinator"}
    progress = {}
    latest = {}
    candidates = []
    for event in sorted(events, key=lambda e: e["at"]):
        owner = event.get("session")
        kind = event["kind"]
        if event.get("actor") == "tool":
            continue
        if owner and (kind in ("session", "stage", "status", "handover", "landed", "gate", "topic") or event.get("handoff")):
            progress[owner] = event
        if event.get("topic") and (kind == "topic" or event.get("handoff")):
            latest[event["topic"].casefold()] = event
    registrations = status_board.topics_of(events)
    for owner, entry in progress.items():
        if entry["kind"] != "session" or entry.get("state") != "working" or not entry.get("next") or status_board.blocker(entry):
            continue
        topics = entry.get("topics") or registrations.get(owner, {}).get("topics", [])
        if not topics:
            continue
        previous = latest.get(topics[0].casefold(), {})
        if previous.get("session") == owner and previous.get("state") == "working" and previous.get("next") and previous["at"] >= since:
            continue
        key = hashlib.sha256(f"{owner}/{entry['at']}".encode()).hexdigest()[:16]
        report = {**entry, "topic": topics[0], "id": "session-" + key}
        candidates.append((report, report, 30, "Session has an unfinished next step"))
    pending = {q.get("session") for q in messages.open_questions() if status_messages.waits_on_user(q)}
    for question in messages.entries:
        answer = question.get("answer")
        if answer and answer.get("actor") == "user" and status_messages.waits_on_user(question):
            candidates.append((answer, question, 10, "User answered"))
    for entry in latest.values():
        if status_board.blocker(entry) or not entry.get("next"):
            continue
        if entry.get("handoff") and entry.get("resume"):
            candidates.append((entry, entry, 10, "Continue handover"))
        elif entry["kind"] == "topic" and entry.get("state") == "working":
            candidates.append((entry, entry, 30, "Topic needs a progress check"))
    active = set()
    for machine in machines:
        if status_board.live_machine(machine, now):
            active.update(job.get("session") for job in machine.get("jobs", []))
            active.update(row["id"] for row in machine.get("sessions", []) if row.get("status") in ("working", "busy")
                          and now.timestamp() - float(row.get("updated") or 0) < 600)
    for trigger, source, minutes, reason in candidates:
        owner = source.get("session")
        ident = trigger.get("id")
        if not owner or owner in coordinators or owner.startswith("coordinator-") or owner in active or owner in pending:
            continue
        if not ident or ident in sent or trigger["at"] < since or source.get("topic", "").casefold() == "coordinator":
            continue
        if now - status_store.moment(trigger["at"]) < datetime.timedelta(minutes=minutes):
            continue
        topic = source.get("topic", "")
        if latest.get(topic.casefold(), {}).get("at", "") > trigger["at"]:
            continue
        last = progress.get(owner, {})
        if last.get("at", "") > trigger["at"]:
            if last.get("kind") != "session" or status_board.blocker({**last, "state": "idle"}):
                continue
            stale_work = last.get("state") == "working" and now - status_store.moment(last["at"]) >= datetime.timedelta(minutes=30)
            if last.get("state") not in ("closed", "idle") and not stale_work:
                continue
        reference = source["at"] if source["kind"] == "session" else source["id"]
        yield {"followup_of": ident, "topic": topic or "Work follow-up", "about": source.get("about", ""),
               "text": f"{reason} · source {reference} · owner {owner}. Check pickup and current holds. "
                       "Confirm progress with evidence or report the blocker. Respect pauses and existing permissions.",
               "request": True, "to": "coordinator", "actor": "tool", "name": "Work follow-up"}


def review_pairs(messages):
    pairs = {}
    for entry in messages.entries:
        if entry.get("actor") == "tool" and entry.get("checkpoint") and entry.get("side") in ("worker", "advisor"):
            pairs.setdefault(entry["checkpoint"], {})[entry["side"]] = entry
    return pairs


def review_holds(events, branch):
    if not branch or branch in ("HEAD", "main"):
        return []
    return [f"Design check {key} on {branch} is blocked. See Overview for evidence and resolve the review."
            for key, pair in review_pairs(status_messages.Messages(events)).items()
            if any(item.get("check_branch") == branch and item.get("resolution", {}).get("state") == "blocked"
                   for item in pair.values())]


def checkpoints(events, messages, machines, now, since):
    def elapsed(at):
        return (now - status_store.moment(at)).total_seconds()
    seen = {e.get("followup_of") for e in messages.entries}
    pairs = review_pairs(messages)
    latest = {}
    for key, pair in pairs.items():
        first = next(iter(pair.values()))
        owner = first["check_owner"]
        latest[owner] = pair
        states = [item.get("resolution", {}).get("state") for item in pair.values()]
        if len(states) == 2 and all(value in ("done", "superseded") for value in states):
            continue
        alarm = "review:" + key
        if alarm in seen or ("blocked" not in states and elapsed(first["at"]) < 600):
            continue
        if "blocked" in states or any(item.get("to") != "coordinator" and item.get("resolution", {}).get("state") != "done" for item in pair.values()):
            yield {"followup_of": alarm, "topic": first["topic"], "request": True, "to": "coordinator",
                   "actor": "tool", "name": "Work follow-up",
                   "text": f"Review {key} needs intervention. Compare both reports, check the original request and holds. "
                           "Do not advance disputed work until the discrepancy is resolved."}
    registered = status_board.topics_of(events)
    started, sessions = {}, {}
    for event in sorted(events, key=lambda e: e["at"]):
        owner = event.get("session")
        if not owner or event["kind"] != "session" or not event.get("state"):
            continue
        sessions[owner] = event
        if event["state"] == "working":
            started.setdefault(owner, max(since, event["at"]))
        else:
            started.pop(owner, None)
    live = {s["id"]: s for m in machines if status_board.live_machine(m, now) for s in m.get("sessions", [])
            if s.get("id") and s.get("status") in ("working", "busy")
            and now.timestamp() - float(s.get("updated") or 0) < 600}
    advisors = sorted(who for who, info in registered.items() if info.get("role") == "advisor" and who in live)
    for owner, start in started.items():
        hello = registered.get(owner, {})
        if owner not in live or owner.startswith("coordinator-") or hello.get("role") in ("coordinator", "advisor"):
            continue
        row = sessions[owner]
        topics = row.get("topics") or hello.get("topics") or []
        if not topics or status_board.blocker(row) or not hello.get("role"):
            continue
        prior = latest.get(owner, {})
        if prior:
            outcomes = [item.get("resolution", {}) for item in prior.values()]
            if len(prior) == 2 and not any(r.get("state") == "superseded" for r in outcomes):
                if not all(r.get("state") == "done" for r in outcomes):
                    continue
                start = max(start, *(r["at"] for r in outcomes))
            elif any(r.get("state") == "superseded" for r in outcomes):
                if start <= max(r.get("at", "") for r in outcomes):
                    continue
        if elapsed(start) < 1800:
            continue
        key = hashlib.sha256(f"{owner}/{start}".encode()).hexdigest()[:16]
        advisor = next((who for who in advisors if who != owner), "coordinator")
        for side, recipient in (("worker", owner), ("advisor", advisor)):
            ident = key + ":" + side
            if ident in seen:
                continue
            instruction = ("Report current progress, evidence and next step." if side == "worker" else
                           "Independently inspect the request, design and current changes. If involved, report blocked and seek another reviewer.")
            yield {"followup_of": ident, "checkpoint": key, "check_owner": owner, "check_branch": row.get("branch", ""), "side": side,
                   "actor": "tool", "name": "Design checkpoint", "topic": topics[0], "request": True, "to": recipient,
                   "text": f"Review {key} · {side} · owner {owner} · {row.get('branch', '')}. {instruction} "
                           "Is the work correct, sound and aligned with the original goal? Resolve done with evidence and next step if aligned. "
                           "Resolve blocked with the discrepancy or missing evidence otherwise. Hold disputed work."}


def enqueue(root, events, machines, now, since):
    result = list(events)
    for request in due(events, machines, now, since):
        def fields(current, request=request):
            match = next((item for item in due(current, machines, now, since)
                          if item["followup_of"] == request["followup_of"]), None)
            if not match:
                raise AlreadyHandled
            return {**match, "id": status_messages.ident()}
        try:
            saved = status_store.append("message", fields, root=root)
        except AlreadyHandled:
            continue
        if saved:
            result.append(saved)
    return result


class AlreadyHandled(Exception):
    pass
