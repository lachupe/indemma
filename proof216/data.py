import json, os, re, struct, sys, zlib
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import cover_codecs as cc, game_file, surface_rank, world_io
from bake.surface import cover_field as cf, land_table
from bake.far import far_levels as fl, far_levels_file as flf
Image.MAX_IMAGE_PIXELS = None
DATA = os.path.join(os.environ.get("PROOF_DATA", ROOT))
D = os.path.join(DATA, "data", "world")
IN = os.path.join(ROOT, "proof216", "inputs")
META = json.load(open(os.path.join(D, "world.json")))
W, N = META["box"]["west"], META["box"]["north"]
WD, HT = META["box"]["east"] - W + 1, N - META["box"]["south"] + 1
raw = lambda f: zlib.decompress(open(os.path.join(D, f), "rb").read())
one = lambda a: np.ascontiguousarray(np.repeat(np.asarray(a, np.float32)[..., None], 4, -1))
linear = lambda c: np.where(np.asarray(c, float) <= 0.04045, np.asarray(c, float) / 12.92, ((np.asarray(c, float) + 0.055) / 1.055) ** 2.4)
REND = np.load(os.path.join(IN, "far_rasters.npz"))
far = lambda k: REND[k].reshape(HT, WD, 4)


def mips(noise):
    size, at, out = 256, 0, []
    while size:
        out.append(noise[at:at + size * size * 4].reshape(size, size, 4))
        at += size * size * 4
        size //= 2
    return out


class World:
    def __init__(self, g):
        self.g = g
        self.li = game_file.read_file(os.path.join(D, "land_inputs.bin"))
        self.fine = world_io.read_fine_grid(D, META)
        self.cuts = np.frombuffer(raw("cuts.bin"), np.uint8).reshape(self.fine.shape)
        self.paint = [np.frombuffer(raw(f), np.uint8).reshape(1952, 4640, 4) for f in ("paint.bin", "paint_ways.bin")]
        self.field = open(os.path.join(D, "ground_field.bin"), "rb").read()
        self.level = self.levels()
        chain = mips(np.fromfile(os.path.join(IN, "noise.bin"), np.uint8))
        self.noise = chain[0] / 255.0
        cell = lambda k: np.frombuffer(bytes(self.li[k]), np.uint8).reshape(HT, WD, -1)
        own = np.unpackbits(np.frombuffer(raw("surface_mask.bin"), np.uint8), bitorder="little")[:WD * HT].reshape(HT, WD)
        self.country, self.owned = cell("country")[..., 0], own
        rgba = lambda a: np.repeat(a[..., None], 4, -1).astype(np.uint8)
        land = np.stack([rgba(self.country), rgba(own * 255), cell("rock")])
        faces = np.frombuffer(raw("faces.bin"), np.uint8).reshape(HT * 2, WD * 2, 2)
        flat = dict(wrap="edge", mips=False)
        tables = cc_tables()
        t = self.tex = dict(
            world_height=g.tex(one(world_io.read_coarse(D, META)), **flat),
            noise_map=g.tex(chain[0], chain=chain[1:]),
            world_land=g.tex(land, **flat),
            world_classes=g.tex(np.ascontiguousarray(world_io.read_raster(D, META["classes"], np.uint8, 4)), wrap="edge"),
            world_sea_mask=g.tex(rgba(np.frombuffer(raw("sea_mask.bin"), np.uint8).reshape(HT * 2, WD * 2)), wrap="edge"),
            world_faces=g.tex(np.dstack([faces, faces * 0]), near=True, **flat),
            room_fields=g.tex(np.ascontiguousarray(np.stack([far(k) for k in ("grounds", "roads", "offsets", "cover_base", "cover_region")])), near=True, **flat),
            room_mask=g.tex(np.zeros((HT * 2, WD * 2, 4), np.uint8), **flat),
            land_window=g.tex(np.zeros((1, 1, 4), np.uint8), near=True, **flat))
        t["sight_mask"], t["zone_map"], t["cover_land"] = t["room_mask"], t["land_window"], t["land_window"]
        albedo = np.asarray(Image.open(os.path.join(DATA, "assets/ground/ground_albedo_height.webp")).convert("RGBA"))
        normal = np.asarray(Image.open(os.path.join(DATA, "assets/ground/ground_normals.webp")).convert("RGBA"))
        rows, cols = albedo.shape[0] // 1024, albedo.shape[1] // 1024
        cut = lambda a: np.stack([a[(n // cols) * 1024:(n // cols + 1) * 1024, (n % cols) * 1024:(n % cols + 1) * 1024] for n in range(28)])
        alb = cut(albedo)
        off = max(abs(alb[n][..., :3].mean((0, 1)) / 255 - np.array(cc.LAYER_MEAN[n])).max() for n in range(28))
        print("ground sheet", rows, "rows", cols, "columns, mean off", round(off, 4))
        if off > 0.02:
            raise SystemExit("ground layers cut wrongly")
        t["gs_albedo_map"], t["gs_normal_map"] = g.tex(alb, aniso=4), g.tex(cut(normal), aniso=4)
        self.palette = {k: linear([float(x) for x in re.findall(r"[-\d.e]+", str(v))[:3]]) for k, v in self.li["palette"].items()}
        self.vals = dict(self.tex, **self.palette, cover_all_tables=tables[0], cover_held_tables=tables[1], world_box=(W, N, WD, HT), world_origin=(0, 0),
                         base=-surface_rank.LAND_UNDER,
                         country_on=1, region_rock_on=1, owned_on=1, rooms_drawn=1, sight_on=0, faces_on=1, mountain_surface_on=1, ground_surface_on=1, ground_fine_on=1,
                         world_on=1, world_focus=(0, 0), world_focus_height=0, world_ramp_near=0, world_ramp_far=0, ring_half=1e7, ring_centre=(0, 0), skirt_depth=0, coarse=1,
                         split_on=0, cutaway=0, orthographic=1, spacing=2.0, water_detail=1, land_clock=0, cover_strength=0, detail_box=(0, 0, 0, 0))

    def levels(self):
        doc = json.load(open(os.path.join(D, "water.json")))
        levels = {int(r.get("id", n)): float(r["level"]) for n, r in enumerate(doc["reaches"])}
        out = np.full(self.fine.shape, -10000.0, np.float32)
        for row, first, length, reach in world_io.read_runs(D):
            out[row, first:first + length] = levels[int(reach)]
        spec = META["surface"]["water_sheet"]
        data, n = raw(spec["file"]), spec["runs_count"]
        runs, at = np.frombuffer(data, "<i4", n * 4).reshape(-1, 4), n * 16
        heights = np.frombuffer(data, "<f2", offset=at)
        k = 0
        for row, first, length, _ in runs:
            part = heights[k:k + length]
            seen = np.isfinite(part) & (out[row, first:first + length] > -9999)
            out[row, first:first + length][seen] = part[seen]
            k += length
        return out

    def place(self, cx, cy):
        g, vals = self.g, {}
        i0, j0 = (cx - 48 - W) * 8, (N - cy - 48) * 8
        near = np.zeros((2, 768, 768), np.float32)
        near[0], near[1] = self.fine[j0:j0 + 768, i0:i0 + 768], self.cuts[j0:j0 + 768, i0:i0 + 768] / 255.0
        paint = []
        for pic, empty in zip(self.paint, ((0, 255, 0, 0), (255, 255, 0, 0))):
            box = np.empty((768, 768, 4), np.uint8)
            box[:] = empty
            r0, c0 = j0 - (N + 14) * 8, i0 - (28 - W) * 8
            ra, rb, ca, cb = max(r0, 0), min(r0 + 768, 1952), max(c0, 0), min(c0 + 768, 4640)
            if rb > ra and cb > ca:
                box[ra - r0:rb - r0, ca - c0:cb - c0] = pic[ra:rb, ca:cb]
            paint.append(box)
        self.paint_here = paint
        self.near_here = near
        flat = dict(wrap="edge", mips=False)
        count = struct.unpack_from(cf.HEAD, self.field, 0)[-1]
        ex, es = cx * 16 // 256 - 1, -cy * 16 // 256 - 1
        field, held = np.zeros((54, 256, 256, 4), np.uint8), 0
        for n in range(count):
            x, s, at, length = struct.unpack_from(cf.ENTRY, self.field, struct.calcsize(cf.HEAD) + n * struct.calcsize(cf.ENTRY))
            if 0 <= x - ex < 3 and 0 <= s - es < 3:
                k = (s % 3) * 3 + x % 3
                field[k * 6:k * 6 + 6] = np.frombuffer(zlib.decompress(self.field[at:at + length]), np.uint8).reshape(7, 256, 256, 4)[:6]
                held |= 1 << k
        lv = self.level[j0 + 160:j0 + 608, i0 + 160:i0 + 608]
        self.held = held
        return dict(world_origin=(cx, cy), spacing=2.0, near_cuts_on=1, near_rect=(cx - 48.5, cy + 48.5, 96, 1), field_fade=0, field_unit=1, field_corner=(-7.5, -7.5),
                    field_first=(ex, es), field_held=held, field_pictures=6, paint_on=1, paint_ways_on=1, water_level_rect=(cx - 48.5 + 20, cy + 48.5 - 20, 56, 1),
                    world_near=g.tex(one(near), **flat), world_paint=g.tex(np.concatenate(paint, 1), **flat), ground_field=g.tex(field, near=True, **flat),
                    water_level_near=g.tex(one(lv), near=True, **flat))


def cc_tables():
    text = open(os.path.join(IN, "told.txt")).read()
    held = [float(x) for x in re.search(r'"held": PackedFloat32Array\(([^)]*)\)', text)[1].split(",")]
    alls = [float(x) for x in re.search(r'"tables": PackedVector4Array\(([^)]*)\)', text)[1].split(",")]
    return alls, held


def colours(flat_text):
    out = {}
    for name, value in re.findall(r"uniform vec3 (\w+) : source_color = vec3\(([^)]*)\)", flat_text):
        out[name] = linear([float(x) for x in value.split(",")])
    return out
