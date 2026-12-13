"""Counting checks in two bands, rule checks hard (FEAT.358; the user, 2026-11-25: "counting verify checks get a warn band + fail
band (faces, pit counts, found flags, registry kinds); hand statements, map match, keys/staleness stay hard").

One table, data/count_bands.json, read by the release verify (bake/tools/verify.py), the package's found step (tools/land_package.sh, through
this module's command line, run as `python3 -m bake.shared.count_bands` from the project), the props bake (tools/props_bake.py) and its registry test:
- `rule`: the checks where each listed item is a defect by itself, so any map must satisfy them (an unsaid pit, a hand statement not
  held, a file that does not match its record, a door off its floor): they fail on the first item. {name: why}.
- `counting`: the checks that hold a total against the last landed value or a stated limit. {name: {base, basis, side, warn, fail, why}}:
  `side` "most" (the count should stay at or under `base`) or "least" (at or over it); the count's distance past `base` on the wrong
  side is held against `warn` (up to it: ok, quiet) and `fail` (up to it: a "warn:" line that does not fail; past it: FAIL; null:
  never fails, report only). A slack is a number of items or "N%" of `base`. `basis` says what `base` is: "landed" (the value of the
  last landed bake) or "limit" (a stated limit).
A changed row is judged on today's shipped world before a package's bake (bake/tools/band_dry_run.py: a base set past today's count warns,
unless the row says `lowers`: why the package's code moves the count).
Every verify check is declared in one of the two (tests/test_count_bands.py), so a new check has to choose. A band widens, and a
base on the wrong side moves, only by the user's word (AGENTS.md: a ratchet or limit never rises to land a package).
"""
from __future__ import annotations

import argparse
import json
import os
import sys

from bake.shared.common import PROJECT

TABLE = os.path.join(PROJECT, "data", "count_bands.json")
VERDICTS = ("ok", "warn", "fail")
LEAD = {"ok": "ok:   ", "warn": "warn: ", "fail": "FAIL: "}     # the verify's line heads

_loaded = {}


def load(path=TABLE):
    """The table ({"rule": {...}, "counting": {...}}), read once per path."""
    if path not in _loaded:
        with open(path, encoding="utf-8") as handle:
            _loaded[path] = json.load(handle)
    return _loaded[path]


def slack(value, base):
    """A band's width in items: a number as it is, "N%" as N percent of `base`; None (no band) stays None."""
    if value is None:
        return None
    if isinstance(value, str):
        if not value.endswith("%"):
            raise ValueError("a band is a number or 'N%%': %r" % value)
        return abs(float(base)) * float(value[:-1]) / 100.0
    return float(value)


def judge(row, value):
    """"ok", "warn" or "fail" of a count against its row. Pure."""
    base = float(row["base"])
    over = (value - base) if row.get("side", "most") == "most" else (base - value)
    if over <= slack(row.get("warn", 0), base):
        return "ok"
    fail = slack(row.get("fail"), base)
    if fail is None or over <= fail:
        return "warn"
    return "fail"


def edges(row):
    """(warn past, fail past or None) as counts, for the line."""
    base = float(row["base"])
    sign = 1 if row.get("side", "most") == "most" else -1
    warn, fail = slack(row.get("warn", 0), base), slack(row.get("fail"), base)
    return base + sign * warn, None if fail is None else base + sign * fail


def band_text(row):
    """The band in words: "(at most 10 limit; warn past 10, fail past 20)"; report only where it never fails."""
    warn_at, fail_at = edges(row)
    word = "at most" if row.get("side", "most") == "most" else "at least"
    fmt = lambda v: ("%d" % v) if float(v).is_integer() else ("%.1f" % v)
    return "(%s %s, %s; warn past %s, %s)" % (word, fmt(row["base"]), row.get("basis", "limit"), fmt(warn_at),
                                              "report only, never fails" if fail_at is None else "fail past " + fmt(fail_at))


def row_of(name, table=None):
    """A counting row by name; KeyError names the table when it has none."""
    rows = (table or load())["counting"]
    if name not in rows:
        raise KeyError("%s is no counting row of %s" % (name, TABLE))
    return rows[name]


def check(name, value, message, table=None):
    """(verdict, line) of a counting check: the line starts with its head (ok/warn/FAIL) and ends with the band."""
    row = row_of(name, table)
    verdict = judge(row, value)
    return verdict, "%s%s %s" % (LEAD[verdict], message, band_text(row))


def main(argv=None):
    parser = argparse.ArgumentParser(description="a counting check from data/count_bands.json: prints its line, exits 1 past the fail band")
    parser.add_argument("verb", choices=("judge",))
    parser.add_argument("name")
    parser.add_argument("value", type=float)
    parser.add_argument("--what", default=None, help="the line's words (default: the name and the count)")
    args = parser.parse_args(argv)
    value = int(args.value) if args.value.is_integer() else args.value
    verdict, line = check(args.name, value, args.what or "%s: %s" % (args.name, value))
    print(line)
    return 1 if verdict == "fail" else 0


if __name__ == "__main__":
    sys.exit(main())
