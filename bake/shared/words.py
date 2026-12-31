"""The bake's word vocabularies, one owner each (BAKE.6): the words of a room's name or description that the bake's stages read as
"a sheer face", "a marsh", "rock" and the like. Before this module every stage kept its own list and the lists drifted ('sheer' made an
84 degree face in the tiles and nothing in the sides' facts, 'vertical' counted only in side_facts, morass and wetlands were a marsh to
the water and not to the side kinds). A stage that needs more words than its sister builds its list from the owner's (`pattern()`
joins fragments), so the difference is written where it is used and the common words are not. tests/test_world_bake.py lints a
`re.compile` that names cliff or marsh outside this module.

Each name is a compiled, case-insensitive pattern with word boundaries; the `*_ALT` strings are the alternations to build on.
"""
import re

from bake.shared import vocab

# A face that says it is sheer (cliff, escarpment, a wall of rock): the tiles' 84 degree face (planes_faces), the sides' facts
# (side_facts), the fine grid's cliff by words (grid.CLIFF_WORDS adds OVERHANG_ALT), a fall's depth class (falls).
SHEER_ALT = r"cliffs?|sheer|precipices?|escarpments?|scarps?|vertical|flume|rock ?walls?|walls? of (?:rock|stone)"
OVERHANG_ALT = r"overhang(?:s|ing)?"
# A marsh: the water sheets' and the ground paint's name test (surface_recipe.MARSH_WORDS, hand), the reeds of a marsh's side kinds
# (side_kinds adds REEDS_ALT), a wet name (surface_borders adds WATERWAY_ALT). MARSH_ROOM_ALT is the one list of a SHALLOW room's marsh
# (bake/water/marsh.py marshiness(), BAKE.5: it was the client's, GroundEdges.marshiness(); the client now reads the bake's value).
MARSH_ALT = r"marsh\w*|swamp\w*|bogs?|boggy|fens?|mire|morass|quagmire|wetlands?"
REEDS_ALT = r"reeds?|rushes"
MARSH_ROOM_ALT = (r"marsh(?:es|y|lands?)?|swamps?|swampy|bogs?|boggy|fens?|mires?|morass|sedges?|reeds?|rushes|quagmire|flooded|wetlands?|"
                  r"wet (?:grass|ground)|damp ground|drenched|sinks? of water|stagnant|cattails?|spongy|humid|puddles?|mud(?:dy)?|peat|soggy|sodden|waterlogged")
# Open water, which is no marsh (a beach, waves, a lake, a tarn, a mere), and a marsh word that names a neighbour by its direction
# ("the marsh to the south": it is not this room's).
SHORE_ALT = r"beach|waves?"                       # the sea's edge, whatever else the words say
OPEN_WATER_ALT = r"lakes?|tarns?|meres?"
DIRECTION_ALT = r"(?:north|south|east|west)(?:ern|ward|wards)?|(?:north|south)(?:east|west)|up|down"
WATERWAY_ALT = r"stream|brook|creek|rill|river|ford"
BESIDE_WATER_ALT = r"\w*banks?|brinks?|shores?|(?:path|trail) to"


def excepts(text, side, ending=False):
    """Whether the words speak of every side but this one ("in all directions but north"); `ending`: and stop there, so nothing in
    them is said of this side."""
    return bool(re.search(r"\b(?:all|every)\b[^.;]{0,30}?\b(?:but|except|save|apart from)(?: (?:to|for|on|in))?(?: the)? %s\b%s"
                          % (side, r"\W*$" if ending else ""), text or "", re.I))


def pattern(*alternations, group=False):
    """A case-insensitive pattern with word boundaries for the alternations joined (a capture group when `group`)."""
    return re.compile((r"\b(" if group else r"\b(?:") + "|".join(alternations) + r")\b", re.I)


SHEER = pattern(SHEER_ALT)
CLIFF_WORDS = pattern(SHEER_ALT, OVERHANG_ALT)
MARSH = pattern(MARSH_ALT, group=True)
MARSH_WITH_REEDS = pattern(MARSH_ALT, REEDS_ALT)
MARSH_ROOM = pattern(MARSH_ROOM_ALT)
OPEN_WATER = pattern(OPEN_WATER_ALT)
SHORE = pattern(SHORE_ALT)
BESIDE_WATER = pattern(BESIDE_WATER_ALT)
# A wet word that names a neighbour, not the room (the "marsh" of "the marsh to the south", "a spongy path to the south", "south of here
# lies a marsh"): the article "the", "a" or "an" before it, up to two words, and "to the <direction>" after it; or a direction and "is/lies"
# before it. "This quite flat marsh to the south-east" is the room's own: the direction there belongs to another noun.
_WET = r"(?:" + MARSH_ROOM_ALT + r")"
_DIR = r"(?:" + DIRECTION_ALT + r")"
MARSH_BY_DIRECTION = re.compile(
    r"\b(?:the|an?)\s+(?:\w+\s+){0,2}?" + _WET + r"\b(?:\s+\w+){0,2}?\s+(?:to|towards?) the " + _DIR + r"\b|"
    r"\b" + _DIR + r"(?:\s+of\s+(?:here|this place))?\s+(?:is|are|lies|lie)\s+(?:an?\s+|the\s+)?(?:\w+\s+){0,2}?" + _WET + r"\b", re.I)
WET_NAMES = pattern(MARSH_ALT, WATERWAY_ALT, group=True)

# The rock a face is made of (bake/planes/face_kinds.py): hard rock, ice, sandstone, chalk. A different question from SHEER (what the face
# is made of, not whether there is one), kept here beside it.
HARD_ROCK = re.compile(r"\b(?:cliff\w*|precipice\w*|sheer (?:rock|stone|face|wall|drop)\w*|rock ?faces?|crags?|craggy|gorges?|"
                       r"chasms?|ravines?|escarpments?|rock ?walls?|walls? of (?:rock|stone))\b", re.I)
ICE_FACE = re.compile(r"\b(?:glaciers?|ice ?(?:walls?|cliffs?|falls?|sheets?|fields?|faces?)|frozen (?:falls?|waterfalls?|cliffs?|"
                      r"walls?)|icy (?:cliffs?|walls?|slopes?|faces?))\b", re.I)
SANDSTONE = re.compile(r"\b(?:sandstone|bluffs?|ochre|red (?:earth|clay|rock|stone|cliffs?|banks?|soil))\b", re.I)
CHALK = re.compile(r"\b(?:chalk\w*|limestone|white (?:cliffs?|rocks?|bluffs?|banks?|faces?))\b", re.I)
# The words of a sentence that make a wall natural rock (side_facts: a town's or a garden's wall is the boundary layers' business).
NATURAL_WALL = pattern("rock|rocky|stone|cliffs?|mountains?|mountainside|granite|sheer|crags?|natural|cave|cliffside", group=True)

STUFF_WALL = re.compile(r"\bwalls?\s+(?:made\s+(?:up\s+)?)?of\s+(?:(?:solid|flowing|falling|rushing|roaring|raging|swirling|living|dense|thick|sheer|pure)\s+)*"
                        r"(?:water|fire|flames?|mist|fog|smoke|ice|trees|thorns?)\b", re.I)

_PLACE_SEEN = r"(?:shack|hut|cottage|farmhouse|house|barn|building|village|settlement|city|castle|tower|manor|fort)s?"
_RUIN_SEEN = r"(?:ruined|crumbling|crumbled|tumbled)\s+(?:[a-z-]+\s+){0,2}?" + _PLACE_SEEN
ELSEWHERE = re.compile(r"\b(?:in\s+the\s+(?:far\s+)?distance|in\s+the\s+distant\s+(?:north|south|east|west)\w*|(?:on|to|below)\s+the\s+horizon|"
                       r"below\s+you|(?<!not\s)(?<!not\stoo\s)(?<!see\s)far\s+(?:below|away)|beyond\s+(?:this|that)\s+(?:" + "|".join(vocab.table("landform_words")["seen_past_words"]) + ")|"
                       r"(?:across|on\s+the\s+other\s+side\s+of)\s+(?:the|a)\s+(?:valley|river|tributary|crevice|chasm|gorge)|"
                       r"(?<!going\s)(?<!goes\s)(?<!travels\s)(?<!extends\s)(?<!continues\s)(?<!stretches\s)(?<!runs\s)(?<!reaches\s)(?<!and\s)(?<!not\s)(?<!not\stoo\s)"
                       r"far\s+(?:to\s+the\s+)?(?:north|south|east|west)\w*\b(?!\s+(?:corner|side|end|part|wall|edge)\b)|"
                       r"you\s+see\s+(?:(?!of\b)[a-z-]+\s+){0,4}?" + _RUIN_SEEN + "|" +
                       _RUIN_SEEN + r"\s+(?:[a-z-]+\s+){0,3}?can\s+be\s+seen|"
                       r"can\s+be\s+seen\s+(?:[a-z-]+\s+){0,2}?(?:ruined|crumbling)\s+walls\s+of\s+(?:a|an|the)\s+(?:[a-z-]+\s+){0,2}?" + _PLACE_SEEN + r")\b", re.I)

# The sides' facts (bake/inputs/readings_sides.py), moved whole from there; the sides name them without the prefix.
SIDES_ROCKY = re.compile(r'\b(?:rocks?|rocky|stones?|stony|scree|boulders?|debris|rubble|cliffs?|crags?|craggy|granite|sheer|'
                         r'outcrops?|ledges?)\b', re.I)
SIDES_NATURAL_WALL = re.compile(r'\b(?:rock|rocks|rocky|earth|earthen|natural|cavern|cave|cliffs?|mountain|gully|sheer|steep|'
                                r'outcrop|boulders|slab|canyon|gorge|valley|ravine)\b', re.I)
SIDES_NATURAL_PHRASE = re.compile(r'\bstone walls\b|\brock(?:y)?[- ]walls?\b|\bwalls? of (?:solid |sheer |bare )?(?:rock|stone)\b'
                                  r'|\b(?:canyon|gorge|cliff|valley|ravine|chasm)[- ]walls?\b', re.I)
SIDES_CLIFF_WORDS = re.compile(r'\bcliff\w*|\b(?:sheer|vertical|nearly vertical) drop|\bprecipice', re.I)

# A side barrier in the room's own words (bake/side_plan/closed_sides.py barrier_sides()): a cliff, a drop, an edge, an impassable or travel-stopping thing, or a land
# wall (rock, stone, cliff or brush: not a tent's, a ruin's or a room's)
BARRIER = re.compile(r"\b(?:cliffs?|drops?|precipices?|chasms?|edge)\b", re.I)
# "impassable" and "makes travel impossible" stop a walker on any ground; a sentence that speaks of a mire or a bog by it names water's
# ground, no land barrier ("the soggy ground becomes an impassable mire")
BLOCKED = re.compile(r"\b(?:impassable|makes? travel impossible)\b", re.I)
WET_GROUND = re.compile(r"\b(?:mires?|bogs?|boggy|marsh\w*|swamp\w*|fens?|quagmire|morass|soggy|waterlogged)\b", re.I)
# What the words say of steepness (a demoted side of such a room is T, never S: bake/side_plan/closed_sides.py)
STEEP_WORDS = re.compile(r"\b(?:steep\w*|abrupt\w*|precipitous|rear(?:s|ing)? (?:up|high)|end abruptly)\b", re.I)
LAND_WALL = re.compile(r"\b(?:(?:rock|rocky|stone|cliff|brush)[- ]walls?|walls? of (?:(?:steep|sheer|bare|solid) )?(?:rock|stone|brush))\b", re.I)
NOT_LAND_WALL = re.compile(r"\b(?:tents?|ruin\w*|rooms?|building|house|chamber|hall|fortress|castle|town|city)\b", re.I)

# A wall the words name that people built (a dry stone wall, a high wall, a fortress wall): a wall with no rock, cliff, canyon or mountain
# word making it the land's own. A side that names one is drawn as that wall (kit, course), never raised as a land wall with a cliff letter.
WALL = re.compile(r"\bwalls?\b", re.I)
NATURAL_WALL_PHRASE = re.compile(r"\b(?:rock(?:y)?|cliff|canyon|gorge|valley|ravine|chasm|cave|cavern|mountain|natural|earth(?:en)?)[- ]walls?\b"
                                 r"|\bwalls? of (?:(?:solid|sheer|bare|steep) )?(?:rock|stone|cliff|the (?:canyon|gorge|valley|ravine))\b", re.I)
GROWN_WALL = re.compile(r"\b(?:brush|thorn\w*|hedge\w*|bramble\w*|vines?|trees?|briar\w*)\b", re.I)     # a wall of growth is no built wall


def built_wall(sentence):
    """Whether the sentence names a built wall: a wall that is not a rock, cliff, canyon or mountain one."""
    return bool(WALL.search(sentence)) and not NATURAL_WALL_PHRASE.search(sentence) and not HARD_ROCK.search(sentence) and not GROWN_WALL.search(sentence)


def home_named(name):
    """True where a room's or a place's name says a hobbit's home ("hobbit hole", "smial": smial.HOME_WORDS of
    data/vocab/room_words.json), never a bare hole or burrow."""
    return bool(re.compile(vocab.table("room_words")["smial.HOME_WORDS"], re.ASCII).search(str(name or "")))


_SIDE = r"(?:north|south|east|west)(?:ern|wards?)?"
CLAUSE_SPLIT = re.compile(r";|,\s*(?:and|but|while|whilst)\b|\s(?:while|whilst)\s", re.I)
_FRONTED = re.compile(r"^(?:(?:further|far|just|also)\s+)*(?:(?:to|in|on|at|towards?)\s+the\s+(?:far\s+)?%s\b|%s\s+of\b|%s,)" % (_SIDE, _SIDE, _SIDE), re.I)
_AND_TO_SIDE = re.compile(r"\s+and\s+(?=(?:to|on|in|at|along|from|towards?|beyond|across)\s+the\s+(?:far\s+)?%s\b)" % _SIDE, re.I)
_SIDE_PHRASE = re.compile(r"^(?:(?:further|far|just|also|both)\s+)*(?:(?:to|in|on|at|towards?|from)\s+the\s+(?:far\s+)?%s(?:[- ](?:west|east))?"
                          r"(?:\s+(?:and|or)\s+(?:the\s+)?%s)*(?:\s+of\s+(?:here|you|the\s+\w+))?\b,?)" % (_SIDE, _SIDE), re.I)


_POINTS_BACK = re.compile(r"(?:it|its|they|their|them|these|those|this|which|where|the\s+same)\b", re.I)


def _points_back(piece):
    return bool(_POINTS_BACK.match(_SIDE_PHRASE.sub("", piece, count=1).strip(" ,")))


def _own_words(piece):
    return len(re.findall(r"[a-z'-]+", _SIDE_PHRASE.sub("", piece, count=1), re.I))


def clauses_of(sentence):
    """The clauses of one sentence that can speak of different sides: split at ';', ', and', ', but', 'while', and, in a clause that
    begins with its side ("To the south a road passes by and to the west the plains continue"), at an 'and' that brings the next
    side ("... and to the west ..."). Two sides in one phrase ("to the east and west long rows") stay whole, and so does a piece that
    would be no more than its side phrase ("it continues to the east and to the south here"): it shares the other's words. A piece whose
    subject is a pronoun for the piece before it ("the wall runs above the gates and to the east it slopes downward") is not split off."""
    out = []
    for clause in CLAUSE_SPLIT.split(sentence):
        clause = clause.strip()
        parts = _AND_TO_SIDE.split(clause) if _FRONTED.match(clause) else [clause]
        merged = [parts[0]]
        for part in parts[1:]:
            if _own_words(part) < 2 or _own_words(merged[-1]) < 2 or _points_back(part):
                merged[-1] = "%s and %s" % (merged[-1], part)
            else:
                merged.append(part)
        out.extend(merged)
    return out
