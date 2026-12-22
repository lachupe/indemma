#!/usr/bin/env python3
"""Is DeepSeek at its peak price now? Run before a dsh run (skill indemma-deepseek).

    tools/deepseek_price.py             exit 0 off-peak, 3 peak, 4 the skill's tables are out of date
    tools/deepseek_price.py --peak-ok   the caller chose to pay the peak price: exit 0 in a peak too

Hours and prices come from the tables in the skill. Once a day (UTC) they are compared with the official page.
"""
import argparse
import datetime as dt
import html
import os
import re
import sys
import urllib.request
from pathlib import Path
from typing import NamedTuple

SKILL = Path(__file__).resolve().parent.parent / "skills/session/indemma-deepseek/SKILL.md"
PAGE = "https://api-docs.deepseek.com/quick_start/pricing"
OK, PEAK, STALE = 0, 3, 4
UTC = dt.timezone.utc


class Window(NamedTuple):
    start: dt.time
    end: dt.time


class Table(NamedTuple):
    windows: tuple[Window, ...]
    prices: tuple[float, ...]


def clock(text: str) -> dt.time:
    return dt.time.fromisoformat(text.strip())


def read_skill(text: str) -> Table:
    windows = tuple(Window(clock(a), clock(b)) for a, b in re.findall(r"^\| Mon-Fri \| (\S+) \| (\S+) \|$", text, re.M))
    prices: list[float] = []
    for row in re.findall(r"^\| (?:input|output)[^|]*\|(.*)\|$", text, re.M):
        flash_off, flash_peak, pro_off, pro_peak = (float(cell) for cell in row.split("|"))
        prices += [flash_off, pro_off, flash_peak, pro_peak]
    if not windows or len(prices) != 12:
        raise ValueError(f"{SKILL.name}: peak hours or prices table not readable")
    return Table(windows, tuple(prices))


def read_page(page: str) -> Table:
    text = " ".join(html.unescape(re.sub(r"<[^>]+>", " ", page)).split())
    hours = re.search(r"Peak hours are (.+?) UTC, Monday through Friday", text)
    block = re.search(r"1M INPUT TOKENS(.+?)Concurrency Limit", text)
    if hours is None or block is None:
        raise ValueError("the page's wording or price table changed")
    windows = tuple(Window(clock(a), clock(b)) for a, b in re.findall(r"(\d\d:\d\d) - (\d\d:\d\d)", hours[1]))
    return Table(windows, tuple(float(price) for price in re.findall(r"\$\s*([\d.]+)", block[1])))


def fetch() -> str:
    request = urllib.request.Request(PAGE, headers={"User-Agent": "price-check"})
    with urllib.request.urlopen(request, timeout=20) as answer:
        return answer.read().decode()


def peak_end(table: Table, now: dt.datetime) -> dt.datetime | None:
    if now.weekday() >= 5:
        return None
    for window in table.windows:
        if window.start <= now.time() < window.end:
            return dt.datetime.combine(now.date(), window.end, UTC)
    return None


def next_peak(table: Table, now: dt.datetime) -> dt.datetime:
    starts = (dt.datetime.combine(now.date() + dt.timedelta(days), window.start, UTC)
              for days in range(8) for window in table.windows)
    return min(start for start in starts if start > now and start.weekday() < 5)


def check_page(table: Table, now: dt.datetime, stamp: Path) -> str | None:
    today = now.date().isoformat()
    if stamp.is_file() and stamp.read_text() == today:
        return None
    try:
        official = read_page(fetch())
    except OSError as error:
        print(f"price page not reached ({error}); using the skill's tables", file=sys.stderr)
        return None
    except ValueError as error:
        return f"cannot compare: {error}"
    if official != table:
        return f"page says {official}, skill says {table}"
    stamp.parent.mkdir(parents=True, exist_ok=True)
    stamp.write_text(today)
    return None


def local(moment: dt.datetime) -> str:
    return moment.astimezone().strftime("%a %H:%M %Z")


def verdict(table: Table, now: dt.datetime, peak_ok: bool) -> tuple[int, str]:
    end = peak_end(table, now)
    if end is None:
        start = next_peak(table, now)
        left = int((start - now).total_seconds() // 60)
        return OK, f"DeepSeek off-peak; peak starts {local(start)}, in {left // 60}h{left % 60:02d}m"
    if peak_ok:
        return OK, f"DeepSeek PEAK price until {local(end)}; running anyway (--peak-ok)"
    return PEAK, (f"DeepSeek is costly now: peak price (twice) until {local(end)}.\n"
                  "Ask the caller first and propose: 1. a Claude Sonnet worker now; "
                  f"2. DeepSeek after {local(end)}; 3. DeepSeek now with --peak-ok.")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--peak-ok", action="store_true", help="the caller chose to pay the peak price")
    args = parser.parse_args(argv)
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    table = read_skill(SKILL.read_text())
    now = dt.datetime.now(UTC)
    stale = check_page(table, now, cache / "indemma" / "deepseek_price_checked")
    if stale is not None:
        print(f"DeepSeek tables out of date: {stale}\nCorrect {SKILL} from {PAGE}")
        return STALE
    code, message = verdict(table, now, args.peak_ok)
    print(message)
    return code


if __name__ == "__main__":
    sys.exit(main())
