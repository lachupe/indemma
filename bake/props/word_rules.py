"""The word rules' answer for every room (FEAT.606): RoomProps.derive() and derive_variant() of the game (tools/found_gd/rooms/room_props.gd), in Python,
for release step `props`. The rules are data/props/rules.json, the word lists data/vocab/room_words.json and the fixture lines
data/items/room_objects.json; a room is read through the room rules' catalogue (bake/room_rules/room_facts/catalogue.py).

answer(catalogue, rid) is, per room: `words` (derive()'s records), `tally` (its doorway outcomes), `variant` (derive_variant(), -1 for
none), `doors` (sides whose way out has a door) and `open` (sides with a way out a player sees). Godot's RegEx is PCRE2 without UCP, as
re.ASCII is; String.rfind(what, from) matches at an index up to `from`, String.find(what, from) from `from` on.
"""
from __future__ import annotations

import json
import os
import re
import typing

from bake.inputs import sky as room_sky
from bake.room_rules.room_facts import words as word_lists
from bake.room_rules.side_records import kit_house
from bake.shared import code_ran, keyed_table
from bake.shared.common import PROJECT

RULES = keyed_table.RULES
OBJECTS = "data/items/room_objects.json"
TOWN = "CITY"
SOURCES = ("name", "contents", "description", "note")
CONTEXT = 40
DIRECTION = re.compile(r"(?<![a-z-])(north|south|east|west)(?:ern|wards?)?(?![a-z-])", re.ASCII)
DIRECTION_REACH = 48
LEADS_BREAKS = (" and ", "; ", " while ", " whereas ", " but ", " where ", " which ")
LEADS_REACH = 60
NAME_STOPWORDS = ("room", "rooms", "the", "and", "with", "into", "from", "small", "large", "inside", "outside")
DOORWAY_KINDS = ("archway", "portcullis")
SIDES = ("west", "north", "east", "south")
CLAUSE_BREAKS = (", ", "; ", " while ", " whereas ", " but ")
DEFAULT_LIMITS = {"max_props": 6, "max_same": 2}


def compile_pattern(text):
    return re.compile(text, re.ASCII)


BRANCH_RESET = "(?|"


def compile_appearance(text):
    """(pattern, reset): a PCRE branch reset group `(?|a(x)|b(x))` (its branches' captures all group 1) as `(?:a(x)|b(x))`, read by capture()."""
    if text.startswith(BRANCH_RESET):
        return compile_pattern("(?:" + text[len(BRANCH_RESET):]), True
    return compile_pattern(text), False


def capture(match, reset):
    if reset:
        return next((group for group in match.groups() if group is not None), "")
    return match.group(1) or ""


def kind_of(name):
    return name.split("@")[0].split(":")[0]


def appearance_of(name):
    base = name.split("@")[0]
    return base.split(":")[1] if ":" in base else ""


def rfind(text, what, start):
    return text.rfind(what, 0, start + len(what))


class Kind(typing.NamedTuple):
    """What step `props` decides a prop kind by (a row of `kinds` in data/props/rules.json); a field it does not take is no attribute."""
    place: str | None = None
    max: int | None = None
    sided: bool = False
    along_way: bool = False
    on_land: bool = False
    posts_each: int | None = None
    regions: list | None = None
    landmark: bool = False


NO_KIND = Kind()


def kinds_of(rows):
    """{kind: Kind} of the rules' `kinds` as plain values: one read a column, none in the loop over the rooms."""
    columns = {field: keyed_table.column(rows, field) for field in Kind._fields}
    return {name: Kind(**{field: column[name] for field, column in columns.items() if name in column}) for name in rows}


class Rules:
    """data/props/rules.json compiled as RoomProps.load_rules() compiles it."""

    def __init__(self, project=PROJECT):
        data = keyed_table.load(os.path.join(project, RULES))
        if int(data.get("schema", 0)) != 1:
            raise ValueError("expected prop rules schema 1 in %s" % RULES)
        self.kinds = kinds_of(data["kinds"])
        self.limits = dict(DEFAULT_LIMITS, **data.get("limits", {}))
        self.carried = word_lists.rx("room_props.CARRIED_PATTERN")
        self.leads = word_lists.rx("room_props.LEADS_PATTERN")
        self.through = word_lists.rx("room_props.THROUGH_PATTERN")
        self.placed = word_lists.rx("room_props.PLACED_PATTERN")
        self.relative = word_lists.rx("room_props.RELATIVE_PATTERN")
        policy = data["frozen_contents"]
        self.dropped = compile_pattern(policy["dropped"])
        self.fixed = compile_pattern(policy["fixed"])
        self.unfixed = compile_pattern("|".join(policy["unfixed"]))
        with open(os.path.join(project, OBJECTS), encoding="utf-8") as handle:
            objects = json.load(handle)
        self.fixed_contents = {line for line, row in objects.get("lines", {}).items() if row[0] in ("fixture", "feature")}
        self.portable_contents = objects.get("also_props", {})
        self.loadflags_off = [str(flag) for flag in data.get("loadflags_off", [])]
        self.rules, self.variant_rules = [], []
        self._rules_src, self._rules_by_terrain = None, {}
        self._variant_src, self._variant_by_terrain = None, {}
        for raw in keyed_table.whole(data["rules"]).values():
            rule = self.compile_rule(raw)
            (self.variant_rules if rule["variant"] >= 0 else self.rules).append(rule)

    def rules_for(self, terrain):
        if self._rules_src is not self.rules:
            self._rules_src = self.rules
            self._rules_by_terrain = {}
        found = self._rules_by_terrain.get(terrain)
        if found is None:
            found = tuple(rule for rule in self.rules if applies(rule, terrain))
            self._rules_by_terrain[terrain] = found
        return found

    def variant_rules_for(self, terrain):
        if self._variant_src is not self.variant_rules:
            self._variant_src = self.variant_rules
            self._variant_by_terrain = {}
        found = self._variant_by_terrain.get(terrain)
        if found is None:
            found = tuple(rule for rule in self.variant_rules if applies(rule, terrain))
            self._variant_by_terrain[terrain] = found
        return found

    def compile_rule(self, source):
        rule = {
            "id": str(source.get("id", "?")), "props": source.get("props", []), "variant": int(source.get("variant", -1)),
            "landmark": bool(source.get("landmark", False)),
            "indoor": -1 if "indoor" not in source else (1 if bool(source["indoor"]) else 0),
            "terrain": source.get("terrain", []), "loadflags": source.get("loadflags", []), "mobflags": source.get("mobflags", []),
            "unless": source.get("unless", []), "roof": source.get("roof", []), "fill": bool(source.get("fill", False)), "appearance": None, "not": None, "requires": None, "named": None, "damaged": None, "patterns": {},
        }
        for name in rule["props"]:
            if kind_of(str(name)) not in self.kinds:
                raise ValueError("prop rule %s names unknown kind %s" % (rule["id"], name))
        for field in ("not", "requires", "named", "damaged"):
            if field in source:
                rule[field] = compile_pattern(str(source[field]))
        if "appearance" in source:
            rule["appearance"], rule["reset"] = compile_appearance(str(source["appearance"]))
        for text_source in SOURCES:
            if text_source in source:
                rule["patterns"][text_source] = compile_pattern(str(source[text_source]))
        if not rule["patterns"] and not rule["loadflags"] and not rule["mobflags"] and not rule["roof"]:
            raise ValueError("prop rule %s matches nothing" % rule["id"])
        return rule


@code_ran.memo()
def rules(project=PROJECT):
    return Rules(project)


def normalize(text):
    return word_lists.normalize(text)


def texts_of(catalogue, rid, book):
    room = catalogue.rooms[rid]
    contents = []
    for line in catalogue.field(rid, "contents").split("\n"):
        raw = line.strip(" \t\n\r\x0b\x0c")
        if not raw or raw in book.portable_contents:
            continue
        words = normalize(raw)
        if book.carried.search(words) or book.dropped.search(words):
            continue
        if raw in book.fixed_contents or book.fixed.search(words) or not book.unfixed.search(words):
            contents.append(words)
    return {"name": normalize(str(room.get("name", ""))), "description": normalize(catalogue.field(rid, "description")),
            "note": normalize(catalogue.field(rid, "note")), "contents": contents}


def exits_towards(catalogue, rid, side):
    exits = catalogue.rooms[rid].get("exits", {})
    return side in exits and "EXIT" in (exits[side] or {}).get("flags", ())


def built(terrain):
    return terrain == TOWN or room_sky.covered(room_sky.terrain_sky(terrain))


def applies(rule, terrain):
    indoor = rule["indoor"]
    if indoor == 1 and not built(terrain):
        return False
    if indoor == 0 and room_sky.terrain_sky(terrain) != room_sky.OPEN:
        return False
    return not rule["terrain"] or terrain in rule["terrain"]


def directions_in(text):
    result = []
    for seen in DIRECTION.finditer(text):
        side = seen.group(1)
        if side not in result:
            result.append(side)
    return result


def directions_near(text, found):
    start, end = found.start(), found.end()
    left = max(0, start - DIRECTION_REACH)
    right = min(len(text), end + DIRECTION_REACH)
    stop = rfind(text, ".", start)
    if stop >= left:
        left = stop + 1
    stop = text.find(".", end)
    if 0 <= stop < right:
        right = stop
    clause_left, clause_right = left, right
    for boundary in CLAUSE_BREAKS:
        before = rfind(text, boundary, start)
        if before >= clause_left and before + len(boundary) <= start:
            clause_left = before + len(boundary)
        after = text.find(boundary, end)
        if 0 <= after < clause_right:
            clause_right = after
    result = directions_in(text[clause_left:clause_right])
    return result or directions_in(text[left:right])


def placing(book, text, found):
    start, end = found.start(), found.end()
    left = rfind(text, ".", start) + 1 if start > 0 else 0
    right = text.find(".", end)
    if right < 0:
        right = len(text)
    result = {"leads": False, "scope": "", "beyond": "", "side": ""}
    scope_left, scope_right = left, right
    for boundary in LEADS_BREAKS:
        before = rfind(text, boundary, start)
        if before >= scope_left and before + len(boundary) <= start:
            scope_left = before + len(boundary)
        after = text.find(boundary, end) if boundary != " which " else -1
        if 0 <= after < scope_right:
            scope_right = after
    rest = text[end:scope_right]
    led = book.leads.search(rest)
    if led is not None and led.start() <= LEADS_REACH:
        result["leads"] = True
        result["beyond"] = rest[led.end():]
    elif book.through.search(text[scope_left:start]):
        result["leads"] = True
    result["scope"] = text[scope_left:scope_right]
    clause_left, clause_right = left, right
    for boundary in CLAUSE_BREAKS:
        before = rfind(text, boundary, start)
        if before >= clause_left and before + len(boundary) <= start:
            clause_left = before + len(boundary)
        after = text.find(boundary, end)
        if 0 <= after < clause_right:
            clause_right = after
    sides = []
    for seen in book.placed.finditer(text[clause_left:clause_right]):
        for group in (1, 2, 3):
            side = seen.group(group) or ""
            if side and side not in sides:
                sides.append(side)
    if len(sides) == 1:
        result["side"] = sides[0]
    return result


def snippet(text, found):
    left = max(0, found.start() - CONTEXT)
    right = min(len(text), found.end() + CONTEXT)
    result = text[left:right]
    if left > 0:
        result = "…" + result
    if right < len(text):
        result += "…"
    return result


def names_room(words, name):
    padded = " %s " % words.replace(",", " ")
    for word in [w for w in normalize(name).replace("'", " ").replace(",", " ").replace("-", " ").split(" ") if w]:
        if len(word) >= 4 and word not in NAME_STOPWORDS and (" %s " % word) in padded:
            return True
    return False


def doorway_side(catalogue, rid, where):
    exits = catalogue.exits_of(rid)
    open_sides = [side for side in SIDES if exits_towards(catalogue, rid, side)]
    named = directions_in(str(where.get("scope", "")))
    if named:
        for side in named:
            if side in open_sides:
                return side
        return ""
    beyond = str(where.get("beyond", ""))
    led_to = []
    for side in open_sides:
        for target in exits[side].get("outgoing", []):
            room = catalogue.rooms.get(str(target), {})
            if names_room(beyond, str(room.get("name", ""))) and side not in led_to:
                led_to.append(side)
    if led_to:
        return led_to[0] if len(led_to) == 1 else ""
    plain = [side for side in open_sides if "DOOR" not in exits[side].get("flags", [])]
    return plain[0] if len(plain) == 1 else ""


def derive(catalogue, rid, book=None, tally=None):
    """[{kind, appearance, side, source, evidence, rule}] of the room `rid` (RoomProps.derive()); `tally` counts the doorway outcomes."""
    book = book or rules()
    tally = {} if tally is None else tally
    records = []
    texts = texts_of(catalogue, rid, book)
    terrain = catalogue.field(rid, "terrain", "FIELD")
    fields = catalogue.rooms[rid]["fields"]
    loadflags, mobflags = fields.get("loadflag", []), fields.get("mobflag", [])
    counts, drawn_elsewhere = {}, {}
    cap = int(book.limits["max_props"])
    for rule in book.rules_for(terrain):
        matches = []
        for flag in loadflags:
            if flag in rule["loadflags"] and str(flag) not in book.loadflags_off:
                matches.append(("loadflag", str(flag)))
        for flag in mobflags:
            if flag in rule["mobflags"]:
                matches.append(("mobflag", str(flag)))
        roof = kit_house.roof_told(texts["name"], texts["description"]) if rule["roof"] else ""
        if roof in rule["roof"] and not word_lists.names_word(texts["name"], kit_house.RUIN_NAMES):
            matches.append(("roof", "its own roof is " + roof, [], {}))
        for source, pattern in rule["patterns"].items():
            if source == "contents":
                for line in texts["contents"]:
                    seen_line = pattern.search(line)
                    if seen_line is not None:
                        matches.append(("contents", line, directions_near(line, seen_line), placing(book, line, seen_line)))
                continue
            text = texts[source]
            found = pattern.search(text)
            if found is None:
                continue
            if source == "name" and rule["landmark"] and book.relative.search(text[:found.start()]) is not None:
                continue
            where = {} if source == "name" else placing(book, text, found)
            matches.append((source, snippet(text, found), directions_near(text, found), where))
        if rule["damaged"] is not None and rule["named"].search(texts["name"]):
            found = rule["damaged"].search(texts["description"])
            if found is not None:
                matches.append(("description", snippet(texts["description"], found), [], {}))
        if not matches:
            continue
        if rule["not"] is not None and (rule["not"].search(texts["name"]) or rule["not"].search(texts["description"])):
            continue
        if rule["requires"] is not None and not rule["requires"].search(texts["name"]) and not rule["requires"].search(texts["description"]):
            continue
        if any(str(kind) in counts or str(kind) in drawn_elsewhere for kind in rule["unless"]):
            continue
        firings = matches if all(found[0] == "contents" for found in matches) else [matches[0]]
        for firing in firings:
            evidence = firing[1]
            for name in rule["props"]:
                kind = kind_of(str(name))
                appearance = appearance_of(str(name))
                if not appearance and rule["appearance"] is not None:
                    seen = rule["appearance"].search(evidence)
                    if seen is not None:
                        appearance = capture(seen, rule["reset"])
                spec = book.kinds[kind]
                sided = bool(spec.sided)
                where = firing[3] if len(firing) > 3 else {}
                sides = []
                if sided:
                    for side in (firing[2] if len(firing) > 2 else ()):
                        if exits_towards(catalogue, rid, side):
                            sides.append(side)
                if not sides and kind in DOORWAY_KINDS and bool(where.get("leads", False)):
                    way = doorway_side(catalogue, rid, where)
                    outcome = "doorway: on its side"
                    if not way:
                        outcome = "doorway: which way unclear"
                    elif "DOOR" in catalogue.exits_of(rid)[way].get("flags", []):
                        outcome = "doorway: the exit's door draws it"
                    elif not sided:
                        outcome = "doorway: the opening draws it"
                    tally[outcome] = int(tally.get(outcome, 0)) + 1
                    if outcome != "doorway: on its side":
                        drawn_elsewhere[kind] = True
                        continue
                    sides.append(way)
                elif not sides and not sided and spec.place not in ("span", "center", "water") and str(where.get("side", "")):
                    stated = str(where["side"])
                    sides.append(stated)
                    tally["side: " + stated] = int(tally.get("side: " + stated, 0)) + 1
                if not sides:
                    sides.append("")
                for side in sides:
                    allowed = int(book.limits["max_same"] if spec.max is None else spec.max)
                    if counts.get(kind, 0) >= allowed:
                        break
                    counts[kind] = counts.get(kind, 0) + 1
                    records.append({"kind": kind, "appearance": appearance, "side": side, "source": firing[0], "evidence": evidence,
                                    "rule": rule["id"]} | ({"fill": True} if rule["fill"] else {}))
    return records[:cap]


def derive_variant(catalogue, rid, book=None):
    """The variant the word rules pick for the room, -1 for none or a tie (RoomProps.derive_variant())."""
    book = book or rules()
    if not book.variant_rules:
        return -1
    terrain = catalogue.field(rid, "terrain", "FIELD")
    texts = None
    scores = {}
    for rule in book.variant_rules_for(terrain):
        if texts is None:
            texts = texts_of(catalogue, rid, book)
        score = 0
        for source, pattern in rule["patterns"].items():
            weight = 3 if source == "name" else 1
            if source == "contents":
                for line in texts["contents"]:
                    score += len(list(pattern.finditer(line))) * weight
            else:
                score += len(list(pattern.finditer(texts[source]))) * weight
        if score > 0:
            scores[rule["variant"]] = scores.get(rule["variant"], 0) + score
    best, best_score, tied = -1, 0, False
    for variant, value in scores.items():
        if value > best_score:
            best, best_score, tied = variant, value, False
        elif value == best_score:
            tied = True
    return -1 if tied else best


def answer(catalogue, rid, book=None):
    """The word rules' answer for room `rid`: {words, tally, variant, doors, open}."""
    book = book or rules()
    tally = {}
    words = [{"kind": r["kind"], "appearance": r["appearance"], "side": r["side"], "source": r["source"], "rule": r["rule"],
              "evidence": r["evidence"]} | ({"fill": True} if r.get("fill") else {}) for r in derive(catalogue, rid, book, tally)]
    doors, open_sides = [], []
    exits = catalogue.exits_of(rid)
    for side in SIDES:
        if exits_towards(catalogue, rid, side):
            open_sides.append(side)
            if "DOOR" in exits[side].get("flags", []):
                doors.append(side)
    return {"words": words, "tally": tally, "variant": derive_variant(catalogue, rid, book), "doors": doors, "open": open_sides}


class Answers:
    """{MMapper id: answer} made as it is asked, once for each room."""

    def __init__(self, catalogue, book=None):
        self.catalogue, self.book, self.made = catalogue, book or rules(), {}

    def __getitem__(self, i):
        rid = str(i)
        if rid not in self.made:
            self.made[rid] = answer(self.catalogue, rid, self.book)
        return self.made[rid]
