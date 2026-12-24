"""What git adds to the timeline (FEAT.771): tickets named in the commits of a gated branch, commit days of a branch, and
landings read from the merge commits. Each reader returns plain data and never raises: a failed git call is a gap."""
import datetime
import re
import subprocess
import time

import ticket_ids

TRAILER = re.compile(r"(?im)^(?:fixes|refs|ticket|tickets|closes)\s*:\s*(.+)$")
LEADING = re.compile(rf"^\W*({ticket_ids.ID})\b")
UTC = datetime.timezone.utc
LANDING_DAYS = 400
EXTRA_SECONDS = 300


def run(root, *args: str, data: str | None = None) -> bytes:
    try:
        done = subprocess.run(["git", "-C", str(root), *args], input=data.encode() if data is not None else None,
                              capture_output=True, timeout=90)
    except (OSError, subprocess.SubprocessError):
        return b""
    return done.stdout if done.returncode == 0 else b""


def ids_in(message: str) -> list[str]:
    subject = message.splitlines()[0] if message else ""
    named = [ident for line in TRAILER.findall(message) for ident in ticket_ids.TICKET.findall(line)]
    first = LEADING.match(subject)
    return list(dict.fromkeys([*([first[1]] if first else []), *named]))


def messages(root, shas: list[str]) -> dict[str, str]:
    if not shas:
        return {}
    data, found, at = run(root, "cat-file", "--batch", data="\n".join(shas) + "\n"), {}, 0
    while at < len(data):
        end = data.find(b"\n", at)
        if end < 0:
            break
        head = data[at:end].split()
        if len(head) < 3 or head[-1] == b"missing":
            at = end + 1
            continue
        size = int(head[2])
        body = data[end + 1:end + 1 + size].decode("utf-8", "replace")
        if head[1] == b"commit":
            found[head[0].decode()] = body.partition("\n\n")[2]
        at = end + 1 + size + 1
    return found


def branch_ticket_ids(root, branch_shas: dict[str, set[str]]) -> dict[str, list[str]]:
    wanted = sorted({sha for shas in branch_shas.values() for sha in shas})
    said = messages(root, wanted)
    found = {}
    for name, shas in branch_shas.items():
        ids = list(dict.fromkeys(ident for sha in sorted(shas) for ident in ids_in(said.get(sha, ""))))
        if ids:
            found[name] = ids
    return found


def commit_days(root, branches: list[str], main: str = "origin/main") -> dict[str, list[datetime.datetime]]:
    refs = set(run(root, "for-each-ref", "refs/remotes/origin", "refs/heads", "--format=%(refname:short)").decode().split())
    found: dict[str, list[datetime.datetime]] = {}
    for name in branches:
        ref = next((one for one in (f"origin/{name}", name) if one in refs), "")
        out = run(root, "log", "-300", "--format=%ct", ref, f"^{main}") if ref else b""
        if out:
            found[name] = sorted(datetime.datetime.fromtimestamp(int(word), UTC) for word in out.decode().split() if word.isdigit())
    return found


def landings(root, main: str = "origin/main", days: int = LANDING_DAYS) -> list[dict]:
    import status_board
    try:
        return status_board.landings_at(root, main, days)
    except Exception:
        return []


def landing_members(root, branch: str) -> dict:
    package = branch.partition("/")[2]
    for main in ("origin/main", "HEAD"):
        for one in reversed(landings(root, main, 3)):
            if package and one["package"] == package:
                tickets = list(dict.fromkeys([*one["tickets"], *(i for name in one["branches"] for i in ticket_ids.of_branch(name))]))
                return {"branches": one["branches"], "tickets": tickets}
    return {}


CACHE: dict = {}


def extra(root, board: dict) -> dict:
    import status_timeline
    import task_index
    key = (board.get("main"), len(board.get("records", ())), int(time.time() // EXTRA_SECONDS))
    if CACHE.get("key") == key:
        return CACHE["value"]
    events = board.get("events", [])
    index = status_timeline.build_index(events)
    shas: dict[str, set[str]] = {}
    for name, items in index["by_branch"].items():
        if name not in index["branch_tickets"] and not ticket_ids.of_branch(name):
            found = {event["sha"] for _, event in items if event.get("kind") in ("gate", "handover") and event.get("sha")}
            if found:
                shas[name] = found
    loose = branch_ticket_ids(root, shas)
    index = status_timeline.build_index(events, {"loose": loose})
    wanted = sorted({name for record in board.get("records", []) if record.get("status") not in task_index.FINAL
                     for name in status_timeline.ticket_branches(record, index)})
    gated = [name for name, items in index["by_branch"].items() if any(e.get("kind") in ("gate", "handover") for _, e in items)]
    value = {"landings": landings(root), "loose": loose, "commits": commit_days(root, wanted),
             "gated_branches": len(gated), "unclaimed_branches": sum(name not in index["branch_tickets"] for name in gated)}
    CACHE.update(key=key, value=value)
    return value
