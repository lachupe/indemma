"""What stops the way records (bake_ways.gd refused_ends, unfitted): an end where its room has no exit (or one marked NO_EXIT), with no spot, with no kind, or
standing in another room's column than its far room's, or where a side passage climbs through it (Ways.in_passage()); two ways of one room that
stand in each other are only told (crowded()); and the ways down whose opening fits on no spot of their plate, counted against the ceiling of
tests/way_plate_ratchet.json (it only falls)."""
from __future__ import annotations

import json
import os

from bake.shared import exit_rule
from bake.shared.common import PROJECT
from bake.ways import way_encode, way_records
from bake.ways.plate_fit import NOWHERE

RATCHET = os.path.join("tests", "way_plate_ratchet.json")


def refused(ends, exits_of, rooms):
    out = []
    for rid, own in ends.items():
        exits = exits_of(rid) if rid in rooms else {}
        for direction, end in own.items():
            if not exit_rule.exit_of(exits.get(direction)):
                out.append("room %s: an end %s where the room has no exit %s" % (rid, direction, direction))
            elif len(end.get("at") or ()) < 2:
                out.append("room %s: its way %s has no spot" % (rid, direction))
            elif not str(end.get("way", "")) and not end.get("arrow", False):
                out.append("room %s: its way %s has no kind" % (rid, direction))
            elif "column" in end and str(end["column"]) != str(end.get("far", "")):
                out.append("room %s: its way %s stands in the column of %s, not of its far room %s" % (
                    rid, direction, end["column"], end.get("far", "")))
            elif end.get("in_passage"):
                out.append(_in_passage(rid, direction, end))
    return out


def _in_passage(rid, direction, end):
    room, placed_by = end["in_passage"], str(end.get("placed_by", ""))
    if placed_by == "hand":
        return "room %s: its way %s was set by hand in the side passage of room %s" % (rid, direction, room)
    if placed_by == "shell":
        return "room %s: its way %s stands where the side passage of room %s climbs, and no corner is free of it" % (rid, direction, room)
    return "room %s: the one spot of its way %s (placed by %s) lies in the side passage of room %s" % (rid, direction, placed_by, room)


def crowded(ends, ways):
    out = []
    for rid, own in ends.items():
        pair = [(direction, own.get(direction)) for direction in ("up", "down")]
        if not all(end for _direction, end in pair) or any(way_encode.decode(end, direction).get("joined") == "post" for direction, end in pair):
            continue
        a, b = [way_records.piece_box(direction, end, ways.frame(rid)) for direction, end in pair]
        if a and b and a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]:
            out.append("room %s: its ways up (%s, placed by %s) and down (%s, placed by %s)" % (
                rid, *[end.get(key, "") for _direction, end in pair for key in ("way", "placed_by")]))
    return out


def unfit_ceiling(project=PROJECT):
    try:
        with open(os.path.join(project, RATCHET), encoding="utf-8") as handle:
            doc = json.load(handle)
    except (OSError, ValueError):
        return 0
    most = doc.get("most") if isinstance(doc, dict) else None
    return int(most.get("plate_nowhere", 0)) if isinstance(most, dict) else 0


def unfitted(ends):
    out = []
    for rid, own in ends.items():
        end = own.get("down")
        if isinstance(end, dict) and str(end.get("plate_fit", "")) == NOWHERE:
            out.append("%s (%s): its way down's opening (%s) fits on no spot of its plate" % (rid, end.get("room_name", ""), end.get("way", "")))
    return out
