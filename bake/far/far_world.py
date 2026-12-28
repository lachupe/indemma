from __future__ import annotations

import os


FILE_READS = {
    "world.json": "tools/world_bake.py and the stages that write their entries: the box and the six files' specs",
    "height.bin": "tools/world_bake.py",
    "classes.bin": "tools/world_bake.py",
    "sea_mask.json": "bake/land/sea.py",
    "sea_mask.bin": "bake/land/sea.py",
    "faces.bin": "bake/planes/face_kinds.py",
    "water.bin": "bake/planes/planes_faces.py",
    "water_sheet.bin": "bake/water/water_verdict.py",
    "cover.bin": "bake/surface/cover_stage.py",
    "surface_mask.bin": "bake/surface/surface_io.py",
    "height_fine.bin": "the height step (tools/world_bake.py); WorldSurface.load_file opens it; dies in FEAT.586 (land outputs as tile pieces)",
    "world.var": "world.json's twin (bake/shared/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586 (land outputs as tile pieces)",
    "sea_mask.var": "sea_mask.json's twin (bake/land/sea.py, bake/shared/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586",
    "water.var": "water.json's twin (bake/water/water_model.py, bake/shared/godot_variant.py); WorldSurface.load_file opens it; dies in FEAT.586",
    "water.json": "bake/water/water_model.py (the water spec); WorldSurface.load_file opens its twin; dies in FEAT.586",
}


LOADED_UNDRAWN = {
    "land_cells.bin": "WorldSurface.load_land_cells; load_file refuses without it",
    "side_banks.var": "WorldSurface.load_side_banks; load_file refuses without it",
    "side_banks.json": "side_banks.var's twin",
    "cuts.bin": "bake/surface_io.py; WorldSurface.load_cuts",
    "heights.json": "WorldSurface.load_fine (BakeFolder.heights_path); a shallow's marshiness, drawn only through the 8g grounds raster, which the tiles are keyed by",
    "heights.var": "heights.json's twin",
    "massifs.json": "WorldSurface.load_massifs",
    "massifs.var": "massifs.json's twin",
    "surface.json": "WorldSurface.load_ownership",
    "surface.var": "surface.json's twin",
}


def link_handed(input_dir, jobs):
    for name in sorted(FILE_READS):
        os.symlink(os.path.join(os.path.abspath(input_dir), name), os.path.join(jobs, name))
    for name in sorted(LOADED_UNDRAWN):
        path = os.path.join(os.path.abspath(input_dir), name)
        if os.path.exists(path):
            os.symlink(path, os.path.join(jobs, name))
