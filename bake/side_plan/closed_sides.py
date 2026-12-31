"""The bake decides every closed side (BAKE.5 part 6, S3): the rules the client once held (CliffSide._read, deleted in step 3) live here only.

Until now a side was C where the floors, the word cliffs or a massif said so, and the client closed more (the land's own face, the words'
side facts, the readings' cliffs) or opened some (no face in the land under the letter) on the final land. S3 CENSUS: 657 sides the client
closed and the bake left open, 1,358 the bake closed and the client opened. This is the bake's answer, the last letter pass after the
land's last write (planes_faces_stage.run_in(), just before side_record.apply_map(), whose exits rule still has the last word): a side's
letter is C exactly when the client's rule closes it. The edge is read once, in the frame of its owner room (CliffSide.owner_of(), here
owner_of()), with what the words of both rooms of it say; each room takes that answer.

The rule, in the client's order (the first that holds), with the S3 step 2 review's corrections (Mapedit, 31 sides):
  0. a water room's own closed side (heights.json `closed`, water_verdict R6: its letter is C)       -> that side stays C. The room across
     is NOT closed by it: a stream's bank is a bank, its side takes the rules below (the R6 check reads only the water room's letters)
     a canyon's wall (FEAT.227: a member's side its body walls, canyon_wall_sides(), no walked exit of either room through it) -> closed,
     for the rim room across too: bake/planes/canyon_planes.py draws the wall inside the member's cell and its lip at the rim's level out to the
     cell's edge, so the edge's own profile (rule 5) reads only the lip and a word fact's probe (rule 2) the lip against the lip
  1. a boulder slope (a `scree` side kind of STATED words, the best of the pair's rock kinds)          -> open (an implied scree, a room's
     list of slopes read onto the edge from the room across, is no scree on this side)
  2. a side fact (heights.json side_facts) of either room whose final land is under half its stated height   -> open
     (before it) a closed side stays C against a fact the land does not hold when a barrier word shares a sentence with the side's direction in
     either room's own words (barrier_sides()), or its room is INDOORS or a tent                                   -> closed
  4. a walked exit of either room of the edge (the rooms across are the same storey's, by the map's z: a room above
     or below is not beside)                    -> open
  4b. the words name a BUILT wall on the side (words.built_wall(): a dry stone wall, a high wall, a fortress wall; built_sides()) in either
     room's own sentence: it is no land wall. The wall course draws it; the side is closed only where the land itself steps 4 of 5 points by a
     steep part (a real face under it), else open                                                   -> "built_wall"
  5. the final land, one measurement (face()): the profile across the side at 5 points along it, from READ_INSIDE in to READ_ACROSS
     out (the room's frame, scaled with it), each stretch STEEP_SLOPE steep or more counted, the point steps if that part is over
     LAND_STEP; 4 of 5 points step                                                                 -> closed
     none steps: the words of the side name a cliff, a wall, a drop (cliff_words()) and the old letter is C   -> closed (stays C)
                 else                                                                              -> open
  6. 1 to 3 points step: a hand's growth (thorns, brush, a wood's edge, a fence) on the side        -> open
     else the words of the side name a cliff, wall or drop (a side fact of WORDS, not the terrain's rock masses; a cliff or crag
     reading), a sea cliff, or the old letter C                                                      -> closed
     else                                                                                           -> open
A side that is no longer C takes the letter its floors' gap gives (demoted()), or the land's own step across it where that is larger,
so a side over a storey's step is never S. A side whose own room has a walked exit through it keeps its letter for apply_exits(). The readings are the shipped layers' (data/overlays: readings_sides, readings, layout_hand), as the client's.
"""
import json
import os
import re

import numpy as np

from bake.shared import vocab
from bake.shared import land_samples
from bake.side_plan import side_facts
from bake.shared import words
from bake.side_plan import side_record as sr
from bake.shared.canyon_rim import canyon_rim
from bake.shared.grid import FINE, STEEP_MIN, STEP_MAX
from bake.shared.common import ENCLOSED   # noqa: F401  (side_record's exit rule names it)

HERE = os.path.dirname(os.path.abspath(__file__))
OVERLAYS = os.path.join(os.path.dirname(os.path.dirname(HERE)), "data", "overlays")
LAYERS = ("readings_sides.json", "readings.json", "layout_hand.json")      # MapOverlay.DEFAULTS' layers with side_kinds, lowest first

# The numbers the client keeps for its look (src/runtime/ground/cliff_side.gd; tests/test_closed_sides.py keeps them equal)
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
HALF = CELL / 2.0
CLIFF_ALONG = (-6.0, -3.0, 0.0, 3.0, 6.0)
CLIFF_POINTS = 4
READ_INSIDE = 1.5
READ_ACROSS = 2.5
LAND_STEP = STEP_MAX
STEEP_DX = 0.5
STEEP_SLOPE = 1.0
FACT_FACE_SHARE = 0.5
CLIFF_KINDS = ("cliff", "crag")
GROWTH_KINDS = ("thorns", "brush", "wood_edge", "fence")
ROCK_STYLES = ("scree", "crag", "ruin_wall", "cliff")     # MapPresentation.SIDE_STYLES lowest first, the kinds drawn over rock
FLAT_UNDER = 0.05

# the room-frame outward normal of each side (x east, z south)
NORMAL = {"w": (-1.0, 0.0), "n": (0.0, -1.0), "e": (1.0, 0.0), "s": (0.0, 1.0)}
SIDE_WORD = sr.vocab.names(4)          # n -> north, ...

REASONS = ("word_barrier", "indoors", "scree", "fact_not_held", "bake_closed", "exit_across", "land_face", "no_face", "hand_growth", "side_fact", "bake_letter",
           "reading", "partial_face", "cliff_words", "cave_across", "no_land", "canyon_wall", "built_wall")

# the words' cliffs: a fact of these kinds, from the words (not the terrain's rock masses, nor a fact made from an exit), names a cliff, a
# sheer wall, a precipice or a drop on its side (tools/side_facts.py; heights.json row `fact_words` {letter: kind}, written by the planes stage)
WALL_KINDS = ("cliff", "cliffs", "wall", "rock_wall", "precipice", "escarpment", "scarp", "chasm", "drop", "ravine", "gorge", "edge")
NOT_WORDS = ("terrain", "catalogue exit")
STATED = "(stated)"
HAND_EVIDENCE = "MAPEDIT"


# THE room's-own-words reading of a side (Mapedit's second review, 12 sides): a barrier word and the side's direction in one SENTENCE of the
# room's description. The sentences are side_facts.sentences(); a diagonal ("southeast") names both its sides.
BARRIER, LAND_WALL, BUILT_WALL = words.BARRIER, words.LAND_WALL, words.NOT_LAND_WALL      # the vocabulary is bake/shared/words.py's
WORD_DIRECTION = {"n": re.compile(r"\bnorth", re.I), "s": re.compile(r"\bsouth", re.I),
                  "e": re.compile(r"\b(?:north[- ]?|south[- ]?)?east", re.I), "w": re.compile(r"\b(?:north[- ]?|south[- ]?)?west", re.I)}


CLIFFISH = re.compile(BARRIER.pattern + "|" + words.SHEER.pattern + "|" + words.HARD_ROCK.pattern, re.I)   # what a words' cliff fact says
SOLID_ACROSS = vocab.terrain("indoor")


def barrier_sides(desc, cliff=False, spoken=False):
    """THE sentence-and-direction reader: the side letters whose direction shares a sentence with a barrier word in the room's own words (a
    wall only a land wall: rock, stone, cliff or brush, not a tent's, a ruin's or a room's). "impassable" and "makes travel impossible" do not
    count in a sentence of a mire or bog. With `cliff` the words of a cliff, a sheer face, a gorge count too (cliff_words() reads this); with `spoken` every side the room's words name in any sentence."""
    out = set()
    for sentence in side_facts.sentences(desc):
        blocked = words.BLOCKED.search(sentence) and not words.WET_GROUND.search(sentence)
        hard = (CLIFFISH if cliff else BARRIER).search(sentence)
        if not (spoken or hard or blocked or (LAND_WALL.search(sentence) and not BUILT_WALL.search(sentence) and not words.built_wall(sentence))):
            continue
        out.update(letter for letter, direction in WORD_DIRECTION.items() if direction.search(sentence))
    return out


def built_sides(desc):
    """The side letters whose direction shares a sentence with a built wall in the room's own words (words.built_wall())."""
    return {letter for sentence in side_facts.sentences(desc) if words.built_wall(sentence)
            for letter, direction in WORD_DIRECTION.items() if direction.search(sentence)}


def wall_fact(fact):
    """Whether a side fact (tools/side_facts.py) is a cliff the words state: its kind is a wall or a drop and its source is not the terrain's
    rock mass nor an exit's."""
    return fact.get("kind") in WALL_KINDS and not str(fact.get("source", "")).startswith(NOT_WORDS)


def keep_fact_words(rooms, side_facts):
    """heights.json `rooms` rows get `fact_words` {letter: kind} of the stage's side facts (held on the final land or not) that wall_fact() takes."""
    for rid, by in side_facts.items():
        row = rooms.get(str(rid))
        for letter, fact in by.items():
            if row is not None and wall_fact(fact):
                row.setdefault("fact_words", {})[letter] = fact["kind"]


def stated(entry):
    """Whether a side kind's evidence is stated (or the hand's), not implied from a list of slopes the room speaks of."""
    evidence = str((entry or {}).get("evidence", ""))
    return STATED in evidence or evidence.startswith(HAND_EVIDENCE)


def side_kinds(keys):
    """({room id: {side letter: side_kinds entry}}, {room ids a hand curated}) of the shipped layers, a later layer over an earlier."""
    by_key = {}
    curated_keys = set()
    for name in LAYERS:
        path = os.path.join(OVERLAYS, name)
        try:
            with open(path, encoding="utf-8") as handle:
                rooms = json.load(handle).get("rooms") or {}
        except FileNotFoundError:
            continue
        for key, patch in rooms.items():
            if not isinstance(patch, dict):
                continue
            if patch.get("curated"):
                curated_keys.add(key)
            for word, entry in (patch.get("side_kinds") or {}).items():
                if isinstance(entry, dict):
                    by_key.setdefault(key, {})[word] = entry
    letter_of = {word: letter for letter, word in SIDE_WORD.items()}
    kinds, curated = {}, set()
    for rid, key in keys.items():
        if key in by_key:
            kinds[str(rid)] = {letter_of[w]: e for w, e in by_key[key].items() if w in letter_of}
        if key in curated_keys:
            curated.add(str(rid))
    return kinds, curated


def blocks_of(rooms, box):
    """{room id: (east cell of its middle, north cell of its middle, width in cells, depth in cells, (cell x range), (cell y range))} of
    the rooms the land holds (heights.json rooms with a `core`): the rectangle the bake stamped (land_samples.block_of())."""
    out = {}
    for rid, row in rooms.items():
        if not row.get("core") or not row.get("inset") or len(row.get("sides") or "") != len(sr.SIDE_ORDER):
            continue
        i0, i1, j0, j1 = land_samples.block_of(row)
        east, north = land_samples.centre(row, box)
        out[rid] = (east, north, (i1 - i0) / float(FINE), (j1 - j0) / float(FINE),
                    (i0 // FINE, (i1 - 1) // FINE), (j0 // FINE, (j1 - 1) // FINE))
    return out


class Beside:
    """The rooms across a side (MapLayout.beside()): who holds the cells just outside it, along it, on the same storey (`levels`
    {room id: the map's z}; a shelf over a gulch has the gulch's rooms below it, not beside it)."""

    def __init__(self, blocks, box, levels=None):
        self.box = box
        self.blocks = blocks
        self.levels = levels or {}
        self.cells = {}
        for rid, b in blocks.items():
            for cx in range(b[4][0], b[4][1] + 1):
                for cy in range(b[5][0], b[5][1] + 1):
                    self.cells.setdefault((cx, cy), []).append(rid)

    def of(self, rid, side):
        _e, _n, _w, _d, (x0, x1), (y0, y1) = self.blocks[rid]
        if side == "w":
            cells = [(x0 - 1, y) for y in range(y0, y1 + 1)]
        elif side == "e":
            cells = [(x1 + 1, y) for y in range(y0, y1 + 1)]
        elif side == "n":
            cells = [(x, y0 - 1) for x in range(x0, x1 + 1)]
        else:
            cells = [(x, y1 + 1) for x in range(x0, x1 + 1)]
        found = []
        for cell in cells:
            for other in self.cells.get(cell, ()):
                if other != rid and other not in found and self.levels.get(other) == self.levels.get(rid):
                    found.append(other)
        return sorted(found)


def owner_of(beside, rid, side):
    """CliffSide.owner_of() with every room of the land surfaced: (room, side) the edge is read from, the same from either room."""
    across = beside.of(rid, side)
    if len(across) == 1:
        other = across[0]
        back = beside.of(other, sr.OPPOSITE[side])
        if len(back) > 1 and rid in back:
            return other, sr.OPPOSITE[side]
        if len(back) == 1 and back[0] == rid:
            return (rid, side) if rid < other else (other, sr.OPPOSITE[side])
    return rid, side


def face(fine, cuts, box, blocks, owners):
    """THE final-land face measurement (one owner: the client holds none): for each (room, side) of `owners`, how many of the 5 points along the
    side step (the steep part of the profile across it over LAND_STEP). Returns {(room, side): (points that step, the largest steep part
    of any of the 5)}."""
    keys, part = face_parts(fine, cuts, box, blocks, owners)
    stepped = (part > LAND_STEP).sum(axis=1)
    return {key: (int(stepped[k]), float(part[k].max())) for k, key in enumerate(keys)}


def open_seats(doc):
    """mouth_seats.json `doc`'s `seats` less the mouths hidden on their face (`hidden`): no side is read from an unfound mouth's seat."""
    hidden = set(doc.get("hidden") or ())
    return {name: seat for name, seat in (doc.get("seats") or {}).items() if name not in hidden}


def seat_shifts(seats, owners=None):
    """{(room, side letter): units} of the sides a cave mouth is seated past (mouth_seats.json `seats` {"room:side word": [out, along]},
    out > 0: the mouth's seat at the cliff's foot, 5533 W 2.3). With `owners` {(room, side): the (room, side) the edge is read from}
    (owner_of()): the owner's key, and the units negative where it is the room across (the seat lies inside its cell)."""
    letters = {w: k for k, w in SIDE_WORD.items()}
    out = {}
    for named, seat in (seats or {}).items():
        rid, word = str(named).rsplit(":", 1)
        side = letters.get(word)
        depth = float(seat[0]) if isinstance(seat, (list, tuple)) and seat else 0.0
        if side is None or depth <= 0.0:
            continue
        key = (owners or {}).get((rid, side), (rid, side))
        out[key] = depth if key == (rid, side) else -depth
    return out


def face_seated(fine, cuts, box, blocks, shifts):
    """face() of the sides in `shifts` (seat_shifts()), each of its points the larger of its read from the side line and from the line
    the units past it: the cliff a cave is set into is the side's cliff where its foot stands at the mouth and where it stands at the line
    beside it (5533 W: 3 of 5 points from the line, 3 from the seat, 4 of both). {(room, side): (points that step, the largest part)}."""
    out = {}
    for (rid, side), depth in shifts.items():
        if rid not in blocks:
            continue
        b = blocks[rid]
        nx, nz = NORMAL[side]
        moved = (b[0] + nx * depth * b[2] / CELL, b[1] - nz * depth * b[3] / CELL) + tuple(b[2:])
        _k, line = face_parts(fine, cuts, box, {rid: b}, {(rid, side)})
        _k, foot = face_parts(fine, cuts, box, {rid: moved}, {(rid, side)})
        part = np.maximum(line[0], foot[0])
        out[(rid, side)] = (int((part > LAND_STEP).sum()), float(part.max()))
    return out


def face_parts(fine, cuts, box, blocks, owners):
    """face()'s profiles: (the (room, side) keys sorted, the steep part across the side at each of the CLIFF_ALONG points, (K, 5))."""
    keys, rise, fall = face_profiles(fine, cuts, box, blocks, owners)
    return keys, np.maximum(rise, fall)


def face_ends(fine, cuts, box, blocks, owners):
    """{(room, side): the far end of the face across the side, off the room's floor}: the steep part of face_parts() at the point where it is
    largest, up where the land across rises (the far side the high one), down where it falls."""
    keys, rise, fall = face_profiles(fine, cuts, box, blocks, owners)
    out = {}
    for k, key in enumerate(keys):
        part = np.maximum(rise[k], fall[k])
        p = int(np.argmax(part))
        out[key] = float(rise[k][p]) if rise[k][p] >= fall[k][p] else -float(fall[k][p])
    return out


def face_profiles(fine, cuts, box, blocks, owners):
    """The one measurement of a side's face: (the (room, side) keys sorted, the steep rise and the steep fall across the side from inside the
    room to READ_ACROSS past it, at each of the CLIFF_ALONG points, (K, 5) each)."""
    if not owners:
        return [], np.zeros((0, len(CLIFF_ALONG))), np.zeros((0, len(CLIFF_ALONG)))
    n_steps = max(1, int(np.ceil((READ_INSIDE + READ_ACROSS) / STEEP_DX)))
    dx = (READ_INSIDE + READ_ACROSS) / n_steps
    t = np.arange(n_steps + 1) / float(n_steps)
    along = np.array(CLIFF_ALONG)
    keys = sorted(owners)
    east_c = np.empty(len(keys)); north_c = np.empty(len(keys)); scale_x = np.empty(len(keys)); scale_z = np.empty(len(keys))
    nx = np.empty(len(keys)); nz = np.empty(len(keys))
    for k, (rid, side) in enumerate(keys):
        b = blocks[rid]
        east_c[k], north_c[k], scale_x[k], scale_z[k] = b[0], b[1], b[2], b[3]
        nx[k], nz[k] = NORMAL[side]
    depth = -READ_INSIDE + t * (READ_INSIDE + READ_ACROSS)
    local_x = (HALF + depth)[None, None, :] * nx[:, None, None] + along[None, :, None] * (-nz)[:, None, None]
    local_z = (HALF + depth)[None, None, :] * nz[:, None, None] + along[None, :, None] * nx[:, None, None]
    east = east_c[:, None, None] + local_x * scale_x[:, None, None] / CELL
    north = north_c[:, None, None] - local_z * scale_z[:, None, None] / CELL
    heights = land_samples.sample_drawn_many(fine, cuts, box, east, north)
    step = np.diff(heights, axis=2)
    steep = np.abs(step) >= STEEP_SLOPE * dx
    rise = np.where(steep & (step > 0), step, 0.0).sum(axis=2)
    fall = np.where(steep & (step < 0), -step, 0.0).sum(axis=2)
    return keys, rise, fall


def held(fact):
    """The final land holds the stated face."""
    return abs(float(fact[2])) >= FACT_FACE_SHARE * float(fact[1])


def demoted(row, across_rows, step=0.0, steep=False):
    """The letter a side that is no longer C takes: from its floor's gap to the room across (flat, a slope, steep), S without one; a
    step of the land across the side (`step`, face()'s largest) over a storey makes it steep whatever the floors say. A room whose words say
    steep (`steep`) never gives S: its side is T."""
    letter = _demoted(row, across_rows, step)
    return "T" if steep and letter == "S" else letter


def _demoted(row, across_rows, step):
    own = row.get("floor")
    gaps = [abs(float(own) - float(r["floor"])) for r in across_rows if own is not None and r.get("floor") is not None]
    if not gaps:
        return "T" if step > STEEP_MIN else "S"
    gap = min(gaps)
    return "F" if gap < FLAT_UNDER else "T" if gap > STEEP_MIN or step > STEEP_MIN else "S"


def canyon_wall_sides(rooms, canyons, cells):
    """{room id: {side letters}}: the canyon members' walls the land stands (FEAT.227). `canyons` {room id: (body, member row)}
    (landform_field.canyon_rooms(): the row's `walls` {letter: "wall" | ...}, `depth`); `cells` {room id: {letter: room ids in the cell that
    way}}. bake/planes/canyon_planes.py draws a "wall" side from the member's bed (its floor) up to the rim
    (canyon_rim()): the room across's floor, else the floor plus the member's depth, a bank beside a crossing; a wall over LAND_STEP is a cliff (a lower one, or land across under the bed, is none)."""
    out = {}
    for rid, (_body, row) in (canyons or {}).items():
        own = (rooms.get(rid) or {}).get("floor")
        if own is None:
            continue
        for letter, kind in sorted((row.get("walls") or {}).items()):
            if kind != "wall":
                continue
            across = [float(rooms[o]["floor"]) for o in (cells.get(rid) or {}).get(letter, ()) if (rooms.get(o) or {}).get("floor") is not None]
            rim = canyon_rim(min(across) if across else None, float(own), float(row.get("depth") or 0.0), bool(row.get("crossing")))
            if rim - float(own) > LAND_STEP:
                out.setdefault(rid, set()).add(letter)
    return out


def apply(rooms, fine, cuts, box, kinds, curated, exits_of=None, terrain_of=None, listing=None, verdicts_out=None, levels=None, barriers=None, indoors=(),
          cliffs=None, touching=None, terrains=None, no_land=(), steep=(), talk=None, canyon_walls=None, built=None, seats=None):
    """The closed sides of the final land, written into heights.json `rooms` (each row's `sides`; side_record.set_letter()). `kinds`,
    `curated`: side_kinds(); `exits_of` {room id: exit rows} and `terrain_of` for the exit rule (side_record.exit_crossing()); `listing`
    (a list) takes (room id, side, old letter, new letter, reason) of every letter changed; `levels` {room id: map z}; `verdicts_out` (a dict) takes
    {(room, side): (closed, reason, points that step)} of every side; `barriers` {room id: side letters} (barrier_sides()) and `indoors` (room
    ids of INDOORS rooms and tents) keep a closed side closed against a fact the land does not hold. `cliffs` {room id: side letters}
    (barrier_sides(cliff=True)): a words' cliff fact of a side counts only where the room's sentence ties it. `canyon_walls` {room id: side
    letters} (canyon_wall_sides()): a canyon's wall closes its side and the side across. `touching` {room id: {side: room ids}}
    (the map's own neighbours: a room the land stacks on the same cell is not beside); the words are read from those only. `terrains` {room id:
    terrain}: a CAVERN, TUNNEL or INDOORS room across keeps a closed side closed. `no_land` (room ids with no land under them: INDOORS rooms, a
    flet or tree crown whose only exit is down) keep every closed side. `steep` (room ids whose words say steep) never take S. `talk` {room id: side letters its words name}: a cliff of the room across does not close a side the room's own words speak of without a cliff. Returns the census
    {reason: sides read}. `built` {room id: side letters} (built_sides()): a built wall's side is no land wall (rule 4b). `seats`:
    mouth_seats.json's (face_seated(): a side a cave is seated past is read from its seat too)."""
    blocks = blocks_of(rooms, box)
    beside = Beside(blocks, box, levels)
    old = {rid: rooms[rid]["sides"] for rid in blocks}
    owners = {}
    for rid in blocks:
        for side in sr.SIDE_ORDER:
            owners[(rid, side)] = owner_of(beside, rid, side)
    stepped = face(fine, cuts, box, blocks, set(owners.values()))
    stepped.update(face_seated(fine, cuts, box, blocks, seat_shifts(seats, owners)))     # a cave seated at the cliff's foot (FEAT.224)
    verdicts = {}

    def letter_of(rid, side):
        return old[rid][sr.SIDE_ORDER.index(side)]

    def pairs_of(room, side):
        return [(room, side)] + [(other, sr.OPPOSITE[side]) for other in beside.of(room, side)]

    def near(room, side):
        """The rooms across by the land that are the map's neighbours too, for what the words say."""
        if touching is None:
            return beside.of(room, side)
        return [o for o in beside.of(room, side) if o in (touching.get(room) or {}).get(side, ())]

    def word_pairs(room, side):
        return [(room, side)] + [(other, sr.OPPOSITE[side]) for other in near(room, side)]

    def exit_across(pairs):
        """A walked exit of either room of the edge through it (the rooms are the storey's: beside() keeps another level out)."""
        if exits_of is None:
            return False
        return any(sr.exit_kind(exits_of.get(room), side, terrain_of) is not None for room, side in pairs)

    def cliff_words(pairs, entries, room, side):
        """Which words name a cliff, a wall or a drop on the edge: "side_fact" (a fact of the words), "reading" (a cliff or crag side kind,
        a sea cliff), else None."""
        def overruled(r):
            """A cliff of the room across, where the room's own words speak of this side without a cliff ("fall to blend into fields")."""
            return r != room and side in (talk or {}).get(room, ()) and side not in (cliffs or {}).get(room, ())

        for r, s in pairs:
            if (rooms[r].get("fact_words") or {}).get(s) in WALL_KINDS and (cliffs is None or s in cliffs.get(r, ())):
                if overruled(r):
                    continue
                return "side_fact"
        if any(e and (e.get("kind") in CLIFF_KINDS or (e.get("kind") == "sea_edge" and e.get("cliff"))) and not overruled(r_) for r_, _s, e in entries):
            return "reading"
        return None

    def decide(owner):
        room, side = owner
        pairs = pairs_of(room, side)
        if canyon_walls and any(s in canyon_walls.get(r, ()) for r, s in pairs) and not exit_across(pairs):
            return True, "canyon_wall"          # the canyon drew it (canyon_wall_sides()): its face stands inside the member's cell
        spoken = word_pairs(room, side)
        entries = [(r, s, (kinds.get(r) or {}).get(s)) for r, s in pairs]
        rock = [(ROCK_STYLES.index(e["kind"]), e) for _r, _s, e in entries if e and e.get("kind") in ROCK_STYLES]
        if rock and max(rock, key=lambda x: x[0])[1].get("kind") == "scree" and stated(max(rock, key=lambda x: x[0])[1]):
            return False, "scree"
        was_c = any(letter_of(r, s) == sr.CLIFF_LETTER and s not in (rooms[r].get("closed") or "") for r, s in pairs)
        if was_c and terrains is not None and not exit_across(pairs) and any(
                terrains.get(o) in SOLID_ACROSS for o in near(room, side)):
            return True, "cave_across"          # a cavern, tunnel or room beside, no way between: rock, whatever the land measures
        for r, s in pairs:
            fact = (rooms[r].get("side_facts") or {}).get(s)
            if fact and not held(fact):
                if was_c and any(s_ in (barriers or {}).get(r_, ()) for r_, s_ in spoken):
                    return True, "word_barrier"        # a barrier word and this side in one sentence, of either room's words
                if was_c and r in indoors:
                    return True, "indoors"
                return False, "fact_not_held"
        if exit_across(pairs):
            return False, "exit_across"
        points = stepped[owner][0]
        if built and any(s in built.get(r, ()) for r, s in spoken):
            return (True, "built_wall") if points >= CLIFF_POINTS and stepped[owner][1] >= STEEP_MIN else (False, "built_wall")
        words = cliff_words(spoken, entries, room, side)
        # (a water room's closed side is the water verdict's, R6: a stream's bank is not the land's wall, so it is not the old letter either)
        was_closed = any(letter_of(r, s) == sr.CLIFF_LETTER and s not in (rooms[r].get("closed") or "") for r, s in pairs)
        if points >= CLIFF_POINTS:
            return True, "land_face"
        if points == 0:
            if words and was_closed:
                return True, "cliff_words"
            return False, "no_face"
        if any(r in curated and e and e.get("kind") in GROWTH_KINDS for r, _s, e in entries):
            return False, "hand_growth"
        if words:
            return True, words
        if was_closed:
            return True, "bake_letter"
        return False, "partial_face"

    census = {}
    for (rid, side), owner in owners.items():
        if owner not in verdicts:
            verdicts[owner] = decide(owner)
        closed, why = verdicts[owner]
        if why == "canyon_wall":
            rooms[rid]["canyon_walls"] = "".join(sorted(set(rooms[rid].get("canyon_walls", "")) | {side}))     # side_pieces/canyon_dress lays the words' growth beside it
        if rid in no_land:
            closed, why = True, "no_land"         # nothing under the room (INDOORS, a flet): every side is C, whatever the edge reads
        if verdicts_out is not None:
            verdicts_out[(rid, side)] = (closed, why, stepped[owner][0])
        was = letter_of(rid, side)
        if side in (rooms[rid].get("closed") or ""):
            closed, why = True, "bake_closed"      # a water room's own closed side (R6): its letter is C whatever the edge says
        elif exits_of is not None and sr.exit_kind(exits_of.get(rid), side, terrain_of) is not None:
            continue                           # a walked exit through the room's own side: side_record.apply_exits() has the last word
        if closed:
            now = sr.CLIFF_LETTER
        elif was == sr.CLIFF_LETTER:
            now = demoted(rooms[rid], [rooms[o] for o in beside.of(rid, side)], stepped[owner][1], rid in steep)
        else:
            now = was
        if rid in steep and not closed and now == "S":
            now = "T"                           # the room's words say steep: never S
        census[why] = census.get(why, 0) + 1
        if now != was:
            sr.set_letter(rooms[rid], side, now)
            if listing is not None:
                listing.append((rid, side, was, now, why))
    return census


def stage(rooms, world, map_path, canyons=None):
    """apply() on the world folder `world`'s final land (its height_fine.bin and cuts.bin) with the map's exits and the shipped readings.
    Returns the census {reason: sides}. The environment variable SIDE_CLOSURE_LIST names a file the changed letters are written to
    (room, side, old, new, reason a line: the review list of a trial). `canyons`: landform_field.canyon_rooms() (canyon_wall_sides())."""
    from bake.shared import mapxml
    from bake.inputs import room_reading as rr
    box = world.load("world.json")["box"]
    fine = land_samples.load_fine(world)
    cuts = land_samples.load_cuts(world)
    keys, _ = rr.by_key(rr.load(map_path))
    kinds, curated = side_kinds(keys)
    all_rooms = mapxml.rooms_of(map_path)
    terrain_of = {room.id: room.terrain for room in all_rooms}
    exits_of = {str(room.id): [(e.dir, list(e.to), list(e.flags), list(e.doorflags)) for e in room.exits] for room in all_rooms}
    levels = {str(room.id): room.z for room in all_rooms}
    listing = []
    barriers = {str(room.id): barrier_sides(room.desc) for room in all_rooms}
    indoors = {str(room.id) for room in all_rooms if room.terrain == "INDOORS" or "tent" in (room.name or "").lower()}
    cliffs = {str(room.id): barrier_sides(room.desc, cliff=True) for room in all_rooms}
    talk = {str(room.id): barrier_sides(room.desc, spoken=True) for room in all_rooms}
    built = {str(room.id): built_sides(room.desc) for room in all_rooms}
    by_coord = {}
    for room in all_rooms:
        by_coord.setdefault((room.x, room.y, room.z), []).append(str(room.id))
    towards = {"n": (0, 1), "s": (0, -1), "e": (1, 0), "w": (-1, 0)}
    touching = {}
    for room in all_rooms:
        rid = str(room.id)
        touching[rid] = {side: {o for o in by_coord.get((room.x + dx, room.y + dy, room.z), ()) if o != rid} for side, (dx, dy) in towards.items()}
        for e in room.exits:
            letter = {v: k for k, v in SIDE_WORD.items()}.get(e.dir)
            if letter:
                touching[rid][letter].update(str(t) for t in e.to)
    cells = {str(room.id): {side: {o for o in by_coord.get((room.x + dx, room.y + dy, room.z), ()) if o != str(room.id)}
                            for side, (dx, dy) in towards.items()} for room in all_rooms}
    terrains = {str(room.id): room.terrain for room in all_rooms}
    no_land = {str(room.id) for room in all_rooms if room.terrain == "INDOORS" or (room.exits and all(e.dir == "down" for e in room.exits))}
    steep = {str(room.id) for room in all_rooms if words.STEEP_WORDS.search((room.name or "") + " " + (room.desc or ""))}
    census = apply(rooms, np.asarray(fine), cuts, box, kinds, curated, exits_of, terrain_of, listing, levels=levels, barriers=barriers,
                   indoors=indoors, cliffs=cliffs, touching=touching, terrains=terrains, no_land=no_land, steep=steep, talk=talk,
                   canyon_walls=canyon_wall_sides(rooms, canyons, cells), built=built,
                   seats=open_seats(world.load("mouth_seats.json")) if world.exists("mouth_seats.json") else None)
    path = os.environ.get("SIDE_CLOSURE_LIST")
    if path:
        with open(path, "w", encoding="utf-8") as handle:
            for line in listing:
                handle.write(" ".join(str(v) for v in line) + "\n")
    census["changed"] = len(listing)
    return census
