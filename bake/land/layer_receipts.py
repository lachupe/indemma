"""The receipts of the hand's river courses (rivers_hand.json) and summits (land_hand.json), FIX.1302, noted at release step 8w: each row is
compared with what the heights step (5h) reports it drew. A row the land stage did not take is `moved` with the reason its reader refuses it
for, so no row ends a bake without its answer."""
from __future__ import annotations

import json

from bake.inputs import hand_layers, hand_receipts
from bake.land import heights_pieces
from bake.shared import hand_layer_files

RIVERS, SUMMITS = ("rivers", "courses"), ("land", "summits")
INPUTS = (heights_pieces.REPORT,)
DRAWN = {RIVERS: "hand_rivers", SUMMITS: "hand_summits"}
REFUSAL = {RIVERS: "no reason, author or date, or fewer than two points", SUMMITS: "no reason, author or date, or no place and height"}


def note_rows(book, layer, rows, drawn):
    """`rows`: the layer file's rows of the section; `drawn`: the ids the heights step reports, None where the store holds no report."""
    file, field = hand_layer_files.LAYERS[layer[0]][0], layer[1]
    for row in rows:
        ident = str(row.get("id", ""))
        if drawn is None:
            hand_receipts.note(book, file, ident, field, "waiting", "the store holds no report of the heights step (5h)")
        elif ident in drawn:
            hand_receipts.note(book, file, ident, field, "taken")
        else:
            hand_receipts.note(book, file, ident, field, "moved", "the heights step did not draw it: %s" % REFUSAL[layer])
    return book


def drawn_ids(reader, layer):
    order = reader.get_bytes(heights_pieces.REPORT, heights_pieces.ORDER)
    if order is None:
        return None
    name = DRAWN[layer]
    if name not in json.loads(order):
        return set()
    return set(json.loads(reader.get_bytes(heights_pieces.REPORT, "heights/%s" % name))[layer[1]])


def carry(reader, book):
    for layer in DRAWN:
        note_rows(book, layer, hand_layers.read(layer[0]).get(layer[1]) or [], drawn_ids(reader, layer))
    return book
