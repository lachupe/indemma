"""Arda as pictures (arda_dem ... to_mume): the read kernels the Arda cache (arda_cache.py) is keyed by.

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B2), which re-exports every name. The land stage's blend, footprint
clearing and hand coast live in land_blend.py (BAKE.21), so that tuning them leaves the cache alone."""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageMath

from bake.shared.shapefile import layer
from bake.land.warp import DEM_EXTENT, DEM_LEFT, DEM_TOP, SEA_STEPS, WarpGrid


# --- Arda as pictures: the heightmap, and the ground in the world's colours ----------------------

def arda_dem(dem_path, size=4000):
    """The heightmap as the bake reads it, `size` pixels square over the ME-DEM grid (arda_pictures(); the coast of
    the fit, fit_warp()). ME-DEM has a white frame four pixels wide round its edge: a wall of the highest ground along
    the rim of the sea. It is sea, as is everything beyond it (to_mume())."""
    dem = Image.open(dem_path).convert("L")
    ImageDraw.Draw(dem).rectangle([0, 0, dem.size[0] - 1, dem.size[1] - 1], outline=0, width=4)
    return dem.resize((size, size), Image.BOX).filter(ImageFilter.MedianFilter(3))


def pixel(x, y, size=4000):
    """ME-DEM metres to a pixel of arda_dem()'s `size` pixels square."""
    metres = DEM_EXTENT / size
    return ((x - DEM_LEFT) / metres, (DEM_TOP - y) / metres)


def road_width(row):
    """The pixels a road of ME-GIS' Roads layer is drawn wide, 0 for the ones left out: no tertiary road, the primary 2, the others 1."""
    kind = row.get("TYPE")
    return 0 if kind == "TERTIARY" else 2 if kind == "PRIMARY" else 1


def rasterise(dem, gis_root, size=4000):
    """What ME-GIS lays over the ME-DEM grid, once for the ground and the classes: {"sea" (255 where `dem` is the sea),
    "forest", "marsh" (the polygons less the sea), "lakes" (the Lakes polygons less the sea), "water" (the sea and the lakes; the rivers are
    drawn on the box's own grid, arda_rivers.py), "roads" (255 on the lines drawn)}, each an "L"
    picture `size` pixels square."""
    sea = dem.point(lambda v: 255 if v <= SEA_STEPS else 0)

    def polygons(layer_name):
        mask = Image.new("L", (size, size), 0)
        draw = ImageDraw.Draw(mask)
        for _, shape in layer(gis_root, layer_name):
            for part in shape:
                if len(part) > 2:
                    draw.polygon([pixel(x, y, size) for x, y in part], fill=255)
        return mask

    def lines(layer_name, width_of):
        mask = Image.new("L", (size, size), 0)
        draw = ImageDraw.Draw(mask)
        for row, shape in layer(gis_root, layer_name):
            width = width_of(row)
            if not width:
                continue
            for part in shape:
                draw.line([pixel(x, y, size) for x, y in part], fill=255, width=width)
        return mask

    lakes = polygons("Lakes")
    water = ImageChops.lighter(sea, lakes)
    return {"sea": sea, "forest": ImageChops.subtract(polygons("Forests"), sea), "marsh": ImageChops.subtract(polygons("Wetlands02"), sea),
            "lakes": ImageChops.subtract(lakes, sea), "water": ImageChops.lighter(water, sea),
            "roads": lines("Roads", road_width)}


def arda_pictures(dem, rasters, palette, size=4000):
    """The ground in the world's colours, `size` pixels square over the ME-DEM grid, from arda_dem()'s `dem` and rasterise()'s `rasters`:
    the heightmap's colour ramp, the marsh, forest and lakes laid on it, the roads drawn over them (the rivers are blended in on the box's grid, arda_rivers.py), a soft hill shade."""
    colour = lambda key: tuple(int(palette[key][i:i + 2], 16) for i in (0, 2, 4))
    stops = [(0, "sea_deep"), (12, "sea"), (15.5, "shore"), (16, "lowland"), (30, "FIELD"), (55, "upland"),
             (85, "high"), (125, "rock"), (160, "high_rock"), (190, "snow"), (255, "summit_snow")]
    ramp = []
    for value in range(256):
        for (a, ka), (b, kb) in zip(stops, stops[1:]):
            if a <= value <= b:
                t = (value - a) / (b - a) if b > a else 0.0
                ca, cb = colour(ka), colour(kb)
                ramp.append(tuple(int(ca[k] + (cb[k] - ca[k]) * t) for k in range(3)))
                break
    ground = Image.merge("RGB", [dem.point([ramp[v][k] for v in range(256)]) for k in range(3)])
    sea = rasters["sea"]

    def fill(mask_name, key, strength):
        nonlocal ground
        ground = Image.composite(Image.blend(ground, Image.new("RGB", (size, size), colour(key)), strength), ground, rasters[mask_name])

    fill("marsh", "marsh", 0.55)
    fill("forest", "forest_fill", 0.75)
    fill("lakes", "lake", 1.0)
    ground.paste(colour("road"), mask=rasters["roads"])
    # A soft hill shade, light from the north-west as on a relief map, so that hills do not read as
    # hollows: ground rising to the east or the south faces the light. The shader adds the broad
    # shape of the heights on top.
    height = dem.filter(ImageFilter.GaussianBlur(2.0)).convert("F")
    shift = lambda im, dx, dy: im.transform(im.size, Image.AFFINE, (1, 0, dx, 0, 1, dy), resample=Image.NEAREST)
    gx = ImageMath.lambda_eval(lambda a: a["e"] - a["w"], e=shift(height, 1, 0), w=shift(height, -1, 0))
    gy = ImageMath.lambda_eval(lambda a: a["s"] - a["n"], s=shift(height, 0, 1), n=shift(height, 0, -1))
    light = ImageMath.lambda_eval(lambda a: (a["x"] + a["y"]) * 6 + 215, x=gx, y=gy)
    light = ImageMath.lambda_eval(lambda a: a["convert"](a["min"](a["max"](a["v"], 0), 255), "L"), v=light)
    light = Image.composite(Image.new("L", (size, size), 215), light, sea)
    return ImageChops.multiply(ground, Image.merge("RGB", [light] * 3)).point(lambda v: min(255, int(v * 1.19)))


def arda_classes(rasters):
    """What the land is, on the ME-DEM grid: forest, marsh, water and roads, one mask each (rasterise()'s)."""
    return rasters["forest"], rasters["marsh"], rasters["water"], rasters["roads"]


def lift_of(steps, curve):
    """World units for ME-DEM steps above the sea, through bake.json's height curve [[steps, height], ...]."""
    if steps <= curve[0][0]:
        return float(curve[0][1])
    for (a, ha), (b, hb) in zip(curve, curve[1:]):
        if steps <= b:
            return ha + (hb - ha) * (steps - a) / (b - a)
    (a, ha), (b, hb) = curve[-2], curve[-1]
    return hb + (hb - ha) * (steps - b) / (b - a)


def heights_of(level, recipe):
    """World units at every texel of the heightmap `level` (to_mume()'s "F" picture of arda_dem()), as a float64 array of its rows: lift_of() of the
    steps over bake.json `heights.sea_value`, the same doubles as lift_of() texel by texel (the same operations in the same order)."""
    heights = recipe["heights"]
    curve = heights["height_curve"]
    steps = np.maximum(0.0, np.asarray(level, dtype=np.float64) - heights["sea_value"])
    out = np.empty(steps.shape, dtype=np.float64)
    below = steps <= curve[0][0]
    out[below] = float(curve[0][1])
    done = below.copy()
    for (a, ha), (b, hb) in zip(curve, curve[1:]):
        here = ~done & (steps <= b)
        out[here] = ha + (hb - ha) * (steps[here] - a) / (b - a)
        done |= here
    (a, ha), (b, hb) = curve[-2], curve[-1]
    rest = ~done
    out[rest] = hb + (hb - ha) * (steps[rest] - b) / (b - a)
    return out


def to_mume(picture, grid, box, per_room, resample, fill=0):
    """A picture on the ME-DEM grid bent into MMapper's cells: `per_room` texels to a cell, north up.
    Where the box reaches beyond the ME-DEM grid (in the west) it takes `fill`: the deep sea's."""
    size = picture.size[0]
    metres = DEM_EXTENT / size
    width = (box["east"] - box["west"] + 1) * per_room
    height = (box["north"] - box["south"] + 1) * per_room
    mesh = []
    step = WarpGrid.STEP
    left, top = box["west"] - 0.5, box["north"] + 0.5

    def source(x, y):
        east, north = grid(x, y)
        return ((east * 1000 - DEM_LEFT) / metres, (DEM_TOP - north * 1000) / metres)

    y = top
    while y > top - height / per_room:
        x = left
        while x < left + width / per_room:
            corners = source(x, y) + source(x, y - step) + source(x + step, y - step) + source(x + step, y)
            box_px = (int(round((x - left) * per_room)), int(round((top - y) * per_room)),
                      int(round((x + step - left) * per_room)), int(round((top - y + step) * per_room)))
            mesh.append((box_px, corners))
            x += step
        y -= step
    return picture.transform((width, height), Image.MESH, mesh, resample=resample, fillcolor=fill)


