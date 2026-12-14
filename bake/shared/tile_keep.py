"""The tiled steps as pieces of the bake store (FEAT.517): world_bake.py's one flag, --tile-pieces STAGE, and what it hands each stage.

The surface's tiles and their after-passes (bake/shared/surface_pieces.py, B1), the planes tiles (bake/planes/planes_keep.py PieceKeep) and the paint tiles
(bake/paint/paint_tiles.py, B2), the side pieces' keys (bake/side_pieces/side_keys.py, A) are read
back where the hash of what they read is unchanged, and computed again where it changed: no tolerance compare, no touched area, no seal by a
file's hash. Both release stages pass the flag (bake/recipe.py); without it (the baseline and quick tiers) every tile is computed. With it
the release's kept states (the stamp, the surface before the notch) go where --keep names (stage 1, its out/) and are read back from where
--kept names (stage 2, its in/: a miss fails, stage 2 never makes stage 1's state again) (resume_of()). docs/current/bake-pipeline.md,
"Steps start clean", says why a read back is no warm start.
"""


def add_arguments(parser):
    """world_bake.py's flag of the tiled steps' pieces."""
    parser.add_argument("--tile-pieces", default=None, metavar="STAGE", help="FEAT.517: the tiled steps as pieces of the bake store "
                        "(bake/shared/store.py store_path()): the surface's tiles (stage land), the planes and paint tiles (steps planes.STAGE, "
                        "paint.STAGE; world reads planes.land's where it has none), the side pieces' keys; "
                        "STAGE land or world (bake/recipe.py, both release stages)")
    kept = parser.add_mutually_exclusive_group()
    kept.add_argument("--keep", default=None, metavar="DIR", help="stage 1: keep the stamp and the surface before the notch in DIR (its out/)")
    kept.add_argument("--kept", default=None, metavar="DIR", help="stage 2: read them from DIR (its in/) only; a state DIR lacks fails the bake")
    kept.add_argument("--keep-store", action="store_true", help="stage 1: keep the stamp and the surface before the notch in the bake store")
    kept.add_argument("--kept-store", action="store_true", help="stage 2: read them from the bake store only; a state it lacks fails the bake")


def tile_keep_of(args):
    """The surface's pieces ({"store": None}: the checkout's store) for surface_bake.build(), or None: a release surface of a real pass only
    (a story pass solves no surface)."""
    if not getattr(args, "tile_pieces", None) or args.surface != "release" or args.story_shifts_only:
        return None
    return {"store": None}


def resume_of(args):
    """The surface_resume.Keep of the stamp and the surface before the notch (--keep, --kept), or None: a story pass (it stamps the floors
    alone and solves no surface), a tier without tile pieces, a run that names neither."""
    from bake.shared.surface_resume import Keep, StoreKeep
    if not getattr(args, "tile_pieces", None) or args.story_shifts_only:
        return None
    if getattr(args, "kept_store", False):
        return StoreKeep(fixed=True)
    if getattr(args, "keep_store", False):
        return StoreKeep(fixed=False)
    if getattr(args, "kept", None):
        return Keep(args.kept, fixed=True)
    if getattr(args, "keep", None):
        return Keep(args.keep)
    return None


def planes_keep_of(args):
    """The planes stage's pieces ({"store": step, "base": step or None}, planes_faces_stage.run()'s `keep`), or None."""
    stage = getattr(args, "tile_pieces", None)
    if not stage:
        return None
    return {"store": "planes." + stage, "base": "planes.land" if stage != "land" else None}


PLAIN = "bake"


def stage_of(keep):
    """The release stage (`land`, `world`) of planes_keep_of()'s `keep` as the planes stage receives it, or None."""
    step = (keep or {}).get("store")
    return step.split(".", 1)[1] if step else None


def stage_name(keep):
    """The key stage of the pieces a planes stage puts (stage_of(), or PLAIN for the tiers with no tile pieces: quick, baseline-full)."""
    return stage_of(keep) or PLAIN


def planes_flags(args):
    """planes_faces_stage.py's flags of planes_keep_of()."""
    keep = planes_keep_of(args)
    if keep is None:
        return []
    return ["--tiles-store", keep["store"]] + (["--tiles-store-base", keep["base"]] if keep["base"] else [])
