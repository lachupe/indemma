import os

from bake.inputs import hand_layers
from bake.land import arda_cache, landform_field
from bake.shared import hand_layer_files


def window_leave(args):
    """The files whose content a window is handed as keyed values only: the map and the landform objects, per room; Arda's cache
    (bake/land/arda_cache.py), whose entry every window takes from the context under its key (window_shared()); every hand layer of
    hand_layers.SOLVE_LAYERS (layout_hand.json, readings.json), whose room entries the solve takes as a room's hand_layers.solve_rows() row,
    per room in the key (solve_regions.window_keys()), and whose spaces it takes as the house lines, whole in the key (house_solve.lines());
    and the found layer (--found), whose values reach the solve only through the context read_stage() fills: the rooms' positions and
    rectangles in their records, per room, its spaces per window (solve_regions.window_keys()); its paths, realised rooms and header the
    window's solve takes none of (window_shared.WITHHELD)."""
    arda = arda_cache.cache_dir()
    return ([args.map] + [os.path.join(args.out, name) for name in (landform_field.GROUPS, landform_field.ROOMS)] + ([arda] if arda else [])
            + [hand_layer_files.path_of(layer) for layer in hand_layers.SOLVE_LAYERS] + ([args.found] if args.found else []))
