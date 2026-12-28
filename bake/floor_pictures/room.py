from __future__ import annotations

import os
import re

import numpy as np

from bake.floor_pictures import materials, noise_picture, picture
from bake.floor_pictures.renderer import Renderer
from bake.shared import common

GLSL = os.path.join("bake", "floor_pictures")
SHADERS = {"land": "land", "water": "water"}
NEUTRAL = 128
SUPERSAMPLE = 4
SIGMA = 0.45
SLOTS = 26
BED_SLOT = 25
AREA_TEXELS = 128
AREA_BOX = (-8, -8, 8, 8)


def which(p):
    return "water" if p["terrain_type"] >= 4 else "land"


def defaults_of(source):
    out = {}
    for kind, name, array, value in re.findall(r"^uniform (\w+) (\w+)(\[[^\]]*\])? ?(?:= ?([^;]*))?;", source, re.M):
        if "sampler" in kind or name.endswith("_"):
            continue
        width = {"float": 1, "int": 1, "bool": 1, "vec2": 2, "vec3": 3, "vec4": 4}[kind]
        count = int(re.search(r"\d+", array)[0]) if array else 1
        held = [0.0] * (width * count)
        if value and not array:
            numbers = [1.0 if a == "true" else 0.0 if a == "false" else float(a)
                       for a in re.findall(r"(?<![\w.])(true|false|-?\d+\.?\d*)(?![\w(])", re.sub(r"\b[iu]?vec\d", "", value.strip()))]
            held = numbers * width if len(numbers) == 1 else numbers
        out[name] = held
    return out


def smooth(m, k, n, sigma):
    out = np.zeros((n, m))
    for i in range(n):
        c = i * k
        r = min(c, m - 1 - c, int(np.ceil(3 * sigma * k)))
        x = np.arange(-r, r + 1)
        w = np.exp(-0.5 * (x / (sigma * k)) ** 2)
        out[i, c - r:c + r + 1] = w / w.sum()
    return out


def low(a, k, nz, nx, sigma):
    rows, cols = smooth((nz - 1) * k + 1, k, nz, sigma), smooth((nx - 1) * k + 1, k, nx, sigma)
    return np.einsum("ij,jkl,mk->iml", rows, a.astype(np.float64), cols, optimize=True)


class Pictures:
    def __init__(self, table=None):
        self.table = table if table is not None else materials.table()
        self.gl = None

    def start(self):
        if self.gl is not None:
            return self.gl
        gl = Renderer()
        self.programs, self.defaults = {}, {}
        for name in SHADERS:
            sources = []
            for ext in ("vert", "frag"):
                with open(os.path.join(common.PROJECT, GLSL, "%s.%s" % (name, ext)), encoding="utf-8") as handle:
                    sources.append(handle.read())
            self.programs[name] = gl.program(sources[0], sources[1], name)
            self.defaults[name] = {**defaults_of(sources[0]), **defaults_of(sources[1])}
        self.noise = gl.texture(noise_picture.picture())
        self.gl = gl
        return gl

    @property
    def mesa(self):
        return self.start().mesa

    def grounds(self, p):
        own = (p["terrain_type"], *np.round(materials.encode(p["ground_color"][:3]), 3))
        rects = p.get("rect_count", 0)
        by_rects = rects > 0
        g = np.zeros((SLOTS, 4))
        cells = np.array(p.get("cell_grounds", [0] * 36), float).reshape(-1, 4)[:9]
        g[:len(cells)] = cells
        found = np.array(p.get("rect_grounds", [0] * 4), float).reshape(-1, 4)[:16]
        g[9:9 + len(found)] = found
        if by_rects:
            g[:9] = 0
        else:
            g[9:25] = 0
        water = which(p) == "water"
        look = materials.Look(p)
        table = self.table
        own_colour = table.flat(table.own_name(look), own[1:4], look)
        bed_kind = materials.MARSH_KIND if own[0] == 5 else materials.BED_KIND
        ids = [(bed_kind, *np.round(own_colour, 3))] if water else [own if own[0] in (0, 1, 2, 3) else None]
        colours = [own_colour if ids[0] is not None else np.full(3, materials.NEUTRAL_FLAT)]
        slot = np.full(SLOTS, -99)
        flat = np.zeros((SLOTS, 3))
        for i, x in enumerate(g):
            if x[3] < 0.5:
                continue
            k = int(x[3] + 0.5) - 1
            if k in (4, 6, 7):
                continue
            srgb = np.round(materials.encode(x[:3]), 3)
            is_own = i == (9 if by_rects else 4) and own[0] < 4
            name = table.own_name(look) if is_own else table.ground_name(k, look)
            flat[i] = table.flat(name, srgb, look)
            if is_own:
                slot[i] = 0
                continue
            q = (k, *np.round(flat[i], 3)) if table.fixed(name, look) else (k, *srgb)
            if q not in ids:
                ids.append(q)
                colours.append(flat[i])
            slot[i] = ids.index(q)
        if water:
            flat[BED_SLOT] = own_colour
            slot[BED_SLOT] = 0
        return ids, slot, flat, colours

    def run(self, p, width, height, rect, mode, grounds, flat, styles, group=0, more=(0, 0), cut_mode=0):
        gl = self.start()
        name = which(p)
        program = self.programs[name]
        x0, z0, x1, z1 = rect
        ids, slot, fl = grounds[:3]
        values = {**self.defaults[name], **p, "mode_": mode, "cut_mode_": cut_mode, "group_": group, "third_": float(more[0]),
                  "fourth_": float(more[1]), "slot_of_": slot, "flat_ground_": fl, "flat_": flat, "style_c_": styles[0], "has_d_": styles[1],
                  "span_": [(x1 - x0) / 2, (z1 - z0) / 2], "centre_": [(x0 + x1) / 2, (z0 + z1) / 2], "sea_noise": self.noise}
        gl.set(program, values)
        return gl.draw(program, width, height)

    def slots(self, p):
        ids, slot, fl, colours = self.grounds(p)
        n = len(ids)
        area = np.zeros(max(n, 1))
        base = np.full((4, 3), 0.3)
        for i in range(min(n, 2)):
            base[i] = colours[i]
        deviation = float("inf") if ids[0] is None else 0.0
        for g in range((n + 3) // 4):
            a, b = self.run(p, AREA_TEXELS, AREA_TEXELS, AREA_BOX, 1, (ids, slot, fl, colours), base, (0, 0), g)[:2]
            m = a.reshape(-1, 4).mean(0)
            area[4 * g:4 * g + 4] += m[:len(area[4 * g:4 * g + 4])]
            if g == 0 and ids[0] is not None:
                share = a.reshape(-1, 4)[:, :2]
                other = (share[:, 1] / np.maximum(share.sum(1), 1e-3))[:, None]
                shown = (base[0] * (1 - other) + base[1] * other) * b.reshape(-1, 4)[:, :3]
                deviation = float(np.abs(shown - base[0]).max() * 255)
        order = list(np.argsort(-area, kind="stable"))
        if ids[0] is not None:
            order.remove(0)
            order = [0] + order
        else:
            order = [i for i in order if i != 0]
        new = np.full(SLOTS, -99)
        for i in range(SLOTS):
            if slot[i] >= 0:
                new[i] = order.index(slot[i]) if slot[i] in order else 99
        used = [(x, w) for x, w in zip(p.get("road_styles", [0] * 4), p.get("road_widths", [0] * 4), strict=False) if w > 0]
        styles = [x for x, w in used]
        partners = [x for x in p.get("road_partner_styles", [-1] * 4) if x >= 0]
        first = max(sorted(set(styles)), key=styles.count) if styles else None
        second = next((x for x in [*partners, *styles] if x != first), None) if styles else None
        grounds = [None if ids[i] is None else (int(ids[i][0]), *[float(x) for x in ids[i][1:]]) for i in order]
        free = 2 if first is None else 0
        more = (len(grounds) > 2 and free > 0, len(grounds) > 3 and free > 1)
        if which(p) == "water" and np.any(np.asarray(p.get("land_sides", [0])) != 0):
            more = (False, False)
        return {"ids": grounds, "colours": [colours[i] for i in order], "area": area[order], "slot": new, "flat": fl, "deviation": deviation, "C": first, "D": second, "more": more}

    def room(self, p, texels=128, quality=None):
        q = quality or self.slots(p)
        sx, sz = p.get("room_scale", [1, 1])

        def count(x):
            return int(min(max(round((texels - 1) * x) + 1, 32), 256))

        nx, nz = count(sx), count(sz)
        flat = np.full((4, 3), 0.3)
        look = materials.Look(p)
        for i, c in enumerate(q["ids"][:2]):
            if c is not None:
                flat[i] = q["colours"][i]
        flat[2] = self.table.flat_road(q["C"], look)
        flat[3] = self.table.flat_road(q["D"], look)
        k = SUPERSAMPLE
        mx, mz = (nx - 1) * k + 1, (nz - 1) * k + 1
        hx, hz = 8 + 8 / (mx - 1), 8 + 8 / (mz - 1)
        styles = (q["C"] if q["C"] is not None else -9, q["D"] is not None)
        grounds = (None, q["slot"], q["flat"])
        cuts = np.any(np.asarray(p.get("land_sides", [0])) != 0)
        a, b = self.run(p, mx, mz, (-hx, -hz, hx, hz), 0, grounds, flat, styles, 0, q["more"])
        land = None
        if cuts:
            land = self.run(p, mx, mz, (-hx, -hz, hx, hz), 0, grounds, flat, styles, 0, q["more"], cut_mode=1)[0][..., 3]
            if not np.any(land < 0.5):
                land = None
        a, b = a.copy(), b.copy()
        a[..., 2] *= a[..., 1]
        water = which(p) == "water"
        a[..., 3] = land if land is not None and not water else np.clip((a[..., 3] + 2) / 10, 0, 1)
        if land is not None and water:
            a[..., 2] = land
        w = low(a, k, nz, nx, SIGMA)
        if not (land is not None and water):
            w[..., 2] /= np.maximum(w[..., 1], 1e-3)
        f = low(b, k, nz, nx, SIGMA)
        where = (np.clip(w, 0, 1) * 255 + 0.5).astype(np.uint8)
        shade = (np.clip(np.concatenate([f[..., :3] * NEUTRAL, f[..., 3:] * 255], -1), 0, 255) + 0.5).astype(np.uint8)
        return where, shade, q, 0 if land is None else picture.LAND_B if water else picture.LAND_A
