"""The colour a room's rock takes from what its own text says of it: blackened by smoke, wet, rust-red or pale.

A word counts only in a sentence that also names the rock (walls, ceiling, stone...), so "a fire burns" or "the air is damp" does not stain
a wall. The pilot's hand list (`tone`) wins. Tones are multiplied over the place's rock colour and blended between rooms."""
from __future__ import annotations

import re
from collections import Counter, deque
from dataclasses import dataclass

import numpy as np

TONES = {"": (1.0, 1.0, 1.0), "soot": (0.62, 0.59, 0.58), "damp": (0.80, 0.87, 0.92), "rust": (1.14, 0.90, 0.76), "pale": (1.22, 1.19, 1.13)}
WORDS = (("soot", r"\b(soot\w*|blackened|charred|scorch\w*|smoke-stained)\b"),
         ("damp", r"\b(damp\w*|wet|slim\w*|dripping|moss\w*|glisten\w*)\b"),
         ("rust", r"\b(rust(?:y|ed|ing|-red|-colou?red)?|ochre|reddish)\b"),
         ("pale", r"\b(limestone|chalk\w*|pale|marble|quartz)\b"))
ROCK = re.compile(r"\b(walls?|ceiling|roof|rocks?|stones?|floor|cavern|cave|tunnel)\b")


def of_text(text):
    """The tone a room's text gives its rock, "" for none."""
    sentences = [s for s in re.split(r"[.!?]+", " ".join((text or "").lower().split())) if ROCK.search(s)]
    for tone, words in WORDS:
        if any(re.search(words, s) for s in sentences):
            return tone
    return ""


STONES = ("", "ice", "hewn")
ICE_ROCK = "9fb1b8"
ICE_HOLDERS = re.compile(r"\b(walls?|ceiling|roof|rocks?|stones?|cavern|cave|tunnel|cleft|crevasse|chasm|passage|cracks?|sides|halls?)\b")
ICE_NOUN = re.compile(r"(?<![-\w])ice(?![-\w])|\bglaci(?:er|ers|al)\b")
ICE_BEFORE = re.compile(r"\b(?:icy|frozen|ice-covered|ice-coated|ice-bound)\s+(?:walls?|ceiling|roof|rocks?|stones?|sides|cleft|crevasse|cavern|cave|tunnel|halls?|passage)\b")
ICE_NOT = re.compile(
    r"\b(?:almost expecting|without|no|never|not)\b[^.;]{0,30}?\bice\b"
    r"|\b(?:the floor(?:\s+of\s+the\s+\w+)?|(?:the|this(?:\s+\w+){0,2})\s+path|(?:a|the)(?:\s+\w+)?\s+crack|mounds? of|piles? of|stalactites? of|some of the)\b[^.;]{0,60}?\bice\b"
    r"|\b(?:shattered|cracked|split|broken|melted)\b[^.;]{0,20}?\bice\b"
    r"|\bice\b[^.;]{0,20}?\b(?:melted|melts|has melted)\b"
)
HEWN_FINISHES = ("rough", "finished")


def stone_of_text(text):
    sentences = [ICE_NOT.sub(" ", s) for s in re.split(r"[.!?]+", " ".join((text or "").lower().split()))]
    return "ice" if any(ICE_BEFORE.search(s) or ICE_NOUN.search(s) and ICE_HOLDERS.search(s) for s in sentences) else ""


def stone_of(rooms):
    """A frame's stone from its shell rooms (each with `.stone`, its words', and `.owner`, its finish): "ice" where half or more are ice, else
    "hewn" where half or more were cut by hand (HEWN_FINISHES), else "" (the land's rock). It sets the frame's rock colour (ICE_ROCK for
    ice); each room's own surface is drawn point by point (layers_at(), FEAT.453), its colour against the frame's carried by tint_of()."""
    rooms = [r for r in rooms if r.shell]
    if not rooms:
        return ""
    if 2 * sum(r.stone == "ice" for r in rooms) >= len(rooms):
        return "ice"
    return "hewn" if 2 * sum(r.owner in HEWN_FINISHES for r in rooms) >= len(rooms) else ""


def weights(f, px, py):
    """[(room, (n,) weight)] of a field's rooms at plan points: near 1 within a room's middle, falling off past it over a few units."""
    out = []
    for r in f.members:
        (cx, cy), (hx, hy) = r.centre, r.half
        away = np.hypot(np.maximum(np.abs(px - cx) - hx * 0.6, 0), np.maximum(np.abs(py - cy) - hy * 0.6, 0))
        out.append((r, 1.0 / (away * away + 1.0) ** 2))
    return out


def at(f, px, py):
    """(n, 3) multipliers at plan points: each room's tone, and its tint over the frame's rock (`tint`, the rock its own surface takes),
    blended the way its heights are."""
    total, out = np.zeros(px.shape), np.zeros(px.shape + (3,))
    for r, w in weights(f, px, py):
        total += w
        out += w[..., None] * np.asarray(TONES[r.tone], float) * np.asarray(getattr(r, "tint", (1.0, 1.0, 1.0)), float)
    return out / total[..., None]


LAYERS = ("", "ice", "hewn", "earth", "mud", "wood", "bark", "web", "granite", "marble", "basalt", "limestone", "chalk", "sandstone", "slate",
          "obsidian")
OVERLAYS = ("wet", "moss", "organic", "mineral", "dirt", "crystal")
OVERLAY_WORDS = {"wet": r"\b(wet|damp\w*|dripping|drips?|slick|glisten\w*|trickl\w+|water-worn|moist)\b",
                 "moss": r"\b(moss\w*|lichen\w*)\b"}
STAIN_WORDS = {"organic": r"\b(fung(?:us|i|al)|mou?ld(?:y|ering)?|mildew\w*|slim(?:e|y)|ooz\w*|guano|droppings|dung|excrement|filth\w*|"
                          r"refuse|offal|rott(?:ing|en)|decay\w*|putrid|fetid|foul|stench|reek\w*|mushrooms?|toadstools?)\b",
               "mineral": r"\b(salt(?:s|y|petre)?|nitre|ores?|veins?|calcite|flowstone|mineral\w*|glitter\w*|"
                          r"sparkl\w*|glint\w*|encrust\w*|crust(?:ed|s)?)\b"}
CRYSTAL = re.compile(r"\b(?:crystal(?:s|line)?|quartz\w*|amethysts?|geodes?)\b")
CRYSTAL_NOT = re.compile(r"\b(?:crystal|quartz)\w*[ -](?:lamps?|chandeliers?|balls?|orbs?|globes?|spheres?|goblets?|glass\w*|vases?|bottles?|"
                         r"flasks?|vials?|decanters?|windows?|panes?|clear|figurines?|statues?|lanterns?|bowls?|cups?|prisms?|eyes?|tears?|ice)\b"
                         r"|\bice[ -]crystals?\b"
                         r"|\b(?:crystal|quartz)\w*[ -](?:shards?|boulders?|fountains?|stones?)\b|\bcrystals? of (?:ice|frost|frozen)\b"
                         r"|\b(?:piles?|heaps?|fountains?|statues?|altars?|boulders?)\b[^.;,]{0,25}?\b(?:crystal|quartz)\w*"
                         r"|(?<!-)\b(?:as \w+ as|like|resembl\w+)\b[^.;,]{0,25}")
# Dirt on a floor (dirt_of()): the plain cave's, more in a lair or a hold of big folk, less in a hall cut and kept, none on ice.
DIRT = 0.35
DIRT_LAIR = 0.3
DIRT_KEPT = -0.2
LAIR_WORDS = re.compile(r"\b(lairs?|dens?|nests?|warrens?|holds?|burrows?|pits?)\b", re.I)
# How the overlays lie on a point (layers_at()): a patch of them every few units (STAIN_PATCH), the floor's dirt and stains gathered
# away from the walking lines and room middles, toward the walls (field.clearance()), worn off where feet go.
STAIN_PATCH = 2.3


def surface_of(room):
    """The surface of a room's walls and ceiling (LAYERS): wood or web where its words make it a tree's hollow (tree_of_text()), ice where
    they make it ice, earth or mud where they dig it through earth (ground_of_text()), the surface of the hollow's rock where they name one
    (rock_of_text(), ROCKS), hewn where hands cut it, else the land's rock."""
    if getattr(room, "tree", ("", ""))[0]:
        return room.tree[0]
    if room.stone == "ice":
        return "ice"
    if getattr(room, "ground", ("", ""))[0]:
        return room.ground[0]
    if getattr(room, "rock", ""):
        return ROCKS[room.rock]
    return "hewn" if room.owner in HEWN_FINISHES else ""


def floor_surface_of(room):
    """The surface of a room's floor: earth or mud where its words lay it so, though its walls are rock (6854: "the dirt floor"), else its
    walls'."""
    if getattr(room, "tree", ("", ""))[1]:
        return room.tree[1]
    floor = getattr(room, "ground", ("", ""))[1]
    return floor if floor and room.stone != "ice" else surface_of(room)


# FEAT.453 B (census: storage caves/feat453_earth_census.json, 278 rooms by a strict reading; the proposal's keyword count, 389 earth and
# 151 clay and mud, holds every mention): a room dug through earth. The earth word must be what the hollow is made of: beside what holds the
# room (EARTH_HOLDERS), dug or burrowed through it, or the room's name ("Earth Tunnel", "Muddy Hole"). Not a likeness ("rock as dark as wet
# earth", 18784), a heap in the way ("piles of stone and dirt", 34441: a fall, not the walls), nor Middle-earth.
EARTH = r"(?:earth(?:en)?|soil|dirt|loam|clay|mud(?:dy)?|silt)"
EARTH_HOLDERS = r"(?:walls?|ceiling|roof|sides|tunnel|passage|burrow|hole|den|cave|cavern|chamber|lair|warren|floor|ground)"
EARTH_NEAR = (re.compile(rf"\b{EARTH_HOLDERS}\b[^.;]{{0,40}}?\b(?:of|in|from|through|into)\b[^.;]{{0,18}}?\b{EARTH}\b"),
              re.compile(rf"\b{EARTH}\b(?:[ ,-]+\w+){{0,2}}?[ ,-]+{EARTH_HOLDERS}\b"),
              re.compile(rf"\b(?:dug|burrowed|tunnell?ed|carved|hollowed|scooped|excavated|delved)\b[^.;]{{0,30}}?\b(?:earth|soil|clay|dirt|mud)\b"))
EARTH_NOT = re.compile(rf"\b(?:as \w+ as|like|resembl\w+|piles? of|heaps? of|mounds? of|mass(?:es)? of|clumps? of|clods? of|patches? of|choked (?:with|by))\b[^.;]{{0,25}}?\b{EARTH}\b"
                       r"|\bmiddle-earth\b|\bon earth\b|\bthe earth (?:shakes|trembles|rumbles)"
                       r"|\b(?:beneath|under|below|deep in(?:to)?|down into) the (?:earth|ground|soil)\b")
EARTH_WALLS = re.compile(r"\b(?:walls?|ceiling|roof|sides|tunnel|passage|burrow|hole|den|cave|cavern|chamber|lair|warren|dug|burrowed|tunnell?ed|"
                         r"carved|hollowed|scooped|excavated|delved)\b")
MUD = re.compile(r"\b(?:clay|mud\w*|silt|wet|damp|dripping|ooz\w*|sodden|slimy)\b")


def ground_of_text(name, desc):
    """(walls, floor) a room's words make of earth: "earth", "mud" (earth named wet, or mud and clay) or "" each. A floor alone ("a dirt
    floor") is the floor's; any holder of the hollow beside it, or a dig through it, is the walls' and the floor's."""
    walls = floor = ""
    for s in [(name or "").lower()] + re.split(r"[.!?]+", " ".join((desc or "").lower().split())):
        s = EARTH_NOT.sub(" ", s)
        hits = [m.group(0) for p in EARTH_NEAR for m in p.finditer(s)]
        if not hits:
            continue
        kind = "mud" if MUD.search(s) else "earth"
        if any(EARTH_WALLS.search(h) for h in hits):
            walls = walls or kind
        floor = floor or kind
    return walls, floor or walls


ROCKS = {"granite": "granite", "marble": "marble", "basalt": "basalt", "limestone": "limestone", "chalk": "chalk", "sandstone": "sandstone",
         "slate": "slate", "shale": "slate", "obsidian": "obsidian"}
ROCK_NAMES = "(?:" + "|".join(ROCKS) + ")"
ROCK_THINGS = (r"(?:altars?|tables?|thrones?|dais|pillars?|columns?|coffins?|sarcophag\w*|slabs?|blocks?|rubble|boulders?|chunks?|piles?|"
               r"heaps?|statues?|sculptures?|doors?|curbs?|stairs?|steps?|tiles?|panels?|overhangs?|bluffs?|exterior|formations?|"
               r"intrusions?|dust|bridges?|benches?|basins?|fountains?|veins?|flecks?|streaks?|bands?|patches|tablets?|layers?|shards?|"
               r"slivers?|scraps?|fragments?|pieces?|spears?|marks?|drawings?|writings?|script|glyphs?|scrawl\w*|arrowheads?|mirrors?|"
               r"scaffolding|bubbles?|rivers?|wedges?|flagstones?)")
ROCK_NOT = re.compile(rf"(?<!natural )(?<!shift in )\b{ROCK_THINGS}\b(?: of| from)?(?:(?!(?:native|surrounding)\b)[^.;,]){{0,25}}?\b{ROCK_NAMES}\w*"
                      rf"|\b{ROCK_NAMES}\w*(?:[ ,-]+(?!(?:with|and|or|of|in)\b)\w+){{0,1}}[ ,-]+{ROCK_THINGS}\b(?! (?:making up|that form|which form|form|of the) )"
                      rf"|\b{ROCK_NAMES}-(?:like|smooth|white|hard|grey|gray|blue|black|coloured|colored|lined|veined|streaked|inlaid|tipped)\b"
                      rf"|\b{ROCK_NAMES} (?:grey|gray|blue|coloured|colored)\b"
                      r"|\b(?:writ\w*|drawn|scrawl\w*|marked|chalked)\b[^.;,]{0,30}?\bchalk\w*"
                      r"|(?<!-)\b(?:as \w+ as|like|resembl\w+)\b[^.;,]{0,25}")
ROCK_OTHER = r"(?:flint|quartz\w*|gneiss|schist|dolomite|porphyry|mica)"
ROCK_ANY = re.compile(r"\b(?:(" + "|".join(ROCKS) + rf")(?:ic|y)?|{ROCK_OTHER})\b")
ROCK_WORD = rf"{ROCK_NAMES}(?:ic|y)?"
ROCK_HOLLOW = (r"(?:walls?|rockwalls?|ceilings?|roofs?|floors?|(?<!under the )ground|underfoot|sides|tunnels?|passage\w*|halls?|hallways?|"
               r"corridors?|caverns?|caves?|chambers?|alley|bedrock|rocks?|room|mountainside|cliffs?|outcrops?|alcoves?|niches?|nooks?|"
               r"pits?|grottos?|vaults?|crypts?|tombs?|stairwells?|shafts?|galler(?:y|ies)|workshops?|holes?|hollows?|ledges?|chutes?|"
               r"natural stairs?)")
ROCK_MAKING = (r"(?:lined|carved|cut|hewn|dug|constructed|built|excavated|delved|bored|chisell?ed|moulded|molded|etched|made|formed|worn|"
               r"composed|walled|dissolv\w*)")
ROCK_MADE = re.compile(rf"\b{ROCK_MAKING}\b[^.;,]{{0,30}}?\b(?:of|in|into|from|through|is|are|was|were|with|the)\b[^.;]{{0,24}}?\b{ROCK_WORD}\b")
ROCK_NEAR = (re.compile(rf"\b{ROCK_HOLLOW}\b[^.;,]{{0,30}}?"
                        rf"\b(?:of|in|into|from|through|is|are|was|were|(?:seems?|appears?) to be|(?:covered|lined|faced|paved|clad|made) with)\b[^.;]{{0,24}}?\b{ROCK_WORD}\b"),
             re.compile(rf"\bthe (?:surrounding )?rock(?:,\s+(?:a|an)|\s+(?:is|seems? to be|appears? to be))\b[^.;]{{0,40}}?\b{ROCK_WORD}\b"),
             re.compile(rf"\b(?:surrounding|native|bare)\b(?:\s+[\w-]+){{0,2}}\s+{ROCK_WORD}\b"),
             re.compile(rf"\b{ROCK_WORD}(?:[ -]\w+){{0,2}}?[ -]{ROCK_HOLLOW}\b"),
             re.compile(rf"\b{ROCK_WORD}(?:[ -]\w+)?[ -](?:blocks?|slabs?|stones?)\b (?:of|that form|which form|making up|form)(?: the)? "
                        rf"{ROCK_HOLLOW}\b"),
             re.compile(rf"\b{ROCK_WORD} of (?:the|this|its)(?: \w+){{0,2}} {ROCK_HOLLOW}\b"),
             re.compile(rf"\b{ROCK_WORD}\b[^.;,]{{0,20}}?\b(?:cover\w*|form\w*|compos\w*|mak\w* up)\b[^.;]{{0,35}}?\b{ROCK_HOLLOW}\b"),
             re.compile(rf"\bthe (?:[\w-]+,? ){{0,3}}?{ROCK_WORD} (?:is|are|was|were|has been|have been)\b"))
ROCK_LIKENESS = re.compile(r"\b(?:texture|colou?r|hue|shade|sheen|look) of\b[^.;,]{0,12}?")
ROCK_HOLLOW_ANY = re.compile(rf"\b{ROCK_HOLLOW}\b")


def rock_of_text(name, desc):
    """The rock a room's words make its hollow of: a word of ROCKS or "". Its name ("Granite Hallway", "Hidden Shale Cavern"; a name of a
    rock not drawn, "Flint Tunnel", gives none), else the first rock named where a rock word is joined to what holds the room (ROCK_NEAR:
    "the walls are of marble", "black basalt walls", "the granite of the northern wall", "the grey granite is"), or to a making word in
    a sentence that names the hollow (ROCK_MADE: "this passage is carved out of solid granite"; "all of them are made from marble" is a
    thing); a rock not drawn named first there ("walls of quartz and granite") gives none. A thing in the room of it (an altar, pillars,
    rubble, chalk writing: ROCK_NOT), a colour ("slate-grey") or a likeness ("marble-like walls", "the texture of granite") is no rock of
    the hollow."""
    low = (name or "").lower()
    first = ROCK_ANY.search(low)
    if first:
        return first.group(1) or ""
    for s in re.split(r"[.!?]+", " ".join((desc or "").lower().split())):
        s = ROCK_LIKENESS.sub(" likeness ", ROCK_NOT.sub(" ", s))
        hits = [m.start() for p in ROCK_NEAR for m in p.finditer(s)]
        if ROCK_HOLLOW_ANY.search(s):
            hits += [m.start() for m in ROCK_MADE.finditer(s)]
        if hits:
            return ROCK_ANY.search(s, min(hits)).group(1) or ""
    return ""


def rocks_of_frame(rooms, edges):
    adj = {}
    for edge in edges:
        a, b = edge.get("a"), edge.get("b")
        if not (edge.get("exit_a") or edge.get("exit_b")) or edge.get("kind") == "closed":
            continue
        if a in rooms and b in rooms:
            adj.setdefault(a, set()).add(b)
            adj.setdefault(b, set()).add(a)

    def barrier(room):
        return bool(getattr(room, "tree", ("", ""))[0] or room.stone == "ice" or getattr(room, "ground", ("", ""))[0])

    out = {k: r.rock for k, r in rooms.items() if r.shell}
    seen = set()
    for start in sorted(out):
        if start in seen or barrier(rooms[start]):
            continue
        comp = []
        queue = deque([start])
        seen.add(start)
        while queue:
            u = queue.popleft()
            comp.append(u)
            for v in adj.get(u, ()):
                if v not in seen and v in out and not barrier(rooms[v]):
                    seen.add(v)
                    queue.append(v)
        named = [k for k in comp if out[k]]
        if not named:
            continue
        counts = Counter(out[k] for k in named)
        dist = {k: 0 for k in named}
        choice = {k: out[k] for k in named}
        queue = deque(sorted(named))
        while queue:
            u = queue.popleft()
            d = dist[u] + 1
            rk = choice[u]
            for v in sorted(adj.get(u, ())):
                if v not in out or barrier(rooms[v]):
                    continue
                if v not in dist:
                    dist[v] = d
                    choice[v] = rk
                    queue.append(v)
                elif dist[v] == d and choice[v] != rk:
                    if (counts[rk], choice[v]) > (counts[choice[v]], rk):
                        choice[v] = rk
        for k in comp:
            out[k] = choice[k]
    return out


WEARS = ("collapsed", "water-worn")
WEAR_HOLLOW = (r"(?:walls?|ceilings?|roofs?|sides|tunnels?|passage\w*|halls?|corridors?|caverns?|caves?|chambers?|grottos?|rocks?|stone|"
               r"bedrock|shafts?|crevices?|fissures?|hollows?|domes?|tubes?|channels?|earth)")
COLLAPSE = r"(?:collaps\w*|cave-ins?|caved[ -]in|crumbl(?:e[ds]?|ing)\b|fallen (?:in|down|away)\b)"
WATER = r"(?:water|streams?|rivers?|currents?|torrents?|floods?|rain\w*|dripping|erosion)"
WEAR_NOT = re.compile(r"\b(?:no|nor|not|never|without|little|from|against|prevent\w*|keep\w*|protect\w*|support\w*|ready to|about to|"
                      r"threaten\w*|set to|danger of|risk of|might|may|could|would|should|fear\w*)\b[^.;,]{0,40}?"
                      r"\b(?:collaps\w*|cave-ins?|caved[ -]in|crumbl\w*|eroded|erosion)\b"
                      r"|\b(?:collaps\w*|cave-ins?)\b[^.;,]{0,20}?\b(?:does not|do not|is not|unlikely|can ?not)\b"
                      r"|\bcrumbl\w*[^.;,]{0,25}\b(?:prevent\w*|mak\w*)\b[^.;,]{0,25}\bclimb\w*"
                      r"|[^.;]*\bthis (?:section|part|passage|tunnel)\b[^.;,]{0,20}?\b(?:looks?|is|seems?|appears?)\b[^.;,]{0,15}?\b(?:solid|sturdy)\b[^.;]*"
                      r"|\b(?:stalact\w*|stalagm\w*|formations?|patterns?|basins?|fragments?|grooves?)\b[^.;,]{0,40}?"
                      r"\b(?:formed|eroded|brought|carved|worn)\b[^.;]{0,40}")
WEAR_NAMES = (("collapsed", re.compile(r"\b(?:collaps\w*|cave-ins?|caved[ -]in|crumbl\w*|rubble\w*|rock-?falls?)")),
              ("water-worn", re.compile(r"\b(?:water-?worn|eroded|(?:underground|subterranean) (?:streams?|rivers?|torrents?)|waterway)\b")))
WEAR_WORDS = (("collapsed", (re.compile(rf"\b{WEAR_HOLLOW}\b[^.;,]{{0,40}}?\b{COLLAPSE}"),
                             re.compile(rf"\b{COLLAPSE}[^.;,]{{0,20}}?\b{WEAR_HOLLOW}\b"),
                             re.compile(r"\b(?:cave-ins?|caved[ -]in|rock-?falls?)\b"))),
              ("water-worn", (re.compile(r"\bwater-?worn\b"),
                              re.compile(rf"\b(?:worn|smoothed|polished|carved|cut|formed|shaped|hollowed|etched|washed|scoured|eroded|enlarged|"
                                         rf"rounded|sculpted)\b[^.;]{{0,40}}?\bby\b[^.;]{{0,30}}?\b{WATER}\b"),
                              re.compile(rf"\b{WEAR_HOLLOW}\b[^.;,]{{0,40}}?\b(?:eroded|erosion)\b"),
                              re.compile(rf"\b(?:eroded|erosion)\b[^.;,]{{0,40}}?\b{WEAR_HOLLOW}\b"))))


def wear_of_text(name, desc):
    """What has worn a room's hollow since it was made (WEARS): "collapsed" where its name says so ("Collapsed Tunnel", "Cave-in",
    "Rubble-filled Tunnel") or its words have what holds it fall in ("the rocky ceiling of the cavern has collapsed", "the walls and ceiling
    of this tunnel are crumbling", a cave-in, a rockfall), "water-worn" where its name ("Eroded Cavern", "Underground Stream") or its words
    have water wear it ("walls worn smooth by eons of water erosion", "formed by an underground river"), else "". The name wins, then a
    collapse over water; worn by feet, a fall held off ("beams ... preventing it from collapsing") or said of a thing (boulders eroded) is
    none (WEAR_NOT)."""
    low = (name or "").lower()
    for wear, words in WEAR_NAMES:
        if words.search(low):
            return wear
    sentences = [WEAR_NOT.sub(" ", s) for s in re.split(r"[.!?]+", " ".join((desc or "").lower().split()))]
    for wear, patterns in WEAR_WORDS:
        if any(p.search(s) for p in patterns for s in sentences):
            return wear
    return ""


TRUNK = r"\b(?:tree|treetrunk|tree-trunk|trunk|oak|willow|bole|stump)\b(?![-\s](?:trunks|cluster|harp|door))"
TRUNK_GAP = r"(?:[\s,]+(?!(?:with|made|and|which|at|from|among|to|on|by|near|under|mass|of|forest|woods|is|are)\b)[\w'-]+){0,5}?[\s,]+"
TRUNK_INSIDE = re.compile(r"(?<!from )\b(?:inside(?: of)?|interior of|within|hollow(?:ed)?(?: out)? of|belly of|(?:room|space|chamber) of (?:a|an|the|this) hollowed(?: out)?)" + TRUNK_GAP + TRUNK +
                          r"|" + TRUNK + r"[^.;]{0,20}?\b(?:is|was) (?:\w+ )?hollow (?:from )?(?:the )?(?:inside|within)\b"
                          r"|\bhollow (?:\w+ )?" + TRUNK + r" (?:is|was) [^.;]{0,30}\bhere\b")
TREE_INSIDE = re.compile(TRUNK_INSIDE.pattern + r"|\b(?:inside|interior of|within|hollow(?:ed)?(?: out)?(?: of)?|heart of)\b[^.;]{0,40}?"
                         r"\b(?:trunk|tree|oak|bole|stump)\b|\bhollow (?:trunk|tree|oak|bole|stump)\b|\bwooden walls\b|\bwalls? of (?:\w+ ){0,2}wood\b")
WEB = re.compile(r"\b(?:web\w*|cobweb\w*|silk\w*|spider-silk|strands?|filaments?|cocoons?)\b")
BOUGH = re.compile(r"\b(?:trunks?|trees?|tree-?tops?|boughs?|branch\w*|twigs?|canopy|canopies|limbs?|oaks?|vines?|leaves|leafy)\b")
STONE_WORDS = re.compile(r"\b(?:rocks?|rocky|stones?|stony|granite|boulders?|caverns?|caves?(?!-like)|grottos?|bedrock|crag\w*|cliffs?|earth\w*|soil|underground|"
                         r"dirt|mud|clay|dug|dug-out|burrow\w*)\b")


LIKENESS = re.compile(r"\b\w+-like\b|\b(?:as \w+ as|like|resembl\w+)\b[^.;,]{0,25}")     # "as hard as stone" (106925), "cave-like" (112322)


def tree_words(name, desc):
    """A room's words, lower case, likenesses taken out (LIKENESS)."""
    return LIKENESS.sub(" ", " ".join(((name or "") + " . " + (desc or "")).lower().split()))


def tree_of_text(name, desc):
    """(walls, floor) a room's words make of a tree: ("wood", "wood") inside a trunk, ("web", "bark") woven of web among boughs, else
    ("", ""). Rock or earth named anywhere in them keeps the room the land's (STONE_WORDS)."""
    text = tree_words(name, desc)
    if STONE_WORDS.search(text):
        return "", ""
    if TREE_INSIDE.search(text):
        return "wood", "wood"
    if WEB.search(text) and BOUGH.search(text):
        return "web", "bark"
    return "", ""


def trees_of_frame(words):
    """{room: (walls, floor)} of a frame's hollows, from {room: (name, desc)}: each by its own words (tree_of_text()), and where most of
    them (half or more) are a tree's, every other room whose words name web or boughs and no rock is the commonest of theirs ("room 107037 and rooms
    around it"): a webbed tunnel that says "webs" once is still the tunnel of its neighbours."""
    out = {k: tree_of_text(*w) for k, w in words.items()}
    trees = [v for v in out.values() if v[0]]
    if not trees or 2 * len(trees) < len(out):
        return out
    common = max(set(trees), key=trees.count)
    for k, (name, desc) in words.items():
        text = tree_words(name, desc)
        if not out[k][0] and not STONE_WORDS.search(text) and (WEB.search(text) or BOUGH.search(text) or TREE_INSIDE.search(text)):
            out[k] = common
    return out


TRUNK_BUILT = re.compile(r"\b(?:planks?|erected|built|cabin|house|treehouse|home|dwelling|windows?)\b")
TRUNK_AWAY = re.compile(r"\b(?:opens? up|leads?|seems to lead|glimpses|beside|around|outside (?:of|the)|in front of)\b")
TRUNK_ON = re.compile(r"\b(?:flets?|talans?|platforms?|perched|tree-?tops?|(?:up|high(?: up)?) in(?: the| a)? (?:\w+ )?(?:tree|oak))\b")
TRUNK_LYING = re.compile(r"\b(?:fallen|fell|horizontal|toppled|uprooted|felled|(?:lying|lies) (?:on its side|on the ground))\b")
FALL = re.compile(r"\b(?:fallen|fell|toppled)\b(?: \w+){0,2}? (?:to(?:wards?)? (?:the )?)?(north|south|east|west)(?:wards?)?\b")
PLAN = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}
VERTICAL = ("up", "down")


def trunk_of_text(name, desc):
    """What a room's words say of a tree trunk round it: (hollow, lying, root) where hollow is whether it is inside a trunk (TRUNK_INSIDE)
    and nothing is built in it (TRUNK_BUILT) nor is it on or up in a tree (TRUNK_ON), lying whether a sentence naming the trunk says it
    fell or lies (TRUNK_LYING), root the plan direction (PLAN) of its root end from the words "fallen westwards", else None."""
    text = tree_words(name, desc)
    sentences = [s for s in re.split(r"[.!?]+", text) if s.strip()]
    inside = [s for s in sentences if TRUNK_INSIDE.search(s) and not TRUNK_AWAY.search(s)]
    if not inside or any(TRUNK_BUILT.search(s) for s in inside) or TRUNK_ON.search(text):
        return False, False, None
    named = [s for s in sentences if re.search(TRUNK, s)]
    return True, any(TRUNK_LYING.search(s) for s in named), _fall(name, desc)


def _fall(name, desc):
    named = [s for s in re.split(r"[.!?]+", tree_words(name, desc)) if re.search(TRUNK, s)]
    fall = next((f.group(1) for s in named for f in [FALL.search(s)] if f), None)
    return tuple(-v for v in PLAN[fall]) if fall else None


@dataclass(frozen=True)
class Trunk:
    lying: bool
    axis: tuple | None
    root: tuple | None
    members: tuple


def _line(v):
    n = float(np.hypot(*v))
    if n < 1e-9:
        return None
    x, y = float(v[0]) / n, float(v[1]) / n
    return (x, y) if x > 1e-9 or abs(x) <= 1e-9 and y > 0 else (-x, -y)


def _axis(members, exits, places):
    pts = np.array([places[k] for k in members], float)
    if len(members) > 1 and np.ptp(pts, axis=0).max() > 1e-9:
        _, _, vt = np.linalg.svd(pts - pts.mean(axis=0))
        return _line(vt[0])
    dirs = {d for k in members for d, tos in exits[k].items() if d in PLAN and tos}
    for a, b in (("north", "south"), ("east", "west")):
        if a in dirs and b in dirs:
            return _line(PLAN[a])
    return _line(PLAN[sorted(dirs)[0]]) if len(dirs) == 1 else None


def trunks_of(rooms):
    """{room: Trunk} of the rooms inside a tree trunk, from {room: (name, desc, {exit direction: [rooms]}, plan place (x, y north))}: the
    one reading of a trunk hollow (fact room.trunk). Hollows joined by exits are one trunk. It lies where a member's words say it fell
    (trunk_of_text()) or where two or more are joined by level exits only, and then runs along its axis (a unit plan line): through the
    places of a chain, else the line of a lone room's level exits, else its fall's; its root is the end its own words or a room beside it
    name ("A huge oak has fallen westwards": the root to the east). A standing trunk's
    members joined up and down are one shaft (axis None); a lying trunk whose exits, places and words name no line has none either."""
    read = {k: trunk_of_text(name, desc) for k, (name, desc, _, _) in rooms.items()}
    hollow = {k for k, (h, _, _) in read.items() if h}
    exits = {k: rooms[k][2] for k in hollow}
    places = {k: rooms[k][3] for k in hollow}
    links = {k: {} for k in hollow}
    for k in hollow:
        for d, tos in exits[k].items():
            for t in tos:
                if t in hollow and t != k:
                    links[k][t] = links[k].get(t, set()) | {d}
                    links[t][k] = links[t].get(k, set()) | {d}
    out, seen = {}, set()
    for start in sorted(hollow):
        if start in seen:
            continue
        group, todo = [], [start]
        seen.add(start)
        while todo:
            k = todo.pop()
            group.append(k)
            for t in links[k]:
                if t not in seen:
                    seen.add(t)
                    todo.append(t)
        members = tuple(sorted(group))
        upright = any(d in VERTICAL for k in members for ds in links[k].values() for d in ds)
        lying = any(read[k][1] for k in members) or len(members) > 1 and not upright
        beside = {t for k in members for tos in exits[k].values() for t in tos if t not in hollow and t in rooms}
        root = next((read[k][2] for k in members if read[k][2]), None) or next((r for t in sorted(beside) for r in [_fall(*rooms[t][:2])] if r), None)
        axis = None
        if lying:
            axis = _axis(members, exits, places) or (_line(root) if root else None)
            if root and axis:
                side = 1.0 if root[0] * axis[0] + root[1] * axis[1] >= 0 else -1.0
                root = (side * axis[0], side * axis[1])
        trunk = Trunk(lying, axis, root if lying else None, members)
        out.update({k: trunk for k in members})
    return out


def overlays_of_text(text, name=""):
    """{overlay: amount 0..1} a room's text gives its rock: a word counts in a sentence that names the rock (ROCK), as the tones; organic
    and mineral in any sentence; crystal where its name or a sentence joins crystal to the hollow (crystal_of_text())."""
    every = re.split(r"[.!?]+", " ".join((text or "").lower().split()))
    sentences = [s for s in every if ROCK.search(s)]
    out = {name: 1.0 for name, words in OVERLAY_WORDS.items() if any(re.search(words, s) for s in sentences)}
    out.update({name: 1.0 for name, words in STAIN_WORDS.items() if any(re.search(words, s) for s in every)})
    if crystal_of_text(name, text):
        out["crystal"] = 1.0
    return out


def crystal_of_text(name, desc):
    """Whether a room's name or a sentence of its words names crystal in what holds the room (CRYSTAL beside ROCK_HOLLOW: "a mighty vein of
    quartz intrudes into the native limestone ... the cavern", "Crystalline Cavern"), never crystal as a thing in it or a likeness
    (CRYSTAL_NOT: "crystal lamps hang from the high ceiling", "clear as crystal")."""
    for s in [(name or "").lower()] + re.split(r"[.!?]+", " ".join((desc or "").lower().split())):
        s = CRYSTAL_NOT.sub(" ", s)
        if CRYSTAL.search(s) and ROCK_HOLLOW_ANY.search(s):
            return True
    return False


def dirt_of(room):
    """How dirty a room's floor is, 0..1, before where on it (layers_at()): DIRT, more in a lair or a big folk's hold, less where hands cut
    and keep it, none on ice."""
    if room.stone == "ice":
        return 0.0
    dirt = DIRT
    if getattr(room, "folk", "") or LAIR_WORDS.search(room.name or ""):
        dirt += DIRT_LAIR
    if room.owner == "finished":
        dirt += DIRT_KEPT
    return float(np.clip(dirt, 0.0, 1.0))


def tint_of(room, frame_rock):
    """What a room's surface makes of the frame's rock colour (html), in linear light: ICE_ROCK over it for an ice room in a frame of
    another rock, its inverse for a room of rock in an ice frame, else white. The vertex tone carries it (at())."""
    want = ICE_ROCK if room.stone == "ice" else (frame_rock if frame_rock.lower() != ICE_ROCK else "6a6058")
    if want.lower() == frame_rock.lower():
        return (1.0, 1.0, 1.0)
    ratio = _linear(want) / np.maximum(_linear(frame_rock), 1e-3)
    ratio *= min(1.0, TINT_MOST / ratio.max())    # within what a tone's byte holds (packing.TONE_STEPS), its hue kept
    return tuple(float(x) for x in np.maximum(ratio, 0.05))


TINT_MOST = 1.6     # leaves the rock's own shades (surface.shades()) room under 255 / TONE_STEPS


def _linear(html):
    c = np.array([int(html[i:i + 2], 16) for i in (0, 2, 4)], float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def stain_shape(f, px, py, floor):
    """(len(OVERLAYS), n) how much of each overlay's amount shows at plan points: never even, as paint is. Patches every STAIN_PATCH
    units; on a floor the dirt and the stains gather toward the walls and wear off along the walking lines and in the rooms' middles
    (field.clearance(): 0 there, 1 toward the walls), and the wet seeps out from the walls' feet; on a wall the patches alone, no dirt."""
    from bake.shared.noise import value_noise
    patch = value_noise(px / STAIN_PATCH + 11.3, py / STAIN_PATCH + 4.7)
    fine = value_noise(px / (STAIN_PATCH * 0.37) + 2.1, py / (STAIN_PATCH * 0.37) + 7.9)
    spots = np.clip((0.65 * patch + 0.35 * fine - 0.38) * 3.0, 0.0, 1.0)     # stains in patches, bare between
    out = np.ones((len(OVERLAYS),) + px.shape)
    out[OVERLAYS.index("mineral")] = spots
    if floor:
        away = f.clearance(px, py)
        out[OVERLAYS.index("wet")] = 0.55 + 0.45 * away
        out[OVERLAYS.index("moss")] = spots * (0.2 + 0.8 * away)
        out[OVERLAYS.index("organic")] = spots * (0.3 + 0.7 * away)
        out[OVERLAYS.index("mineral")] = spots * 0.5
        out[OVERLAYS.index("dirt")] = np.clip((0.45 + 0.75 * away) * (0.6 + 0.8 * patch), 0.0, 1.0)
    else:
        out[OVERLAYS.index("moss")] = 0.35 + 0.65 * spots
        out[OVERLAYS.index("organic")] = spots
        out[OVERLAYS.index("dirt")] = 0.0
    return out


def layers_at(f, px, py, floor=False):
    """(n, 3 + len(OVERLAYS)) bytes at plan points: the layer (LAYERS index) that weighs most, the next, how much of the first shows (255 all
    of it), then each overlay's amount; a floor's points take the rooms' floor surfaces. Rooms weigh as their tones do (weights())."""
    rows = weights(f, px, py)
    pick = floor_surface_of if floor else surface_of
    per = np.zeros((len(LAYERS),) + px.shape)
    over = np.zeros((len(OVERLAYS),) + px.shape)
    total = np.zeros(px.shape)
    for r, w in rows:
        per[LAYERS.index(pick(r))] += w
        total += w
        for k, name in enumerate(OVERLAYS):
            over[k] += w * (dirt_of(r) if name == "dirt" else getattr(r, "overlays", {}).get(name, 0.0))
    over = over * stain_shape(f, px, py, floor)
    order = np.argsort(-per, axis=0, kind="stable")
    a, b = order[0], order[1]
    wa = np.take_along_axis(per, a[None], 0)[0]
    wb = np.take_along_axis(per, b[None], 0)[0]
    b = np.where(wb > 0, b, a)
    share = np.where(wb > 0, wa / np.maximum(wa + wb, 1e-12), 1.0)
    out = np.zeros(px.shape + (3 + len(OVERLAYS),), np.int64)
    out[..., 0], out[..., 1] = a, b
    out[..., 2] = np.rint(share * 255)
    out[..., 3:] = np.rint(np.clip(over / np.maximum(total, 1e-12), 0, 1) * 255).transpose(list(range(1, px.ndim + 1)) + [0])
    return out
