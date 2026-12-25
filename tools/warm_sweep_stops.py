#!/usr/bin/env python3
import argparse
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ARRIVE_S = 4.45
SETTLE_S = 2.5
HOLD_S = 1.5


def reach_cells(text: str | None = None) -> int:
    source = text if text is not None else (ROOT / "src/runtime/render/draw_reach.gd").read_text()
    found = re.search(r"WINDOW_CELLS[^=]*=\s*\{[^}]*\"normal\"\s*:\s*(\d+)", source)
    if not found:
        raise SystemExit("warm_sweep_stops: the window radius is not in draw_reach.gd")
    return int(found.group(1))


def room_cap(text: str | None = None) -> int:
    source = text if text is not None else (ROOT / "src/runtime/world/map_window.gd").read_text()
    found = re.search(r"^var limit: int = (\d+)", source, re.M)
    if not found:
        raise SystemExit("warm_sweep_stops: the window's room limit is not in map_window.gd")
    return int(found.group(1))


def groups_of(rooms: dict) -> dict:
    groups: dict = {}
    for room_id, room in rooms.items():
        key = (str(room.get("frame", "")), int(room.get("storey", 0)))
        groups.setdefault(key, {})[room_id] = (float(room["centre"][0]), float(room["centre"][1]))
    return groups


def covered_by(stop: str, members: dict, buckets: dict, radius: int, cap: int) -> set:
    cx, cy = members[stop]
    near = []
    size = max(radius, 1)
    for bx in range(math.floor((cx - radius) / size), math.floor((cx + radius) / size) + 1):
        for by in range(math.floor((cy - radius) / size), math.floor((cy + radius) / size) + 1):
            for other in buckets.get((bx, by), ()):
                ox, oy = members[other]
                distance = max(abs(ox - cx), abs(oy - cy))
                if distance <= radius:
                    near.append((distance, other))
    near.sort()
    return {other for _, other in near[:cap]} | {stop}


def choose(rooms: dict, radius: int, cap: int) -> list:
    stops: list = []
    groups = groups_of(rooms)
    for key in sorted(groups):
        members = groups[key]
        buckets: dict = {}
        size = max(radius, 1)
        for room_id, (x, y) in members.items():
            buckets.setdefault((math.floor(x / size), math.floor(y / size)), []).append(room_id)
        left = set(members)
        for room_id in sorted(members):
            if room_id not in left:
                continue
            stops.append(room_id)
            left -= covered_by(room_id, members, buckets, radius, cap)
    return sorted(stops, key=lambda value: (len(value), value))


def covered_all(rooms: dict, stops: list, radius: int, cap: int) -> set:
    groups = groups_of(rooms)
    lookup = {room_id: key for key in groups for room_id in groups[key]}
    done: set = set()
    for stop in stops:
        key = lookup[stop]
        members = groups[key]
        size = max(radius, 1)
        buckets: dict = {}
        for room_id, (x, y) in members.items():
            buckets.setdefault((math.floor(x / size), math.floor(y / size)), []).append(room_id)
        done |= covered_by(stop, members, buckets, radius, cap)
    return done


def shard_of(stops: list, spec: str) -> list:
    index, count = (int(part) for part in spec.split("/"))
    if count < 1 or not 1 <= index <= count:
        raise SystemExit("warm_sweep_stops: --shard=I/N wants 1 <= I <= N")
    return [stop for position, stop in enumerate(stops) if position % count == index - 1]


def estimate_s(stops: int) -> float:
    return stops * (ARRIVE_S + SETTLE_S + HOLD_S)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--layout", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--shard", default="")
    parser.add_argument("--only", default="")
    args = parser.parse_args(argv)
    layout = json.loads(Path(args.layout).read_text())
    rooms = layout["rooms"]
    if args.only:
        stops = [part for part in args.only.split(",") if part]
        missing = [part for part in stops if part not in rooms]
        if missing:
            print("warm_sweep_stops: not in the layout: " + ",".join(missing), file=sys.stderr)
            return 2
    else:
        stops = choose(rooms, reach_cells(), room_cap())
    total = len(stops)
    if args.shard:
        stops = shard_of(stops, args.shard)
    Path(args.out).write_text(json.dumps({"stops": stops}))
    print("warm_sweep_stops: %d stops of %d rooms (this shard %d), about %d minutes" % (
        total, len(rooms), len(stops), round(estimate_s(len(stops)) / 60.0)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
