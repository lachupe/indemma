"""What is over a room: the one sky rule (SkyRule.OnLayout as RoomSky asked it), on the layout, water and sun read (Fable's
recommended answer to the sky question of 2026-12-06, pending the user's word: one reader, here, for every caller).

The water bodies are filled once over the whole map, in the map's order (prepare()), each from a room the rule asks the water about
(asks_water()). A body is every water room joined to it, whichever way the exits lead, so all its rooms have one answer whatever room
is asked first (FIX.2254); a body larger than WATER_ROOMS is no cave lake.

Memos as SkyRule.OnLayout keeps them: when the layout moves (the layout's beside_stamp(), OnLayout.beside_moved) the rooms' flanks and
every answer Godot asks afresh (ASKED_FRESH) are dropped; the rock, walled, pocket and water memos hold until forget() (SkyRule.forget,
as MapBuildings.configure calls it)."""
from __future__ import annotations

from bake.shared import keys as keys_mod, vocab
from bake.room_rules.room_facts import reads, words
from bake.room_rules.side_records import house_type

OPEN, ROOFED, UNDERGROUND = "open", "roofed", "underground"
SKIES = (OPEN, ROOFED, UNDERGROUND)
CAVE_TERRAIN = ("TUNNEL", "CAVERN")
TOWN_TERRAIN = vocab.terrain("town")
WATER_TERRAIN = tuple(vocab.terrain("water_and_under"))
INDOOR_TERRAIN = vocab.terrain("indoor")
WAYS = ("north", "east", "south", "west", "up", "down")
POCKET_ROOMS = 6
WATER_ROOMS = 80
OUTSIDE, POCKET, ROCK = 0, 1, 2
ASKED_FRESH = ("sky", "look_sky", "indoor", "under_rock", "roofed_words")


def terrain_sky(terrain):
    if terrain in CAVE_TERRAIN:
        return UNDERGROUND
    if terrain == "INDOORS":
        return ROOFED
    return OPEN


def open_words(said):
    if words.rx("sky_rule.OVERHEAD").search(said):
        return False
    return words.rx("sky_rule.OPEN_TOP").search(said) is not None


def stated_in(data, rid, area, terrain, field):
    own = data["rooms"].get(rid)
    if isinstance(own, dict) and field in own:
        return str(own[field])
    region = str(own["region"]) if isinstance(own, dict) and "region" in own else str(data["areas"].get(area, {}).get("region", ""))
    patch = data["regions"].get(region)
    if isinstance(patch, dict) and field in patch:
        return str(patch[field])
    patch = data["terrain"].get(terrain)
    if isinstance(patch, dict) and field in patch:
        return str(patch[field])
    return ""


class Sky:
    def __init__(self, catalogue, overlay, layout, facts=None):
        self.catalogue, self.overlay, self.layout = catalogue, overlay, layout
        self.facts = reads.Poured() if facts is None else facts
        self.forget()

    def forget(self):
        self._rock, self._walled, self._sealed, self._water, self._flanked = {}, [{}, {}, {}], {}, None, {}
        self._into = None
        self._beside_at = None
        self.facts.drop(ASKED_FRESH)

    def beside_moved(self):
        now = self.layout.beside_stamp()
        if now == self._beside_at:
            return
        self._beside_at = now
        self._flanked = {}
        self.facts.drop(ASKED_FRESH)

    def vessel_deck(self, rid):
        own = self.overlay.rooms().get(rid)
        front = own.get("waterfront") if isinstance(own, dict) else None
        return isinstance(front, dict) and str(front.get("kind", "")) == "vessel"

    def stated(self, rid, field):
        c = self.catalogue
        return stated_in(self.overlay.data, rid, c.field(rid, "area"), c.field(rid, "terrain", "FIELD"), field)

    def stated_sky(self, rid):
        return OPEN if self.vessel_deck(rid) else self.stated(rid, "sky")

    def environment(self, rid):
        return "outdoor" if self.vessel_deck(rid) else self.stated(rid, "environment")

    def own_stated(self, rid, field):
        own = self.overlay.rooms().get(rid)
        return str(own[field]) if isinstance(own, dict) and field in own else ""

    def terrain(self, rid):
        return self.catalogue.field(rid, "terrain", "FIELD")

    def sundeath(self, rid):
        return self.catalogue.field(rid, "sundeath", "")

    def deathtrap(self, rid):
        return self.catalogue.deathtrap(rid)

    def words(self, rid):
        return words.joined(self.catalogue, rid)

    def ways(self, rid):
        found = []
        for direction in WAYS:
            found.extend(self.catalogue.targets(rid, direction))
        return found

    def open_top(self, rid):
        return not self.catalogue.targets(rid, "up") and open_words(self.words(rid))

    def water_ways(self, rid):
        """The rooms `rid` leads to and those that lead to it: a body of water is one, whichever way its exits go."""
        if self._into is None:
            self._into = reads.unread(self._leading_in)
        return self.ways(rid) + self._into.get(rid, [])

    def _leading_in(self):
        into = {}
        for other in self.catalogue.rooms:
            for to in dict.fromkeys(self.ways(other)):
                into.setdefault(to, []).append(other)
        return into

    def every_way(self, rid):
        found = []
        for direction in self.catalogue.rooms[rid]["exits"]:
            found.extend(self.catalogue.targets(rid, direction))
        return found

    def sunlit(self, rid):
        return self.sundeath(rid) == "SUNDEATH"

    def open_by_hand(self, rid):
        held = getattr(self.catalogue, "keys", None)
        if isinstance(held, dict) and rid in held:
            key = str(held[rid])
        else:
            room = self.catalogue.rooms.get(rid, {})
            key = str(room.get("key") or keys_mod.room_key(rid, str(room.get("server_id") or "")))
        return bool(house_type.open_by_hand([key]))

    def sky_said(self, rid):
        return self.own_stated(rid, "sky") if self.sunlit(rid) else self.stated_sky(rid)

    def environment_said(self, rid):
        return self.own_stated(rid, "environment") if self.sunlit(rid) else self.environment(rid)

    def look_sky(self, rid):
        self.beside_moved()
        return self.facts.of("look_sky", rid, lambda: self._look_body(rid))

    def _look_body(self, rid):
        if self.open_by_hand(rid):
            return OPEN
        look = self.own_stated(rid, "look_sky")
        if look in SKIES:
            if self.sunlit(rid):
                return OPEN
            if not (look == OPEN and self.sundeath(rid) == "NO_SUNDEATH"):
                return look
        return self.sky(rid)

    def sky(self, rid):
        self.beside_moved()
        return self.facts.of("sky", rid, lambda: self._sky_body(rid))

    def _sky_body(self, rid):
        if self.open_by_hand(rid):
            return OPEN
        stated = self.sky_said(rid)
        if stated in SKIES:
            return stated
        if self.sunlit(rid) and self.environment_said(rid) != "interior":
            return OPEN
        ground = self.terrain(rid)
        if ground == "INDOORS" and self.deathtrap(rid):
            return self.deathtrap_sky(rid)
        if ground in CAVE_TERRAIN:
            return UNDERGROUND
        if ground in TOWN_TERRAIN:
            if self.under_rock(rid) or self.enclosed_by_rock(rid):
                return UNDERGROUND
            if self.roofed_words(rid):
                return ROOFED
        if self.built_indoor(rid):
            return ROOFED
        if ground in TOWN_TERRAIN and self.sealed_by_rock(rid):
            return UNDERGROUND
        if ground in WATER_TERRAIN and self.sunless_water(rid):
            return UNDERGROUND
        return OPEN

    def deathtrap_sky(self, rid):
        if self.sunlit(rid):
            return OPEN
        if self.under_rock(rid):
            return UNDERGROUND
        counts = {}
        for other in self.every_way(rid):
            if other != rid and not self.deathtrap(other):
                over = self.sky(other)
                counts[over] = counts.get(over, 0) + 1
        best = OPEN
        for kind in (UNDERGROUND, ROOFED):
            if counts.get(kind, 0) > counts.get(best, 0):
                best = kind
        return best

    def indoor(self, rid):
        self.beside_moved()
        return self.facts.of("indoor", rid, lambda: self.inside_of(rid, True))

    def built_indoor(self, rid):
        return self.inside_of(rid, False)

    def inside_of(self, rid, with_rock):
        if self.open_by_hand(rid):
            return False
        ground = self.terrain(rid)
        inside = ground in INDOOR_TERRAIN or (ground == "CITY" and self.sundeath(rid) == "NO_SUNDEATH")
        if inside and self.sky_said(rid) not in SKIES and not self.environment_said(rid) and self.open_top(rid):
            inside = False
        if ground == "INDOORS" and self.deathtrap(rid):
            inside = self.deathtrap_sky(rid) != OPEN
        elif with_rock and not inside and not self.sunlit(rid) and self.rock_over(rid):
            inside = True
        if self.sunlit(rid):
            inside = False
        said = self.environment_said(rid)
        return inside if not said else said == "interior"

    def rock_over(self, rid):
        stated = self.sky_said(rid)
        if stated in SKIES:
            return stated == UNDERGROUND
        ground = self.terrain(rid)
        if ground in TOWN_TERRAIN:
            return self.under_rock(rid) or self.enclosed_by_rock(rid) or self.sealed_by_rock(rid)
        return ground in WATER_TERRAIN and self.sunless_water(rid)

    def under_rock(self, rid):
        self.beside_moved()
        return self.facts.of("under_rock", rid, lambda: words.settings_rx("under_rock_words").search(self.words(rid)) is not None or self.flanked_by_rock(rid))

    def roofed_words(self, rid):
        self.beside_moved()
        return self.facts.of("roofed_words", rid, lambda: words.settings_rx("roofed_words").search(self.words(rid)) is not None or self.flanked_by_rock(rid))

    def flanked_by_rock(self, rid):
        self.beside_moved()
        return reads.memo(self._flanked, rid, lambda: self._flanked_body(rid))

    def _flanked_body(self, rid):
        rock = 0
        for side in range(4):
            for other in self.layout.beside(rid, side):
                if self.terrain(other) in CAVE_TERRAIN:
                    rock += 1
                    break
        return rock >= 2

    def rock_of(self, rid):
        return reads.memo(self._rock, rid, lambda: self._rock_body(rid))

    def _rock_body(self, rid):
        ground = self.terrain(rid)
        return not self.sunlit(rid) and (ground in CAVE_TERRAIN or (ground in TOWN_TERRAIN and self.under_rock(rid)))

    def enclosed_by_rock(self, rid, depth=2):
        return reads.memo(self._walled[max(0, min(depth, 2))], rid, lambda: self._enclosed_body(rid, depth))

    def _enclosed_body(self, rid, depth):
        found = False
        if self.terrain(rid) in TOWN_TERRAIN and self.sundeath(rid) != "SUNDEATH":
            rock = ground = 0
            seen = set()
            for other in self.ways(rid):
                if other in seen or other == rid:
                    continue
                seen.add(other)
                if self.rock_of(other) or (depth > 1 and self.enclosed_by_rock(other, depth - 1)):
                    rock += 1
                elif self.terrain(other) not in TOWN_TERRAIN:
                    ground += 1
            found = rock >= 2 and rock > ground
        return found

    def pocket_side(self, rid):
        said = self.sky_said(rid)
        if said == UNDERGROUND:
            return ROCK
        if said == OPEN:
            return OUTSIDE
        if not said and (self.rock_of(rid) or self.enclosed_by_rock(rid)):
            return ROCK
        if self.terrain(rid) in TOWN_TERRAIN and self.sundeath(rid) != "SUNDEATH":
            return POCKET
        return OUTSIDE

    def sealed_by_rock(self, rid):
        return reads.memo(self._sealed, rid, lambda: self.search_pocket(rid))

    def search_pocket(self, rid):
        if self.pocket_side(rid) != POCKET:
            return False
        group, queue, seen, rock, head = 1, [rid], {rid}, 0, 0
        while head < len(queue):
            at = queue[head]
            head += 1
            for other in self.ways(at):
                if other in seen:
                    continue
                seen.add(other)
                side = self.pocket_side(other)
                if side == ROCK:
                    rock += 1
                elif side == POCKET:
                    group += 1
                    if group > POCKET_ROOMS:
                        return False
                    queue.append(other)
                else:
                    return False
        return rock > 0

    def prepare(self):
        self._water, self._into = {}, None
        for other in self.catalogue.rooms:
            if self.asks_water(other) and other not in self._water:
                reads.begin()
                members = self._fill_water(other)
                found = frozenset(reads.end())
                for member in members:
                    self._water[member] = (self._water[member], found)

    def asks_water(self, rid):
        return self.terrain(rid) in WATER_TERRAIN and self.sky_said(rid) not in SKIES and not self.sunlit(rid)

    def sunless_water(self, rid):
        if self._water is None:
            self.prepare()
        reads.touch(rid)
        kept = self._water.get(rid)
        if kept is None:
            return False
        reads.touch_all(kept[1])
        return kept[0]

    def _fill_water(self, rid):
        self._water[rid] = False
        body, queue, seen = [rid], [rid], {rid}
        rock = ground = 0
        sunlit = self.water_says(rid) < 0
        head = 0
        while head < len(queue):
            at = queue[head]
            head += 1
            for other in self.water_ways(at):
                if other in seen:
                    continue
                seen.add(other)
                said = self.sky_said(other)
                if self.terrain(other) in WATER_TERRAIN and not said:
                    body.append(other)
                    queue.append(other)
                    sunlit = sunlit or self.water_says(other) < 0
                elif said == UNDERGROUND or (not said and (self.rock_of(other) or self.enclosed_by_rock(other))):
                    rock += 1
                elif said == OPEN or self.open_ground(other):
                    ground += 1
        whole = not sunlit and len(body) <= WATER_ROOMS and rock > 0 and ground == 0
        for member in body:
            says = self.water_says(member)
            self._water[member] = says >= 0 and (whole or (says > 0 and rock > 0 and not self.near_open(member)))
        return body

    def open_ground(self, rid):
        ground, sun = self.terrain(rid), self.sundeath(rid)
        if ground in WATER_TERRAIN:
            return sun == "SUNDEATH"
        if ground == "INDOORS" or ground in CAVE_TERRAIN:
            return False
        return not (ground == "CITY" and sun == "NO_SUNDEATH")

    def near_open(self, rid):
        for other in self.ways(rid):
            if self.terrain(other) not in WATER_TERRAIN:
                if self.open_ground(other) and not self.rock_of(other):
                    return True
                continue
            for far in self.ways(other):
                if self.terrain(far) not in WATER_TERRAIN and self.open_ground(far) and not self.rock_of(far):
                    return True
        return False

    def water_says(self, rid):
        if self.sundeath(rid) == "SUNDEATH":
            return -1
        return 1 if words.settings_rx("sunless_words").search(self.words(rid)) else 0
