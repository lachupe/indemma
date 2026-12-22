import json
import os
import sys
import time

from bake.inputs.spaces import apply_positions, apply_rects, bake_paths, client_spaces
from bake.land.fine import attach_built_floors, attach_deck_fronts, attach_house_floors, attach_natural
from bake.shared import paths as store_paths
from bake.shared.common import log
from bake.shared.mapxml import read_map


def read_stage(ctx):
    """The recipe, the map's rooms, the local spaces and where the rooms of the world stand."""
    args, started, mark = ctx.args, ctx.started, ctx.mark
    with open(args.recipe) as handle:
        recipe = json.load(handle)
    root = args.arda or store_paths.arda()
    dem_path = os.path.join(root, recipe["sources"]["dem"]["path"])
    gis_root = os.path.join(root, recipe["sources"]["gis"]["path"])
    for needed in (dem_path, os.path.join(gis_root, "Rivers.shp"), args.map):
        if not os.path.exists(needed):
            sys.exit("missing %s (see the sources in %s)" % (needed, args.recipe))
    log("reading %s" % args.map)
    rooms = read_map(args.map)
    log("  %d rooms (%.0fs)" % (len(rooms), time.time() - started))
    settle = getattr(ctx, "settle", None)
    log("  %d natural places, the client's (settle_input)" % attach_natural(rooms, settle))
    log("  %d house floors, the client's (settle_input)" % attach_house_floors(rooms, settle))
    log("  %d built floors, the client's (settle_input)" % attach_built_floors(rooms, settle))
    log("  %d deck rooms, the client's (settle_input)" % attach_deck_fronts(rooms, settle))
    log("reading the local spaces and where the rooms stand (%s)" % (
        "from %s" % args.spaces if args.spaces else "found.json's bake"))
    spaces_source = {}
    spaces, positions, rects = client_spaces(args.map, args.spaces, rooms, args.found, args.allow_stale_bake, spaces_source)
    paths = bake_paths(args.spaces, args.found)
    log("  %d trodden paths (%d rivers)" % (len(paths), sum(1 for p in paths if p["river"])))
    moved = apply_positions(rooms, positions)
    shaped = apply_rects(rooms, rects)
    log("  %d rooms of the world stand elsewhere than on MMapper's grid, %d over more than their cell (%.0fs)" % (
        moved, shaped, time.time() - started))
    mark("read")
    (ctx.recipe, ctx.dem_path, ctx.gis_root, ctx.rooms, ctx.spaces_source, ctx.spaces, ctx.paths, ctx.moved, ctx.shaped) = (
        recipe, dem_path, gis_root, rooms, spaces_source, spaces, paths, moved, shaped)
