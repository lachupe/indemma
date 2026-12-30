"""A hand row's receipt (FIX.832, Fable H2, registry row `hand.receipt`): every hand row ends each bake with exactly one answer.

    note(book, file, row, field, verdict, why="")    # the one writer: a reader of a hand row calls it where it uses the row
    write(folder, book)                               # hand_receipts.json: in a release step 8w alone, else the world bake's write stage
    put_book(store, book, stage) / book_of(reader, stage)   # the book as a piece: the story's for release step 7s, then its own (SIDES) for 8w
    elevation_receipts(book, entries, floors)         # the rooms' `elevation` lines, after the story's floors are read back
    set_in_receipts(book, raw, results)               # the heights' `set_in` statements
    dry_lines(layers, id_of_key) / dry_receipts(book, lines, rooms)   # the rooms' `water_dry` lines, against the ground each room is laid as
    ROOM_FIELD_ANSWERS / room_field_rows(layers, field)   # how each room field of a hand line is answered (FIX.1294), and its lines

A receipt is (file, row, field) -> {verdict, why}: `taken` (applied as written), `moved` (applied otherwise: why says how and how far),
`waiting` (another stage or frame answers it: why names it) or `dropped` (the user's words). Never absent, never "ignored": a row its
reader cannot apply is `moved` or `waiting` with the reason, and the after-bake check (Fable's test 2) compares the hand layers' rows and
fields with the receipts. The book is a plain dict kept in the story (bake/land/story.py story_begin()), so a stage snapshot keeps it.

The way lines (FIX.1297) are noted at release step 8w from the finished records (bake/ways/way_receipts.py): an incremental bake decides only the
woken rooms, the book answers every line. A `way_models` line is `taken` where its way stands and carries it; whether the model is drawn is
the game's choice (tests/hand_edits_hold_smoke.gd looks at the drawn world). The door and wall look lines (FIX.1296) are noted at the same step
from the finished room facts, door pieces and edge records (bake/edges/look_receipts.py), as are the sky, light, look and ceiling lines
(FIX.1298). The land, water and plant lines (FIX.1299) come from the finished room facts (bake/ways/land_receipts.py), the prop and place
lines (FIX.1300) from the props pieces and the way records (bake/props/prop_receipts.py). The hand's river
courses and summits (FIX.1302) are noted there from the heights step's report (bake/land/layer_receipts.py); LAYER_ANSWERS names how each
other hand layer's rows answer. The house lines
(FIX.1295) come from the room facts and the surface (bake/edges/house_receipts.py). The `climb` lines, and the `elevation` lines
the story leaves to the room's frame (FIX.1301), come from what the seated layout's elevation solve stood them at
(bake/ways/frame_receipts.py).

Slice a (UI Fixes): the rooms' `elevation` (layout_hand.json, readings.json) and the heights' `set_in` statements. Slices b and c
(the models, the door and side fields) note theirs here too; the Godot stages hand theirs in through their own record's `hand` section.
"""
from __future__ import annotations

import json
import os

from bake.shared import dry_ground, hand_layer_files, keys

VERDICTS = ("taken", "moved", "waiting", "dropped")
FILE = "hand_receipts.json"
SIDES = "sides"
ROOM_FACT = "room_fact"
ANSWER_KINDS = ("receipt", "held", "words", "open")
ROOM_LAYERS = ("layout", "readings")
ROOM_FILES = tuple(hand_layer_files.LAYERS[layer][0] for layer in ROOM_LAYERS) + ("readings_water.json",)
HOLD_SMOKE = "tests/hand_edits_hold_smoke.gd"
WAY_RECEIPTS = "bake/ways/way_receipts.py"
LOOK_RECEIPTS = "bake/edges/look_receipts.py"
PROP_RECEIPTS = "bake/props/prop_receipts.py"
LAND_RECEIPTS = "bake/ways/land_receipts.py"
LAYER_RECEIPTS = "bake/land/layer_receipts.py"
LAYERS_OPEN = "FIX.1302"
HOUSE_RECEIPTS = "bake/edges/house_receipts.py"
FRAME_RECEIPTS = "bake/ways/frame_receipts.py"
ROOM_FIELD_ANSWERS = {
    "elevation": ("receipt", "bake/land/story.py"),
    **{field: ("held", HOLD_SMOKE) for field in ("position", "local", "size", "instance_grade", "boundaries", "side_kinds", "suppress", "hand")},
    "way_stands": ("held", "tests/test_way_stands.py"),
    "open_over_water": ("held", "tests/built_floor_smoke.gd"),
    "floor_basin": ("held", "tests/floor_basin_smoke.gd"),
    "note": ("words", "a note for people: applies nothing"),
    "by": ("words", "names who chose the model: applies nothing"),
    "server_id": ("words", "names the room: applies nothing"),
    "fingerprints": ("words", "names the room: applies nothing"),
    **{field: ("receipt", HOUSE_RECEIPTS) for field in ("house_model", "house_group", "house_stands", "house_inside", "house_in_place", "built_floor", "building",
                                                        "elven_roof", "complex")},
    **{field: ("receipt", LOOK_RECEIPTS) for field in ("door_looks", "door_sizes", "door_leaves", "one_sided_doors", "masonry", "materials",
                                                       "sky", "look_sky", "lamp", "environment", "culture", "region", "biome",
                                                       "ground_color", "palette", "saturation", "mist", "particles", "ground_cover",
                                                       "looks_out", "gloom", "eyes", "cobwebs", "curated", "ceiling_rise",
                                                       "ceiling_hall", "ceiling_unseen", "dome", "daylight")},
    "dressed": ("held", "tests/test_dressed_rooms_baked.py"),
    "wall_kit": ("held", "tests/test_wall_wear.py"),
    "wall_kits_by_side": ("held", "tests/test_wall_wear.py"),
    "doorway_kits": ("held", "tests/test_doorway_kits_baked.py"),
    "roof_state": ("held", "tests/test_hand_roofs.py"),
    "roof_open_side": ("held", "tests/test_hand_roofs.py"),
    "house_words": ("held", "tests/test_house_words.py"),
    "climb": ("receipt", FRAME_RECEIPTS),
    dry_ground.FIELD: ("receipt", "bake/land/story.py"),
    **{field: ("receipt", WAY_RECEIPTS) for field in ("way_models", "ways", "path_course", "trodden", "road_style", "streets",
                                                      "up_a_tree")},
    **{field: ("receipt", LAND_RECEIPTS) for field in ("tree_scale", "vegetation", "variant", "canopy", "tree_height", "dead_trees", "filler",
                                           "snow", "land", "relief_scale", "scale", "water_pace", "waterfall", "waterfront", "stands_on",
                                           "town_edge", "envelope")},
    **{field: ("receipt", PROP_RECEIPTS) for field in ("props", "add", "baked_props", "remove", "accents", "place", "landmark")},
}
LAYER_ANSWERS = {
    ("rivers", "courses"): ("receipt", LAYER_RECEIPTS),
    ("land", "summits"): ("receipt", LAYER_RECEIPTS),
    **{layer: ("open", LAYERS_OPEN) for layer in (("gems", "gems"), ("landmarks", "landmarks"), ("instances", "spaces"), ("layout", "spaces"))},
}
TOLERANCE = 0.05                # a floor this close to what the line asks is taken as written (the story's STORY_LEVEL_TOLERANCE is wider)


def new_book():
    """An empty book: {"file\\trow\\tfield": {file, row, field, verdict, why}}."""
    return {}


def note(book, file, row, field, verdict, why=""):
    """The receipt of hand row `row` of `file`, field `field`. A later note of the same row and field replaces the earlier (a reader that
    first takes a line and later finds it moved says so last). Refuses a verdict it does not know, and a `moved`, `waiting` or `dropped`
    without its why."""
    if verdict not in VERDICTS:
        raise ValueError("hand_receipts.note(): verdict %r is none of %s" % (verdict, ", ".join(VERDICTS)))
    if verdict != "taken" and not why:
        raise ValueError("hand_receipts.note(): a %s receipt says why (%s %s %s)" % (verdict, file, row, field))
    book["%s\t%s\t%s" % (file, row, field)] = {"file": str(file), "row": str(row), "field": str(field), "verdict": verdict, "why": str(why)}


def receipts(book):
    """The book's receipts, sorted by file, row and field."""
    return [book[key] for key in sorted(book)]


def counts(book):
    """{field: {verdict: count}}."""
    out = {}
    for entry in book.values():
        out.setdefault(entry["field"], {}).setdefault(entry["verdict"], 0)
        out[entry["field"]][entry["verdict"]] += 1
    return {field: dict(sorted(by.items())) for field, by in sorted(out.items())}


def write(folder, book):
    """`folder`/hand_receipts.json: every receipt of the bake and the counts by field and verdict."""
    path = os.path.join(folder, FILE)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump({"schema": 1, "tool": "bake/inputs/hand_receipts.py",
                   "what": "FIX.832: every hand row's answer in this bake, (file, row, field) -> verdict (taken, moved, waiting, dropped) and why",
                   "counts": counts(book), "receipts": receipts(book)}, handle, separators=(",", ":"))
        handle.write("\n")
    return path


def book_kind(stage):
    return "hand_receipts." + stage


def put_book(store, book, stage):
    """The book as one piece, for the step that answers the next lines in it: the story's of world bake stage `stage` for release step 7s, the
    one with the sides answered (SIDES) for step 8w, which answers the ways, the look lines and the props and writes the file."""
    with store.tx() as tx:
        tx.put(book_kind(stage), "book", book, "land." + stage)


def book_of(reader, stage):
    book = reader.get(book_kind(stage), "book")
    if book is None:
        raise LookupError("no %s piece in the store: the step before has not put its receipt book" % book_kind(stage))
    return book


def receipt_fields():
    return sorted(field for field, (kind, _by) in ROOM_FIELD_ANSWERS.items() if kind == "receipt")


def room_layers(folder=hand_layer_files.OVERLAYS):
    out = {}
    for name in ROOM_FILES:
        path = os.path.join(folder, name)
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                out[name] = json.load(handle)
    return out


def room_field_rows(layers, field):
    return {(name, str(key)) for name, data in layers.items() for key, entry in ((data or {}).get("rooms") or {}).items()
            if isinstance(entry, dict) and entry.get(field) is not None}


def rooms_of(tx, wanted):
    """{line's room key: (the store's room key, its room_fact record)} of the keys of `wanted` the map has."""
    found = {key: (key, tx.get(ROOM_FACT, key)) for key in sorted(wanted)}
    found = {key: held for key, held in found.items() if held[1] is not None}
    if set(wanted) - set(found):
        by_id = {keys.unserved_key(room["id"]): (key, room) for key, room in tx.all(ROOM_FACT).items()}
        found.update((key, by_id[key]) for key in wanted if key not in found and key in by_id)
    return found


def elevation_receipts(book, entries, floors):
    """The receipts of the rooms' `elevation` lines. `entries`: bake/land/story.py story_clues()'s outcome per line {file, key, value, room,
    outcome, why, pairs [(upper, lower, need)]}; `floors`: {room: floor} as the story reads them back. A line its partners hold (each
    pair's upper at least its need over the lower) is taken, one they do not is moved (by how much it stands); the rest keep the outcome
    story_clues() gave."""
    for entry in entries:
        if entry["outcome"] != "clue":
            note(book, entry["file"], entry["key"], "elevation", entry["outcome"], entry["why"])
            continue
        short = [(u, l, need, floors[u] - floors[l]) for u, l, need in entry["pairs"] if u in floors and l in floors
                 and floors[u] - floors[l] < need - TOLERANCE]
        if short:
            u, l, need, got = short[0]
            note(book, entry["file"], entry["key"], "elevation", "moved",
                 "%s stands %.2f over %s, the line asks %.2f (the story's solve could not hold it)" % (u, got, l, need))
        else:
            note(book, entry["file"], entry["key"], "elevation", "taken")


def dry_lines(layers, id_of_key):
    """The rooms' `water_dry` lines of `layers` (room_layers()): [(file, key, the ground it states, the room's id or None)]."""
    lines = []
    for name, key in sorted(room_field_rows(layers, dry_ground.FIELD)):
        value = layers[name]["rooms"][key][dry_ground.FIELD]
        lines.append((name, key, str(value.get("ground", "")) if isinstance(value, dict) else "", id_of_key.get(key)))
    return lines


def dry_receipts(book, lines, rooms):
    """The receipts of dry_lines(). `rooms`: the bake's rooms as the land lays them (`dry_ground`: land or bed, none where it is laid by its
    own terrain). A line whose ground is the room's is taken, "water" where the room is laid as no dry ground; another is moved."""
    for name, key, ground, room in lines:
        if room is None or room not in rooms:
            note(book, name, key, dry_ground.FIELD, "waiting", "no room of the bake's rooms has the key (tests/test_hand_room_keys.py)")
            continue
        got = rooms[room].get("dry_ground") or (dry_ground.WATER if rooms[room]["terrain"] in dry_ground.WATERS else "")
        if ground == got:
            note(book, name, key, dry_ground.FIELD, "taken")
        else:
            note(book, name, key, dry_ground.FIELD, "moved", "the line states %s, the room is laid as %s (%s)" % (
                ground or "no ground", {dry_ground.WATER: "no dry ground", "": "its own land"}.get(got, got), rooms[room]["terrain"]))


def set_in_receipts(book, file, raw, results):
    """The receipts of the heights' `set_in` statements. `raw`: the statements as the file holds them; `results`: heights.json
    `statements` (story_finish()'s rows, each `above` a set_in made carrying `set_in` its side). A statement whose rows all hold is taken,
    one with a row not held moved (the first such row's got), one refused waits for its fix (why: the refusal), and one with no room
    across any named side on the land is the side facts' face alone (bake/side_plan/side_facts.py set_in_facts(), tools/room_planes.py): waiting."""
    by_id = {}
    for row in results:
        by_id.setdefault(str(row.get("id", "")), []).append(row)
    for statement in raw:
        if not isinstance(statement, dict) or statement.get("kind") != "set_in":
            continue
        ident = str(statement.get("id", ""))
        rows = by_id.get(ident, [])
        refused = [r for r in rows if r.get("kind") == "set_in"]
        if refused:
            note(book, file, ident, "set_in", "waiting", "refused: %s" % (refused[0].get("why") or "malformed"))
            continue
        made = [r for r in rows if r.get("set_in")]
        if not made:
            note(book, file, ident, "set_in", "waiting",
                 "no room across its sides on the land: the side facts' face alone (bake/side_plan/side_facts.py set_in_facts())")
            continue
        unheld = [r for r in made if not r.get("held")]
        if unheld:
            r = unheld[0]
            note(book, file, ident, "set_in", "moved", "%s over %s by %s, asked %s (%s)" % (
                r["rooms"][0], r["rooms"][1], r.get("got"), r.get("by_at_least"), r.get("why") or "rounds"))
        else:
            note(book, file, ident, "set_in", "taken")
