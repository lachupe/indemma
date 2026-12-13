"""The props the game draws, for a tool or a test that runs in a checkout: the rooms of the release's overlay.var (step 8 merged the props
pieces into it), in the shape of bake/props/pieces.py rooms_of(). A bake step reads the pieces, never this."""
from __future__ import annotations

import os

from bake.props.pieces import NoProps
from bake.shared import godot_read, keys, paths

OVERLAY = "overlay.var"


def rooms(world=None):
    """{overlay key: {"baked_props", and "variant" where it has one}} of every room of overlay.var in the world folder `world` (data/world
    when None)."""
    path = os.path.join(world or os.path.join(paths.ROOT, "data", "world"), OVERLAY)
    out = {}
    for room, entry in godot_read.read_file(path)["data"]["rooms"].items():
        key = keys.SERVER_PREFIX + entry["server_id"] if entry.get("server_id") else keys.unserved_key(room)
        out[key] = {"baked_props": entry.get("baked_props") or []}
        if "variant" in entry:
            out[key]["variant"] = entry["variant"]
    if not out:
        raise NoProps("%s holds no rooms" % path)
    return out
