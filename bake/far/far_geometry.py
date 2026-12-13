from __future__ import annotations


def tile_name(key):
    return "%d_%d_%d" % key


def level(texel, tile, passes, apron):
    return {"texel": float(texel), "tile": int(tile), "passes": int(passes), "apron": int(apron)}


def side_of(spec_level):
    return spec_level["tile"] + 2 * spec_level["apron"]
