import json, os, re
import numpy as np
from PIL import Image
import data, glsl
from data import cc
SIZE = 1024
ROAD = {"unknown": "packed_earth"}
FLOOR_FOR = {"paved": "field", "cobbles": "field", "flagstones": "street_flags", "broken": "street_flags", "setts": "setts", "dwarven_tiles": "flags", "gravel": "gravel", "stony": "stony"}
STONES = set(FLOOR_FOR)
LUMA = np.array([0.2126, 0.7152, 0.0722])
GREY = np.array([0.299, 0.587, 0.114])


def soft(a, units, period):
    n = a.shape[0]
    f = np.fft.fftfreq(n, period / n)
    s = np.sinc(f * units) ** 3
    k = s[:, None] * s[None, :]
    return np.stack([np.fft.ifft2(np.fft.fft2(a[..., c]) * k).real for c in range(a.shape[2])], -1)


def encoded(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - 0.055)


def layer_base(layer):
    mean = encoded(np.array(cc.LAYER_MEAN[layer]))
    grey = mean @ LUMA
    return grey + (mean - grey) * TABLE[layer][3]


TABLE = None


class Tiles:
    def __init__(self, g, w, tone_unit):
        global TABLE
        at = (922 + 24)
        flat = np.array(w.vals["cover_all_tables"])
        TABLE = flat[at:at + 28 * 6].reshape(28, 6)
        p = glsl.program(g, "ground_tile.gdshader")
        look, slope, self.names, self.rows, self.mean = [], [], [], [], []
        self.level = []

        def add(name, ratio, lean, height, period, lift=2.0):
            less = ratio.shape[0] // SIZE
            if less > 1:
                small = lambda a: a.reshape(SIZE, less, SIZE, less, -1).mean((1, 3))
                ratio, lean, height = small(ratio), small(lean), small(height)[..., 0]
            self.names.append(name)
            look.append(np.dstack([np.clip(ratio * 127.5, 0, 255), np.clip(height * 255, 0, 255)]).round().astype(np.uint8))
            slope.append(np.dstack([np.clip(lean / 6.4 * 255 + 127.5, 0, 255), ratio[..., 0] * 0]).round().astype(np.uint8)[..., [0, 1, 2, 2]])
            self.rows.append((len(look) - 1, 1 / period, lift, float(height.mean())))
            self.level.append(float(np.std(ratio @ LUMA)))

        def drawn(layer, scale, road, square, pixel, period, fine, broad):
            size = SIZE if pixel < 0.1 else max(64, int(round(period / pixel)))
            v = dict(w.vals, tile_layer=layer, tile_period=period, tile_scale=scale, tile_road=float(road), tile_square=float(square), fine_lattice=fine, broad_lattice=broad, tile_pixel=pixel)
            a, b = glsl.draw(g, p, v, (0.0, 0.0, 1.0), size, step=0.25, targets=2)
            return a[..., :3] * 4, b[..., :2], b[..., 2]

        def picture(layer, scale, road, square):
            if square:
                period = scale * 4
                return (*drawn(layer, scale, road, True, period / SIZE, period, (1, 0, 1), (1, 0, 1)), period)
            period = 5.5 * scale
            return (*drawn(layer, scale, road, False, period / SIZE, period, (19, 11, 22), (5, 3, 5)), period)
        for layer, name in enumerate(cc.LAYERS):
            ratio, lean, height, period = picture(layer, 3.2, False, False)
            coarse = drawn(layer, 3.2, False, False, 0.25, period, (19, 11, 22), (5, 3, 5))[0]
            low = soft(coarse, tone_unit, period)
            n = low.shape[0]
            j = (np.arange(SIZE) + 0.5) * n / SIZE - 0.5
            i0 = np.floor(j).astype(int)
            f = (j - i0)[:, None]
            up = lambda a: a[i0 % n] * (1 - f[..., None] if a.ndim > 2 else 1 - f) + a[(i0 + 1) % n] * (f[..., None] if a.ndim > 2 else f)
            big = up(low)
            big = up(big.transpose(1, 0, 2)).transpose(1, 0, 2)
            ratio = ratio / np.maximum(big, 0.05)
            ratio = ratio / ratio.mean((0, 1))
            add(name, ratio, lean, height, period)
        sheet = np.asarray(Image.open(os.path.join(data.DATA, "assets/floors/floor_albedo_height.webp")).convert("RGBA"))
        lean = np.asarray(Image.open(os.path.join(data.DATA, "assets/floors/floor_normals.webp")).convert("RGBA"))
        table = json.load(open(os.path.join(data.ROOT, "data/render/floor_tiles.json")))
        self.way = {}
        for s, surface in enumerate(cc.ROAD_SURFACES):
            row = cc.ROAD_ROWS[surface]
            name = "way:" + (FLOOR_FOR.get(surface) or "%s@%g" % (row[0], row[7 - 2] if False else flat[527 + s * 13 + 7]))
            if name not in self.names:
                if surface in FLOOR_FOR:
                    m = table["materials"][FLOOR_FOR[surface]] if FLOOR_FOR[surface] in table["materials"] else None
                    k = int(table["layers"][FLOOR_FOR[surface]]["layer"])
                    box = np.s_[(k // 2) * 1024:(k // 2 + 1) * 1024, (k % 2) * 1024:(k % 2 + 1) * 1024]
                    a, b = sheet[box] / 255.0, lean[box] / 255.0
                    base = np.array(m["base"]["colour"]) + 0.45 * np.array(m["base"]["ground"])
                    tint = np.array(m["tint"]["colour"]) + 0.45 * np.array(m["tint"]["ground"])
                    c = base * (1 - b[..., 2:3]) + tint * a[..., :3] * 2
                    add(name, c / c.mean((0, 1)), (b[..., :2] - 0.5) * 6.4, a[..., 3], float(table["layers"][FLOOR_FOR[surface]]["period"]))
                else:
                    layer = int(flat[527 + s * 13])
                    ratio, lean_, height, period = picture(layer, float(flat[527 + s * 13 + 7]), True, flat[527 + s * 13 + 12] > 0.5)
                    self.level_raw = ratio.mean((0, 1))
                    add(name, ratio / ratio.mean((0, 1)), lean_, height, period)
            self.way[s] = self.names.index(name)
        k = 12
        rock = np.asarray(Image.open(os.path.join(data.DATA, "assets/ground/ground_albedo_height.webp")).convert("RGBA"))[(k // 2) * 1024:(k // 2 + 1) * 1024, (k % 2) * 1024:(k % 2 + 1) * 1024] / 255.0
        grey = rock[..., :3] @ GREY
        t = np.clip((rock[..., 3] - 0.1) / 0.32, 0, 1)
        c = (grey[..., None] + (rock[..., :3] - grey[..., None]) * 0.18) * (1 - 0.25 * (1 - t * t * (3 - 2 * t)))[..., None]
        add("rock face", c / c.mean((0, 1)), np.zeros(c.shape[:2] + (2,)), rock[..., 3], 13.0)
        self.look, self.slope = np.stack(look), np.stack(slope)
        self.tex = g.tex(self.look, aniso=4)
        self.face_up = 1.0
        print(len(look), "material layers, contrast", {n: round(c, 3) for n, c in zip(self.names, self.level)})


STONE_KINDS = {"field": (7, 0.27, 32, 0.45), "street_broken": (8, 0.46 * 0.58, 36, 0.45), "street_flags": (8, 0.46 * 0.58, 36, 0.0), "setts": (2, 0.2, 36, 0.0),
               "flags": (1, 0.46, 18, 0.0), "gravel": (5, 0.085, 88, 0.45), "rocks": (6, 0.42, 20, 0.45)}
STONE_OF = {"paved": "field", "cobbles": "field", "broken": "street_broken", "flagstones": "street_flags", "setts": "setts", "dwarven_tiles": "flags", "gravel": "gravel", "stony": "rocks"}
STONE_WEARS = {"worn": (0.35, 0.12, 0.025), "ruined": (0.55, 0.3, 0.1)}


def stone_program(g):
    whole = glsl.flat("stone_tile.gdshader")
    text = re.sub(r"stones_noise\(xz / ([\d.]+)", r"stones_noise(xz / stone_fit(\1)", whole)
    text = text.replace("stones_noise(xz / 0.5)", "stones_noise(xz / stone_fit(0.5))")
    for a, b in (("ivec2 c = b + ivec2(i, j);", "ivec2 c = b + ivec2(i, j); c = ivec2(stone_wrap(c.x, cell), stone_wrap(c.y, cell));"),
                 ("vec2 grid = xz / (course * vec2(4.5, 1.0));", "vec2 grid = xz / (course * vec2(4.5, 1.0)); vec2 low = floor(grid);"),
                 ("vec4 corners = lattice_hash(ivec2(floor(grid)));", "ivec2 g0 = ivec2(low); ivec2 g1 = g0 + 1; g0 = ivec2(stone_wrap(g0.x, course * 4.5), stone_wrap(g0.y, course)); g1 = ivec2(stone_wrap(g1.x, course * 4.5), stone_wrap(g1.y, course)); vec4 corners = vec4(cell_hash(g0), cell_hash(ivec2(g1.x, g0.y)), cell_hash(ivec2(g0.x, g1.y)), cell_hash(g1));"),
                 ("float rh = cell_hash(ivec2(int(row), 7919));", "int lane = stone_wrap(int(row), size.y); float rh = cell_hash(ivec2(lane, 7919));"),
                 ("float along = xz.x + cell_hash(ivec2(int(row), 104729)) * len;", "len = stone_fit(len); float unit_len = len; float along = xz.x + cell_hash(ivec2(lane, 104729)) * len;")):
        assert text.count(a) == 1, (a, text.count(a))
        text = text.replace(a, b)
    start = text.index("ivec2 road_stone_cell(")
    end = text.index("return ivec2(int(col), int(row));", start)
    body = text[start:end]
    body = re.sub(r"road_joint_shift\(int\(col\)( \+ 1)?, int\(row\)\)", lambda m: "road_joint_shift(stone_wrap(int(col)%s, unit_len), lane)" % (m[1] or ""), body)
    text = text[:start] + body + "return ivec2(stone_wrap(int(col), unit_len), lane);" + text[end + len("return ivec2(int(col), int(row));"):]
    keep = glsl.flat
    glsl.flat = lambda *a, **b: text
    try:
        return glsl.program(g, "stone_tile")
    finally:
        glsl.flat = keep


class Stones:
    def __init__(self, g, w, lot=False):
        p = stone_program(g)
        self.chain, self.lean, self.period, self.kind = [], [], [], {}
        for name, (kind, unit, count, grain) in STONE_KINDS.items():
            for condition, wear in STONE_WEARS.items():
                if condition == "worn" and name in ("street_flags", "setts", "flags"):
                    wear = (0.27, 0.10, 0.016)
                self.kind[name, condition] = len(self.chain)
                period, levels, leans, size = unit * count, [], [], SIZE
                while size:
                    pixel = period / size * (0.84 if lot and name != "gravel" else 1.0)
                    v = dict(w.vals, stone_lot=float(lot), stone_period=period, stone_pixel=pixel * 1.4142, stone_kind=kind, stone_wear=(*wear, 0), stone_grain=grain)
                    a, b = glsl.draw(g, p, v, (0.0, 0.0, 1.0), size, step=0.25, targets=2)
                    levels.append(np.dstack([np.clip(a[..., :3] * 4 * 127.5, 0, 255), np.clip(b[..., 2] * 255, 0, 255)]).round().astype(np.uint8))
                    leans.append(np.dstack([np.clip(b[..., :2] / 6.4 * 255 + 127.5, 0, 255), b[..., :2] * 0]).round().astype(np.uint8))
                    size //= 2
                self.chain.append(levels)
                self.lean.append(leans)
                self.period.append(period)
        print("stone layers", {k: round(float(np.std(self.chain[i][0][..., :3] / 127.5 @ LUMA)), 3) for k, i in self.kind.items()}, "means at 1, 8, 16 texels",
              {k: [np.round(self.chain[i][m][..., :3].mean() / 127.5, 3) for m in (0, 3, 4)] for k, i in self.kind.items()}, flush=True)

    def into(self, g, tiles):
        first = tiles.look.shape[0]
        tiles.look = np.concatenate([tiles.look, np.stack([c[0] for c in self.chain])])
        g.free(tiles.tex)
        tiles.tex = g.tex(tiles.look, aniso=4)
        for i, levels in enumerate(self.chain):
            for k, b in enumerate(levels[1:]):
                g.level(tiles.tex, k + 1, first + i, b)
            tiles.names.append("stones %d" % i)
            tiles.rows.append((first + i, 1 / self.period[i], 2.0, 0.5))
        tiles.stone = {}
        for s, surface in enumerate(cc.ROAD_SURFACES):
            for c, condition in enumerate(cc.ROAD_CONDITIONS):
                kind = STONE_OF.get(surface)
                tiles.stone[s * 4 + c] = first + self.kind[kind, "worn" if condition in ("kept", "worn") else "ruined"] if kind else tiles.way[s]
        return tiles


class Kept:
    def __init__(self, g):
        import floor_tiles_p2 as made
        made.ROOT = data.DATA
        table = json.load(open(os.path.join(data.IN, "floor_tiles_p2.json")))
        sheet = np.asarray(Image.open(os.path.join(data.DATA, "assets/floors/floor_albedo_height.webp")).convert("RGBA"))
        bare = np.asarray(Image.open(os.path.join(data.DATA, "assets/floors/floor_normals.webp")).convert("RGBA"))
        cut = lambda a, k: a[(k // 2) * 1024:(k // 2 + 1) * 1024, (k % 2) * 1024:(k % 2 + 1) * 1024]
        photos = {20 + k: made.photo_layer(name)[0] for k, name in enumerate(made.PHOTOS)}
        look, self.names, self.rows, self.level = [], [], [], []

        def add(name, row, period):
            k = int(row["layer"])
            a = np.asarray(photos[k] if k in photos else cut(sheet, k))
            mean, base, tint = [np.array(row[key]) for key in ("mean", "base", "tint")]
            if base.any():
                c = (base * (1 - cut(bare, k)[..., 2:3] / 255.0) + tint * a[..., :3] / 127.5) / mean
                a, lift = np.dstack([np.clip(c * 127.5, 0, 255), a[..., 3]]).round().astype(np.uint8), 2.0
            else:
                whole = 2 * tint / mean
                lift = float(whole.mean())
                a = np.dstack([np.clip(a[..., :3] * whole / lift, 0, 255), a[..., 3]]).round().astype(np.uint8)
            self.names.append(name)
            look.append(a)
            self.rows.append((len(look) - 1, 1 / period, lift, float(a[..., 3].mean() / 255)))
            self.level.append(float(np.std(a[..., :3] / 255.0 * lift @ LUMA)))
        land = table["land"]
        for k in range(28):
            add(cc.LAYERS[k], land["grounds"][str(k)], land["grounds"][str(k)]["period"])
        for k in range(15):
            add("way:" + cc.ROAD_SURFACES[k], land["roads"][str(k)], land["roads"][str(k)]["period"])
        along, up = land["faces"]["0"]["period"]
        add("rock face", land["faces"]["0"], along)
        self.way = {k: 28 + k for k in range(15)}
        self.face_up = along / up
        self.look = np.stack(look)
        self.tex = g.tex(self.look, aniso=4)
        print(len(look), "kept layers, contrast", {n: round(c, 3) for n, c in zip(self.names, self.level)})
