"""What may close a side beside the land's own pieces: the hand's lines and the green mound's rule (FIX.546, MAPEDIT.902). Read by bake/side_pieces/side_compose.py.

The green mound (bank, ditch, gully: side_pieces "mound", drawn by src/runtime/world/bank_mesh.gd) stands only where the words or a hand line
name one, or where the floors step BANK_STEP or more across the side (from coarse_bodies.DROP_CLOSES the land's own face closes it). A hill's
landform (hill-object membership, ~3,950 rooms) is no evidence of a closing piece by itself: it speaks only where the land steps across the side
(LANDFORM_DROP and over), never with a mound (the user, 2026-11-17, MAPEDIT.902: "The green crap on the ground to the north - still there!";
decided by Fable, 2026-11-17). tests/test_side_compose.py test_no_mound_without_words_hand_or_step holds it.

A hand line (data/overlays/sides_hand.json, written by tools/side_kinds.py --add-line) decides its sides above every word: until 2026-11-17
only tools/side_kinds.py read it, and the fine pass laid its own kind (the dock 13144's north fence stood in side_kinds.json, a bank was drawn).
"""
from __future__ import annotations

import json
import os

from bake.inputs import hand_receipts
from bake.layout_py.overlay_check import BOUNDARY_KINDS
from bake.shared import edge_way, side_key

MOUND_KINDS = ("bank", "ditch", "gully")
BANK_STEP = 1.0             # the floors' step across a side from which a bank may mark it
LANDFORM_DROP = 0.5         # the step from which a room's landform speaks (a slope, a shelf, a crown's crest)
WHY_MOUND = ("words", "drop")
# a hand line's kind (tools/side_kinds.py KINDS) -> the kind side_compose lays
HAND_KINDS = {"cliff": "cliff_face", "chasm": "crevice", "slope": "steep_hillside", "rock": "boulder_field", "mountain": "crag", "ice": "ice",
              "marsh": "marsh_pool", "water": "shore", "hedge": "hedgerow", "thorns": "bramble", "growth": "forest_edge", "fence": "fence",
              "ruin": "ruined_wall", "wall": "drystone_wall", "rock_slope": "scree", "bank": "bank", "ditch": "ditch", "gully": "gully", "reeds": "reed_bed", "shore": "shore",
              "rapids": "rapids", "palisade": "palisade"}      # rocks across a river, the one kind laid in water (side_water.HAND_WET_KINDS)
SIDES = ("north", "east", "south", "west")
RIM_KINDS = ("boulder_field", "crag", "hedgerow", "bramble", "forest_edge", "fence", "palisade", "drystone_wall", "ruined_wall")
RIM_BOUNDARIES = tuple(kind for kind in BOUNDARY_KINDS if kind != "none")
RIM_FALL = 1.5
FACE_KINDS = ("cliff_face", "earth_bank", "ledge")    # S4 B1: kinds whose closing element is the land's step (a face, a shelf); side_compose reads them here
# FIX.798 call C: a hand line of a face kind is a height statement across its side: the land beyond stands `way` (up: over the room, down:
# under it) by `by_at_least` at the least, FACE_HEIGHT where the line gives none (side_facts' hand cliff of no stated height; tools/word_cliffs.py
# cuts a face from that height up, a lower one is a strip the land smears). Before, a face line only chose the side's kind, and the side stage
# laid it only where the floors already stepped BANK_STEP (Cities' "moved: no step yet": 5555 N stood 0.7 the wrong way, 1199 N 2.2).
FACE_WAYS = ("up", "down")
FACE_HEIGHT = 6.0


class HandLineError(ValueError):
    """A hand line the bake cannot read (a kind tools/side_kinds.py does not write, a side that is not north, east, south or west): the bake stops
    and names it, never drops it."""


def hand_sides(overlays_dir):
    """{(map room id, side): (kind laid, line name)} of the hand's lines (sides_hand.json in `overlays_dir`), {} without the file. Raises
    HandLineError on a line whose kind or side it cannot lay (it was dropped silently before 2026-12-03)."""
    path = os.path.join(overlays_dir, "sides_hand.json")
    try:
        with open(path, encoding="utf-8") as handle:
            lines = json.load(handle).get("lines") or {}
    except FileNotFoundError:
        return {}
    out = {}
    for name, line in sorted(lines.items()):
        kind = HAND_KINDS.get(line.get("kind"))
        if kind is None:
            raise HandLineError("sides_hand.json line %r: kind %r is none of %s" % (name, line.get("kind"), ", ".join(sorted(HAND_KINDS))))
        for text in line.get("sides") or ():
            rid, _, side = str(text).partition(" ")
            if side not in SIDES:
                raise HandLineError("sides_hand.json line %r: side %r is not '<room> north|east|south|west'" % (name, text))
            out[(rid, side)] = (kind, name)
    return out


def rim_sides(overlays_dir, map_path):
    """{map room id: side letters} of the sides where a hand closes the room on a drop's edge: a hand line of a kind of RIM_KINDS or a face
    line whose land beyond is `down`, and, where no hand line speaks for the side, a closing the hand's layout states (RIM_BOUNDARIES)."""
    lines = hand_sides(overlays_dir)
    rims = {(rid, side) for rid, side, way, _height, _name in face_lines(overlays_dir)[0] if way == "down"}
    rims |= {at for at, (kind, _name) in lines.items() if kind in RIM_KINDS}
    rims |= hand_boundaries(map_path, RIM_BOUNDARIES, overlays_dir) - lines.keys()
    out = {}
    for rid, side in sorted(rims):
        out[rid] = out.get(rid, "") + side[0]
    return out


def hand_models(overlays_dir):
    """{(map room id, side): (model, line name)} of the hand's lines that name the `model` their sides' pieces draw (sides_hand.json in
    `overlays_dir`; bake/side_pieces/side_variants.py checks the model is one of its family's), {} without the file."""
    path = os.path.join(overlays_dir, "sides_hand.json")
    try:
        with open(path, encoding="utf-8") as handle:
            lines = json.load(handle).get("lines") or {}
    except FileNotFoundError:
        return {}
    out = {}
    for name, line in sorted(lines.items()):
        if not line.get("model"):
            continue
        for text in line.get("sides") or ():
            rid, _, side = str(text).partition(" ")
            if side not in SIDES:
                raise HandLineError("sides_hand.json line %r: side %r is not '<room> north|east|south|west'" % (name, text))
            out[(rid, side)] = (str(line["model"]), name)
    return out


HOUSED = "house"      # a hand line's `held_by`: the side stays the line's kind, closed; a house of the room fills it, so nothing is laid


def held_sides(overlays_dir):
    """{(map room id, side): line name} of the hand's lines that name a `held_by` (sides_hand.json in `overlays_dir`): the sides whose closing is
    another's drawing (HOUSED: the house of the room fills the side), so the bake lays no piece on them. The side still closes as the line's kind
    (hand_sides()), for the player and the checks. Raises HandLineError on a `held_by` other than HOUSED or a side that is no side; {} without the file."""
    path = os.path.join(overlays_dir, "sides_hand.json")
    try:
        with open(path, encoding="utf-8") as handle:
            lines = json.load(handle).get("lines") or {}
    except FileNotFoundError:
        return {}
    out = {}
    for name, line in sorted(lines.items()):
        if "held_by" not in line:
            continue
        if line["held_by"] != HOUSED:
            raise HandLineError("sides_hand.json line %r: held_by %r is not %r" % (name, line["held_by"], HOUSED))
        for text in line.get("sides") or ():
            rid, _, side = str(text).partition(" ")
            if side not in SIDES:
                raise HandLineError("sides_hand.json line %r: side %r is not '<room> north|east|south|west'" % (name, text))
            out[(rid, side)] = name
    return out


def check_housed_rooms(housed, rooms):
    """Stops the bake (HandLineError) on a housed side (held_sides()) whose room is not in `rooms`, every room of the map (the land's and the frames')."""
    for (rid, _side), name in sorted(housed.items()):
        if rid not in rooms:
            raise HandLineError("sides_hand.json line %r: room %r (held_by) is in no map room" % (name, rid))


def check_housed_ways(housed, by_key, key_of):
    """Stops the bake (HandLineError) on a housed side whose edge `key_of` {(room, side): edge key} answers in this pass is a way (an exit, a door, an
    opening: `by_key` {key: edge}; a house never takes a way's side from the player). A side of another pass has no key here."""
    for (rid, side), name in sorted(housed.items()):
        if edge_way.is_way(by_key.get(key_of.get((rid, side)))):
            raise HandLineError("sides_hand.json line %r: %s %s (held_by) is a way, a house may not take it" % (name, rid, side))


def face_lines(overlays_dir):
    """([(map room id, side, way, height, line name)], [(line name, why)]) of the hand's face lines (sides_hand.json in `overlays_dir`, a kind
    HAND_KINDS lays as one of FACE_KINDS): the one reader of a face line's height statement (the story's bound across, faces_across(); the
    side facts, bake/side_plan/side_facts.py). A face line with no `way` of FACE_WAYS, or a `by_at_least` that is no positive number, is refused."""
    path = os.path.join(overlays_dir, "sides_hand.json")
    try:
        with open(path, encoding="utf-8") as handle:
            lines = json.load(handle).get("lines") or {}
    except FileNotFoundError:
        return [], []
    out, refused = [], []
    for name, line in sorted(lines.items()):
        if HAND_KINDS.get(line.get("kind")) not in FACE_KINDS:
            continue
        way, by = line.get("way"), line.get("by_at_least", FACE_HEIGHT)
        if way not in FACE_WAYS:
            refused.append((name, "no way (up or down)"))
            continue
        if isinstance(by, bool) or not isinstance(by, (int, float)) or by <= 0:
            refused.append((name, "by_at_least is no positive number"))
            continue
        for text in line.get("sides") or ():
            rid, _, side = str(text).partition(" ")
            if side in SIDES:
                out.append((rid, side, way, float(by), name))
    return out, refused


def faces_across(lines, rooms, ids):
    """The story's full bounds (upper, lower, need) of the face lines `lines` (face_lines()) whose side has a room of `ids` standing across it
    on the same storey (`rooms`: {id: {"x", "y", "z", "exits" [(direction, [targets], flags)]}}): `up`, the room across over the line's room
    by the line's height; `down`, under it. A way between the two (either way, as a `set_in` against an exit) wins: no bound (1197's one-way
    south into the river 1199 across 1199's north face line)."""
    from bake.shared import vocab
    from bake.shared.grid import SIDE_OUT
    letter_of = vocab.letters(4)
    at = {(rooms[i]["x"], rooms[i]["y"], rooms[i]["z"]): i for i in ids if i in rooms}
    out = set()
    for rid, side, way, by, _name in lines:
        if rid not in rooms or rid not in ids:
            continue
        room, (dx, dy) = rooms[rid], (int(v) for v in SIDE_OUT[letter_of[side]])
        across = at.get((room["x"] + dx, room["y"] + dy, room["z"]))
        if across is None or across == rid or any(t == other for a, other in ((rid, across), (across, rid))
                                                  for _d, targets, _f in rooms[a].get("exits") or () for t in targets):
            continue
        out.add((across, rid, by) if way == "up" else (rid, across, by))
    return sorted(out)


UNLAID = "unlaid: nothing of its family fits"      # a hand line's side its family cannot stand on (side_compose.HAND_UNLAID): a `waiting` receipt's why
TAKEN, MOVED = "taken", "moved"      # the hand's kind stands there, or its family's kind with the reason (Fable's call C, 2026-12-03)
FILE = "sides_hand.json"
FIELD = "side_line"          # the receipts' field of a hand line's side (bake/inputs/hand_receipts.py, FIX.832 slice c)


def fate_of(rid, side, kind, keys, sides, pieces, held, city):
    """(verdict, why) of one hand line's side (bake/inputs/hand_receipts.py VERDICTS): `taken` where the record is the hand's and stands (its pieces, or
    another drawer shows the line, `held`), `moved` where its family's kind stands in its stead (why: that kind and the reason), else `waiting`
    with why: UNLAID (FIX.1228), "city" (a town draws it), "<by>: <kind>" (another rule decided: a way's side), "laid nothing (<kind>)", "held
    <reason>" or "no record"."""
    why = "no record"
    for key in sorted(keys):
        rec = sides.get(key) or {}
        by = rec.get("by") or (rec.get("enclosure") or {}).get("by")
        if by == "hand":
            laid = str(rec.get("blocker") or kind)
            if not (pieces.get(key) or held.get(key)):
                return "waiting", "laid nothing (%s)" % laid
            if rec.get("moved"):
                return MOVED, "%s: %s" % (laid, rec["moved"])
            return TAKEN, ""
        if rec.get("reason") == "hand_unlaid":
            why = UNLAID
        elif key in city:
            why = "city"
        elif rec:
            why = "%s: %s" % (by or rec.get("reason") or "record", rec.get("blocker") or (rec.get("enclosure") or {}).get("kind") or rec.get("reason") or "")
        elif key in held:
            why = "held " + str(held[key])
    return "waiting", why


def note_fates(book, hand, sides, pieces, held, city=()):
    """Notes into the bake's receipt book (bake/inputs/hand_receipts.py note(), the one record) what the side stage made of every side of every hand
    line (hand_sides()): row "<line> <room> <side>" of sides_hand.json, field FIELD, never nothing. `sides` {edge key: composed record} (every
    storey's and frame's), `pieces` {key: pieces laid}, `held` {key: reason}, `city` the keys a town draws."""
    by_face = {}
    for key in set(sides) | set(pieces) | set(held) | set(city):
        for face in side_key.sides_of(key):
            by_face.setdefault(face, []).append(key)
    for (rid, side), (kind, name) in sorted(hand.items()):
        verdict, why = fate_of(rid, side, kind, by_face.get((rid, side), ()), sides, pieces, held, set(city))
        hand_receipts.note(book, FILE, "%s %s %s" % (name, rid, side), FIELD, verdict, why)


def side_receipts(book):
    """[(row, verdict, why)] of the book's hand line sides (note_fates()), sorted."""
    return [(e["row"], e["verdict"], e["why"]) for e in book.values() if e["field"] == FIELD and e["file"] == FILE]


def refused(book, key):
    """Whether edge key `key` is a hand line's side the book answers `waiting` UNLAID (note_fates()): the proof of hold_proofs' `hand_unlaid`
    hold, read from the one receipt book."""
    faces = {"%s %s" % face for face in side_key.sides_of(key)}
    return any(" ".join(row.rsplit(" ", 2)[-2:]) in faces and verdict == "waiting" and why == UNLAID for row, verdict, why in side_receipts(book))


def slopes(hand):
    """{room id: {side letter: line name}} of the hand's `slope` lines in `hand` (hand_sides())."""
    out = {}
    for (rid, side), (kind, name) in sorted(hand.items()):
        if kind == HAND_KINDS["slope"]:
            out.setdefault(rid, {})[side[0]] = name
    return out


def slope_line(lines, a, letter, b):
    """The hand's `slope` line on the side `letter` of room `a` toward room `b`, said from either room, or None. `lines`: slopes()."""
    across = {"n": "s", "s": "n", "e": "w", "w": "e"}[letter]
    return (lines.get(a) or {}).get(letter) or (lines.get(b) or {}).get(across)


def hand_of(hand, faces):
    """(kind, line name) a hand line (hand_sides()) gives a side with `faces` [(room id, room, side)], either face, or None."""
    return next((hand[(rid, side)] for rid, _, side in faces if (rid, side) in (hand or {})), None)


def strip_unfounded(weights, why, drop):
    """Drops from `weights` (in place) every mound kind the words or a step did not give, and a ledge (a shelf) where the land does not step
    LANDFORM_DROP across the side unless the words or the closure name it."""
    for kind in [k for k in weights if k in MOUND_KINDS and why.get(k) not in WHY_MOUND]:
        del weights[kind]
    if drop < LANDFORM_DROP and why.get("ledge") not in ("words", "closure"):
        weights.pop("ledge", None)


SEA_LAYERS = ("readings_sides.json", "readings.json", "layout_hand.json")     # closed_sides.LAYERS: the layers with side_kinds, lowest first


def sea_cliffs(map_path, overlays_dir=None):
    """{(room id, side name)} of the cliff tops' sides onto the sea (the layers' side_kinds sea_edge with `cliff`: MapPresentation.sea_cliff()),
    the client's own SeaCliffs face: no course is composed there. A later layer's entry of a side, which always has a `kind`, stands for the earlier one's. Read here, not through closed_sides (a later bake stage's module)."""
    from bake.inputs import room_reading as rr
    from bake.shared import hand_layer_files, keyed_table
    overlays_dir = overlays_dir or hand_layer_files.OVERLAYS
    entries = {}
    for name in SEA_LAYERS:
        try:
            rooms = keyed_table.load(os.path.join(overlays_dir, name))["rooms"]
        except FileNotFoundError:
            continue
        cliff = keyed_table.column(rooms, "side_kinds", keyed_table.EACH, "cliff")
        for key, sides in keyed_table.column(rooms, "side_kinds", keyed_table.EACH, "kind").items():
            entries.update({(key, side): kind == "sea_edge" and bool(cliff.get(key, {}).get(side)) for side, kind in sides.items()})
    cliffs = {k for k, stands in entries.items() if stands and k[1] in SIDES}
    if not cliffs:
        return set()
    _, ids = rr.by_key(rr.load(map_path))
    return {(str(ids[key]), side) for key, side in cliffs if key in ids}


def hand_parapets(map_path, overlays_dir=None):
    from bake.inputs import room_reading as rr
    from bake.shared import hand_layer_files, keyed_table
    try:
        rooms = keyed_table.load(os.path.join(overlays_dir or hand_layer_files.OVERLAYS, "layout_hand.json"))["rooms"]
    except FileNotFoundError:
        return frozenset()
    height = keyed_table.column(rooms, "side_kinds", keyed_table.EACH, "height")
    stated = {(key, side) for key, sides in keyed_table.column(rooms, "side_kinds", keyed_table.EACH, "kind").items()
              for side, kind in sides.items() if kind == "parapet" and height.get(key, {}).get(side) != "low"}
    if not stated:
        return frozenset()
    _, ids = rr.by_key(rr.load(map_path))
    return frozenset((str(ids[key]), side) for key, side in stated if key in ids)


def hand_boundaries(map_path, kinds, overlays_dir=None):
    """{(map room id, side)} whose closing the hand's layout states as one of `kinds` (layout_hand.json `boundaries`)."""
    from bake.inputs import room_reading as rr
    from bake.shared import hand_layer_files, keyed_table
    try:
        rooms = keyed_table.load(os.path.join(overlays_dir or hand_layer_files.OVERLAYS, "layout_hand.json"))["rooms"]
    except FileNotFoundError:
        return frozenset()
    stated = {(key, side) for key, sides in keyed_table.column(rooms, "boundaries").items() for side, kind in (sides or {}).items() if kind in kinds}
    if not stated:
        return frozenset()
    _, ids = rr.by_key(rr.load(map_path))
    return frozenset((str(ids[key]), side) for key, side in stated if key in ids)


def hand_open(map_path, overlays_dir=None):
    """{(map room id, side)} the hand's layout leaves open (layout_hand.json `boundaries` "none"): a way there gets no course by its terrain."""
    return hand_boundaries(map_path, ("none",), overlays_dir)


def face_line_receipts(book, file, lines, refused, rooms, floors):
    """The receipts of the hand's face lines (sides_hand.json, face_lines(): FIX.798 call C, a face line is a height
    statement across its side), one a side (row "<line> <room> <side>", field `face_line`). Where a room stands across on the land
    (faces_across()), the line is taken where the floors stand its step and moved (by how much they do) where they do not; with no
    room across, or a way across that wins, it waits for the land beyond (bake/side_plan/side_facts.py, frame_land.lay_faces()), which bake/tools/verify.py
    reads back; a line refused (no way, no height) waits for its fix. `rooms` {id: {x, y, z, exits}}, `floors` {room: floor}."""
    for name, why in refused or ():
        hand_receipts.note(book, file, name, "face_line", "waiting", "refused: %s" % why)
    for line in lines or ():
        rid, side, way, by, name = line
        row = "%s %s %s" % (name, rid, side)
        bound = faces_across([line], rooms, set(floors))
        if not bound:
            hand_receipts.note(book, file, row, "face_line", "waiting",
                 "no room across on the land, or a way across wins: the land beyond carries the step (bake/side_plan/side_facts.py, frame_land.lay_faces())")
            continue
        upper, lower, need = bound[0]
        got = floors[upper] - floors[lower]
        if got >= need - hand_receipts.TOLERANCE:
            hand_receipts.note(book, file, row, "face_line", "taken")
        else:
            hand_receipts.note(book, file, row, "face_line", "moved", "%s stands %.2f over %s, the line asks %.2f (the story's solve could not hold it)" % (upper, got, lower, need))
