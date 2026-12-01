#!/usr/bin/env python3
"""The table `tests/run_all.sh --cold` ends with: each test's cold pass beside its warm one.

    python3 tools/cold_report.py OUT        (OUT is run_all.sh's --out directory)

run_all.sh --cold runs every test twice in a user:// of its own that starts empty, and leaves in OUT:
  cold.txt            a line per pass: test, pass (cold or warm), exit code, seconds, and how many files the user://
                      held after the pass in cache/spaces (the space rules' results) and in the shader caches
  NAME.cold.jsonl     StartupMonitor's log (user://logs/startup.jsonl) after the cold pass
  NAME.warm.jsonl     the same after the warm pass (the cold pass's runs are still in it)

A pass's load is the first run of its process that read a map: the load a player waits for. Its stages come from the
log's lines (`ms`; the spaces' `source` is "run" when they were worked out from the rules and "cache" when read), and
its totals from the `settled` line (`loading_ms` to the open view, `ms` to the settled one). A test that loads no map
has seconds only. Exit code 1 when a cold pass read its spaces from the cache: the run was not cold.
"""
import json
import os
import sys

SOURCES = {"run": "from the rules", "cache": "cached", "memory": "kept"}


def runs_of(path):
    """The log's runs in order: [(run id, {stage: line})]."""
    runs = []
    by_id = {}
    if not os.path.isfile(path):
        return runs
    with open(path, encoding="utf-8") as handle:
        for text in handle:
            try:
                line = json.loads(text)
            except ValueError:
                continue
            if not isinstance(line, dict) or "run" not in line:
                continue
            if line["run"] not in by_id:
                by_id[line["run"]] = {}
                runs.append((line["run"], by_id[line["run"]]))
            by_id[line["run"]].setdefault(str(line.get("stage", "")), line)
    return runs


def first_load(runs, skip=()):
    """The first run that read a map and is not one of `skip` (the cold pass's, in the warm pass's log)."""
    for run, stages in runs:
        if run not in skip and stages.get("map", {}).get("state") == "done":
            return stages
    return None


def stage_ms(stages, name, key="ms"):
    line = (stages or {}).get(name)
    if not line or key not in line:
        return "-"
    return str(int(round(float(line[key]))))


def spaces_cell(stages):
    line = (stages or {}).get("spaces")
    if not line:
        return "-"
    source = str(line.get("source", ""))
    cell = "%s %s" % (stage_ms(stages, "spaces"), SOURCES.get(source, source or "?"))
    rules = (line.get("extra") or {}).get("rules_ms")
    if rules is not None:
        cell += " (rules %d)" % round(float(rules))
    return cell


def report(out):
    """(the table's lines, whether every cold pass was cold)."""
    passes = []
    path = os.path.join(out, "cold.txt")
    if os.path.isfile(path):
        with open(path, encoding="utf-8") as handle:
            passes = [line.split() for line in handle if len(line.split()) >= 6]
    order = []
    for words in passes:
        if words[0] not in order:
            order.append(words[0])
    header = ["test", "pass", "exit", "seconds", "spaces cache", "shader cache", "map", "spaces", "ground", "view",
              "loading", "settled"]
    rows = []
    ok = True
    notes = []
    for name in sorted(order):
        cold_runs = runs_of(os.path.join(out, name + ".cold.jsonl"))
        cold_ids = {run for run, _ in cold_runs}
        loads = {"cold": first_load(cold_runs),
                 "warm": first_load(runs_of(os.path.join(out, name + ".warm.jsonl")), cold_ids)}
        for words in passes:
            if words[0] != name:
                continue
            which = words[1]
            stages = loads.get(which)
            rows.append([name if which == "cold" else "", which, words[2], words[3], words[4], words[5],
                         stage_ms(stages, "map"), spaces_cell(stages), stage_ms(stages, "ground"),
                         stage_ms(stages, "view"), stage_ms(stages, "settled", "loading_ms"),
                         stage_ms(stages, "settled")])
            source = str(((stages or {}).get("spaces") or {}).get("source", ""))
            if which == "cold" and source == "cache":
                ok = False
                notes.append("NOT COLD: %s read its spaces from a cache in its cold pass" % name)
            if which == "warm" and source == "run":
                notes.append("note: %s worked its spaces out from the rules in its warm pass too" % name)
    widths = [max(len(str(row[i])) for row in [header] + rows) for i in range(len(header))]
    lines = ["Cold beside warm: each test twice in an empty user:// of its own. Seconds are the whole pass; the caches"
             " are the files in user:// after it; the rest is the pass's first load, in ms (startup.jsonl)."]
    for row in [header] + rows:
        lines.append("  ".join(str(cell).ljust(widths[i]) for i, cell in enumerate(row)).rstrip())
    if not rows:
        lines.append("(no pass was recorded in %s)" % path)
    return lines + notes, ok


def main(arguments):
    if len(arguments) != 1:
        print(__doc__, file=sys.stderr)
        return 2
    lines, ok = report(arguments[0])
    print("\n".join(lines))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
