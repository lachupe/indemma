"""The model that draws a way into a place, picked and sized in the bake (B3/B11 step 2b-2: one seat rule, the game only draws).

Until now the game chose the model of a portal way itself (EntranceModels.chosen(): a hand's `model`, else the piece of the way's
`entrance_model` look picked by a hash of the space's stored number over the installed pieces of that look) and seated it with its own
rule (ModelFooting.at_side / seat / knob_on_land). The bake now picks the same piece by the same rule (pick_piece(), so that every way keeps
the model it had) and seats it with the one seat code of the building fronts (bake/building_fronts.py): a row of mouth_seats.json
`buildings` with `entrance` (the piece), its width and depth from the model's own bounds (imported_pieces.json width/depth/height) fitted
into the box its kind stands in (BOXES), no taller than the piece's `entrance.tallest`. A way whose place the game draws with a hand's
`model` (the edge portal's `model`) keeps exactly the game's drawing (its hand's file; no row of ours, no piece). A way no seat holds gets
an unlaid row with its reason and nothing stands there. The piece of EVERY way with a look (mouths, rooms drawn small, rows or none) is
written to mouth_seats.json `entrances` {"room:dir": piece} (table()), which the game reads (BuildingFront.entrance_of()): the game picks nothing.

The pick is the game's: Godot's String.hash() is djb2 over the code points (seed * 33 + c, 32 bits), the pool the installed pieces of the
look sorted by name, the seed the space's stored number (data/overlays found.json / layout_hand.json `number`; the space's id where none)."""
from __future__ import annotations

import json
import os
import re

from bake import vocab
from bake.paths import ROOT

PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")
TOWER_LOOKS = ("tower", "ruined_tower", "white_tower")       # EntranceModels.TOWER_LOOKS
TALLEST = 8.0                                                # EntranceModels.TALLEST: how tall a piece stands where it names nothing
TOWER_TALL = 10.0                                            # building_fronts.TOWER_TALL
# the kind of front a look is drawn as (building_fronts SIZES' keys), and so the box its model is fitted into
KIND_OF_LOOK = {"cottage": "house", "named_house": "house", "ruin": "house", "tower": "tower", "ruined_tower": "tower", "white_tower": "tower",
                "guardpost": "gate", "fort_gate": "gate", "evil": "dark_tower", "dark_keep": "dark_tower", "chapel": "chapel",
                "cave_door": "hut", "cabin": "hut", "shelter": "hut", "tent": "hut", "smial": "hut", "dunland_house": "hut",
                "ruined_house": "house", "tree": "house", "mill": "house", "boathouse": "house", "farm": "house", "barn": "house", "inn": "house",
                "elven_house": "house"}      # the looks of DoorLook.house_look() (the entrance review, 2026-12-02)
BOXES = {"tower": (8.0, 8.0), "dark_tower": (10.0, 10.0), "house": (10.0, 8.0), "hut": (7.0, 6.0), "chapel": (9.0, 9.0), "gate": (12.0, 6.0)}
SEAT_DEEPEST = 2.1       # units: a model shallower than this (a doorway 1.97 deep) is seated as this deep: seat() lays no footprint under LEAST (4) deep with BACK_PAD (2) behind it
_PIECES = {}


TOWER_STOREY, TOWER_LOWEST, TOWER_TALLEST, TOWER_SHARE, TOWER_WIDEST, TOWER_SLENDER = 1.8, 7.0, 11.0, 0.86, 7.0, 1.2   # PortalIcon's
from bake.grid import LEVEL_HEIGHT, CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home; was Grid.LEVEL_HEIGHT, Grid.SIZE)


def tower_size(across, deep, levels, inside=False):
    """(width, height) of a tower on a footprint `across` x `deep` of `levels` storeys: PortalIcon.tower_size(), ported line for line."""
    width = min(min(across, deep) * TOWER_SHARE, TOWER_WIDEST)
    height = min(max(levels * TOWER_STOREY, TOWER_LOWEST), TOWER_TALLEST)
    if inside:
        return width, height
    tall = max(levels * LEVEL_HEIGHT, TOWER_LOWEST)
    wide = max(width, min(min(across, deep) * TOWER_SHARE, tall / TOWER_SLENDER))
    return wide, max(min(tall, wide * 3.0), height)


def tower_height(levels, across=CELL, deep=CELL, inside=False):
    """How tall a tower of `levels` storeys stands (tower_size() .y), on the old cell-sized footprint where none is given."""
    return tower_size(across, deep, levels, inside)[1]


def godot_hash(text):
    """GDScript String.hash() of `text`: djb2 over its code points, 32 bits (never negative, so absi() leaves it)."""
    h = 5381
    for ch in text:
        h = (h * 33 + ord(ch)) & 0xFFFFFFFF
    return h


def records(path=PIECES):
    """{piece: its imported_pieces.json record} (read once)."""
    if path not in _PIECES:
        try:
            with open(path, encoding="utf-8") as handle:
                _PIECES[path] = json.load(handle).get("pieces") or {}
        except OSError:
            _PIECES[path] = {}
    return _PIECES[path]


def installed(record, root=ROOT):
    """Whether the piece's file stands in the project (the game's ResourceLoader.exists(path_of(piece)); a res:// path is under the project)."""
    path = str(record.get("path") or "")
    return path.startswith("res://") and os.path.exists(os.path.join(root, path[len("res://"):]))


def pieces_of(look, recs=None, root=ROOT):
    """The installed pieces that may draw a place of `look` (EntranceModels.pieces_of()), sorted by name."""
    recs = records() if recs is None else recs
    return sorted(p for p, r in recs.items()
                  if look in ((r.get("entrance") or {}).get("looks") or ()) and installed(r, root))


def pick_piece(look, seed, recs=None, root=ROOT):
    """The piece of `look` for a space seeded `seed` ("" for none): the game's EntranceModels.pick(), pool[hash(seed) % size]."""
    if not look:
        return ""
    pool = pieces_of(look, recs, root)
    return pool[godot_hash(str(seed)) % len(pool)] if pool else ""


def numbers(found=None, hand=None):
    """{space id: its stored number} of data/overlays/found.json and layout_hand.json (the hand's over found's; tools/space_numbers.py stored())."""
    out = {}
    for path in (found or os.path.join(ROOT, "data", "overlays", "found.json"), hand or os.path.join(ROOT, "data", "overlays", "layout_hand.json")):
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                for id, entry in (json.load(handle).get("spaces") or {}).items():
                    if isinstance(entry, dict) and isinstance(entry.get("number"), (int, float)):
                        out[id] = int(entry["number"])
    return out


def homes(found=None, hand=None, words=None):
    """{space id} of the places the game draws as a hobbit's hole or home, never as a Meshy house (PortalIcon.build(): `smial(record) or home(record)` gave
    EntranceModels.chosen() its veto): the space's name (found.json / layout_hand.json `name`, the hand's over found's, which is its entrance room's) holds
    one of smial.HOME_WORDS (hobbit hole, smial; data/vocab/room_words.json). The Shire's unnamed holes (Settlements.is_smial() by the region) the bake cannot
    tell without the game's overlay: the game's PortalIcon still draws those as holes."""
    if words is None:
        with open(os.path.join(ROOT, "data", "vocab", "room_words.json"), encoding="utf-8") as handle:
            words = re.compile(json.load(handle)["smial.HOME_WORDS"])
    names = {}
    for path in (found or os.path.join(ROOT, "data", "overlays", "found.json"), hand or os.path.join(ROOT, "data", "overlays", "layout_hand.json")):
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                for id, entry in (json.load(handle).get("spaces") or {}).items():
                    if isinstance(entry, dict) and isinstance(entry.get("name"), str):
                        names[id] = entry["name"]
    return {id for id, name in names.items() if words.search(name)}


def levels(frames):
    """{space id: its storeys}: the span of its member rooms' levels, as the game's record `box` counts them (PortalIcon.build(): high.z - low.z + 1,
    1 with no box). `frames`: the edge table's `frames` {space: {"rooms": {room: [x, y, w, h, level, ...]}}}."""
    out = {}
    for space, frame in (frames or {}).items():
        zs = [int(r[4]) for r in (frame.get("rooms") or {}).values() if len(r) > 4]
        if zs:
            out[space] = max(zs) - min(zs) + 1
    return out


def seed_of(space, numbers):
    """What a look of `space` is seeded with (SpaceSchema.seed_of()): its stored number (`numbers`, tools/space_numbers.py stored()), else its id."""
    return str(numbers[space]) if space in numbers else str(space)


def fit_of(piece, kind, recs=None, levels=1, box=None):
    """(width, depth, tall) units of `piece` fitted into the box of `kind` by its own bounds (imported_pieces.json width, depth, height)
    and no taller than its `entrance.tallest` (a tower look as tall as its `levels` storeys make it, tower_height(), as the game stood it on its
    old footprint): the largest scale that holds all three."""
    recs = records() if recs is None else recs
    rec = recs.get(piece) or {}
    entrance = rec.get("entrance") or {}
    looks = entrance.get("looks") or ()
    tall = tower_height(levels) if any(l in TOWER_LOOKS for l in looks) else float(entrance.get("tallest", TALLEST))
    box = box or BOXES[kind]
    w, d, h = (max(float(rec.get(k) or 0.0), 0.001) for k in ("width", "depth", "height"))
    s = min(box[0] / w, box[1] / d, tall / h)
    return round(w * s, 2), round(d * s, 2), tall


def near_fit(piece, kind, front, recs=None, plates=None, folk_word=""):
    """(width, depth, tall) units a house, hut or chapel piece is drawn at near its front (building_size.near_of(): 0.8 of its plot, its
    storeys and its folk's door; FIX.797 slice 2), None for any other piece or one the catalogue does not size (fit_of() keeps its box). Pure."""
    from bake import building_size
    if kind not in ("house", "hut", "chapel"):
        return None
    rec = (records() if recs is None else recs).get(piece) or {}
    if any(l in TOWER_LOOKS for l in ((rec.get("entrance") or {}).get("looks") or ())):
        return None
    facts = building_size.facts_of(piece, recs=recs) if recs is not None else building_size.facts_of(piece)
    return building_size.near_of(facts, folk_word, building_size.plot_of(front, plates)) if facts else None


def said_box(front):
    """The box a person's hand stated for the front (its `hand` width and depth), None where it states none: a hand's size always wins
    (MAPEDIT.623). No rule writes one any more (FIX.797 slice 2: house_spaces' shares were migrated out)."""
    hand = front.get("hand") or {}
    return (float(hand["width"]), float(hand["depth"])) if "width" in hand and "depth" in hand else None


def fit_fronts(fronts, pieces, size_of, recs=None, plates=None, culture_of=None):
    """`fronts` (building_fronts.fronts_of()) with the footprint of each house, hut or chapel whose way has a piece (`pieces`, table()) cut to the piece's own
    fit inside the box the front stood in (size_of(): the hand's or its kind's), so the land the seat levels is exactly under the model the game draws there
    (PortalIcon.place_model() fits the model inside the row's width x depth, its front on the row's front: a row wider or deeper than the model left its
    back or side over land the seat only kept within AIR_KEEP, 113777 N floated 0.60). Written to the hand's width and depth (size_of() reads them first;
    hand_ignored() then sees the row a share of them). A tower, a gate, a dark keep and a city keep their size. Pure."""
    out = []
    for f in fronts:
        piece = pieces.get("%s:%s" % (f["room"], f["dir"])) if f.get("piece") in ("house", "hut", "chapel") and not f.get("only") else None
        if piece and f.get("look") not in TOWER_LOOKS:
            near = None if said_box(f) else near_fit(piece, f["piece"], f, recs, plates, culture_of(f["key"]) if culture_of else "")
            fit = seat_size(near or fit_of(piece, f["piece"], recs, 1, size_of(f)))
            f = dict(f, hand=dict(f.get("hand") or {}, width=fit[0], depth=fit[1]))
            if near:
                f["near_tall"] = near[2]
        out.append(f)
    return out


def split_unseated(rows):
    """(rows kept, {"room:dir": why}): the rows of look ways (`only`, extra_fronts()) that no seat laid (`unlaid`) or that hold no ground (`no_ground`, which stands
    no model) are dropped, so the game finds no row
    and draws the way by its old stand path with the bake's piece (`entrances`); their reasons are the seats file's `entrance_unseated`."""
    keep, out = [], {}
    for r in rows:
        if r.get("only") and ("unlaid" in r or r.get("no_ground")):
            out["%s:%s" % (r["room"], r.get("dir") or r["key"].split(":")[-1])] = r.get("unlaid") or r["no_ground"]
        else:
            keep.append(r)
    return keep, dict(sorted(out.items()))


def seat_size(fit):
    """(width, depth) a fitted model is seated by: no shallower than SEAT_DEEPEST (a doorway fitted 1.97 deep left seat() no share to try: "no footprint")."""
    return fit[0], round(max(fit[1], SEAT_DEEPEST), 2)


def ways_of(edges, homes_of=None):
    """[(room, dir name, edge portal)] of the portal ways drawn with a look of the bake's (an `entrance_model`) and no hand's `model`, and whose place is no
    hobbit's hole or home (`homes_of`, homes(): the game's old veto, which keeps their own shape)."""
    homes_of = homes() if homes_of is None else homes_of
    letters = vocab.letters(4)
    out, seen = [], set()
    for e in edges:
        p = e.get("portal") or {}
        face = p.get("face")
        if e.get("way_kind") != "portal" or face not in ("a", "b") or not p.get("entrance_model") or p.get("model") or str(p.get("space") or "") in homes_of:
            continue
        name, room = str(e.get("dir_" + face, "")).lower(), str(e.get(face, ""))
        if name in letters and room and (room, name) not in seen:
            seen.add((room, name))
            out.append((room, name, p))
    return out


def table(edges, numbers, recs=None, root=ROOT, homes_of=None):
    """{"room:dir": piece} for every way with a look that has an installed piece (the game's old EntranceModels.chosen() for it): the
    seats file's `entrances`, read by BuildingFront.entrance_of(). A hand's `model` way is none: the game's drawing of it is unchanged."""
    out = {}
    for room, name, p in ways_of(edges, homes_of):
        piece = pick_piece(str(p["entrance_model"]), seed_of(str(p.get("space") or ""), numbers), recs, root)
        if piece:
            out["%s:%s" % (room, name)] = piece
    return dict(sorted(out.items()))


def extra_fronts(edges, taken, numbers, recs=None, root=ROOT, storeys=None, homes_of=None, plates=None, culture_of=None):
    """The ways drawn as a model that building_fronts.fronts_of() leaves to the game: [{key, room, side, dir, piece, look, size, hand?, only}]
    one per (room, side) not in `taken` (those fronts and the cave mouths' ways), for the edge portals with an `entrance_model` look that has an
    installed piece, its box fitted to the piece's own bounds. Ways with a hand's `model` are none. `only`: no tower or house pick of the reading."""
    from bake import building_fronts as bf
    letters = vocab.letters(4)
    out = []
    for room, name, p in ways_of(edges, homes_of):
        if (room, letters[name]) in taken:
            continue
        space, look = str(p.get("space") or ""), str(p["entrance_model"])
        piece = pick_piece(look, seed_of(space, numbers), recs, root)
        if not piece:                       # no installed piece of the look: the game's icon stands as it did, no row
            continue
        kind = KIND_OF_LOOK.get(look, "house")
        front = {"key": "%s:%s" % (room, name), "room": room, "side": letters[name], "dir": name, "look": look, "only": True, "piece": kind}
        near = near_fit(piece, kind, front, recs, plates, culture_of(front["key"]) if culture_of else "")
        front["size"] = seat_size(near or fit_of(piece, kind, recs, (storeys or {}).get(space, 1)))
        if near:
            front["near_tall"] = near[2]
        hand = bf.hand_of({"key": front["key"]}, p.get("hand_front"))
        if hand:
            front["hand"] = hand
        out.append(front)
    return out


FRONT_PIECES = ("window", "door", "course")   # the pieces whose way the place's own front draws: a miniature's window (its rooms), a door in
                                              # its wall (a legend's home, a house's), the land's course gate (DoorLook.PIECE_COURSE)


def outside_none(found=None, hand=None):
    """{space id} a hand or the found layer says draw nothing outside (`outside`: "none", or `display` "hidden"; SpaceEntries): Avallone
    over the sea off the White Ship's deck."""
    out = set()
    for path in (found or os.path.join(ROOT, "data", "overlays", "found.json"), hand or os.path.join(ROOT, "data", "overlays", "layout_hand.json")):
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                for id, entry in (json.load(handle).get("spaces") or {}).items():
                    if isinstance(entry, dict) and (entry.get("outside") == "none" or entry.get("display") == "hidden"):
                        out.add(id)
    return out


def drawn_none(portal, outside):
    """The reason (mouth_choice.WHY_NONE) nothing of the place stands at the way `portal`, "" where something does: a hand's outside none
    (`outside`, outside_none()), a drawn gem that is its front (the gem fit kept: `gem` with no piece; GemStand.way_piece())."""
    if str(portal.get("space") or "") in outside:
        return "a hand's outside: none"
    if portal.get("gem") and not portal.get("piece"):
        return "a gem is its front"
    return ""


def drawn_word(key, _edge, portal, doc, outside):
    """(word, why) of a way into a place that is no cave's mouth (fact wayin.drawn, mouth_choice.drawn_table()): none with drawn_none()'s
    reason (a sunken ship's model stands under the water all the same); front where the place's own front draws it (its
    building row in `doc`'s `buildings`, FRONT_PIECES, a legend's home); else model (the entrance piece, a hand's model, the place's icon)."""
    why = drawn_none(portal, outside)
    if why:
        return "none", why
    if key in (doc.get("buildings") or {}) or portal.get("piece") in FRONT_PIECES or portal.get("icon") == "legend_home":
        return "front", ""
    return "model", ""
