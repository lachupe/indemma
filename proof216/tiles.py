import json, os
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
