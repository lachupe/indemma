"""The layout's state while the spaces are laid out (MapLayout and its parts: LayoutFrames, RoomPlaces, SpaceDoors' front ways), over the
map catalogue: what the space stages read and write, one object passed from stage to stage."""
from __future__ import annotations

from bake.room_rules.room_facts import words

WORLD = ""
HORIZONTAL = ("west", "north", "east", "south")
VERTICAL = ("up", "down")
OFFSETS = ((-1, 0, 0), (0, 1, 0), (1, 0, 0), (0, -1, 0))
RULES = ("displaced",)
SERVER_PREFIX = "mume:"
SETTINGS = {"space_cut": "space.cut", "give_way": "layout.give_way", "model_cells": "layout.model_cells"}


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
        self._incoming = None
        self._levels = None

    def cell(self, rid):
        return tuple(self.rooms[rid]["coord"])

    def cell_or_none(self, rid):
        return self.cell(rid) if rid in self.rooms else None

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
