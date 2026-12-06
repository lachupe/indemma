"""A hand row's receipt (FIX.832, Fable H2, registry row `hand.receipt`): every hand row ends each bake with exactly one answer.

    note(book, file, row, field, verdict, why="")    # the one writer: a reader of a hand row calls it where it uses the row
    write(folder, book)                               # data/world/hand_receipts.json (the bake's write stage)
    elevation_receipts(book, entries, floors)         # the rooms' `elevation` lines, after the story's floors are read back
    set_in_receipts(book, raw, results)               # the heights' `set_in` statements

A receipt is (file, row, field) -> {verdict, why}: `taken` (applied as written), `moved` (applied otherwise: why says how and how far),
`waiting` (another stage or frame answers it: why names it) or `dropped` (the user's words). Never absent, never "ignored": a row its
reader cannot apply is `moved` or `waiting` with the reason, and the after-bake check (Fable's test 2) compares the hand layers' rows and
fields with the receipts. The book is a plain dict kept in the story (bake/story.py story_begin()), so a stage snapshot keeps it.

Slice a (UI Fixes): the rooms' `elevation` (layout_hand.json, readings.json) and the heights' `set_in` statements. Slices b and c
(the models, the door and side fields) note theirs here too; the Godot stages hand theirs in through their own record's `hand` section.
"""
from __future__ import annotations

import datetime
import json
import os

VERDICTS = ("taken", "moved", "waiting", "dropped")
FILE = "hand_receipts.json"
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
        json.dump({"schema": 1, "made": datetime.date.today().isoformat(), "tool": "bake/hand_receipts.py",
                   "what": "FIX.832: every hand row's answer in this bake, (file, row, field) -> verdict (taken, moved, waiting, dropped) and why",
                   "counts": counts(book), "receipts": receipts(book)}, handle, separators=(",", ":"))
        handle.write("\n")
    return path


def elevation_receipts(book, entries, floors):
    """The receipts of the rooms' `elevation` lines. `entries`: bake/story.py story_clues()'s outcome per line {file, key, value, room,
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


def set_in_receipts(book, file, raw, results):
    """The receipts of the heights' `set_in` statements. `raw`: the statements as the file holds them; `results`: heights.json
    `statements` (story_finish()'s rows, each `above` a set_in made carrying `set_in` its side). A statement whose rows all hold is taken,
    one with a row not held moved (the first such row's got), one refused waits for its fix (why: the refusal), and one with no room
    across any named side on the land is the side facts' face alone (bake/side_facts.py set_in_facts(), tools/room_planes.py): waiting."""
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
                 "no room across its sides on the land: the side facts' face alone (bake/side_facts.py set_in_facts())")
            continue
        unheld = [r for r in made if not r.get("held")]
        if unheld:
            r = unheld[0]
            note(book, file, ident, "set_in", "moved", "%s over %s by %s, asked %s (%s)" % (
                r["rooms"][0], r["rooms"][1], r.get("got"), r.get("by_at_least"), r.get("why") or "rounds"))
        else:
            note(book, file, ident, "set_in", "taken")


def face_line_receipts(book, file, lines, refused, rooms, floors):
    """The receipts of the hand's face lines (sides_hand.json, bake/side_hand.py face_lines(): FIX.798 call C, a face line is a height
    statement across its side), one a side (row "<line> <room> <side>", field `face_line`). Where a room stands across on the land
    (side_hand.faces_across()), the line is taken where the floors stand its step and moved (by how much they do) where they do not; with no
    room across, or a way across that wins, it waits for the land beyond (bake/side_facts.py, frame_land.lay_faces()), which bake/tools/verify.py
    reads back; a line refused (no way, no height) waits for its fix. `rooms` {id: {x, y, z, exits}}, `floors` {room: floor}."""
    from bake import side_hand
    for name, why in refused or ():
        note(book, file, name, "face_line", "waiting", "refused: %s" % why)
    for line in lines or ():
        rid, side, way, by, name = line
        row = "%s %s %s" % (name, rid, side)
        bound = side_hand.faces_across([line], rooms, set(floors))
        if not bound:
            note(book, file, row, "face_line", "waiting",
                 "no room across on the land, or a way across wins: the land beyond carries the step (bake/side_facts.py, frame_land.lay_faces())")
            continue
        upper, lower, need = bound[0]
        got = floors[upper] - floors[lower]
        if got >= need - TOLERANCE:
            note(book, file, row, "face_line", "taken")
        else:
            note(book, file, row, "face_line", "moved", "%s stands %.2f over %s, the line asks %.2f (the story's solve could not hold it)" % (upper, got, lower, need))
