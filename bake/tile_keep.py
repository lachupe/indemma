"""What a release keeps for the next one (FEAT.163 step 3): the surface's rooms.json, from which the touched area the planes stage reads is
told (surface_bake.keep_tiles()), and the planes tiles' outcomes (bake/planes_keep.py), each folder sealed by the sha of the bake's
heights.json (basis.json) and read back only by the bake that follows the one that sealed it. world_bake.py's flags and the checks it makes
before the surface and the planes. The surface's solved tiles are no longer kept here: each is a piece of the bake store, read back where
the hash of its inputs is the piece's (FEAT.517 B1, bake/surface_tile.py encode_tile(), surface_bake.tile_pieces()).
"""
import json
import os

from bake.common import log


def add_arguments(parser):
    """world_bake.py's flags of the kept tiles."""
    parser.add_argument("--surface-tiles", default=None, metavar="DIR", help="release surface: keep rooms.json in DIR (FEAT.163 step 3), and the solved tiles "
                        "as pieces of the bake store (bake/store.py store_path(); FEAT.517 B1): a tile whose inputs hash the same is read back, not solved")
    parser.add_argument("--surface-tiles-from", default=None, metavar="DIR", help="the previous bake's keep (its --surface-tiles): its rooms.json gives the touched area the planes stage reads; used "
                        "when its basis.json names --incremental-from's heights.json")
    parser.add_argument("--planes-tiles", default=None, metavar="DIR", help="keep every planes tile's outcome in DIR (bake/planes_keep.py, FEAT.163 step 3); "
                        "with --planes-tiles-from and --touched the tiles the touched area does not meet are replayed, not solved")
    parser.add_argument("--planes-tiles-from", default=None, metavar="DIR", help="the previous bake's kept planes outcomes (its --planes-tiles), used when its basis.json names --out's heights.json as it was")
    parser.add_argument("--planes-tiles-of", default=None, metavar="BAKE", help="the bake folder whose heights.json --planes-tiles-from was sealed with, "
                        "when it is not --out's (release stage 2: stage 1's land, whose tiles are replayed outside the ledges' notches)")
    parser.add_argument("--touched", default=None, metavar="FILE", help="the area a hand height edit touched (bake/touched.py rectangles): written by the surface when it "
                        "solves only the touched tiles, read by the planes stage")
    parser.add_argument("--touched-reach", default=None, metavar="FILE", help="the rooms and cell rectangles a layout edit reaches (bake/reach.py, "
                        "release.sh): added to the touched area the surface writes (bake-speed 4a)")
    parser.add_argument("--tile-pieces", default=None, metavar="STAGE", help="FEAT.517: the planes tiles and the paint tiles as pieces in the piece store "
                        "(bake/tile_pieces.py), steps planes.STAGE and paint.STAGE (STAGE: land or world; world reads planes.land's where it has none); "
                        "and the side pieces' keys (bake/side_keys.py, stage 2's side_pieces.after_planes)")
    parser.add_argument("--incremental-from", default=None, metavar="BAKE", help="the previous bake folder, whose heights.json and water.json the touched area is read from")


def _heights_sha(folder):
    import hashlib
    try:
        with open(os.path.join(folder, "heights.json"), "rb") as handle:
            return hashlib.sha256(handle.read()).hexdigest()
    except OSError:
        return None


def tile_keep_of(args):
    """FEAT.163 step 3: the surface's tile keep, or None. `dir` is cleared of its basis (the tiles are the new bake's only once the bake ends, seal_tiles());
    the previous bake's tiles are read only where their basis.json names the heights.json of --incremental-from."""
    args.previous_heights_sha = _heights_sha(args.out)      # (the planes' keep is checked against it: planes_keep_of())
    folder = getattr(args, "surface_tiles", None)
    if not folder or args.surface != "release" or args.story_shifts_only:     # (a story pass solves no surface: the keep is the bake's)
        return None
    source = getattr(args, "surface_tiles_from", None)
    previous = getattr(args, "incremental_from", None)
    if source and previous:
        try:
            with open(os.path.join(source, "basis.json")) as handle:
                sealed = json.load(handle).get("heights_sha256")
        except (OSError, ValueError):
            sealed = None
        if sealed is None or sealed != _heights_sha(previous):
            log("  surface tiles: %s do not belong to the bake in %s; every tile is solved" % (source, previous))
            source = None
    else:
        source = None
    try:
        os.remove(os.path.join(folder, "basis.json"))
    except OSError:
        pass
    return {"dir": folder, "from": source, "bake": previous if source else None, "touched": getattr(args, "touched", None),
            "reach": getattr(args, "touched_reach", None) if source else None}


def _sealed(folder):
    try:
        with open(os.path.join(folder, "basis.json")) as handle:
            return json.load(handle).get("heights_sha256")
    except (OSError, ValueError):
        return None


def planes_keep_of(args):
    """FEAT.163 step 3: the planes stage's keep ({"dir", "from", "touched"}, bake/planes_keep.py) or None. `from` only where its basis.json
    names the heights.json --out held before this bake wrote it (fine_field: tile_keep_of()) and the touched area was written."""
    folder = getattr(args, "planes_tiles", None)
    if not folder:
        return None
    source, touched = getattr(args, "planes_tiles_from", None), getattr(args, "touched", None)
    if source and not (touched and os.path.exists(touched)):
        log("  planes tiles: no touched area (%s); every tile is solved" % touched)
        source = None
    of = getattr(args, "planes_tiles_of", None)
    basis = _heights_sha(of) if of else getattr(args, "previous_heights_sha", None)
    if source and (_sealed(source) is None or _sealed(source) != basis):
        log("  planes tiles: %s do not belong to the bake %s held; every tile is solved" % (source, of or args.out))
        source = None
    try:
        os.remove(os.path.join(folder, "basis.json"))
    except OSError:
        pass
    return {"dir": folder, "from": source, "touched": touched if source else None}


def seal_tiles(args):
    """The tiles kept belong to the bake just written: basis.json names its heights.json."""
    for folder in (getattr(args, "surface_tiles", None), getattr(args, "planes_tiles", None)):
        if folder and os.path.isdir(folder):
            sha = _heights_sha(args.out)
            if sha:
                with open(os.path.join(folder, "basis.json"), "w") as handle:
                    json.dump({"heights_sha256": sha}, handle)


def planes_flags(args):
    """planes_faces_stage.py's flags of the planes keep (planes_keep_of())."""
    stage = getattr(args, "tile_pieces", None)
    if stage:            # FEAT.517: the store's tiles (bake/planes_keep.py PieceKeep); the folder keep, the touched area and the seal unread
        return ["--tiles-store", "planes." + stage] + (["--tiles-store-base", "planes.land"] if stage != "land" else [])
    keep = planes_keep_of(args)
    flags = ["--tiles-keep", keep["dir"]] if keep else []
    return flags + (["--tiles-from", keep["from"], "--touched", keep["touched"]] if keep and keep["from"] else [])
