from __future__ import annotations

import re

from bake.room_rules import wall_kits
from bake.edges import doors as door_rules
from bake.room_rules.room_facts import presentation as p
from bake.room_rules.room_facts import words
from bake.room_rules.side_records import boundary

INLAID_LOOKS = ("inlay", "rockdoor")
PICTURE_AREAS = ("moria",)
MADE_LOOKS = ("growth", "rock", "ground", "fence", "log", "cloth", "barred") + INLAID_LOOKS
HEAP_NAMES = "(rocks|boulders|rubble|rockslide|rockfall|debris|scree|stones|pebbles|piles?|garbage|bones|detritus|collapse)$|^(rubble|rockslide|rockfall|loose|crumbled)"
LOG_LENGTH = (9.0, 11.5)
LOG_THICK = (1.0, 1.35)
IRON_KEY = "cave_mouth.IRON_WORDS"
SEEN_FAMILIES = ("gate", "iron_gate", "grate", "portcullis")
NAME_FAMILIES = (
    ("portcullis", "portcullis"),
    ("grate", "gra(?:te|ting)|grill"),
    ("iron_gate", "iron(?:bar|gate|door|lock)|^bars?$|^barred|iron ?(?:bar|gate|door)|^cages?$"),
    ("trapdoor", "trap ?door|hatch"),
    ("archway", "^(?:arch|archway|gateway|(?:oaken|stone) ?arch|arched ?(?:opening|doorway))$"),
    ("curtain", "curtain|drape|tent ?flap"),
    ("gate", "^(?:gates?|(?:iron|wooden|timber|large|big|heavy|great|tall|water|castle|city|main|outer|inner|old) ?gates?)$"),
)
KIND_FAMILIES = {"gate": "gate", "gate_in_fence": "gate", "wicket": "gate", "grate": "grate", "portcullis": "portcullis",
                 "trapdoor": "trapdoor", "hatch": "trapdoor", "archway": "archway", "gap_in_hedge": "gap_in_hedge", "curtain": "curtain",
                 "tent_flap": "curtain", "hole_in_fence": "gap_in_hedge"}
BARS_WORDS = "iron|bars|barred|grate|grating|grille|portcullis"
OPEN_KINDS = ("door", "gate", "gate_in_fence", "wicket", "grate", "portcullis")
NAMED_OPENINGS = ("doorway", "curtain")
CLOTH_OPENING_WORDS = "curtain|drape|flap"
PALISADE_RING_GATE = 3
EARTH = "earth"
FURNITURE_PIECES = (
    {"words": "bookcase|bookshel|shel|cabinet|cupboard|wardrobe|closet|dresser|(?:wine|weapon)racks?$", "piece": "shelf", "width": 0.9, "height": 3.2, "depth": 0.4, "lie": 0},
    {"words": "barrel|cask|firkin|keg", "piece": "barrel_wood", "width": 0.8, "height": 0.0, "depth": 0.4, "lie": 1},
    {"words": "coffin|sarcophag|tomb", "piece": "coffin", "width": 0.42, "height": 2.3, "depth": 0.4, "lie": 2},
    {"words": "altar", "piece": "altar_stone", "width": 0.75, "height": 1.1, "depth": 0.4, "lie": 0},
    {"words": "desk|table", "piece": "table", "width": 0.8, "height": 0.95, "depth": 0.4, "lie": 0},
    {"words": "statu|sculpt|idol|effigy", "piece": "statue", "width": 0.6, "height": 2.6, "depth": 0.5, "lie": 0},
    {"words": "pillar|column", "piece": "column", "width": 0.6, "height": 3.2, "depth": 0.5, "lie": 0},
    {"words": "fireplace|hearth", "piece": "hearth", "width": 0.9, "height": 1.6, "depth": 0.5, "lie": 0},
    {"words": "", "piece": "crate", "width": 0.45, "height": 1.3, "depth": 0.4, "lie": 0},
)
SLIDING_PANEL = "sliding_panel"
LEAF_MATERIAL = {"thicket": "growth", "branches": "growth", "log": "growth", "growth": "growth", "boulder": "rock", "heap": "rock",
                 "plug": "rock", "inlay": "rock", "rockdoor": "rock", "burrow": "earth", "cloth": "cloth", "carpet": "cloth",
                 SLIDING_PANEL: "silver"}
WAY_ONLY_NAMES = "^passage(?:way)?s?$"
WORD_LEAVES = {"growth": "thicket", "cloth": "cloth", "rock": "boulder"}
BUILT_LEAVES = ("plank", "kit", "pair", "timber_gate", "slab")
SURFACE_GROWTH = "moss|lichen|algae|fung|mou?ld|slime"
OWN_CONCEALING = ("cloth", "furniture")
BANK_LEAVES = ("heap", "boulder")
PLANK_LIDS = ("hatch", "trapdoor")
GATE_LEAVES = ("field_gate", "palisade_gate")
FOUND_METALS = (("silver", "door_look.SILVERY"), ("bronze", "door_look.BRONZE"))
METAL_LEAVES = ("iron", "bronze", "silver")
HUNG_FOUND = ("kit", "board")
ARCH_FORMS = (("small", r"\b(?:small|low)\s+arch(?:way)?\b"),
              ("carved", r"\barch(?:way)?\b[^.;]{0,60}\bcarv\w*|\bcarv\w*[^.;]{0,60}\barch(?:way)?\b"))
OPEN_SIDE_WORDS = ("open (?:to|onto|towards?|on|air|side|edge)", "rails?", "railings?", "balustrades?", "parapets?", "unwalled")


def wooden_name(said):
    return said.startswith(("wood", "oak", "pine"))


def look_leaf(look, name):
    row = wall_kits.look_row(look)
    if wall_kits.leaf_from(row) is None:
        return False
    said = name.lower()
    if any(word in said for word in row.get("has", ())):
        return True
    return bool(row.get("plain", False)) and (not said or not door_rules.material_door(said) or wooden_name(said))


def dressed(facts):
    kind = str(facts.get("side_kind", ""))
    return kind == "stone" or (kind == "rock" and bool(str(facts.get("kit", {}).get("kit", ""))))


def kit_walled(facts, face="kit"):
    return bool(facts.get(face)) and str(facts.get("side_kind", "")) not in ("hedge", "fence")


def made_of(facts):
    door = facts.get("door", {})
    family = str(door.get("family", ""))
    if str(door.get("look", "")) in INLAID_LOOKS:
        return str(door["look"])
    if dressed(facts):
        if not family and str(door.get("look", "")) in ("cloth", "barred"):
            return str(door["look"])
        if family == "growth" and str(door.get("growth", {}).get("style", "")) != "branches":
            return ""
        if family == "rock" and not door_rules.door_wall(str(door.get("named", ""))):
            return ""
        return family
    look = str(door.get("look", ""))
    return look if look in MADE_LOOKS else family


def family_in_wall(facts):
    made = made_of(facts)
    if not kit_walled(facts):
        return made
    door = facts.get("door", {})
    entry = facts.get("entry", {})
    if made == "rock" and door_rules.door_wall(str(door.get("named", ""))):
        return "wall"
    if made not in ("furniture", "cloth") and entry and (p.seamless_door(entry) or int(entry.get("shown_face", 0)) != 0):
        return "wall"
    return made


def heap_named(name):
    return bool(name) and words.compiled(HEAP_NAMES).search(name.lower()) is not None


def heap_of(door):
    return any(heap_named(str(name or "")) for name in list(door.get("names", ())) + [door.get("named", "")])


def read_of(facts):
    door = facts.get("door", {})
    reading = facts.get("reading", {})
    vertical = bool(str(facts.get("vertical", "")))
    name = str(door.get("called", door.get("named", ""))) if vertical else str(door.get("named", ""))
    lowered = name.lower()
    for family, pattern in NAME_FAMILIES:
        if words.compiled(pattern).search(lowered):
            return {"family": family, "by": 'the door\'s name "%s"' % name, "named": True}
    if name and lowered not in ("door", "doors") and (boundary.door_family(lowered) != "" or door_rules.material_door(lowered)
                                                      or boundary.stone_door(lowered)):
        return {}
    kind = str(reading.get("kind", ""))
    family = KIND_FAMILIES.get(kind, "")
    if not family:
        return {}
    row_words = ("%s %s" % (reading.get("look", ""), reading.get("material", ""))).lower()
    if family == "gate" and words.compiled(BARS_WORDS).search(row_words):
        family = "iron_gate"
    return {"family": family, "by": "the reading's exit kind %s (%s)" % (kind, row_words.strip())}


def stated(row, kinds):
    return str(row.get("kind", "")) in kinds and str(row.get("said", "")) == "stated"


def named_opening(facts):
    door = facts.get("door", {})
    rows = facts.get("words", [])
    own = rows[0] if rows else {}
    if not door.get("secret", False) or str(facts.get("vertical", "")) or str(door.get("named", "")) or not stated(own, NAMED_OPENINGS):
        return {}
    return own


def opening_leaf(facts):
    own = named_opening(facts)
    if not own or facts.get("far_door", False) or any(stated(row, OPEN_KINDS) for row in facts.get("words", [])):
        return ""
    cloth = str(own["kind"]) == "curtain" or words.compiled(CLOTH_OPENING_WORDS).search(str(own.get("look", "")).lower())
    return "cloth" if cloth else "none"


def arch_leaf(facts, made, called, secret, by):
    door = facts.get("door", {})
    kit = str(facts.get("face_kit", facts.get("kit", {}).get("kit", "")))
    if made == "rock" and facts.get("plug", False):
        by["leaf"] = "a vast place's boulder door in its rock (MapPresentation.boulder_door())"
        return {"leaf": "plug"}
    if made == "growth" and str(door.get("growth", {}).get("style", "")) == "branches":
        by["leaf"] = "a door named for branches in an arch: cut branches heaped across it (MAPEDIT.133)"
        return {"leaf": "branches"}
    if made in ("growth", "ground"):
        by["leaf"] = "a tangle of roots or growth in the rock's own arch"
        return {"leaf": "thicket"}
    if made == "rock":
        heap = heap_of(door)
        by["leaf"] = "%s in the cave's own arch" % ("a heap of stones by a name of it (HEAP_NAMES)" if heap else "a boulder")
        return {"leaf": "heap" if heap else "boulder"}
    if made == "barred":
        by["leaf"] = "a door of iron bars in the arch (look barred)"
        return {"leaf": "iron_gate"}
    if not wall_kits.hangs_leaf(kit):
        by["leaf"] = "the kit %s carries its own doors in its doorway: no leaf (WallKits.hangs_leaf())" % kit
        return {"leaf": "none"}
    if not secret and look_leaf(str(facts.get("wall_look", "")), called):
        by["leaf"] = "the %s walls' own gate (WallKitRule.look_leaf()): the room's look says the door, before its kit's default leaf" % str(facts.get("wall_look", ""))
        return {"leaf": "timber_gate"}
    own = wall_kits.leaf_of(kit, "" if secret else called)
    if own is not None:
        pair = bool(own.get("pair", False))
        by["leaf"] = "the kit %s's own leaf%s (WallKits.leaf_of())" % (kit, " pair" if pair else "")
        return {"leaf": "pair" if pair else "kit", "kit": kit}
    by["leaf"] = "the dungeon kit's plain leaf in the arch (no kit leaf of %s)" % (kit if kit else "the face")
    return {"leaf": "kit", "kit": kit}


def seen_leaf(facts, kind, by):
    read = read_of(facts)
    family = str(read.get("family", ""))
    if family not in SEEN_FAMILIES:
        return {}
    leaf = ""
    if family in ("iron_gate", "grate"):
        leaf = "iron_gate"
    elif family == "portcullis":
        leaf = "portcullis"
    elif kind in ("fence", "hedge") or facts.get("hedge_gate", False):
        leaf = "palisade_gate" if int(facts.get("palisade", 0)) > 0 else "field_gate"
    elif int(facts.get("palisade", 0)) > 0 and not kit_walled(facts):
        leaf = "palisade_gate"
    elif kit_walled(facts) and read.get("named", False):
        door = facts.get("door", {})
        own = arch_leaf(facts, "", str(door.get("called", door.get("named", ""))), False, by)
        by["leaf"] = "read as a gate: %s; %s" % (str(read.get("by", "")), str(by.get("leaf", "")))
        return own
    elif kit_walled(facts) or kind == "stone":
        leaf = "timber_gate"
    else:
        leaf = "field_gate"
    by["leaf"] = "read as %s: %s (seen_leaf(), FIX.512)" % (family, str(read.get("by", "")))
    return {"leaf": leaf}


def read_leaf(facts, made, kind, by):
    read = read_of(facts)
    family = str(read.get("family", ""))
    if not family or family in SEEN_FAMILIES or (made and made != "barred") or facts.get("door", {}).get("secret", False):
        return {}
    if facts.get("shuts") and family in ("archway", "gap_in_hedge"):
        return {}
    leaf = {"trapdoor": "plank", "archway": "none", "gap_in_hedge": "none", "curtain": "cloth"}.get(family, "")
    by["leaf"] = "read as %s: %s (read_of())" % (family, str(read.get("by", "")))
    return {"leaf": leaf}


def vertical_leaf(family, name, direction, by):
    lowered = name.lower()
    if family == "growth":
        by["leaf"] = "a way up or down closed by growth: a clump of it over the hole"
        return "growth"
    if family == "rock":
        by["leaf"] = "a way up or down closed by rock: a boulder over the shaft"
        return "boulder"
    if family == "cloth":
        by["leaf"] = "a way up or down under a carpet or a rug"
        return "carpet"
    if family == "furniture":
        if words.rx("room_exits.COFFIN").search(lowered):
            by["leaf"] = "a way under a coffin (room_exits.COFFIN)"
            return "coffin"
        if "altar" in lowered:
            by["leaf"] = "a way under an altar"
            return "altar"
    if words.rx("ground_ways.PATH_NAMES").search(lowered):
        by["leaf"] = "a way up or down the door calls a path: the way itself, no lid over it"
        return "none"
    by["leaf"] = "the plank lid between rails over a way %s" % direction
    return "hatch" if direction == "up" else "trapdoor"


def sliding_panel(facts):
    """Whether a hidden door up or down lies under water on both sides (`panel`: the exit readings and the words of its two rooms, given for no
    other door), is read as an alloy of silver and iron, and is called a sliding panel by one of the two rooms."""
    panel = facts.get("panel", {})
    if not facts.get("door", {}).get("secret", False):
        return False
    alloy = any(stated(row, OPEN_KINDS) and words.rx("door_look.LEAF_METAL").search(str(row.get("material", "")).lower())
                and words.rx("door_look.SILVER_IRON").search(str(row.get("look", "")).lower()) for row in panel.get("readings", ()))
    return alloy and any(words.rx("door_look.SLIDING_PANEL").search(" ".join(str(text).lower().split())) for text in panel.get("texts", ()))


def leaf_of(facts, by):
    door = facts.get("door", {})
    vertical = str(facts.get("vertical", ""))
    if vertical and sliding_panel(facts):
        by["leaf"] = "a hidden way between two rooms under water, read as silver and iron, that a room calls a sliding panel (sliding_panel())"
        return {"leaf": SLIDING_PANEL}
    if vertical:
        return {"leaf": vertical_leaf(str(door.get("family", "")), str(door.get("called", "")), vertical, by)}
    made = made_of(facts)
    called = str(door.get("called", door.get("named", "")))
    secret = bool(door.get("secret", False))
    walled = kit_walled(facts)
    kind = str(facts.get("side_kind", ""))
    if facts.get("city_gate", False):
        by["leaf"] = "a way into a town or village drawn as its model: the model has a gate in its own wall, no leaf of the side's"
        return {"leaf": "none"}
    if facts.get("hand_open", False):
        by["leaf"] = "a hand's entrance states no door (instances_hand `door` none): the mouth stands open, the way is walked through"
        return {"leaf": "none"}
    if facts.get("walked", False):
        by["leaf"] = "a hand states a path over this unnamed door: no gate stands there, the way is walked through"
        return {"leaf": "none"}
    if facts.get("stated_open", False):
        by["leaf"] = "a hand states the hidden door's side open (`boundaries` none): no leaf, the way is walked through"
        return {"leaf": "none"}
    if facts.get("own_gate", False):
        by["leaf"] = "the town's own ring has a gate on this side (ring_course.assembly_at()): its assembly's leaves hang there, the town's model stands on the other face alone"
        return {"leaf": "timber_gate"}
    if str(door.get("leaf_said", "")) == "plank":
        by["leaf"] = "a hand's door_leaves: plank (MapPresentation.stated_leaf())"
        return {"leaf": "plank"}
    opening = opening_leaf(facts)
    if opening:
        by["leaf"] = "the room's own words name the opening: %s, no door (named_opening())" % ("a hanging" if opening == "cloth" else "a doorway")
        return {"leaf": opening}
    if made in INLAID_LOOKS:
        by["leaf"] = "the look %s: a hidden door in a smooth rock face (MAPEDIT.77 c)" % made
        return {"leaf": made}
    seen = seen_leaf(facts, kind, by)
    if seen:
        return seen
    in_wall = family_in_wall(facts)
    if walled and in_wall in ("wall", "furniture", "cloth"):
        by["leaf"] = "in a kit wall, a door that is %s: no arch (RoomDoors.leaf_family())" % in_wall
        return {"leaf": {"wall": "slab", "furniture": "furniture", "cloth": "cloth"}[in_wall], "model": str(facts.get("model", ""))}
    said = read_leaf(facts, made, kind, by)
    if said:
        return said
    if facts.get("in_trunk", False) and not made:
        by["leaf"] = "a door nothing else names inside a tree's trunk: planks in the wood, no kit's own leaf (MAPEDIT.891)"
        return {"leaf": "plank"}
    if walled:
        return arch_leaf(facts, made, called, secret, by)
    gate_of = int(facts.get("palisade", 0))
    inside = bool(facts.get("inside_fence", False)) and not made
    if (made == "fence" or inside) and (kind == "fence" or gate_of > 0):
        by["leaf"] = "%s%s" % ("the town's model stands on the other face: the gate of this face's own fence" if inside else "a door built in the country in a fence side",
                               " (Settlements.palisade_gate() %d)" % gate_of if gate_of > 0 else "")
        staked = inside and bool(facts.get("gem_palisade", False))
        if staked:
            by["leaf"] += ", of the palisade this space's gem states"
        return {"leaf": "palisade_gate" if gate_of > 0 or staked else "field_gate"}
    if kind == "hedge" and facts.get("hedge_gate", False):
        by["leaf"] = "a door the side's words call a gate in a hedge (MapPresentation.side_style() gate)"
        return {"leaf": "field_gate"}
    if made == "ground":
        by["leaf"] = "the mouth of a burrow or a den (look ground)"
        return {"leaf": "burrow"}
    if made == "rock":
        heap = heap_of(door)
        by["leaf"] = "a door of rock out of doors: %s" % ("a heap of stones by a name of it (HEAP_NAMES)" if heap else "a boulder of the bank")
        return {"leaf": "heap" if heap else "boulder"}
    if made == "log":
        by["leaf"] = "a fallen tree across the way (look log)"
        return {"leaf": "log"}
    if made == "growth":
        branches = str(door.get("growth", {}).get("style", "")) == "branches"
        by["leaf"] = "a way through growth: %s (MapPresentation.growth_look() style)" % ("cut branches" if branches else "a thicket")
        return {"leaf": "branches" if branches else "thicket"}
    if made == "cloth":
        by["leaf"] = "a hanging over the gap (look cloth)"
        return {"leaf": "cloth", "model": str(facts.get("model", ""))}
    if made == "barred":
        by["leaf"] = "a door of bars (look barred)"
        return {"leaf": "iron_gate"}
    by["leaf"] = "no kit wall, nothing natural: a plain plank door between posts (WayObject.leaf_node())"
    return {"leaf": "plank"}


def word_leaf(door, by):
    name = str(door.get("named", ""))
    family = str(door.get("family", ""))
    surface = words.compiled(SURFACE_GROWTH)
    if surface.search(name.lower()):
        name = surface.sub("", name.lower()).lstrip("ys ")
        family = boundary.door_family(name)
        door = dict(door, named=name, names=[name])
    if family not in WORD_LEAVES or door_rules.door_wall(name):
        return ""
    leaf = WORD_LEAVES[family]
    if family == "growth" and str(door.get("growth", {}).get("style", "")) == "branches":
        leaf = "branches"
    elif family == "rock" and heap_of(door):
        leaf = "heap"
    elif family == "rock" and boundary.ground_door(name):
        leaf = "burrow"
    by["leaf"] = 'the door\'s word "%s" names %s, its own leaf %s over a built one (WORD_LEAVES): %s' % (name, family, leaf, str(by.get("leaf", "")))
    return leaf


def worded_leaf(facts, by):
    picked = leaf_of(facts, by)
    if str(facts.get("vertical", "")) or str(picked["leaf"]) not in BUILT_LEAVES:
        return picked
    own = word_leaf(facts.get("door", {}), by)
    return {"leaf": own} if own else picked


def pictured(catalogue, rid, direction):
    if rid not in catalogue.rooms:
        return False
    rooms = [rid] + [str(to) for to in catalogue.exits_of(rid).get(direction, {}).get("outgoing", ())]
    return any(named in catalogue.field(room, "area", "").lower() for room in rooms if room in catalogue.rooms for named in PICTURE_AREAS)


def furniture_of(name):
    lowered = words.normalize(name)
    for spec in FURNITURE_PIECES:
        if spec["words"] and words.compiled(spec["words"]).search(lowered):
            return spec
    return FURNITURE_PIECES[-1]


def cloth_of(name):
    lowered = name.lower()
    if "web" in lowered:
        return "web"
    if words.rx("room_doors.CLOTH_FLAT").search(lowered):
        return "woven"
    return "hide" if lowered.endswith(("hide", "fur")) else "folded"


def face_kit_of(facts):
    return str(facts.get("face_kit", facts.get("kit", {}).get("kit", "")))


def material_of(facts, leaf, by):
    door = facts.get("door", {})
    name = str(door.get("named", "")).lower()
    kit = facts.get("kit", {})
    if leaf == "none":
        by["material"] = "no leaf hangs"
        return ""
    if leaf == SLIDING_PANEL:
        by["material"] = "the alloy the exit's reading states (sliding_panel())"
        return LEAF_MATERIAL[leaf]
    if boundary.stone_door(name):
        by["material"] = "the name's stone (map_presentation.STONE_DOOR)"
        return "marble" if name.startswith("marble") else "granite" if name.startswith("granite") else "stone"
    read = read_of(facts)
    if str(read.get("family", "")) in ("iron_gate", "grate", "portcullis") and leaf in ("iron_gate", "portcullis", "hatch", "trapdoor"):
        by["material"] = "bars: %s (read_of())" % str(read.get("by", ""))
        return "iron"
    if door_rules.material_door(name):
        by["material"] = "the name's material (map_presentation.MATERIAL_DOOR)"
        return "timber" if wooden_name(name) else "iron"
    if leaf in ("iron_gate", "portcullis") or (name and words.rx(IRON_KEY).search(name)):
        by["material"] = "bars or a metal by the name (%s)" % IRON_KEY
        return "iron"
    made = LEAF_MATERIAL.get(leaf, "")
    if made:
        by["material"] = "the leaf %s" % leaf
        return made
    if leaf in ("slab", "kit", "pair") and (str(kit.get("family", "")) == "natural" or str(door.get("family", "")) == "rock"):
        by["material"] = "a leaf of the wall's natural rock (the face's kit family)"
        return "rock"
    if leaf == "slab" or (leaf in ("kit", "pair") and (wall_kits.stone_leaf(face_kit_of(facts))
                                                       or str(door.get("family", "")) == "wall")):
        by["material"] = "a leaf of the wall's dressed stone"
        return "stone"
    if str(facts.get("wall_look", "")) == EARTH and leaf == "plank":
        by["material"] = "a plank door in walls of earth"
        return "timber"
    by["material"] = "a built leaf of wood"
    return "timber"


def described_openly(facts, by):
    if not facts.get("door", {}).get("secret", False) or str(facts.get("vertical", "")):
        return False
    if facts.get("hand_open", False):
        by["described"] = "ADR 0504: a hand's entrance states no door: drawn open from the start, unfound in every other respect"
        return True
    if facts.get("seen_gate", False):
        by["described"] = "ADR 0145: a hand says the gate is in plain sight (MapPresentation.seen_gate())"
        return True
    rows = facts.get("words", [])
    row = rows[0] if rows else {}
    if stated(row, OPEN_KINDS) or named_opening(facts):
        by["described"] = "ADR 0145: the room's words state a %s there (%s)" % (str(row["kind"]), str(row.get("look", "")).strip())
        return True
    return False


def runed(facts):
    said = [str(facts.get("door", {}).get("named", ""))] + [str(row.get("look", "")) for row in facts.get("words", [])]
    return any(words.rx("door_look.RUNED").search(text.lower()) for text in said)


def hard_by_reading(facts):
    rows = [(str(row.get("look", "")).lower(), str(row.get("material", "")).lower()) for row in facts.get("words", [])]
    if any(words.rx("door_look.LEAF_WOOD").search(stuff) for _look, stuff in rows):
        return False
    return any(words.rx("door_look.LEAF_METAL").search(stuff)
               or (words.rx("door_look.LEAF_STONE").search(stuff) and not words.rx("door_look.LIKE_THE_WALL").search(look)) for look, stuff in rows)


def never_timber(facts):
    return boundary.stone_door(str(facts.get("door", {}).get("named", "")).lower()) or runed(facts) or hard_by_reading(facts)


def metal_of(facts):
    if boundary.stone_door(str(facts.get("door", {}).get("named", "")).lower()) or runed(facts) or not hard_by_reading(facts):
        return ""
    if any(words.rx("door_look.OF_BARS").search(str(row.get("look", "")).lower()) for row in facts.get("words", [])):
        return ""
    for row in facts.get("words", []):
        stuff = str(row.get("material", "")).lower()
        if words.rx("door_look.LEAF_METAL").search(stuff) and not words.rx("door_look.LEAF_STONE").search(stuff):
            said = "%s %s" % (stuff, str(row.get("look", "")).lower())
            return next((metal for metal, word in FOUND_METALS if words.rx(word).search(said)), "iron")
    return ""


def hangs_metal(facts):
    return bool((wall_kits.leaf_of(face_kit_of(facts), str(facts.get("door", {}).get("named", ""))) or {}).get("metal", False))


def carving_of(facts, look):
    culture = str(facts.get("culture", ""))
    leaf, material = (look["found_leaf"], look["found_material"]) if look["found_leaf"] else (look["leaf"], look["material"])
    if leaf == "board" and material in METAL_LEAVES:
        return door_rules.carved_model("metal", culture)
    model = door_rules.carved_model("wood", culture)
    if not model or leaf not in ("plank", "board") or material != "timber":
        return ""
    for row in facts.get("words", []):
        stuff = str(row.get("material", "")).lower()
        if (wooden_name(stuff) or stuff == "timber") and words.rx("door_look.CARVED").search(str(row.get("look", "")).lower()):
            return model
    return ""


def shown_from_one_side(facts):
    entry = facts.get("entry", {})
    return int(entry.get("shown_face", 0)) != 0 and not p.seamless_door(entry) and not made_of(facts)


def plain_from_one_side(facts):
    if not shown_from_one_side(facts) or never_timber(facts):
        return False
    kit = face_kit_of(facts)
    return str(facts.get("built_kit", {}).get("family", "")) == "worked" and (wall_kits.timber_leaf(kit) or not wall_kits.stone_leaf(kit))


def found_of(facts, leaf, by):
    door = facts.get("door", {})
    if leaf == "none" or not door.get("secret", False) or facts.get("city_gate", False) or facts.get("own_gate", False):
        return {}
    if leaf == SLIDING_PANEL:
        by["found_leaf"] = "the bed conceals a sliding panel until it is found: found, it stays itself"
        return {}
    if leaf in OWN_CONCEALING:
        by["found_leaf"] = "D4: a %s leaf is of the room's own stuff: found, it stays itself (OWN_CONCEALING)" % leaf
        return {}
    if leaf in BANK_LEAVES:
        by["found_leaf"] = "D4: a %s leaf is of the bank's own rock: found, it stays itself (BANK_LEAVES)" % leaf
        return {}
    if str(read_of(facts).get("family", "")) in SEEN_FAMILIES:
        by["found_leaf"] = "D4: a door the words name as one anyone sees, drawn as itself once found (FIX.475, FIX.512)"
        return {}
    metal = metal_of(facts) if leaf in ("kit", "pair", "plank") or (leaf == "slab" and shown_from_one_side(facts)) else ""
    if metal and leaf in ("kit", "pair") and hangs_metal(facts):
        by["found_leaf"] = "read as metal and hung with the kit's own leaf of metal: found, it stays itself (hangs_metal())"
        return {}
    if metal:
        by["found_leaf"] = "a door the rooms' words read as metal: found, it is a plated leaf of that metal (metal_of())"
        return {"leaf": "board", "material": metal}
    if leaf in ("kit", "pair") and wall_kits.timber_leaf(face_kit_of(facts)) and not never_timber(facts):
        by["found_leaf"] = "a stone wall's kit whose own leaf is timber: found, it wears that leaf in timber (WallKits.timber_leaf())"
        return {"leaf": "kit", "material": "timber"}
    if leaf == "slab" and words.rx("door_look.WOOD_BOARD").search(str(door.get("named", "")).lower()):
        by["found_leaf"] = "a slab of the wall named for wood: found, it is a board (door_look.WOOD_BOARD)"
        return {"leaf": "board", "material": "timber"}
    if leaf == "slab" and plain_from_one_side(facts):
        by["found_leaf"] = "a slab only because one of its rooms does not show the door: found, it is the plank door the other room knows (plain_from_one_side())"
        return {"leaf": "board", "material": "timber"}
    family = str(door.get("family", ""))
    cover = str(door.get("cover", ""))
    kind = str(facts.get("side_kind", ""))
    kit = facts.get("built_kit", {})
    named_kit = bool(str(kit.get("kit", ""))) and not family and not cover
    if kit_walled(facts, "built_kit") and (str(kit.get("family", "")) == "worked" or named_kit):
        by["found_leaf"] = "D4: a secret in a built wall shows its own leaf once found (FIX.512)"
        return {}
    if (family == "growth" or cover == "curtain" or kind == "hedge") and leaf != "rockdoor":
        by["found_leaf"] = "D4: cut branches of the growth round it"
        return {"leaf": "branches", "material": "growth"}
    if family == "rock" or cover == "rocks":
        by["found_leaf"] = "D4: a boulder of the bank round it"
        return {"leaf": "boulder", "material": "rock"}
    if leaf in PLANK_LIDS and not facts.get("in_rock", False):
        by["found_leaf"] = "FIX.1655: a %s in a floor or in the ground is a lid of planks: found, it stays itself (PLANK_LIDS)" % leaf
        return {}
    if leaf in GATE_LEAVES:
        by["found_leaf"] = "D4: a %s is a gate in its fence, no face of rock: found, it stays itself (GATE_LEAVES)" % leaf
        return {}
    by["found_leaf"] = "D4: the rock's own face"
    return {"leaf": "rock", "material": "rock"}


def of(facts):
    by = {}
    door = facts.get("door", {})
    picked = worded_leaf(facts, by)
    look = {"leaf": str(picked["leaf"])}
    read = str(read_of(facts).get("family", ""))
    if read:
        look["read"] = read
    for extra in ("kit", "model"):
        if str(picked.get(extra, "")):
            look[extra] = str(picked[extra])
    leaf = look["leaf"]
    look["material"] = material_of(facts, leaf, by)
    vertical = str(facts.get("vertical", ""))
    name = str(door.get("called", door.get("named", ""))) if vertical else str(door.get("named", ""))
    if leaf == "furniture":
        spec = furniture_of(name)
        look["piece"] = spec["piece"]
        look["piece_size"] = {"width": spec["width"], "height": spec["height"], "depth": spec["depth"], "lie": spec["lie"]}
        by["piece"] = "the name's word among FURNITURE_PIECES (%s)" % (spec["words"] if spec["words"] else "none: the crate")
    if leaf in ("cloth", "carpet"):
        look["cloth"] = cloth_of(name)
        by["cloth"] = "the name %s: %s (cloth_of(), room_doors.CLOTH_FLAT)" % (name, look["cloth"])
    if leaf in ("thicket", "branches", "growth") and "growth" in door:
        look["growth"] = door["growth"]
        by["growth"] = "MapPresentation.growth_look() of the door's name and the rooms' words (%s)" % str(door["growth"].get("origin", ""))
    if leaf == "log":
        big = bool(facts.get("log_big", False))
        by["log"] = "the fallen tree's words %s (room_doors.LOG_BIG_WORDS)" % ("call it old or huge" if big else "say nothing of its size")
        look["log"] = {"length": LOG_LENGTH[1 if big else 0], "thick": LOG_THICK[1 if big else 0]}
    look["faces"] = max(1, min(3, int(facts.get("faces", 3))))
    by["faces"] = "MapPresentation.door_faces(): %s" % ("both faces" if look["faces"] == 3 else "only the face whose words name it")
    look["walled"] = kit_walled(facts)
    by["walled"] = "KitFace.of() of the face: %s" % (str(facts.get("kit", {}).get("cause", "")) if look["walled"] else "no kit wall")
    cover = str(door.get("cover", ""))
    if not cover or facts.get("city_gate", False) or facts.get("hand_open", False) or opening_leaf(facts):
        look["cover"] = ""
    else:
        by["cover"] = "EdgeRules.cover_of() of the hidden door's look and name%s" % (
            "; in a kit wall the wall's own leaf stands" if kit_walled(facts) else "")
        look["cover"] = cover
    by["secret"] = "MapPresentation.secret_door() of the face's own exit (EdgeWays.own_door(), FIX.434)"
    look["secret"] = bool(door.get("secret", False))
    by["hidden"] = "HIDDEN in the door's flags"
    look["hidden"] = "HIDDEN" in door.get("flags", ())
    look["described"] = described_openly(facts, by)
    found = {} if facts.get("hand_open", False) or opening_leaf(facts) else found_of(facts, leaf, by)
    look["found_leaf"] = str(found.get("leaf", ""))
    look["found_material"] = str(found.get("material", ""))
    carving = carving_of(facts, look)
    if carving:
        look["carving"] = carving
        by["carving"] = ("found, a door of %s: data/door_models.json `carved.metal`" % look["found_material"] if look["found_material"] in METAL_LEAVES
                         else "a room of the leaf's own people calls the wooden door carved (door_look.CARVED): data/door_models.json `carved`")
    look["palisade"] = int(facts.get("palisade", 0))
    by["palisade"] = "Settlements.palisade_gate() of the face: 0 none, 1 a town's palisade gate, 2 one the town names, %d a palisade ring's gate between towers" % PALISADE_RING_GATE
    look["named"] = str(door.get("named", ""))
    by["named"] = "EdgeWays.door() named: the name the look is read from (DoorLook.door_named())"
    look["by"] = by
    return look


def arch_of(reading, culture, side_kit, growth):
    if not str(reading.get("word", "")):
        return {}
    bars = bool(reading.get("bars", False))
    if reading.get("ruin", False):
        return {"kind": "ruin", "kit": "", "bars": bars}
    if reading.get("wood", False):
        return {"kind": "timber", "kit": "timber", "bars": bars}
    if growth and not bars:
        return {"kind": "growth", "kit": "", "bars": False}
    if culture == "elven" or wall_kits.people_of(side_kit).startswith("elven"):
        return {"kind": "elven_open", "kit": "elven", "bars": bars}
    kit = side_kit if wall_kits.has_piece(side_kit, "gate") and (wall_kits.base(side_kit) == "worked" or wall_kits.row(side_kit).get("stone") == "hewn") else ""
    return {"kind": "kit", "kit": kit, "bars": bars}


def arch_form(texts):
    """The form the words of an open archway's rooms give it ("small", "carved"), else ""."""
    for form, rx in ARCH_FORMS:
        for text in texts:
            if re.search(rx, str(text).replace("\n", " ").lower()):
                return form
    return ""


def with_form(arch, texts):
    """The one place an open elven archway gets its form, whichever path made it; the kit falls back to the plain gate when it has no such part."""
    if arch and str(arch.get("kind", "")) == "elven_open" and not arch.get("form"):
        form = arch_form(texts)
        if form:
            arch["form"] = form
    return arch


def elven_open(facts):
    kit = str(facts.get("kit", ""))
    if not kit or not wall_kits.has_piece(kit, "gate_open") or wall_kits.base(kit) != str(facts.get("family", "")):
        return {}
    if facts.get("door", False) or facts.get("mouth", False) or facts.get("climbs", False) or facts.get("wide", False):
        return {}
    open_rx = door_rules.any_of(OPEN_SIDE_WORDS)
    for room in facts.get("rooms", ()):
        if room.get("wet", False):
            return {}
        text = str(room.get("text", "")).replace("\n", " ").lower()
        for found in open_rx.finditer(text):
            named = boundary.clause_sides(text, found)
            if len(named) == 1 and named[0] == str(room.get("side", "")):
                return {}
    city = bool(facts.get("city", False))
    if not (city or facts.get("exit_here", False)):
        return {}
    arch = {"kind": "elven_open", "kit": kit, "bars": False,
            "by": "the side's %s kit has an open archway; %s (DoorLook.elven_open())"
                  % (kit, "in a city every open way" if city else "outside a city the way is an exit's")}
    return arch


def lid_name(name):
    return bool(name) and words.compiled(dict(NAME_FAMILIES)["trapdoor"]).search(name.lower()) is not None


def vertical_family(name, names):
    family = boundary.door_family(name)
    if family == "rock" and words.compiled(WAY_ONLY_NAMES).search(name.lower()):
        return ""
    if family == "rock" and not lid_name(name) and any(lid_name(str(other)) for other in names):
        return ""
    return family
