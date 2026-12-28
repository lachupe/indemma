"""SpaceElevation (tools/found_gd/layout/space_elevation.gd): the heights of the rooms joined by ways up and down on one level, solved from the
words of their names and descriptions, the overlay's climbs and hand heights; the layout's state read, its realised rooms set aside
while it solves (LayoutSeat)."""
from __future__ import annotations

import math

from bake.layout_py import godot_math, ground_choice, layout_seat, map_layout, rect_index, terrain_facts, town_hill
from bake.layout_py.godot_values import PackedStringArray
from bake.layout_py.rule_views import Reads
from bake.room_rules.room_facts import sky as sky_mod, words as words_mod
from bake.shared import grid, relief_height, vocab, way_shape
from bake.shared import vec32 as v32

NEAR = 3
STOREY = grid.LEVEL_HEIGHT
RAMP = STOREY * 0.5
SAME = 0.05
GRID_WALK = 2.4
GRID_STEEP = 6.9
CLIFF = 5.0
HAND_REACH = 2.0 * grid.LEVEL_HEIGHT
KINDS = {
    "terrain": {"title": "outdoor terrain step", "raised": True},
    "ramp": {"title": "underground ramp", "raised": True},
    "shaft": {"title": "underground shaft", "raised": True},
    "tree": {"title": "tree", "raised": True},
    "cave": {"title": "cave mouth", "raised": True},
    "water": {"title": "water", "raised": True},
    "storey": {"title": "indoor storey left flat", "raised": False},
    "built": {"title": "built stair or wall in the open", "raised": False},
    "entrance": {"title": "building entrance up or down", "raised": False},
    "cellar": {"title": "cellar or crypt under a building", "raised": False},
    "roof": {"title": "roof or balcony", "raised": False},
}

RIDGE_CAP = 12
DISTINCT_NAME = 12
DISTINCT_RIDGE_NAME = 40
FAR_REACH = 16
FAR_ROUTE = 24
LEVEL_WEIGHT = 0.05
TOWER_CLIMB = HAND_REACH
LEDGE_OVERREACH = RAMP
MIN_STEP = 0.5
MIN_DRAWN_STEP = 1.5
RULE_LEDGES = True
EASE_RISE = 2.4
PATTERNS = {
    "ridge": r"\b(?:" + "|".join(("edge", "ridge", "crest", "ledge", "plateau", "top", "summit", "cliffs?", "scarp", "bluffs?", "rise", "hilltop", "heights", "tableland", "shelf")) + r")\b",
    "ramp": r"\b(?:ramps?|slopes?|sloping|inclines?|stairs?|steps|stairway|staircase|descends?|ascends?|climbs?)\b",
    "shaft": r"\b(?:shafts?|chimneys?|holes?|pits?|wells?|ladders?|ropes?|crevices?|fissures?|chutes?|trapdoors?)\b",
    "tree": r"\b(?:trees?|branch(?:es)?|boughs?|canopy|treetops?|trunk|flets?|talans?|oak|beech|pine|fir|mallorn|nest)\b",
    "tree_top": r"\b(?:crown|crowns|top of a (?:huge|massive|great|tall) \w+)\b",
    "built": r"\b(?:stairs?|staircase|stairway|steps|tower|towers|walls?|battlements?|ramparts?|parapets?|wall-walk|walkway|bridge|gatehouse)\b",
    "built_wall": r"\b(?:tower|towers|battlements?|ramparts?|parapets?|wall-walk|gatehouse|castle wall|city wall|town wall)\b",
    "rooftop": r"\b(?:roofs?|rooftops?|battlements?|parapets?|balcony|terrace|top|atop|platform|walkway|wall-walk|tower)\b",
    "crypt": r"\b(?:crypts?|tombs?|cellars?|basement|vaults?|barrows?|catacombs?|dungeons?|graves?|burial)\b",
    "water": r"\b(?:dive|diving|swim|swimming|surface|underwater|beneath the (?:water|surface)|river bed|riverbed|bottom of the (?:river|lake|pool))\b",
    "up": r"\b(?:up|upward|upwards|above|climb|climbs|climbing|ascend|ascends|rises?|top|atop|higher)\b",
    "down": r"\b(?:down|downward|downwards|below|beneath|descend|descends|drop|drops|foot|bottom|lower)\b",
    "north": r"\bnorth(?:ward|wards|ern)?\b",
    "south": r"\bsouth(?:ward|wards|ern)?\b",
    "east": r"\beast(?:ward|wards|ern)?\b",
    "west": r"\bwest(?:ward|wards|ern)?\b",
}
SIDES = map_layout.HORIZONTAL
OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north"}
OPEN, ROOFED, UNDERGROUND = sky_mod.OPEN, sky_mod.ROOFED, sky_mod.UNDERGROUND
CMP_EPSILON = 0.00001


def is_equal_approx(a, b):
    if a == b:
        return True
    tolerance = CMP_EPSILON * abs(a)
    if tolerance < CMP_EPSILON:
        tolerance = CMP_EPSILON
    return abs(a - b) < tolerance


def clampf(value, low, high):
    return low if value < low else high if value > high else value


def sentences(text):
    result = []
    start = 0
    for i, ch in enumerate(text):
        if ch in ".!?" and (i + 1 >= len(text) or text[i + 1] == " "):
            piece = words_mod.strip_edges(text[start:i + 1])
            if piece:
                result.append(piece)
            start = i + 1
    rest = words_mod.strip_edges(text[start:])
    if rest:
        result.append(rest)
    return result


def is_rule_ledge(pair):
    return "ledge" in pair and str(pair["ledge"].get("origin", "")) == "rule"


def add_equation(normal, right, upper, lower, value, weight):
    normal[upper][upper] += weight
    normal[lower][lower] += weight
    normal[upper][lower] -= weight
    normal[lower][upper] -= weight
    right[upper] += weight * value
    right[lower] -= weight * value


def solve_linear(matrix, values):
    n = len(values)
    a = [list(row) for row in matrix]
    b = list(values)
    for column in range(n):
        pivot = column
        for row in range(column + 1, n):
            if abs(a[row][column]) > abs(a[pivot][column]):
                pivot = row
        if abs(a[pivot][column]) < 1e-12:
            continue
        if pivot != column:
            a[pivot], a[column] = a[column], a[pivot]
            b[pivot], b[column] = b[column], b[pivot]
        top = a[column]
        for row in range(column + 1, n):
            factor = a[row][column] / top[column]
            if factor == 0.0:
                continue
            line = a[row]
            for k in range(column, n):
                line[k] -= factor * top[k]
            b[row] -= factor * b[column]
    x = [0.0] * n
    for row in range(n - 1, -1, -1):
        total = b[row]
        for k in range(row + 1, n):
            total -= a[row][k] * x[k]
        x[row] = total / a[row][row] if abs(a[row][row]) > 1e-12 else 0.0
    return x


def solve(catalogue, overlay, on, reads=None):
    work = Solver(catalogue, overlay, on, reads)
    drawn = map_layout.realised_any(on)
    if drawn:
        layout_seat.unrealise(on)
    result = work.run()
    if drawn:
        layout_seat.realise(on)
    result["ground"] = work.ground_at
    return result


def instance_grade(layout, rid, entry):
    ground = map_layout.drawn_frame(layout, map_layout.space_of(layout, rid))
    if ground == map_layout.WORLD or map_layout.space(layout, ground).get("parent", map_layout.WORLD) != map_layout.WORLD:
        return 0.0
    return float(entry.get("instance_grade", 0.0))


class Solver:
    def __init__(self, catalogue, overlay, layout, reads=None):
        self.catalogue = catalogue
        self.overlay = overlay
        self.layout = layout
        self.reads = reads if reads is not None else Reads(catalogue, overlay, layout)
        self.water_terrain = vocab.terrain("water_and_under")
        self.natural_terrain = vocab.terrain("natural")
        spec = vocab.table("step_words")["elevation"]
        self.default_step = float(spec["default"])
        self.steps = [(str(row["word"]), float(row["step"]), words_mod.compile_pattern(str(row["pattern"]))) for row in spec["rows"]]
        self.any_step = words_mod.compile_pattern("|".join("(?:%s)" % str(row["pattern"]) for row in spec["rows"]))
        self.words = {key: words_mod.compile_pattern(pattern) for key, pattern in PATTERNS.items()}
        self.names = {}
        self.skies = {}
        self.texts = {}
        self.cut = {}
        self.lowered = {}
        self.member_of = {}
        self.counts = {}
        self.climbs = {}
        self.climb_pairs = {}
        self.hand_stands = {}
        self.climbed = frozenset(way_shape.names("climbed"))

    def of_room(self, rid, direction):
        return map_layout.of_room(self.layout, rid, direction)

    def ground_under(self, rid):
        return ground_choice.ground_under(self.layout, rid)

    def room_floor(self, rid):
        return ground_choice.room_floor(self.layout, rid)

    def run(self):
        for rid in self.catalogue.rooms:
            name = str(self.catalogue.rooms[rid].get("name", ""))
            self.names[name] = self.names.get(name, 0) + 1
        self.read_climbs()
        pairs = self.find_pairs()
        self.counts["ms_pairs"] = 0
        solved_pairs = [pair for pair in pairs if not bool(pair.get("grid", False))]
        groups = self.group_pairs(solved_pairs)
        self.counts["ms_words"] = 0
        heights = {}
        records = {}
        for group in groups:
            self.solve_group(group, heights, records)
        self.raise_decks(groups, heights, records)
        self.apply_hand(heights, records)
        self.apply_hillsides(heights, records)
        self.stand_climbs(heights)
        ways = self.border_ways(pairs, heights)
        low = self.under_drawn_step(pairs, heights)
        counts = self.counts
        counts["under_drawn_step"] = len(low)
        counts["under_drawn_step_pairs"] = low
        counts["groups"] = len(groups)
        raised = 0
        kinds = {}
        for group in groups:
            kinds[group["kind"]] = kinds.get(group["kind"], 0) + 1
            if bool(group["raised"]):
                raised += 1
        counts["raised_groups"] = raised
        counts["groups_by_kind"] = kinds
        counts["rooms_off_level"] = len(heights)
        counts["border_ways"] = len(ways)
        counts["ms"] = 0
        return {"heights": heights, "records": records, "groups": groups, "ways": ways, "counts": counts, "hand_stands": self.hand_stands}

    def stand_climbs(self, heights):
        for key, low in self.climb_pairs.items():
            high = next(rid for rid in key.split("|") if rid != low)
            rise = self.ground_under(high) + float(heights.get(high, 0.0)) - self.ground_under(low) - float(heights.get(low, 0.0))
            self.hand_stands.setdefault(low, {})["climb"] = godot_math.snappedf(rise, 0.01)

    def under_drawn_step(self, pairs, heights):
        found = []
        for pair in pairs:
            lower = pair["lower"]
            upper = pair["upper"]
            if not bool(pair["adjacent"]) or map_layout.frame_of(self.layout, lower) != map_layout.WORLD \
                    or self.sky_of(lower) != OPEN or self.sky_of(upper) != OPEN:
                continue
            rise = self.ground_under(upper) + float(heights.get(upper, 0.0)) - self.ground_under(lower) - float(heights.get(lower, 0.0))
            if rise < MIN_DRAWN_STEP - SAME:
                found.append(lower + "|" + upper)
        return found

    def read_climbs(self):
        self.climbs.clear()
        self.climb_pairs.clear()
        if self.overlay is None:
            return
        rooms = self.overlay.data.get("rooms", {})
        for rid in rooms:
            entry = rooms[rid].get("climb")
            if not isinstance(entry, dict) or rid not in self.catalogue.rooms:
                continue
            upper = ""
            for target in self.of_room(rid, "up"):
                if target in self.catalogue.rooms and target != rid:
                    upper = target
                    break
            if not upper:
                continue
            self.climbs[rid] = entry
            self.climb_pairs[(rid + "|" + upper) if int(rid) < int(upper) else (upper + "|" + rid)] = rid
        self.counts["climbs"] = len(self.climbs)

    def ledge_shape(self, pair, rise):
        entry = pair["ledge"]
        kind = str(entry.get("kind", ""))
        if kind in ("slope", "bank") or (not kind and rise <= EASE_RISE):
            return {"eased": True, "kind": "slope" if not kind else kind, "by": "hand" if kind else "rise"}
        return {"ledge": True, "kind": kind if kind else "path", "by": "hand" if kind else "rise"}

    def side_between(self, a, b):
        layout = self.layout
        offset = godot_math.sub3i(map_layout.cell_of(layout, b), map_layout.cell_of(layout, a))
        if offset.x != 0 or offset.y != 0:
            flat = (offset.x, offset.y, 0)
            return map_layout.OFFSETS.index(flat) if flat in map_layout.OFFSETS else -1
        own = map_layout.rect_of(layout, a)
        other = map_layout.rect_of(layout, b)
        for side in range(4):
            if rect_index.stands_across(own, other, side):
                return side
        return -1

    def shape_ledge(self, pair, heights):
        lower = pair["lower"]
        upper = pair["upper"]
        rise = self.ground_under(upper) + float(heights.get(upper, 0.0)) - self.ground_under(lower) - float(heights.get(lower, 0.0))
        side = self.side_between(lower, upper)
        if rise <= SAME or side < 0 or upper in self.of_room(lower, SIDES[side]) or lower in self.of_room(upper, SIDES[(side + 2) % 4]):
            return
        pair["ledge_shape"] = self.ledge_shape(pair, godot_math.snappedf(rise, 0.01))

    def find_pairs(self):
        layout = self.layout
        catalogue = self.catalogue
        by_key = {}
        special = crossings = storeys = world = stated = 0
        states = {}
        for rid in catalogue.rooms:
            exits = catalogue.rooms[rid]["exits"]
            for direction in ("up", "down"):
                entry = exits.get(direction, {})
                if "EXIT" not in entry.get("flags", []):
                    continue
                flags = entry["flags"]
                for target in entry.get("outgoing", []):
                    to = str(target)
                    if to == rid or to not in catalogue.rooms:
                        continue
                    frame = map_layout.frame_of(layout, rid)
                    if map_layout.frame_of(layout, to) != frame:
                        crossings += 1
                        continue
                    grid_pair = frame == map_layout.WORLD
                    if grid_pair:
                        world += 1
                        if map_layout.storey_of(layout, rid) != 0 or map_layout.storey_of(layout, to) != 0:
                            continue
                    if frame not in states:
                        states[frame] = frame != map_layout.WORLD \
                            and str(map_layout.space(layout, frame).get("entry", {}).get("heights", "")) == "stated"
                    if states[frame]:
                        stated += 1
                        continue
                    here = map_layout.cell_of(layout, rid)
                    there = map_layout.cell_of(layout, to)
                    if here.z != there.z:
                        storeys += 1
                        continue
                    apart = max(abs(there.x - here.x), abs(there.y - here.y))
                    shared_cell = apart == 0 and self.side_between(rid, to) >= 0
                    if shared_cell:
                        apart = 1
                    if apart < 1 or apart > FAR_REACH:
                        continue
                    if "RANDOM" in flags or "SPECIAL" in flags:
                        special += 1
                        continue
                    low = rid if int(rid) < int(to) else to
                    high = to if low == rid else rid
                    key = low + "|" + high
                    if grid_pair and (apart != 1 or "EXIT" not in flags):
                        continue
                    if key not in by_key:
                        by_key[key] = {"a": low, "b": high, "ways": [], "distance": apart, "grid": grid_pair,
                                       "adjacent": abs(there.x - here.x) + abs(there.y - here.y) == 1 or shared_cell}
                    by_key[key]["ways"].append({"from": rid, "dir": direction, "to": to, "door": str(entry.get("door_name", "")),
                                                "flags": list(flags)})
        counts = self.counts
        counts["crossings"] = crossings
        counts["world_frame"] = world
        counts["other_levels"] = storeys
        counts["stated_heights"] = stated
        counts["special_exits"] = special
        pairs = []
        mazes = rule_ledges = far_paired = far_left = 0
        for key in sorted(by_key):
            pair = by_key[key]
            along = self.along_ground(str(pair["a"]), str(pair["b"]))
            pair["along"] = along
            self.orient(pair)
            if bool(pair.get("grid", False)):
                form = self.grid_ledge(pair, along)
                if not form:
                    continue
                pair["ledge"] = form
                pairs.append(pair)
                continue
            if int(pair["distance"]) > NEAR:
                if not self.far_apart(pair, along):
                    far_left += 1
                    continue
                pair["far"] = True
                far_paired += 1
            if key in self.climb_pairs and bool(pair["adjacent"]) and str(pair["lower"]) == self.climb_pairs[key]:
                pair["ledge"] = self.climbs[self.climb_pairs[key]]
            elif not along and self.rule_ledge(pair):
                pair["ledge"] = {"origin": "rule"}
                rule_ledges += 1
            if len(along) >= 3:
                mazes += 1
                continue
            pairs.append(pair)
        counts["far_paired"] = far_paired
        counts["far_left"] = far_left
        counts["rule_ledges"] = rule_ledges
        counts["pairs"] = len(pairs)
        counts["mazes"] = mazes
        return pairs

    def far_apart(self, pair, along):
        if along:
            return False
        for way in pair["ways"]:
            if "RANDOM" in way["flags"] or "SPECIAL" in way["flags"]:
                return False
        lower = pair["lower"]
        upper = pair["upper"]
        if self.ground_under(upper) - self.ground_under(lower) >= MIN_STEP:
            return False
        frame = map_layout.frame_of(self.layout, lower)
        seen = {lower: True}
        ring = [lower]
        for _ in range(FAR_ROUTE):
            following = []
            for room in ring:
                for direction in SIDES:
                    for other in self.of_room(room, direction):
                        if other == upper:
                            return False
                        if other in seen or other not in self.catalogue.rooms or map_layout.frame_of(self.layout, other) != frame:
                            continue
                        seen[other] = True
                        following.append(other)
            if not following:
                break
            ring = following
        return True

    def grid_ledge(self, pair, along):
        if not bool(pair["adjacent"]):
            return {}
        lower = pair["lower"]
        upper = pair["upper"]
        key = str(pair["a"]) + "|" + str(pair["b"])
        if key in self.climb_pairs and str(pair["lower"]) == self.climb_pairs[key]:
            return self.climbs[self.climb_pairs[key]]
        if along:
            return {}
        rise = self.room_floor(upper) - self.room_floor(lower)
        if rise <= SAME:
            return {}
        if rise <= GRID_WALK:
            return {"kind": "slope", "origin": "grid"}
        if rise <= GRID_STEEP:
            return {"kind": "stairs", "origin": "grid"}
        return {"origin": "rule"}

    def rule_ledge(self, pair):
        if not RULE_LEDGES or not bool(pair["adjacent"]):
            return False
        lower = pair["lower"]
        upper = pair["upper"]
        if map_layout.frame_of(self.layout, lower) != map_layout.WORLD or map_layout.frame_of(self.layout, upper) != map_layout.WORLD:
            return False
        if self.sky_of(lower) != OPEN or self.sky_of(upper) != OPEN:
            return False
        if self.field(lower, "terrain", "FIELD") in self.water_terrain or self.field(upper, "terrain", "FIELD") in self.water_terrain:
            return False
        if self.overlay is not None:
            rooms = self.overlay.data.get("rooms", {})
            for room in (lower, upper):
                entry = rooms.get(room)
                if isinstance(entry, dict) and "climb" in entry and entry["climb"] is None:
                    return False
        for way in pair["ways"]:
            if self.way_kind(str(way["from"]), str(way["dir"])) in self.climbed:
                return False
        return self.classify(pair) == "terrain"

    def way_kind(self, rid, direction):
        raise NotImplementedError("RoomWays.way_of over the layout state is the G6 port (bake/ways/kinds.py way_of)")

    def along_ground(self, a, b):
        found = []
        for direction in SIDES:
            if b in self.of_room(a, direction) and direction not in found:
                found.append(direction)
            back = OPPOSITE[direction]
            if a in self.of_room(b, direction) and back not in found:
                found.append(back)
        return found

    def orient(self, pair):
        votes = {}
        for way in pair["ways"]:
            higher = str(way["to"]) if way["dir"] == "up" else str(way["from"])
            votes[higher] = votes.get(higher, 0) + 1
        upper = ""
        for room in votes:
            if not upper or votes[room] > votes[upper] or (votes[room] == votes[upper] and int(room) < int(upper)):
                upper = room
        pair["upper"] = upper
        pair["lower"] = str(pair["b"]) if upper == str(pair["a"]) else str(pair["a"])
        pair["contradiction"] = len(votes) > 1

    def group_pairs(self, pairs):
        links = {}
        for index, pair in enumerate(pairs):
            for room in (str(pair["a"]), str(pair["b"])):
                links.setdefault(room, []).append(index)
        seen = {}
        groups = []
        raised = []
        for start in sorted(links, key=int):
            if start in seen:
                continue
            rooms = [start]
            seen[start] = True
            used = {}
            head = 0
            while head < len(rooms):
                room = rooms[head]
                head += 1
                for index in links[room]:
                    used[index] = True
                    for other in (str(pairs[index]["a"]), str(pairs[index]["b"])):
                        if other not in seen:
                            seen[other] = True
                            rooms.append(other)
            rooms.sort(key=int)
            members = [pairs[index] for index in sorted(used)]
            group = {"id": "step:" + rooms[0], "rooms": rooms, "pairs": members, "ridge": [], "heights": {}, "why": []}
            for room in rooms:
                self.member_of[room] = len(groups)
            for pair in members:
                self.describe_pair(pair)
                pair["raised"] = False
                pair["against_land"] = False
            group["kind"] = self.kind_of_group(members)
            group["title"] = str(KINDS[group["kind"]]["title"])
            group["raised"] = bool(KINDS[group["kind"]]["raised"])
            if group["kind"] == "built":
                group["raised"] = True
                group["in_place"] = True
                group["title"] = "built stair or wall no space stacks, raised in place"
            if not bool(group["raised"]):
                for pair in members:
                    if is_rule_ledge(pair):
                        del pair["ledge"]
                        self.counts["rule_ledges_dropped"] = self.counts.get("rule_ledges_dropped", 0) + 1
                        group["why"].append("the way up from %s to %s would be a ledge by the map-wide rule, but its group is %s: none" % (
                            self.room_name(str(pair["lower"])), self.room_name(str(pair["upper"])), group["title"]))
            for pair in members:
                if bool(group["raised"]):
                    raised.append(pair)
                else:
                    pair["words"] = ["none", STOREY, "", ""]
                    pair["sentence_lower"] = ""
                    pair["sentence_upper"] = ""
            groups.append(group)
        for pair in raised:
            self.read_words(pair)
        return groups

    def describe_pair(self, pair):
        low = pair["lower"]
        high = pair["upper"]
        pair["side"] = self.side_toward(low, high)
        pair["back"] = self.side_toward(high, low)
        pair["kind"] = self.classify(pair)
        pair["doors"] = PackedStringArray(str(way["door"]) for way in pair["ways"] if str(way["door"]))

    def read_words(self, pair):
        low = pair["lower"]
        high = pair["upper"]
        pair["sentence_lower"] = self.best_sentence(low, str(pair["side"]), True)
        pair["sentence_upper"] = self.best_sentence(high, str(pair["back"]), False)
        doors = pair["doors"]
        near = self.normalize(" . ".join([self.name_of(low), self.name_of(high), pair["sentence_lower"], pair["sentence_upper"], " ".join(doors)]))
        pair["words"] = ["none", self.default_step, "", ""]
        for word, step, pattern in self.steps:
            found = pattern.search(near)
            if found is not None:
                pair["words"] = [word, step, found.group(0), "the names, the sentences about the rise or the door"]
                return
        far = self.text_of(low) + " " + self.text_of(high)
        for word, step, pattern in self.steps:
            found = pattern.search(far)
            if found is not None:
                pair["words"] = [word, step, found.group(0), "the descriptions"]
                return

    def classify(self, pair):
        low = pair["lower"]
        high = pair["upper"]
        sky_low = self.sky_of(low)
        sky_high = self.sky_of(high)
        terrain_low = self.field(low, "terrain", "FIELD")
        terrain_high = self.field(high, "terrain", "FIELD")
        if "ledge" in pair:
            return "terrain"
        both_names = self.normalize(self.name_of(high) + " . " + self.name_of(low))
        both_texts = self.text_of(low) + " " + self.text_of(high)
        if (terrain_low in self.water_terrain and terrain_high in self.water_terrain) or "UNDERWATER" in (terrain_low, terrain_high) \
                or self.said("water", both_names):
            return "water"
        if (self.said("tree", self.low_name(high)) or self.said("tree", self.low_name(low)) or self.said("tree_top", self.low_name(high))) \
                and self.reads.up_a_tree(high):
            return "tree"
        natural = terrain_low in self.natural_terrain and terrain_high in self.natural_terrain
        open_road = terrain_low == "ROAD" and terrain_high == "ROAD" and sky_low == OPEN and sky_high == OPEN \
            and not self.said("built_wall", both_names)
        if ((terrain_low in ("CITY", "ROAD") and terrain_high in ("CITY", "ROAD")) or self.said("built_wall", both_names)
                or (self.said("built", both_names) and not natural)) and not open_road:
            if sky_low != UNDERGROUND and sky_high != UNDERGROUND:
                return "built"
        if sky_low == UNDERGROUND and sky_high == UNDERGROUND:
            if self.said("shaft", both_names) or (self.said("shaft", both_texts) and not self.said("ramp", both_texts)):
                return "shaft"
            return "ramp"
        if sky_low == ROOFED and sky_high == ROOFED:
            return "storey"
        if ROOFED in (sky_low, sky_high) and OPEN in (sky_low, sky_high):
            if sky_low == ROOFED and self.said("rooftop", self.low_name(high)):
                return "roof"
            if sky_low == ROOFED and self.said("crypt", self.low_name(low)):
                return "cellar"
            return "entrance"
        if UNDERGROUND in (sky_low, sky_high) and OPEN in (sky_low, sky_high):
            return "cave"
        if UNDERGROUND in (sky_low, sky_high):
            return "cellar"
        return "terrain"

    def kind_of_group(self, members):
        tally = {}
        for pair in members:
            tally[pair["kind"]] = tally.get(pair["kind"], 0) + 1
        best = ""
        for kind in KINDS:
            if kind in tally and (not best or tally[kind] > tally[best]):
                best = kind
        if "tree" in tally:
            return "tree"
        ledged = ruled = False
        for pair in members:
            if "ledge" in pair:
                if is_rule_ledge(pair):
                    ruled = True
                else:
                    ledged = True
        if "built" in tally and best == "terrain" and not ledged and not ruled:
            return "built"
        if ledged and not bool(KINDS[best]["raised"]):
            return "terrain"
        return best

    def solve_group(self, group, heights, records):
        layout = self.layout
        kind = group["kind"]
        rooms = list(group["rooms"])
        if not bool(group["raised"]):
            group["why"].append("a whole storey of a building (%s): left for a local space to stack" % group["title"])
            return
        index = {room: i for i, room in enumerate(rooms)}
        n = len(rooms)
        normal = [[0.0] * n for _ in range(n)]
        right = [0.0] * n
        strongest = group["pairs"][0]
        for pair in group["pairs"]:
            if self.word_rank(pair) < self.word_rank(strongest):
                strongest = pair
        group["words_from"] = [strongest["lower"], strongest["upper"]]
        step = self.step_of(kind, strongest)
        if bool(group.get("in_place", False)) and step < MIN_DRAWN_STEP:
            strongest["step_by"] = "%s; a built stair raised in place: at least %.2f" % (strongest["step_by"], MIN_DRAWN_STEP)
            step = MIN_DRAWN_STEP
        ledged = False
        why = group["why"]
        for pair in group["pairs"]:
            pair["step"] = step
            pair["step_by"] = strongest["step_by"]
            if is_rule_ledge(pair):
                rise = max(step, MIN_DRAWN_STEP)
                pair["step_by"] = "a ledge by the map-wide rule (FIX.125): %s, at least %.2f" % (pair["step_by"], MIN_DRAWN_STEP)
                pair["ledge"]["rise"] = godot_math.snappedf(rise, 0.01)
                pair["step"] = float(pair["ledge"]["rise"])
                why.append("the way up from %s to %s is a ledge by the map-wide rule, rising %.2f: a face between them" % (
                    self.room_name(str(pair["lower"])), self.room_name(str(pair["upper"])), float(pair["step"])))
            elif "ledge" in pair:
                ledged = True
                pair["step"] = float(pair["ledge"]["rise"])
                pair["step_by"] = "a ledge: the rise %.2f its entry in the overlay asks for" % float(pair["step"])
            land = self.ground_under(str(pair["upper"])) - self.ground_under(str(pair["lower"]))
            pair_step = float(pair["step"])
            reach = HAND_REACH
            if "ledge" in pair and not is_rule_ledge(pair):
                reach = clampf(MIN_DRAWN_STEP - land, HAND_REACH, HAND_REACH + LEDGE_OVERREACH)
            if "ledge" in pair:
                pair["wanted"] = godot_math.snappedf(clampf(pair_step - land, 0.0, reach), 0.01)
                pair["against_land"] = reach + land < MIN_STEP
            else:
                pair["wanted"] = godot_math.snappedf(max(pair_step - land, 0.0), 0.01)
                pair["against_land"] = float(pair["wanted"]) > HAND_REACH
            if pair_step - land > reach and not bool(pair["against_land"]):
                why.append("the land under %s stands %.2f over %s, which is up: raised as far as %s, %.2f, and a step of %.2f left" % (
                    self.room_name(str(pair["lower"])), -land, self.room_name(str(pair["upper"])),
                    "a hand reaches" if reach <= HAND_REACH else "a ledge's least step asks", reach, reach + land))
            if bool(pair["against_land"]):
                why.append("the land under %s stands %.2f over %s, which is up: no raising reaches it" % (
                    self.room_name(str(pair["lower"])), -land, self.room_name(str(pair["upper"]))))
                continue
            add_equation(normal, right, index[str(pair["upper"])], index[str(pair["lower"])], float(pair["wanted"]), 1.0)
        level = []
        paired = {}
        for pair in group["pairs"]:
            paired[str(pair["a"]) + "|" + str(pair["b"])] = True
        for room in rooms:
            for direction in SIDES:
                for other in self.of_room(room, direction):
                    if other not in index or other == room:
                        continue
                    low = room if int(room) < int(other) else other
                    high = other if low == room else room
                    key = low + "|" + high
                    if key in paired:
                        continue
                    paired[key] = True
                    level.append([room, direction, other])
                    add_equation(normal, right, index[room], index[other], 0.0, LEVEL_WEIGHT)
        normal[0][0] += 0.0001
        solved = solve_linear(normal, right)
        touching = []
        for room in rooms:
            for direction in SIDES:
                for other in self.of_room(room, direction):
                    if other not in index and map_layout.frame_of(layout, other) == map_layout.frame_of(layout, room) and room not in touching:
                        touching.append(room)
        ground = []
        for room in rooms:
            if kind == "water":
                if self.field(room, "terrain", "") != "UNDERWATER":
                    ground.append(room)
            elif kind == "cave":
                if self.sky_of(room) == OPEN:
                    ground.append(room)
            elif kind == "tree":
                if not self.said("tree", self.low_name(room)) and not self.said("tree_top", self.low_name(room)):
                    ground.append(room)
        standing = ground if ground else (touching if touching else rooms)
        base = math.inf
        for room in standing:
            base = min(base, solved[index[room]])
        result = {}
        lowest = math.inf
        highest = -math.inf
        for room in rooms:
            result[room] = godot_math.snappedf(solved[index[room]] - base, 0.01)
            lowest = min(lowest, float(result[room]))
            highest = max(highest, float(result[room]))
        if not ledged and highest - lowest > TOWER_CLIMB + SAME:
            group["raised"] = False
            why.append("rises %.1f over its %d rooms, more than two storeys: a stack of storeys for a local space, left on its level"
                       % (highest - lowest, len(rooms)))
            for pair in group["pairs"]:
                pair["tower"] = True
            return
        far = any(bool(pair.get("far", False)) for pair in group["pairs"])
        unclosed = False
        for pair in group["pairs"]:
            if not bool(pair["against_land"]) and abs(float(result[str(pair["upper"])]) - float(result[str(pair["lower"])]) - float(pair["wanted"])) > 0.1:
                unclosed = True
        if far or unclosed:
            for link in level:
                apart = abs(float(result[str(link[0])]) - float(result[str(link[2])]))
                if apart > CLIFF:
                    group["raised"] = False
                    why.append("its ways up and down do not close: %s %s to %s would join two heights %.2f apart along the ground; left on its level"
                               % (self.room_name(str(link[0])), link[1], self.room_name(str(link[2])), apart))
                    return
        group["standing"] = list(standing)
        group["standing_by"] = ("its surface" if kind == "water" else "its open ground" if kind == "cave" else "the ground under the tree") \
            if ground else ("its lowest room opening onto the level world" if touching else "its lowest room")
        for pair in group["pairs"]:
            pair["raised"] = True
            got = float(result[str(pair["upper"])]) - float(result[str(pair["lower"])])
            pair["got"] = godot_math.snappedf(got, 0.01)
            if not bool(pair["against_land"]) and abs(got - float(pair["wanted"])) > SAME:
                why.append("the way up from %s to %s is raised %.2f, not its %.2f: the ways round the group do not close"
                           % (self.room_name(str(pair["lower"])), self.room_name(str(pair["upper"])), got, float(pair["wanted"])))
            if bool(pair["contradiction"]):
                why.append("%s and %s each say the other is up: the more of their ways won" % (
                    self.room_name(str(pair["a"])), self.room_name(str(pair["b"]))))
        for link in level:
            apart = abs(float(result[str(link[0])]) - float(result[str(link[2])]))
            if apart > SAME:
                why.append("%s %s to %s joins two heights %.2f apart along the ground: a ramp" % (
                    self.room_name(str(link[0])), link[1], self.room_name(str(link[2])), apart))
        group["heights"] = result
        for room in rooms:
            height = result[room]
            if abs(height) > SAME:
                heights[room] = height
            records[room] = {"height": height, "derived": height, "origin": self.origin_of(group, room),
                             "evidence": self.evidence_of(group, room, height), "group": group["id"], "kind": kind}
        for pair in group["pairs"]:
            notes = []
            if is_rule_ledge(pair):
                notes.append("the way up from %s to %s is a ledge by the map-wide rule, rising %.2f" % (
                    self.room_name(str(pair["lower"])), self.room_name(str(pair["upper"])), float(pair["step"])))
            if not notes:
                continue
            for room in (str(pair["lower"]), str(pair["upper"])):
                records[room]["evidence"] = "%s; %s" % (records[room]["evidence"], "; ".join(notes))
        self.raise_ridge(group, heights, records)

    def word_rank(self, pair):
        for rank, row in enumerate(self.steps):
            if str(row[0]) == str(pair["words"][0]):
                return rank
        return len(self.steps)

    def step_of(self, kind, pair):
        if kind == "ramp":
            pair["step_by"] = "a ramp under rock: half a storey"
            return RAMP
        if kind == "shaft":
            pair["step_by"] = "a shaft under rock: a whole storey"
            return STOREY
        if kind == "tree":
            pair["step_by"] = "a platform up in the tree: a whole storey over the ground"
            return STOREY
        found = pair["words"]
        if str(found[0]) == "none":
            pair["step_by"] = "the words say nothing of the rise: the default"
        else:
            pair["step_by"] = "%s ('%s', in %s of %s and %s)" % (found[0], found[2], found[3], self.room_name(str(pair["lower"])),
                                                                self.room_name(str(pair["upper"])))
        return float(found[1])

    def origin_of(self, group, room):
        if abs(float(group["heights"].get(room, 0.0))) <= SAME:
            return "rule"
        for pair in group["pairs"]:
            if str(pair["upper"]) == room or str(pair["lower"]) == room:
                if str(pair["words"][0]) != "none" and str(group["kind"]) in ("terrain", "cave", "water"):
                    return "words"
        return "rule"

    def evidence_of(self, group, room, height):
        if abs(height) <= SAME:
            return "%s: stands at the level's height, as %s of a group of %d" % (group["title"], group["standing_by"], len(group["rooms"]))
        for pair in group["pairs"]:
            if str(pair["upper"]) != room and str(pair["lower"]) != room:
                continue
            other = str(pair["lower"]) if str(pair["upper"]) == room else str(pair["upper"])
            sentence = str(pair["sentence_lower"]) if str(pair["sentence_lower"]) else str(pair["sentence_upper"])
            if len(sentence) > 150:
                sentence = sentence[:147] + "..."
            return "%s: %s %.2f %s %s; the step %.2f is %s%s" % (group["title"], "raised" if height > 0.0 else "sunk",
                                                                abs(height), "over" if str(pair["upper"]) == room else "under",
                                                                self.room_name(other), float(pair["step"]), pair["step_by"],
                                                                (": “%s”" % sentence) if sentence else "")
        return "%s: %.2f off the level" % (group["title"], height)

    def raise_ridge(self, group, heights, records):
        layout = self.layout
        result = group["heights"]

        def before(a, b):
            return float(result[a]) > float(result[b]) or (is_equal_approx(float(result[a]), float(result[b])) and int(a) < int(b))

        rooms = godot_math.sorted_by(group["rooms"], before)
        ridge = group["ridge"]
        for room in rooms:
            height = result[room]
            if height <= SAME:
                continue
            name = self.name_of(room)
            many = self.names.get(name, 0)
            if not name or not (many <= DISTINCT_NAME or (self.said("ridge", self.low_name(room)) and many <= DISTINCT_RIDGE_NAME)):
                continue
            queue = [room]
            while queue and len(ridge) < RIDGE_CAP:
                at = queue.pop()
                for direction in SIDES:
                    for other in self.of_room(at, direction):
                        if len(ridge) >= RIDGE_CAP:
                            break
                        if other in rooms or other in ridge or other in self.member_of or other in heights or self.name_of(other) != name:
                            continue
                        if map_layout.frame_of(layout, other) != map_layout.frame_of(layout, room) \
                                or map_layout.cell_of(layout, other).z != map_layout.cell_of(layout, room).z:
                            continue
                        lift = height
                        if lift <= SAME:
                            continue
                        ridge.append(other)
                        queue.append(other)
                        heights[other] = lift
                        result[other] = lift
                        records[other] = {"height": lift, "derived": lift, "origin": "ridge", "group": group["id"], "kind": group["kind"],
                                          "evidence": "%s: raised %.2f with %s, the same name joined along the ground" % (
                                              group["title"], lift, self.room_name(room))}

    def raise_decks(self, groups, heights, records):
        layout = self.layout
        bridges = dict.fromkeys(layout.land.bridges, True)
        seen = {}
        for start in bridges:
            if start in seen or abs(float(heights.get(start, 0.0))) <= SAME:
                continue
            chain = [start]
            seen[start] = True
            head = 0
            while head < len(chain):
                room = chain[head]
                head += 1
                for direction in SIDES:
                    back = OPPOSITE[direction]
                    for other in bridges:
                        if other in seen or map_layout.frame_of(layout, other) != map_layout.frame_of(layout, room) \
                                or map_layout.cell_of(layout, other).z != map_layout.cell_of(layout, room).z:
                            continue
                        if other in self.of_room(room, direction) or room in self.of_room(other, back):
                            seen[other] = True
                            chain.append(other)
            if len(chain) < 2:
                continue
            top = chain[0]
            for room in chain:
                if float(heights.get(room, 0.0)) > float(heights.get(top, 0.0)):
                    top = room
            height = float(heights.get(top, 0.0))
            if height <= SAME:
                continue
            for room in chain:
                was = float(heights.get(room, 0.0))
                if was >= height - SAME:
                    continue
                said = "raised %.2f with %s: bridges joined end to end are one deck" % (height, self.room_name(top))
                heights[room] = height
                record = records.get(room, {})
                if not record:
                    source = records.get(top, {})
                    record = {"derived": height, "origin": "deck", "group": source.get("group", ""), "kind": source.get("kind", ""), "evidence": said}
                else:
                    record["evidence"] = "%s; %s" % (record.get("evidence", ""), said)
                    if room in self.member_of:
                        groups[self.member_of[room]]["heights"][room] = height
                record["height"] = height
                records[room] = record
                self.counts["deck_raised"] = self.counts.get("deck_raised", 0) + 1

    def apply_hand(self, heights, records):
        if self.overlay is None:
            return
        hands = 0
        rooms = self.overlay.data.get("rooms", {})
        for rid in rooms:
            entry = rooms[rid]
            if ("elevation" not in entry and "instance_grade" not in entry) or rid not in self.catalogue.rooms:
                continue
            if map_layout.frame_of(self.layout, rid) == map_layout.WORLD:
                continue
            value = entry.get("elevation", 0.0)
            record = records.get(rid, {"derived": 0.0, "group": "", "kind": ""})
            derived = float(record.get("derived", 0.0))
            hands += 1
            if value is None:
                heights.pop(rid, None)
                record["height"] = 0.0
                record["origin"] = "off"
                record["evidence"] = "kept on its level by hand in the overlay (elevation: null)%s" % (
                    "; the words and rules gave %.2f" % derived if abs(derived) > SAME else "")
            else:
                lift = clampf(float(value), -HAND_REACH, HAND_REACH)
                self.hand_stands.setdefault(rid, {})["elevation"] = lift
                height = instance_grade(self.layout, rid, entry) + lift
                if abs(height) > 0.0001:
                    heights[rid] = height
                else:
                    heights.pop(rid, None)
                record["height"] = height
                record["origin"] = "hand"
                record["evidence"] = "set to %.2f by hand in the overlay%s" % (height,
                                                                               "; the words and rules gave %.2f" % derived if abs(derived) > SAME else "")
            records[rid] = record
        self.counts["hand"] = hands

    def apply_hillsides(self, heights, records):
        spaces = self.layout.frames.spaces
        if not any(town_hill.stated_in(self.layout, space) for space in spaces):
            return
        said = self.overlay.data.get("rooms", {}) if self.overlay is not None else {}
        count = 0
        for rid in self.catalogue.rooms:
            height = town_hill.middle_height(self.layout, rid)
            if height is None:
                continue
            stated = [field for field in ("elevation", "instance_grade") if field in said.get(rid, {})]
            if stated:
                raise ValueError("room %s stands on its town's hillside and states %s too: one of them goes" % (rid, stated[0]))
            derived = float(records.get(rid, {}).get("derived", 0.0))
            heights[rid] = height
            records[rid] = {"height": height, "derived": derived, "origin": "hand", "group": "", "kind": "",
                            "evidence": "%.2f at its middle on the hillside its town states" % height}
            count += 1
        self.counts["hillside"] = count

    def border_ways(self, pairs, heights):
        result = {}
        contradicted = contradicted_flat = ledges = eased = 0
        ledged = []
        for pair in pairs:
            pair.pop("ledge_shape", None)
            if "ledge" in pair and bool(pair["adjacent"]):
                ledged.append(pair)

        def low_of(pair):
            return self.ground_under(str(pair["lower"])) + float(heights.get(str(pair["lower"]), 0.0))

        def before(a, b):
            low_a, low_b = low_of(a), low_of(b)
            if not is_equal_approx(low_a, low_b):
                return low_a < low_b
            return str(a["lower"]) + "|" + str(a["upper"]) < str(b["lower"]) + "|" + str(b["upper"])

        ledged = godot_math.sorted_by(ledged, before)
        rule_drawn = 0
        for pair in ledged:
            self.shape_ledge(pair, heights)
            shape = pair.get("ledge_shape", {})
            ledges += int("ledge" in shape)
            eased += int("eased" in shape)
            rule_drawn += int(is_rule_ledge(pair) and "ledge" in shape)
        for pair in pairs:
            raised = bool(pair.get("raised", False)) or str(pair["a"]) in heights or str(pair["b"]) in heights or "ledge" in pair
            if bool(pair["adjacent"]) and not raised and bool(pair.get("tower", False)):
                for way in pair["ways"]:
                    apart = self.ground_under(str(way["to"])) - self.ground_under(str(way["from"]))
                    if (way["dir"] == "up" and apart < -SAME) or (way["dir"] == "down" and apart > SAME):
                        contradicted_flat += 1
            if not bool(pair["adjacent"]) or not raised:
                continue
            for way in pair["ways"]:
                source = way["from"]
                to = way["to"]
                rise = self.ground_under(to) + float(heights.get(to, 0.0)) - self.ground_under(source) - float(heights.get(source, 0.0))
                if (way["dir"] == "up" and rise <= SAME) or (way["dir"] == "down" and rise >= -SAME):
                    if (way["dir"] == "up" and rise < -SAME) or (way["dir"] == "down" and rise > SAME):
                        contradicted += 1
                    continue
                side = self.side_between(source, to)
                if side < 0:
                    continue
                border = {"side": side, "to": to, "rise": godot_math.snappedf(rise, 0.01),
                          "joined": to in self.of_room(source, SIDES[side]) or source in self.of_room(to, SIDES[(side + 2) % 4])}
                if "ledge_shape" in pair and not bool(border["joined"]):
                    for key, value in pair["ledge_shape"].items():
                        if key not in border:
                            border[key] = value
                result[source + ":" + str(way["dir"])] = border
        counts = self.counts
        counts["ledges"] = ledges
        counts["rule_ledges_drawn"] = rule_drawn
        counts["eased"] = eased
        counts["contradicted"] = contradicted
        counts["contradicted_flat"] = contradicted_flat
        return result

    def side_toward(self, a, b):
        offset = godot_math.sub3i(map_layout.cell_of(self.layout, b), map_layout.cell_of(self.layout, a))
        if abs(offset.x) >= abs(offset.y):
            return "east" if offset.x > 0 else "west"
        return "north" if offset.y > 0 else "south"

    def best_sentence(self, room, side, up):
        best = ""
        score = 0.0
        if room not in self.cut:
            self.cut[room] = sentences(self.text_of(room))
        for sentence in self.cut[room]:
            points = 0.0
            if self.any_step.search(sentence) is not None:
                points += 2.0
            if self.said(side, sentence):
                points += 1.5
            if self.said("up" if up else "down", sentence):
                points += 1.0
            if self.said("shaft", sentence) or self.said("ramp", sentence):
                points += 1.0
            if points > score:
                score = points
                best = sentence
        return best if score >= 2.0 else ""

    def said(self, pattern, text):
        return self.words[pattern].search(text) is not None

    def normalize(self, text):
        return words_mod.normalize(text)

    def field(self, rid, key, fallback=""):
        return self.reads.catalogue.field(rid, key, fallback)

    def name_of(self, room):
        return str(self.catalogue.rooms[room].get("name", ""))

    def low_name(self, room):
        if room not in self.lowered:
            self.lowered[room] = self.normalize(self.name_of(room))
        return self.lowered[room]

    def room_name(self, room):
        return "%s (%s)" % (self.name_of(room), room)

    def text_of(self, room):
        if room not in self.texts:
            self.texts[room] = self.normalize(self.field(room, "description", ""))
        return self.texts[room]

    def sky_of(self, room):
        if room not in self.skies:
            self.skies[room] = self.reads.sky.sky(room)
        return self.skies[room]

    def ground_at(self, room, at):
        if room not in self.catalogue.rooms:
            return 0.0
        if ground_choice.has_land(self.layout) and terrain_facts.grid_floor(self.layout, room):
            middle = v32.center(map_layout.rect_of(self.layout, room))
            return ground_choice.at(self.layout, middle[0] * ground_choice.SIZE + at[0], -middle[1] * ground_choice.SIZE - at[1]) \
                - ground_choice.at(self.layout, middle[0] * ground_choice.SIZE, -middle[1] * ground_choice.SIZE)
        relief = terrain_facts.relief_of(self.reads.catalogue, self.layout, room, not self.reads.sky.indoor(room))
        return relief_height.relief_height(relief, (at[0], -at[1]))
