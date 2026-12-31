"""The props the game draws, for a tool or a test that runs in a checkout: the rooms of the release's overlay.var (step 8 merged the props
pieces into it), in the shape of bake/props/pieces.py rooms_of(). A bake step reads the pieces, never this."""
from __future__ import annotations

import os

from bake.props.pieces import NoProps
from bake.shared import godot_read, keys, paths

OVERLAY = "overlay.var"
ITEM_LISTS = ("baked_props", "props", "add", "hand")


def rooms(world=None):
    """{overlay key: {"baked_props", and "variant" where it has one}} of every room of overlay.var in the world folder `world` (data/world
    when None)."""
    path = os.path.join(world or os.path.join(paths.ROOT, "data", "world"), OVERLAY)
    out = {}
    for room, entry in godot_read.read_file(path)["data"]["rooms"].items():
        key = keys.room_key(room, entry.get("server_id"))
        out[key] = {"baked_props": entry.get("baked_props") or []}
        if "variant" in entry:
            out[key]["variant"] = entry["variant"]
    if not out:
        raise NoProps("%s holds no rooms" % path)
    return out


def placings(world=None):
    """{overlay key: [item]} of everything overlay.var has the game lay in a room, from each list MapOverlay.collect_items() reads;
    an accent (RoomSeeding scatters it by chance) is {"prop": name, "accent": True}, a region's under "region:NAME"."""
    path = os.path.join(world or os.path.join(paths.ROOT, "data", "world"), OVERLAY)
    data = godot_read.read_file(path)["data"]
    out = {}
    for room, entry in data["rooms"].items():
        out[keys.room_key(room, entry.get("server_id"))] = [
            item if isinstance(item, dict) else {"prop": str(item)} for name in ITEM_LISTS for item in entry.get(name) or []
        ] + [{"prop": str(name), "accent": True} for name in entry.get("accents") or []]
    if not out:
        raise NoProps("%s holds no rooms" % path)
    for region, entry in (data.get("regions") or {}).items():
        out["region:" + region] = [{"prop": str(name), "accent": True} for name in entry.get("accents") or []]
    return out
