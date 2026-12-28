"""The board (FEAT.583): what the state store, origin's branches and the task records on the records branch say together.

`collect` reads; everything else is a function of what it read, so each rule of the lost-items report is tested alone.
"""
import datetime
import hashlib
import html
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import accept  # noqa: E402
import finds  # noqa: E402
import landing_kind  # noqa: E402
import records  # noqa: E402
import status_landings
import status_messages  # noqa: E402
import status_packages
import status_store  # noqa: E402
import status_reconcile
import status_run_records
import status_runtime
import task_index  # noqa: E402
import ticket_ids  # noqa: E402
import verify_tickets  # noqa: E402
from bake.shared import code_ran  # noqa: E402

KINDS = {name: kind.many for name, kind in ticket_ids.KINDS.items()}
COLUMNS = ["open", "assigned", *task_index.STAGES, "closed"]
IN_WORK = task_index.WORK_STAGES
SILENT_HOURS = 24
ADRIFT_DAYS = 3
MACHINE_MINUTES = 30
OFFLINE_HOURS = 36
MACHINE_TAGS = {"the edit machine": "laptop", "the test machine": "arch"}
RECORDS = "docs/tasks/backlog"
GOALS = "docs/plan/goals.md"
BAKE_TRACK = "docs/plan/bake-track.md"
LANDED_SHOWN = 5
TAKEN = ("planned", "handed over", "in a package")
BACKLOG_SHOWN = 3
TICKETS_SHOWN = 6
LANDING_DAYS = 14
LANDING_TOGETHER = 5400
LANDING_CLOSE = 900
TICKET = ticket_ids.TICKET
MERGED = re.compile(r"^Merge (?:(?:remote-tracking branch|branch|commit) '([^']+)'|(\S+)) into land\d*/(\S+)")
RELEASE_MERGED = re.compile(r"^(v[\d.]+): merge (\S+)")
HEX = re.compile(r"[0-9a-f]{7,40}")
CHANGE = re.compile(r"^CHANGELOG: (.+)")
GOAL = re.compile(r"^## [^\n]*\n(.*?)(?=^## |\Z)", re.S | re.M)
GOAL_CHARS = 420
SHOTS = re.compile(r"^Pipeline: landed tickets to shots \(([^)]*)\)")


def valid_day(value):
    try:
        return datetime.date.fromisoformat(value)
    except ValueError:
        return None


def planning(text: str, row: dict) -> dict:
    dependencies, notes = [], []
    for value in [row.get("blocked_on"), row.get("depends_on"), *re.findall(
            r"(?im)^(?:depends on|dependencies|blocked by):[ \t]*(.*)$", text)]:
        if value and (found := TICKET.findall(str(value))):
            dependencies.extend(found)
        elif value and str(value).strip().lower() not in ("none", "none.", "n/a", "—"):
            notes.append(str(value).strip())
    result = {"dependency_notes": notes, "depends": list(dict.fromkeys(i for i in dependencies if i != row["id"]))}
    for field in ("planned", "spent"):
        match = re.search(rf"(?im)^{field} hours:[ \t]*(\d{{1,6}}(?:\.\d{{1,2}})?)[ \t]*$", text)
        if match:
            result[field] = float(match[1])
    match = re.search(r"(?im)^Schedule:[ \t]*(\d{4}-\d\d-\d\d) +to +(\d{4}-\d\d-\d\d)[ \t]*$", text)
    if match and valid_day(match[1]) and valid_day(match[2]) and match[1] <= match[2]:
        result["schedule"] = match.groups()
    return result


_PARSED: tuple = (None, {})


def record_row(text: str, names: dict[str, str]) -> dict | None:
    if not text.startswith("---\n"):
        return None
    row = task_index.front_of(text)
    if row["kind"] not in KINDS:
        return {"id": row["id"], "kind": row["kind"]}
    row.update(planning(text, row))
    row["title"] = task_index.read_title(text)
    asked = accept.questions_of(text) if row["status"] not in task_index.FINAL else {}
    row["questions"] = len(asked.get("items") or [])
    row["asked"] = [" ".join(item) if isinstance(item, list) else str(item) for item in asked.get("items") or []]
    row["goal"], row["mentions"] = goal_of(text, row["id"])
    row["rooms"], row["pictures"] = verify_tickets.rooms_of(text, names), pictures_of(text)
    return row


def records_at(root, ref: str = records.REF, strange: list[str] | None = None) -> list[dict]:
    global _PARSED
    strange = [] if strange is None else strange
    listed = []
    for line in status_store.git(root, "ls-tree", "-r", ref, RECORDS).stdout.splitlines():
        info, _, name = line.partition("\t")
        if name.endswith(".md") and name.count("/") == RECORDS.count("/") + 2:
            listed.append((info.split()[2], name))
    names = accept.map_names()
    known = _PARSED[1] if _PARSED[0] is names else {}
    missing = list(dict.fromkeys(blob for blob, _ in listed if blob not in known))
    done = subprocess.run(["git", "-C", str(root), "cat-file", "--batch"], input="".join(f"{blob}\n" for blob in missing).encode(),
                          capture_output=True)
    data, at, parsed = done.stdout, 0, {}
    for blob in missing:
        end = data.index(b"\n", at)
        size = int(data[at:end].split()[2])
        parsed[blob] = record_row(data[end + 1:end + 1 + size].decode(), names)
        at = end + 2 + size
    rows = []
    for blob, name in listed:
        row = parsed[blob] if blob in parsed else known[blob]
        parsed[blob] = row
        if row is not None and ticket_ids.later_kind(row, name):
            strange.append(row["id"])
        elif row is not None:
            rows.append({**row, "path": name, "record_blob": blob})
    _PARSED = (names, parsed)
    ticket_ids.leave_out(strange)
    held = task_index.by_id(rows)
    for row in rows:
        row.update(depends=held.all_current(row["depends"]), mentions=held.all_current(row["mentions"]))
    return rows


def pictures_of(text: str) -> list[dict]:
    names = finds.kept_names(text)
    found = [{"name": names["request"], "label": "the player's request"}] if names["request"] else []
    return found + [{"name": name, "label": "after the fix"} for name in names["after"]]


def goal_of(text: str, ident: str) -> tuple[str, list[str]]:
    found = GOAL.search(text)
    body = found.group(1).strip() if found else ""
    first = " ".join(body.split("\n\n")[0].split())
    mentions = [i for i in dict.fromkeys(TICKET.findall(body)) if i != ident][:8]
    return (first if len(first) <= GOAL_CHARS else first[: GOAL_CHARS - 1] + "…"), mentions


def unlanded_at(root, main: str = "origin/main") -> dict[str, list[str]]:
    listed = status_store.git(root, "rev-list", "--topo-order", "--parents", "--remotes=origin", "--branches", "--not", main).stdout
    return {words[0]: words[1:] for words in map(str.split, listed.splitlines())}


def landed_of(root, shas: list[str], main: str = "origin/main") -> list[str]:
    return [sha for sha in shas if status_store.git(root, "merge-base", "--is-ancestor", sha, main).returncode == 0]


def created_at(root, ref: str = records.REF) -> dict[str, int]:
    log = status_store.git(root, "log", ref, "--diff-filter=A", "--format=@%ct", "--name-only", "--", RECORDS, timeout=120).stdout
    found: dict[str, int] = {}
    unix = 0
    for line in log.splitlines():
        if line.startswith("@"):
            unix = int(line[1:])
        elif line.endswith(".md"):
            found[line.rsplit("/", 1)[-1][:-3]] = unix
    return found


def branches_at(root, main: str = "origin/main", *, local: bool = False) -> list[dict]:
    prefix, strip = ("refs/heads", 2) if local else ("refs/remotes/origin", 3)
    listed = status_store.git(root, "for-each-ref", prefix, "--no-merged", main,
                              f"--format=%(refname:lstrip={strip}) %(objectname) %(committerdate:unix)").stdout.splitlines()
    return [{"name": name, "sha": sha, "committed": int(when)} for name, sha, when in (line.split() for line in listed)
            if name not in ("HEAD", records.BRANCH)]


def collect(root=ROOT, store: Path | None = None, fetch: bool = True) -> dict:
    store = store or status_store.store_root()
    notes = []
    if fetch:
        if status_store.git(root, "fetch", "-q", "origin", timeout=90).returncode != 0:
            notes.append("origin could not be fetched: the branches and records are as of the last fetch")
    ready = status_store.ready(store)
    if not ready:
        notes.append("no state store found; run tools/status.py setup")
    elif fetch:
        ok, said = status_store.sync(store)
        if not ok:
            notes.append(f"the state store is not in step with origin: {said}")
    strange: list[str] = []
    rows = records_at(root, strange=strange)
    if strange:
        notes.append(f"tickets: {ticket_ids.left_out(strange)}")
    held = task_index.by_id(rows)
    created = created_at(root)
    created.update({row["id"]: min(known) for row in rows if ticket_ids.former(row)
                    and (known := [created[name] for name in (row["id"], *ticket_ids.former(row)) if name in created])})
    board = status_reconcile.project({"main": status_store.git(root, "rev-parse", "--short", "origin/main").stdout.strip(), "notes": notes,
            "records": rows, "branches": branches_at(root), "local_branches": branches_at(root, local=True),
            "goals": status_store.git(root, "show", f"{records.REF}:{GOALS}").stdout, "landings": [{**one, "tickets": held.all_current(one["tickets"])} for one in landings_at(root)],
            "bake_track": status_store.git(root, "show", f"{records.REF}:{BAKE_TRACK}").stdout,
            "created": created,
            "events": held.events(status_store.read_events(store)) if ready else [],
            "machines": status_store.read_machines(store) if ready else []})
    board["track_map"] = track_of(board)
    for row in board["records"]:
        row["assigned_track"] = board["track_map"].get(row["id"], "")
    board["unlanded"] = unlanded_at(root)
    board["landed"] = landed_of(root, status_landings.commits_to_check(board))
    now = status_store.now()
    compare_contents(root, board, now)
    try:
        board["landing_kinds"] = landing_kinds(root, board, now)
    except Exception:
        board["landing_kinds"] = {}
    try:
        import status_timeline_git
        board["timeline_extra"] = status_timeline_git.extra(root, board)
    except Exception:
        board["timeline_extra"] = {}
    return board


def compare_contents(root, board: dict, now: datetime.datetime) -> None:
    waiting, carriers = status_landings.commits_to_compare(board, where(board, now), now)
    landed, contents = status_packages.read(root, waiting, carriers, status_landings.Unlanded(board).holds)
    board.update(landed=[*board["landed"], *landed], contents=contents)


def handed_over(board: dict, now: datetime.datetime | None = None) -> set[str]:
    names = {name for name, one in where(board, now or status_store.now())["places"].items() if one["state"] in TAKEN}
    queued = {e["package"]: e for e in board["events"] if e["kind"] == "queue" and e.get("package")}
    for machine in board["machines"]:
        for line in machine.get("queue", []):
            said = queued.get(line.split()[0])
            names.update((said.get("branches") or []) if said else line.split()[1:])
    return names


WHERE = ("events", "branches", "machines", "local_branches", "unlanded", "landed", "contents")


def where(board: dict, now: datetime.datetime) -> dict:
    return places_of(*(board.get(key, ()) for key in WHERE), now)


@code_ran.memo(4, key=lambda *read: (*((id(one), len(one)) for one in read[:-1]), read[-1]))
def places_of(*read) -> dict:
    board = dict(zip(WHERE, read[:-1], strict=True))
    return status_landings.where(board, slices(board["events"]), read[-1])


def landing_kinds(root, board: dict, now: datetime.datetime | None = None) -> dict[str, dict]:
    now = now or status_store.now()
    shas = {branch["name"]: branch["sha"] for branch in board["branches"]}
    places = where(board, now)["places"]
    shas.update({name: one["sha"] for name, one in places.items() if one["state"] in TAKEN})
    names = handed_over(board, now) | {name for name, one in places.items() if one["state"] == "assembling"}
    return {name: {**landing_kind.of_branch(Path(root), shas[name]), "sha": shas[name]} for name in sorted(names) if name in shas}


def named_merge(subject: str) -> tuple[str, str] | None:
    if merge := MERGED.match(subject):
        quoted, bare, package = merge.groups()
        branch = quoted or bare
    elif merge := RELEASE_MERGED.match(subject):
        package, branch = merge.groups()
    else:
        return None
    branch = branch.removeprefix("origin/")
    return (branch, package) if branch != "main" and not HEX.fullmatch(branch) else None


def landings_of(log: str, together: int = LANDING_TOGETHER) -> list[dict]:
    rows = []
    for line in log.splitlines():
        sha, _, rest = line.partition("\t")
        unix, _, subject = rest.partition("\t")
        if unix.isdigit():
            rows.append((int(unix), sha, subject))
    found: list[dict] = []
    for unix, sha, subject in sorted(reversed(rows), key=lambda row: row[0]):
        merged, shots, change = named_merge(subject), SHOTS.match(subject), CHANGE.match(subject)
        if not (merged or shots or change):
            continue
        last = found[-1] if found and not found[-1]["shots"] and unix - found[-1]["at"] <= together else None
        if change and found and not found[-1]["changes"] and unix - found[-1]["at"] <= LANDING_CLOSE:
            last = found[-1]
        if merged and last and last["package"] not in ("", merged[1]):
            last = None
        if last is None:
            if shots and found and unix - found[-1]["at"] <= together and not found[-1]["shots"]:
                last = found[-1]
            else:
                last = {"package": "", "branches": [], "tickets": [], "changes": [], "at": 0, "sha": "", "shots": False}
                found.append(last)
        if merged:
            branch, last["package"] = merged
            if branch not in last["branches"]:
                last["branches"].append(branch)
        elif change:
            last["changes"].append(change.group(1))
        else:
            last["tickets"], last["shots"] = TICKET.findall(shots.group(1)), True
        last["at"], last["sha"] = unix, sha
    return found


def landings_at(root, main: str = "origin/main", days: int = LANDING_DAYS) -> list[dict]:
    return landings_of(status_store.git(root, "log", main, f"--since={days} days ago", "--format=%H%x09%ct%x09%s",
                                        "--grep=^Merge .* into land", "--grep=^v[0-9.]*: merge ",
                                        "--grep=^CHANGELOG: ", "--grep=^Pipeline: landed").stdout)


def cells(line: str) -> list[str]:
    return [cell.strip() for cell in line.strip().strip("|").split("|")]


TRACK_COLUMNS = ("goal", "topic", "group")


def tracks(goals: str, records: list[dict]) -> list[dict]:
    state = task_index.by_id(records)
    found: list[dict] = []
    head: list[str] = []
    parents = {}
    parent = None
    for line in goals.splitlines():
        if line.startswith("#"):
            section = re.search(r"\(goal (\d+)\)\s*$", line, re.I)
            parent = parents.get(section[1]) if section else None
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
        ids = state.all_current(TICKET.findall(ticket_ids.spelled(said.get("tickets", ""))))
        tickets = []
        for ident in ids:
            row = state.get(ident, {})
            label = task_index.assigned_track(row, {ident: name}) if ident in state else ""
            tickets.append({**row, "id": ident, "column": column(row, {ident: name}) if ident in state else "unknown",
                            "title": row["title"] if ident in state else "", "track": label})
        found.append({"level": level, "name": name, "who": said.get("owner") or said.get("who") or "",
                      "state": said.get("state", ""), "next": said.get("next", ""), "tickets": tickets})
        if level == "goal" and said.get("#") and said.get("tickets", "").casefold() == "the list below":
            parents[said["#"]] = found[-1]
        if level == "topic" and parent is not None:
            existing = {ticket["id"] for ticket in parent["tickets"]}
            parent["tickets"].extend(dict(ticket) for ticket in found[-1]["tickets"] if ticket["id"] not in existing)
    return found


def column(row: dict, tracked: dict | None = None) -> str:
    if row["status"] in task_index.FINAL:
        return "closed"
    stage = task_index.canonical_stage(row.get("stage"))
    if stage in task_index.STAGES:
        return stage
    track = row.get("assigned_track") or (tracked or {}).get(row.get("id", ""), "") or task_index.assigned_track(row)
    return "assigned" if row["status"] == "open" and track else "open"


def in_stage(records: list[dict], stages: tuple[str, ...], tracked: dict | None = None) -> list[dict]:
    found = [{**row, "column": column(row, tracked)} for row in records
             if row["status"] not in task_index.FINAL and column(row, tracked) in stages]
    return sorted(found, key=ranked)


def in_flight(row: dict, tracked: dict | None = None) -> bool:
    return column(row, tracked) in task_index.STAGES


def counts(records: list[dict], tracked: dict | None = None) -> dict[str, dict[str, int]]:
    table = {kind: dict.fromkeys(COLUMNS, 0) for kind in KINDS}
    for row in records:
        table[row["kind"]][column(row, tracked)] += 1
    return table


def not_started(records: list[dict], tracked: dict | None = None) -> dict[str, list[dict]]:
    found = {kind: [] for kind in KINDS}
    for row in records:
        if column(row, tracked) == "open" and row["status"] == "open":
            found[row["kind"]].append({**row, "column": "open"})
    return {kind: sorted(rows, key=ranked) for kind, rows in found.items()}


def set_aside(records: list[dict], tracked: dict | None = None) -> dict[str, int]:
    found = dict.fromkeys(KINDS, 0)
    for row in records:
        if column(row, tracked) == "open" and row["status"] not in ("open", *task_index.FINAL):
            found[row["kind"]] += 1
    return found


def assigned_by_track(records: list[dict], tracked: dict | None = None) -> dict[str, list[dict]]:
    found: dict[str, list[dict]] = {}
    for row in records:
        if column(row, tracked) != "assigned":
            continue
        track = row.get("assigned_track") or (tracked or {}).get(row.get("id", ""), "") or task_index.assigned_track(row)
        if track:
            found.setdefault(track, []).append({**row, "column": "assigned", "assigned_track": track})
    return {track: sorted(rows, key=ranked) for track, rows in sorted(found.items(), key=lambda pair: pair[0].casefold())}


def waits_on_user(records: list[dict]) -> dict[str, list[dict]]:
    active = [r for r in records if r["status"] not in task_index.FINAL]
    waiting = [r for r in active if r["status"] == "needs-decision"
               or r.get(task_index.BLOCKED_FIELD) == "user" or r.get("stage") == "ask-user"]
    return {"questions": [r for r in waiting if r.get("questions")],
            "to check": [r for r in active if r.get("stage") == "user"],
            "to decide": [r for r in waiting if not r.get("questions")]}


def live_machine(snapshot: dict, now: datetime.datetime, minutes: float = MACHINE_MINUTES) -> bool:
    return bool(snapshot.get("at")) and now - status_store.moment(snapshot["at"]) <= datetime.timedelta(minutes=minutes)


def machine_tag(place: str) -> str:
    return MACHINE_TAGS.get(place, "")


def tags_of(machines: list[dict]) -> dict[str, str]:
    return {m["machine"]: machine_tag(m.get("place", "")) for m in machines if machine_tag(m.get("place", ""))}


def last_signs(events: list[dict]) -> dict[str, float]:
    found: dict[str, float] = {}
    for event in events:
        if event.get("session"):
            found[event["session"]] = max(found.get(event["session"], 0.0), status_store.moment(event["at"]).timestamp())
    return found


def offline(one: dict, signs: dict[str, float], now: datetime.datetime, hours: float = OFFLINE_HOURS) -> bool:
    seen = max(float(one.get("updated") or 0), signs.get(one.get("id", ""), 0.0))
    return bool(seen) and age_hours(now, seen) > hours


def ticket_title(row: dict) -> str:
    return row.get("title", "").removeprefix(row["id"]).lstrip(" —:")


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


def recent_landings(events: list[dict], shown: int) -> list[dict]:
    found = {}
    for event in events:
        if event["kind"] == "landed":
            commit = event.get("landed") or event.get("sha")
            if commit and commit not in found:
                found[commit] = event
        elif event["kind"] == "package" and event.get("step", "").startswith("LANDED "):
            step, _, dropped = event["step"].partition("; dropped: ")
            dropped_branches = set(dropped.split())
            kept = [branch for branch in event.get("branches", []) if branch not in dropped_branches]
            found[step.split()[1]] = {**event, "branches": kept}
    return sorted(found.values(), key=lambda event: event["at"], reverse=True)[:shown]


def age_hours(now: datetime.datetime, unix: float) -> float:
    return (now.timestamp() - unix) / 3600


def last_seen(branch: dict, entry: dict | None) -> float:
    seen = branch["committed"]
    if entry and entry.get("last"):
        seen = max(seen, status_store.moment(entry["last"]["at"]).timestamp())
    return seen


def branch_activity(board, now):
    found = slices(board["events"])
    tips = {}
    for source, field in (("origin", "branches"), ("local", "local_branches")):
        for branch in board.get(field, []):
            name, sha = branch["name"], branch["sha"]
            row = tips.setdefault((name, sha), dict(branch, sources=[]))
            row["sources"].append(source)
    groups = {"recent": [], "quiet": [], "edits": []}
    held = task_index.by_id(board.get("records", []))
    for (name, sha), row in tips.items():
        entry = found.get(name, {})
        last = entry.get("last", {})
        matches = not last.get("sha") or sha.startswith(last["sha"])
        seen = last_seen(row, entry if matches else None)
        group = "quiet" if age_hours(now, seen) >= SILENT_HOURS else "recent"
        groups[group].append(dict(row, seen=seen, tickets=held.all_current(tickets_of(found, [name]))))
    for group in ("recent", "quiet"):
        groups[group].sort(key=lambda row: row["seen"], reverse=True)
    for machine in board["machines"]:
        if live_machine(machine, now):
            groups["edits"].extend(dict(tree, machine=machine["machine"]) for tree in machine.get("worktrees", []) if tree.get("dirty"))
    return groups


def plain(name: str) -> str:
    return " ".join(word for word in re.findall(r"[a-z0-9]+", name.lower()) if word not in ("session", "track", "the"))


def names_in(who: str) -> set[str]:
    return {plain(part.rsplit(":", 1)[-1]) for part in re.split(r"[;,]| and ", re.sub(r"\(.*?\)", "", who))} - {""}


def ranked(row: dict) -> tuple:
    return (row.get("priority") or "P9", COLUMNS.index(row["column"]) if row.get("column") in COLUMNS else len(COLUMNS), row["id"])


def owners_of(records: list[dict], tracked: dict | None = None) -> dict[str, list[dict]]:
    found: dict[str, list[dict]] = {}
    for row in records:
        if row["status"] not in task_index.FINAL and (owner := plain(row.get("owner", ""))):
            found.setdefault(owner, []).append({**row, "column": column(row, tracked)})
    return found


def backlog_of(name: str, owners: dict[str, list[dict]], named: list[dict]) -> tuple[list[dict], str]:
    own, links = plain(name), []
    if not own:
        return [], ""
    rows = {row["id"]: row for row in owners.get(own, [])}
    if rows:
        links.append("ticket owner")
    for one in named:
        for ticket in one["tickets"]:
            if ticket["column"] not in ("closed", "unknown"):
                rows.setdefault(ticket["id"], ticket)
    if named:
        links.append("goals Who")
    return sorted(rows.values(), key=ranked), " and ".join(links)


def current_sessions(rows: list[dict]) -> list[dict]:
    return [row for row in rows if status_runtime.current(row)]


def topic_aliases(listed: list[dict]) -> dict[str, str]:
    names = {row["name"].casefold() for row in listed}
    return {name[:-6]: name for name in names if name.endswith(" track") and name[:-6] not in names}


def sessions_of(board: dict, now: datetime.datetime) -> list[dict]:
    return board_sessions(board["events"], board["records"], board["machines"], board.get("goals", ""), now)


@code_ran.memo(4, key=lambda events, records, machines, goals, now: (
    id(events), len(events), id(records), len(records), id(machines), len(machines), goals, now))
def board_sessions(events: list[dict], records: list[dict], machines: list[dict], goals: str,
                   now: datetime.datetime) -> list[dict]:
    board = {"events": events, "records": records, "machines": machines, "goals": goals}
    hello, last, noted = topics_of(board["events"]), {}, {}
    by_branch = slices(board["events"])
    for event in board["events"]:
        if not event.get("session"):
            continue
        if event["kind"] == "note":
            noted[event["session"]] = event
        elif event["kind"] not in ("hello", "ack") and (event.get("branch") or event.get("ticket")):
            last[event["session"]] = event
    titles = {row["id"]: ticket_title(row) for row in board["records"]}
    held = task_index.by_id(board["records"])
    every = tracks(board.get("goals", ""), board["records"])
    aliases = topic_aliases(every)
    owners = owners_of(board["records"])
    signs = last_signs(board["events"])
    found = []
    machines = {one["machine"]: one for one in board["machines"]}
    for event in board["events"]:
        if event["kind"] in ("hello", "session") and event.get("machine"):
            machines.setdefault(event["machine"], {"machine": event["machine"], "sessions": []})
    for machine in machines.values():
        discovered = machine.get("sessions", []) if live_machine(machine, now) else []
        registered = status_runtime.sessions(board["events"], machine["machine"], discovered, now,
                                             machine.get("jobs", []) if live_machine(machine, now) else [])
        for one in registered:
            if offline(one, signs, now) and not (one.get("live_idle") or one.get("observed_jobs")):
                continue
            said, name = hello.get(one.get("id", ""), {}), one.get("name", "")
            topics = one.get("topics") or said.get("topics") or []
            named = [t for t in every if t["name"].casefold() in {aliases.get(v.casefold(), v.casefold()) for v in topics}
                     or (plain(name) and plain(name) in names_in(t["who"]))]
            backlog, link = backlog_of(name, owners, named)
            event = last.get(one.get("id", ""))
            branch = (event or {}).get("branch", "")
            ticket = held.current((event or {}).get("ticket") or next(iter(tickets_of(by_branch, [branch])), ""))
            current = " — ".join(filter(None, (ticket, titles.get(ticket)))) if ticket else branch or "unknown"
            found.append({**one, "machine": machine["machine"], "place": machine.get("place") or "unknown",
                          "tag": machine_tag(machine.get("place", "")),
                          "role": one.get("role") or said.get("role", ""), "topics": topics,
                          "topic": ", ".join(topics or [t["name"] for t in named]) or "unknown",
                          "current": one.get("doing") or current,
                          "backlog": backlog, "link": link or "unknown",
                          "last": event, "note": noted.get(one.get("id", ""))})
    return found


def with_assigned(listed: list[dict], board: dict) -> list[dict]:
    """A topic also holds the open tickets that no goals row lists when they are assigned to its track (record track,
    pick-up, owner)."""
    named = {ticket["id"] for row in listed for ticket in row["tickets"]}
    state = task_index.by_id(board["records"])
    for row in listed:
        key = plain(row["name"])
        for record in board["records"]:
            ident = record["id"]
            if ident in named or record["status"] in task_index.FINAL:
                continue
            if plain(record.get("assigned_track") or board.get("track_map", {}).get(ident, "")) == key:
                named.add(ident)
                held = state.get(ident, record)
                row["tickets"].append({**held, "id": ident, "column": column(held, {ident: row["name"]}), "title": held["title"],
                                       "track": row["name"], "added": "assigned"})
    return listed


def topic_reports(board: dict, now: datetime.datetime, assigned: bool = False) -> list[dict]:
    listed = tracks(board.get("goals", ""), board["records"])
    if assigned:
        listed = with_assigned(listed, board)
    found = {row["name"].casefold(): dict(row) for row in listed}
    sessions = current_sessions(sessions_of(board, now))
    aliases = topic_aliases(listed)
    updates = [{**entry, "topic": aliases[key]} if (key := entry["topic"].casefold()) in aliases else entry
               for entry in board["events"] if entry["kind"] in ("topic", "note") and entry.get("topic")]
    handoffs = topic_handoffs(updates)
    reports = topic_updates(updates)
    names = [name for row in sessions for name in row.get("topics", [])] + [e["topic"] for e in [*handoffs.values(), *reports.values()] if e.get("handoff") or e["kind"] == "topic"]
    for name in names:
        found.setdefault(aliases.get(name.casefold(), name.casefold()), {"name": name, "level": "topic", "tickets": [], "who": ""})
    for key, row in found.items():
        row["sessions"] = [s for s in sessions if
                           (key in {aliases.get(t.casefold(), t.casefold()) for t in s.get("topics", [])} or plain(s.get("name", "")) in names_in(row["who"]))]
        row["report"] = reports.get(key)
        row["handoff"] = handoffs.get(key)
        row["latest_report"] = max((entry for entry in (row["report"], row["handoff"]) if entry),
                                   key=lambda entry: entry["at"], default=None)
        tickets = row["tickets"]
        row["counts"] = {"active": sum(t["column"] not in ("closed", "shots", "live", "user") for t in tickets),
                         "verification": sum(t["column"] in ("shots", "live", "user") for t in tickets),
                         "done": sum(t["column"] == "closed" for t in tickets)}
    return list(found.values())


def blocker(entry: dict) -> str:
    value = str(entry.get("blocked") or "").strip()
    if entry.get("state") in ("closed", "done") or value.casefold().rstrip(".") in ("none", "nothing", "not blocked", "no"):
        return ""
    return value


def request_summary(entry: dict) -> dict:
    resolution = entry.get("resolution", {})
    target = entry.get("address") or entry.get("to") or "unknown"
    subject = entry.get("about") or entry.get("topic") or "Request"
    return {"title": f"{subject} · {target}", "text": brief(resolution.get("text") or entry.get("text", ""), 220),
            "state": resolution.get("state", "pending"), "id": entry["id"]}


def attention(board: dict, now: datetime.datetime) -> list[dict]:
    found = [dict(issue) for issue in board.get("reconciliation", [])]
    service = board.get("service", {})
    coordinator = service.get("coordinator", {})
    if coordinator.get("failed"):
        found.append({"source": "run:" + coordinator.get("run", ""), "title": "Coordinator run failed", "text": coordinator.get("summary") or "Inspect the service run log before retrying."})
    if service.get("state") in ("offline", "degraded"):
        found.append({"source": "service:" + service.get("started_at", ""), "title": "Board service", "text": service.get("message") or "Status information may be delayed."})
    for machine in board["machines"]:
        if live_machine(machine, now):
            continue
        work = any(machine.get(key) for key in ("jobs", "package", "queue", "runs"))
        if work or machine.get("service") or machine.get("place") == "the test machine":
            found.append({"source": machine["machine"] + machine["at"], "title": f"{machine.get('place') or machine['machine']} is not reporting",
                          "text": "Check the last recorded workload." if work else "Check the board service."})
    for one in current_sessions(sessions_of(board, now)):
        if reason := blocker(one):
            found.append({"source": "session:" + one["id"], "title": session_name(one), "text": reason,
                          "team": one.get("status") in ("working", "waiting"), "owner": session_name(one)})
    for report in topic_reports(board, now):
        latest = report.get("latest_report") or {}
        if latest.get("kind") == "topic" and (reason := blocker(latest)):
            found.append({"source": "topic:" + report["name"] + latest["at"], "title": report["name"], "text": reason})
    titles = {row["id"]: ticket_title(row) for row in board["records"]}
    messages = status_messages.threads_of(board["events"])
    for entry in messages.pending_requests():
        if entry.get("resolution", {}).get("state") == "blocked" and not entry.get("reconciliation"):
            issue = request_summary(entry)
            issue["source"] = entry["id"] + entry["resolution"]["at"]
            issue["about"] = entry.get("about", "")
            issue["investigation"] = bool(entry.get("alert_key"))
            target = entry.get("to", "")
            issue["owner"] = entry.get("address") or ("Coordinator" if target == "coordinator" else target[:8])
            issue["team"] = bool(entry.get("session") and target and target != "user" and entry.get("about")
                                 and not entry.get("actor") and not issue["investigation"] and not entry.get("checkpoint"))
            if title := titles.get(entry.get("about")):
                issue["title"] = f'{entry["about"]} · {brief(title, 90)}'
            found.append(issue)
    for message in status_messages.unanswered(board["events"], now):
        if message.get("actor") == "tool" and not message.get("request") and not message.get("reconciliation"):
            found.append({"title": "Tool alert awaiting attention", "text": brief(message.get("text", ""), 220), "id": message["id"]})
    seen = {event.get("alert_key") for event in board["events"] if event["kind"] == "alert_ack" and event.get("actor") == "user"}
    assigned = {entry["alert_key"]: entry for entry in messages.entries
                if entry.get("alert_key") and entry.get("request") and entry.get("actor") == "user"}
    for issue in found:
        identity = issue.get("source") or issue["id"]
        key = hashlib.sha256(f"{identity}\n{issue['text']}".encode()).hexdigest()[:24]
        issue.update(key=key, acknowledged=key in seen, assignment=assigned.get(key))
    linked = {issue["assignment"]["id"] for issue in found if issue["assignment"]}
    return [issue for issue in found if issue.get("id") not in linked]


def alert_targets(board: dict, now: datetime.datetime) -> dict[str, str]:
    targets = {"coordinator": "Coordinator"}
    for row in current_sessions(sessions_of(board, now)):
        if row.get("role") != "coordinator" and row["id"].casefold() not in ("all", "user", "coordinator"):
            targets[row["id"]] = f'{session_name(row)} · {row["id"][:8]}'
    return targets


def respond_to_alert(board: dict, data: dict, write) -> tuple[int, str]:
    now = status_store.now()
    action = data.get("action")
    if action not in ("acknowledge", "clarify"):
        return 400, "Invalid alert action"
    target = data.get("to")
    if action == "clarify" and (not isinstance(target, str) or target not in alert_targets(board, now)):
        return 400, "Choose a current session or the coordinator"

    def fields(events):
        current = attention({**board, "events": events}, now)
        issue = next((row for row in current if row["key"] == data.get("key")), None)
        if not issue:
            raise ValueError("This alert has changed. Refresh the board.")
        values = {**status_messages.author(True), "alert_key": issue["key"]}
        if action == "acknowledge":
            if issue["acknowledged"]:
                raise ValueError("Already marked seen")
            return values
        prior = issue.get("assignment") or {}
        if issue.get("investigation") or (prior and prior.get("resolution", {}).get("state") not in ("done", "superseded")):
            raise ValueError("Already assigned. Check Messages for progress.")
        text = (f'Clarify and close this alert. {issue["title"]} — {issue["text"]} '
                f'Source {issue.get("id") or issue["key"]}. Check the current evidence and reply with the cause and outcome. '
                'After verification, clear the original alert at its source if you own it and resolve this request with evidence. '
                'If still open, report blocked and the next step. '
                'Existing permissions and ownership still apply.')
        return {**values, "id": status_messages.ident(), "to": target, "topic": "Board alerts",
                "about": issue.get("about") or issue.get("id", ""), "text": text, "request": True}

    try:
        written = write("alert_ack" if action == "acknowledge" else "message", fields)
    except ValueError as error:
        return 409, str(error)
    if not written:
        return 500, "Could not save this action"
    return 200, "Marked seen" if action == "acknowledge" else "Request sent"


def session_name(one: dict) -> str:
    name = html.unescape(" ".join(str(one.get("name") or one.get("id", "")[:8]).split()))
    if len(name) <= 80:
        return name
    topics = one.get("topics") or []
    return brief((topics[0] if topics else one.get("role") or "Session") + " · " + one.get("id", "")[:8], 80)


def session_lines(one: dict, shown: int = BACKLOG_SHOWN) -> list[str]:
    items = [f"{t['id']} {t.get('priority', '?')} {stage_label(t['column'])}: {ticket_title(t)}" for t in one["backlog"]]
    rest = len(items) - shown
    label = session_name(one)
    return ([f"{label} ({one.get('status', '?')}), on {one['place']} ({one['machine']})",
             f"  topic: {one['topic']}", f"  now: {one['current']}",
             f"  backlog: {len(items)} (linked by {one['link']})" if one["link"] != "unknown" else "  backlog: unknown"]
            + [f"    {line}" for line in items[:shown]] + ([f"    +{rest} more"] if rest > 0 else []))


def stage_label(stage: str) -> str:
    return "landing" if stage == "baking" else stage


def kind_of(command: str) -> str:
    return status_run_records.command_kind(command)


def canonical_track(name: str, names: set[str]) -> str:
    if not name or name in names:
        return name
    key = plain(name)
    return next((candidate for candidate in sorted(names) if plain(candidate) == key), name)


def track_of(board: dict) -> dict[str, str]:
    raw = task_index.table_track_map(board.get("goals", ""), board.get("bake_track", ""))
    names = {one["name"] for one in tracks(board.get("goals", ""), [])} | {"bake track"}
    found: dict[str, str] = {}
    for row in board.get("records", []):
        ident = row["id"]
        if track := task_index.explicit_track(row):
            found[ident] = canonical_track(track, names)
        elif ident in raw:
            found[ident] = raw[ident]
        elif track := task_index.owner_track(row):
            found[ident] = canonical_track(track, names)
    return found


def with_tracks(board: dict) -> dict:
    tracked = track_of(board)
    records = [{**row, "assigned_track": tracked.get(row.get("id", ""), task_index.assigned_track(row))}
               for row in board.get("records", [])]
    return {**board, "track_map": tracked, "records": records}


def who(event: dict | None, names: dict[str, str]) -> str:
    if not event:
        return "unknown"
    return event.get("name") or names.get(event.get("session", "")) or event.get("session", "")[:8] or "unknown"


def tickets_of(found: dict[str, dict], branches: list[str], text: str = "") -> list[str]:
    named = [ident for name in [text, *branches] for ident in ticket_ids.of_branch(name)]
    ids = TICKET.findall(text) + named + [i for name in branches for i in TICKET.findall(name) + found.get(name, {}).get("tickets", [])]
    return list(dict.fromkeys(ids))


def job_groups(jobs):
    active, background = [], []
    packages = {job["name"][8:] for job in jobs if job["name"].startswith("package-")
                and "land_package" in job.get("what", "")}
    launchers = {}
    for job in jobs:
        match = re.search(r"(?:^|[/ ])land_package[.]sh (?:--resume )?([A-Za-z0-9_.-]+)(?: |$)", job.get("what", ""))
        if match and match[1] in packages and not job["name"].startswith("package-"):
            launchers[match[1]] = job
    for job in jobs:
        name, what = job["name"], job.get("what", "")
        if job in launchers.values():
            continue
        if name.startswith("package-") and name[8:] in launchers:
            launcher = launchers[name[8:]]
            job = {**job, "what": launcher["what"], "session": job.get("session") or launcher.get("session", "")}
        if job.get("phase"):
            job = {**job, "what": job["phase"] + " · " + job["what"]}
        service = {"gate-queue": "Test gate queue watcher", "codex-queue": "Job queue watcher"}.get(name)
        if re.search(r"(?:^|/)status[.]py (?:serve|wait|beat|watch)(?: |$)", what):
            service = "Status board service or listener"
        if service:
            background.append({**job, "description": service})
        else:
            active.append(job)
    return active, background


ACTIVITIES = (("Baking", ("Baking · ",)),
              ("Taking screenshots", ("capture", "screenshot", "shots", "verify_tickets")),
              ("Building", ("import", "store.sh pull", "build")),
              ("Testing", ("Testing preview", "quick_gate", "Godot checks", "Python checks", "Landing checks", "Gate ", "tests", "run_all")),
              ("Preparing", ("Preparing preview", "World bake requested", "Preflight", "preflight", "Package preparation", "merging", "merge")),
              ("Finishing", ("Finishing preview",)),
              ("Landing", ("No world bake needed", "Landed", "landed", "push")))
OUTSIDE = re.compile(r"package (\S+) runs .*waiting OUTSIDE the landing queue")
INSIDE = re.compile(r"waiting in the landing queue .*behind: .*? (land/\S+)")
TITLE_SHOWN = 45


def activity(job: dict) -> tuple[str, str]:
    said, phase = job.get("said", ""), job.get("phase", "")
    if job.get("waiting"):
        return "Waiting for a slot", ""
    if match := OUTSIDE.search(said):
        return "Waiting", f"for package {match[1]} to finish"
    if match := INSIDE.search(said):
        return "Waiting", f"in the landing queue behind {match[1]}"
    command = job.get("what", "")
    if not phase and "preview_bake" in command:
        return "Running", "Preview"
    if not phase and kind_of(command) == "bake":
        return "Baking", ""
    text = phase or said or command
    verb = next((verb for verb, words in ACTIVITIES if any(word in text for word in words)), "Running")
    detail = phase.removeprefix("Baking · ") if phase else ""
    return verb, detail


def ticket_facts(ids: list[str], records: dict[str, dict], tracked: dict[str, str]) -> list[dict]:
    found = []
    for ident in ids:
        row = records.get(ident, {})
        title = ticket_title(row) if row else ""
        found.append({"id": ident, "priority": row.get("priority", ""), "track": tracked.get(ident, ""),
                      "title": brief(title, TITLE_SHOWN) if title else "", "status": row.get("status", ""),
                      "stage": row.get("stage", "")})
    return found


def branch_tickets(board: dict, found: dict, branches: list[str]) -> list[str]:
    ids = tickets_of(found, branches)
    ids += [row["id"] for row in board["records"] if row.get("branch") and str(row["branch"]).split("@")[0] in branches]
    return list(dict.fromkeys(ids))


BAKE_PART = "waiting for a bake"
WAITING_PARTS = ("waiting", BAKE_PART)


def landing_of(board: dict, branches: list[str], now: datetime.datetime, sha: str = "") -> dict:
    known = [board.get("landing_kinds", {}).get(name) for name in branches]
    known = [one for one in known if one and one.get("kind") and (not sha or one.get("sha", sha) == sha)]
    if not known:
        return {}
    kind = landing_kind.worst([one["kind"] for one in known])
    one = dict(next(one for one in known if one["kind"] == kind))
    one["alone"] = any(other.get("alone") for other in known)
    if one.get("bake"):
        one["window"] = landing_kind.window(now)["label"]
    return one


def landing_mark(landing: dict) -> str:
    if not landing:
        return ""
    bits = [landing["label"]]
    if landing.get("alone"):
        bits.append("lands alone (R3)")
    if landing.get("window"):
        bits.append(f"bake window {landing['window']}")
    return " · ".join(bits)


def queue(board: dict, now: datetime.datetime, shown: int = LANDED_SHOWN) -> dict[str, list[dict]]:
    found, tracked = slices(board["events"]), track_of(board)
    titles = {row["id"]: ticket_title(row) for row in board["records"]}
    names = {e["session"]: e["name"] for e in board["events"] if e.get("session") and e.get("name")}
    names.update({one["id"]: one["name"] for machine in board["machines"] for one in machine.get("sessions", [])
                  if one.get("id") and one.get("name")})
    queued = {e["package"]: e for e in board["events"] if e["kind"] == "queue" and e.get("package")}
    records = task_index.by_id(board["records"])
    tips = {branch["sha"]: branch["name"] for branch in board.get("branches", []) if branch.get("sha")}

    def item(kind: str, session: str, tickets: list[str], hours: float, what: str, machine: str) -> dict:
        tickets = records.all_current(tickets)
        return {"kind": kind, "session": session, "tickets": tickets, "hours": max(hours, 0.0), "what": what, "machine": machine,
                "track": next((tracked[t] for t in tickets if t in tracked), "unknown" if not tickets else "none"),
                "about": next((titles[t] for t in tickets if titles.get(t)), ""),
                "ticket_facts": ticket_facts(tickets, records, tracked)}

    running, waiting, jobs = [], [], []
    for machine in board["machines"]:
        if not live_machine(machine, now):
            continue
        late = age_hours(now, status_store.moment(machine["at"]).timestamp())
        by_folder = {}
        for tree in machine.get("worktrees", []):
            by_folder.setdefault(tree["name"], set()).add(tree["branch"])
        unique = {name: next(iter(values)) for name, values in by_folder.items() if len(values) == 1}
        for job in job_groups(machine.get("jobs", []))[0]:
            session = who({"session": job.get("session", "")}, names)
            sha = job.get("sha", "")
            landed_branch = next((name for tip, name in tips.items() if sha and tip.startswith(sha)), "")
            branches = list(dict.fromkeys(filter(None, [landed_branch, job.get("branch") or unique.get(job.get("folder"), ""),
                                                        *job.get("branches", [])])))
            ids = list(dict.fromkeys([*job.get("fixes", []), *branch_tickets(board, found, branches),
                                      *tickets_of(found, [], job.get("what", ""))]))
            one = item(kind_of(job.get("what", "") + " " + job["name"]), session, ids,
                       job["minutes"] / 60 + late, f"{job['name']}: {job.get('what', '')}", machine["machine"])
            one["session_id"] = job.get("session", "")
            one["activity"], one["detail"] = activity(job)
            one.update(job=job["name"], command=job.get("what", ""), branches=branches, sha=sha, said=job.get("said", ""))
            if job.get("usual_minutes"):
                one["usual_minutes"], one["usual_kind"] = job["usual_minutes"], job.get("usual_kind", "")
            if "wait_seconds" in job:
                one["wait_seconds"] = job["wait_seconds"]
                if not job.get("waiting"):
                    one["hours"] = job.get("run_seconds", 0) / 3600 + late
                else:
                    one["hours"] = job["wait_seconds"] / 3600 + late
            (jobs if job.get("waiting") else running).append(one)
        for line in machine.get("queue", []):
            said = queued.get(line.split()[0])
            branches = (said.get("branches") or []) if said else line.split()[1:]
            jobs.append(item("landing", who(said, names), tickets_of(found, branches),
                                age_hours(now, status_store.moment(said["at"]).timestamp()) if said else late, f"queued package {line}",
                                machine["machine"]))
            jobs[-1]["landing"] = landing_of(board, branches, now)
    places = named_places(board, now)
    for place in [*places["handed over"], *places["assembling"]]:
        name, members, taken = place["branch"], place["members"], place["state"] == "handed over"
        ready = place["request"] if taken else place["owner"]["event"]
        since = [one["request"]["at"] for one in ([place] if taken else members)]
        waiting.append(item("landing", who(ready, names).splitlines()[0],
                            [*place["tickets"], *(ticket for one in members for ticket in one["tickets"])],
                            age_hours(now, status_store.moment(min(since)).timestamp()),
                            f"{'handed over' if taken else 'being joined, not handed over'} {name} @ {place['sha'][:10]}", ready.get("machine", "")))
        waiting[-1].update(session_id=ready.get("session", ""), activity="Waiting",
                           detail="for the coordinator to take it" if taken else "for its hand-over, the package is being joined",
                           branches=[name], sha=place["sha"], landing=landing_of(board, [name], now, place["sha"]), members=members,
                           moved=" · ".join(filter(None, [status_landings.moved(place), *place.get("marks", [])])))
        if members:
            waiting[-1]["ticket_facts"] = ticket_facts(records.all_current(place["tickets"]), records, tracked)
    baking = [one for one in waiting if one["landing"].get("bake")]
    waiting = [one for one in waiting if not one["landing"].get("bake")]
    landed = []
    for event in recent_landings(board["events"], shown):
        full = str(event.get("sha", "") or event.get("landed", ""))
        known = next((one for one in board.get("landings", []) if full and one.get("sha", "").startswith(full[:10])), {})
        branches = list(dict.fromkeys([*known.get("branches", []), *(event.get("branches") or []),
                                       *([event["branch"]] if event.get("branch") else [])]))
        ids = list(dict.fromkeys([*known.get("tickets", []), *branch_tickets(board, found, branches)]))
        landed.append(item("landing", who(event, names), ids,
                           age_hours(now, status_store.moment(event["at"]).timestamp()),
                           f"package {event['package']}" if event.get("package") else f"{event.get('branch', '')} {str(event.get('landed', ''))[:10]}",
                           event.get("machine", "")))
        landed[-1].update(session_id=event.get("session", ""), activity="Landed", branches=branches, sha=full,
                          detail=f"package {event['package']}" if event.get("package") else "",
                          changes=known.get("changes", []))
    return {"waiting": sorted(waiting, key=lambda i: -i["hours"]), BAKE_PART: sorted(baking, key=lambda i: -i["hours"]),
            "in progress": sorted(running, key=lambda i: -i["hours"]),
            "landed": landed, "job queue": sorted(jobs, key=lambda i: -i["hours"])}


def landing_owner(place: dict, names: dict[str, str]) -> str:
    known = who(place["owner"]["event"], names)
    return known if known != "unknown" else place["owner"]["worktree"] or known


def named_places(board: dict, now: datetime.datetime) -> dict:
    found = slices(board["events"])
    places = where(board, now)
    names = {event["session"]: event["name"] for event in board["events"] if event.get("session") and event.get("name")}
    for place in places["places"].values():
        about = (place.get("request") or {}).get("about", "") if place["state"] == "handed over" else ""
        place.update(by=landing_owner(place, names),
                     tickets=list(dict.fromkeys([*branch_tickets(board, found, [place["branch"]]), *tickets_of(found, [], about)])),
                     landing=landing_of(board, [place["branch"]], now, place["sha"]))
    for place in places["named"]:
        place["by"] = landing_owner(place, names)
    return places


def plan_head(package: dict) -> str:
    return " · ".join(filter(None, (package["package"], "bake" if package.get("bake") else "no bake", package.get("window", ""),
                                    plural(len(package["rows"]) + len(package["members"]), "branch"), package.get("note", ""))))


def landing_now_head(package: dict, now: datetime.datetime) -> str:
    return " · ".join(filter(None, (package["package"], "bake" if package["bake"] else "", plural(len(package["branches"]), "branch"),
                                    f"running {span(age_hours(now, status_store.moment(package['at']).timestamp()))}",
                                    brief(package["step"], TITLE_SHOWN))))


def member_bits(one: dict) -> list[str]:
    return list(filter(None, [one["landing"].get("label", ""), one["by"] if one["by"] != "unknown" else "no owner recorded",
                              few(one["tickets"]), status_landings.moved(one), *one["marks"]]))


def plural(count: int, word: str) -> str:
    return f"{count} {word}{'' if count == 1 else 'es' if word.endswith('h') else 's'}"


def few(tickets: list[str], shown: int = TICKETS_SHOWN) -> str:
    more = len(tickets) - shown
    return " ".join(tickets[:shown]) + (f" +{more}" if more > 0 else "")


def place_bits(one: dict, now: datetime.datetime) -> list[str]:
    if one["state"] == "planned":
        kind = one["landing"].get("label", "")
        bits = [kind, f"running in {one['running']}" if one["running"] else "", status_landings.moved(one), one["ended"], *one["marks"]]
    else:
        bits = [plural(one["commits"], "commit"), f"{span(age_hours(now, one['committed']))} old",
                "" if one["pushed"] else "not pushed", one["ended"]]
        if one["by"] not in ("unknown", one["owner"]["worktree"]):
            bits.append(one["owner"]["worktree"])
    return list(filter(None, [one["by"] if one["by"] != "unknown" else "no owner recorded", few(one["tickets"]), *bits]))


def inside_lines(places: dict) -> list[str]:
    found: dict[str, list[str]] = {}
    for one in places["places"].values():
        if one["state"] in ("inside", "in a package"):
            found.setdefault(f"inside {one['inside']}" if one["state"] == "inside" else f"in package {one['package']}", []).append(one["branch"])
    if places["on main"]:
        found["already on main, a merge changes nothing"] = places["on main"]
    return [f"{carrier}: {', '.join(names)}" for carrier, names in found.items()]


def member_line(one: dict) -> str:
    return f"      with {one['branch']} @ {one['sha'][:10]} · {' · '.join(member_bits(one))}"


def plan_lines(places: dict, now: datetime.datetime) -> list[str]:
    out = [f"  planned: {plural(len(places['plan']), 'package')}"]
    for package in places["plan"]:
        out.append(f"    {plan_head(package)}")
        out += [f"      {one['branch']} @ {one['sha'][:10]} · {' · '.join(place_bits(one, now))}" for one in package["rows"]]
        out += map(member_line, package["members"])
    return out


def landing_lines(board: dict, now: datetime.datetime, rows: int) -> list[str]:
    places = named_places(board, now)
    left = places["not handed over"]
    named = [f"    {one['branch']} @ {one['sha'][:10]} · {one['by']} · {one['request'].get('id', '')} · {one['excerpt']}" for one in places["named"]]
    running = [line for package in places["landing now"]
               for line in (f"    {landing_now_head(package, now)}", f"      {', '.join(package['branches'])}")]
    out = [f"  {status_landings.gate_line(board, now)}", f"  landing now: {plural(len(places['landing now']), 'package')}", *running,
           *plan_lines(places, now),
           f"  named in a request, read it: {len(named)}", *named]
    out.append(f"  not handed over (commits in the last {status_landings.RECENT_HOURS} h): {len(left)}")
    out += [f"    {one['branch']} · {' · '.join(place_bits(one, now))}" for one in left[:rows]]
    if len(left) > rows:
        out.append(f"    and {len(left) - rows} more (--rows=N)")
    if places["older"]:
        out.append(f"    and {places['older']} older")
    return out + [f"    {line}" for line in inside_lines(places)]


def package_mark(one: dict) -> str:
    return f"package with {plural(len(one['members']), 'hand-over')} inside"


def queue_line(one: dict) -> str:
    context = [one["kind"]]
    if one["session"] != "unknown":
        context.append(one["session"])
    if one["tickets"]:
        context.append(few(one["tickets"]) if one.get("members") else " ".join(one["tickets"]))
    if one["track"] not in ("unknown", "none"):
        context.append(one["track"])
    about = f" — {one['about']}" if one["about"] else ""
    mark = f" [{landing_mark(one['landing'])}]" if one.get("landing") else ""
    mark += f" · {one['moved']}" if one.get("moved") else ""
    mark += f" · {package_mark(one)}" if one.get("members") else ""
    return f"{span(one['hours'])} · {one['what']}{mark} ({' · '.join(context)}){about}"


def tickets_adrift(records: list[dict], branches: list[dict], found: dict[str, dict], now: datetime.datetime,
                   days: float = ADRIFT_DAYS) -> list[dict]:
    by_name = {b["name"]: b for b in branches}
    adrift = []
    for row in records:
        if row["status"] in task_index.FINAL or task_index.canonical_stage(row.get("stage")) not in IN_WORK:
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
            for m in machines if not live_machine(m, now, minutes)]


def lost(board: dict, now: datetime.datetime) -> dict:
    found = slices(board["events"])
    return {"tickets adrift": tickets_adrift(board["records"], board["branches"], found, now),
            "dirty worktrees": dirty_worktrees(board["machines"], now),
            "unanswered messages": status_messages.unanswered(board["events"], now), "silent machines": silent_machines(board["machines"], now)}


def topics_of(events: list[dict]) -> dict[str, dict]:
    return {e["session"]: e for e in events if e["kind"] == "hello" and e.get("session")}


def notes_of(events: list[dict]) -> dict[str, list[dict]]:
    found: dict[str, list[dict]] = {}
    for event in reversed(status_messages.threads_of(events).reports()):
        if event["kind"] == "note" and event.get("topic") and event.get("actor") != "tool":
            found.setdefault(event["topic"], []).append(event)
    return found


def topic_updates(events: list[dict]) -> dict[str, dict]:
    found = {}
    for event in sorted(events, key=lambda entry: entry["at"]):
        if event["kind"] == "topic" and event.get("topic") and event.get("actor") != "tool":
            found[event["topic"].casefold()] = event
    return found


def topic_handoffs(events: list[dict]) -> dict[str, dict]:
    current = {}
    for entry in events:
        if entry["kind"] != "note" or not entry.get("topic") or entry.get("actor") == "tool":
            continue
        key = entry["topic"].casefold()
        old = current.get(key, {})
        if (bool(entry.get("handoff")), entry["at"]) >= (bool(old.get("handoff")), old.get("at", "")):
            current[key] = entry
    return current


def handoff_line(entry: dict) -> str:
    label = "Handover" if entry.get("handoff") else "Earlier note"
    place = " ".join(x for x in (entry.get("about"), entry.get("branch"), entry.get("sha", "")[:10]) if x)
    text = " ".join(entry.get("text", "").split())
    if len(text) > 600:
        text = text[:597] + "…"
    return " · ".join(x for x in (label, entry["topic"], entry["at"], status_messages.sender_of(entry), place, text) if x)


def clock(text: str) -> str:
    return status_store.moment(text).astimezone().strftime("%m-%d %H:%M")


def span(hours: float) -> str:
    minutes = max(0, int(hours * 60))
    if minutes < 60:
        return f"{minutes} min"
    if minutes < 2880:
        return f"{minutes // 60} h"
    return f"{minutes // 1440} d"


def relative(then: datetime.datetime, now: datetime.datetime) -> str:
    hours = age_hours(now, then.timestamp())
    return "just now" if hours < 1 / 60 else f"{span(hours)} ago"


def brief(text: str, limit: int = 78) -> str:
    return text if len(text) <= limit else text[: limit - 1] + "…"


def lines(board: dict, now: datetime.datetime, rows: int = 8) -> list[str]:
    import status_machine
    board = with_tracks(board)
    out = [f"Indemma status, {now.astimezone().strftime('%Y-%m-%d %H:%M')}; main {board['main']}"]
    out += [f"  NOTE: {note}" for note in board["notes"]]
    waits = waits_on_user(board["records"])
    out.append("\n== waits on you")
    questions = [e for e in status_messages.threads_of(board["events"]).open_questions()
                 if status_messages.waits_on_user(e)]
    out.append(f"  communication questions: {len(questions)}")
    for question in questions[:rows]:
        out.extend(status_messages.thread_lines(question, "    "))
    for label, found in waits.items():
        out.append(f"  tickets with questions: {len(found)}" if label == "questions" else f"  {label}: {len(found)}")
        for row in found[:rows]:
            out.append(f"    {row['id']} {ticket_title(row)}")
            out.extend(f"      {question}" for question in row.get("asked", []))
        if len(found) > rows:
            out.append(f"    and {len(found) - rows} more")
    out.append("\n== tickets (assigned = open and owned by a track, in-progress = picked up, handed-over = ready to land, package = queued, user = awaiting acceptance, closed = done or superseded)")
    columns = ["open", "assigned", "aside", *COLUMNS[2:]]
    widths = [max(8, len(c) + 1) for c in columns]
    out.append(f"  {'':10}" + "".join(f"{stage_label(c):>{w}}" for c, w in zip(columns, widths)))
    aside = set_aside(board["records"], board.get("track_map"))
    for kind, row in counts(board["records"], board.get("track_map")).items():
        row["aside"] = aside[kind]
        row["open"] -= row["aside"]
        out.append(f"  {KINDS[kind]:10}" + "".join(f"{row[c]:>{w}}" for c, w in zip(columns, widths)))
    assigned = assigned_by_track(board["records"], board.get("track_map"))
    for track, members in assigned.items():
        out.append(f"  assigned to {track}: {len(members)}")
        for row in members[:rows]:
            out.append(f"    {row['id']} {row.get('priority', '')} · {brief(ticket_title(row), 50)}")
        if len(members) > rows:
            out.append(f"    and {len(members) - rows} more")
    for label, stages in (("in progress", ("in-progress",)), ("handed over", ("handed-over",))):
        members = in_stage(board["records"], stages)
        if members:
            out.append(f"  {label}: {len(members)}")
            for row in members[:rows]:
                assign = row.get("assignment") or {}
                who = status_store.clean_name(row.get("owner") or assign.get("name") or assign.get("session") or "unassigned")
                wt = row.get("worktree") or assign.get("worktree") or "-"
                br = row.get("branch") or "-"
                out.append(f"    {row['id']} {row.get('priority', '')} · {who} · {wt} · {br} · {brief(ticket_title(row), 50)}")
            if len(members) > rows:
                out.append(f"    and {len(members) - rows} more")
    out.append("\n== machines")
    for snapshot in board["machines"]:
        seen = relative(status_store.moment(snapshot["at"]), now)
        if not live_machine(snapshot, now):
            out.append(f"  {snapshot['machine']} offline, last seen {seen}")
            continue
        age = f"seen {seen}"
        out.append(f"  {snapshot['machine']} ({snapshot.get('place') or 'unknown'}): {age}; {snapshot.get('memory_free_gb', '?')} GB memory and "
                   f"{snapshot.get('disk_free_gb', '?')} GB disk free; up since {clock(snapshot['boot']) if snapshot.get('boot') else '?'}")
        out += status_machine.lines(board, snapshot)
        out += [f"    landing queue: {brief(line, 100)}" for line in snapshot.get("queue", [])]
    if not board["machines"]:
        out.append("  no machine has written a snapshot yet (tools/status.py beat)")
    out.append("\n== landings and queue")
    out += landing_lines(board, now, rows)
    for part, found in queue(board, now).items():
        window = f" (the next bake window: {landing_kind.window(now)['label']})" if part == BAKE_PART else ""
        out.append(f"  {part}{f' (the last {LANDED_SHOWN})' if part == 'landed' else ''}{window}: {len(found)}")
        for one in found:
            out += [f"    {queue_line(one)}", *map(member_line, one.get("members", []))]
    out.append("\n== sessions")
    sessions = current_sessions(sessions_of(board, now))
    for one in sorted(sessions, key=lambda s: (s.get("status") != "working", s.get("name") or "")):
        out += [f"  {line}" for line in session_lines(one)]
    if not sessions:
        out.append("  no session in a recent snapshot")
    return out


def render(board: dict, now: datetime.datetime, rows: int = 8) -> str:
    return "\n".join(lines(board, now, rows))


def lost_lines(board: dict, now: datetime.datetime, rows: int = 30) -> list[str]:
    missing = lost(board, now)
    out = ["== lost?"]
    out.append(f"  tickets in work whose branch is landed, gone or silent for {ADRIFT_DAYS} days: {len(missing['tickets adrift'])}")
    out += [f"    {r['id']} {r['priority']} {stage_label(r['stage'])}: {r['why']}" for r in missing["tickets adrift"][:rows]]
    out.append(f"  worktrees with uncommitted files and no commit for {SILENT_HOURS} h: {len(missing['dirty worktrees'])}")
    out += [f"    {w['machine']}: {w['name']} ({w.get('branch', '?')}), {w['dirty']} file(s)" for w in missing["dirty worktrees"][:rows]]
    out.append(f"  messages awaiting an answer or acknowledgment for {status_messages.UNANSWERED_MINUTES} min: "
               f"{len(missing['unanswered messages'])}")
    out += [f"    {brief(status_messages.line(m), 120)}" for m in missing["unanswered messages"][:rows]]
    out += [f"  machine {m['machine']} silent for {span(m['minutes'] / 60)}" for m in missing["silent machines"]]
    return out
