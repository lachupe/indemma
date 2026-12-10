"""The board (FEAT.583): what the state store, origin's branches and the task records on origin/main say together.

`collect` reads; everything else is a function of what it read, so each rule of the lost-items report is tested alone.
"""
import datetime
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import accept  # noqa: E402
import status_messages  # noqa: E402
import status_store  # noqa: E402
import task_index  # noqa: E402

KINDS = {"mapedit": "map edits", "fix": "fixes", "feature": "features", "perf": "perf"}
COLUMNS = ["open", *task_index.STAGES, "closed"]
IN_WORK = ("fixing", "gate")
SILENT_HOURS = 24
READY_HOURS = 2
ADRIFT_DAYS = 3
FORGOTTEN_DAYS = 30
MACHINE_MINUTES = 30
RECORDS = "docs/tasks/backlog"
GOALS = "docs/plan/goals.md"
NAMED = re.compile(r"\b(fix|feat|mapedit|perf)[/-]?(\d+)(?![\d.])", re.I)
BAKE_TRACK = "docs/plan/bake-track.md"
LANDED_SHOWN = 5
JOB_KINDS = (("bake", ("land_package", "release.sh", "release_bake", "preview_bake", "props_bake", "bake.sh")),
             ("landing", ("land.sh",)),
             ("screenshots", ("capture", "verify_tickets", "shot")),
             ("tests", ("quick_gate", "run_all", "unittest", "pytest", "test")))
LANDING_DAYS = 14
LANDING_TOGETHER = 5400
LANDING_CLOSE = 900
TICKET = re.compile(r"\b(?:FIX|FEAT|MAPEDIT|PERF)\.\d+\b")
MERGED = re.compile(r"^Merge (?:remote-tracking branch|branch|commit) '(?:origin/)?([^']+)' into land\d*/(\S+)")
HEX = re.compile(r"[0-9a-f]{40}")
CHANGE = re.compile(r"^CHANGELOG: (.+)")
RANGE = re.compile(r"\b(FIX|FEAT|MAPEDIT|PERF)\.(\d+)-(\d+)\b")
BARE = re.compile(r"\b(FIX|FEAT|MAPEDIT|PERF)(\.\d+)((?:\s*[,/]\s*\d+\b(?!\.\d))+)")
GOAL = re.compile(r"^## [^\n]*\n(.*?)(?=^## |\Z)", re.S | re.M)
GOAL_CHARS = 420
SHOTS = re.compile(r"^Pipeline: landed tickets to shots \(([^)]*)\)")


def records_at(root, ref: str = "origin/main") -> list[dict]:
    names = [n for n in status_store.git(root, "ls-tree", "-r", "--name-only", ref, RECORDS).stdout.splitlines()
             if n.endswith(".md") and n.count("/") == RECORDS.count("/") + 2]
    done = subprocess.run(["git", "-C", str(root), "cat-file", "--batch"], input="".join(f"{ref}:{n}\n" for n in names).encode(),
                          capture_output=True)
    data, at, rows = done.stdout, 0, []
    for name in names:
        end = data.index(b"\n", at)
        size = int(data[at:end].split()[-1])
        text = data[end + 1:end + 1 + size].decode()
        at = end + 2 + size
        if not text.startswith("---\n"):
            continue
        row = task_index.front_of(text)
        row["path"] = name
        row["title"] = task_index.read_title(text)
        asked = accept.questions_of(text) if row["status"] not in task_index.FINAL else {}
        row["questions"] = len(asked.get("items") or [])
        row["asked"] = [" ".join(item) if isinstance(item, list) else str(item) for item in asked.get("items") or []]
        row["goal"], row["mentions"] = goal_of(text, row["id"])
        rows.append(row)
    return rows


def goal_of(text: str, ident: str) -> tuple[str, list[str]]:
    found = GOAL.search(text)
    body = found.group(1).strip() if found else ""
    first = " ".join(body.split("\n\n")[0].split())
    mentions = [i for i in dict.fromkeys(TICKET.findall(body)) if i != ident][:8]
    return (first if len(first) <= GOAL_CHARS else first[: GOAL_CHARS - 1] + "…"), mentions


def created_at(root, ref: str = "origin/main") -> dict[str, int]:
    log = status_store.git(root, "log", ref, "--diff-filter=A", "--format=@%ct", "--name-only", "--", RECORDS, timeout=120).stdout
    found: dict[str, int] = {}
    unix = 0
    for line in log.splitlines():
        if line.startswith("@"):
            unix = int(line[1:])
        elif line.endswith(".md"):
            found[line.rsplit("/", 1)[-1][:-3]] = unix
    return found


def branches_at(root, main: str = "origin/main") -> list[dict]:
    listed = status_store.git(root, "for-each-ref", "refs/remotes/origin", "--no-merged", main,
                              "--format=%(refname:lstrip=3) %(objectname) %(committerdate:unix)").stdout.splitlines()
    return [{"name": name, "sha": sha, "committed": int(when)} for name, sha, when in (line.split() for line in listed)
            if name != "HEAD"]


def collect(root=ROOT, store: Path | None = None, fetch: bool = True) -> dict:
    store = store or status_store.store_root()
    notes = []
    if fetch:
        if status_store.git(root, "fetch", "-q", "origin", timeout=90).returncode != 0:
            notes.append("origin could not be fetched: the branches and records are as of the last fetch")
        ok, said = status_store.sync(store)
        if not ok:
            notes.append(f"the state store is not in step with origin: {said}")
    return {"main": status_store.git(root, "rev-parse", "--short", "origin/main").stdout.strip(), "notes": notes,
            "records": records_at(root), "branches": branches_at(root),
            "goals": status_store.git(root, "show", f"origin/main:{GOALS}").stdout, "landings": landings_at(root),
            "bake_track": status_store.git(root, "show", f"origin/main:{BAKE_TRACK}").stdout,
            "created": created_at(root),
            "events": status_store.read_events(store) if status_store.ready(store) else [],
            "machines": status_store.read_machines(store) if status_store.ready(store) else []}


def landings_of(log: str, together: int = LANDING_TOGETHER) -> list[dict]:
    rows = []
    for line in log.splitlines():
        sha, _, rest = line.partition("\t")
        unix, _, subject = rest.partition("\t")
        if unix.isdigit():
            rows.append((int(unix), sha, subject))
    found: list[dict] = []
    for unix, sha, subject in sorted(rows):
        merged, shots, change = MERGED.match(subject), SHOTS.match(subject), CHANGE.match(subject)
        if not (merged or shots or change):
            continue
        last = found[-1] if found and not found[-1]["shots"] and unix - found[-1]["at"] <= together else None
        if change and found and not found[-1]["changes"] and unix - found[-1]["at"] <= LANDING_CLOSE:
            last = found[-1]
        if merged and last and last["package"] not in ("", merged.group(2)):
            last = None
        if last is None:
            if shots and found and unix - found[-1]["at"] <= together and not found[-1]["shots"]:
                last = found[-1]
            else:
                last = {"package": "", "branches": [], "tickets": [], "changes": [], "at": 0, "sha": "", "shots": False}
                found.append(last)
        if merged:
            last["package"] = merged.group(2)
            if not HEX.fullmatch(merged.group(1)) and merged.group(1) not in last["branches"]:
                last["branches"].append(merged.group(1))
        elif change:
            last["changes"].append(change.group(1))
        else:
            last["tickets"], last["shots"] = TICKET.findall(shots.group(1)), True
        last["at"], last["sha"] = unix, sha
    return found


def landings_at(root, main: str = "origin/main", days: int = LANDING_DAYS) -> list[dict]:
    return landings_of(status_store.git(root, "log", main, f"--since={days} days ago", "--format=%H%x09%ct%x09%s",
                                        "--grep=^Merge .* into land", "--grep=^CHANGELOG: ", "--grep=^Pipeline: landed").stdout)


def cells(line: str) -> list[str]:
    return [cell.strip() for cell in line.strip().strip("|").split("|")]


TRACK_COLUMNS = ("goal", "topic", "group")


def tracks(goals: str, records: list[dict]) -> list[dict]:
    state = {row["id"]: row for row in records}
    found: list[dict] = []
    head: list[str] = []
    for line in goals.splitlines():
        if not line.startswith("|"):
            head = []
            continue
        row = cells(line)
        if not head:
            head = [name.split("(")[0].strip().lower() for name in row]
            continue
        if set("".join(row)) <= set("-: ") or len(row) != len(head):
            continue
        said = dict(zip(head, row))
        key = next((name for name in TRACK_COLUMNS if name in said), "")
        if not key:
            continue
        level = "goal" if key == "goal" else "topic"
        bold = re.search(r"\*\*(.+?)\*\*", said[key])
        name = (bold.group(1) if bold else said[key]).split("(")[0].strip(" :*")
        named = RANGE.sub(lambda m: " ".join(f"{m.group(1)}.{n}" for n in range(int(m.group(2)), int(m.group(3)) + 1))
                          if 0 < int(m.group(3)) - int(m.group(2)) <= 60 else m.group(0), said.get("tickets", ""))
        named = BARE.sub(lambda m: m.group(1) + m.group(2) + "".join(
            f"{sep}{m.group(1)}.{n}" for sep, n in re.findall(r"(\s*[,/]\s*)(\d+)", m.group(3))), named)
        ids = list(dict.fromkeys(TICKET.findall(named)))
        found.append({"level": level, "name": name, "who": said.get("owner") or said.get("who") or "",
                      "tickets": [{**state.get(i, {}), "id": i, "column": column(state[i]) if i in state else "unknown",
                                   "title": state[i]["title"] if i in state else ""} for i in ids]})
    return found


def column(row: dict) -> str:
    if row["status"] in task_index.FINAL:
        return "closed"
    return row.get("stage") if row.get("stage") in task_index.STAGES else "open"


def counts(records: list[dict]) -> dict[str, dict[str, int]]:
    table = {kind: dict.fromkeys(COLUMNS, 0) for kind in KINDS}
    for row in records:
        table[row["kind"]][column(row)] += 1
    return table


def waits_on_user(records: list[dict]) -> dict[str, list[dict]]:
    active = [r for r in records if r["status"] not in task_index.FINAL]
    return {"questions": [r for r in active if r.get("questions")],
            "to check": [r for r in active if r.get("stage") == "user"],
            "to decide": [r for r in active if r["status"] in ("needs-decision", "blocked") and not r.get("questions")]}


def slices(events: list[dict]) -> dict[str, dict]:
    found: dict[str, dict] = {}
    for event in events:
        names = [event["branch"]] if event.get("branch") else []
        names += event.get("branches") or []
        for name in names:
            entry = found.setdefault(name, {})
            entry[event["kind"]] = event
            entry["last"] = event
            if event.get("ticket") and event["ticket"] not in entry.setdefault("tickets", []):
                entry["tickets"].append(event["ticket"])
    return found


def landed_step(event: dict) -> bool:
    return event["kind"] == "landed" or (event["kind"] == "package" and str(event.get("step", "")).startswith("LANDED"))


def taken(entry: dict) -> bool:
    ready = entry.get("handover")
    return any(entry.get(kind) and (not ready or entry[kind]["at"] >= ready["at"]) for kind in ("queue", "package", "landed"))


def age_hours(now: datetime.datetime, unix: float) -> float:
    return (now.timestamp() - unix) / 3600


def last_seen(branch: dict, entry: dict | None) -> float:
    seen = branch["committed"]
    if entry and entry.get("last"):
        seen = max(seen, status_store.moment(entry["last"]["at"]).timestamp())
    return seen


def silent_branches(branches: list[dict], found: dict[str, dict], now: datetime.datetime, hours: float = SILENT_HOURS,
                    forgotten_days: float = FORGOTTEN_DAYS) -> tuple[list[dict], int]:
    silent, forgotten = [], 0
    for branch in branches:
        entry = found.get(branch["name"])
        if entry and taken(entry):
            continue
        age = age_hours(now, last_seen(branch, entry))
        if age > forgotten_days * 24:
            forgotten += 1
        elif age > hours:
            silent.append({**branch, "hours": age})
    return sorted(silent, key=lambda b: b["hours"]), forgotten


def ready_not_taken(branches: list[dict], found: dict[str, dict], now: datetime.datetime, hours: float = READY_HOURS) -> list[dict]:
    waiting = []
    for branch in branches:
        entry = found.get(branch["name"], {})
        ready = entry.get("handover")
        if not ready or ready.get("result") != "ok" or ready.get("sha") != branch["sha"] or taken(entry):
            continue
        age = age_hours(now, status_store.moment(ready["at"]).timestamp())
        if age > hours:
            waiting.append({**branch, "hours": age, "by": ready.get("name") or ready.get("session", "")[:8]})
    return sorted(waiting, key=lambda b: -b["hours"])


def sessions_of(board: dict) -> list[dict]:
    hello, last, noted = topics_of(board["events"]), {}, {}
    for event in board["events"]:
        if not event.get("session"):
            continue
        if event["kind"] == "note":
            noted[event["session"]] = event
        elif event["kind"] not in ("hello", "ack") and (event.get("branch") or event.get("ticket")):
            last[event["session"]] = event
    found = []
    for machine in board["machines"]:
        for one in machine.get("sessions", []):
            said = hello.get(one.get("id", ""), {})
            found.append({**one, "machine": machine["machine"], "role": said.get("role", ""), "topics": said.get("topics") or [],
                          "last": last.get(one.get("id", "")), "note": noted.get(one.get("id", ""))})
    return found


def kind_of(command: str) -> str:
    return next((kind for kind, words in JOB_KINDS if any(word in command for word in words)), "other")


def track_of(board: dict) -> dict[str, str]:
    found: dict[str, str] = {}
    for one in tracks(board.get("goals", ""), board["records"]):
        for ticket in one["tickets"]:
            found.setdefault(ticket["id"], one["name"])
    for ident in TICKET.findall(board.get("bake_track", "")):
        found.setdefault(ident, "bake track")
    return found


def who(event: dict | None, names: dict[str, str]) -> str:
    if not event:
        return "unknown"
    return event.get("name") or names.get(event.get("session", "")) or event.get("session", "")[:8] or "unknown"


def tickets_of(found: dict[str, dict], branches: list[str], text: str = "") -> list[str]:
    named = [f"{kind.upper()}.{number}" for name in [text, *branches] for kind, number in NAMED.findall(name)]
    ids = TICKET.findall(text) + named + [i for name in branches for i in TICKET.findall(name) + found.get(name, {}).get("tickets", [])]
    return list(dict.fromkeys(ids))


def queue(board: dict, now: datetime.datetime, shown: int = LANDED_SHOWN) -> dict[str, list[dict]]:
    found, tracked = slices(board["events"]), track_of(board)
    titles = {row["id"]: row["title"].removeprefix(row["id"]).lstrip(" —:") for row in board["records"]}
    names = {one.get("id", ""): one.get("name", "") for machine in board["machines"] for one in machine.get("sessions", [])}
    queued = {e["package"]: e for e in board["events"] if e["kind"] == "queue" and e.get("package")}

    def item(kind: str, session: str, tickets: list[str], hours: float, what: str, machine: str) -> dict:
        return {"kind": kind, "session": session, "tickets": tickets, "hours": max(hours, 0.0), "what": what, "machine": machine,
                "track": next((tracked[t] for t in tickets if t in tracked), "unknown" if not tickets else "none"),
                "about": next((titles[t] for t in tickets if titles.get(t)), "")}

    running, waiting = [], []
    for machine in board["machines"]:
        late = age_hours(now, status_store.moment(machine["at"]).timestamp())
        for job in machine.get("jobs", []):
            session = names.get(job.get("session", "")) or job.get("session", "")[:8] or "unknown"
            one = item(kind_of(job.get("what", "") + " " + job["name"]), session, tickets_of(found, [job.get("branch", "")], job.get("what", "")),
                       job["minutes"] / 60 + late, f"{job['name']}: {job.get('what', '')}", machine["machine"])
            (waiting if job.get("waiting") else running).append(one)
        for line in machine.get("queue", []):
            said = queued.get(line.split()[0])
            branches = (said.get("branches") or []) if said else line.split()[1:]
            waiting.append(item("bake", who(said, names), tickets_of(found, branches),
                                age_hours(now, status_store.moment(said["at"]).timestamp()) if said else late, f"queued package {line}",
                                machine["machine"]))
    for branch in board["branches"]:
        entry = found.get(branch["name"], {})
        ready = entry.get("handover")
        if ready and ready.get("result") == "ok" and ready.get("sha") == branch["sha"] and not taken(entry):
            waiting.append(item("landing", who(ready, names), tickets_of(found, [branch["name"]]),
                                age_hours(now, status_store.moment(ready["at"]).timestamp()),
                                f"handed over {branch['name']} @ {branch['sha'][:10]}", ready.get("machine", "")))
    landed = []
    for event in [e for e in board["events"] if landed_step(e)][-shown:]:
        branches = [*(event.get("branches") or []), *([event["branch"]] if event.get("branch") else [])]
        landed.append(item("bake" if event["kind"] == "package" else "landing", who(event, names), tickets_of(found, branches),
                           age_hours(now, status_store.moment(event["at"]).timestamp()),
                           f"package {event['package']}" if event.get("package") else f"{event.get('branch', '')} {str(event.get('landed', ''))[:10]}",
                           event.get("machine", "")))
    return {"in progress": sorted(running, key=lambda i: -i["hours"]), "waiting": sorted(waiting, key=lambda i: -i["hours"]),
            "landed": list(reversed(landed))}


def queue_line(one: dict) -> str:
    tickets = " ".join(one["tickets"]) or "no ticket"
    about = f" ({brief(one['about'], 60)})" if one["about"] else ""
    return (f"{span(one['hours'])} {one['kind']}, by {one['session']}, {tickets}{about}, track {one['track']}: "
            f"{brief(one['what'], 70)}")


def tickets_adrift(records: list[dict], branches: list[dict], found: dict[str, dict], now: datetime.datetime,
                   days: float = ADRIFT_DAYS) -> list[dict]:
    by_name = {b["name"]: b for b in branches}
    adrift = []
    for row in records:
        if row["status"] in task_index.FINAL or row.get("stage") not in IN_WORK:
            continue
        name = (row.get("branch") or "").split("@")[0]
        if not name:
            why = "no branch named"
        elif name not in by_name:
            why = f"{name} is landed or gone from origin"
        else:
            age = age_hours(now, last_seen(by_name[name], found.get(name)))
            if age <= days * 24:
                continue
            why = f"{name} silent for {age / 24:.0f} days"
        adrift.append({"id": row["id"], "priority": row["priority"], "stage": row["stage"], "title": row["title"], "why": why})
    return sorted(adrift, key=lambda r: (r["priority"], r["id"]))


def dirty_worktrees(machines: list[dict], now: datetime.datetime, hours: float = SILENT_HOURS) -> list[dict]:
    return [{"machine": m["machine"], **w} for m in machines for w in m.get("worktrees", [])
            if w.get("dirty") and age_hours(now, w.get("committed", 0)) > hours]


def silent_machines(machines: list[dict], now: datetime.datetime, minutes: float = MACHINE_MINUTES) -> list[dict]:
    return [{"machine": m["machine"], "minutes": (now - status_store.moment(m["at"])).total_seconds() / 60}
            for m in machines if (now - status_store.moment(m["at"])).total_seconds() > minutes * 60]


def lost(board: dict, now: datetime.datetime) -> dict:
    found = slices(board["events"])
    silent, forgotten = silent_branches(board["branches"], found, now)
    return {"ready, not taken": ready_not_taken(board["branches"], found, now), "silent branches": silent,
            "forgotten branches": forgotten, "tickets adrift": tickets_adrift(board["records"], board["branches"], found, now),
            "dirty worktrees": dirty_worktrees(board["machines"], now),
            "unanswered messages": status_messages.unanswered(board["events"], now), "silent machines": silent_machines(board["machines"], now)}


def topics_of(events: list[dict]) -> dict[str, dict]:
    return {e["session"]: e for e in events if e["kind"] == "hello" and e.get("session")}


def notes_of(events: list[dict]) -> dict[str, list[dict]]:
    found: dict[str, list[dict]] = {}
    for event in events:
        if event["kind"] == "note" and event.get("topic"):
            found.setdefault(event["topic"], []).append(event)
    return found


def leads(events: list[dict]) -> dict[str, list[str]]:
    found: dict[str, list[str]] = {}
    for said in topics_of(events).values():
        for topic in said.get("topics") or []:
            found.setdefault(topic, []).append(said.get("name") or said["session"][:8])
    return found


def clock(text: str) -> str:
    return status_store.moment(text).astimezone().strftime("%m-%d %H:%M")


def span(hours: float) -> str:
    return f"{hours * 60:.0f} min" if hours < 1 else f"{hours:.0f} h" if hours < 48 else f"{hours / 24:.0f} d"


def brief(text: str, limit: int = 78) -> str:
    return text if len(text) <= limit else text[: limit - 1] + "…"


def event_line(event: dict) -> str:
    who = event.get("name") or event.get("session", "")[:8] or "a tool"
    skip = {"at", "machine", "session", "name", "kind"}
    rest = " ".join(f"{k}={','.join(v) if isinstance(v, list) else str(v)[:12] if k == 'sha' else v}"
                    for k, v in event.items() if k not in skip)
    return f"{clock(event['at'])} {event['machine']} [{who}] {event['kind']}: {brief(rest, 110)}"


def lines(board: dict, now: datetime.datetime, since: datetime.datetime | None = None, rows: int = 8) -> list[str]:
    out = [f"Indemma status, {now.astimezone().strftime('%Y-%m-%d %H:%M')}; main {board['main']}"]
    out += [f"  NOTE: {note}" for note in board["notes"]]
    waits = waits_on_user(board["records"])
    out.append("\n== waits on you")
    for label, found in waits.items():
        out.append(f"  {label}: {len(found)}")
        out += [f"    {r['id']} {brief(r['title'].removeprefix(r['id']).lstrip(' —:'))}" for r in found[:rows]]
        if len(found) > rows:
            out.append(f"    and {len(found) - rows} more")
    out.append("\n== tickets (gate passed = package; picture-verified = user; accepted = closed)")
    out.append(f"  {'':10}" + "".join(f"{c:>8}" for c in COLUMNS))
    for kind, row in counts(board["records"]).items():
        out.append(f"  {KINDS[kind]:10}" + "".join(f"{row[c]:>8}" for c in COLUMNS))
    found = slices(board["events"])
    unlanded = {b["name"]: b for b in board["branches"]}
    out.append("\n== slices in flight (unlanded branches the tools have seen)")
    flying = sorted(((n, e) for n, e in found.items() if n in unlanded), key=lambda item: item[1]["last"]["at"], reverse=True)
    for name, entry in flying[: rows * 2]:
        gate = entry.get("gate")
        said = [f"gate {gate.get('result', '?')}{' needs a bake' if gate.get('needs_bake') else ''}" if gate else "",
                f"hand-over check {entry['handover'].get('result')}" if entry.get("handover") else "",
                f"queued {entry['queue'].get('line', '')}" if entry.get("queue") else "",
                f"package {entry['package'].get('package', '')}: {entry['package'].get('step', '')}" if entry.get("package") else ""]
        out.append(f"  {name} @ {unlanded[name]['sha'][:10]}: {brief('; '.join(s for s in said if s) or entry['last']['kind'], 90)} "
                   f"({clock(entry['last']['at'])}){' ' + ' '.join(entry['tickets']) if entry.get('tickets') else ''}")
    if not flying:
        out.append("  none yet")
    hello = topics_of(board["events"])
    out.append("\n== machines and sessions")
    for snapshot in board["machines"]:
        ago = (now - status_store.moment(snapshot["at"])).total_seconds() / 3600
        out.append(f"  {snapshot['machine']}: seen {span(ago)} ago; {snapshot.get('memory_free_gb', '?')} GB memory and "
                   f"{snapshot.get('disk_free_gb', '?')} GB disk free; up since {clock(snapshot['boot']) if snapshot.get('boot') else '?'}")
        if snapshot.get("package"):
            out.append(f"    package: {brief(snapshot['package'], 100)}")
        out += [f"    queue: {brief(line, 100)}" for line in snapshot.get("queue", [])]
        for job in snapshot.get("jobs", [])[:rows]:
            out.append(f"    job {job['name']} ({job['minutes']} min): {brief(job.get('what', ''), 70)}")
        for one in snapshot.get("sessions", []):
            said = hello.get(one.get("id", ""), {})
            role = " ".join(x for x in (said.get("role", ""), ",".join(said.get("topics") or [])) if x)
            out.append(f"    session {one.get('name') or one.get('id', '')[:8]} ({one.get('status', '?')}){': ' + role if role else ''}")
    if not board["machines"]:
        out.append("  no machine has written a snapshot yet (tools/status.py beat)")
    said, led = notes_of(board["events"]), leads(board["events"])
    out.append("\n== topics (led by a session, or with a state note)")
    for topic in sorted(set(said) | set(led)):
        last = said[topic][-1] if topic in said else None
        out.append(f"  {topic}: led by {', '.join(led.get(topic, [])) or 'nobody'}"
                   + (f"; note {clock(last['at'])} by {last.get('name') or last.get('session', '')[:8] or last['machine']}: "
                      f"{brief(last.get('text', ''), 90)}" if last else "; no note"))
    if not said and not led:
        out.append("  none yet (tools/status.py hello --topics=..., tools/status.py note --topic=...)")
    out.append("\n== landings and queue")
    for part, found in queue(board, now).items():
        out.append(f"  {part}{f' (the last {LANDED_SHOWN})' if part == 'landed' else ''}: {len(found)}")
        out += [f"    {queue_line(one)}" for one in found]
    missing = lost(board, now)
    out.append("\n== lost?")
    out.append(f"  ready, not taken (hand-over check passed over {READY_HOURS} h ago, in no queue or package): {len(missing['ready, not taken'])}")
    out += [f"    {b['name']} @ {b['sha'][:10]}, {span(b['hours'])}, by {b['by']}" for b in missing["ready, not taken"][:rows]]
    out.append(f"  unlanded branches silent for over {SILENT_HOURS} h: {len(missing['silent branches'])} "
               f"(and {missing['forgotten branches']} older than {FORGOTTEN_DAYS} days)")
    out += [f"    {b['name']}, {span(b['hours'])}" for b in missing["silent branches"][:rows]]
    out.append(f"  tickets in work whose branch is landed, gone or silent for {ADRIFT_DAYS} days: {len(missing['tickets adrift'])}")
    out += [f"    {r['id']} {r['priority']} {r['stage']}: {r['why']}" for r in missing["tickets adrift"][:rows]]
    out.append(f"  worktrees with uncommitted files and no commit for {SILENT_HOURS} h: {len(missing['dirty worktrees'])}")
    out += [f"    {w['machine']}: {w['name']} ({w.get('branch', '?')}), {w['dirty']} file(s)" for w in missing["dirty worktrees"][:rows]]
    out.append(f"  messages nobody acknowledged for {status_messages.UNANSWERED_MINUTES} min: {len(missing['unanswered messages'])}")
    out += [f"    {brief(status_messages.line(m), 120)}" for m in missing["unanswered messages"][:rows]]
    out += [f"  machine {m['machine']} silent for {span(m['minutes'] / 60)}" for m in missing["silent machines"]]
    if since:
        fresh = [e for e in board["events"] if status_store.moment(e["at"]) >= since]
        out.append(f"\n== since {since.astimezone().strftime('%m-%d %H:%M')}: {len(fresh)} event(s)")
        out += [f"  {event_line(e)}" for e in fresh[-rows * 5:]]
    return out


def blocks(board: dict, now: datetime.datetime, since: datetime.datetime | None = None, rows: int = 8) -> list[tuple[str, list[str]]]:
    found: list[tuple[str, list[str]]] = [("", [])]
    for line in lines(board, now, since, rows):
        if line.startswith("\n== "):
            found.append((line[4:], []))
        else:
            found[-1][1].append(line)
    return found


def render(board: dict, now: datetime.datetime, since: datetime.datetime | None = None, rows: int = 8) -> str:
    return "\n".join(lines(board, now, since, rows))
