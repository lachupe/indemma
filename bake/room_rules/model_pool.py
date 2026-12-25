"""The one pick of a building's model (FIX.797 step 3c; Fable's night plan O2, 2026-12-03: "a hash is allowed in exactly one function,
pool_pick(pool, key), as the tie-break inside a pool the words or the hand chose"; the user asked for "variety stable per place").

A rule says what a place IS, a look (a dwarven tower, a ruined house of Men, an elven city's gate); the catalogue says which installed models
draw that look (data/props/imported_pieces.json, a piece's `entrance.looks`); pool_pick() takes one of them by the place's key, the same
every bake. The game's own pick is the same function (DoorLook.pieces_of() and in_place_model(): pool[String.hash() % size]), so the bake and
the game agree on every place. No table of model names by people or state is kept anywhere else: building_fronts, entrance_fronts and
side_houses name looks and ask here. Owner of facts.json `building.pool_pick`."""
from __future__ import annotations

import os

from bake.shared.paths import ROOT
from bake.shared import keyed_table

PIECES = keyed_table.path_of(keyed_table.PIECES)


def godot_hash(text):
    """GDScript String.hash() of `text`: djb2 over its code points, 32 bits (never negative, so absi() leaves it)."""
    h = 5381
    for ch in text:
        h = (h * 33 + ord(ch)) & 0xFFFFFFFF
    return h


def records(path=PIECES):
    """{piece: its imported_pieces.json record} as a keyed table (bake/shared/keyed_table.py), {} where the file is missing or no JSON."""
    try:
        return keyed_table.load(path)["pieces"]
    except (OSError, ValueError):
        return {}


def installed(rec, root=ROOT):
    """Whether a piece's model file is in the tree (its res:// path under `root`)."""
    path = str(rec.get("path") or "")
    return path.startswith("res://") and os.path.exists(os.path.join(root, path[len("res://"):]))


def pieces_of(look, recs=None, root=ROOT):
    """The installed pieces that may draw a place of `look` (DoorLook.pieces_of()), sorted by name; [] for no look."""
    if not look:
        return []
    recs = records() if recs is None else recs
    return [p for p in keyed_table.holding(recs, look, "entrance", "looks") if installed(recs[p], root)]


def is_arch(piece, recs=None):
    """Whether `piece` is an arch and nothing more (its `entrance.arch`): no building, so never a way's model (ADR 0427: an arch stands only in a
    built wall). Pure but for reading the catalogue."""
    recs = records() if recs is None else recs
    return bool(piece) and bool(keyed_table.value(recs, piece, "entrance", "arch", default=False))


def pool_pick(pool, key):
    """One of `pool` by the place's `key`, the same every time: sorted pool[String.hash(key) % size], "" for an empty pool. The only hash
    that picks a building's model (the game's in_place_model() and EntranceModels pick alike). Pure."""
    pool = sorted(pool)
    return pool[godot_hash(str(key)) % len(pool)] if pool else ""


def piece_storeys(piece, recs=None):
    """How many storeys `piece` stands (its `entrance.storeys`; 1 where none is said): DoorLook.piece_storeys()."""
    recs = records() if recs is None else recs
    return max(1, int(keyed_table.value(recs, piece, "entrance", "storeys", default=1) or 1))


def fitting(pool, storeys, recs=None):
    """Of `pool`, the pieces a place of `storeys` storeys may take: those no taller in storeys, else the lowest (FIX.797 step 3). The filter
    of every bake pick (pick(): building_fronts' towers, gates, ruined and burned houses, by the place's storeys, entrance_fronts.levels()),
    as DoorLook.fitting() is of the game's way-in pick: one rule, both held to tests/fixtures/pool_fitting.json (DoorLook.fit_by()).
    `storeys` 0 or less: not known, the whole pool."""
    if storeys <= 0 or not pool:
        return list(pool)
    least = min(piece_storeys(p, recs) for p in pool)
    return [p for p in pool if piece_storeys(p, recs) <= max(storeys, least)]


def pick(look, key, recs=None, root=ROOT, storeys=0):
    """The piece that draws a place of `look` keyed `key` of `storeys` storeys: pool_pick() of fitting(pieces_of(look)); "" where the look
    has no installed piece."""
    return pool_pick(fitting(pieces_of(look, recs, root), storeys, recs), key)
