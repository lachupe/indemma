"""Messages between sessions and machines as events of the state store (FEAT.583, design point 5).

A `message` event has an id, a receiver (`to`: a session's name or id, a role, a machine, or `all`) and a text; an
`ack` event names the ids its session has read. A message to `all` is read per session; any other message is answered
by the first ack of a session it addresses.
"""
import datetime
import hashlib

import status_store

EVERYONE = "all"
UNANSWERED_MINUTES = 30
WINDOW_DAYS = 7


def ident(at: str, sender: str, text: str) -> str:
    return hashlib.sha1(f"{at}|{sender}|{text}".encode()).hexdigest()[:6]


def me(events: list[dict], session: dict | None = None, machine: str | None = None) -> dict:
    session = session if session is not None else status_store.session()
    said = [e for e in events if e["kind"] == "hello" and session.get("session") and e.get("session") == session["session"]]
    return {"session": session.get("session", ""), "name": session.get("name", ""), "role": said[-1].get("role", "") if said else "",
            "machine": machine or status_store.machine()}


def answers_to(who: dict) -> set[str]:
    names = {who.get("name", ""), who.get("role", ""), who.get("machine", ""), who.get("session", ""), who.get("session", "")[:8], EVERYONE}
    return {name.lower() for name in names if name}


def sender_of(event: dict) -> str:
    return event.get("name") or event.get("session", "")[:8] or event.get("machine", "")


def folded(events: list[dict]) -> list[dict]:
    found = {}
    for event in events:
        if event["kind"] == "message" and event.get("id"):
            found[event["id"]] = {**event, "acks": []}
    for event in events:
        if event["kind"] == "ack":
            for one in event.get("of", []):
                if one in found:
                    found[one]["acks"].append(event)
    return sorted(found.values(), key=lambda m: m["at"])


def read_by(message: dict, who: dict) -> bool:
    if message.get("to", "").lower() == EVERYONE:
        return any(a.get("session") == who.get("session") and a.get("machine") == who.get("machine") for a in message["acks"])
    return bool(message["acks"])


def mine(message: dict, who: dict) -> bool:
    return bool(who.get("session")) and message.get("session") == who["session"]


def unread(events: list[dict], who: dict, now: datetime.datetime, days: float = WINDOW_DAYS) -> list[dict]:
    first = now - datetime.timedelta(days=days)
    return [m for m in folded(events) if m.get("to", "").lower() in answers_to(who) and not mine(m, who)
            and not read_by(m, who) and status_store.moment(m["at"]) >= first]


def unanswered(events: list[dict], now: datetime.datetime, minutes: float = UNANSWERED_MINUTES) -> list[dict]:
    late = now - datetime.timedelta(minutes=minutes)
    return [m for m in folded(events) if m.get("to", "").lower() != EVERYONE and not m["acks"] and status_store.moment(m["at"]) <= late]


def line(message: dict) -> str:
    about = f" [{message['about']}]" if message.get("about") else ""
    when = status_store.moment(message["at"]).astimezone().strftime("%m-%d %H:%M")
    return f"{message['id']} {when} {sender_of(message)} -> {message.get('to', '')}{about}: {message.get('text', '')}"
