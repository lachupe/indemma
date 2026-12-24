"""A ticket's steps on a time line, read from ticket records and board events only (FEAT.771, step A).

`rows` is pure: records and events in, one row per ticket out. A row holds the segments (step, start, end, evidence),
what the ticket waits for and why, and what could not be known. A time that no event or record gives is never filled in:
the row names the gap and the drawing leaves it empty.

    Plan     created, until the first pick-up
    Build    pick-up, until the first gate run, review or hand-over; a HOLD or a refused hand-over starts it again
    Review   review asked, until the verdict (a review kept only as a day in the record is a day-wide segment)
    Gate     first gate run on the ticket's branch, until its last run
    Bake and landing   hand-over, until the landed event of the package that holds the branch
    Check    landed, until the ticket is done
"""
import datetime
import re

import task_index
import ticket_ids

PLAN, BUILD, LOOK, REVIEW, GATE, BAKE, CHECK = "Plan", "Build", "Look", "Review", "Gate", "Bake and landing", "Check"
STEPS = (PLAN, BUILD, LOOK, REVIEW, GATE, BAKE, CHECK)
KEYS = {PLAN: "plan", BUILD: "build", LOOK: "look", REVIEW: "review", GATE: "gate", BAKE: "bake", CHECK: "check"}
SHORT = {BAKE: "Bake/landing"}
LETTERS = {PLAN: "p", BUILD: "B", LOOK: "L", REVIEW: "R", GATE: "G", BAKE: "K", CHECK: "C"}
NEARNESS = {BAKE: 0, GATE: 1, REVIEW: 2, LOOK: 3, BUILD: 4, CHECK: 5, PLAN: 6}
KINDS = ("stage", "gate", "handover", "package", "plan", "queue", "landed", "status", "ticket", "review", "message")
ORDER = {"created": 0, "pickup": 1, "gate": 2, "review_ask": 3, "verdict": 4, "handover": 5, "landed": 6, "done": 7}
FOREIGN = ("", "HEAD", "main", "master")
LAND_BRANCH = re.compile(r"^land\d*/(.+)$")
ISO_DAY = re.compile(r"\b\d{4}-\d\d-\d\d\b")
SAME_MOMENT = 120
UTC = datetime.timezone.utc


def moment(text) -> datetime.datetime | None:
    if not isinstance(text, str):
        return None
    try:
        return datetime.datetime.fromisoformat(text.replace("Z", "+00:00")).astimezone(UTC)
    except ValueError:
        return None


def day_start(text) -> datetime.datetime | None:
    match = ISO_DAY.search(str(text or ""))
    try:
        return datetime.datetime.combine(datetime.date.fromisoformat(match[0]), datetime.time(), UTC) if match else None
    except ValueError:
        return None


def clean_branch(name) -> str:
    base = str(name or "").split("@")[0].removeprefix("origin/")
    return "" if base in FOREIGN or LAND_BRANCH.match(base) else base


def branches_of(event: dict) -> list[str]:
    names = [event.get("branch"), event.get("assigned_branch"), *((event.get(key) or {}).get("branch") for key in ("pickup", "relinquish"))]
    return list(dict.fromkeys(name for name in map(clean_branch, names) if name))


def build_index(events: list[dict]) -> dict:
    found = {"ticket_branches": {}, "branch_tickets": {}, "by_branch": {}, "by_ticket": {}, "packages": {}, "plans": {},
             "queued": {}, "landed": {}, "questions": {}}
    for event in events:
        kind = event.get("kind")
        if kind not in KINDS or not (at := moment(event.get("at"))):
            continue
        ticket = event.get("ticket") or (event.get("about") if kind == "message" else "")
        names = branches_of(event) if kind != "package" else []
        for name in names:
            if ticket:
                found["ticket_branches"].setdefault(ticket, {})[name] = None
            found["by_branch"].setdefault(name, []).append((at, event))
        if ticket and kind != "message":
            found["by_ticket"].setdefault(ticket, []).append((at, event))
        if kind == "message" and ticket and event.get("type") == "question":
            found["questions"][ticket] = at
        if kind == "package":
            pkg = found["packages"].setdefault(event.get("package", ""), {})
            for name in map(clean_branch, event.get("branches") or []):
                if name:
                    pkg[name] = None
        elif kind == "plan":
            found["plans"][event.get("package", "")] = {"bake": bool(event.get("bake")), "branches":
                [clean_branch(entry.get("branch")) for entry in event.get("entries") or []]}
        elif kind == "queue":
            for name in map(clean_branch, event.get("branches") or []):
                if name:
                    found["queued"][name] = (at, event.get("package", ""))
        elif kind == "landed" and (match := LAND_BRANCH.match(str(event.get("branch", "")))):
            found["landed"].setdefault(match[1], at)
    for name, items in found["by_branch"].items():
        items.sort(key=lambda item: item[0])
    for ticket, names in found["ticket_branches"].items():
        for name in names:
            found["branch_tickets"].setdefault(name, []).append(ticket)
    return found


def ticket_branches(record: dict, index: dict) -> list[str]:
    own = [clean_branch(record.get("branch")), clean_branch((record.get("assignment") or {}).get("branch"))]
    return list(dict.fromkeys(name for name in [*own, *index["ticket_branches"].get(record["id"], {})] if name))


def landing_of(branches: list[str], index: dict) -> tuple[datetime.datetime | None, str]:
    found = [(index["landed"][package], package) for package, held in index["packages"].items()
             if package in index["landed"] and any(name in held for name in branches)]
    return min(found, default=(None, ""))


def marks_of(record: dict, index: dict, branches: list[str], created: dict) -> list[tuple]:
    ident = record["id"]
    marks: list[tuple] = []
    if (at := created.get(ident)) is not None:
        marks.append((datetime.datetime.fromtimestamp(at, UTC), "created", {"evidence": "ticket record created"}))
    seen = list(index["by_ticket"].get(ident, []))
    for name in branches:
        seen += [item for item in index["by_branch"].get(name, []) if item[1].get("kind") in ("gate", "handover")]
    seen.sort(key=lambda item: item[0])
    done = set()
    for at, event in seen:
        key = (event.get("kind"), event.get("at"), event.get("sha"), event.get("stage"), event.get("status"))
        if key in done:
            continue
        done.add(key)
        kind = event["kind"]
        if kind == "ticket" and not any(m[1] == "created" for m in marks):
            marks.append((at, "created", {"evidence": "ticket event"}))
        elif kind == "stage":
            stage = task_index.canonical_stage(event.get("stage"))
            if stage == "in-progress":
                started = moment((event.get("pickup") or {}).get("started")) or at
                marks.append((started, "pickup", {"evidence": "stage in-progress"}))
            elif stage == "handed-over":
                marks.append((at, "handover", {"result": "ok", "evidence": "stage handed-over"}))
        elif kind == "gate":
            seconds = int(event["seconds"]) if re.fullmatch(r"\d{1,6}", str(event.get("seconds", ""))) else None
            start = at - datetime.timedelta(seconds=seconds) if seconds else at
            marks.append((at, "gate", {"result": event.get("result"), "start": start, "evidence": f"gate {event.get('result')}"}))
        elif kind == "handover":
            marks.append((at, "handover", {"result": "ok" if event.get("result") == "ok" else "refused", "evidence": f"hand-over {event.get('result')}"}))
        elif kind == "review":
            if event.get("phase") == "asked":
                marks.append((at, "review_ask", {"evidence": "review asked"}))
            elif event.get("phase") == "verdict":
                marks.append((at, "verdict", {"verdict": event.get("verdict"), "evidence": f"review verdict {event.get('verdict')}"}))
        elif kind == "status" and event.get("status") == "done":
            marks.append((at, "done", {"evidence": "status done"}))
    landed, package = landing_of(branches, index)
    if landed:
        marks.append((landed, "landed", {"evidence": f"landed in {package}"}))
    marks.sort(key=lambda mark: (mark[0], ORDER[mark[1]]))
    if len(marks) > 1 and marks[0][1] != "created" and any(m[1] == "created" for m in marks):
        marks = [m for m in marks if m[1] != "created"]
        marks.insert(0, (marks[0][0], "created_late", {}))
    out: list[tuple] = []
    for mark in marks:
        if out and out[-1][1] == mark[1] == "handover" and out[-1][2]["result"] == mark[2]["result"] \
                and abs((mark[0] - out[-1][0]).total_seconds()) <= SAME_MOMENT:
            continue
        out.append(mark)
    return out


class Walk:
    def __init__(self, now: datetime.datetime):
        self.now, self.segments, self.cur, self.gaps, self.rounds = now, [], None, [], 0

    def open(self, step: str, at: datetime.datetime, evidence: str) -> None:
        self.cur = {"step": step, "start": at, "end": None, "open": False, "evidence": [evidence], "precision": "time"}

    def close(self, at: datetime.datetime | None) -> None:
        if self.cur is None:
            return
        self.cur["end"] = max(at, self.cur["start"]) if at else None
        self.segments.append(self.cur)
        self.cur = None

    def step(self) -> str:
        return self.cur["step"] if self.cur else ""

    def evidence(self, text: str) -> None:
        if self.cur and text not in self.cur["evidence"]:
            self.cur["evidence"].append(text)


def walk(marks: list[tuple], now: datetime.datetime) -> Walk:
    w = Walk(now)
    runs = 0
    for at, kind, data in marks:
        step = w.step()
        if kind == "created":
            w.open(PLAN, at, data["evidence"])
        elif kind == "pickup":
            if step in (PLAN, ""):
                w.close(at)
                w.open(BUILD, at, data["evidence"])
            elif step in (GATE, REVIEW, BAKE):
                w.close(at if step != GATE else w.cur["end"] or at)
                w.rounds += 1
                w.open(BUILD, at, "picked up again")
        elif kind == "gate":
            if step in (PLAN, BUILD, ""):
                if step == PLAN:
                    w.gaps.append("no pick-up event: Build starts at the first gate run")
                w.close(min(data["start"], at))
                runs = 0
                w.open(GATE, data["start"], data["evidence"])
            if w.step() == GATE:
                runs += 1
                w.cur["end"] = at
                w.cur["evidence"] = [f"{runs} gate run{'s' if runs > 1 else ''}, last {data['result']}"]
        elif kind == "review_ask":
            if step == GATE:
                w.close(w.cur["end"])
            else:
                w.close(at)
            w.open(REVIEW, at, data["evidence"])
        elif kind == "verdict":
            if step == REVIEW:
                w.cur["evidence"].append(data["evidence"])
                w.close(at)
            if str(data.get("verdict", "")).casefold() == "hold":
                w.rounds += 1
                w.open(BUILD, at, "HOLD: back to Build")
        elif kind == "handover":
            if data["result"] == "ok":
                if step == GATE:
                    w.close(w.cur["end"])
                elif step != BAKE:
                    w.close(at)
                if w.step() != BAKE:
                    w.open(BAKE, at, data["evidence"])
            elif step == GATE:
                w.close(w.cur["end"])
                w.rounds += 1
                w.open(BUILD, at, "hand-over refused: back to Build")
        elif kind == "landed":
            if step == GATE:
                w.close(w.cur["end"])
            else:
                w.close(at)
            w.open(CHECK, at, data["evidence"])
        elif kind == "done":
            if step == GATE:
                w.close(w.cur["end"])
            elif step:
                w.close(at)
            w.done = at
    return w


def waiting_of(record: dict, step: str, branches: list[str], index: dict, lookup: dict, handed: datetime.datetime | None,
               now: datetime.datetime) -> dict | None:
    ident = record["id"]
    if record.get("questions"):
        return {"kind": "you", "reason": "an open question to you", "since": index["questions"].get(ident),
                "evidence": "record questions" + (", question message" if ident in index["questions"] else "")}
    open_deps = [name for name in record.get("depends", []) if name in lookup and lookup[name].get("status") not in task_index.FINAL]
    if open_deps:
        return {"kind": "ticket", "reason": "another ticket: " + ", ".join(open_deps[:3]), "since": None, "evidence": "depends in record"}
    for name in branches:
        queued = index["queued"].get(name)
        if queued and index["landed"].get(name.rpartition("/")[2]) is None and not landing_of([name], index)[0]:
            return {"kind": "machine", "reason": f"the run queue ({queued[1]})", "since": queued[0], "evidence": "queue event"}
    if step == BAKE:
        for package, plan in index["plans"].items():
            if plan["bake"] and any(name in plan["branches"] for name in branches):
                return {"kind": "bake", "reason": f"the bake {package}", "since": handed, "evidence": "plan event with a bake"}
        return {"kind": "landing", "reason": "landing", "since": handed, "evidence": "hand-over without a landing"}
    stage = task_index.canonical_stage(record.get("stage"))
    if stage == "user":
        return {"kind": "you", "reason": "your check in the game", "since": None, "evidence": "record stage user"}
    if stage == "shots":
        return {"kind": "machine", "reason": "pictures to be taken", "since": None, "evidence": "record stage shots"}
    if stage == "live":
        return {"kind": "you", "reason": "a live check or a decision", "since": None, "evidence": "record stage live"}
    return None


def row_of(record: dict, index: dict, created: dict, now: datetime.datetime, lookup: dict) -> dict:
    branches = ticket_branches(record, index)
    marks = marks_of(record, index, branches, created)
    w = walk(marks, now)
    final = record.get("status") in task_index.FINAL
    done = getattr(w, "done", None)
    closed_day = day_start(record.get("closed")) if final else None
    unknown = list(dict.fromkeys(w.gaps))
    kinds = {mark[1] for mark in marks}
    if "created_late" in kinds:
        marks.pop(0)
        kinds.discard("created_late")
        unknown.append("created time: the record is dated after the first event, so Plan is not drawn")
    elif "created" not in kinds:
        unknown.append("created time: no ticket event or record time")
    if not branches:
        unknown.append("branch: no event or record names one")
    if branches and not kinds & {"pickup", "gate", "handover"}:
        unknown.append("work: no stage, gate or hand-over event on the branch")
    elif "pickup" not in kinds and kinds & {"gate", "handover"} and not any("no pick-up" in note for note in unknown):
        unknown.append("pick-up: no stage event; Build start unknown")
    if w.cur and w.step() == GATE:
        w.close(w.cur["end"])
    if w.cur:
        w.cur["open"] = not final
        w.close(now if not final else (done or None))
        if final and not done:
            unknown.append("end: closed" + (f" on {closed_day:%Y-%m-%d}" if closed_day else "") + " with no done event")
    review = record.get("review") if isinstance(record.get("review"), dict) else None
    if review and not any(seg["step"] == REVIEW for seg in w.segments) and (day := day_start(review.get("day"))):
        w.segments.append({"step": REVIEW, "start": day, "end": day + datetime.timedelta(days=1), "open": False,
                           "evidence": [f"record review on {day:%Y-%m-%d} ({review.get('verdict')})"], "precision": "day"})
        unknown.append(f"review: only the day {day:%Y-%m-%d} is recorded, no time")
    landed_day = day_start(record.get("landed")) if "landed" not in kinds else None
    if landed_day and final:
        unknown.append(f"landing: record says {landed_day:%Y-%m-%d}, no landed event")
    waits = None
    if not final:
        current = w.segments[-1] if w.segments and w.segments[-1]["open"] else None
        handed = next((s["start"] for s in reversed(w.segments) if s["step"] == BAKE), None)
        waits = waiting_of(record, current["step"] if current else "", branches, index, lookup, handed, now)
        if waits and waits["since"] is None:
            unknown.append(f"waiting: when it began is unknown ({waits['reason']})")
    w.segments.sort(key=lambda seg: (seg["start"], STEPS.index(seg["step"])))
    last_end = max((seg["end"] or seg["start"] for seg in w.segments), default=None)
    return {"id": record["id"], "title": ticket_title(record), "kind": record.get("kind", ""), "status": record.get("status", ""),
            "priority": record.get("priority", ""), "branches": branches, "segments": w.segments, "waiting": waits,
            "unknown": unknown, "rounds": w.rounds + 1 if w.segments else 0, "final": final,
            "step": next((seg["step"] for seg in reversed(w.segments) if seg["open"]), ""), "last": last_end,
            "closed": done or closed_day}


def ticket_title(record: dict) -> str:
    title = record.get("title", "")
    return title.removeprefix(record["id"]).lstrip(" —:") or record["id"]


def rows(records: list[dict], events: list[dict], created: dict, now: datetime.datetime, lookup: dict | None = None,
         index: dict | None = None) -> list[dict]:
    index = index if index is not None else build_index(events)
    lookup = lookup if lookup is not None else {record["id"]: record for record in records}
    found = [row_of(record, index, created, now, lookup) for record in records]
    return sorted(found, key=lambda row: (row["final"], NEARNESS.get(row["step"], 7), row["priority"] or "Z", row["id"]))


def window(now: datetime.datetime, days: int, ahead: int = 2) -> tuple[datetime.datetime, datetime.datetime]:
    today = datetime.datetime.combine(now.date(), datetime.time(), UTC)
    return today - datetime.timedelta(days=days), today + datetime.timedelta(days=ahead + 1)


def shown(rows_: list[dict], now: datetime.datetime, days: int) -> tuple[list[dict], list[dict]]:
    start, _ = window(now, days)
    open_rows = [row for row in rows_ if not row["final"]]
    landed = [row for row in rows_ if row["final"] and row["closed"] and row["closed"] + datetime.timedelta(days=1) > start]
    return open_rows, landed


def spans(seg: dict, now: datetime.datetime) -> tuple[datetime.datetime, datetime.datetime]:
    end = seg["end"] or (now if seg["open"] else seg["start"])
    return seg["start"], min(end, now) if seg["precision"] == "day" else end


def length(delta: datetime.timedelta) -> str:
    minutes = int(delta.total_seconds() // 60)
    return f"{minutes // 1440} d {minutes % 1440 // 60} h" if minutes >= 1440 else f"{minutes // 60} h {minutes % 60} m" if minutes >= 60 else f"{minutes} m"


def hover(seg: dict, now: datetime.datetime) -> str:
    start, end = spans(seg, now)
    when = f"{start:%d %b %H:%M}" + (f" to {end:%d %b %H:%M} UTC ({length(end - start)})" if seg["end"] or seg["open"] else " UTC, end unknown")
    if seg["precision"] == "day":
        when = f"{start:%d %b} (day only, time unknown)"
    return f"{seg['step']} · {when} · {'; '.join(seg['evidence'])}" + (" · still going" if seg["open"] else "")


def bar(row: dict, start: datetime.datetime, end: datetime.datetime, now: datetime.datetime, width: int) -> str:
    cells = ["."] * width
    step = (end - start) / width
    for seg in row["segments"]:
        first, last = spans(seg, now)
        for n in range(width):
            lo, hi = start + step * n, start + step * (n + 1)
            if first < hi and max(last, first + datetime.timedelta(minutes=1)) > lo and cells[n] in ".":
                cells[n] = LETTERS[seg["step"]]
    wait = row["waiting"]
    if wait and wait["since"]:
        for n in range(width):
            if wait["since"] <= start + step * (n + 0.5) <= now:
                cells[n] = "~"
    here = min(width - 1, max(0, int((now - start) / step)))
    cells[here] = "|"
    return "".join(cells)


def short(text: str, size: int) -> str:
    return text if len(text) <= size else text[:size - 1].rstrip() + "…"


def text(rows_: list[dict], now: datetime.datetime, days: int = 3, name: str = "", columns: int = 100, shown_rows: int = 25) -> str:
    start, end = window(now, days)
    open_rows, landed = shown(rows_, now, days)
    width = 28
    out = [short(f"Timeline of {name or 'the tickets'}: {days} days back to {end - datetime.timedelta(days=1):%a %d %b}, UTC, now {now:%a %d %b %H:%M}", columns),
           "p plan  B build  R review  G gate  K bake+landing  C check  ~ waiting  | now  . nothing known"]
    title_width = 28
    for row in open_rows[:shown_rows]:
        now_text = SHORT.get(row["step"], row["step"]) or "no step known"
        if row["waiting"]:
            now_text += " · waits: " + row["waiting"]["reason"]
        if row["unknown"]:
            now_text += " ?"
        out.append(short(f"{short(row['title'], title_width):<{title_width}} {row['id']:<12} {bar(row, start, end, now, width)} {now_text}", columns))
    if len(open_rows) > shown_rows:
        out.append(f"and {len(open_rows) - shown_rows} more open tickets")
    if not open_rows:
        out.append("No open tickets.")
    if landed:
        out.append(f"Landed in the window: {len(landed)}  " + short(", ".join(row["id"] for row in landed), columns - 30))
    gaps = sum(bool(row["unknown"]) for row in open_rows)
    if gaps:
        out.append(f"? marks {gaps} ticket{'s' if gaps > 1 else ''} with a time that no record gives; the bar stays empty there")
    return "\n".join(out)


def gaps(records: list[dict], rows_: list[dict], index: dict, events: list[dict]) -> dict:
    by_id = {row["id"]: row for row in rows_}
    work = [record for record in records if record.get("status") not in task_index.FINAL
            and task_index.canonical_stage(record.get("stage")) in task_index.WORK_STAGES]
    no_stage = [record["id"] for record in work if not any(e.get("kind") == "stage" for _, e in index["by_ticket"].get(record["id"], []))]
    no_pickup = [record["id"] for record in work if not any(task_index.canonical_stage(e.get("stage")) == "in-progress"
                                                           for _, e in index["by_ticket"].get(record["id"], []) if e.get("kind") == "stage")]
    claimed = {name for row in rows_ for name in row["branches"]}
    topic_events = {id(e) for row in rows_ for name in row["branches"] for _, e in index["by_branch"].get(name, [])}
    loose = sorted({name for name, items in index["by_branch"].items() if name not in index["branch_tickets"]
                    and not ticket_ids.of_branch(name) and any(e.get("kind") in ("gate", "handover") for _, e in items)})
    reviewed = [record["id"] for record in records if isinstance(record.get("review"), dict)]
    review_events = [r for r in reviewed if any(e.get("kind") == "review" for _, e in index["by_ticket"].get(r, []))]
    return {"tickets": len(records), "in_work": [record["id"] for record in work], "in_work_without_stage_event": no_stage, "in_work_without_pickup_event": no_pickup,
            "branches_named": len(claimed), "branches_without_ticket_all_store": len(loose),
            "reviews_in_records": len(reviewed), "reviews_with_events": len(review_events),
            "rows_without_branch": [row["id"] for row in rows_ if not row["branches"]],
            "rows_without_segments": [row["id"] for row in rows_ if not row["segments"]],
            "rows_with_unknown": sum(bool(row["unknown"]) for row in rows_), "events_used": len(topic_events)}
