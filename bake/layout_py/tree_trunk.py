from __future__ import annotations

from bake.layout_py import map_layout as ml
from bake.layout_py import space_schema
from bake.room_rules import model_pool
from bake.shared.paths import ROOT

LOOK = "trunk"
MINIATURE = "miniature"
HAND = "hand"
BY = "tree trunk"


def one_tree(name):
    from bake.room_rules.room_facts import words
    said = str(name).lower()
    return words.rx("tree_trunk.ONE_TREE").search(said) is not None and words.rx("tree_trunk.NOT_ONE_TREE").search(said) is None


def wants(record, side):
    entry = record.get("entry") or {}
    return str(record.get("display", "")) == MINIATURE and "model" not in entry and str(record.get("icon_by", "")) != HAND \
        and side in ml.HORIZONTAL and one_tree(record.get("name", ""))


def seed_of(layout, record):
    number = space_schema.number_of(layout, record["id"])
    return str(number) if number >= 0 else str(record["id"])


def piece_of(record, side, seed, recs=None, root=ROOT):
    return model_pool.pool_pick(model_pool.pieces_of(LOOK, recs, root), seed) if wants(record, side) else ""


def stand(layout, record, recs=None, root=ROOT):
    side = str(ml.front_way(layout, record["id"]).get("dir", ""))
    recs = model_pool.records() if recs is None else recs
    piece = piece_of(record, side, seed_of(layout, record), recs, root)
    if not piece:
        return ""
    row = recs[piece]
    record["model"] = str(row["path"])
    record["model_height"] = float((row.get("entrance") or {}).get("tallest") or row["height"])
    record["model_by"] = BY
    return piece
