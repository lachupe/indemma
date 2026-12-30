from __future__ import annotations

import re

from bake.edges.kit_face import PARAPET_LOW
from bake.room_rules import wall_kits
from bake.shared import grid, vocab, words
from bake.side_pieces.ruined_kits import RUINED_KITS

RUN, KERB = "run", "kerb"
NAME = re.compile(r"\bbattlements?\b|\bramparts?\b|\bparapets?\b|\bcrenel+ations?\b|\bwall[- ]walks?\b", re.I)
LEAN = re.compile(r"\byou\s+lean\s+(?:on|against|over)\s+(?:the|a|this)\s+(?:battlements?|ramparts?|parapets?)\b", re.I)
KERB_LOW = 0.5
MOST = 1.8
STOREY, FLOOR, SKY = 4, 5, 8
ELEVATED_WALK = grid.LEVEL_HEIGHT - 0.5
OPEN = "open"
TOWER = re.compile(r"\b\w*towers?\b(?!-like)", re.I)
TIMBER_BUILT = re.compile(r"\b(?:wooden|timber)\b", re.I)
YARD = re.compile(r"\b(?:court ?yards?|yards?|bailey|ward|square|(?:inside|within) the walls?)\b", re.I)
SPIKE_WORDS = re.compile(r"\b(?:spikes?|stakes?|palisades?)\b", re.I)
STAKES_UP = re.compile(r"\b(?:spikes?|stakes?|palisades?)\b[^.]{0,80}?\b(five|six|seven|eight|nine|ten)\s+feet\s+into\s+the\s+air\b", re.I)
FEET = {"five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10}
FOOT = 0.3048
WATCH_RAIL_WORDS = re.compile(r"\b(?:rails?|railings?|leather\s+strips?)\b", re.I)
WATCH_RAIL = "woodsman_rail"
WATCH_LOW = 0.98
CLOSED_KINDS = ("closed", "void")
SIDES = vocab.directions(4)
OPPOSITE = vocab.opposite(4)
PROPS = "../props/"
ELVEN = ("elven", "silvan")

PIECES = {
    "old_stone": ("../house_parts/old_stone/battlement", 1.38, 1.0),
    "old_stone_blind": ("../house_parts/old_stone/battlement", 1.38, 1.0),
    "old_stone_ruined": ("../house_parts/old_stone/battlement-ruined", 1.38, 1.0),
    "mannish_ruined": (PROPS + "meshy-models-1123/Battlement_Mannish_Ruined", 1.38, 0.6),
    "numenorean_ruined": (PROPS + "meshy-mapedit-models/Numenorean_Battlement_Ruined", 1.3, 1.0),
    "elven": ("../house_parts/rivendell/battlement", 1.35, 1.0),
    "elven_ruined": ("../house_parts/rivendell/battlement-ruined", 1.35, 1.0),
    "kept": ("../house_parts/old_stone/battlement", 1.38, 1.0),
    "earth": ("../house_parts/earth_walls/bank-crest", 1.2, 1.0),
    "earth_stakes": (PROPS + "meshy-models-1123/Breastwork_Timber_Stakes", 1.8, 1.0),
}

ELVEN_STONE = ("elven", "rivendell", "havens")

PLAIN_FACTS = {"built": False, "cause": "stone", "face_kit": "numenorean", "family": "worked", "hewn": False, "kit": "numenorean", "look": "",
               "palette": "", "plain": False, "roofed": False, "saturation": -1.0, "tint": [1.0, 1.0, 1.0]}
RUINED_NAME = re.compile(r"\b(?:crumbling|ruin(?:ed|s)?|decay(?:ing|ed)|broken|fallen|eroded|collapsed)\b", re.I)
WORN_OWN = re.compile(r"\bthis\s+(?:[\w-]+,?\s+){0,3}?(?:crumbling|decaying|ruined)\s+(?:tower|battlements?|ramparts?|parapets?)\b", re.I)
HOLLOW = re.compile(r"\b(?:belly|hollow|trunk|inside|interior)\s+of\s+(?:a|an|the|this)\s+(?:\w+\s+){0,2}tree\b", re.I)
EDGE_WORDS = (
    ("palisade", re.compile(r"\bpalisades?\b|\bwooden spikes\b", re.I)),
    ("run", re.compile(r"\bbattlements?\b|\bcrenel+\w*|\bturretted walls?\b|\bembrasures\b", re.I)),
    ("iron", re.compile(r"\biron (?:fence|(?:(?:hand|guard)-?)?rail(?:ing)?s?)\b|\b(?:(?:hand|guard)-?)?rail(?:ing)?s? of [\w ]{0,24}(?:iron|steel)\b", re.I)),
    ("stone_rail", re.compile(r"\bstone (?:railing|balustrade)s?\b|\bbalustrades?\b", re.I)),
    ("wood_rail", re.compile(r"\b(?:fences?|(?:(?:hand|guard)-?)?rail(?:ing)?s?)\b", re.I)),
    ("high", re.compile(r"\bwalls?\b[^.]{0,20}\brises?\s+high\s+above\s+(?:you\b|the\s+(?:landing|platform|roof)\b)", re.I)),
    ("low", re.compile(r"\blow\s+(?:stone\s+)?walls?\b|\bwalls?\b[^.]{0,60}\bfrom floor level\b", re.I)),
    ("walled", re.compile(r"\bwalls?\b[^.]{0,40}\b(?:protect(?!ed\s+from\s+(?:the\s+)?(?:wind|weather))|(?<!the )surround|guard)\w*"
                          r"|\b(?:protected|surrounded|enclosed|guarded)\b[^.]{0,30}\bwalls?\b", re.I)),
)
TOWARDS = (r"\b(?:to|on|along|at)\s+the\s+%s(?:ern)?\b(?!\s+(?:wilderness|lands?|road|horizon))|"
           r"\b%s(?:ern)?\s+(?:side|wall|edge|part|half|palisade|battlements?|parapets?|railings?|fence)\b")
TIMBER_ON = ("tree", "ship")
CRESTS_OF = {"palisade": "palisade", "iron": "rivendell_rail", "stone_rail": "havens_rail", "wood_rail": "wood_rail"}
NO_EDGE = re.compile(r"\b(?:no|without|not\s+\w+\s+by)\s+(?:any\s+)?(?:walls?\s+(?:or|and|nor)\s+)?(?:(?:hand|guard)-?)?(?:rail(?:ing)?|fence|balustrade|parapet)s?\b"
                     r"|\bno\s+(?:wall|parapet)s?\s+(?:protects?|guards?)\b|\b(?:has|have|with)\s+no\s+walls?\b"
                     r"|\bnot\s+even\s+an?\s+(?:(?:hand|guard)-?)?(?:rail(?:ing)?|fence)\b", re.I)
BUT_SIDE = re.compile(r"\b(?:all(?:\s+other)?\s+(?:sides|directions)|every\s+side)\s+(?:but|except)(?:\s+for)?(?:\s+(?:to\s+)?the)?\s+(north|south|east|west)", re.I)
GONE = re.compile(r"\bwalls?\s+(?:is|are|has\s+been|have\s+been)\s+(?:completely\s+|entirely\s+|long\s+)?(?:gone|missing)\b", re.I)
REMAINING = re.compile(r"\bremaining\s+walls?,?\s+((?:(?:north|south|east|west)(?:ern)?(?:\s*(?:,|and)\s*)?)+)", re.I)
COMPASS = re.compile(r"\b(north|south|east|west)(?:ern)?\b", re.I)
FORTIFIED = re.compile(r"\b\w*towers?\b(?!-like)|\bbattlements?\b|\bramparts?\b|\bparapets?\b|\bgatehouses?\b|\bwall[- ]walks?\b|\bbalcon(?:y|ies)\b"
                       r"|\b(?:(?:north|south|east|west)(?:ern)?|city|castle|outer|inner)\s+walls?\b(?!\s+of\s+(?:a|an|the)\s+(?:\w+\s+){0,2}(?:hall|room|chamber|cavern)\b)"
                       r"|\bon\s+the\s+wall\b|\bwall\s+above\b|\babove\s+the\s+gates?\b", re.I)
BESIDE = re.compile(r"\b(?:before|below|beneath|under|beside|near|outside)\s+(?:the|a|an)\s+[\w ]+", re.I)
WOODEN = re.compile(r"\b(?:planks|boards|wooden\s+(?:platform|floor|roof|part\s+of))\b", re.I)


def room_is(world, rid, outdoors=False, facts=None, stated=False):
    room = (world.get("rooms") or {}).get(rid)
    row = (world.get("frame_rows") or {}).get(rid)
    if not room or row is None or len(row) <= SKY or (int(row[STOREY]) <= 0 and float(row[FLOOR]) < ELEVATED_WALK) or not (stated or NAME.search(room.get("name") or "") or LEAN.search(room.get("text") or "")):
        return False
    return row[SKY] == OPEN or bool(outdoors) or (facts is not None and not facts.get("roofed", True))


def rect(row):
    """A frame row's rectangle [west, south, east, north] in cells (north is +y)."""
    w, s = float(row[0]), float(row[1])
    return (w, s, w + float(row[2]), s + float(row[3]))


def beyond(row, side):
    """The strip of one cell beyond side `side` of frame row `row`."""
    w, s, e, n = rect(row)
    return {"north": (w, n, e, n + 1.0), "south": (w, s - 1.0, e, s), "east": (e, s, e + 1.0, n), "west": (w - 1.0, s, w, n)}[side]


def faces_in(world, rid, side):
    """Whether side `side` of battlement room `rid` faces in: a room of its frame lies in the strip beyond it, lower down, open to the sky and
    named as the place's inside (YARD)."""
    rows = world.get("frame_rows") or {}
    here = rows[rid]
    strip = grid.sized(beyond(here, side))
    for other, row in rows.items():
        if other == rid or len(row) <= SKY or int(row[STOREY]) >= int(here[STOREY]) or row[SKY] != OPEN:
            continue
        if not YARD.search(((world.get("frame_facts") or world.get("rooms") or {}).get(other) or {}).get("name") or ""):
            continue
        if grid.rects_overlap(strip, tuple(float(v) for v in row[:4])):
            return True
    return False


def placed_kits(frames):
    """{room: {people's kit: place's kit}} of the rooms of `frames` whose place's kits stand under the open sky too (wall_kits.placed_open())."""
    return {rid: wall_kits.placed_kits([fid]) for fid, frame in frames.items() if wall_kits.placed_open([fid]) for rid in frame["rooms"]}


def side_of(world, e, k):
    """RUN or KERB for face `k` ("a" or "b") of closed edge `e` where its room is a battlement room, else None."""
    if e.get("kind") not in CLOSED_KINDS or not e.get(k):
        return None
    side = e.get("dir_a") if k == "a" else (e.get("dir_b") or OPPOSITE.get(e.get("dir_a") or ""))
    if side not in SIDES:
        return None
    if not room_is(world, e[k], e.get("outdoors_" + k), e.get("kit_" + k)):
        stated = (e[k], side) in (world.get("hand_parapets") or ())
        return RUN if stated and room_is(world, e[k], e.get("outdoors_" + k), e.get("kit_" + k), True) else None
    leaned = LEAN.search(world["rooms"][e[k]].get("text") or "")
    return KERB if not leaned and faces_in(world, e[k], side) else RUN


def piece_of(kit, ruined):
    """(file, height, depth share) of the run on a face of wall kit `kit` (the face's, its ruined variant chosen: side_kits.ruined_of())."""
    kit = str(kit or "")
    if kit in PIECES:
        return PIECES.get(RUINED_KITS.get(kit) if ruined else kit, PIECES[kit])
    ruined = ruined or kit.endswith("_ruined")
    kit = wall_kits.people_of(kit)
    if kit in PIECES and not ruined:
        return PIECES[kit]
    if ruined:
        if kit.startswith(ELVEN_STONE):
            return PIECES["elven_ruined"]
        return PIECES["numenorean_ruined" if kit.startswith(("numenorean", "dwarven")) else "mannish_ruined"]
    return PIECES["elven" if kit.startswith(ELVEN_STONE) else "kept"]


def stake_height(text):
    """(metres over the walk, the words saying so) where `text` says how high its spikes stand, else (0.0, "")."""
    said = STAKES_UP.search(" ".join((text or "").split()))
    return (round(FEET[said.group(1).lower()] * FOOT, 1), said.group(0)) if said else (0.0, "")


def people_of(room):
    """The people's kit of a face of `room` the edge bake gave no kit facts: the elven one of an elven builder, ruined as the room wears it, else the plain one."""
    if room.get("culture") not in ELVEN:
        return PLAIN_FACTS["kit"]
    return "elven_ruined" if str(room.get("wear_kit") or "").endswith("_ruined") else "elven"


def current(facts):
    kit = facts["kit"]
    new, _, ruined = wall_kits.renewed("worked", kit, "", {}, wall_kits.people_of(kit))
    facts["kit"] = facts["face_kit"] = new
    if ruined:
        facts["ruin_kit"] = ruined
    return facts


def with_facts(world, e):
    out, placed = None, world.get("placed") or {}
    for k in ("a", "b"):
        how = side_of(world, e, k)
        room_rec = (world.get("rooms") or {}).get(e.get(k)) or {}
        if how is None:
            if (e.get("kind") in CLOSED_KINDS and e.get(k) and room_rec.get("watch_platform")
                    and WATCH_RAIL_WORDS.search(room_rec.get("text") or "")):
                facts = dict(e.get("kit_" + k) or current(dict(PLAIN_FACTS)))
                facts["crest"] = WATCH_RAIL
                facts["low"] = WATCH_LOW
                facts["roofed"] = False
                out = dict(out or e)
                out["kit_" + k] = facts
            continue
        facts = dict(e.get("kit_" + k) or PLAIN_FACTS)
        earth_walk = str(room_rec.get("wall_look") or "") == "earth"
        if earth_walk:
            earth_kit = "earth_stakes" if SPIKE_WORDS.search(room_rec.get("text") or "") else "earth"
            facts["kit"] = facts["face_kit"] = earth_kit
            facts["look"] = "earth"
            high, said = stake_height(room_rec.get("text")) if earth_kit == "earth_stakes" else (0.0, "")
            if high:
                facts["spike_height"], facts["spike_words"] = high, said
        elif not e.get("kit_" + k):
            kit = people_of(room_rec)
            if RUINED_NAME.search(room_rec.get("name") or ""):
                kit = kit.removesuffix("_ruined") + "_ruined"
            facts["kit"] = facts["face_kit"] = kit
        if not earth_walk and not e.get("kit_" + k):
            facts["kit"] = facts["face_kit"] = placed.get(e[k], {}).get(facts["kit"], facts["kit"])
            facts = current(facts)
        if (how == RUN and not earth_walk and WORN_OWN.search(" ".join((room_rec.get("text") or "").split()))
                and piece_of(facts.get("face_kit") or facts.get("kit"), False) == PIECES["kept"]):
            facts["kit"] = facts["face_kit"] = "old_stone_ruined"
        facts["battlement"] = how
        facts["low"] = KERB_LOW if how == KERB else facts.get("spike_height") or piece_of(facts.get("face_kit") or facts.get("kit"), False)[1]
        out = dict(out or e)
        out["kit_" + k] = facts
    return out or e


def roof_room(world, rid):
    room = (world.get("rooms") or {}).get(rid)
    if not room or not (room.get("built") or room.get("stands_on")) or room.get("undrawn") or HOLLOW.search(room.get("text") or ""):
        return False
    row = (world.get("frame_rows") or {}).get(rid)
    if (row[SKY] if row and len(row) > SKY else room.get("sky")) == "underground":
        return False
    return bool(room.get("stands_on")) or int(room.get("deck") or 0) > 0 or bool(row and len(row) > STOREY and int(row[STOREY]) > 0)


def stone_tower(room):
    name = BESIDE.sub("", room.get("name") or "")
    return bool(TOWER.search(name)) and room.get("stands_on") not in TIMBER_ON and not TIMBER_BUILT.search(name)


def on_tower(world, e):
    from bake.side_pieces import side_compose as sc
    return all(stone_tower(room) for _, room, _ in sc.faces_of(world, e))


def compass(text):
    return {m.group(1).lower() for m in COMPASS.finditer(text)}


def gone_walls(sentences):
    kept = set().union(*(compass(m.group(1)) for s in sentences for m in REMAINING.finditer(s)))
    gone = {}
    for sentence in sentences:
        if GONE.search(sentence):
            for side in compass(sentence) or (set(SIDES) - kept if kept else ()):
                gone[side] = sentence
    return gone


def edge_named(text, side):
    said = []
    sentences = re.split(r"(?<=[.!?])\s+", " ".join((text or "").split()))
    gone = gone_walls(sentences)
    if side in gone:
        return "low", gone[side]
    for sentence in sentences:
        here = " ".join(c for c in words.clauses_of(sentence) if not words.ELSEWHERE.search(c))
        found = "low" if NO_EDGE.search(here) else next((what for what, rx in EDGE_WORDS if rx.search(here)), None)
        if found and side in {m.group(1).lower() for m in BUT_SIDE.finditer(here)}:
            return "low", here
        if found:
            towards = {d for d in SIDES if re.search(TOWARDS % (d, d), here, re.I)}
            said.append((found, towards, here))
    mine = [s for s in said if side in s[1]] or [s for s in said if not s[1]]
    order = [what for what, _ in EDGE_WORDS]
    return min(((order.index(what), what, sentence) for what, _, sentence in mine), default=(None, None, ""))[1:]


def material(world, rid, kit=PLAIN_FACTS["kit"]):
    for e in sorted(world.get("storey_edges") or (), key=lambda d: d["key"]):
        for k in ("a", "b"):
            if e.get(k) == rid and e.get("kit_" + k):
                return dict(e["kit_" + k])
    facts = dict(PLAIN_FACTS)
    facts["kit"] = facts["face_kit"] = (world.get("placed") or {}).get(rid, {}).get(kit, kit)
    return current(facts)


def edge_facts(facts, what, sentence, room):
    facts = {k: v for k, v in facts.items() if k not in ("low", "crest", "battlement")}
    kit = str(facts.get("face_kit") or facts.get("kit") or "")
    tower = stone_tower(room)
    if ((what in ("run", "low") or (what is None and tower)) and RUINED_NAME.search(sentence + " " + (room.get("name") or ""))) or (what == "low" and "floor level" in sentence):
        kit = RUINED_KITS.get(kit) or facts.get("ruin_kit") or kit
        facts["kit"] = facts["face_kit"] = kit
    if what == "high":
        return dict(facts, cause="building")
    if what is None and (room.get("stands_on") in TIMBER_ON or (not tower and WOODEN.search("%s. %s" % (room.get("name") or "", room.get("text") or "")))):
        what = "wood_rail"
    if what == "run":
        return dict(facts, battlement=RUN, low=piece_of(kit, False)[1])
    if what in CRESTS_OF:
        from bake.side_pieces import side_kits as sk
        return dict(facts, crest=CRESTS_OF[what], low=sk.CRESTS[CRESTS_OF[what]][1])
    fortified = FORTIFIED.search("%s. %s" % (BESIDE.sub("", room.get("name") or ""), room.get("stands_on_quote") or ""))
    return dict(facts, low=KERB_LOW if what == "low" or (what is None and not fortified) else PARAPET_LOW)


def roof_edge(world, e):
    from bake.side_pieces import side_compose as sc
    from bake.side_pieces import side_open as so
    from bake.side_plan.side_hand import hand_of
    faces = sc.faces_of(world, e)
    if not faces or not so.no_exit(e) or hand_of(world.get("hand_sides"), faces):
        return None, False
    if not all(roof_room(world, rid) and so.open_sky(e, rid) for rid, _, _ in faces):
        return None, False
    out, named = dict(e), False
    for rid, room, side in faces:
        k = so.face_letter(e, rid)
        what, sentence = edge_named(room.get("text"), side)
        named = named or what is not None
        own = people_of(room) if what == "run" else PLAIN_FACTS["kit"]
        out["kit_" + k] = edge_facts(dict(e.get("kit_" + k) or material(world, rid, own)), what, sentence, room)
    return out, named
