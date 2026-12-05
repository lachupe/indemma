"""The tiled steps as pieces of the bake store (FEAT.517): world_bake.py's one flag, --tile-pieces STAGE, and what it hands each stage.

The surface's tiles and their after-passes (bake/surface_pieces.py, B1), the planes tiles (bake/planes_keep.py PieceKeep) and the paint tiles
(bake/paint_tiles.py, B2), the side pieces' keys (bake/side_keys.py, A) are read
back where the hash of what they read is unchanged, and computed again where it changed: no tolerance compare, no touched area, no seal by a
file's hash, no keep folder (the old FEAT.163 keep, deleted in the reshaping's final merge). Without the flag every tile is computed.
The global solves always start clean (the user, 2026-12-05: "we always start clean, from clean inputs. Changes only manifest themself
from the first and further steps, when they arise"); their stored states (bake/solve_pieces.py) are read only in the trial mode
--solve-states.
"""


def add_arguments(parser):
    """world_bake.py's flag of the tiled steps' pieces."""
    parser.add_argument("--tile-pieces", default=None, metavar="STAGE", help="FEAT.517: the tiled steps as pieces of the bake store "
                        "(bake/store.py store_path()): the surface's tiles (stage land), the planes and paint tiles (steps planes.STAGE, "
                        "paint.STAGE; world reads planes.land's where it has none), the side pieces' keys and the solves' stored states; "
                        "STAGE land or world (release.sh under BAKE_STORE_WRAP)")
    parser.add_argument("--solve-states", action="store_true", help="TRIAL MODE, off by default (the user: \"we always start clean, from "
                        "clean inputs\"): with --tile-pieces, the first solve and the room planes solve start from the last such run's stored "
                        "states (bake/solve_pieces.py) and relax only round what changed; the result holds the clean one within the margin "
                        "(bake/solver.py), not byte for byte. A release never passes it")


def tile_keep_of(args):
    """The surface's pieces ({"store": None}: the checkout's store) for surface_bake.build(), or None: a release surface of a real pass only
    (a story pass solves no surface)."""
    if not getattr(args, "tile_pieces", None) or args.surface != "release" or args.story_shifts_only:
        return None
    return {"store": None}


def planes_keep_of(args):
    """The planes stage's pieces ({"store": step, "base": step or None}, planes_faces_stage.run()'s `keep`), or None."""
    stage = getattr(args, "tile_pieces", None)
    if not stage:
        return None
    return {"store": "planes." + stage, "base": "planes.land" if stage != "land" else None, "states": bool(getattr(args, "solve_states", False))}


def planes_flags(args):
    """planes_faces_stage.py's flags of planes_keep_of()."""
    keep = planes_keep_of(args)
    if keep is None:
        return []
    return (["--tiles-store", keep["store"]] + (["--tiles-store-base", keep["base"]] if keep["base"] else [])
            + (["--solve-states"] if keep["states"] else []))
