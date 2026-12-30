"""Whether a room's floor is built or the land's, and the natural terrain it is laid as (PlaceFloor)."""
from __future__ import annotations

import re

from bake.room_rules.room_facts import reads, words
from bake.shared import dry_ground, vocab, wood_city

ROCK_FLOOR = "CAVERN"
LAND = ("FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS")
DUG = ("CAVERN", "TUNNEL")
SIDES = ("west", "north", "east", "south")
WET = vocab.terrain("water_and_under")
LAND_NAMES = (("mountains?", "MOUNTAINS"), ("peaks?", "MOUNTAINS"), ("crags?", "MOUNTAINS"), ("cliffs?", "MOUNTAINS"), ("ledges?", "MOUNTAINS"),
              ("rocks?", "MOUNTAINS"), ("ridges?", "MOUNTAINS"), ("hills?", "HILLS"), ("slopes?", "HILLS"), ("valley", "HILLS"), ("forest", "FOREST"),
              ("woods?", "FOREST"), ("meadows?", "FIELD"), ("fields?", "FIELD"), ("grass", "FIELD"))
LAND_NAME_RULES = [(re.compile(r"\b(?:%s)\b" % p, re.ASCII), t) for p, t in LAND_NAMES]
BUILT_FAMILIES = ("house", "tower", "keep")


class Floors:
    def __init__(self, catalogue, overlay, layout, facts=None):
        self.catalogue, self.layout = catalogue, layout
        self.facts = reads.Poured() if facts is None else facts
        rooms = overlay.rooms()
        self.rock_floors = {rid for rid, e in rooms.items() if isinstance(e, dict) and str(e.get("masonry", "")) == "natural"}
        self.open_skies = {rid for rid, e in rooms.items() if isinstance(e, dict) and str(e.get("sky", "")) == "open"}
        self.laid_floors = {rid for rid, e in rooms.items() if isinstance(e, dict) and isinstance(e.get("materials"), dict)
                            and str(e["materials"].get("floor_look", ""))}
        self.dry_rooms = dry_ground.stated(rooms)
        self._table = None

    @classmethod
    def held(cls, catalogue, layout, rock_floors, open_skies, laid_floors, dry_rooms, facts=None):
        """Floors over a catalogue that already holds its overlay's floor sets (MapCatalogue's rock_floors, open_skies, laid_floors, dry_rooms)."""
        made = cls.__new__(cls)
        made.catalogue, made.layout = catalogue, layout
        made.facts = reads.Poured() if facts is None else facts
        made.rock_floors, made.open_skies, made.laid_floors = set(rock_floors), set(open_skies), set(laid_floors)
        made.dry_rooms = dict(dry_rooms)
        made._table = None
        return made

    def table(self):
        if self._table is None:
            self._table = self.build()
        return self._table

    def terrain_of(self, rid):
        return self.facts.of("floor_terrain", rid, lambda: self.floor_terrain(rid))

    def floor_terrain(self, rid):
        reads.touch(rid)
        own = self.catalogue.field(rid, "terrain", "FIELD")
        if self.wet(rid):
            return dry_ground.LAID_WET
        if rid in self.rock_floors and (own not in WET or self.natural_terrain(rid)):
            return ROCK_FLOOR
        if own not in ("INDOORS", wood_city.CITY) and own not in dry_ground.WATERS:
            return own
        natural = self.natural_terrain(rid)
        return own if not natural else natural

    def built_space(self, rid):
        layout = self.layout
        space = layout.space_of(rid)
        if space == layout.WORLD or layout.family_of(space) not in BUILT_FAMILIES:
            return False
        for other in layout.space_rooms(space):
            if other != rid and other in self.catalogue.rooms and self.catalogue.field(other, "terrain") == "INDOORS" \
                    and not self.table_terrain(other):
                return True
        return False

    def table_terrain(self, rid):
        tables = self.table()
        reads.touch(rid)
        for entry in dict.__getitem__(self.catalogue.rooms, rid)["exits"].values() if dict.__contains__(self.catalogue.rooms, rid) else ():
            reads.touch_all(entry.get("outgoing", ()))
        found = tables["plain"].get(rid, "")
        if not found and rid in self.open_skies:
            found = tables["open"].get(rid, "")
        return found

    def water_terrain(self, rid, fallback=""):
        if self.wet(rid):
            return dry_ground.LAID_WET
        own = self.catalogue.field(rid, "terrain", fallback)
        return own if own != wood_city.CITY and own not in dry_ground.WATERS else self.natural_terrain(rid) or own

    def dry(self, rid):
        ground = self.dry_rooms.get(rid, "")
        return ground if ground in dry_ground.DRY and self.catalogue.field(rid, "terrain") in dry_ground.WATERS else ""

    def wet(self, rid):
        return dry_ground.laid_wet(self.dry_rooms.get(rid, ""), self.catalogue.field(rid, "terrain"))

    def natural_terrain(self, rid):
        return self.facts.of("natural_terrain", rid, lambda: self.laid_as(rid))

    def laid_as(self, rid):
        reads.touch(rid)
        if self.wet(rid):
            return ""
        if self.dry(rid):
            return self.way_land(self.catalogue.rooms[rid]["exits"])
        if rid in self.laid_floors:
            return ""
        if self.city_lawn(rid):
            return wood_city.GROUND
        found = self.table_terrain(rid)
        if found and self.catalogue.field(rid, "terrain") == "INDOORS" and self.built_space(rid):
            return ""
        return found

    def city_lawn(self, rid):
        space = self.layout.space_of(rid)
        if self.catalogue.field(rid, "terrain") != wood_city.CITY or space == self.layout.WORLD:
            return False
        terrains = [self.catalogue.field(other, "terrain") for other in self.layout.space_rooms(space) if other in self.catalogue.rooms]
        return wood_city.is_lawn(wood_city.CITY, self.catalogue.rooms[rid]["name"], terrains)

    def build(self):
        c = self.catalogue
        built, raised, beside = words.rx("place_floor.BUILT_NAME"), words.rx("place_floor.RAISED_NAME"), words.rx("place_floor.BESIDE_NAME")
        found, opened = {}, {}
        for rid, room in c.rooms.items():
            own = c.field(rid, "terrain")
            if own == "SHALLOW":
                if self.way_over_water(rid):
                    found[rid] = self.way_land(room["exits"])
                continue
            if not (own == "INDOORS" or (own in DUG and c.field(rid, "sundeath") == "SUNDEATH")):
                continue
            if c.undrawn(rid):
                continue
            natural = self.place_terrain(room["name"], room["exits"], built)
            if natural:
                found[rid] = natural if own == "INDOORS" else own
                continue
            name = "" if beside.search(room["name"].lower()) else room["name"]
            natural = self.place_terrain(name, room["exits"], raised)
            if natural:
                opened[rid] = natural if own == "INDOORS" else own
        return {"plain": found, "open": opened}

    def way_over_water(self, rid):
        c = self.catalogue
        if c.field(rid, "terrain") != "SHALLOW":
            return False
        room = c.rooms[rid]
        if not words.rx("place_floor.WAY_NAME").search(room["name"]):
            return False
        road = any("ROAD" in (room["exits"].get(side) or {}).get("flags", ()) for side in SIDES)
        return road and words.rx("place_floor.WATER_BELOW").search(c.field(rid, "description")) is not None

    def way_land(self, exits):
        c = self.catalogue
        counts = {}
        for side in SIDES:
            entry = exits.get(side)
            if not isinstance(entry, dict):
                continue
            for target in entry.get("outgoing", ()):
                theirs = c.field(target, "terrain") if target in c.rooms else ""
                if theirs in LAND:
                    counts[theirs] = counts.get(theirs, 0) + 1
        most = "FIELD"
        for terrain in LAND:
            if counts.get(terrain, 0) > counts.get(most, 0):
                most = terrain
        return most

    def place_terrain(self, name, exits, built):
        c = self.catalogue
        lower = name.lower()
        if built.search(lower):
            return ""
        counts, town = {}, 0
        for side in SIDES:
            entry = exits.get(side)
            if not isinstance(entry, dict):
                continue
            for target in entry.get("outgoing", ()):
                if target not in c.rooms:
                    continue
                theirs = c.field(target, "terrain")
                if theirs == "CITY":
                    town += 1
                elif theirs in LAND:
                    counts[theirs] = counts.get(theirs, 0) + 1
        land, most = 0, ""
        for terrain in LAND:
            count = counts.get(terrain, 0)
            land += count
            if count > counts.get(most, 0):
                most = terrain
        if town > land:
            return ""
        if land > 0:
            return most
        for rule, terrain in LAND_NAME_RULES:
            if rule.search(lower):
                return terrain
        return "MOUNTAINS"
