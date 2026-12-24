"""Everything one bake's room rules read, made once: the map, the layers, the people, the layout pieces, and the rules that need
an index over the whole map before they answer for one room (the floors' table, the water bodies of the sky, the maze)."""
from __future__ import annotations

import os

from bake.shared.common import PROJECT
from bake.room_rules.room_facts import floor, look, maze, overlay as overlay_mod, people as people_mod, sky as sky_mod, trees
from bake.shared import code_ran, keyed_table


@code_ran.memo()
def prop_rules(project=PROJECT):
    return keyed_table.load(os.path.join(project, keyed_table.RULES))


def kind_of(name):
    return name.split("@", 1)[0].split(":", 1)[0]


def side_of(name):
    return name.split("@", 1)[1].split("@", 1)[0] if "@" in name else ""


def is_span(kind):
    return keyed_table.value(prop_rules()["kinds"], kind, "place") == "span"


class World:
    def __init__(self, catalogue, overlay, people, layout, facts=None):
        from bake.room_rules.room_facts import reads
        self.catalogue, self.overlay, self.people, self.layout = catalogue, overlay, people, layout
        self.facts = reads.Poured() if facts is None else facts
        self.floors = floor.Floors(catalogue, overlay, layout, self.facts)
        self.sky = sky_mod.Sky(catalogue, overlay, layout, self.facts)
        self.maze = maze.Maze(catalogue, self.sky, self.facts)
        self._looks = {}
        self._wears = {}

    def up_a_tree(self, rid):
        return trees.up_a_tree(self.catalogue, self.overlay, rid)

    def look_on(self, rid, side):
        from bake.room_rules.side_records import boundary
        return boundary.door_look(self, rid, side)

    def encloses(self, rid):
        stated = self.resolve(rid).get("building")
        if isinstance(stated, bool):
            return stated
        return self.sky.look_sky(rid) == "roofed"

    def prepare(self):
        self.floors.table()
        self.sky.prepare()

    def resolve(self, rid):
        from bake.room_rules.room_facts import reads
        return reads.memo(self._looks, rid, lambda: look.resolve(self.catalogue, self.overlay, self.people, self.floors, self.sky, rid))

    def room_props(self, rid):
        return [name for name, _ in self.room_items(rid)]

    def room_items(self, rid):
        from bake.room_rules.room_facts import props_shown
        return [(str(item["prop"]), item["source"]) for item in props_shown.shown_items(rid, self.resolve(rid))]
