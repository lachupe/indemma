"""Board messages reach a session that waits (FEAT.608, docs/manual/status-board.md "Waking a session")."""
import datetime
import json
import os
import sys
import time
from pathlib import Path

import status_messages
import status_store

RECENT_HOURS = 6
CHECK_SECONDS = 20
PULL_SECONDS = 60
WAIT_MINUTES = 110
WAITER_LINE = ("status: no waiter for this session: start `tools/status.py wait` as a background command "
               "(run_in_background, timeout 7200000) so board messages wake you")


def directed(found: list[dict]) -> list[dict]:
    return [m for m in found if status_messages.recipient(m) != status_messages.EVERYONE]


def recent_broadcasts(found: list[dict], now: datetime.datetime) -> list[dict]:
    first = now - datetime.timedelta(hours=RECENT_HOURS)
    mine = directed(found)
    return [m for m in found if m not in mine and status_store.moment(m["at"]) >= first]


def turn_lines(found: list[dict], now: datetime.datetime, waiting: bool | None) -> list[str]:
    mine = directed(found)
    broadcasts = [m for m in found if m not in mine]
    recent = recent_broadcasts(found, now)
    lines = []
    if mine:
        lines.append(f"status: {len(mine)} message(s) to you; answer or reply, then `tools/status.py ack ID...`")
        for one in mine:
            lines.append(f"  {status_messages.line(one)}")
            lines.extend(f"    {choice}" for choice in status_messages.option_lines(one))
    if recent:
        lines.append(f"status: {len(recent)} broadcast(s) of the last {RECENT_HOURS} hours; `tools/status.py ack ID...` after reading")
        lines.extend(f"  {status_messages.line(one)}" for one in recent)
    if older := len(broadcasts) - len(recent):
        lines.append(f"status: {older} older broadcast(s): tools/status.py inbox --all, then `tools/status.py ack --all`")
    return lines


def stop_reason(found: list[dict], waiting: bool) -> str:
    mine = directed(found)
    parts = []
    if mine:
        parts.append("Board messages to you are unread; answer or reply, then `tools/status.py ack ID...`:\n"
                     + "\n".join(f"  {status_messages.line(one)}" for one in mine))
    return "\n".join(parts)


def controller_wakes() -> bool:
    return os.environ.get("INDEMMA_WAKE") == "adapter"


def waiters_dir(store: Path) -> Path:
    return store / ".git" / "waiters"


def started(pid: int) -> str:
    try:
        return Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[19]
    except (OSError, IndexError):
        return ""


def record(store: Path, session: str, pid: int) -> None:
    folder = waiters_dir(store)
    folder.mkdir(parents=True, exist_ok=True)
    (folder / session).write_text(json.dumps({"pid": pid, "start": started(pid)}) + "\n")


def waiter_of(store: Path, session: str) -> dict:
    try:
        return json.loads((waiters_dir(store) / session).read_text())
    except (OSError, ValueError):
        return {}


def waiting(store: Path, session: str) -> bool:
    found = waiter_of(store, session)
    return bool(found.get("pid")) and bool(found.get("start")) and started(int(found["pid"])) == found["start"]


def pull_if_stale(store: Path, seconds: float = PULL_SECONDS) -> None:
    stamp = store / ".git" / "pulled-at"
    with status_store.locked(store, "status-wake.lock"):
        if stamp.is_file() and time.time() - stamp.stat().st_mtime < seconds:
            return
        _, error = status_store.pull(store)
        if error:
            print(f"status: waiting on local events only ({error})", file=sys.stderr)
        else:
            stamp.touch()


def unread_now(store: Path) -> list[dict]:
    now = status_store.now()
    events = status_store.read_events(store, since=now - datetime.timedelta(days=status_messages.WINDOW_DAYS + 1))
    return status_messages.unread(events, status_messages.me(events), now)


def readable_unread(store: Path, said: set) -> list[dict]:
    try:
        return directed(unread_now(store))
    except status_store.BadEvent as error:
        if str(error) not in said:
            said.add(str(error))
            print(f"status: {error}; waiting on until the store reads again", file=sys.stderr)
        return []


def owner_gone() -> bool:
    pid = os.environ.get("CLAUDE_PID", "")
    return pid.isdigit() and not Path(f"/proc/{pid}").exists()


def wait(minutes: float = WAIT_MINUTES, check: float = CHECK_SECONDS) -> int:
    session = status_store.session()["session"]
    store = status_store.store_root()
    if not session:
        print("status: wait belongs to a session (CLAUDE_CODE_SESSION_ID or CODEX_SESSION_ID); none is set", file=sys.stderr)
        return 2
    if not status_store.ready(store):
        print(f"status: no state store at {store}: run tools/status.py setup", file=sys.stderr)
        return 2
    me = os.getpid()
    record(store, session, me)
    end = time.time() + minutes * 60
    said = set()
    seen = {one["id"] for one in readable_unread(store, said)}
    while True:
        pull_if_stale(store)
        found = [one for one in readable_unread(store, said) if one["id"] not in seen]
        if found:
            print(f"status: {len(found)} message(s) to you; answer or reply, then `tools/status.py ack ID...`")
            for one in found:
                print(f"  {status_messages.line(one)}")
                for choice in status_messages.option_lines(one):
                    print(f"    {choice}")
            return 0
        if waiter_of(store, session).get("pid") != me:
            print("status: another waiter took over for this session")
            return 0
        if owner_gone():
            return 0
        if time.time() >= end:
            print("status: no message; run the waiter again")
            return 0
        time.sleep(check)
