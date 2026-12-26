"""The lines of world.json's `heights` that only the solve and the coarse land know: step 5h ends its report with them, step 5 writes them."""
from __future__ import annotations

from bake.land.room_heights import profile
from bake.shared.common import OUTDOOR

NAMED = ("The Crown of Weathertop", "The Foot of Weathertop", "High Pass", "Entrance to the Last Homely Home", "Cerin Amroth",
         "Inside the Grey Havens", "The Last Bridge", "Brandywine Bridge", "The Redhorn Pass")
PROFILES = (("Redhorn: Hollin to the Dimrill Stair", (345, -166), (391, -151)),
            ("High Pass: the western trail to the eastern", (427, -55), (466, -56)),
            ("East Road: Bree to the Ford of Bruinen", (213, -78), (398, -74)))


def report_lines(ctx):
    """The knowledge layer's own report, the named places' heights and the profiles, into `ctx.height_report`."""
    rooms, height, height_report = ctx.rooms, ctx.height, ctx.height_report
    named = {}
    for name in NAMED:
        values = [height[i] for i in height if rooms[i]["name"] == name]
        if values:
            named[name] = round(sum(values) / len(values), 1)
    height_report["layer"] = dict(ctx.layer["report"], what="The knowledge layer as this bake applied it: the facts, areas and hand lines it took.")
    height_report["named"] = named

    def nearest_room(place):
        pool = [i for i in ctx.neighbours if rooms[i]["terrain"] in OUTDOOR]
        return min(pool, key=lambda i: (rooms[i]["x"] - place[0]) ** 2 + (rooms[i]["y"] - place[1]) ** 2)
    height_report["profiles"] = {name: profile(rooms, height, ctx.neighbours, nearest_room(start), nearest_room(goal)) for name, start, goal in PROFILES}
