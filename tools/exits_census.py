#!/usr/bin/env python3
# ticket: FEAT.142
"""Exits census (FEAT.142 package 0, from the 2026-10-28 exits and openings study): every exit of the map, classified
by the transition it makes, with what the client draws for it today. Read-only: it changes nothing the game draws. The
classes come from the map's terrains, flags, z, the shipped heights, the client's dump and the stored room readings'
exit kind (rr-6), never from reading the words here.

    # 1. the client's dump (headless Godot, one slot, read-only):
    ./run.sh --headless --script tools/exits_today.gd -- --map=$(tools/store_paths.py map) --out=$SCRATCH/exits_census/today.json
    # 2. the census (defaults: this checkout, the store's map, SCRATCH/exits_census from tools/machine.sh):
    python3 tools/exits_census.py --today=$SCRATCH/exits_census/today.json

Writes OUT/census.tsv (one row per exit), OUT/classes.json (per class counts and cross tables), OUT/summary.txt (the
class counts, the one-way count and the hidden exits with no DOOR flag) and OUT/samples/<class>.txt (up to 60 exits a
class, spread over areas and over what is drawn today). The study's CENSUS.md
(indemma-knowledge/proposals/exits-openings-2026-10-28/census/) explains the classes.

Inputs read: the MMapper XML (terrain, coord, area, flags, door names, descriptions), TODAY.json (exits_today.gd:
the client's boundary per side, door name and family, ways up and down, side props, portals, spaces),
data/world/heights.json (the drawn floor of world rooms and their sides' letters F/S/T/C), data/world/steps.json
(up/down pairs laid as a step in the land), data/world/ways.json.gz (the ways drawn as a ledge), data/world/readings/*.jsonl.gz
(the reading's exit kind, by overlay key, through tools/pandora_match.py's overlay_keys()).

Place types (instance classes) come from the inner space's room names by whole word (place_type()); a hyphenated
compound ("well-kept", "tower-like") is not the word, and the space's own name only decides when no room name does.
"""

import argparse
import collections
import gzip
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import map_seed  # noqa: E402
REPO = store_paths.ROOT
sys.path.insert(0, os.path.join(REPO, "tools"))

import vocab_directions as ways  # noqa: E402
from bake.shared import mapxml, vocab  # noqa: E402

DIRS = list(ways.directions())
OPP = ways.opposite()
SIDE_LETTER_INDEX = {"north": 0, "east": 1, "south": 2, "west": 3}  # heights.json 'sides' order n, e, s, w

WET = set(vocab.terrain("water"))
UNDER = {"TUNNEL", "CAVERN"}
LAND = {"FIELD", "BRUSH", "FOREST", "HILLS", "MOUNTAINS", "ROAD"}
HIGH = {"HILLS", "MOUNTAINS"}
FLAT = {"FIELD", "BRUSH", "ROAD"}


def group(t):
    if t in WET:
        return "water"
    if t == "UNDERWATER":
        return "underwater"
    if t in UNDER:
        return "under"
    if t == "INDOORS":
        return "indoors"
    if t == "CITY":
        return "city"
    if t in LAND:
        return "land"
    return "other"


# ------------------------------------------------------------------------------------------------------------------
# Place types of a space (instance entrances), from the space record and its rooms' names.
PLACE_WORDS = [
    ("temple", r"\b(?:temples?|shrines?|chapels?|church|sanctuar\w+|altars?|holy|sacred|fane)\b"),
    ("tree-house", r"\b(?:flets?|talans?|tree ?houses?|treehouse|platform in the trees?)\b"),
    ("tent", r"\b(?:tents?|pavilions?|yurts?|camp)\b"),
    ("hobbit-hole", r"\b(?:smials?|hobbit[- ]holes?|burrows?)\b"),
    ("barrow", r"\b(?:barrows?|tombs?|crypts?|graves?|mounds?|mausoleum|catacombs?|sepulch\w+)\b"),
    ("mine", r"\b(?:mines?|mine shaft|diggings?|quarr\w+)\b"),
    ("well-sewer", r"\b(?:wells?|cisterns?|sewers?|drains?)\b"),
    ("dungeon", r"\b(?:dungeons?|prisons?|jails?|cells?|gaol)\b"),
    ("ship", r"\b(?:ships?|boats?|wreck|ferry|barge|deck|galley|cabin of the)\b"),
    ("inn", r"\b(?:inns?|taverns?|alehouse|pony|hostel)\b"),
    ("outbuilding", r"\b(?:stables?|barns?|sheds?|mills?|smithy|forge|workshops?|storehouses?|granar\w+|warehouses?|kennels?)\b"),
    ("ruin", r"\b(?:ruins?|ruined)\b"),
    ("tower", r"\b(?:towers?|lighthouse|turrets?|spires?)\b"),
    ("keep", r"\b(?:keeps?|castles?|fort\w*|citadel|stronghold|hold of)\b"),
    ("hut", r"\b(?:huts?|hovels?|shacks?|shanty|cabins?|cottages?|lodges?)\b"),
    ("cave", r"\b(?:caves?|caverns?|grottos?|lairs?|dens?|tunnels?|holes?)\b"),
]
def _whole_word(pattern):
    """A word list's pattern as whole words: a hyphen joins a compound ("well-kept", "tower-like"), so it is no edge."""
    assert pattern.startswith(r"\b") and pattern.endswith(r"\b")
    return re.compile(r"(?<![\w-])" + pattern[2:-2] + r"(?![\w-])")


PLACE_RES = [(n, _whole_word(p)) for n, p in PLACE_WORDS]


PLACE_SHARE = 0.25  # the room names that must say the winning type: one "drain" in a forest space is no sewer


def name_place(names, kind=""):
    """The place type most of the room names say by whole word, when at least PLACE_SHARE of the names say it, or ""
    (ties: the word list's order)."""
    votes = collections.Counter()
    for nm in names:
        low = (nm or "").lower()
        for name, rx in PLACE_RES:
            if name == "cave" and kind not in ("cave", "", "shaft"):
                continue
            if rx.search(low):
                votes[name] += 1
                break
    if not votes:
        return ""
    order = [n for n, _ in PLACE_WORDS]
    best = min(votes, key=lambda n: (-votes[n], order.index(n)))
    return best if votes[best] >= PLACE_SHARE * len(names) else ""


KIND_PLACE = {"cave": "cave", "house": "house", "hut": "hut", "tower": "tower", "dark tower": "tower", "keep": "keep",
              "inn": "inn", "mine": "mine", "temple": "temple", "barrow": "barrow", "shaft": "shaft", "stair": "stairwell",
              "path": "path", "gate": "gatehouse", "ship": "ship", "wreck": "ship", "town": "town", "village": "town",
              "door": "door"}


def place_type(sid, spaces, members_terrain, members_names):
    rec = spaces.get(sid, {})
    fam = rec.get("family", "")
    kind = rec.get("kind", "")
    if fam == "legend":
        return "legend-home"
    terr = members_terrain.get(sid, collections.Counter())
    total = sum(terr.values()) or 1
    if fam in ("patch", "quarter", "village", "space", "compact", "group", "pandora", "forest") \
            and terr.get("CITY", 0) / total >= 0.4:
        return "town"
    names = members_names.get(sid, [])
    text = " ".join(names).lower()
    by_rooms = name_place(names, kind)
    if by_rooms:
        return by_rooms
    for name, rx in PLACE_RES:
        if rx.search(rec.get("name", "").lower()):
            if name == "cave" and kind not in ("cave", "", "shaft"):
                continue
            return name
    base = KIND_PLACE.get(kind, kind or fam or "space")
    if base == "house":
        for name, rx in PLACE_RES:
            if name in ("temple", "tree-house", "tent", "hobbit-hole", "inn", "outbuilding", "ship") and rx.search(text):
                return name
    if base in ("path",) and terr.get("FOREST", 0) / total >= 0.5:
        return "forest-path"
    if fam == "patch" and base == "cave" and total >= 40:
        return "underground-city"
    return base


# ------------------------------------------------------------------------------------------------------------------
def load_map(path):
    rooms = {}
    for r in mapxml.rooms_of(path):
        exits = {}
        for e in r.exits:
            exits[e.dir] = {
                "to": [v.strip() for v in e.to if (v or "").strip()],
                "xf": [(f or "").strip() for f in e.flags],
                "df": [(f or "").strip() for f in e.doorflags],
                "name": e.doorname or "",
            }
        rooms[r.id] = {
            "id": r.id, "server": r.server, "name": r.name, "terrain": r.terrain, "area": r.area,
            "desc": r.desc, "note": r.note, "light": r.light, "load": [(f or "").strip() for f in r.loadflags],
            "x": r.x, "y": r.y, "z": r.z, "exits": exits,
        }
    return rooms


def load_reading_kinds(Indemma, map_path):
    """{room id: {dir: reading's exit kind}} via overlay keys (room_keys.overlay_keys())."""
    sys.path.insert(0, os.path.join(Indemma, "tools"))
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    mm = pandora_survey.load_mmapper(map_path)
    keys = room_keys.overlay_keys(mm)
    by_key = {k: str(i) for i, k in keys.items()}
    out = {}
    for f in glob.glob(os.path.join(Indemma, "data", "world", "readings", "*.jsonl.gz")):
        with gzip.open(f, "rt", encoding="utf-8") as h:
            for line in h:
                d = json.loads(line)
                rid = by_key.get(d.get("key", ""))
                if rid is None:
                    continue
                ex = {}
                for dr, e in (d.get("exits") or {}).items():
                    k = e.get("kind")
                    k = k[0] if isinstance(k, list) else k
                    door = e.get("door")
                    door = door[0] if isinstance(door, list) else door
                    ex[dr] = {"kind": k or "", "door": json.dumps(door) if isinstance(door, dict) else (door or "")}
                out[rid] = ex
    return out


def front_way(sid, rid, d, to, spaces):
    """'yes' when this exit (or its reverse) is the space's front way (layout.front_way())."""
    f = spaces.get(sid, {}).get("front", {})
    if (f.get("room"), f.get("dir"), f.get("to")) == (rid, d, to) or (f.get("room"), f.get("to")) == (to, rid):
        return "yes"
    return ""


def chain(sid, spaces):
    seen = []
    while sid and sid not in seen:
        seen.append(sid)
        sid = spaces.get(sid, {}).get("parent", "")
    return seen


# ------------------------------------------------------------------------------------------------------------------
def drawn_today(rid, d, ex, today, other_id):
    """What the client draws at room rid's exit d today, as a short phrase (from exits_today.gd's dump)."""
    t = today["rooms"].get(rid, {})
    e = t.get("exits", {}).get(d, {})
    parts = []
    if other_id and not today["rooms"].get(other_id, {}).get("drawn", True):
        return "nothing (undrawn deathtrap across)"
    if not ex["to"]:
        return "nothing (no destination)"
    if d in SIDE_LETTER_INDEX:
        s = t.get("sides", {}).get(d, {})
        kind = s.get("kind", "?")
        if not s.get("opening"):
            parts.append("side %s, closed (no opening drawn)" % kind)
        elif s.get("mouth"):
            parts.append("cave mouth in %s" % kind)
        elif s.get("door"):
            parts.append("door in %s" % kind)
        elif s.get("named"):
            parts.append("named opening in %s" % kind)
        elif kind == "none":
            parts.append("open floor (no border)")
        else:
            parts.append("gap in %s" % kind)
        if s.get("bank"):
            parts.append("bank:" + s["bank"])
        if s.get("sea"):
            parts.append("sea edge")
        if s.get("climb"):
            parts.append("scramble (CLIMB)")
        if s.get("door"):
            leaf = e.get("family") or "built"
            if e.get("secret"):
                leaf = "secret " + leaf
            if e.get("cover"):
                leaf += ", hidden cover " + e["cover"]
            parts.append("leaf " + leaf)
        if s.get("side_door"):
            parts.append("place model at side (%s)" % s["side_door"])
        if s.get("door_only"):
            parts.append("legend door (%s)" % s["door_only"])
    else:
        w = e.get("way", {})
        parts.append("way %s%s" % (w.get("kind", "?"), (" " + w["material"]) if w.get("material") else ""))
        if "DOOR" in ex["xf"]:
            leaf = e.get("family") or "built"
            parts.append("hatch/lid " + ("secret " if e.get("secret") else "") + leaf)
        if e.get("way_door"):
            parts.append("into place (%s)" % e["way_door"])
    for p in t.get("props", []):
        prop = p["prop"]
        if prop.endswith("@" + d):
            parts.append("prop " + prop.split("@")[0])
    for p in t.get("portals", []):
        if p.get("dir") == d:
            parts.append("portal %s%s%s" % (p.get("look", ""), (" " + p["icon"]) if p.get("icon") else "",
                                            " (front)" if p.get("front") else ""))
    return "; ".join(parts)


def coarse_drawn(text):
    """The first clause of drawn_today(), without the kinds, for spreading samples."""
    return text.split(";")[0].split(" in ")[0].split(",")[0]


# ------------------------------------------------------------------------------------------------------------------
def classify(r):
    """The primary transition class of an exit row (see CENSUS.md for the rules)."""
    ft, tt = r["from_terrain"], r["to_terrain"]
    fg, tg = group(ft), group(tt)
    d = r["dir"]
    vertical = d in ("up", "down")
    xf = set(r["exit_flags"].split(",")) - {""}
    rk = r["read_kind"]
    pair = {fg, tg}
    if not r["to"]:
        return "stub-no-destination"
    if r["to_deathtrap"] == "yes":
        return "into-deathtrap"
    # Secret doors, by the ground round them.
    if r["secret"] == "yes":
        if vertical:
            if pair <= {"under"}:
                return "secret-vertical-underground"
            return "secret-hatch-or-shaft"
        if pair == {"under"}:
            return "secret-underground"
        if pair == {"indoors"}:
            return "secret-indoors"
        if pair == {"indoors", "under"}:
            return "secret-hall-to-rock"
        if "under" in pair:
            return "secret-land-into-rock"
        if "indoors" in pair:
            return "secret-land-into-building"
        if pair <= {"city"} or pair == {"city", "land"}:
            return "secret-town"
        if "water" in pair or "underwater" in pair:
            return "secret-water"
        ts = {ft, tt}
        if ts & HIGH:
            return "secret-hillside-rock"
        if ts & {"FOREST", "BRUSH"}:
            return "secret-thicket"
        return "secret-open-land"
    # Instance entrances (a way that crosses into or out of a local space), by place type.
    if r["crosses"] in ("in", "out", "across"):
        return "instance-" + r["place_type"]
    if "RANDOM" in xf:
        return "random-or-maze"
    if "FALL" in xf or rk in ("drop", "jump", "slide", "chute"):
        if vertical or "FALL" in xf:
            return "fall-or-drop"
    # Ways up and down.
    if vertical:
        if "underwater" in pair:
            return "dive-water-to-underwater"
        if pair == {"water"}:
            return "water-vertical"
        way = r["way_kind"]
        if "DOOR" in xf:
            return "trapdoor-or-hatch"
        if way == "tree" or rk in ("tree_climb", "branch", "root"):
            return "tree-climb"
        if way == "trapdoor" or rk in ("trapdoor", "hatch"):
            return "trapdoor-or-hatch"
        if way in ("ladder", "rope_ladder", "rope") or rk in ("ladder", "rope_ladder", "rope"):
            return "ladder-or-rope"
        if way == "hole" or rk in ("hole", "shaft", "chimney", "crack", "crevice", "crawl"):
            if pair <= {"under"}:
                return "hole-or-shaft-underground"
            return "hole-or-shaft-from-surface" if "under" in pair or "land" in pair else "hole-or-shaft-built"
        if way in ("stairs", "winding") or rk in ("stairs", "steps"):
            if pair <= {"indoors"}:
                return "stairs-indoors"
            if pair <= {"under"} or pair == {"indoors", "under"}:
                return "stairs-underground"
            if pair <= {"city", "indoors"}:
                return "stairs-street-to-building"
            return "stairs-outdoors"
        if way == "climb" or "CLIMB" in xf or rk in ("climb", "scramble"):
            if "under" in pair:
                return "climb-underground"
            return "climb-vertical-outdoors"
        if r["step_cut"]:
            return "step-in-land-vertical"
        if pair <= {"under"}:
            return "slope-vertical-underground"
        if "under" in pair and pair & {"land", "city"}:
            return "cave-mouth-vertical"
        if pair <= {"indoors", "city"}:
            return "slope-vertical-built"
        return "slope-vertical-outdoors"
    # Doors (not hidden) across a side.
    if "DOOR" in xf:
        if pair == {"city", "indoors"}:
            return "door-street-to-building"
        if pair == {"land", "indoors"}:
            return "door-land-to-house-or-hut"
        if "under" in pair and pair & {"land", "city"}:
            return "door-cave-mouth"
        if pair == {"indoors"}:
            return "door-inside-building"
        if pair == {"under"}:
            return "door-underground"
        if pair == {"indoors", "under"}:
            return "door-hall-to-rock"
        if pair <= {"city"}:
            return "gate-in-town"
        if pair == {"city", "land"}:
            return "gate-town-to-land"
        if "water" in pair:
            return "door-to-water"
        return "gate-open-land"
    # Ways across a side without a door.
    if "CLIMB" in xf:
        if "under" in pair:
            return "climb-across-underground"
        if "water" in pair:
            return "climb-to-water"
        return "climb-across-outdoors"
    if r["ledge"]:
        return "ledge"
    if "underwater" in pair:
        return "underwater"
    if pair == {"water"}:
        if rk == "bridge":
            return "bridge-over-water"
        return "on-water"
    if "water" in pair:
        if "under" in pair:
            return "underground-water"
        if "indoors" in pair or "city" in pair:
            return "quay-or-pier-to-water"
        if rk == "bridge":
            return "bridge-end"
        if rk in ("ford", "wade") or "SHALLOW" in (ft, tt) and not ({ft, tt} & {"WATER", "RAPIDS"}):
            return "bank-to-shallows"
        letter = r["side_letter"]
        if letter in ("T", "C"):
            return "steep-bank-to-water"
        return "slope-to-water"
    if "under" in pair and pair & {"land", "city"}:
        if {ft, tt} & HIGH:
            return "cave-mouth-hillside"
        return "cave-mouth-open-ground"
    if pair == {"indoors", "under"}:
        return "hall-to-tunnel"
    if pair == {"city", "indoors"}:
        return "open-street-to-indoors"
    if pair == {"land", "indoors"}:
        return "open-land-to-indoors"
    if pair == {"indoors"}:
        return "walk-indoors"
    if pair == {"under"}:
        return "walk-underground"
    if pair == {"city"}:
        return "walk-town"
    if pair == {"city", "land"}:
        return "town-edge-to-land"
    if pair == {"land"}:
        ts = {ft, tt}
        dz = r["dz"]
        if dz not in ("", "0"):
            return "land-with-storey-change"
        letter = r["side_letter"]
        if "ROAD" in ts and ts & HIGH and ft != tt:
            return "road-into-hills-or-mountains"
        if ts == {"MOUNTAINS"} or ts == {"MOUNTAINS", "HILLS"} or ts == {"HILLS"}:
            if letter == "C":
                return "mountain-cliff-between-rooms"
            if letter == "T":
                return "mountain-steep-between-rooms"
            if ts == {"MOUNTAINS", "HILLS"}:
                return "hills-to-mountains"
            return "walk-mountains" if "MOUNTAINS" in ts else "walk-hills"
        if ts & HIGH:
            return "lowland-to-hills-or-mountains"
        if "FOREST" in ts and ts != {"FOREST"}:
            return "field-to-forest"
        if ts == {"FOREST"}:
            return "walk-forest"
        if "ROAD" in ts or "ROAD" in xf:
            return "walk-road"
        return "walk-open-land"
    return "other-" + "-".join(sorted(pair))


# ------------------------------------------------------------------------------------------------------------------
def totals(rows):
    """The census-wide counts the summary leads with (FEAT.142): one-way exits and hidden exits with no DOOR flag."""
    return {
        "exits": len(rows),
        "one_way": sum(1 for r in rows if r["one_way"]),
        "secret_doors": sum(1 for r in rows if r["secret"]),
        "hidden_no_door_flag": sum(1 for r in rows if hidden_no_door(r)),
        "crossing_a_space": sum(1 for r in rows if r["crosses"]),
    }


def one_way_kinds(rows):
    """FEAT.158: the one-way exits by the client's kind (exits_today.gd's one_way_kind), most first: count, side,
    up/down, and how many the client marks one way (MapPresentation.says_one_way(), Discovery aside)."""
    kinds = collections.defaultdict(lambda: {"count": 0, "side": 0, "updown": 0, "marked": 0})
    for r in rows:
        k = r["one_way_kind"]
        if not k:
            continue
        kinds[k]["count"] += 1
        kinds[k]["updown" if r["dir"] in ("up", "down") else "side"] += 1
        kinds[k]["marked"] += 1 if r["says_one_way"] else 0
    return dict(sorted(kinds.items(), key=lambda kv: (-kv[1]["count"], kv[0])))


def hidden_no_door(r):
    """An exit flagged HIDDEN (door flag) whose exit has no DOOR flag: hidden by the map but no door to find."""
    return "HIDDEN" in set(r["door_flags"].split(",")) and "DOOR" not in set(r["exit_flags"].split(","))


def build_rows(rooms, today, heights, step_pairs, ledge_pairs, reads):
    """One row per exit of the map (load_map()'s rooms), each with its class: the census without its files."""
    spaces = today.get("spaces", {})
    members_terrain = collections.defaultdict(collections.Counter)
    members_names = collections.defaultdict(list)
    for rid, t in today["rooms"].items():
        if t.get("space"):
            members_terrain[t["space"]][rooms.get(rid, {}).get("terrain", "")] += 1
            if len(members_names[t["space"]]) < 40:
                members_names[t["space"]].append(rooms.get(rid, {}).get("name", ""))

    rows = []
    for rid, room in rooms.items():
        t = today["rooms"].get(rid, {})
        for d, ex in room["exits"].items():
            to = ex["to"][0] if ex["to"] else ""
            other = rooms.get(to)
            tt = today["rooms"].get(to, {}) if to else {}
            e = t.get("exits", {}).get(d, {})
            back = other["exits"].get(OPP.get(d, ""), {}) if other else {}
            reverse = "yes" if other and rid in back.get("to", []) else ("no" if other else "")
            dz = str(other["z"] - room["z"]) if other else ""
            hf, ht = heights.get(rid, {}), heights.get(to, {})
            fh = hf.get("floor")
            th = ht.get("floor")
            dh = "%.2f" % (th - fh) if fh is not None and th is not None else ""
            letter = ""
            if d in SIDE_LETTER_INDEX and hf.get("sides"):
                letter = hf["sides"][SIDE_LETTER_INDEX[d]]
            fs, ts_ = t.get("space", ""), tt.get("space", "")
            crosses, inner = "", ""
            if other and fs != ts_:
                # The world ("") holds every space; a space's parent chain ends in the world.
                if fs == "" or fs in chain(ts_, spaces):
                    crosses, inner = "in", ts_
                elif ts_ == "" or ts_ in chain(fs, spaces):
                    crosses, inner = "out", fs
                else:
                    crosses, inner = "across", ts_ or fs
            ptype = place_type(inner, spaces, members_terrain, members_names) if inner else ""
            rk = reads.get(rid, {}).get(d, {})
            row = {
                "from": rid, "dir": d, "to": to, "to_count": str(len(ex["to"])),
                "from_name": room["name"], "to_name": other["name"] if other else "",
                "from_area": room["area"], "to_area": other["area"] if other else "",
                "from_terrain": room["terrain"], "to_terrain": other["terrain"] if other else "",
                "dz": dz, "from_floor": "%.2f" % fh if fh is not None else "", "to_floor": "%.2f" % th if th is not None else "",
                "dh": dh, "side_letter": letter,
                "step_cut": "%s" % step_pairs[frozenset((rid, to))]["step"] if frozenset((rid, to)) in step_pairs else "",
                "ledge": "yes" if frozenset((rid, to)) in ledge_pairs else "",
                "exit_flags": ",".join(ex["xf"]), "door_flags": ",".join(ex["df"]),
                "door_name_map": ex["name"], "door_name": e.get("called", ""), "door_family": e.get("family", ""),
                "secret": "yes" if "DOOR" in ex["xf"] and "HIDDEN" in ex["df"] else "",
                "reverse": reverse, "one_way": "yes" if reverse == "no" else "",
                "reverse_door_flags": ",".join(back.get("df", [])) if reverse == "yes" else "",
                "from_space": fs, "to_space": ts_, "crosses": crosses, "inner_space": inner, "place_type": ptype,
                "inner_kind": spaces.get(inner, {}).get("kind", "") if inner else "",
                "front_way": front_way(inner, rid, d, to, spaces) if inner else "",
                "inner_display": spaces.get(inner, {}).get("display", "") if inner else "",
                "inner_icon": spaces.get(inner, {}).get("icon", "") if inner else "",
                "to_deathtrap": "yes" if tt.get("deathtrap") else "",
                "way_kind": e.get("way", {}).get("kind", ""), "way_material": e.get("way", {}).get("material", ""),
                "read_kind": rk.get("kind", ""), "read_door": rk.get("door", ""),
                "drawn_today": drawn_today(rid, d, ex, today, to),
                # FEAT.158: the client's one-way kind (OneWayKind, through exits_today.gd), "" for a way both ways.
                "one_way_kind": e.get("one_way_kind", ""),
                "says_one_way": "yes" if e.get("says_one_way") else "",
            }
            row["class"] = classify(row)
            rows.append(row)
    return rows


def ledge_pairs_of(folder):
    from bake.ways import way_records
    drawn = [way_records.ground_way(end) for _room, _direction, end in way_records.ends(way_records.read(way_records.path_in(folder)))]
    return {frozenset((way["lo"], way["hi"])) for way in drawn if way and way.get("piece") == "ledge"}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--indemma", default=REPO, help="the checkout whose data/world is read (default: this one)")
    ap.add_argument("--map", default="", help="the MMapper XML (default: tools/store_paths.py map)")
    ap.add_argument("--today", required=True, help="tools/exits_today.gd's dump")
    ap.add_argument("--out", default="", help="output folder (default: SCRATCH/exits_census, store_paths.scratch())")
    a = ap.parse_args()
    a.map = a.map or store_paths.map_path()
    a.out = a.out or os.path.join(store_paths.scratch(), "exits_census")

    rooms = load_map(a.map)
    today = json.load(open(a.today, encoding="utf-8"))
    heights = json.load(open(os.path.join(a.indemma, "data/world/heights.json")))["rooms"]
    steps = json.load(open(os.path.join(a.indemma, "data/world/steps.json")))["pairs"]
    step_pairs = {frozenset((p["hi"], p["lo"])): p for p in steps}
    ledge_pairs = ledge_pairs_of(os.path.join(a.indemma, "data/world"))
    reads = load_reading_kinds(a.indemma, a.map)

    rows = build_rows(rooms, today, heights, step_pairs, ledge_pairs, reads)

    os.makedirs(os.path.join(a.out, "samples"), exist_ok=True)
    cols = ["class", "from", "dir", "to", "to_count", "from_name", "to_name", "from_area", "to_area", "from_terrain",
            "to_terrain", "dz", "from_floor", "to_floor", "dh", "side_letter", "step_cut", "ledge", "exit_flags",
            "door_flags", "door_name_map", "door_name", "door_family", "secret", "reverse", "one_way",
            "reverse_door_flags", "from_space", "to_space", "crosses", "inner_space", "place_type", "inner_kind",
            "inner_display", "inner_icon", "front_way", "to_deathtrap", "way_kind", "way_material", "read_kind", "read_door",
            "drawn_today", "one_way_kind", "says_one_way"]
    clean = lambda v: str(v).replace("\t", " ").replace("\n", " ")
    with open(os.path.join(a.out, "census.tsv"), "w", encoding="utf-8") as f:
        f.write("\t".join(cols) + "\n")
        for r in sorted(rows, key=lambda r: (r["class"], int(r["from"]), DIRS.index(r["dir"]) if r["dir"] in DIRS else 9)):
            f.write("\t".join(clean(r[c]) for c in cols) + "\n")

    by_class = collections.defaultdict(list)
    for r in rows:
        by_class[r["class"]].append(r)
    summary = {}
    for c, rs in by_class.items():
        summary[c] = {
            "count": len(rs),
            "drawn": collections.Counter(coarse_drawn(r["drawn_today"]) for r in rs).most_common(6),
            "drawn_full": collections.Counter(r["drawn_today"] for r in rs).most_common(4),
            "terrains": collections.Counter("%s>%s" % (r["from_terrain"], r["to_terrain"]) for r in rs).most_common(4),
            "dirs": collections.Counter("v" if r["dir"] in ("up", "down") else "h" for r in rs),
            "one_way": sum(1 for r in rs if r["one_way"]),
            "named": sum(1 for r in rs if r["door_name"]),
            "secret": sum(1 for r in rs if r["secret"]),
            "crossing": sum(1 for r in rs if r["crosses"]),
            "read_kinds": collections.Counter(r["read_kind"] for r in rs if r["read_kind"]).most_common(5),
            "families": collections.Counter(r["door_family"] for r in rs if r["door_family"]).most_common(5),
            "place_kinds": collections.Counter("%s/%s" % (r["inner_kind"], r["inner_display"]) for r in rs if r["inner_space"]).most_common(4),
            "dh": [r["dh"] for r in rs if r["dh"]],
            "dz": collections.Counter(r["dz"] for r in rs).most_common(4),
            "examples": [],
        }
        picks = pick_samples(rs, 60)
        summary[c]["examples"] = ["%s %s>%s (%s)" % (r["from"], r["dir"], r["to"], r["from_name"]) for r in picks[:4]]
        write_samples(os.path.join(a.out, "samples", c + ".txt"), c, rs, picks, rooms)
    for c in summary:
        dh = [abs(float(x)) for x in summary[c].pop("dh")]
        dh.sort()
        summary[c]["dh_abs_median"] = round(dh[len(dh) // 2], 2) if dh else None
        summary[c]["dh_abs_p90"] = round(dh[int(len(dh) * 0.9)], 2) if dh else None
        summary[c]["with_heights"] = len(dh)
    # Secret doors by door family and instance crossings by display, for the cross tables.
    cross = {
        "secret_by_family": collections.Counter((r["class"], r["door_family"] or "-") for r in rows if r["secret"]),
        "secret_in_instance": collections.Counter((r["class"], r["place_type"]) for r in rows if r["secret"] and r["crosses"]),
        "instance_by_way": collections.Counter((r["class"], r["crosses"], "v" if r["dir"] in ("up", "down") else "h",
                                                "door" if "DOOR" in r["exit_flags"] else "-") for r in rows if r["crosses"]),
        "instance_spaces": collections.Counter((r["class"], r["inner_space"]) for r in rows if r["crosses"] == "in"),
    }
    kinds = one_way_kinds(rows)
    json.dump({"total": len(rows), "totals": totals(rows), "classes": summary, "one_way_kinds": kinds,
               "cross": {k: [[list(kk), v] for kk, v in c.most_common()] for k, c in cross.items()}},
              open(os.path.join(a.out, "classes.json"), "w", encoding="utf-8"), indent=1)
    tot = totals(rows)
    with open(os.path.join(a.out, "summary.txt"), "w", encoding="utf-8") as f:
        f.write("exits census (tools/exits_census.py), map %s\n" % map_seed.file_name(a.map))
        for k, v in tot.items():
            f.write("%-22s %d\n" % (k, v))
        f.write("\nclass\tcount\tone_way\tsecret\tdrawn today (coarse, top 3)\n")
        for c, sm in sorted(summary.items(), key=lambda x: (-x[1]["count"], x[0])):
            f.write("%s\t%d\t%d\t%d\t%s\n" % (c, sm["count"], sm["one_way"], sm["secret"],
                                              "; ".join("%s %d" % (k, n) for k, n in sm["drawn"][:3])))
        f.write("\none-way kind (OneWayKind, FEAT.158)\tcount\tside\tup/down\tsaid one way (DEATH wins over it)\n")
        for k, v in kinds.items():
            f.write("%s\t%d\t%d\t%d\t%d\n" % (k, v["count"], v["side"], v["updown"], v["marked"]))
    print(json.dumps(tot))
    print(json.dumps({c: s["count"] for c, s in sorted(summary.items(), key=lambda x: -x[1]["count"])}, indent=0))
    print("exits_census: wrote %s" % a.out)


def pick_samples(rs, n):
    """Up to n exits spread over areas, what is drawn today, door names and terrains: round robin over buckets."""
    if len(rs) <= n:
        return list(rs)
    buckets = collections.OrderedDict()
    for r in sorted(rs, key=lambda r: (r["from_area"], int(r["from"]), r["dir"])):
        k = (coarse_drawn(r["drawn_today"]), r["from_area"] or r["to_area"])
        buckets.setdefault(k, []).append(r)
    # Interleave the drawn kinds first, then areas inside each, so every drawn variant shows.
    by_drawn = collections.OrderedDict()
    for (drawn, area), lst in buckets.items():
        by_drawn.setdefault(drawn, []).append(lst)
    seen_pairs = set()
    out = []
    depth = 0
    while len(out) < n:
        progressed = False
        for drawn, lists in by_drawn.items():
            # one exit from the next area in this drawn kind
            for lst in lists:
                if depth < len(lst):
                    r = lst[depth]
                    key = frozenset((r["from"], r["to"]))
                    if key in seen_pairs:
                        continue
                    seen_pairs.add(key)
                    out.append(r)
                    progressed = True
                    break
            if len(out) >= n:
                break
            # rotate the area lists so the next round takes another area
            if lists:
                lists.append(lists.pop(0))
        if not progressed:
            depth += 1
            if depth > max(len(l) for ls in by_drawn.values() for l in ls):
                break
    return out[:n]


def room_block(label, room):
    if room is None:
        return "%s: (no room)\n" % label
    lines = ["%s: %s  \"%s\"  [%s]  area: %s  coord (%d, %d, %d)%s" % (
        label, room["id"], room["name"], room["terrain"], room["area"] or "-", room["x"], room["y"], room["z"],
        ("  server %s" % room["server"]) if room["server"] else "")]
    if room["load"]:
        lines.append("  load flags: " + ", ".join(room["load"]))
    exits = []
    for d, ex in room["exits"].items():
        bits = d + ">" + (",".join(ex["to"]) or "?")
        flags = [f for f in ex["xf"] if f not in ("ROAD",)] + ex["df"]
        if ex["name"]:
            flags.append("'%s'" % ex["name"])
        if flags:
            bits += "(" + " ".join(flags) + ")"
        exits.append(bits)
    lines.append("  exits: " + "  ".join(exits))
    for para in room["desc"].rstrip().split("\n"):
        lines.append("  | " + para)
    if room["note"]:
        lines.append("  note: " + room["note"].replace("\n", " "))
    return "\n".join(lines) + "\n"


def write_samples(path, cls, rs, picks, rooms):
    with open(path, "w", encoding="utf-8") as f:
        f.write("# %s: %d exits in the map; %d samples below (spread over areas and over what is drawn today)\n" % (
            cls, len(rs), len(picks)))
        f.write("# Census only (tools/census.py); nothing here is a reading. 'read kind' is the stored rr-6 reading's exit kind.\n\n")
        for i, r in enumerate(picks, 1):
            f.write("=== %d. %s %s -> %s  (%s)\n" % (i, r["from"], r["dir"], r["to"] or "?", cls))
            f.write("exit: flags [%s]  door flags [%s]  door name map '%s' / client '%s'  family '%s'  secret %s\n" % (
                r["exit_flags"] or "-", r["door_flags"] or "-", r["door_name_map"], r["door_name"],
                r["door_family"] or "-", r["secret"] or "no"))
            f.write("      reverse: %s%s  one-way: %s  targets: %s\n" % (
                r["reverse"] or "-", (" (door flags back: %s)" % r["reverse_door_flags"]) if r["reverse_door_flags"] else "",
                r["one_way"] or "no", r["to_count"]))
            f.write("      z change %s; drawn floors %s -> %s (dh %s); side letter %s%s%s\n" % (
                r["dz"] or "-", r["from_floor"] or "-", r["to_floor"] or "-", r["dh"] or "-", r["side_letter"] or "-",
                ("; step cut %s" % r["step_cut"]) if r["step_cut"] else "", "; ledge course" if r["ledge"] else ""))
            if r["crosses"]:
                f.write("      space: %s %s (%s; kind %s, display %s, icon %s); from %s to %s\n" % (
                    r["crosses"], r["inner_space"], r["place_type"], r["inner_kind"], r["inner_display"],
                    r["inner_icon"] or "-", r["from_space"] or "world", r["to_space"] or "world")
                    + ("      (the space's front way)\n" if r["front_way"] else ""))
            if r["way_kind"]:
                f.write("      client way: %s %s\n" % (r["way_kind"], r["way_material"]))
            if r["read_kind"] or r["read_door"]:
                f.write("      read kind: %s%s\n" % (r["read_kind"] or "-", ("  read door: " + r["read_door"]) if r["read_door"] else ""))
            f.write("drawn today: %s\n" % r["drawn_today"])
            back = rooms.get(r["to"], {}).get("exits", {}).get(OPP.get(r["dir"], ""), {}) if r["to"] else {}
            if back:
                f.write("drawn back (%s %s): see census.tsv row %s %s\n" % (r["to"], OPP[r["dir"]], r["to"], OPP[r["dir"]]))
            f.write(room_block("FROM", rooms.get(r["from"])))
            f.write(room_block("TO  ", rooms.get(r["to"]) if r["to"] else None))
            f.write("\n")


if __name__ == "__main__":
    main()
