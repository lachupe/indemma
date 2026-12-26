#!/usr/bin/env python3
"""A raw tour log's pipeline requests by phase of the start (PERF.227): exit 0 complete evidence, 1 partial.

    python3 tools/perf_tour_shaders.py RUN/godot.log
"""
from __future__ import annotations

import argparse
import re
import sys
from itertools import pairwise
from pathlib import Path

from perf_tour import PLAY_COMPILE, SOURCES, parse_line

PHASES = ("before_view", "early_view", "tail", "settled_tour", "unknown")
HEADER = "Godot Engine v"
NUMBER = re.compile(r"\d+")
SHOWN = re.compile(r" shown=(\d+) of (\d+) ")


def words(line: str) -> dict[str, str]:
    return parse_line(line.partition(" kinds=")[0])


def number(fields: dict[str, str], word: str) -> int | None:
    found = NUMBER.fullmatch(fields.get(word, ""))
    return int(found.group()) if found else None


def phase_of(at: int, view: int | None, tail: int | None, start: int | None, tail_lost: bool) -> str:
    if view is None:
        return "unknown"
    if at < view:
        return "before_view"
    if start is not None and at > start:
        return "settled_tour"
    if tail is not None and at > tail:
        return "tail" if start is not None else "unknown"
    if tail_lost or (start is None and tail is None):
        return "unknown"
    return "early_view"


class Trace:
    def __init__(self, text: str) -> None:
        self.gaps: list[str] = []
        self.lines = text.splitlines()
        if text and not text.endswith("\n"):
            self.gaps.append("truncated: the last line is cut")
        self.shader = [(at, words(line)) for at, line in enumerate(self.lines) if line.startswith("SHADER phase=")]
        self.view = self.boundary("view_shown", "SHADER phase=view_shown ", True)
        self.tail = self.boundary("tail", "SHADER phase=tail ", False)
        self.start = self.boundary("START", "START ", True)
        self.warm = self.boundary("TOUR_WARM", "TOUR_WARM ", True)
        self.rows: list[dict] = []
        self.tail_end = self.boundary("pass_end pass=tail", "SHADER phase=pass_end ", False, " pass=tail ")
        self.tail_lost = False
        self.check_tail()
        self.ordered = self.check_order()
        self.check_run()
        self.read_rows()

    def boundary(self, name: str, prefix: str, needed: bool, holding: str = "") -> int | None:
        found = [at for at, line in enumerate(self.lines) if line.startswith(prefix) and holding in line + " "]
        if len(found) > 1:
            self.gaps.append("multi-run or repeated: %d %s lines" % (len(found), name))
        if needed and not found:
            self.gaps.append("missing: no %s line" % name)
        return found[0] if found else None

    def check_tail(self) -> None:
        ran = self.tail_end is not None
        if self.view is not None:
            line = self.lines[self.view] + " "
            shown = SHOWN.search(line)
            if shown is None:
                self.gaps.append("malformed: view_shown does not say how many kinds it showed")
            else:
                skipped = sum(number(fields, "skipped") or 0 for _, fields in self.shader
                              if fields.get("phase") == "pass_end" and fields.get("pass") == "start")
                ran = ran or words(line).get("warm_start") == "true" or int(shown[1]) + skipped < int(shown[2])
        self.tail_lost = ran and self.tail is None
        if self.tail_lost:
            self.gaps.append("missing: no tail line, though the log shows that a tail ran")
        if self.tail is not None and self.tail_end is None:
            self.gaps.append("missing: no pass_end pass=tail line, though a tail started")

    def check_order(self) -> bool:
        seen = [(name, at) for name, at in (("view_shown", self.view), ("tail", self.tail), ("pass_end pass=tail", self.tail_end),
                                            ("START", self.start), ("TOUR_WARM", self.warm)) if at is not None]
        wrong = ["%s comes after %s" % (first, second) for (first, at), (second, later) in pairwise(seen) if at > later]
        self.gaps += ["out of order: %s" % line for line in wrong]
        return not wrong

    def check_run(self) -> None:
        headers = sum(1 for line in self.lines if line.startswith(HEADER))
        if headers != 1:
            self.gaps.append("multi-run: %d engine headers" % headers if headers else "truncated: no engine header")
        if not self.shader:
            self.gaps.append("missing: no SHADER phase rows")
        last: dict[str, int] = {}
        for at, fields in self.shader:
            for word in ("ms", "frame", "pipelines"):
                value = number(fields, word)
                if value is None:
                    continue
                if value < last.get(word, 0):
                    self.gaps.append("reset: %s goes back at line %d" % (word, at + 1))
                last[word] = value

    def read_rows(self) -> None:
        for at, line in enumerate(self.lines):
            if not line.startswith(PLAY_COMPILE):
                if PLAY_COMPILE in line:
                    self.gaps.append("malformed: a play_compile row inside line %d" % (at + 1))
                continue
            fields = words(line)
            bad = [word for word in ("ms", "frame", *SOURCES) if number(fields, word) is None]
            if bad or " kinds=" not in line:
                self.gaps.append("malformed: play_compile row at line %d lacks %s" % (at + 1, ",".join(bad) or "kinds"))
            phase = phase_of(at, self.view, self.tail, self.start, self.tail_lost) if self.ordered else "unknown"
            self.rows.append({"at": at, "phase": phase, "fields": fields,
                              "counts": {source: number(fields, source) or 0 for source in SOURCES}})

    def reconcile(self) -> list[str]:
        if self.warm is None:
            return []
        fields = words(self.lines[self.warm])
        if number(fields, "running") != 1:
            self.gaps.append("unmeasured: TOUR_WARM does not say the counter ran")
        said = []
        for source in SOURCES:
            seen = sum(row["counts"][source] for row in self.rows if row["at"] < self.warm)
            total = number(fields, source)
            if total is None:
                said.append("reconcile source=%s rows=%d tour_warm=unavailable" % (source, seen))
                self.gaps.append("malformed: TOUR_WARM %s is not a count" % source if source in fields
                                 else "missing: TOUR_WARM has no %s count" % source)
                continue
            explained = 0
            if source == "surface":
                explained = sum(row["counts"][source] for row in self.rows
                                if row["at"] < self.warm and row["counts"]["draw"] > 0 and row["phase"] != "settled_tour")
            if seen - total > explained:
                self.gaps.append("inconsistent: %s rows hold %d, TOUR_WARM %d" % (source, seen, total))
            if source in ("surface", "draw") and total > seen:
                self.gaps.append("missing: TOUR_WARM counts %d %s requests that no row holds" % (total - seen, source))
            said.append("reconcile source=%s rows=%d tour_warm=%d unrowed=%d suppressed=%d"
                        % (source, seen, total, max(total - seen, 0), max(seen - total, 0)))
        return said

    def intervals(self) -> list[str]:
        at_ms: dict[str, list[int]] = {}
        for _, fields in self.shader:
            value = number(fields, "ms")
            name = fields.get("phase", "")
            if name == "pass_end":
                name = "pass_end_%s" % fields.get("pass", "?")
            if value is not None:
                at_ms.setdefault(name, []).append(value)
        said = []
        for begin, end in (("view_shown", "tail"), ("tail", "pass_end_tail"), ("view_shown", "pass_end_tail")):
            first, second = at_ms.get(begin, []), at_ms.get(end, [])
            if len(first) == 1 and len(second) == 1 and second[0] >= first[0]:
                said.append("interval %s..%s elapsed_ms=%d" % (begin, end, second[0] - first[0]))
        return said

    def waits(self) -> list[str]:
        found = [fields for _, fields in self.shader if fields.get("phase") in ("wait_end", "wait_timeout")]
        if not found:
            return []
        said = ["wait markers=%d timeouts=%d" % (len(found), sum(1 for fields in found if fields["phase"] == "wait_timeout"))]
        for word in ("marker_ms", "quiet_ms"):
            values = [value for value in (number(fields, word) for fields in found) if value is not None]
            if values:
                said.append("wait %s n=%d sum=%d max=%d" % (word, len(values), sum(values), max(values)))
        return said


def totals_words(rows: list[dict]) -> str:
    said = "rows=%d %s" % (len(rows), " ".join("%s=%d" % (source, sum(row["counts"][source] for row in rows)) for source in SOURCES))
    for word, name in (("frame", "frames"), ("ms", "ms")):
        values = [value for value in (number(row["fields"], word) for row in rows) if value is not None]
        if values:
            said += " %s=%d..%d" % (name, min(values), max(values))
    return said


def report_of(text: str) -> tuple[bool, list[str]]:
    trace = Trace(text)
    said = ["phase %s %s" % (phase, totals_words([row for row in trace.rows if row["phase"] == phase])) for phase in PHASES]
    said.append("total %s" % totals_words(trace.rows))
    for row in trace.rows:
        fields = row["fields"]
        said.append("row line=%d phase=%s ms=%s frame=%s room=%s frame_ms=%s %s" % (
            row["at"] + 1, row["phase"], fields.get("ms", "?"), fields.get("frame", "?"), fields.get("room", "-"),
            fields.get("frame_ms", "?"), " ".join("%s=%d" % item for item in row["counts"].items() if item[1])))
    said += trace.reconcile()
    said += trace.intervals()
    said += trace.waits()
    said += [
        "note: these count pipeline requests submitted, not driver misses, stalls or CPU wait",
        "note: elapsed intervals and wait markers overlap other work; neither they nor frame_ms is compile cost",
        "note: while the warm-up runs, a frame gets a row only if DRAW rose, and its SURFACE requests are explained: "
        "TOUR_WARM leaves them out, so no SURFACE row there does not show there was no request",
        "note: unrowed requests are background requests TOUR_WARM counted without a row; their phase is not known",
    ]
    said += ["gap %s" % gap for gap in trace.gaps]
    said.append("shader evidence: %s" % ("partial" if trace.gaps else "complete"))
    return not trace.gaps, said


def report(log: str) -> int:
    try:
        text = Path(log).read_text(errors="replace")
    except OSError as problem:
        print("perf_tour_shaders.py: %s" % problem, file=sys.stderr)
        return 1
    complete, said = report_of(text)
    print("\n".join(said))
    return 0 if complete else 1


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("log")
    return report(parser.parse_args().log)


if __name__ == "__main__":
    sys.exit(main())
