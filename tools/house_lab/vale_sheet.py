from __future__ import annotations

import argparse
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SHEET, CELL, SUPER = 1024, 256, 4
PICTURE, NORMAL = "vale_green.png", "vale_green_normal.png"
CELLS = {"bark": (0, 0), "twig": (2, 0), "thorn": (0, 1), "thorn_b": (1, 1), "vine": (2, 1), "vine_b": (3, 1),
         "white": (0, 2), "yellow": (1, 2), "violet": (2, 2), "pink": (3, 2), "moss": (0, 3), "moss_b": (1, 3), "elm": (2, 3), "elm_b": (3, 3)}


def cell_uv(name, inset=0.004):
    c, r = CELLS[name]
    wide = 2 if name in ("bark", "twig") else 1
    return c / 4 + inset, r / 4 + inset, (c + wide) / 4 - inset, (r + 1) / 4 - inset


def noise(rng, wide, high, across, down):
    out, share, total = np.zeros((high, wide)), 1.0, 0.0
    for _ in range(4):
        grid = rng.random((max(down, 1), max(across, 1)))
        x, y = np.arange(wide) * grid.shape[1] / wide, np.arange(high) * grid.shape[0] / high
        i, j = x.astype(int), y.astype(int)
        s, t = x - i, (y - j)[:, None]
        s, t = s * s * (3 - 2 * s), t * t * (3 - 2 * t)
        a, b = grid[j % grid.shape[0]], grid[(j + 1) % grid.shape[0]]
        i2 = (i + 1) % grid.shape[1]
        out += share * ((a[:, i] * (1 - s) + a[:, i2] * s) * (1 - t) + (b[:, i] * (1 - s) + b[:, i2] * s) * t)
        total, share, across, down = total + share, share / 2, across * 2, down * 2
    return out / total


def rgb(colour):
    return tuple(int(round(max(0.0, min(1.0, c)) * 255)) for c in colour)


def tint(colour, share):
    return tuple(max(0.0, min(1.0, c * share)) for c in colour)


def blank():
    return Image.new("RGBA", (CELL * SUPER, CELL * SUPER), (0, 0, 0, 0))


def leaf_outline(length, width, tooth, rng, steps=22):
    left, right = [], []
    for i in range(steps + 1):
        t = i / steps
        half = width * math.sin(math.pi * t ** 0.78) ** 0.9 * (0.5 + 0.5 * (1 - t) ** 0.3)
        jag = 1.0 + tooth * (1 if i % 2 else -0.4) if 0 < i < steps else 1.0
        left.append((t * length, half * jag * rng.uniform(0.96, 1.04)))
        right.append((t * length, -half * jag * rng.uniform(0.96, 1.04) * 0.92))
    return left + right[::-1]


def place(points, at, angle):
    c, s = math.cos(angle), math.sin(angle)
    return [(at[0] + x * c - y * s, at[1] + x * s + y * c) for x, y in points]


def draw_leaf(draw, at, angle, length, width, colour, rng, tooth=0.0, veins=True, sheen=0.1):
    outline = leaf_outline(length, width, tooth, rng)
    draw.polygon(place(outline, at, angle), fill=rgb(colour) + (255,))
    inner = [(x * 0.9 + length * 0.04, y * 0.55) for x, y in outline]
    draw.polygon(place(inner, at, angle), fill=rgb(tint(colour, 1 + sheen)) + (255,))
    rib = place([(0.0, 0.0), (length * 0.96, 0.0)], at, angle)
    draw.line(rib, fill=rgb(tint(colour, 1.28)) + (255,), width=max(2, int(width * 0.09)))
    if veins:
        for k in range(1, 6):
            x = length * k / 6.4
            span = width * math.sin(math.pi * (x / length) ** 0.78) * 0.8
            for way in (1, -1):
                v = place([(x, 0.0), (x + span * 0.5, way * span)], at, angle)
                draw.line(v, fill=rgb(tint(colour, 1.12)) + (255,), width=max(1, int(width * 0.04)))


def cane(draw, points, width, colour, thorn=0.0, rng=None, dark=0.6):
    for (ax, ay), (bx, by) in zip(points, points[1:], strict=False):
        draw.line([(ax, ay), (bx, by)], fill=rgb(tint(colour, dark)) + (255,), width=int(width * 1.5))
    for (ax, ay), (bx, by) in zip(points, points[1:], strict=False):
        draw.line([(ax, ay), (bx, by)], fill=rgb(colour) + (255,), width=int(width))
        if thorn and rng is not None:
            dx, dy = bx - ax, by - ay
            n = math.hypot(dx, dy) or 1.0
            for way in (1, -1):
                if rng.random() < 0.8:
                    t = rng.uniform(0.1, 0.9)
                    px, py = ax + dx * t, ay + dy * t
                    nx, ny = -dy / n * way, dx / n * way
                    lean = rng.uniform(0.2, 0.6)
                    tip = (px + nx * thorn + dx / n * thorn * lean, py + ny * thorn + dy / n * thorn * lean)
                    draw.polygon([(px - dx / n * width * 0.7, py - dy / n * width * 0.7), (px + dx / n * width * 0.7, py + dy / n * width * 0.7), tip], fill=rgb(tint(colour, 0.55)) + (255,))


def bend(rng, start, aim, length, steps, wander):
    pts, angle = [start], aim
    for _ in range(steps):
        angle += rng.gauss(0.0, wander)
        pts.append((pts[-1][0] + math.cos(angle) * length / steps, pts[-1][1] + math.sin(angle) * length / steps))
    return pts, angle


def finish(image):
    small = image.resize((CELL, CELL), Image.LANCZOS)
    pixels = np.asarray(small, np.float32) / 255.0
    solid = pixels[..., 3] > 0.5
    plain = pixels[solid][:, :3].mean(0) if solid.any() else np.array((0.3, 0.3, 0.2))
    near = pixels[..., 3:] > 0.02
    pixels[..., :3] = np.where(near, pixels[..., :3], plain)
    return pixels


def spray_thorn(rng, number):
    image = blank()
    draw = ImageDraw.Draw(image)
    big = CELL * SUPER
    for stem in range(3 + number):
        start = (big * rng.uniform(0.3, 0.7), big * 0.97)
        pts, _ = bend(rng, start, -math.pi / 2 + rng.uniform(-0.7, 0.7), big * rng.uniform(0.55, 0.85), 14, 0.18)
        cane(draw, pts, big * 0.016, (0.27, 0.22, 0.16), big * 0.05, rng, 0.55)
        for i, (x, y) in enumerate(pts[2:], 2):
            if rng.random() < 0.55:
                nx, ny = pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]
                base = math.atan2(ny, nx)
                for way in (1, -1):
                    if rng.random() < 0.6:
                        tone = rng.choice(((0.16, 0.23, 0.1), (0.2, 0.27, 0.11), (0.14, 0.2, 0.1), (0.3, 0.27, 0.12)))
                        draw_leaf(draw, (x, y), base + way * rng.uniform(0.7, 1.4), big * rng.uniform(0.07, 0.1), big * rng.uniform(0.028, 0.04), tone, rng, 0.08, True, 0.12)
    return finish(image)


def spray_vine(rng, number):
    image = blank()
    draw = ImageDraw.Draw(image)
    big = CELL * SUPER
    for stem in range(2 + number):
        start = (big * rng.uniform(0.3, 0.7), big * 0.97)
        pts, _ = bend(rng, start, -math.pi / 2 + rng.uniform(-0.6, 0.6), big * rng.uniform(0.55, 0.85), 14, 0.2)
        cane(draw, pts, big * 0.008, (0.34, 0.31, 0.17), 0.0, None, 0.7)
        for i, (x, y) in enumerate(pts[1:], 1):
            nx, ny = pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]
            base = math.atan2(ny, nx)
            for way in (1, -1):
                if rng.random() < 0.72:
                    tone = rng.choice(((0.27, 0.38, 0.14), (0.32, 0.43, 0.16), (0.22, 0.33, 0.12), (0.4, 0.45, 0.17), (0.3, 0.38, 0.13)))
                    draw_leaf(draw, (x, y), base + way * rng.uniform(0.6, 1.3), big * rng.uniform(0.1, 0.15), big * rng.uniform(0.045, 0.07), tone, rng, 0.04, True, 0.1)
    return finish(image)


def head(draw, at, size, kind, rng):
    if kind == "white":
        for k in range(5):
            a = math.tau * k / 5 + rng.uniform(-0.1, 0.1)
            draw.polygon(place([(0, 0), (size * 0.5, -size * 0.38), (size, 0), (size * 0.5, size * 0.38)], at, a), fill=rgb((0.94, 0.92, 0.87)) + (255,))
            draw.line(place([(size * 0.1, 0), (size * 0.85, 0)], at, a), fill=rgb((0.85, 0.82, 0.74)) + (255,), width=max(1, int(size * 0.05)))
        draw.ellipse([at[0] - size * 0.2, at[1] - size * 0.2, at[0] + size * 0.2, at[1] + size * 0.2], fill=rgb((0.86, 0.66, 0.16)) + (255,))
    elif kind == "yellow":
        for k in range(5):
            a = math.tau * k / 5 + rng.uniform(-0.15, 0.15)
            draw.ellipse([at[0] + math.cos(a) * size * 0.45 - size * 0.4, at[1] + math.sin(a) * size * 0.45 - size * 0.4, at[0] + math.cos(a) * size * 0.45 + size * 0.4, at[1] + math.sin(a) * size * 0.45 + size * 0.4], fill=rgb((0.93, 0.74, 0.12)) + (255,))
        draw.ellipse([at[0] - size * 0.22, at[1] - size * 0.22, at[0] + size * 0.22, at[1] + size * 0.22], fill=rgb((0.62, 0.44, 0.08)) + (255,))
    elif kind == "violet":
        for k in range(5):
            a = math.tau * k / 5 + rng.uniform(-0.1, 0.1)
            draw.polygon(place([(0, 0), (size * 0.6, -size * 0.3), (size * 0.95, 0), (size * 0.6, size * 0.3)], at, a), fill=rgb((0.43, 0.32, 0.66)) + (255,))
        draw.ellipse([at[0] - size * 0.14, at[1] - size * 0.14, at[0] + size * 0.14, at[1] + size * 0.14], fill=rgb((0.93, 0.9, 0.7)) + (255,))
    else:
        for k in range(5):
            a = math.tau * k / 5 + rng.uniform(-0.1, 0.1)
            draw.ellipse([at[0] + math.cos(a) * size * 0.5 - size * 0.42, at[1] + math.sin(a) * size * 0.5 - size * 0.42, at[0] + math.cos(a) * size * 0.5 + size * 0.42, at[1] + math.sin(a) * size * 0.5 + size * 0.42], fill=rgb((0.8, 0.28, 0.36)) + (255,))
        draw.ellipse([at[0] - size * 0.18, at[1] - size * 0.18, at[0] + size * 0.18, at[1] + size * 0.18], fill=rgb((0.9, 0.78, 0.5)) + (255,))


def spray_flower(rng, kind):
    image = blank()
    draw = ImageDraw.Draw(image)
    big = CELL * SUPER
    for k in range(3):
        start = (big * (0.25 + 0.25 * k + rng.uniform(-0.05, 0.05)), big * 0.97)
        pts, _ = bend(rng, start, -math.pi / 2 + rng.uniform(-0.35, 0.35), big * rng.uniform(0.5, 0.78), 9, 0.1)
        cane(draw, pts, big * 0.01, (0.3, 0.4, 0.16), 0.0, None, 0.75)
        for i in (2, 4, 6):
            if i < len(pts):
                x, y = pts[i]
                a = math.atan2(pts[i][1] - pts[i - 1][1], pts[i][0] - pts[i - 1][0])
                for way in (1, -1):
                    draw_leaf(draw, (x, y), a + way * 1.0, big * 0.1, big * 0.03, (0.26, 0.37, 0.13), rng, 0.0, False, 0.1)
        if kind == "violet":
            for i in range(5, len(pts)):
                head(draw, pts[i], big * 0.05, kind, rng)
        else:
            head(draw, pts[-1], big * (0.09 if kind != "yellow" else 0.07), kind, rng)
            if k != 1 and len(pts) > 5:
                head(draw, pts[-3], big * 0.06, kind, rng)
    return finish(image)


def spray_moss(rng, number):
    wide = CELL * SUPER
    field = noise(rng, wide // 4, wide // 4, 7 + 3 * number, 7 + 3 * number)
    fine = noise(rng, wide // 4, wide // 4, 60, 60)
    y, x = np.mgrid[0:wide // 4, 0:wide // 4] / (wide / 4) * 2 - 1
    clump = np.clip(1.0 - (x * x + y * y) * 0.9, 0, 1) * (0.55 + field)
    alpha = np.clip((clump - 0.5) * 5, 0, 1)
    tone = 0.62 + 0.55 * fine + 0.25 * (field - 0.5)
    pixels = np.dstack([np.array((0.2, 0.31, 0.09)) * tone[..., None] * 1.2 + np.array((0.04, 0.05, 0.0)), alpha])
    out = np.asarray(Image.fromarray((np.clip(pixels, 0, 1) * 255).astype(np.uint8), "RGBA").resize((CELL, CELL), Image.LANCZOS), np.float32) / 255.0
    solid = out[..., 3] > 0.5
    plain = out[solid][:, :3].mean(0)
    out[..., :3] = np.where(out[..., 3:] > 0.02, out[..., :3], plain)
    return out


def spray_elm(rng, dense):
    image = blank()
    draw = ImageDraw.Draw(image)
    big = CELL * SUPER
    for stem in range(3 + 4 * dense):
        start = (big * rng.uniform(0.25, 0.75), big * 0.98)
        pts, _ = bend(rng, start, -math.pi / 2 + rng.uniform(-0.45, 0.45), big * rng.uniform(0.6, 0.85), 10, 0.07)
        cane(draw, pts, big * 0.009, (0.3, 0.25, 0.17), 0.0, None, 0.7)
        for i, (x, y) in enumerate(pts[1:], 1):
            a = math.atan2(pts[i][1] - pts[i - 1][1], pts[i][0] - pts[i - 1][0])
            for way in (1, -1):
                if rng.random() < 0.85:
                    tone = rng.choice(((0.2, 0.31, 0.09), (0.25, 0.36, 0.11), (0.3, 0.4, 0.12), (0.19, 0.28, 0.09), (0.35, 0.42, 0.14)))
                    draw_leaf(draw, (x, y), a + way * rng.uniform(0.7, 1.15), big * rng.uniform(0.12, 0.17), big * rng.uniform(0.05, 0.068), tone, rng, 0.06, True, 0.1)
    return finish(image)


def barky(rng, wide, high, base, ridges):
    long = noise(rng, wide, high, ridges, 3)
    fine = noise(rng, wide, high, ridges * 4, 14)
    crack = np.clip(np.abs(long - 0.5) * 2, 0, 1)
    tone = 0.5 + 0.75 * crack + 0.3 * (fine - 0.5)
    lichen = np.clip((noise(rng, wide, high, 6, 3) - 0.6) * 6, 0, 0.55)[..., None]
    moss = np.clip((noise(rng, wide, high, 4, 3) - 0.56) * 5, 0, 0.6)[..., None]
    colour = np.array(base) * tone[..., None]
    colour = colour * (1 - lichen) + np.array((0.5, 0.52, 0.4)) * tone[..., None] * lichen
    colour = colour * (1 - moss * 0.6) + np.array((0.18, 0.28, 0.1)) * tone[..., None] * moss * 0.6
    return np.clip(colour, 0, 1), tone


def place_cell(sheet, name, pixels):
    c, r = CELLS[name]
    sheet[r * CELL:(r + 1) * CELL, c * CELL:c * CELL + pixels.shape[1], :pixels.shape[2]] = pixels


def normals_of(sheet):
    alpha = sheet[..., 3]
    glow = sheet[..., :3] @ np.array((0.3, 0.55, 0.15))
    height = np.asarray(Image.fromarray(((0.7 * alpha + 0.5 * glow) * 255).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255.0
    across, down = np.gradient(height, axis=1) * 5.0, np.gradient(height, axis=0) * 5.0
    way = np.dstack([-across, down, np.ones_like(height)])
    way = way / np.linalg.norm(way, axis=2)[..., None] * 0.5 + 0.5
    out = np.ones(sheet.shape, np.float32)
    out[..., :3] = way
    return out


def sheet_arrays():
    sheet = np.zeros((SHEET, SHEET, 4), np.float32)
    sheet[..., 3] = 1.0
    sheet[..., :3] = (0.2, 0.28, 0.1)
    rng = np.random.default_rng(752)
    colour, _ = barky(rng, 512, 256, (0.5, 0.42, 0.33), 26)
    place_cell(sheet, "bark", np.dstack([colour, np.ones((256, 512))]))
    colour, _ = barky(rng, 512, 256, (0.5, 0.47, 0.28), 34)
    place_cell(sheet, "twig", np.dstack([colour, np.ones((256, 512))]))
    py = __import__("random")
    for i, name in enumerate(("thorn", "thorn_b")):
        place_cell(sheet, name, spray_thorn(py.Random("thorn%d" % i), i))
    for i, name in enumerate(("vine", "vine_b")):
        place_cell(sheet, name, spray_vine(py.Random("vine%d" % i), i))
    for kind in ("white", "yellow", "violet", "pink"):
        place_cell(sheet, kind, spray_flower(py.Random(kind), kind))
    for i, name in enumerate(("moss", "moss_b")):
        place_cell(sheet, name, spray_moss(np.random.default_rng(10 + i), i))
    for i, name in enumerate(("elm", "elm_b")):
        place_cell(sheet, name, spray_elm(py.Random("elm%d" % i), i))
    return sheet, normals_of(sheet)


def save(pixels, path):
    Image.fromarray((np.clip(pixels, 0, 1) * 255).round().astype(np.uint8), "RGBA").save(path)


def main():
    parser = argparse.ArgumentParser(description="Draws the picture and normal sheet of Ingrove's living wall and elm (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    sheet, normal = sheet_arrays()
    save(sheet, os.path.join(args.out, PICTURE))
    save(normal, os.path.join(args.out, NORMAL))


if __name__ == "__main__":
    main()
