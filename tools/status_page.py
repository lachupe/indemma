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
body { font: 15px/1.45 system-ui, sans-serif; margin: 0 auto; max-width: 72rem; padding: 0.75rem; background: var(--plane); color: var(--ink); }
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
@media (max-width: 40rem) { .track { grid-template-columns: 1fr; } .row { grid-template-columns: 4.5rem 3rem 1fr 3.5rem; } }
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


def tracks(board: dict) -> str:
    found = status_board.tracks(board.get("goals", ""), board["records"])
    out = ['<section id="tracks"><h2>Tracks and topics</h2>']
    if not found:
        out.append('<p class="dim">The goals page names no track.</p>')
    for track in found:
        said = track["tickets"]
        order = ["closed", *reversed(STAGES), "open", "unknown"]
        groups = [(c, sum(1 for t in said if t["column"] == c)) for c in order]
        marks = "".join(f'<i style="flex:{n};background:{fill(c)}" title="{c}: {n}"></i>' for c, n in groups if n)
        closed = sum(1 for t in said if t["column"] == "closed")
        chips = "".join(f'<span class="chip" title="{e(t["title"] or t["id"])}: {e(t["column"])}"><i style="background:{fill(t["column"])}"></i>'
                        f'{e(t["id"])} {e(t["column"])}</span>' for t in said)
        bar = f'<div class="bar">{marks}</div><span class="dim">{closed} of {len(said)} closed</span>' if said else '<span class="dim">no ticket named</span>'
        out.append(f'<div class="track {track["level"]}"><span>{e(track["name"])}</span><span class="dim" style="font-weight:400">{e(track["who"][:60])}</span>'
                   f'<div><div style="display:grid;grid-template-columns:1fr 7rem;gap:0.6rem;align-items:center">{bar}</div>'
                   f'<div class="chips">{chips}</div></div></div>')
    out.append('<div class="legend">' + "".join(f'<span><i style="background:{fill(c)}"></i>{e(c)}</span>' for c in ("open", *PHASES, "closed"))
               + "</div></section>")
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
    out.append("<h3>The last packages</h3><table>")
    for package in reversed(found[-rows:]):
        when = datetime.datetime.fromtimestamp(package["at"]).astimezone().strftime("%m-%d %H:%M")
        out.append(f'<tr><td class="dim">{when}</td><td><b>{e(package["package"])}</b> <span class="dim">{e(package["sha"][:10])}</span></td>'
                   f'<td>{e(", ".join(package["branches"]))}</td><td>{e(" ".join(package["tickets"]))}</td></tr>')
    if not found:
        out.append('<tr><td class="dim">no landing in this time</td></tr>')
    out.append("</table></section>")
    return "".join(out)


def page(board: dict, now: datetime.datetime, since: datetime.datetime | None = None, rows: int = 12) -> str:
    found = status_board.blocks(board, now, since, rows)
    head, rest = found[0][1], found[1:]
    drawn = ("tickets", "tracks", "landings")
    out = ["<!DOCTYPE html>", '<html lang="en"><head><meta charset="utf-8">',
           '<meta name="viewport" content="width=device-width, initial-scale=1">',
           f'<meta http-equiv="refresh" content="{FRESH_SECONDS}">', "<title>Indemma status</title>", f"<style>{STYLE}</style></head><body>",
           f"<header><h1>{e(head[0]) if head else 'Indemma status'}</h1><nav>"]
    out += [f'<a href="#{name}">{name}</a>' for name in drawn]
    out += [f'<a href="#{anchor(title)}">{e(title.split("(")[0].split(":")[0].strip())}</a>' for title, _ in rest]
    out.append("</nav></header>")
    out += [f'<p class="note">{e(line.strip())}</p>' for line in head[1:]]
    out += [tiles(board, now), tickets(board), tracks(board), landings(board, now, rows)]
    for title, said in rest:
        kind = ' class="lost"' if title.startswith("lost") else ""
        out.append(f'<section id="{anchor(title)}"{kind}><h2>{e(title)}</h2><pre>{e(chr(10).join(said))}</pre></section>')
    out.append("</body></html>")
    return "\n".join(out) + "\n"


class Source:
    def __init__(self, collect=status_board.collect, rows: int = 12, fresh: float = FRESH_SECONDS):
        self.collect, self.rows, self.fresh = collect, rows, fresh
        self.lock = threading.Lock()
        self.made: tuple[datetime.datetime, str] | None = None

    def text(self) -> str:
        with self.lock:
            now = status_store.now()
            if not self.made or (now - self.made[0]).total_seconds() >= self.fresh:
                self.made = (now, page(self.collect(), now, now - datetime.timedelta(hours=SINCE_HOURS), self.rows))
            return self.made[1]


def handler(source: Source) -> type:
    class Page(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path.split("?")[0] != "/":
                self.send_error(404)
                return
            body = source.text().encode()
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
