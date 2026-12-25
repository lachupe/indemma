import sys
import time

from bake.inputs.hand_readers import read_hand_summits
from bake.inputs.spaces import mmapper_cells
from bake.land import arda_cache, horns
from bake.land.read_stage import RECIPE
from bake.land.warp import with_stand_cells, with_summit_cells
from bake.shared.common import OUTDOOR, log


def fit_stage(ctx):
    """Arda's heightmap bent to MUME's cells (the warp, its scale and folds)."""
    (started, recipe, dem_path, gis_root, rooms, mark) = (
        ctx.started, ctx.recipe, ctx.dem_path, ctx.gis_root, ctx.rooms, ctx.mark)
    log("fitting Arda to MUME's cells")
    box = recipe["box"]
    cells = mmapper_cells(rooms)
    fitted = with_stand_cells(with_summit_cells(recipe, read_hand_summits(), horns.read_hand_horns()), cells, ctx.spaces)
    arda, arda_source = arda_cache.prepared(cells, fitted, dem_path, gis_root, margin=24)
    log("  Arda prepared (%s, key %s, %.0fs)" % ({"made": "made and kept", "memory": "kept in this process", "disk": "read from the cache"}[arda_source],
                                                 arda["key"][:12], time.time() - started))
    fit_report, grid = arda["fit_report"], arda["grid"]
    fit_report["folds"] = grid.folds()
    scales = []
    for room in rooms.values():
        if room["z"] == 0 and room["terrain"] in OUTDOOR:
            scales.append(grid.scale(room["x"], room["y"]))
    scales.sort()
    fit_report["km_per_room"] = {"median": round(scales[len(scales) // 2], 2), "p10": round(scales[len(scales) // 10], 2),
                                 "p90": round(scales[9 * len(scales) // 10], 2), "min": round(scales[0], 2), "max": round(scales[-1], 2)}
    log("  %d named places, %d river and road points, %d folds, %.2f km of Arda to a room (%.0fs)" % (
        len(fit_report["named"]), fit_report["curve_points"], fit_report["folds"], fit_report["km_per_room"]["median"], time.time() - started))
    if fit_report["folds"]:
        sys.exit("the warp folds in %d places; stiffen it in %s" % (fit_report["folds"], RECIPE))
    mark("fit")
    ctx.arda, ctx.fit_report, ctx.box, ctx.grid = arda, fit_report, box, grid
