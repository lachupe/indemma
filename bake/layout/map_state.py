"""The layout's state while the spaces are laid out (MapLayout and its parts: LayoutFrames, RoomPlaces, SpaceDoors' front ways), over the
map catalogue: what the space stages read and write, one object passed from stage to stage."""
from __future__ import annotations

from bake.room_rules.room_facts import words
from bake.layout import decks
from bake.room_rules.side_records.geometry import F, rect_cells

WORLD = ""
HORIZONTAL = ("west", "north", "east", "south")
VERTICAL = ("up", "down")
OFFSETS = ((-1, 0, 0), (0, 1, 0), (1, 0, 0), (0, -1, 0))
RULES = ("displaced",)
SERVER_PREFIX = "mume:"
SETTINGS = {"space_cut": "space.cut", "give_way": "layout.give_way", "model_cells": "layout.model_cells",
            "storey_levels": "layout.storey_levels", "detached_rooms": "layout.detached_rooms", "raised_reach": "layout.raised_reach"}


def opposite(direction):
    return {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}.get(direction, "")


def rule_settings():
    return {name: words.setting(path) for name, path in SETTINGS.items()}


class MapState:
    def __init__(self, catalogue, positions=None, settings=None):
        self.catalogue = catalogue
        self.rooms = catalogue.rooms
        self.cells = catalogue.cells
        self.server_ids = catalogue.server_ids
        self.settings = settings if settings is not None else rule_settings()
        self.hand = dict(positions or {})
        self.warnings = []
        self.superseded = {}
        self.rejected = []
        self.in_world = []
        self.repointed_positions = []
        self.spaces = {}
        self.groups = {}
        self.group_of = {}
        self.frame_of = {}
        self.front_ways = {}
        self.falls = set()
        self.local = {}
        self.sizes = {}
        self.scales = {}
        self.centres = {}
        self.stacked = {}
        self.moved = {}
        self.base_moved = []
        self.stale = []
        self.frame_cells = {}
        self.decks = {}
        self.bridges = set()
        self.under = {}
        self.world_cells = None
        self._incoming = None
        self._levels = None

    def cell(self, rid):
        return tuple(self.rooms[rid]["coord"])

    def frame_of_room(self, rid):
        return self.frame_of.get(rid, WORLD)

    def water(self, rid):
        return decks.water(self.catalogue, rid)

    def deathtrap(self, rid):
        return self.catalogue.deathtrap(rid)

    def kept(self, rid):
        entry = self.hand.get(rid)
        return isinstance(entry, dict) and bool(entry.get("keep", False))

    def cell_or_none(self, rid):
        return self.cell(rid) if rid in self.rooms else None

    def room_name(self, rid):
        return "%s (%s)" % (self.rooms[rid].get("name", ""), rid)

    def cell_of(self, rid):
        return self.local[rid] if rid in self.local else self.cell(rid)

    def centre_of(self, rid):
        if rid in self.centres:
            return self.centres[rid]
        cell = self.cell_of(rid)
        return (F(cell[0]), F(cell[1]))

    def rect_of(self, rid):
        width, height = self.sizes.get(rid, (F(1.0), F(1.0)))
        x, y = self.centre_of(rid)
        return (x - width * F(0.5), y - height * F(0.5), width, height)

    def cells_under(self, rid):
        return rect_cells(self.rect_of(rid), self.cell_of(rid)[2])

    def space(self, sid):
        return self.spaces.get(sid) or self.groups.get(sid, {})

    def resolve_key(self, key):
        if key.startswith(SERVER_PREFIX):
            return self.server_ids.get(key[len(SERVER_PREFIX):], "")
        return key if key in self.rooms else ""

    def exits(self, rid):
        return self.rooms[rid]["exits"]

    def targets(self, rid, direction):
        return self.catalogue.targets(rid, direction)

    def terrain_of(self, rid):
        return self.catalogue.field(rid, "terrain")

    def incoming(self):
        if self._incoming is None:
            found = {}
            for rid in self.rooms:
                for direction in self.exits(rid):
                    for target in self.targets(rid, direction):
                        found.setdefault(target, []).append(rid)
            self._incoming = found
        return self._incoming

    def levels(self):
        if self._levels is None:
            self._levels = list(dict.fromkeys(cell[2] for cell in self.cells))
        return self._levels

    def rooms_at(self, cell):
        return self.cells.get(cell, ())
