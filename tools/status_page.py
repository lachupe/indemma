"""The status board as a page (FEAT.583, step 2): the blocks of tools/status_board.py in a browser, read-only.

    tools/status.py page [--port=N] [--bind=ADDRESS] [--rows=N]    serve it (default 127.0.0.1:8583)
    tools/status.py page --out=FILE                                 write it once
"""
import datetime
import html
import http.server
import threading

import status_board
import status_store

PORT = 8583
BIND = "127.0.0.1"
FRESH_SECONDS = 60
RELOAD_SECONDS = 15
LIVE_SECONDS = 5
STALL_MINUTES = 3
SINCE_HOURS = 24
STAGES = status_board.COLUMNS[1:-1]
PHASES = {"in work": ("fixing", "gate"), "in a landing": ("package", "baking"), "landed, to verify": ("shots", "live"),
          "for the user's look": ("user",)}
FLIGHT_DAYS = 14
STYLE = """
:root { color-scheme: light dark; --plane: #f9f9f9; --surface: #ffffff; --ink: #191919; --ink2: #666666; --grid: #e7e7e7;
  --axis: #c2c2c2; --idle: #d4d4d4; --done: #0aac23; --warn: #dc3c3d; --bar: #257de0;
  --s0: #84b9f3; --s1: #338ced; --s2: #1b64be; --s3: #0e3d7e; }
@media (prefers-color-scheme: dark) { :root { --plane: #0b0b0b; --surface: #191919; --ink: #efefef; --ink2: #9c9c9c;
  --grid: #303030; --axis: #474747; --idle: #474747; --bar: #338ced;
  --s0: #cce3fd; --s1: #6aabf1; --s2: #257de0; --s3: #1757ac; } }
body { font: 15px/1.45 system-ui, sans-serif; margin: 0; padding: 0.75rem 1rem; background: var(--plane); color: var(--ink); }
header { display: flex; flex-wrap: wrap; gap: 0.5rem 1rem; align-items: baseline; }
h1 { font-size: 1.15rem; margin: 0; }
h2 { font-size: 1rem; margin: 0 0 0.6rem; }
h3 { font-size: 0.9rem; margin: 0.8rem 0 0.3rem; }
nav a { margin-right: 0.75rem; color: var(--ink2); }
section { background: var(--surface); border: 1px solid var(--grid); border-radius: 8px; padding: 0.7rem 0.9rem; margin: 0.75rem 0; }
pre { font: 13px/1.4 ui-monospace, monospace; margin: 0; overflow-x: auto; white-space: pre; }
.note, .lost h2 { color: var(--warn); }
.dim { color: var(--ink2); }
.tiles { display: grid; grid-template-columns: repeat(auto-fit, minmax(8.5rem, 1fr)); gap: 0.6rem; margin: 0.75rem 0; }
.tile { background: var(--surface); border: 1px solid var(--grid); border-radius: 8px; padding: 0.5rem 0.8rem; }
.tile b { display: block; font-size: 1.7rem; line-height: 1.2; }
.tile span { color: var(--ink2); font-size: 0.85rem; }
.row { display: grid; grid-template-columns: 6.5rem 4rem 1fr 4.5rem; gap: 0.6rem; align-items: center; margin: 0.35rem 0; }
.row .n { text-align: right; font-variant-numeric: tabular-nums; }
.bar { display: flex; gap: 2px; height: 1.1rem; }
.bar i { display: block; border-radius: 4px; min-width: 3px; }
.legend { display: flex; flex-wrap: wrap; gap: 0.3rem 1rem; font-size: 0.85rem; color: var(--ink2); margin-top: 0.5rem; }
.legend i { display: inline-block; width: 0.75rem; height: 0.75rem; border-radius: 3px; margin-right: 0.3rem; vertical-align: -1px; }
.split { display: grid; grid-template-columns: minmax(0, 2fr) minmax(16rem, 1fr); gap: 0.75rem; align-items: start; }
.split section { margin: 0; }
details > summary { cursor: pointer; list-style: none; }
details > summary::-webkit-details-marker { display: none; }
details > summary::before { content: "▸ "; color: var(--ink2); }
details[open] > summary::before { content: "▾ "; }
.lane { display: grid; grid-template-columns: minmax(10rem, 22rem) 1fr; gap: 0.6rem; align-items: center; padding: 0.15rem 0; font-size: 0.85rem; }
.lane .time { position: relative; height: 0.9rem; background: linear-gradient(var(--grid), var(--grid)) 0 50% / 100% 1px no-repeat; }
.lane .time i { position: absolute; top: 0; height: 100%; border-radius: 4px; min-width: 4px; }
.info { margin: 0.2rem 0 0.5rem 1rem; font-size: 0.85rem; color: var(--ink2); }
.info b { color: var(--ink); font-weight: 600; }
.glass { display: flex; flex-direction: column; gap: 4px; border: 2px solid var(--axis); border-top: none; border-radius: 0 0 14px 14px; padding: 6px; min-height: 9rem; justify-content: flex-end; }
.glass div { border-radius: 6px; padding: 0.3rem 0.5rem; font-size: 0.82rem; border: 1px solid var(--grid); overflow-wrap: anywhere; }
.glass .now { background: var(--s2); color: #ffffff; border-color: var(--s2); }
.glass .queued { border-color: var(--s1); border-left: 5px solid var(--s1); }
.glass .waiting { border-left: 5px solid var(--idle); }
.machines { display: grid; grid-template-columns: repeat(auto-fit, minmax(17rem, 1fr)); gap: 0.6rem; margin: 0.75rem 0; }
.machine { background: var(--surface); border: 1px solid var(--grid); border-radius: 8px; padding: 0.5rem 0.8rem; }
.meter { display: grid; grid-template-columns: 3rem 1fr 7.5rem; gap: 0.5rem; align-items: center; font-size: 0.82rem; margin: 0.2rem 0; }
.meter .track2 { height: 0.55rem; background: var(--grid); border-radius: 4px; overflow: hidden; }
.meter .track2 i { display: block; height: 100%; background: var(--bar); border-radius: 4px; }
.meter.warn .track2 i { background: #f18a59; }
.meter.crit .track2 i { background: var(--warn); }
.alert { color: var(--warn); font-weight: 600; }
button { font: inherit; padding: 0.15rem 0.6rem; border: 1px solid var(--axis); border-radius: 6px; background: var(--surface); color: var(--ink); cursor: pointer; }
.busy-line { font-size: 0.8rem; border-top: 1px solid var(--grid); padding: 0.1rem 0; overflow-wrap: anywhere; }
.cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(15rem, 1fr)); gap: 0.5rem; }
.card { border: 1px solid var(--grid); border-radius: 8px; padding: 0.4rem 0.6rem; font-size: 0.85rem; }
.dot { display: inline-block; width: 0.6rem; height: 0.6rem; border-radius: 50%; margin-right: 0.35rem; background: var(--idle); }
.dot.busy { background: var(--done); }
.track { display: grid; grid-template-columns: minmax(9rem, 16rem) 9rem 1fr; gap: 0.3rem 0.8rem; align-items: center; padding: 0.35rem 0; border-top: 1px solid var(--grid); }
.track.goal { border-top: 2px solid var(--axis); margin-top: 0.4rem; font-weight: 600; }
.chips { display: flex; flex-wrap: wrap; gap: 0.25rem; font-weight: 400; }
.chip { font: 12px ui-monospace, monospace; border: 1px solid var(--axis); border-radius: 999px; padding: 0 0.45rem; white-space: nowrap; }
.chip i { display: inline-block; width: 0.55rem; height: 0.55rem; border-radius: 50%; margin-right: 0.3rem; }
.days { display: flex; align-items: flex-end; gap: 2px; height: 7rem; border-bottom: 1px solid var(--axis); }
.days div { flex: 1; display: flex; flex-direction: column; justify-content: flex-end; align-items: center; height: 100%; font-size: 0.75rem; color: var(--ink2); }
.days i { display: block; width: 70%; max-width: 2rem; background: var(--bar); border-radius: 4px 4px 0 0; }
.dates { display: flex; gap: 2px; font-size: 0.7rem; color: var(--ink2); }
.dates span { flex: 1; text-align: center; }
table { border-collapse: collapse; width: 100%; font-size: 0.85rem; }
td { border-top: 1px solid var(--grid); padding: 0.25rem 0.5rem 0.25rem 0; vertical-align: top; }
@media (max-width: 56rem) { .split { grid-template-columns: 1fr; } }
@media (max-width: 40rem) { .track { grid-template-columns: 1fr; } .lane { grid-template-columns: 1fr; } .row { grid-template-columns: 4.5rem 3rem 1fr 3.5rem; } }
"""
SCRIPT = """
const key = "indemma-status-open";
const open = new Set(JSON.parse(sessionStorage.getItem(key) || "[]"));
const all = [...document.querySelectorAll("details")];
all.forEach((d, i) => { if (open.has(i)) d.open = true;
  d.addEventListener("toggle", () => { d.open ? open.add(i) : open.delete(i); sessionStorage.setItem(key, JSON.stringify([...open])); }); });
const y = sessionStorage.getItem(key + "-y"); if (y) window.scrollTo(0, +y);
const again = (full) => { sessionStorage.setItem(key + "-y", window.scrollY); location.replace(full ? "/?now" : "/"); };
document.getElementById("refresh").addEventListener("click", () => again(true));
let left = %d;
const told = document.getElementById("fresh");
setInterval(() => { left -= 1; told.textContent = "refreshes in " + Math.max(left, 0) + " s";
  if (left <= 0) again(false); }, 1000);
"""


def e(text) -> str:
    return html.escape(str(text))


def anchor(title: str) -> str:
    return "".join(c if c.isalnum() else "-" for c in title.split("(")[0].split(":")[0].strip().lower()).strip("-")


def fill(column: str) -> str:
    for at, (phase, stages) in enumerate(PHASES.items()):
        if column == phase or column in stages:
            return f"var(--s{at})"
    return "var(--done)" if column == "closed" else "var(--idle)"


def tiles(board: dict, now: datetime.datetime) -> str:
    counted = status_board.counts(board["records"])
    total = {c: sum(row[c] for row in counted.values()) for c in status_board.COLUMNS}
    missing = status_board.lost(board, now)
    lost = sum(len(v) if isinstance(v, list) else 0 for v in missing.values())
    waits = sum(len(v) for v in status_board.waits_on_user(board["records"]).values())
    week = now.timestamp() - 7 * 86400
    landed = sum(len(p["branches"]) for p in board.get("landings", []) if p["at"] >= week)
    said = [(waits, "wait on you"), (total["fixing"] + total["gate"], "tickets in work"),
            (total["package"] + total["baking"], "in a landing"), (total["shots"] + total["live"], "landed, to verify"),
            (total["user"], "for your look"), (landed, "branches landed, 7 days"), (lost, "lost items")]
    return '<div class="tiles">' + "".join(f'<div class="tile"><b>{n}</b><span>{e(label)}</span></div>' for n, label in said) + "</div>"


def tickets(board: dict) -> str:
    counted = status_board.counts(board["records"])
    most = max((sum(row[c] for c in STAGES) for row in counted.values()), default=0) or 1
    out = ['<section id="tickets"><h2>Tickets in flight, by stage</h2>',
           '<div class="row dim"><span></span><span class="n">open</span><span></span><span class="n">closed</span></div>']
    for kind, row in counted.items():
        flying = sum(row[c] for c in STAGES)
        marks = "".join(f'<i style="flex:{sum(row[c] for c in stages)};background:{fill(phase)}" title="{e(status_board.KINDS[kind])}, '
                        f'{e(phase)}: {e(", ".join(f"{c} {row[c]}" for c in stages))}"></i>'
                        for phase, stages in PHASES.items() if sum(row[c] for c in stages))
        out.append(f'<div class="row"><span>{e(status_board.KINDS[kind])}</span><span class="n">{row["open"]}</span>'
                   f'<div style="display:flex;align-items:center;gap:0.5rem"><div class="bar" style="width:{flying / most * 88:.1f}%">{marks}</div>'
                   f'<span class="dim">{flying}</span></div><span class="n">{row["closed"]}</span></div>')
    out.append('<div class="legend">' + "".join(
        f'<span><i style="background:{fill(phase)}"></i>{e(phase)} ({e(", ".join(stages))}) {sum(row[c] for row in counted.values() for c in stages)}</span>'
        for phase, stages in PHASES.items()) + "</div></section>")
    return "".join(out)


MEMORY_LOW_GB, DISK_LOW_GB, DISK_SHORT_GB = 4, 15, 40
LANE_DAYS = 60


def meter(label: str, used: float | None, text: str, level: str = "") -> str:
    width = 0 if used is None else max(0, min(100, used))
    return (f'<div class="meter {level}"><span>{e(label)}</span><div class="track2"><i style="width:{width:.0f}%"></i></div>'
            f'<span class="{"alert" if level == "crit" else "dim"}">{e(text)}</span></div>')


def machines(board: dict, now: datetime.datetime) -> str:
    out = ['<div class="machines" id="machines">']
    for one in board["machines"]:
        minutes = (now - status_store.moment(one["at"])).total_seconds() / 60
        silent = minutes > status_board.MACHINE_MINUTES
        free, total = one.get("memory_free_gb"), one.get("memory_total_gb")
        disk, room = one.get("disk_free_gb"), one.get("disk_total_gb")
        load, cores = one.get("load"), one.get("cores")
        alerts = [f"silent for {status_board.span(minutes / 60)}"] if silent else []
        alerts += ["memory low"] if free is not None and free < MEMORY_LOW_GB else []
        alerts += ["disk nearly full: clean up (skill indemma-cleanup)"] if disk is not None and disk < DISK_LOW_GB else []
        out.append(f'<div class="machine"><b>{e(one["machine"])}</b> <span class="dim">seen {e(status_board.span(minutes / 60))} ago; '
                   f'{len(one.get("sessions", []))} session(s), {len(one.get("jobs", []))} job(s)</span>')
        out.append(meter("CPU", None if load is None or not cores else load / cores * 100,
                         "no data yet" if load is None else f"load {load} of {cores} cores"))
        out.append(meter("RAM", None if free is None or not total else (total - free) / total * 100,
                         "no data" if free is None else f"{free} GB free" + (f" of {total}" if total else ""),
                         "crit" if free is not None and free < MEMORY_LOW_GB else ""))
        out.append(meter("Disk", None if disk is None or not room else (room - disk) / room * 100,
                         "no data" if disk is None else f"{disk} GB free" + (f" of {room}" if room else ""),
                         "crit" if disk is not None and disk < DISK_LOW_GB else "warn" if disk is not None and disk < DISK_SHORT_GB else ""))
        out += [f'<div class="alert">⚠ {e(alert)}</div>' for alert in alerts]
        godots, slots = one.get("godots"), one.get("slots") or {}
        stalled = (godots is not None and slots.get("waiting") and slots.get("limit") and len(godots) < slots["limit"]
                   and slots.get("longest_wait", 0) >= STALL_MINUTES)
        if stalled:
            out.append(f'<div class="alert">⚠ {slots["waiting"]} wait for a slot, the longest {slots["longest_wait"]} min, '
                       f'while {slots["limit"] - len(godots)} of {slots["limit"]} are free</div>')
            out += [f'<div class="busy-line"><b>holds a slot</b> {h["minutes"]} min, {h["gb"]} GB: <span class="dim">{e(h["what"])}</span></div>'
                    for h in slots.get("holders", [])]
        if godots is not None:
            limit = slots.get("limit")
            waiting = f', {slots["waiting"]} waiting for one' if slots.get("waiting") else ""
            out.append(f'<div class="meter"><span>Godot</span><div class="track2"><i style="width:{min(100, len(godots) / limit * 100) if limit else 0:.0f}%"></i></div>'
                       f'<span class="dim">{len(godots)}{f" of {limit} slots" if limit else " running"}{e(waiting)}</span></div>')
            out += [f'<div class="busy-line"><b>{e(g["kind"])}</b> {e(g["folder"])} <span class="dim">{e(g["what"])} · {g["minutes"]} min · {g["gb"]} GB</span></div>'
                    for g in godots]
        out += [f'<div class="busy-line"><b>job</b> {e(j["name"])} <span class="dim">{j["minutes"]} min · {e(status_board.brief(j.get("what", ""), 60))}</span></div>'
                for j in one.get("jobs", [])]
        if one.get("package"):
            out.append(f'<div class="busy-line"><b>package</b> {e(status_board.brief(one["package"], 90))}</div>')
        out.append("</div>")
    if not board["machines"]:
        out.append('<div class="machine dim">no machine has written a snapshot yet</div>')
    out.append("</div>")
    return "".join(out)


def sessions(board: dict, now: datetime.datetime) -> str:
    found = status_board.sessions_of(board)
    busy = sum(1 for one in found if one.get("status") == "busy")
    out = [f'<section id="sessions"><h2>Sessions: {len(found)} open, {busy} working</h2><div class="cards">']
    for one in sorted(found, key=lambda s: (s.get("status") != "busy", s.get("name") or "")):
        last, note = one.get("last"), one.get("note")
        role = " ".join(x for x in (one.get("role", ""), ", ".join(one.get("topics", []))) if x) or "role not said (tools/status.py hello)"
        doing = (f'{last["kind"]} {last.get("ticket") or ""} {last.get("branch") or ""} ({status_board.clock(last["at"])})'
                 if last else "no event from its tools yet")
        out.append(f'<div class="card"><span class="dot {e(one.get("status", ""))}"></span><b>{e(one.get("name") or one.get("id", "")[:8])}</b> '
                   f'<span class="dim">{e(one.get("status", "?"))}, {e(one["machine"])}</span><br><span class="dim">{e(role)}</span><br>'
                   f'last: {e(doing)}' + (f'<br>note: {e(status_board.brief(note.get("text", ""), 140))}' if note else "") + "</div>")
    if not found:
        out.append('<div class="card dim">no session in a snapshot yet</div>')
    out.append("</div></section>")
    return "".join(out)


def ticket_lane(ticket: dict, board: dict, now: datetime.datetime, flights: dict[str, list[str]]) -> str:
    created = board.get("created", {}).get(ticket["id"])
    first = now.timestamp() - LANE_DAYS * 86400
    left = 0.0 if not created else max(0.0, (created - first) / (LANE_DAYS * 86400) * 100)
    name = ticket["title"].removeprefix(ticket["id"]).lstrip(" —:") or "not on main"
    when = datetime.datetime.fromtimestamp(created).strftime("%Y-%m-%d") if created else "unknown"
    slices = flights.get(ticket["id"], [])
    info = [f'<b>{e(ticket.get("priority", "?"))}</b>', f'stage <b>{e(ticket["column"])}</b>', f"created {when}",
            f'owner {e(ticket.get("owner", "unassigned"))}']
    info += [f'names {e(", ".join(ticket["mentions"]))}'] if ticket.get("mentions") else []
    info += [f'slices: {e(", ".join(slices))}'] if slices else []
    return (f'<details><summary class="lane" style="display:grid"><span><span class="chip"><i style="background:{fill(ticket["column"])}"></i>'
            f'{e(ticket["id"])}</span> {e(status_board.brief(name, 70))}</span>'
            f'<span class="time" title="created {when}; {e(ticket["column"])}"><i style="left:{left:.1f}%;right:0;background:{fill(ticket["column"])}"></i></span>'
            f'</summary><div class="info">{" · ".join(info)}<br>{e(ticket.get("goal", ""))}</div></details>')


def tracks(board: dict, now: datetime.datetime) -> str:
    listed = status_board.tracks(board.get("goals", ""), board["records"])
    goals, topics = [t for t in listed if t["level"] == "goal"], [t for t in listed if t["level"] == "topic"]
    home = next((g for g in goals if "topics" in g["name"].lower()), goals[-1] if goals else None)
    found = listed
    flights: dict[str, list[str]] = {}
    for name, entry in status_board.slices(board["events"]).items():
        for ident in entry.get("tickets", []):
            flights.setdefault(ident, []).append(f'{name} ({entry["last"]["kind"]})')
    out = ['<section id="tracks"><h2>Tracks and topics</h2>',
           f'<p class="dim">From docs/plan/goals.md; open one to see its tickets on a {LANE_DAYS}-day line (bar: from creation to today).</p>']
    if not found:
        out.append('<p class="dim">The goals page names no track.</p>')
    def line(track: dict, inner: str = "") -> str:
        said = track["tickets"]
        order = ["closed", *reversed(STAGES), "open", "unknown"]
        groups = [(c, sum(1 for t in said if t["column"] == c)) for c in order]
        marks = "".join(f'<i style="flex:{n};background:{fill(c)}" title="{c}: {n}"></i>' for c, n in groups if n)
        closed = sum(1 for t in said if t["column"] == "closed")
        bar = (f'<span class="bar" style="display:inline-flex;width:8rem;vertical-align:middle">{marks}</span> '
               f'<span class="dim">{closed} of {len(said)} closed</span>') if said else '<span class="dim">no ticket of its own</span>'
        head = f'<b>{e(track["name"])}</b>' if track["level"] == "goal" else e(track["name"])
        lanes = "".join(ticket_lane(t, board, now, flights) for t in said)
        return (f'<details style="border-top:1px solid var(--grid);padding:0.3rem 0"><summary>{head} '
                f'<span class="dim">· {e(track["who"][:50])}</span> {bar}</summary><div style="margin:0.3rem 0 0.3rem 1.2rem">{lanes}{inner}</div></details>')

    for goal in goals:
        out.append(line(goal, "".join(line(topic) for topic in topics) if goal is home else ""))
    if not goals:
        out += [line(topic) for topic in topics]
    out.append('<div class="legend">' + "".join(f'<span><i style="background:{fill(c)}"></i>{e(c)}</span>' for c in ("open", *PHASES, "closed"))
               + "</div></section>")
    return "".join(out)


def glass(board: dict) -> str:
    found = status_board.glass(board)
    out = ['<section id="landing"><h2>Landing glass</h2><p class="dim">Top: handed over, not taken yet. Bottom: landing now.</p><div class="glass">']
    out += [f'<div class="waiting" title="hand-over check passed {e(status_board.clock(b["at"]))}">{e(b["name"])} <span class="dim">'
            f'{e(b["sha"][:10])} · {e(b["by"])} {e(" ".join(b["tickets"]))}</span></div>' for b in reversed(found["waiting"])]
    out += [f'<div class="queued">queued: {e(q["line"])}</div>' for q in reversed(found["queued"])]
    out += [f'<div class="now">landing now: {e(n["line"])}</div>' for n in found["now"]]
    if not (found["waiting"] or found["queued"] or found["now"]):
        out.append('<div class="dim" style="border:none">empty: nothing handed over, queued or landing</div>')
    out.append("</div>")
    out += [f'<div class="dim" style="font-size:0.82rem;margin-top:0.3rem">landed {e(status_board.clock(one["at"]))}: '
            f'{e(one.get("branch", ""))} {e(str(one.get("sha", ""))[:10])}</div>' for one in reversed(found.get("landed", []))]
    out.append("</section>")
    return "".join(out)


def waits(board: dict) -> str:
    found = status_board.waits_on_user(board["records"])
    total = sum(len(v) for v in found.values())
    out = [f'<section id="waits-on-you"><h2>Waits on you: {total}</h2>',
           '<p class="dim">Answer on the acceptance page (tools/accept.py on the test machine): it writes your words into the ticket, '
           'and the ticket\'s owner reads them there.</p>']
    labels = {"questions": "Questions to answer", "to check": "Verified by pictures, for your look", "to decide": "Blocked on your decision"}
    for kind, rows in found.items():
        out.append(f'<details{" open" if kind == "questions" else ""}><summary><b>{e(labels[kind])}: {len(rows)}</b></summary>')
        for row in sorted(rows, key=lambda r: (r.get("priority", "P9"), r["id"])):
            name = row["title"].removeprefix(row["id"]).lstrip(" —:")
            out.append(f'<div class="info" style="margin-left:1rem"><span class="chip">{e(row["id"])}</span> <b>{e(row.get("priority", ""))}</b> '
                       f'{e(status_board.brief(name, 110))} <span class="dim">· owner {e(row.get("owner", "unassigned"))}</span>'
                       + "".join(f"<br>? {e(q)}" for q in row.get("asked", [])) + "</div>")
        out.append("</details>")
    out.append("</section>")
    return "".join(out)


def landings(board: dict, now: datetime.datetime, rows: int) -> str:
    found = board.get("landings", [])
    today = now.astimezone().date()
    days = [today - datetime.timedelta(days=n) for n in range(FLIGHT_DAYS - 1, -1, -1)]
    per = {day: 0 for day in days}
    for package in found:
        day = datetime.datetime.fromtimestamp(package["at"]).astimezone().date()
        if day in per:
            per[day] += len(package["branches"])
    most = max(per.values(), default=0) or 1
    out = [f'<section id="landings"><h2>Landings: branches landed per day, {FLIGHT_DAYS} days</h2><div class="days">']
    for day in days:
        n = per[day]
        label = str(n) if n and (n == most or day == today) else ""
        out.append(f'<div title="{day.isoformat()}: {n} branch(es) landed">{label}<i style="height:{n / most * 82:.1f}%"></i></div>')
    out.append('</div><div class="dates">' + "".join(f"<span>{day.strftime('%d')}</span>" for day in days) + "</div>")
    out.append("<h3>The last landings: what changed, and the tickets</h3><table>")
    for package in reversed(found[-rows:]):
        when = datetime.datetime.fromtimestamp(package["at"]).astimezone().strftime("%m-%d %H:%M")
        out.append(f'<tr><td class="dim">{when}</td><td><b>{e(package["package"] or "text")}</b> <span class="dim">{e(package["sha"][:10])}</span></td>'
                   f'<td>{"<br>".join(e(c) for c in package.get("changes", [])) or e(", ".join(package["branches"]))}'
                   f'<br><span class="dim">{e(" ".join(package["tickets"]))}</span></td></tr>')
    if not found:
        out.append('<tr><td class="dim">no landing in this time</td></tr>')
    out.append("</table></section>")
    return "".join(out)


def page(board: dict, now: datetime.datetime, since: datetime.datetime | None = None, rows: int = 12,
         collected: datetime.datetime | None = None) -> str:
    found = status_board.blocks(board, now, since, rows)
    head, rest = found[0][1], found[1:]
    drawn = ("machines", "waits-on-you", "tickets", "tracks", "landing", "sessions", "landings")
    rest = [(title, said) for title, said in rest if not title.startswith(("waits on you", "tickets", "machines"))]
    out = ["<!DOCTYPE html>", '<html lang="en"><head><meta charset="utf-8">',
           '<meta name="viewport" content="width=device-width, initial-scale=1">',
           "<title>Indemma status</title>", f"<style>{STYLE}</style></head><body>",
           f"<header><h1>{e(head[0]) if head else 'Indemma status'}</h1><nav>"]
    out += [f'<a href="#{name}">{name}</a>' for name in drawn]
    out += [f'<a href="#{anchor(title)}">{e(title.split("(")[0].split(":")[0].strip())}</a>' for title, _ in rest]
    age = f"tickets and branches read {int((now - collected).total_seconds())} s ago; " if collected else ""
    out.append(f'</nav><span class="dim">{age}<span id="fresh">refreshes every {RELOAD_SECONDS} s</span></span> '
               '<button id="refresh" type="button">Refresh now</button></header>')
    out += [f'<p class="note">{e(line.strip())}</p>' for line in head[1:]]
    out += [machines(board, now), tiles(board, now), waits(board), tickets(board),
            f'<div class="split">{tracks(board, now)}{glass(board)}</div>', sessions(board, now), landings(board, now, rows)]
    for title, said in rest:
        kind = ' class="lost"' if title.startswith("lost") else ""
        out.append(f'<section id="{anchor(title)}"{kind}><h2>{e(title)}</h2><pre>{e(chr(10).join(said))}</pre></section>')
    out.append(f"<script>{SCRIPT % RELOAD_SECONDS}</script></body></html>")
    return "\n".join(out) + "\n"


class Source:
    def __init__(self, collect=status_board.collect, rows: int = 12, fresh: float = FRESH_SECONDS, live=None, quick: float = LIVE_SECONDS):
        self.collect, self.rows, self.fresh, self.live, self.quick = collect, rows, fresh, live, quick
        self.lock = threading.Lock()
        self.board: tuple[datetime.datetime, dict] | None = None
        self.made: tuple[datetime.datetime, str] | None = None

    def text(self, force: bool = False) -> str:
        with self.lock:
            now = status_store.now()
            if force or not self.board or (now - self.board[0]).total_seconds() >= self.fresh:
                self.board, self.made = (now, self.collect()), None
            if not self.made or (now - self.made[0]).total_seconds() >= self.quick:
                board = self.live(self.board[1]) if self.live else self.board[1]
                self.made = (now, page(board, now, now - datetime.timedelta(hours=SINCE_HOURS), self.rows, collected=self.board[0]))
            return self.made[1]


def handler(source: Source) -> type:
    class Page(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            path, _, query = self.path.partition("?")
            if path != "/":
                self.send_error(404)
                return
            body = source.text(force="now" in query.split("&")).encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    return Page


def server(source: Source, bind: str = BIND, port: int = PORT) -> http.server.ThreadingHTTPServer:
    return http.server.ThreadingHTTPServer((bind, port), handler(source))
