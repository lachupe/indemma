"""The props pieces (bake/props/kinds.py) as the readers of the bake ask for them: the checkout's store opened read-only (load()), and
the layer a Godot step reads (write_layer(): a file in the calling step's own tmp/, made from the pieces, never kept)."""
from __future__ import annotations

import os

from bake.inputs import overlay_layer
from bake.props import kinds
from bake.shared.gzip_io import gzip_writer

LAYER_FILE = "props.json.gz"


def rooms_of(tx):
    """{overlay key: entry} of every room's props piece."""
    return tx.all(kinds.ROOM)


def load(store_file=None):
    """rooms_of() on the checkout's piece store (bake/shared/store.py store_path()), opened read-only; {} where the store holds none."""
    from bake.shared.store import NoStore, Store, store_path
    try:
        store = Store(store_file or store_path(), create=False)
    except NoStore:
        return {}
    try:
        return rooms_of(store.reader())
    finally:
        store.close()


def layer_of(rooms):
    return overlay_layer.layer(comment=None, rooms=rooms)


def write_layer(rooms, folder):
    """The pieces as the game's props layer in `folder` (LAYER_FILE, gzipped, the same bytes for the same pieces): the file a Godot step is
    handed by INDEMMA_PROPS (src/shared/map/bake_folder.gd). Returns its path."""
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, LAYER_FILE)
    with gzip_writer(path + ".tmp", "wt") as handle:
        handle.write(overlay_layer.text(layer_of(rooms)))
    os.replace(path + ".tmp", path)
    return path
