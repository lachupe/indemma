#!/usr/bin/env python3
"""PERF.1, the load test tour's results table (docs/perf/tour-results.md).

    tools/perf_tour.py extract RUN/godot.log RUN/tour.txt
    tools/perf_tour.py add RUN/tour.txt --commit=SHA --machine=HOST --mode=gpu --preset=laptop --caches=warm --table=PATH
    tools/perf_tour.py compare BEFORE_LABEL AFTER_LABEL [--machine=HOST] [--noise=PCT] [--table=PATH]

extract: the lines of KINDS from a run's godot.log into RUN/tour.txt, the one list of what the table reads.
add: one row per leg of the run's TOUR lines and its total, appended under the table's header (made where missing).
compare: the deciding numbers of two labels' total rows on one machine (the latest row of each), with the legs whose
sign agrees. The rule (decided by Fable, 2026-11-21): a move counts when a deciding number changes by more than
max(2 x noise, 5 %) and all legs but one agree in sign; between 1x and 2x noise run both sides again; under 1x it
does not matter. --noise: the run-to-run range in percent from the baseline's same-commit runs (default 5).
"""
from __future__ import annotations

import argparse
import datetime
import re
import sys
from pathlib import Path

COLUMNS = ["date", "commit", "label", "machine", "mode", "preset", "caches", "leg", "walk_fps", "stay_fps", "stay_median",
           "median", "p90", "worst", "over50", "over250", "step_median", "step_worst", "late_steps", "arrive_s",
           "settle_s", "gpu_ms", "draws", "prims", "kit_ms", "pipelines", "rss_mb", "swap_mb", "majflt",
           "main_cpu_s", "worker_cpu_s", "io_wait_s", "stamp", "owners",
           "held_median", "held_p99", "held_worst", "held_over15", "held_over33", "held_over100",
           "method", "scale_median", "scale_changes", "stay_changes", "display",
           "send_n", "send_median", "send_p95", "send_worst", "send_late", "show_n", "show_median", "show_p95",
           "show_worst", "heartbeat_gap_worst"]
# The renderer of the rows from before the method column: perf_tour.sh's default then.
OLD_METHOD = "mobile"
# The deciding numbers and which way is better: (column, lower is better).
DECIDING = [("stay_median", True), ("gpu_ms", True), ("walk_fps", False), ("step_median", True), ("late_steps", True),
            ("over50", True), ("arrive_s", True), ("rss_mb", True), ("swap_mb", True), ("held_p99", True),
            ("held_over100", True), ("held_over33", True)]
HEADER = """# The load test tour's results (PERF.1)

One row per leg and run, and its `total`; every PERF ticket adds its before and after runs (`tools/perf_tour.sh`), and
`tools/perf_tour.py compare BEFORE AFTER` reads them. Columns: see tools/perf_tour.gd. Frame times in ms; `stamp` is
the hottest CPU zone at the start and end in degrees, and AC power.

"""
TABLE = "docs/perf/tour-results.md"
KINDS = ("ENV", "START", "PRESET", "STAMP", "TOUR", "TOUR_LAND", "TOUR_WARM", "MODELS_LATE")


def parse_line(line: str) -> dict[str, str]:
    return dict(re.findall(r"(\w+)=(\S+)", line))


def stamp_words(lines: list[str]) -> str:
    temps, ac = [], "-"
    for line in lines:
        if line.startswith("STAMP "):
            fields = parse_line(line)
            temps.append(fields.get("temp_c", "?"))
            ac = fields.get("ac", ac)
    return "%s ac=%s" % (">".join(temps), ac)


RD_METHODS = ("forward_plus", "mobile")
UNMEASURED = "unmeasured: the compile counter never ran"


def warm_red(found: list[dict[str, str]], release: bool, counted: bool) -> tuple[list[str], list[str]]:
    red: list[str] = []
    said: list[str] = []
    if not any(int(fields.get("running", "0")) for fields in found):
        (red if counted else said).append(UNMEASURED)
    for fields in found:
        draw, surface_long, unheld = (int(fields.get(word, "0")) for word in ("draw", "surface_long", "unheld"))
        if draw:
            red.append("DRAW pipelines compiled in play: %d, the longest frame %s ms" % (draw, fields.get("draw_ms", "?")))
        if release and surface_long:
            red.append("SURFACE pipelines compiled after the warm-up in long frames: %d, the longest frame %s ms"
                       % (surface_long, fields.get("surface_ms", "?")))
        if release and unheld:
            red.append("kinds drawn but not held: %d" % unheld)
    return red, said


def extract(args: argparse.Namespace) -> int:
    kept = [line for line in Path(args.log).read_text(errors="replace").splitlines() if line.split(" ", 1)[0] in KINDS]
    Path(args.out).write_text("".join(line + "\n" for line in kept))
    return 0


def add(args: argparse.Namespace) -> int:
    lines = Path(args.run).read_text().splitlines()
    tours = [parse_line(line) for line in lines if line.startswith("TOUR ") and "leg=" in line and "rooms=" in line]
    if not tours:
        print("perf_tour.py: no TOUR lines in %s" % args.run, file=sys.stderr)
        return 1
    label = next(line.split()[1] for line in lines if line.startswith("TOUR "))
    late = sum(int(parse_line(line).get("read_after_play", "0")) for line in lines if line.startswith("MODELS_LATE "))
    if late:
        print("perf_tour.py: %s read %d model files after Play opened; the Loading step's list misses them (ADR 0404)"
              % (args.run, late), file=sys.stderr)
        return 1
    red, said = warm_red([parse_line(line) for line in lines if line.startswith("TOUR_WARM ")], args.caches == "warm",
                         args.mode == "gpu" and args.method in RD_METHODS)
    for line in said:
        print("perf_tour.py: %s %s" % (args.run, line), file=sys.stderr)
    for line in red:
        print("perf_tour.py: %s %s" % (args.run, line), file=sys.stderr)
    if red:
        return 1
    table = Path(args.table)
    table.parent.mkdir(parents=True, exist_ok=True)
    text = table.read_text() if table.exists() else ""
    head = "| " + " | ".join(COLUMNS) + " |\n|" + "---|" * len(COLUMNS) + "\n"
    if "| date |" not in text:
        text = HEADER + head
    else:
        # The header follows COLUMNS (a column added at the end leaves the older rows' last cells empty).
        text = re.sub(r"^\| date \|.*\n\|(?:---\|)+\n", lambda _: head, text, count=1, flags=re.M)
    known = {"date": datetime.date.today().isoformat(), "commit": args.commit, "label": label, "machine": args.machine,
             "mode": args.mode, "preset": args.preset, "caches": args.caches, "stamp": stamp_words(lines),
             "method": args.method, "display": args.display}
    for tour in tours:
        row = [known.get(column, tour.get(column, "")) for column in COLUMNS]
        text += "| " + " | ".join(row) + " |\n"
    table.write_text(text)
    print("perf_tour.py: %d rows to %s" % (len(tours), table))
    return 0


def method_of(row: dict[str, str]) -> str:
    """The renderer a row's run drew with (OLD_METHOD for a row from before the column)."""
    return row.get("method", "") or OLD_METHOD


def rows(table: Path) -> list[dict[str, str]]:
    found = []
    for line in table.read_text().splitlines():
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) <= len(COLUMNS) and cells[0][:2] == "20":
            found.append(dict(zip(COLUMNS, cells + [""] * (len(COLUMNS) - len(cells)))))
    return found


def compare(args: argparse.Namespace) -> int:
    every = [row for row in rows(Path(args.table)) if not args.machine or row["machine"] == args.machine]

    def latest(label: str) -> list[dict[str, str]]:
        mine = [row for row in every if row["label"] == label]
        if not mine:
            return []
        last_total = max(index for index, row in enumerate(mine) if row["leg"] == "total")
        start = last_total
        while start > 0 and mine[start - 1]["leg"] != "total" and mine[start - 1]["commit"] == mine[last_total]["commit"]:
            start -= 1
        return mine[start:last_total + 1]

    before, after = latest(args.before), latest(args.after)
    if not before or not after:
        print("perf_tour.py: no rows for %s or %s" % (args.before, args.after), file=sys.stderr)
        return 1
    if method_of(before[-1]) != method_of(after[-1]):
        print("perf_tour.py: %s drew with %s, %s with %s: two renderers are not compared" % (
            args.before, method_of(before[-1]), args.after, method_of(after[-1])), file=sys.stderr)
        return 1
    shown = (before[-1]["display"], after[-1]["display"])
    if shown[0] != shown[1]:
        print("perf_tour.py: %s ran under %s, %s under %s: two displays are not compared" % (
            args.before, shown[0] or "an unrecorded display", args.after, shown[1] or "an unrecorded display"),
            file=sys.stderr)
        return 1
    legs_before = {row["leg"]: row for row in before}
    threshold = max(2 * args.noise, 5.0)
    print("%s -> %s (%s); counts beyond %.0f %%, grey band %.0f-%.0f %%" % (args.before, args.after,
          before[-1]["machine"], threshold, args.noise, threshold))
    for column, lower_better in DECIDING:
        a, b = float(before[-1][column] or 0), float(after[-1][column] or 0)
        change = (b - a) / a * 100.0 if a else 0.0
        agree = sum(1 for row in after if row["leg"] != "total" and row["leg"] in legs_before
                    and (float(row[column] or 0) - float(legs_before[row["leg"]][column] or 0)) * (b - a) > 0)
        legs = sum(1 for row in after if row["leg"] != "total")
        better = (change < 0) == lower_better
        verdict = ("better" if better else "worse") if abs(change) > threshold and agree >= max(legs - 1, 1) else \
            "rerun" if abs(change) > args.noise else "no matter"
        print("  %-12s %10.2f -> %10.2f  %+6.1f %%  legs agree %d/%d  %s" % (column, a, b, change, agree, legs, verdict))
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    three = sub.add_parser("extract")
    three.add_argument("log")
    three.add_argument("out")
    one = sub.add_parser("add")
    one.add_argument("run")
    for name in ["commit", "machine", "mode", "preset", "caches", "method", "display"]:
        one.add_argument("--" + name, required=True)
    one.add_argument("--table", default=TABLE)
    two = sub.add_parser("compare")
    two.add_argument("before")
    two.add_argument("after")
    two.add_argument("--machine", default="")
    two.add_argument("--noise", type=float, default=5.0)
    two.add_argument("--table", default=TABLE)
    args = parser.parse_args()
    return {"add": add, "compare": compare, "extract": extract}[args.command](args)


if __name__ == "__main__":
    sys.exit(main())
