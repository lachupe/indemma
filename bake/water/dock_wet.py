"""The files that follow water_verdict.decks() making a dock's footprint water (water track S8): water.bin's runs, the reaches' point counts,
the runs count in world.json's `meta` (the caller writes it) and the blue of classes.bin where a 4x4 block is now mostly water."""
from __future__ import annotations

import numpy as np

from bake.water import water_model
from bake.shared import land_codecs
from bake.shared.world_io import read_raster


def decks_stage(world, meta, fine, final, surface_doc, doc, per_cell, doors, held=None, map_path=None, pieces=None, sheets=None, still=None):
    """The planes stage's last change for the decks: the land let down under the bridges (bridges_under.clear_under_decks(), FIX.293), then the
    docks' footprints (water_verdict.decks()) and the files that follow; surface.json written. Returns {bridge: points changed}. `pieces`:
    bake/join_pieces.Patches for the bank rule's bands after the bed under the decks is made water (banks.settle()); `sheets`: the join's
    water_verdict.WindowSheets; `still`: the land beside the decks that may not move (land_mask.write())."""
    from bake.water import water_verdict
    from bake.water.bridges_under import clear_under_decks, open_under_decks, wet_own_streams, wet_under_decks
    under = clear_under_decks(fine, final > 0, meta["box"], surface_doc["plates"], per_cell, doors=doors, still=still)
    print("planes and faces: land let down under %d decks (%d points)" % (len(under), sum(under.values())), flush=True)
    floors = {rid: r["floor"] for rid, r in world.load("heights.json")["rooms"].items() if "floor" in r}
    exits = {}
    if map_path:
        from bake.shared import mapxml
        exits = {str(m.id): [(e.dir, [str(t) for t in e.to]) for e in m.exits] for m in mapxml.rooms_of(map_path)}
    opened = open_under_decks(fine, final > 0, meta["box"], surface_doc["plates"], floors, exits, per_cell, doors=doors, still=still)
    print("planes and faces: ways under the decks opened: %s" % (opened or "none"), flush=True)
    for bid, n in opened.items():
        under[bid] = under.get(bid, 0) + n
    before_wet = final > 0
    levels = np.full(len(doc["reaches"]) + 1, np.nan, np.float32)
    for r in doc["reaches"]:
        levels[r["id"]] = r["level"]
    dried = wet_under_decks(fine, final, meta["box"], surface_doc["plates"], levels, per_cell, held=held,
                            sheet_of=lambda labels: water_verdict.sheet_grid(labels, doc, sheets), pieces=pieces, floors=floors)
    if dried:
        print("planes and faces: dry bed under the decks made water: %s" % dried, flush=True)
    streams = wet_own_streams(fine, final, meta["box"], surface_doc["plates"], doc, per_cell)
    if streams:
        print("planes and faces: a bridge's own stream laid in its dry bed: %s" % streams, flush=True)
    made = water_verdict.decks(fine, final, meta["box"], surface_doc["plates"], doc)
    print("planes and faces: docks' footprints made water: %s" % (made or "none"), flush=True)
    if made or dried or streams:
        write(world, meta, final, (final > 0) & ~before_wet, doc)
    world.dump("surface.json", surface_doc, end="\n", separators=(",", ":"))
    return under


def write(world, meta, final, gained, doc):
    """`final` the reach labels after decks(), `gained` the mask of points that became water; water.bin, classes.bin written, `doc` and `meta` changed."""
    count = np.bincount(final[gained], minlength=len(doc["reaches"]) + 1)
    for r in doc["reaches"]:
        if "points" in r:
            r["points"] = int(r["points"]) + int(count[r["id"]])
    runs = water_model.runs_of(final)
    water_model.write_runs(world, runs, 6)
    if "water" in meta.get("surface", {}):
        meta["surface"]["water"]["runs_count"] = int(len(runs))
    cspec = meta["classes"]
    classes = read_raster(world, cspec, np.uint8, 4).copy()
    tj, ti = np.nonzero(gained[:classes.shape[0] * 4, :classes.shape[1] * 4])
    for a, b in sorted(set(zip((tj // 4).tolist(), (ti // 4).tolist()))):
        blk = final[a * 4:a * 4 + 4, b * 4:b * 4 + 4]
        if classes[a, b, 2] == 0 and float((blk > 0).mean()) >= 0.5:
            kind = doc["reaches"][int(blk.max()) - 1].get("kind")
            classes[a, b, 2] = land_codecs.WATER_LAKE if kind == "lake" else land_codecs.WATER_RIVER
    world.put_raster(cspec["file"], classes, 6)
