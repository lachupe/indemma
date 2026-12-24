"""The lines of world.json's `heights` that only the solve and the coarse land know: step 5h ends its report with them, step 5 writes them."""
from __future__ import annotations

import collections

from bake.land.room_heights import profile
from bake.shared.common import OUTDOOR

NAMED = ("The Crown of Weathertop", "The Foot of Weathertop", "High Pass", "Entrance to the Last Homely Home", "Cerin Amroth",
         "Inside the Grey Havens", "The Last Bridge", "Brandywine Bridge", "The Redhorn Pass")
PROFILES = (("Redhorn: Hollin to the Dimrill Stair", (345, -166), (391, -151)),
            ("High Pass: the western trail to the eastern", (427, -55), (466, -56)),
            ("East Road: Bree to the Ford of Bruinen", (213, -78), (398, -74)))


def report_lines(ctx):
    """The areas' lines, the named places' heights and the profiles, into `ctx.height_report` and `ctx.area_reports`."""
    rooms, height, area_reports, height_report = ctx.rooms, ctx.height, ctx.area_reports, ctx.height_report
    named = {}
    for name in NAMED:
        values = [height[i] for i in height if rooms[i]["name"] == name]
        if values:
            named[name] = round(sum(values) / len(values), 1)
    for area in ctx.layer["areas"]:
        if area["kind"] == "local_space":
            area_reports[area["name"]] = local_space(area, ctx)
    consumed = [entry for name in sorted(area_reports) for entry in area_reports[name].get("consumed_exits", [])]
    for report in area_reports.values():
        if isinstance(report.get("consumed_exits"), list):
            report["consumed_exits"] = len(report["consumed_exits"])
    height_report["consumed_exits"] = consumed
    height_report["layer"] = dict(ctx.layer["report"], what=(
        "The knowledge layer (docs/terrain-facts.md) as this bake applied it, per area of data/world/pandora_areas.json. "
        "height_src: per room of a surface area, by overlay key, [height, the source that weighs most on its exits "
        "(hand, exit_desc, pandora, room_desc, or dem where no fact speaks), that source's residual]."),
        areas={name: area_reports[name] for name in sorted(area_reports)})
    height_report["named"] = named

    def nearest_room(place):
        pool = [i for i in ctx.neighbours if rooms[i]["terrain"] in OUTDOOR]
        return min(pool, key=lambda i: (rooms[i]["x"] - place[0]) ** 2 + (rooms[i]["y"] - place[1]) ** 2)
    height_report["profiles"] = {name: profile(rooms, height, ctx.neighbours, nearest_room(start), nearest_room(goal)) for name, start, goal in PROFILES}


def local_space(area, ctx):
    rooms, box, texels, width = ctx.rooms, ctx.box, ctx.texels, ctx.width
    mask = sorted(area["mask"], key=int)
    kinds = collections.Counter(fact["kind"] for fact in area["facts"])
    cells = sorted({(rooms[i]["x"], rooms[i]["y"]) for i in mask if rooms[i]["z"] == 0})
    return {
        "kind": "local_space", "draft": area["draft"],
        "rooms": {"mask": len(mask), "left_out_of_the_land": len(mask),
                  "already_in_a_space_of_the_clients": sum(1 for i in mask if i in ctx.in_spaces),
                  "of_the_main_body": sum(1 for i in mask if i in ctx.body)},
        "facts": {"applied": {}, "not_the_lands": {"storey": kinds.get("storey", 0)},
                  "dropped": {"a room of the space, which has no height on the land": sum(n for kind, n in kinds.items() if kind != "storey")},
                  "vetoed": sorted(area["veto"])},
        "cells_given_back_to_the_land": {
            "cells": len(cells), "box": [min(c[0] for c in cells), max(c[0] for c in cells), min(c[1] for c in cells), max(c[1] for c in cells)] if cells else [],
            "laid_by_a_room_or_a_footprint": sum(1 for x, y in cells if any(((x - box["west"]) * texels + di) + ((box["north"] - y) * texels + dj) * width in ctx.rooms_height
                                                                           for di in range(texels) for dj in range(texels)))},
        "sign_conflicts": [], "height_src": {}}
