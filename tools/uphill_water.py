#!/usr/bin/env python3
import argparse
import collections
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.land.water_rules import SAME_LEVEL  # noqa: E402
from bake.shared import mapxml, paths, world_io  # noqa: E402

DEEP = 1.0


def neighbours_of(rooms, wet):
    out = collections.defaultdict(set)
    flows = set()
    for i in wet:
        for _, targets, flags in rooms[i]["exits"]:
            for j in map(str, targets):
                if j in wet and j != i:
                    out[i].add(j)
                    out[j].add(i)
                    if "FLOW" in flags:
                        flows.add((i, j))
    return out, flows


def stretches(levels, neighbours):
    head = {i: i for i in levels}

    def find(i):
        while head[i] != i:
            head[i] = head[head[i]]
            i = head[i]
        return i

    for i in sorted(levels, key=int):
        for j in neighbours[i]:
            if abs(levels[i] - levels[j]) <= SAME_LEVEL:
                head[find(i)] = find(j)
    groups = collections.defaultdict(list)
    for i in sorted(levels, key=int):
        groups[find(i)].append(i)
    return [groups[k] for k in sorted(groups, key=int)]


def climbed_out_of(levels, neighbours):
    rows = []
    for group in stretches(levels, neighbours):
        inside = set(group)
        edges = [(i, j) for i in group for j in neighbours[i] if j not in inside]
        outside = {j for _, j in edges}
        if len(outside) >= 2 and all(levels[j] - levels[i] > SAME_LEVEL for i, j in edges):
            rows.append({"rooms": group, "outside": sorted(outside, key=int), "climb": min(levels[j] - levels[i] for i, j in edges),
                         "edges": edges})
    return sorted(rows, key=lambda row: (-row["climb"], int(row["rooms"][0])))


def rising_flows(levels, flows):
    return sorted(((up, down) for up, down in flows if levels[down] - levels[up] > SAME_LEVEL), key=lambda f: (int(f[0]), int(f[1])))


def main(argv=None):
    parser = argparse.ArgumentParser(prog="uphill_water.py")
    parser.add_argument("world", nargs="?", default=os.path.join(paths.ROOT, "data", "world"))
    args = parser.parse_args(argv)
    water = world_io.WorldFolder(args.world).load("water.json")
    rooms = {str(i): r for i, r in mapxml.read_map(paths.map_path()).items()}
    reach = {r["id"]: r["level"] for r in water["reaches"]}
    levels = {i: reach[k] for i, k in water["rooms"].items() if k in reach and i in rooms}
    neighbours, flows = neighbours_of(rooms, levels)
    rows = climbed_out_of(levels, neighbours)
    flagged = {i for pair in flows for i in pair}
    print("water rooms %d, water exit pairs %d, with a flow fact %d" % (
        len(levels), sum(map(len, neighbours.values())) // 2, len({frozenset(p) for p in flows})))
    print("flow pairs rising %d" % len(rising_flows(levels, flows)))
    print("stretches water must climb out of %d, with no flow fact %d, by more than %.0f %d" % (
        len(rows), sum(not flagged.intersection(row["rooms"]) for row in rows), DEEP, sum(row["climb"] > DEEP for row in rows)))
    for row in rows:
        print("stretch\t%.2f\t%.2f\t%s\t%s\t%s" % (
            row["climb"], levels[row["rooms"][0]],
            " ".join("%s(%s%s)" % (i, rooms[i]["name"], " flow" if i in flagged else "") for i in row["rooms"]),
            " ".join("%s:%.2f(%s)" % (j, levels[j], rooms[j]["name"]) for j in row["outside"]),
            " ".join(sorted({rooms[i]["terrain"] for i in row["rooms"]}))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
