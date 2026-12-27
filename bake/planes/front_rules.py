"""Building fronts and their requested dimensions before terrain fitting, shared by planes and sides."""
from bake.layout_py import overlay_check
from bake.shared import vocab

PIECES = ("tower", "dark_tower", "house", "hut", "chapel", "gate")
COURSE = "course"
SIZES = {"tower": (8.0, 8.0), "dark_tower": (10.0, 10.0), "house": (10.0, 8.0), "hut": (7.0, 6.0), "chapel": (9.0, 9.0), "gate": (12.0, 6.0)}
CITY = "town"
LETTER = vocab.letters(4)
HAND_KEYS = ("along", "width", "depth", "over_line", "drop")
OLD_KEYS = ("inside",)
CLIFF_SET = ("cliff",)
ROCK_DOOR = "rockdoor"
ROCK_LOOKS = ("inlay", "rockdoor")
ROCK_FACE = (9.0, 4.0)


def fronts_of(edges):
    """The front ways into buildings of an edge table: [{key, room, side (letter), dir (name), piece}], one per (room, side). A hand's
    gate (a great gate a hand sized: Moria's, the Last Bridge's fort) keeps its hand's place."""
    out, seen = [], set()
    for e in edges:
        p = e.get("portal") or {}
        face = p.get("face")
        city = p.get("piece") == CITY and bool(p.get("model"))
        course = p.get("piece") == COURSE
        if e.get("way_kind") != "portal" or p.get("look") != "model" or (p.get("piece") not in PIECES and not city and not course) or face not in ("a", "b"):
            continue
        if p.get("by") not in ("front", "hand") or (p.get("by") == "hand" and p.get("piece") == "gate"):
            continue
        name = str(e.get("dir_" + face, "")).lower()
        room = str(e.get(face, ""))
        if name not in LETTER or not room or (room, name) in seen:
            continue
        seen.add((room, name))
        front = {"key": e.get("key", ""), "room": room, "side": LETTER[name], "dir": name, "piece": "hut" if course else p["piece"],
                 "look": str(p.get("entrance_model") or ""), "into": str(e.get("b" if face == "a" else "a") or "")}
        if course:
            front["course"] = True
        elif hand_model_of(p):
            front["model_file"] = hand_model_of(p)
        if p.get("gated", False):
            front["gated"] = True
        hand = hand_of(e, p.get("hand_front"))
        space = str(p.get("space") or "")
        if space:
            front["space"], front["by"] = space, p.get("by")
        if hand:
            front["hand"] = hand
        out.append(front)
    for e in edges:
        d = e.get("door") or {}
        face = d.get("face")
        if e.get("way_kind") != "door" or d.get("look") not in ROCK_LOOKS or face not in ("a", "b"):
            continue
        name = str(e.get("dir_" + face, "")).lower()
        room = str(e.get(face, ""))
        if name not in LETTER or not room or (room, name) in seen:
            continue
        seen.add((room, name))
        size = float(d.get("size") or 1.0)
        out.append({"key": e.get("key", ""), "room": room, "side": LETTER[name], "dir": name, "piece": ROCK_DOOR, "look": "",
                    "set_into": CLIFF_SET[0], "hand": {"width": round(ROCK_FACE[0] * size, 2), "depth": ROCK_FACE[1]}})
    return out


def hand_of(e, said):
    """What a hand stated of the front of way `e` (its portal's `hand_front`): its HAND_KEYS. A hand that still stands the front inside its
    room (`inside` true: the old seat, deleted with ADR 0163) is refused: ValueError naming the way. Pure."""
    said = said or {}
    if any(said.get(k) for k in OLD_KEYS):
        raise ValueError("building front %s: a hand's `inside` front is no longer a seat (ADR 0163: every house stands outside its doorway); "
                         "take its place off the hand line (tools/place_by_hand.py)" % e.get("key", ""))
    return {k: v for k, v in said.items() if k in HAND_KEYS}


def beyond(e, room):
    """The front (fronts_of()) of way `e` from `room` when its building is drawn as a model whose footprint lies beyond the side (every
    building's, ADR 0163), else None: that model is the side (side_compose: no wall either side of its way; city_ring.front_of(): the
    town's ring goes round it; the user, 2026-11-16, at the Dunland camp's hide hut 12858: "cut off the village like twice")."""
    fronts = fronts_of([e])
    if not fronts or fronts[0]["room"] != room or fronts[0].get("course") or fronts[0].get("gated"):
        return None
    return fronts[0]


def rock_laid(e, laid):
    """True when way `e` is a door in the rock whose face the planes step laid (`laid`: side_small.building_laid_of()), from either of its rooms."""
    fronts = fronts_of([e])
    return bool(fronts) and fronts[0]["piece"] == ROCK_DOOR and (fronts[0]["room"], fronts[0]["side"]) in (laid or {})


def size_of(m):
    """(width, depth) units of a front `m` before the land has its say: the hand's (fronts_of() `hand`, both or neither), else its kind's
    (SIZES). A hand's size always wins over the kind's (MAPEDIT.623: the user's smaller tower never showed)."""
    hand = m.get("hand") or {}
    if "width" in hand and "depth" in hand:
        return float(hand["width"]), float(hand["depth"])
    if m.get("size"):
        return float(m["size"][0]), float(m["size"][1])
    piece = m["piece"]
    return SIZES[piece]


def hand_model_of(portal):
    """The model file a portal way (an edge row's `portal`) is given by its place or a hand, stood by the game at that way (PortalIcon.build()),
    "" for none: a course gate, a city's own model and side_small's built shape are no model of the way's own. A front with one stands it,
    never a door of another front's house (one_house(), ADR 0216: "We should never drop hand crafted models, unless hand-dropped"; FIX.707,
    the stables model at Jasper's Tavern 11964 W stood nowhere, a `with` door of the tavern at 11969 E). Pure."""
    model = str(portal.get("model") or "")
    if not model or portal.get("piece") in (CITY, COURSE) or model == overlay_check.MODEL_BUILT:
        return ""
    return model
