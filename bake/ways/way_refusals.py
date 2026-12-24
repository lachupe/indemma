"""What stops the way records (bake_ways.gd refused_ends, unfitted): an end where its room has no exit (or one marked NO_EXIT), with no spot, with no kind, or
standing in another room's column than its far room's, or where a side passage climbs through it (Ways.in_passage(): no corner of its
room was free); and the ways down whose opening fits on no spot of their plate, counted against the ceiling of
tests/way_plate_ratchet.json (it only falls)."""
from __future__ import annotations

import json
import os

from bake.shared import exit_rule
from bake.shared.common import PROJECT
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
                out.append("room %s: its way %s stands where the side passage of room %s climbs, and no corner is free of it" % (
                    rid, direction, end["in_passage"]))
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
