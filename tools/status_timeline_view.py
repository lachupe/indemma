"""The timeline section of a topic's page (FEAT.771): the rows of tools/status_timeline.py as bars, with no script."""
import datetime

import status_timeline
from status_overview import e
from status_timeline import STEPS, KEYS

WINDOWS = ((3, "Last 3 days"), (14, "Last 2 weeks"))
AHEAD = 2
VISIBLE = 12
MIN_WIDTH = 0.45


def percent(at: datetime.datetime, start: datetime.datetime, end: datetime.datetime) -> float:
    return 100 * (at - start).total_seconds() / (end - start).total_seconds()


def segment(seg: dict, start, end, now) -> str:
    first, last = status_timeline.spans(seg, now)
    stub = seg["end"] is None and not seg["open"]
    if last < start or first > end:
        return ""
    left = max(0.0, percent(first, start, end))
    right = min(100.0, percent(last, start, end))
    width = max(MIN_WIDTH, right - left)
    classes = f'tl-seg tl-{KEYS[seg["step"]]}' + (" tl-day" if seg["precision"] == "day" else "") + (" tl-stub" if stub else "") + (" tl-live" if seg["open"] else "")
    label = status_timeline.hover(seg, now)
    return (f'<span class="{classes}" role="img" aria-label="{e(label)}" title="{e(label)}" '
            f'style="left:{left:.3f}%;width:{width:.3f}%">{e(seg["step"])}</span>')


def waiting(row: dict, start, end, now) -> str:
    wait = row["waiting"]
    if not wait or not wait["since"]:
        return ""
    left = max(0.0, percent(wait["since"], start, end))
    right = min(100.0, percent(now, start, end))
    if right <= left:
        return ""
    label = f'Waiting for {wait["reason"]} since {wait["since"]:%d %b %H:%M} UTC · {wait["evidence"]}'
    return (f'<span class="tl-wait tl-wait-{wait["kind"]}" role="img" aria-label="{e(label)}" title="{e(label)}" '
            f'style="left:{left:.3f}%;width:{right - left:.3f}%"></span>')


def state(row: dict) -> str:
    parts = [f'<b>{e(row["step"] or "no step known")}</b>' if not row["final"] else "<b>Done</b>"]
    if row["waiting"]:
        parts.append(f'<span class="tl-waits" title="{e(row["waiting"]["evidence"])}">waits for {e(row["waiting"]["reason"])}</span>')
    if row["rounds"] > 1:
        parts.append(f'round {row["rounds"]}')
    if row["unknown"]:
        notes = "; ".join(row["unknown"])
        parts.append(f'<span class="tl-gap" tabindex="0" role="img" aria-label="Not known: {e(notes)}" title="Not known: {e(notes)}">?</span>')
    return " · ".join(parts)


def line(row: dict, start, end, now, days: int) -> str:
    marks = "".join(segment(seg, start, end, now) for seg in row["segments"]) + waiting(row, start, end, now)
    return (f'<div class="tl-row"><div class="tl-name"><span class="tl-title" title="{e(row["title"])}">{e(row["title"])}</span> <small class="tl-id">{e(row["id"])}</small></div>'
            f'<div class="tl-track" style="--days:{days + AHEAD + 1};--now:{percent(now, start, end):.3f}%">{marks}</div>'
            f'<div class="tl-state">{state(row)}</div></div>')


def axis(start, end, now) -> str:
    days = round((end - start).days)
    every = 1 if days <= 7 else 2
    ticks = "".join(f'<small class="{"tl-today" if (start + datetime.timedelta(days=n)).date() == now.date() else ""}" style="left:{100 * n / days:.3f}%">'
                    f'{start + datetime.timedelta(days=n):%a %d}</small>' for n in range(0, days, every))
    return f'<div class="tl-row tl-axis"><div></div><div class="tl-ticks">{ticks}</div><div></div></div>'


def view(rows: list[dict], now: datetime.datetime, days: int) -> str:
    start, end = status_timeline.window(now, days, AHEAD)
    open_rows, landed = status_timeline.shown(rows, now, days)
    out = [axis(start, end, now)]
    out += [line(row, start, end, now, days) for row in open_rows[:VISIBLE]]
    if len(open_rows) > VISIBLE:
        out.append(f'<details class="tl-fold"><summary>{len(open_rows) - VISIBLE} more open tickets</summary>'
                   + "".join(line(row, start, end, now, days) for row in open_rows[VISIBLE:]) + "</details>")
    if not open_rows:
        out.append('<p class="dim">No open tickets.</p>')
    if landed:
        out.append(f'<details class="tl-fold"><summary>Landed in this window · {len(landed)}</summary>'
                   + "".join(line(row, start, end, now, days) for row in landed) + "</details>")
    return "".join(out)


def section(prefix: str, rows: list[dict], now: datetime.datetime) -> str:
    legend = "".join(f'<span class="tl-key"><i class="tl-seg tl-{KEYS[step]}"></i>{e(step)}</span>' for step in STEPS if step != status_timeline.LOOK)
    legend += '<span class="tl-key"><i class="tl-wait"></i>Waiting</span><span class="tl-key"><b class="tl-gap">?</b>A time no record gives</span>'
    switches = "".join(f'<input type="radio" class="tl-radio tl-pick-{days}" name="{prefix}-window" id="{prefix}-window-{days}"{" checked" if n == 0 else ""}>'
                       f'<label for="{prefix}-window-{days}">{label}</label>' for n, (days, label) in enumerate(WINDOWS))
    views = "".join(f'<div class="tl-view tl-view-{days}">{view(rows, now, days)}</div>' for days, _ in WINDOWS)
    return (f'<div class="tl" id="{prefix}-timeline"><h3>Timeline</h3>'
            '<p class="dim">One row per open ticket, closest to landing first. A coloured bar is a step the ticket went through; '
            'a striped bar is time spent waiting. Where a time is not recorded the row stays empty and carries a ?. '
            'Hover a bar for its times and what they come from. The red line is now (UTC).</p>'
            f'<div class="tl-legend">{legend}</div><div class="tl-switch">{switches}</div>{views}</div>')
