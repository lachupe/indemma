"""The tiled steps as pieces of the bake store (FEAT.517): world_bake.py's one flag, --tile-pieces, and what it hands each stage.

The surface's tiles and their after-passes (bake/shared/surface_pieces.py, B1), the planes tiles (bake/planes/planes_keep.py PieceKeep) and the
coarse land's parts are read back where the hash of what they read is unchanged, and computed again where it changed: no tolerance compare, no
touched area, no seal by a file's hash. The release's step 5 passes the flag (bake/recipe.py); without it (the baseline and quick tiers) every
tile is computed. With it the stamp and the solved surface stay in the store too, and step 5's next run reads them back where their inputs and
their code are the same (resume_of(), bake/shared/surface_resume.py). docs/current/bake-pipeline.md, "Steps start clean", says why a read back
is no warm start.
"""

STAGE = "land"
PLAIN = "bake"


def add_arguments(parser):
    """world_bake.py's flag of the tiled steps' pieces."""
    parser.add_argument("--tile-pieces", action="store_true", help="release step 5: the tiled steps as pieces of the bake store (FEAT.517; "
                        "bake/shared/store.py store_path()), the stamp and the solved surface kept there, the pieces later steps read put at the end, "
                        "and --out left with this step's own files")


def tile_keep_of(args):
    """The surface's pieces ({"store": None}: the checkout's store) for surface_bake.build(), or None: a release surface of a real pass only
    (a story pass solves no surface)."""
    if not getattr(args, "tile_pieces", False) or args.surface != "release" or args.story_shifts_only:
        return None
    return {"store": None}


def resume_of(args):
    """The surface_resume.StoreKeep of the stamp and the solved surface, or None: a story pass (it stamps the floors alone and solves no
    surface), a tier without tile pieces."""
    from bake.shared.surface_resume import StoreKeep
    return StoreKeep() if getattr(args, "tile_pieces", False) and not args.story_shifts_only else None


def planes_keep_of(args):
    """The planes stage's pieces ({"store": step}, planes_faces_stage.run()'s `keep`), or None."""
    return {"store": "planes." + STAGE} if getattr(args, "tile_pieces", False) else None


def stage_name(keep):
    """The key stage of the pieces a planes stage puts, from planes_keep_of()'s `keep` as the stage receives it (PLAIN for the tiers with no tile
    pieces: quick, baseline-full)."""
    step = (keep or {}).get("store")
    return step.split(".", 1)[1] if step else PLAIN


def planes_flags(args):
    """planes_faces_stage.py's flags of planes_keep_of()."""
    keep = planes_keep_of(args)
    return ["--tiles-store", keep["store"]] if keep else []
