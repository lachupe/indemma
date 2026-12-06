#!/usr/bin/env python3
import argparse
import csv
import gzip
import json
import math
import sys
from collections import Counter, defaultdict

MOVE_EPSILON = 0.01
SCALE_EPSILON = 0.001
FIELDS = ["what", "id", "key", "name", "place", "change", "distance", "before", "after"]


def read(path):
    if path.endswith(".gz"):
        with gzip.open(path, "rt") as handle:
            return json.load(handle)
    with open(path) as handle:
        return json.load(handle)


def distance(a, b):
    if not a or not b:
        return 0.0
    return math.dist([float(x) for x in a], [float(x) for x in b])


def place_of(room):
    if room.get("space") and room.get("space") != "world":
        return room["space"]
    return room.get("area") or room.get("region") or "world"


def room_changes(before, after):
    found = []
    moved = distance(before.get("world"), after.get("world"))
    if moved > MOVE_EPSILON:
        found.append(("moved", moved, before.get("world"), after.get("world")))
    if before.get("frame") == after.get("frame"):
        shifted = distance(before.get("centre"), after.get("centre"))
        if shifted > MOVE_EPSILON and moved <= MOVE_EPSILON:
            found.append(("moved_in_frame", shifted, before.get("centre"), after.get("centre")))
    if before.get("storey") != after.get("storey"):
        found.append(("storey", abs(int(after.get("storey") or 0) - int(before.get("storey") or 0)), before.get("storey"), after.get("storey")))
    if abs(float(before.get("scale", 1.0)) - float(after.get("scale", 1.0))) > SCALE_EPSILON:
        found.append(("scale", abs(float(after["scale"]) - float(before["scale"])), before.get("scale"), after.get("scale")))
    if distance(before.get("size"), after.get("size")) > SCALE_EPSILON:
        found.append(("size", distance(before.get("size"), after.get("size")), before.get("size"), after.get("size")))
    for field in ("display", "space", "frame"):
        if before.get(field) != after.get(field):
            found.append((field, 0.0, before.get(field), after.get(field)))
    return found


def space_origin(space):
    return (space.get("world") or {}).get("origin")


def space_scale(space):
    value = space.get("scale", 1.0)
    return float(value) if isinstance(value, (int, float)) else 1.0


def space_changes(before, after):
    found = []
    moved = distance(space_origin(before), space_origin(after))
    if moved > MOVE_EPSILON:
        found.append(("moved", moved, space_origin(before), space_origin(after)))
    if abs(space_scale(before) - space_scale(after)) > SCALE_EPSILON:
        found.append(("scale", abs(space_scale(after) - space_scale(before)), before.get("scale"), after.get("scale")))
    for field in ("display", "kind", "parent", "footprint"):
        if before.get(field) != after.get(field):
            found.append((field, 0.0, before.get(field), after.get(field)))
    gone = sorted(set(before.get("members", [])) - set(after.get("members", [])))
    added = sorted(set(after.get("members", [])) - set(before.get("members", [])))
    if gone or added:
        found.append(("members", float(len(gone) + len(added)), gone, added))
    return found


def compare(reference, now):
    rows = []
    old_rooms, new_rooms = reference.get("rooms", {}), now.get("rooms", {})
    for room_id in sorted(set(old_rooms) | set(new_rooms)):
        before, after = old_rooms.get(room_id), new_rooms.get(room_id)
        shown = before or after
        common = {"what": "room", "id": room_id, "key": shown.get("key", ""), "name": shown.get("name", ""), "place": place_of(shown)}
        if before is None or after is None:
            rows.append(dict(common, change="added" if before is None else "gone", distance=0.0, before=None, after=None))
            continue
        for change, size, was, is_now in room_changes(before, after):
            rows.append(dict(common, change=change, distance=size, before=was, after=is_now))
    old_spaces, new_spaces = reference.get("spaces", {}), now.get("spaces", {})
    for space_id in sorted(set(old_spaces) | set(new_spaces)):
        before, after = old_spaces.get(space_id), new_spaces.get(space_id)
        common = {"what": "space", "id": space_id, "key": space_id, "name": (before or after).get("kind", ""), "place": space_id}
        if before is None or after is None:
            rows.append(dict(common, change="added" if before is None else "gone", distance=0.0, before=None, after=None))
            continue
        for change, size, was, is_now in space_changes(before, after):
            rows.append(dict(common, change=change, distance=size, before=was, after=is_now))
    return rows


def by_place(rows):
    places = defaultdict(list)
    for row in rows:
        places[row["place"]].append(row)
    for items in places.values():
        items.sort(key=lambda row: -row["distance"])
    return sorted(places.items(), key=lambda item: (-max(row["distance"] for row in item[1]), -len(item[1]), item[0]))


def summary(rows):
    return Counter("%s %s" % (row["what"], row["change"]) for row in rows)


def write_csv(rows, path):
    with open(path, "w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=FIELDS)
        writer.writeheader()
        for place, items in by_place(rows):
            for row in items:
                writer.writerow({field: json.dumps(row[field]) if field in ("before", "after") else row[field] for field in FIELDS})


def biggest(rows, count):
    moved = {}
    for row in rows:
        if row["what"] == "room" and row["distance"] > moved.get(row["id"], {"distance": -1.0})["distance"]:
            moved[row["id"]] = row
    return sorted(moved.values(), key=lambda row: -row["distance"])[:count]


def report(rows, out, places_shown, top):
    counts = summary(rows)
    rooms = len({row["id"] for row in rows if row["what"] == "room"})
    spaces = len({row["id"] for row in rows if row["what"] == "space"})
    print("layout_compare: %d rooms and %d spaces changed, %d changes" % (rooms, spaces, len(rows)), file=out)
    for name, number in sorted(counts.items()):
        print("  %-24s %d" % (name, number), file=out)
    grouped = by_place(rows)
    print("by place (%d places; largest change first):" % len(grouped), file=out)
    for place, items in grouped[:places_shown]:
        print("  %s: %d changes, largest %.2f" % (place, len(items), items[0]["distance"]), file=out)
        for row in items[:5]:
            print("    %s %s %s %.2f %s -> %s" % (row["what"], row["key"] or row["id"], row["change"], row["distance"],
                                               json.dumps(row["before"]), json.dumps(row["after"])), file=out)
    print("the %d biggest room changes (to show the user):" % top, file=out)
    for row in biggest(rows, top):
        print("  %s %s (%s) %s %.2f" % (row["id"], row["key"], row["name"], row["change"], row["distance"]), file=out)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Lists every room and space that a layout change moved, against the reference dump.")
    parser.add_argument("reference")
    parser.add_argument("now")
    parser.add_argument("--csv", default="")
    parser.add_argument("--places", type=int, default=30)
    parser.add_argument("--top", type=int, default=5)
    args = parser.parse_args(argv)
    rows = compare(read(args.reference), read(args.now))
    report(rows, sys.stdout, args.places, args.top)
    if args.csv:
        write_csv(rows, args.csv)
        print("layout_compare: %d rows -> %s" % (len(rows), args.csv))
    return 0


if __name__ == "__main__":
    sys.exit(main())
