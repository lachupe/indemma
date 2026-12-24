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


def pieces(seg: dict, row: dict, now) -> list[tuple]:
    first, last = status_timeline.spans(seg, now)
    if seg["step"] != status_timeline.BUILD or not row["commits_known"] or last <= first:
        return [(first, last, False)]
    found, at = [], first
    while at < last:
        edge = min(last, datetime.datetime.combine(at.date() + datetime.timedelta(days=1), datetime.time(), at.tzinfo))
        found.append((at, edge, status_timeline.quiet(row, at.date())))
        at = edge
    return found


def segment(seg: dict, row: dict, start, end, now) -> str:
    return "".join(piece(seg, first, last, quiet, start, end, now) for first, last, quiet in pieces(seg, row, now))


def piece(seg: dict, first, last, quiet, start, end, now) -> str:
    stub = seg["end"] is None and not seg["open"]
    if last < start or first > end:
        return ""
    left = max(0.0, percent(first, start, end))
    right = min(100.0, percent(last, start, end))
    if first <= now:
        right = min(right, percent(now, start, end))
        left = max(0.0, min(left, right - MIN_WIDTH))
    width = max(MIN_WIDTH, right - left)
    classes = (f'tl-seg tl-{KEYS[seg["step"]]}' + (" tl-day" if seg["precision"] == "day" else "") + (" tl-stub" if stub else "")
               + (" tl-live" if seg["open"] else "") + (" tl-quiet" if quiet else ""))
    label = status_timeline.hover(seg, now) + (f" · no commit or event on {first:%d %b}" if quiet else "")
    return (f'<span class="{classes}" role="img" aria-label="{e(label)}" title="{e(label)}" '
            f'style="left:{left:.3f}%;width:{width:.3f}%">{e(seg["step"])}</span>')


def waiting(wait: dict | None, start, end, now) -> str:
    if not wait or not wait["since"]:
        return ""
    until = wait.get("until") or now
    left = max(0.0, percent(wait["since"], start, end))
    right = min(100.0, percent(until, start, end))
    if right <= left or until < start:
        return ""
    label = f'Waiting for {wait["reason"]} since {wait["since"]:%d %b %H:%M} UTC' + (f' until {until:%d %b %H:%M}' if wait.get("until") else "") + f' · {wait["evidence"]}'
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
    marks = ("".join(segment(seg, row, start, end, now) for seg in row["segments"])
             + "".join(waiting(wait, start, end, now) for wait in [*row["waits_past"], row["waiting"]]))
    return (f'<div class="tl-row"><div class="tl-name"><span class="tl-title" title="{e(row["title"])}">{e(row["title"])}</span> <small class="tl-id">{e(row["id"])}</small></div>'
            f'<div class="tl-track" style="--days:{days + AHEAD + 1};--now:{percent(now, start, end):.3f}%">{marks}</div>'
            f'<div class="tl-state">{state(row)}</div></div>')


def axis(start, end, now) -> str:
    days = round((end - start).days)
    every = 1 if days <= 7 else 2
    ticks = "".join(f'<small class="{"tl-today" if (start + datetime.timedelta(days=n)).date() == now.date() else ""}" style="left:{100 * n / days:.3f}%">'
                    f'{start + datetime.timedelta(days=n):%a %d}</small>' for n in range(0, days, every))
    return f'<div class="tl-row tl-axis"><div></div><div class="tl-ticks">{ticks}</div><div></div></div>'


def view(rows: list[dict], now: datetime.datetime, days: int, prefix: str = "timeline") -> str:
    start, end = status_timeline.window(now, days, AHEAD)
    moving, still, landed = status_timeline.shown(rows, now, days)
    out = [axis(start, end, now)]
    out += [line(row, start, end, now, days) for row in moving[:VISIBLE]]
    if len(moving) > VISIBLE:
        out.append(f'<details class="tl-fold" id="{prefix}-{days}-more"><summary>{len(moving) - VISIBLE} more that moved</summary>'
                   + "".join(line(row, start, end, now, days) for row in moving[VISIBLE:]) + "</details>")
    if not moving:
        out.append('<p class="dim">No open ticket moved in this window.</p>')
    if still:
        out.append(f'<details class="tl-fold" id="{prefix}-{days}-still"><summary>No movement in this window · {len(still)} open tickets</summary>'
                   + "".join(line(row, start, end, now, days) for row in still) + "</details>")
    if landed:
        out.append(f'<details class="tl-fold" id="{prefix}-{days}-landed"><summary>Landed in this window · {len(landed)}</summary>'
                   + "".join(line(row, start, end, now, days) for row in landed) + "</details>")
    return "".join(out)


def section(prefix: str, rows: list[dict], now: datetime.datetime, extra: dict | None = None) -> str:
    legend = "".join(f'<span class="tl-key"><i class="tl-seg tl-{KEYS[step]}"></i>{e(step)}</span>' for step in STEPS if step != status_timeline.LOOK)
    legend += '<span class="tl-key"><i class="tl-seg tl-build tl-quiet"></i>Build, no commit that day</span><span class="tl-key"><i class="tl-wait"></i>Waiting</span><span class="tl-key"><b class="tl-gap">?</b>A time no record gives</span>'
    switches = "".join(f'<input type="radio" class="tl-radio tl-pick-{days}" name="{prefix}-window" id="{prefix}-window-{days}"{" checked" if n == 0 else ""}>'
                       f'<label for="{prefix}-window-{days}">{label}</label>' for n, (days, label) in enumerate(WINDOWS))
    views = "".join(f'<div class="tl-view tl-view-{days}">{view(rows, now, days, prefix)}</div>' for days, _ in WINDOWS)
    return (f'<div class="tl" id="{prefix}-timeline"><h3>Timeline</h3>'
            '<p class="dim">One row per open ticket that moved in the window, closest to landing first, the most recent first within a step. A coloured bar is a step the ticket went through; '
            'a striped bar is time spent waiting. Where a time is not recorded the row stays empty and carries a ?. '
            'Hover a bar for its times and what they come from. The red line is now (UTC).</p>'
            f'<div class="tl-legend">{legend}</div><div class="tl-switch">{switches}</div>{views}'
            + (f'<p class="dim">{e(status_timeline.unclaimed(extra))}</p>' if status_timeline.unclaimed(extra) else "") + '</div>')
