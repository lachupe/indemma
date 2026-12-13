"""Who built a room: bake/inputs/folk.py's people.json read (PlacePeople), the kit's culture picked from it."""
from __future__ import annotations

import json

KIT_CULTURES = {"mannish": "mannish", "dunland": "dunlending", "hobbit": "hobbit", "dwarven": "dwarven", "orc": "orcish", "elven": "elven",
                "dunedain": "numenorean", "troll": "trollish", "silvan": "silvan", "rohan": "mannish", "beorning": "mannish", "ent": ""}
PLACE_LEVELS = ("area", "region", "shire")


class People:
    def __init__(self, rooms):
        from bake.room_rules.room_facts.reads import Tracked
        self.rooms = Tracked(rooms)

    @classmethod
    def of_doc(cls, catalogue, doc):
        if isinstance(doc.get("rooms"), dict):
            return cls(doc["rooms"])
        people, by = doc.get("people") or {}, doc.get("by") or {}
        rooms = {}
        for key, value in people.items():
            rid = catalogue.room_of_key(key) if ":" in key else (key if key in catalogue.rooms else "")
            if rid:
                rooms[rid] = [str(value), str(by.get(key, ""))]
        return cls(rooms)

    @classmethod
    def read(cls, catalogue, path):
        with open(path, encoding="utf-8") as handle:
            return cls.of_doc(catalogue, json.load(handle))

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
