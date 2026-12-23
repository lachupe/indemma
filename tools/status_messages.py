"""Read the status store's messages, acknowledgements and reports as conversations."""
import datetime
import getpass
import re
import sys
import threading
import uuid

import status_store


EVERYONE = "all"
USER = "user"
ANSWERS = {"answered": "ANSWER", "delegated": "YOU DECIDE", "verdict": "VERDICT", "priority": "PRIORITY"}
KINDS = ("message", *ANSWERS)
UNANSWERED_MINUTES = 30
WINDOW_DAYS = 7
HELD_HOURS = 36


def ident() -> str:
    return uuid.uuid4().hex[:12]


def author(as_user: bool = False) -> dict:
    if as_user or not status_store.session()["session"]:
        return {"session": "", "name": getpass.getuser(), "actor": USER}
    return {}


def me(events: list[dict], session: dict | None = None, machine: str | None = None) -> dict:
    session = session if session is not None else status_store.session()
    said = next((e for e in reversed(events) if e["kind"] == "hello" and session.get("session")
                 and e.get("session") == session["session"]), {})
    return {"session": session.get("session", ""), "name": session.get("name", "") or said.get("name", ""),
            "role": said.get("role", ""), "machine": machine or status_store.machine()}


def answers_to(who: dict) -> set[str]:
    session = who.get("session", "")
    names = {who.get("name", ""), who.get("role", ""), who.get("machine", ""), session, session[:8], EVERYONE}
    if not session:
        names.add(USER)
    return {name.casefold() for name in names if name}


def holders(events: list[dict], machines: list[dict], now: datetime.datetime, hours: float = HELD_HOURS) -> dict[str, set[str]]:
    first = now - datetime.timedelta(hours=hours)
    latest: dict[str, dict] = {}
    groups = {EVERYONE, USER}
    for event in events:
        groups.add(event.get("machine", "").casefold())
        session = event.get("session", "")
        if not session or status_store.moment(event["at"]) < first:
            continue
        latest[session] = event
        if event["kind"] == "hello" and event.get("role"):
            groups.add(event["role"].casefold())
    for machine in machines:
        groups.add(machine.get("machine", "").casefold())
        if machine.get("at") and status_store.moment(machine["at"]) < first:
            continue
        for one in machine.get("sessions", []):
            if one.get("id"):
                latest[one["id"]] = {**latest.get(one["id"], {}), **({"name": one["name"]} if one.get("name") else {})}
    held: dict[str, set[str]] = {}
    for session, event in latest.items():
        for name in (session, session[:8]):
            held.setdefault(name.casefold(), set())
        name = event.get("name", "").casefold()
        if name and name not in groups:
            held.setdefault(name, set()).add(session)
    held.update({group: set() for group in groups})
    held.pop("", None)
    return held


def held_names(events: list[dict], machines: list[dict], now: datetime.datetime, hours: float = HELD_HOURS) -> set[str]:
    return set(holders(events, machines, now, hours))


def address(to: str, events: list[dict], machines: list[dict], now: datetime.datetime) -> str:
    sessions = holders(events, machines, now).get(to.casefold())
    if sessions is None:
        raise LookupError(to)
    if len(sessions) > 1:
        raise ValueError(f"{to!r} names {len(sessions)} sessions: {', '.join(sorted(sessions))}; send to one session id")
    return next(iter(sessions)) if sessions else to


def route(to: str, store=None) -> tuple[str, str]:
    store = store or status_store.store_root()
    if not status_store.ready(store):
        return to, ""
    now = status_store.now()
    events = status_store.read_events(store, since=now - datetime.timedelta(days=2))
    send_to = address(to, events, status_store.read_machines(store), now)
    return send_to, (to if send_to != to else "")


def receivers(store=None) -> list[str]:
    store = store or status_store.store_root()
    now = status_store.now()
    held = held_names(status_store.read_events(store, since=now - datetime.timedelta(days=2)), status_store.read_machines(store), now)
    return sorted(name for name in held if not re.fullmatch(r"[0-9a-f-]{8,36}", name))


def recipient(entry: dict) -> str:
    return entry.get("to", "").casefold()


def sender_of(event: dict) -> str:
    return event.get("name") or event.get("session", "")[:8] or event.get("machine", "")


def topic_of(event: dict) -> str:
    return event.get("topic") or event.get("about") or "General"


def mine(message: dict, who: dict) -> bool:
    if session := who.get("session"):
        return message.get("session") == session
    return message.get("actor") == USER and not message.get("session")


def waits_on_user(question: dict) -> bool:
    return recipient(question) in (USER, EVERYONE) and not mine(question, {"session": ""})


def to_session(message: dict) -> bool:
    return bool(message.get("session_to"))


def acked(message: dict) -> bool:
    if to_session(message):
        return any(a.get("session", "") == message["to"] for a in message["acks"])
    return bool(message["acks"])


def read_by(message: dict, who: dict) -> bool:
    if recipient(message) == EVERYONE:
        return any(a.get("session", "") == who.get("session", "") and a["machine"] == who["machine"] for a in message["acks"])
    return acked(message)


class Messages:
    def __init__(self, events: list[dict]):
        events = sorted(events, key=lambda e: e["at"])
        self.entries = [{**e, "acks": [], "responses": []} for e in events
                        if (e["kind"] in KINDS and e.get("id")) or e["kind"] in ("note", "topic")]
        names = {e["session"]: e["name"] for e in events if e.get("session") and e.get("name")}
        self.by_id = {entry["id"]: entry for entry in self.entries if entry.get("id")}
        for entry in self.entries:
            if not entry.get("name") and entry.get("session") in names:
                entry["name"] = names[entry["session"]]
            if entry.get("to") in names:
                entry["address"] = names[entry["to"]]
            parent = self.by_id.get(entry.get("parent"))
            if parent:
                parent["responses"].append(entry)
                if parent.get("type") == "question" and entry.get("type") == "answer":
                    parent.setdefault("answer", entry)
        for event in events:
            if event["kind"] == "ack":
                for ident in event.get("of", []):
                    if ident in self.by_id:
                        self.by_id[ident]["acks"].append(event)
            if event["kind"] == "message_state" and event.get("of") in self.by_id:
                self.by_id[event["of"]]["resolution"] = event

    def open_questions(self) -> list[dict]:
        return [e for e in reversed(self.entries) if e.get("type") == "question" and "answer" not in e]

    def reports(self) -> list[dict]:
        return [e for e in reversed(self.entries) if e["kind"] in ("note", "topic")
                or (recipient(e) == EVERYONE and not e.get("type"))]

    def pending_requests(self) -> list[dict]:
        return [e for e in self.entries if e.get("request") and
                e.get("resolution", {}).get("state", "pending") not in ("done", "superseded")]

    def threads(self) -> list[dict]:
        def latest(entry):
            return max([entry["at"], *(latest(reply) for reply in entry["responses"])])
        return sorted((entry for entry in self.entries if not entry.get("parent")), key=latest, reverse=True)

    def conversations(self) -> list[dict]:
        return [e for e in reversed(self.entries) if "answer" in e or
                (e["kind"] == "message" and not e.get("type") and recipient(e) != EVERYONE and e["responses"])]

    def unread(self, who: dict, now: datetime.datetime, days: float = WINDOW_DAYS) -> list[dict]:
        first = now - datetime.timedelta(days=days)
        routes = answers_to(who)
        return [e for e in self.entries if e["kind"] in KINDS and recipient(e) in routes and not mine(e, who)
                and (("answer" not in e) if e.get("type") == "question"
                     else not read_by(e, who) and status_store.moment(e["at"]) >= first)]

    def response_fields(self, kind: str, parent_id: str, who: dict) -> dict:
        parent = self.by_id.get(parent_id)
        if parent is None:
            raise ValueError(f"unknown message {parent_id}")
        if kind == "decided":
            if parent.get("type") != "question" or not waits_on_user(parent):
                raise ValueError(f"{parent_id} is not a question to the user")
            if "answer" in parent:
                raise ValueError(f"question {parent_id} is already answered")
            if parent.get("session"):
                return {"type": "answer", "parent": parent_id, "to": parent["session"], "session_to": True, "relayed": True}
            return {"type": "answer", "parent": parent_id, "to": parent.get("actor") or parent["machine"], "relayed": True}
        if kind == "answer":
            if parent.get("type") != "question":
                raise ValueError(f"{parent_id} is not a question")
            if "answer" in parent:
                raise ValueError(f"question {parent_id} is already answered")
            if recipient(parent) not in answers_to(who) or mine(parent, who):
                raise ValueError(f"question {parent_id} is addressed to {parent['to']}")
        if mine(parent, who):
            return {"type": kind, "parent": parent_id, "to": parent.get("to") or EVERYONE,
                    **({"session_to": True} if to_session(parent) else {})}
        if parent.get("session"):
            return {"type": kind, "parent": parent_id, "to": parent["session"], "session_to": True}
        return {"type": kind, "parent": parent_id, "to": parent.get("actor") or parent["machine"]}


def notify(topic: str, text: str, root=status_store.ROOT, report: bool = False) -> bool:
    try:
        fields = {**status_store.place(root), "id": ident(), "topic": topic, "text": text,
                  "actor": "tool", "name": topic, "session": ""}
        if not report:
            fields["to"] = "coordinator"
        if status_store.append("note" if report else "message", fields, root=root):
            return True
    except (OSError, ValueError) as error:
        print(f"status: {error}", file=sys.stderr)
    print(f"status: board notice unavailable — {text}", file=sys.stderr)
    return False


def post(to: str, text: str, topic: str = "", about: str = "", options: list[str] | None = None, as_user: bool = False,
         root=status_store.ROOT, write=status_store.append, request: bool = False, named: str = "", alert: bool = False) -> dict | None:
    fields = {**author(as_user), "id": ident(), "to": to, "text": text, "topic": topic, "about": about}
    if named:
        fields.update(session_to=True, address=named)
    if alert:
        fields["alert"] = True
    if options is not None:
        fields.update(type="question", options=options)
    if request:
        fields["request"] = True
    return write("message", fields, root=root)


def resolve(ident: str, state: str, text: str = "", as_user: bool = False,
            root=status_store.ROOT, write=status_store.append) -> dict | None:
    if state not in ("pending", "working", "blocked", "done", "superseded"):
        raise ValueError("request state must be pending, working, blocked, done or superseded")

    def fields(events):
        entry = Messages(events).by_id.get(ident)
        if not entry or not entry.get("request"):
            raise ValueError("no actionable request with that ID")
        who = me(events)
        if entry.get("checkpoint") and state == "superseded" and not as_user and who.get("role") != "coordinator":
            raise ValueError("only the user or coordinator may retire an obsolete check")
        if entry.get("checkpoint") and state != "superseded":
            role = entry["side"]
            session = who.get("session")
            receiver = entry.get("to")
            assigned = session == receiver or (receiver == "coordinator" and who.get("role") == "coordinator")
            if as_user or not session or not assigned or (role == "advisor" and session == entry["check_owner"]):
                raise ValueError("the assigned worker and a separate advisor must each report their own check")
            if entry.get("resolution", {}).get("state") == "blocked" and state not in ("done", "blocked"):
                raise ValueError("resolve the discrepancy with evidence")
            if state in ("done", "blocked") and not text.strip():
                raise ValueError("give evidence or a blocker for this review")
        if not as_user and not mine(entry, who) and recipient(entry) not in answers_to(who) and who.get("role") != "coordinator":
            raise ValueError("only the sender, recipient, coordinator or user can resolve this request")
        return {**author(as_user), "of": ident, "state": state, "text": text}

    return write("message_state", fields, root=root)


def respond(kind: str, parent: str, text: str, as_user: bool = False, root=status_store.ROOT,
            write=status_store.append, sync=status_store.sync) -> dict | None:
    sync()

    def fields(events: list[dict]) -> dict:
        who = me(events, {"session": "", "name": ""} if as_user else None)
        return {**author(as_user), **Messages(events).response_fields(kind, parent, who), "id": ident(), "text": text}

    return write("message", fields, root=root)


def ack(ids: list[str], as_user: bool = False, root=status_store.ROOT, write=status_store.append) -> dict | None:
    return write("ack", {**author(as_user), "of": ids}, root=root)


def user(machine: str | None = None) -> dict:
    return me([], {"session": "", "name": ""}, machine)


_threads: dict = {"events": None, "size": -1, "made": None}
_threads_lock = threading.Lock()


def threads_of(events: list[dict]) -> Messages:
    with _threads_lock:
        if _threads["events"] is events and _threads["size"] == len(events):
            return _threads["made"]
    made = Messages(events)
    with _threads_lock:
        _threads.update(events=events, size=len(events), made=made)
    return made


def unread_for_user(events: list[dict], now: datetime.datetime) -> list[dict]:
    who = user()
    return [m for m in threads_of(events).unread(who, now) if recipient(m) != who["machine"].casefold()]


def answers_of(messages: list[dict]) -> list[dict]:
    return [m for m in messages if m["kind"] in ANSWERS]


def unread(events: list[dict], who: dict, now: datetime.datetime, days: float = WINDOW_DAYS) -> list[dict]:
    return threads_of(events).unread(who, now, days)


def unanswered(events: list[dict], now: datetime.datetime, minutes: float = UNANSWERED_MINUTES) -> list[dict]:
    late = now - datetime.timedelta(minutes=minutes)
    return [e for e in threads_of(events).entries if e["kind"] == "message" and recipient(e) not in ("", EVERYONE)
            and ("answer" not in e if e.get("type") == "question" else not acked(e))
            and status_store.moment(e["at"]) <= late]


def line(message: dict) -> str:
    about = f" [{message['about']}]" if message.get("about") else ""
    when = status_store.moment(message["at"]).astimezone().strftime("%m-%d %H:%M")
    if message["kind"] in ANSWERS:
        verdict = f" ({message['verdict']})" if message.get("verdict") else ""
        return f"{message['id']} {when} {ANSWERS[message['kind']]} {message.get('ticket', '')}{verdict}: {message.get('text', '')}"
    kind = message.get("type")
    label = "Question · " if kind == "question" else f"{kind.capitalize()} to {message['parent']} · " if kind else ""
    label = ("ALERT · " if message.get("alert") else "") + label
    address = f" -> {message.get('address', message['to'])}" if message.get("to") else ""
    return (f"{message.get('id', '—')} {when} {label}{sender_of(message)}{address}{about}: "
            f"{message.get('text', '')}")


def option_lines(question: dict) -> list[str]:
    return [f"{n}. {option}{' (recommended)' if n == 1 else ''}" for n, option in enumerate(question.get("options", []), 1)]


def thread_lines(entry: dict, indent: str = "  ") -> list[str]:
    first, *rest = line(entry).splitlines()
    lines = [indent + first, *(indent + "  " + part for part in rest)]
    lines.extend(indent + "  " + option for option in option_lines(entry))
    for reply in entry["responses"]:
        lines.extend(thread_lines(reply, indent + "  "))
    return lines
