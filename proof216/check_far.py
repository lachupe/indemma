import sys
import numpy as np
from gl import GL
import data, glsl
from data import cc, cf, fl, flf, land_table
from PIL import Image
where, out = sys.argv[1], sys.argv[2]
keys = [tuple(int(x) for x in a.split(",")) for a in sys.argv[3:]]
g = GL(where)
print(g.name)
w = data.World(g)
NAME = "src/shared/world/shaders/world_terrain_bake.gdshader"
p = glsl.program(g, NAME)
defaults = data.colours(glsl.flat(NAME))
levels, blobs = flf.read(data.D)
c = [data.far("cover_base"), np.frombuffer(data.raw("cover.bin"), np.uint8).reshape(data.HT, data.WD, 3, 4)[:, :, 1], data.far("cover_region")]
cover = np.frombuffer(data.raw("cover.bin"), np.uint8).reshape(data.HT, data.WD, 3, 4)
print("cover raster agrees with cover.bin", (cover[:, :, 0] == c[0]).all(-1).mean(), (cover[:, :, 2] == c[2]).all(-1).mean())
window = cf.Window(cover[:, :, 0], cover[:, :, 1], cover[:, :, 2], data.W, -data.N)
for key in keys:
    level = levels[key[0]]
    side, texel = level["tile"] + 2 * level["apron"], level["texel"]
    corner = [key[1] * texel * level["tile"] - texel * level["apron"], key[2] * texel * level["tile"] - texel * level["apron"]]
    field = np.frombuffer(fl.cover_pictures(window, key), np.uint8).reshape(5, side, side, 4)
    vals = dict(defaults, **w.vals)
    vals.update(land_table.FAR_SET, ring_half=1e7, field_first=(0, 0), field_held=1, field_pictures=5, field_unit=texel, field_corner=(corner[0] + texel / 2, corner[1] + texel / 2),
                spacing=texel, water_level_rect=(0, 0, 0, 0), water_detail=0, paint_on=0, paint_ways_on=0,
                ground_field=g.tex(field, near=True, mips=False, wrap="edge"), world_near=g.tex(np.zeros((1, 2, 2, 4), np.float32), mips=False),
                water_level_near=g.tex(np.zeros((2, 2, 4), np.float32), mips=False), world_paint=g.tex(np.zeros((2, 2, 4), np.uint8), mips=False))
    held = flf.passes_of(level, blobs[key])
    for k in range(3):
        ours = glsl.draw(g, p, dict(vals, bake_pass=k), (corner[0], corner[1], texel * side), side, step=texel)[0]
        theirs = flf.mips_in(level, held[k])[0].astype(float)
        ours = np.clip(ours, 0, 1) * 255
        d = np.abs(ours - theirs)
        print(key, "pass", k, "mean diff", d.mean((0, 1)).round(2), "bias", (ours - theirs).mean((0, 1)).round(2), "p99", np.percentile(d, 99, axis=(0, 1)).round(1), "over 12", (d > 12).mean((0, 1)).round(4), flush=True)
        Image.fromarray(np.concatenate([theirs[..., :3], ours[..., :3], np.clip(128 + 8 * (ours - theirs)[..., :3], 0, 255)], 1).round().astype(np.uint8)).save("%s/far_%d_%d_%d_%d.png" % (out, *key, k))
