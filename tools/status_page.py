"""The status board as a page (FEAT.583, step 2): the blocks of tools/status_board.py in a browser, read-only.

    tools/status.py page [--port=N] [--bind=ADDRESS] [--rows=N]    serve it (default 127.0.0.1:8583)
    tools/status.py page --out=FILE                                 write it once
"""
import datetime
import html
import http.server
import json
import secrets
import threading

import status_accept
import status_board
import status_store

PORT = 8583
BIND = "127.0.0.1"
FRESH_SECONDS = 60
RELOAD_SECONDS = 15
LIVE_SECONDS = 5
STALL_MINUTES = 3
STAGES = status_board.COLUMNS[1:-1]
PHASES = {"in work": ("fixing", "gate"), "in a landing": ("package", "baking"), "landed, to verify": ("shots", "live"),
          "for the user's look": ("user",)}
FLIGHT_DAYS = 14
MAX_BODY = 20000
STYLE = """
:root { color-scheme: light dark; --plane: #f9f9f9; --surface: #ffffff; --ink: #191919; --ink2: #666666; --grid: #e7e7e7;
  --axis: #c2c2c2; --idle: #d4d4d4; --done: #0aac23; --warn: #dc3c3d; --caution: #f18a59; --bar: #257de0;
  --s0: #d97706; --s1: #2563eb; --s2: #9333ea; --s3: #0d9488; --k-other: #8a8a8a; }
@media (prefers-color-scheme: dark) { :root { --plane: #0b0b0b; --surface: #191919; --ink: #efefef; --ink2: #9c9c9c;
  --grid: #303030; --axis: #474747; --idle: #474747; --bar: #338ced;
  --s0: #f59e0b; --s1: #60a5fa; --s2: #c084fc; --s3: #2dd4bf; --k-other: #9c9c9c; } }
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
.unstarted { display: inline-block; width: 0.6rem; height: 0.6rem; border-radius: 2px; margin-right: 0.3rem; background: var(--idle); }
.bar { display: flex; gap: 2px; height: 1.1rem; }
.bar i { display: block; border-radius: 4px; min-width: 3px; }
.legend { display: flex; flex-wrap: wrap; gap: 0.3rem 1rem; font-size: 0.85rem; color: var(--ink2); margin-top: 0.5rem; }
.legend i { display: inline-block; width: 0.75rem; height: 0.75rem; border-radius: 3px; margin-right: 0.3rem; vertical-align: -1px; }
details > summary { cursor: pointer; list-style: none; }
details > summary::-webkit-details-marker { display: none; }
details > summary::before { content: "▸ "; color: var(--ink2); }
details[open] > summary::before { content: "▾ "; }
.lane { display: grid; grid-template-columns: minmax(10rem, 22rem) 1fr; gap: 0.6rem; align-items: center; padding: 0.15rem 0; font-size: 0.85rem; }
.lane .time { position: relative; height: 0.9rem; background: linear-gradient(var(--grid), var(--grid)) 0 50% / 100% 1px no-repeat; }
.lane .time i { position: absolute; top: 0; height: 100%; border-radius: 4px; min-width: 4px; }
.info { margin: 0.2rem 0 0.5rem 1rem; font-size: 0.85rem; color: var(--ink2); }
.info b { color: var(--ink); font-weight: 600; }
.glass { display: flex; flex-direction: column; gap: 4px; border: 2px solid var(--axis); border-top: none; border-radius: 0 0 14px 14px; padding: 6px; }
.glass div { border-radius: 6px; padding: 0.3rem 0.5rem; font-size: 0.82rem; border: 1px solid var(--grid); overflow-wrap: anywhere; }
.glass .bake { border-left: 5px solid var(--s0); } .glass .landing { border-left: 5px solid var(--s1); }
.glass .screenshots { border-left: 5px solid var(--s2); } .glass .tests { border-left: 5px solid var(--s3); }
.glass .other { border-left: 5px solid var(--k-other); } .glass .landed { opacity: 0.8; }
.glass .waiting { font-style: italic; }
.machines { display: grid; grid-template-columns: repeat(auto-fit, minmax(17rem, 1fr)); gap: 0.6rem; margin: 0.75rem 0; }
.machine { background: var(--surface); border: 1px solid var(--grid); border-radius: 8px; padding: 0.5rem 0.8rem; }
.meter { display: grid; grid-template-columns: 3rem 1fr 7.5rem; gap: 0.5rem; align-items: center; font-size: 0.82rem; margin: 0.2rem 0; }
.meter .track2 { height: 0.55rem; background: var(--grid); border-radius: 4px; overflow: hidden; }
.meter .track2 i { display: block; height: 100%; background: var(--bar); border-radius: 4px; }
.meter.warn .track2 i { background: var(--caution); }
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
@media (max-width: 40rem) { .track { grid-template-columns: 1fr; } .lane { grid-template-columns: 1fr; } .row { grid-template-columns: 4.5rem 3rem 1fr 3.5rem; } }
"""
SCRIPT = """
const key = "indemma-status-open";
const open = new Set(JSON.parse(sessionStorage.getItem(key) || "[]"));
const bind = () => {
  [...document.querySelectorAll("details")].forEach((d, i) => { d.open = open.has(i);
    d.addEventListener("toggle", () => { d.open ? open.add(i) : open.delete(i); sessionStorage.setItem(key, JSON.stringify([...open])); }); });
  document.getElementById("refresh").addEventListener("click", () => again(true));
};
let left = %d;
const again = async (full) => {
  left = %d;
  if (!full && window.typing && window.typing()) return;
  const reply = await fetch(full ? "/?now" : "/", { cache: "no-store" });
  if (!reply.ok) return;
  const fresh = new DOMParser().parseFromString(await reply.text(), "text/html");
  const x = window.scrollX, y = window.scrollY;
  document.body.replaceChildren(...[...fresh.body.childNodes].filter((n) => n.nodeName !== "SCRIPT"));
  bind();
  window.scrollTo(x, y);
};
bind();
setInterval(() => { left -= 1; const told = document.getElementById("fresh");
  if (told) told.textContent = "refreshes in " + Math.max(left, 0) + " s";
  if (left <= 0) again(false); }, 1000);
"""


def e(text) -> str:
    return html.escape(str(text))


def fill(column: str) -> str:
    for at, (phase, stages) in enumerate(PHASES.items()):
        if column == phase or column in stages:
            return f"var(--s{at})"
    return "var(--done)" if column == "closed" else "var(--idle)"


def tiles(board: dict, now: datetime.datetime) -> str:
    counted = status_board.counts(board["records"])
    total = {c: sum(row[c] for row in counted.values()) for c in status_board.COLUMNS}
    waits = sum(len(v) for v in status_board.waits_on_user(board["records"]).values())
    week = now.timestamp() - 7 * 86400
    landed = sum(len(p["branches"]) for p in board.get("landings", []) if p["at"] >= week)
    said = [(waits, "wait on you"), (total["fixing"] + total["gate"], "tickets in work"),
            (total["package"] + total["baking"], "in a landing"), (total["shots"] + total["live"], "landed, to verify"),
            (total["user"], "for your look"), (landed, "branches landed, 7 days")]
    return '<div class="tiles">' + "".join(f'<div class="tile"><b>{n}</b><span>{e(label)}</span></div>' for n, label in said) + "</div>"


def tickets(board: dict) -> str:
    counted = status_board.counts(board["records"])
    most = max((sum(row[c] for c in STAGES) for row in counted.values()), default=0) or 1
    out = ['<section id="tickets"><h2>Tickets by stage</h2>',
           '<p class="dim">In flight: only tickets with a pipeline stage. Not started: open, no stage yet.</p>',
           '<div class="row dim"><span></span><span class="n">not started</span><span>in flight</span><span class="n">closed</span></div>']
    for kind, row in counted.items():
        flying = sum(1 for r in board["records"] if r["kind"] == kind and status_board.in_flight(r))
        marks = "".join(f'<i style="flex:{sum(row[c] for c in stages)};background:{fill(phase)}" title="{e(status_board.KINDS[kind])}, '
                        f'{e(phase)}: {e(", ".join(f"{c} {row[c]}" for c in stages))}"></i>'
                        for phase, stages in PHASES.items() if sum(row[c] for c in stages))
        out.append(f'<div class="row"><span>{e(status_board.KINDS[kind])}</span><span class="n"><i class="unstarted"></i>{row["open"]}</span>'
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
        out.append(f'<div class="machine"><b>{e(one["machine"])}</b> {e(one.get("place") or "unknown")} <span class="dim">seen {e(status_board.span(minutes / 60))} ago; '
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
        inside = [f'<div class="busy-line"><b>{e(g["kind"])}</b> {e(g["folder"])} <span class="dim">{e(g["what"])} · {g["minutes"]} min · {g["gb"]} GB</span></div>'
                  for g in godots or []]
        inside += [f'<div class="busy-line"><b>job</b> {e(j["name"])} <span class="dim">{j["minutes"]} min · {e(j.get("what", ""))}</span></div>'
                   for j in one.get("jobs", [])]
        inside += [f'<div class="busy-line"><b>package</b> {e(one["package"])}</div>'] if one.get("package") else []
        inside += [f'<div class="busy-line"><b>queue</b> {e(line)}</div>' for line in one.get("queue", [])]
        inside += [f'<div class="busy-line"><b>worktree</b> {e(w["name"])} <span class="dim">{e(w.get("branch", "?"))} · {w["dirty"]} changed file(s)</span></div>'
                   for w in one.get("worktrees", []) if w.get("dirty")]
        out.append(f'<details><summary class="dim">{len(godots or [])} Godot(s), {len(one.get("jobs", []))} job(s), '
                   f'{len(one.get("queue", []))} queued{", a package" if one.get("package") else ""}</summary>{"".join(inside) or "nothing running"}</details>')
        out.append("</div>")
    if not board["machines"]:
        out.append('<div class="machine dim">no machine has written a snapshot yet</div>')
    out.append("</div>")
    return "".join(out)


def backlog_item(ticket: dict) -> str:
    return (f'<div class="busy-line"><span class="chip"><i style="background:{fill(ticket["column"])}"></i>{e(ticket["id"])}</span> '
            f'<b>{e(ticket.get("priority", "?"))}</b> {e(status_board.brief(ticket.get("title", "").removeprefix(ticket["id"]).lstrip(" —:"), 90))} '
            f'<span class="dim">· {e(ticket["column"])}</span></div>')


def sessions(board: dict, now: datetime.datetime) -> str:
    found = status_board.sessions_of(board)
    busy = sum(1 for one in found if one.get("status") == "busy")
    out = [f'<section id="sessions"><h2>Sessions: {len(found)} open, {busy} working</h2>',
           '<p class="dim">Topic from the session\'s hello, else the goals page\'s Who column; backlog: its open tickets '
           '(owner field, else the tracks whose Who names it), by priority then stage. Open one for the whole backlog.</p><div class="cards">']
    for one in sorted(found, key=lambda s: (s.get("status") != "busy", s["place"], s.get("name") or "")):
        items, shown = one["backlog"], status_board.BACKLOG_SHOWN
        last, note = one.get("last"), one.get("note")
        more = f'<div class="dim">+{len(items) - shown} more</div>' if len(items) > shown else ""
        whole = "".join(backlog_item(t) for t in items) or '<div class="dim">backlog unknown</div>'
        extra = ([f'last event: {e(last["kind"])} {e(last.get("branch") or "")} ({e(status_board.clock(last["at"]))})'] if last else []) + \
                ([f'note: {e(status_board.brief(note.get("text", ""), 200))}'] if note else []) + \
                [f'role: {e(one.get("role") or "unknown")}; folder {e(one.get("folder") or "unknown")}; backlog linked by {e(one["link"])}']
        out.append(f'<details class="card"><summary><span class="dot {e(one.get("status", ""))}"></span><b>{e(one.get("name") or one.get("id", "")[:8])}</b> '
                   f'<span class="dim">{e(one.get("status", "?"))} · {e(one["place"])} ({e(one["machine"])})</span>'
                   f'<div><b>topic</b> {e(one["topic"])}</div><div><b>now</b> {e(status_board.brief(one["current"], 100))}</div>'
                   f'<div><b>backlog</b> {len(items) if items else "unknown"}</div>{"".join(backlog_item(t) for t in items[:shown])}{more}</summary>'
                   f'<div class="info"><b>whole backlog</b>{whole}{"<br>".join(extra)}</div></details>')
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
    out.append('<div class="legend">' + "".join(f'<span><i style="background:{fill(c)}"></i>{e("not started" if c == "open" else c)}</span>' for c in ("open", *PHASES, "closed"))
               + "</div></section>")
    return "".join(out)


def glass(board: dict, now: datetime.datetime) -> str:
    found = status_board.queue(board, now)
    out = ['<section id="landing"><h2>Landings and queue</h2><p class="dim">Waiting with how long it waits, in progress with how long '
           f'it runs, the last {status_board.LANDED_SHOWN} landed.</p>']
    for part, css in (("waiting", "waiting"), ("in progress", "now"), ("landed", "landed")):
        out.append(f'<h3>{e(part)}: {len(found[part])}</h3><div class="glass">')
        out += [f'<div class="{css} {e(one["kind"])}"><b>{e(status_board.span(one["hours"]))}</b> {e(one["kind"])} · {e(one["session"])} · '
                f'{e(" ".join(one["tickets"]) or "no ticket")} <span class="dim">{e(one["about"])} · track {e(one["track"])} · '
                f'{e(one["what"])}</span></div>' for one in found[part]]
        if not found[part]:
            out.append('<div class="dim" style="border:none">none</div>')
        out.append("</div>")
    out.append("</section>")
    return "".join(out)


def waits(board: dict, live: bool = False) -> str:
    found = status_board.waits_on_user(board["records"])
    total = sum(len(v) for v in found.values())
    if "accept" in board:
        inside = status_accept.view(board["accept"], board["events"], live)
        return (f'<section id="waits-on-you"><h2>Waits on you: {total}</h2><p class="dim">Click a picture to enlarge it (arrow keys move, Esc closes). '
                f'Every click is an event the ticket\'s owner reads with tools/status.py answers.</p>{inside}</section>')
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
        changes = package.get("changes", [])
        out.append(f'<tr><td class="dim">{when}</td><td><b>{e(package["package"] or "text")}</b> <span class="dim">{e(package["sha"][:10])}</span></td>'
                   f'<td><details><summary>{e(changes[0] if changes else ", ".join(package["branches"]))}'
                   f'{f" <span class=dim>+{len(changes) - 1} more</span>" if len(changes) > 1 else ""}</summary>'
                   f'<div class="info">{"<br>".join(e(c) for c in changes[1:])}<br><b>branches</b> {e(", ".join(package["branches"]))}'
                   f'<br><b>tickets</b> {e(" ".join(package["tickets"]) or "none")}</div></details></td></tr>')
    if not found:
        out.append('<tr><td class="dim">no landing in this time</td></tr>')
    out.append("</table></section>")
    return "".join(out)


def page(board: dict, now: datetime.datetime, rows: int = 12, collected: datetime.datetime | None = None, token: str = "") -> str:
    head = status_board.lines(board, now, rows)[:1 + len(board["notes"])]
    drawn = ("machines", "waits-on-you", "tickets", "landing", "sessions", "tracks", "landings")
    out = ["<!DOCTYPE html>", '<html lang="en"><head><meta charset="utf-8">',
           '<meta name="viewport" content="width=device-width, initial-scale=1">',
           "<title>Indemma status</title>", f'<meta name="accept-token" content="{e(token)}">', f"<style>{STYLE}{status_accept.STYLE}</style></head><body>",
           f"<header><h1>{e(head[0])}</h1><nav>"]
    out += [f'<a href="#{name}">{name}</a>' for name in drawn]
    age = f"tickets and branches read {int((now - collected).total_seconds())} s ago; " if collected else ""
    out.append(f'</nav><span class="dim">{age}<span id="fresh">refreshes every {RELOAD_SECONDS} s</span></span> '
               '<button id="refresh" type="button">Refresh now</button></header>')
    out += [f'<p class="note">{e(line.strip())}</p>' for line in head[1:]]
    out += [machines(board, now), tiles(board, now), waits(board, bool(token)), tickets(board), glass(board, now), sessions(board, now), tracks(board, now),
            landings(board, now, rows)]
    out.append(f"<script>{SCRIPT % (RELOAD_SECONDS, RELOAD_SECONDS)}{status_accept.SCRIPT}</script></body></html>")
    return "\n".join(out) + "\n"


class Source:
    def __init__(self, collect=status_board.collect, rows: int = 12, fresh: float = FRESH_SECONDS, live=None, quick: float = LIVE_SECONDS,
                 act=None, pictures=None, writer=status_store.append):
        self.collect, self.rows, self.fresh, self.live, self.quick = collect, rows, fresh, live, quick
        self.act, self.pictures, self.writer, self.token = act, pictures, writer, secrets.token_urlsafe(24)
        self.extra: list[dict] = []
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
                board = {**board, "events": [*board.get("events", []), *self.extra]} if self.extra else board
                self.made = (now, page(board, now, self.rows, collected=self.board[0], token=self.token if self.act else ""))
            return self.made[1]

    def write(self, kind: str, fields: dict) -> dict | None:
        event = self.writer(kind, fields)
        if event:
            with self.lock:
                self.extra.append(event)
        return event

    def forget(self) -> None:
        with self.lock:
            self.made = None

    def accepted(self) -> dict:
        if not self.board:
            self.text()
        with self.lock:
            return (self.board[1] if self.board else {}).get("accept", {})


def handler(source: Source) -> type:
    class Page(http.server.BaseHTTPRequestHandler):
        def reply(self, code: int, body: bytes, kind: str = "text/html; charset=utf-8") -> None:
            self.send_response(code)
            self.send_header("Content-Type", kind)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            path, _, query = self.path.partition("?")
            if path.startswith("/pic/") and source.pictures:
                parts = path.split("/")
                name = status_accept.picture_name(source.accepted(), parts[2], parts[3]) if len(parts) == 4 else None
                found = source.pictures(name) if name else None
                if not found:
                    self.send_error(404)
                    return
                self.reply(200, found[0], found[1])
                return
            if path != "/":
                self.send_error(404)
                return
            self.reply(200, source.text(force="now" in query.split("&")).encode())

        def do_POST(self):
            origin, host, port = self.headers.get("Origin"), self.headers.get("Host", ""), self.server.server_address[1]
            hosts = {f"{self.server.server_address[0]}:{port}", f"127.0.0.1:{port}", f"localhost:{port}"}
            size = int(self.headers.get("Content-Length") or 0)
            if (self.path != "/act" or not source.act or host not in hosts or (origin and origin != f"http://{host}")
                    or self.headers.get("Content-Type", "").split(";")[0] != "application/json" or not 0 < size <= MAX_BODY):
                self.send_error(403)
                return
            try:
                data = json.loads(self.rfile.read(size))
            except ValueError:
                self.send_error(400)
                return
            if not isinstance(data, dict) or not secrets.compare_digest(str(data.get("token", "")), source.token):
                self.send_error(403)
                return
            code, said = source.act(data, source.accepted(), source.write)
            source.forget()
            self.reply(code, said.encode(), "text/plain; charset=utf-8")

        def log_message(self, *args):
            pass

    return Page


def server(source: Source, bind: str = BIND, port: int = PORT) -> http.server.ThreadingHTTPServer:
    served = http.server.ThreadingHTTPServer((bind, port), handler(source))
    return served
