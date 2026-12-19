from __future__ import annotations

import argparse
import json
import sys

from tools.house_lab import bree, checks, fornost, plan, scale, town, town_dump


def _variants(items: list[str]) -> dict[str, str]:
    out = {}
    for item in items:
        key, _, value = item.partition("=")
        out[key] = value
    return out


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="python3 -m tools.house_lab", description="FEAT.633 block lab: fixtures, placement dumps, checks")
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("list")
    dump = sub.add_parser("dump")
    dump.add_argument("--fixture", default="cottage")
    dump.add_argument("--heading", type=int, default=0)
    dump.add_argument("--variant", action="append", default=[])
    dump.add_argument("--no-detail", action="store_true")
    dump.add_argument("--door-state", default="closed", choices=sorted(plan.DOOR_STATES))
    dump.add_argument("--out", default="")
    dump.add_argument("--town", nargs="?", const="default", default="")
    check = sub.add_parser("check")
    check.add_argument("--fixture", default="all")
    args = parser.parse_args(argv)
    table = {**plan.fixtures(), **town.fixtures()}
    if args.cmd == "list":
        for key, f in table.items():
            print(f"{key:18} {','.join(f.tags):7} {f.about}")
        return 0
    if args.cmd == "dump" and args.town:
        built = bree.build_bree() if args.town == "bree" else fornost.build_fornost() if args.town == "fornost" else town.build_town()
        doc = town_dump.build_dump(built)
        text = json.dumps(doc, indent=None, sort_keys=True, separators=(",", ":")) + "\n"
        if args.out:
            with open(args.out, "w", encoding="utf-8") as handle:
                handle.write(text)
            print(f"wrote {args.out}: {len(doc['houses'])} houses, {len(doc['streets'])} streets, {len(doc['rings'])} rings")
        else:
            sys.stdout.write(text)
        return 0
    if args.cmd == "dump":
        doc = plan.build(table[args.fixture], args.heading, _variants(args.variant), not args.no_detail, args.door_state)
        doc["door_foot"] = list(scale.door_foot(doc))
        text = json.dumps(doc, indent=1, sort_keys=True) + "\n"
        if args.out:
            with open(args.out, "w", encoding="utf-8") as handle:
                handle.write(text)
            print(f"wrote {args.out}: {len(doc['placements'])} placements, {len(doc['diagnostics'])} diagnostics")
        else:
            sys.stdout.write(text)
        return 1 if doc["diagnostics"] else 0
    keys = list(table) if args.fixture == "all" else [args.fixture]
    bad = 0
    for key in keys:
        faults = checks.run_all(table[key])
        expect_fail = key.startswith("fail-")
        ok = bool(faults) == expect_fail
        bad += 0 if ok else 1
        print(f"{'PASS' if ok else 'FAIL'} {key}" + (" (fails as intended)" if expect_fail and faults else ""))
        for name, rows in faults.items():
            for row in rows:
                print(f"    {name}: {row}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
