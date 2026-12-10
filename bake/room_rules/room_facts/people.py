"""Who built a room: bake/inputs/folk.py's people.json read (PlacePeople), the kit's culture picked from it."""
from __future__ import annotations

import json
import os

from bake.shared.common import PROJECT

PATH = "data/world/people.json"
KIT_CULTURES = {"mannish": "mannish", "dunland": "dunlending", "hobbit": "hobbit", "dwarven": "dwarven", "orc": "orcish", "elven": "elven",
                "dunedain": "numenorean", "troll": "trollish", "silvan": "silvan", "rohan": "mannish", "beorning": "mannish", "ent": ""}
PLACE_LEVELS = ("area", "region", "shire")


class People:
    def __init__(self, rooms):
        from bake.room_rules.room_facts.reads import Tracked
        self.rooms = Tracked(rooms)

    @classmethod
    def read(cls, catalogue, path=None):
        with open(path or os.path.join(PROJECT, PATH), encoding="utf-8") as handle:
            doc = json.load(handle)
        if isinstance(doc.get("rooms"), dict):
            return cls(doc["rooms"])
        people, by = doc.get("people") or {}, doc.get("by") or {}
        rooms = {}
        for key, value in people.items():
            rid = catalogue.room_of_key(key) if ":" in key else (key if key in catalogue.rooms else "")
            if rid:
                rooms[rid] = [str(value), str(by.get(key, ""))]
        return cls(rooms)

    def of(self, rid):
        found = self.rooms.get(rid)
        return str(found[0]) if found else ""

    def by(self, rid):
        found = self.rooms.get(rid)
        return str(found[1]) if found else ""

    def kit_culture(self, rid):
        return KIT_CULTURES.get(self.of(rid), "")

    def read_culture(self, rid):
        return "" if self.by(rid) in PLACE_LEVELS else self.kit_culture(rid)
