"""List the suites, their selection rules, named checks and last local timings."""

import argparse
import csv
import re
import sys
from collections import defaultdict

if __package__:
    from . import pick_tests, preflight
else:
    import pick_tests
    import preflight


ROOT = pick_tests.ROOT
TESTS = ROOT / "tests"


def python_times():
    path = pick_tests.deps_dir().parent / "python-durations"
    times = {}
    if path.is_file():
        for line in path.read_text().splitlines():
            fields = line.split()
            if len(fields) == 2 and fields[0].isdigit():
                times.setdefault(fields[1], int(fields[0]))
    return times


def inventory():
    times = python_times()
    demand = set((TESTS / "python_on_demand.txt").read_text().splitlines())
    for name, why in preflight.classes().items():
        source = (TESTS / name).read_text()
        world = "# reads: world" in source.splitlines()
        goal = "world output" if world else "input checks" if why == "preflight" else "unit and tooling"
        suite = "on demand" if name in demand else "python_unittests"
        checks = re.findall(r"^\s*def (test_\w+)\(", source, re.M)
        guards = re.findall(r"^# guards: (.+)", source, re.M)
        yield ("Python", goal, name, suite, "after" if world else "before", times.get(name),
               why, " ".join(checks), " ".join(guards))

    times = pick_tests.durations()
    uses, _ = pick_tests.index_data()
    tiers = pick_tests.tiers()
    capture = {key.split("@")[0] for key, tier in tiers.items() if tier == "capture" and "@" in key}
    goals = dict(fast="isolated behaviour", map="map integration", nightly="stress and extended",
                 capture="rendering", live="live connection", parked="parked")
    for name, tier in tiers.items():
        if name == "python_unittests":
            continue
        base = name.split("@")[0]
        source = (TESTS / (base + ".gd")).read_text()
        checks = re.findall(r"^func (_?check\w*|_?test\w*)\(", source, re.M)
        phase = {"fast": "before", "map": "after"}.get(tier, "")
        note = "use renderer variant" if tier == "capture" and name in capture else ""
        yield ("Godot", goals[tier], name, tier, phase, times.get(name), note,
               " ".join(checks), " ".join(uses.get(base, [])))

    for path in sorted((ROOT / "tools").glob("*/test_*.py")):
        yield ("Python", "standalone", str(path.relative_to(ROOT)), "manual", "", None, "", "", "")
    for path in sorted([*TESTS.glob("*.test.mjs"), *(ROOT / "services").glob("*/test/*.test.js")]):
        yield ("JS", "nested", str(path.relative_to(ROOT)), "via Python", "", None, "", "", "")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", action="store_true", help="one row per module, script or variant")
    if parser.parse_args().csv:
        writer = csv.writer(sys.stdout)
        writer.writerow(["engine", "goal", "test", "suite", "split_if_selected", "last_seconds",
                         "preflight_or_note", "named_checks", "guards_or_direct_uses"])
        writer.writerows(inventory())
        return
    groups = defaultdict(list)
    for engine, goal, name, suite, _, seconds, *_ in inventory():
        groups[engine, goal, suite].append((seconds, name))
    for group, rows in sorted(groups.items()):
        known = sorted((s, name) for s, name in rows if s is not None)
        slow = ", ".join(f"{name} {s}s" for s, name in known[-3:][::-1])
        print(f"{' / '.join(group)}  {len(rows)} entries, {len(known)} timed  {slow}")


if __name__ == "__main__":
    main()
