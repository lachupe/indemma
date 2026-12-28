#!/usr/bin/env python3
import itertools
import math
import os
import random
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared.paths import ROOT  # noqa: E402

FONTS = os.path.join(ROOT, "assets", "fonts")
HAND = os.path.join(FONTS, "Spectral-SemiBold.ttf")
HEADING = os.path.join(FONTS, "Spectral-Bold.ttf")
CAPTION = os.path.join(FONTS, "CormorantGaramond-Italic.ttf")
MONO = os.path.join(FONTS, "JetBrainsMono-Regular.ttf")
KEYS_PATH = os.path.join(ROOT, "data", "config", "system", "keys.txt")

K = 2
SW, SH = 1300, 648
DENSE = (15, 13, 11)
PAPER = (229, 212, 174)
INK = (52, 36, 24)
OCHRE = (226, 164, 52)
RED = (168, 62, 44)
MOSS = (104, 122, 78)
SKIN = (232, 190, 150)
TEAL = (70, 170, 170)
DARK = (24, 20, 18)
PALE = (214, 200, 170)
GOLD = (226, 190, 110)


def font(path, size):
    return ImageFont.truetype(path, int(round(size * K)))


def load_shipped_keys(path=KEYS_PATH):
    by_cmd = {}
    by_key = {}
    with open(path, encoding="utf-8") as handle:
        for raw in handle:
            line = raw.strip()
            if not line.startswith("#bind "):
                continue
            body = line[6:]
            if "=" not in body:
                continue
            lhs, cmd = body.split("=", 1)
            lhs = lhs.strip()
            cmd = cmd.strip()
            key_spec = lhs.split(":", 1)[1] if ":" in lhs else lhs
            by_key[key_spec] = cmd
            by_cmd.setdefault(cmd, []).append(key_spec)
    return by_key, by_cmd


def display_key(key_spec):
    if key_spec == "Physical QuoteLeft":
        return "key left of 1"
    if key_spec == "Escape":
        return "Esc"
    return key_spec


def key_for_command(by_cmd, predicate, fallback, prefer_keypad=False):
    matches = []
    for cmd, keys in by_cmd.items():
        if predicate(cmd):
            matches.extend(keys)
    if not matches:
        return fallback
    if prefer_keypad:
        for key_spec in matches:
            if key_spec.startswith("Keypad "):
                return display_key(key_spec)
    else:
        for key_spec in matches:
            if not key_spec.startswith("Keypad "):
                return display_key(key_spec)
    return display_key(matches[0])


def split_combo(key_label):
    if key_label == "key left of 1":
        return ["~ / `"]
    if key_label.startswith("Keypad "):
        return [key_label]
    return [part.strip() for part in re.split(r"\+", key_label) if part.strip()]


def snoise(w, h, cell, seed):
    rng = np.random.default_rng(seed)
    small = rng.uniform(0, 255, (h // cell + 3, w // cell + 3)).astype(np.uint8)
    big = Image.fromarray(small).resize((w, h), Image.BICUBIC)
    return np.asarray(big).astype(np.float32) / 127.5 - 1.0


def smooth(pts, closed=False, step=6):
    p = list(pts)
    p = ([p[-1]] + p + [p[0], p[1]]) if closed else ([p[0]] + p + [p[-1]])
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        n = max(2, int(math.hypot(p2[0] - p1[0], p2[1] - p1[1]) / step))
        for j in range(n):
            t = j / n
            out.append(
                tuple(
                    0.5
                    * (
                        (2 * p1[k])
                        + (-p0[k] + p2[k]) * t
                        + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t
                        + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t**3
                    )
                    for k in (0, 1)
                )
            )
    out.append(p[-2] if not closed else out[0])
    return out


def wobble(pts, amp, seed):
    rnd = random.Random(seed)
    out, dx, dy = [], 0.0, 0.0
    for x, y in pts:
        dx = dx * 0.82 + rnd.uniform(-amp, amp) * 0.35
        dy = dy * 0.82 + rnd.uniform(-amp, amp) * 0.35
        out.append((x + dx, y + dy))
    return out


def densify(pts, step=5):
    out = []
    for (ax, ay), (bx, by) in itertools.pairwise(pts):
        n = max(1, int(math.hypot(bx - ax, by - ay) / step))
        out += [(ax + (bx - ax) * i / n, ay + (by - ay) * i / n) for i in range(n)]
    return out + [pts[-1]]


class Cv:
    def __init__(self, w, h, bg=(0, 0, 0, 0)):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * K, h * K), bg)
        self.d = ImageDraw.Draw(self.im)

    def _k(self, pts):
        return [(x * K, y * K) for x, y in pts]

    def line(self, pts, width, fill):
        self.d.line(self._k(pts), fill=fill, width=max(1, int(round(width * K))), joint="curve")

    def ink(self, pts, width=2.2, fill=INK, amp=1.2, seed=0, closed=False):
        pts = densify(list(pts) + ([pts[0]] if closed else []), 5)
        self.line(wobble(pts, amp, seed), width, fill)

    def blob(self, pts, fill, outline=INK, width=2.2, seed=0, amp=0.9):
        curve = wobble(smooth(pts, closed=True, step=4), amp, seed)
        self.d.polygon(self._k(curve), fill=fill)
        if outline:
            self.line(curve + curve[:3], width, outline)

    def circle(self, cx, cy, rx, ry=None, **kw):
        ry = ry or rx
        pts = [(cx + rx * math.cos(a), cy + ry * math.sin(a)) for a in [i * math.tau / 10 for i in range(10)]]
        self.blob(pts, **kw)

    def rrect(self, box, r, fill=None, outline=INK, width=2.2, seed=0, amp=1.0):
        x0, y0, x1, y1 = box
        pts = []
        for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
            pts += [(cx + r * math.cos(math.radians(a0 + t)), cy + r * math.sin(math.radians(a0 + t))) for t in (0, 30, 60, 90)]
        pts = wobble(densify(pts + [pts[0]], 6), amp, seed)
        if fill:
            self.d.polygon(self._k(pts), fill=fill)
        if outline:
            self.line(pts + pts[:4], width, outline)

    def text(self, xy, words, path, size, fill, anchor="la", angle=0.0):
        f = font(path, size)
        box = self.d.textbbox((0, 0), words, font=f)
        tw, th = box[2] + 10 * K, box[3] + 10 * K
        layer = Image.new("RGBA", (int(max(1, tw)), int(max(1, th))), (0, 0, 0, 0))
        ImageDraw.Draw(layer).text((4 * K, 4 * K), words, font=f, fill=fill)
        if angle:
            layer = layer.rotate(angle, expand=True, resample=Image.BICUBIC)
        x, y = xy[0] * K, xy[1] * K
        if anchor[0] == "m":
            x -= layer.width / 2
        elif anchor[0] == "r":
            x -= layer.width
        if anchor[1] == "m":
            y -= layer.height / 2
        elif anchor[1] == "b":
            y -= layer.height
        self.im.alpha_composite(layer, (int(max(0, x)), int(max(0, y))))
        return (x / K, y / K, (x + layer.width) / K, (y + layer.height) / K)

    def paste(self, img, xy):
        self.im.alpha_composite(img, (int(xy[0] * K), int(xy[1] * K)))

    def done(self):
        return self.im.resize((self.w, self.h), Image.LANCZOS)


def paper_sheet(w, h, seed=1):
    w2, h2 = w * K, h * K
    base = np.ones((h2, w2, 3), np.float32) * (np.array(PAPER, np.float32) / 255.0)
    base *= 1.0 + 0.05 * snoise(w2, h2, 70 * K, seed)[..., None]
    base *= 1.0 + 0.03 * snoise(w2, h2, 2, seed + 1)[..., None]
    yy, xx = np.mgrid[0:h2, 0:w2]
    edge = np.minimum(np.minimum(xx, w2 - xx), np.minimum(yy, h2 - yy)).astype(np.float32)
    base *= (0.86 + 0.14 * np.clip(edge / (60 * K), 0, 1))[..., None]
    base *= np.array([1.0, 0.985, 0.95], np.float32)
    mask = Image.new("L", (w2, h2), 0)
    ImageDraw.Draw(mask).rectangle((5 * K, 5 * K, w2 - 5 * K, h2 - 5 * K), fill=255)
    m = np.asarray(mask.filter(ImageFilter.GaussianBlur(2 * K))).astype(np.float32) / 255.0
    m = np.clip((m + 0.30 * snoise(w2, h2, 6 * K, seed + 2) - 0.45) * 8.0, 0, 1)
    return Image.fromarray(np.dstack([np.clip(base, 0, 1) * 255.0, m * 255.0]).astype(np.uint8), "RGBA")


def blank(seed=1):
    s = Cv(SW, SH)
    s.paste(paper_sheet(SW, SH, seed), (0, 0))
    return s


def paint(src, w, h, seed=1, strength=0.6, lift=0.88):
    w2, h2 = int(w * K), int(h * K)
    im = src.convert("RGB").resize((w2, h2), Image.LANCZOS)
    soft = im.filter(ImageFilter.GaussianBlur(0.4 * K))
    a = np.asarray(soft).astype(np.float32) / 255.0
    a = a**lift
    paper = np.array(PAPER, np.float32) / 255.0
    a = a * (1 - 0.10 * strength) + paper * 0.10 * strength
    a *= 1.0 + 0.03 * snoise(w2, h2, 40, seed)[..., None]
    a = np.clip(a, 0, 1)
    mask = Image.new("L", (w2, h2), 0)
    ImageDraw.Draw(mask).rounded_rectangle((4 * K, 4 * K, w2 - 4 * K, h2 - 4 * K), 8 * K, fill=255)
    m = np.asarray(mask.filter(ImageFilter.GaussianBlur(2 * K))).astype(np.float32) / 255.0
    m = np.clip((m + 0.16 * snoise(w2, h2, 9 * K, seed + 4) - 0.38) * 7.0, 0, 1)
    return Image.fromarray(np.dstack([a * 255.0, m * 255.0]).astype(np.uint8), "RGBA")


def pin(s, path, crop, x, y, w, h, angle, caption, seed, true_colour=True):
    img = Image.open(path).convert("RGB")
    if crop:
        img = img.crop(crop)
    card = Cv(w + 24, h + (56 if caption else 24))
    card.rrect((2, 2, w + 22, h + (54 if caption else 22)), 4, fill=(244, 236, 214), outline=INK, width=2.0, seed=seed, amp=1.0)
    if true_colour:
        card.paste(img.resize((w * K, h * K), Image.LANCZOS).convert("RGBA"), (12, 12))
    else:
        card.paste(paint(img, w, h, seed, strength=0.7), (12, 12))
    card.rrect((12, 12, w + 12, h + 12), 5, outline=INK, width=2.0, seed=seed + 1, amp=0.9)
    if caption:
        card.text(((w + 24) / 2, h + 34), caption, CAPTION, 26, INK, "mm")
    rot = card.im.rotate(angle, expand=True, resample=Image.BICUBIC)
    sh = Image.new("RGBA", rot.size, (40, 26, 14, 0))
    sh.putalpha(rot.getchannel("A").point(lambda v: int(v * 0.35)))
    s.im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(5 * K)), (int(x * K + 4 * K), int(y * K + 7 * K)))
    s.im.alpha_composite(rot, (int(x * K), int(y * K)))
    s.circle(x + (w + 24) / 2 + 6, y + 14, 8, fill=RED, width=1.8, seed=seed)
    return (x, y, x + w + 24, y + h + (56 if caption else 24))


def bezier(a, b, bend, n=36):
    ax, ay = a
    bx, by = b
    nx, ny = -(by - ay), bx - ax
    length = math.hypot(nx, ny) or 1.0
    cx, cy = (ax + bx) / 2 + nx / length * bend, (ay + by) / 2 + ny / length * bend
    return [
        ((1 - t) ** 2 * ax + 2 * (1 - t) * t * cx + t * t * bx, (1 - t) ** 2 * ay + 2 * (1 - t) * t * cy + t * t * by)
        for t in [i / n for i in range(n + 1)]
    ]


def arrow(c, a, b, bend=36, seed=1, colour=OCHRE, width=4.5):
    pts = wobble(bezier(a, b, bend), 1.5, seed)
    (x1, y1), (x2, y2) = pts[-5], pts[-1]
    ang = math.atan2(y2 - y1, x2 - x1)
    rnd = random.Random(seed)
    heads = []
    for side in (-1, 1):
        spread = 0.48 + rnd.uniform(-0.07, 0.08)
        size = 22 + rnd.uniform(-2, 3)
        heads.append([(x2 - math.cos(ang + side * spread) * size, y2 - math.sin(ang + side * spread) * size), (x2, y2)])
    for wd, col in ((width + 4, INK), (width, colour)):
        c.line(pts, wd, col)
        for hd in heads:
            c.line(hd, wd, col)


def note(c, xy, words, size=25, angle=-2.0, fill=INK, anchor="la", path=HAND):
    lines = words.split("\n")
    x, y = xy
    box = None
    for i, ln in enumerate(lines):
        b = c.text((x + i * math.sin(math.radians(angle)) * size * 1.15, y + i * size * 1.22), ln, path, size, fill, anchor, angle)
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    return box


def keycap(c, x, y, word, size=54, seed=0, lit=False, fsize=None):
    rnd = random.Random(seed * 7 + 3)
    x += rnd.uniform(-1.5, 1.5)
    y += rnd.uniform(-1.5, 1.5)
    w = size if len(word) <= 2 else max(size * 1.5, len(word) * (fsize or size * 0.42) * 0.78 + 22)
    top = (222, 178, 118) if not lit else (240, 204, 120)
    c.rrect((x + 1, y + 7, x + w + 1, y + size + 9), 9, fill=(120, 84, 50), outline=INK, seed=seed)
    c.rrect((x, y, x + w, y + size), 9, fill=top, outline=INK, seed=seed + 1)
    for i in range(3):
        gy = y + size * (0.25 + 0.25 * i) + rnd.uniform(-2, 2)
        c.ink([(x + 8, gy), (x + w * 0.5, gy + rnd.uniform(-2, 2)), (x + w - 8, gy + rnd.uniform(-2, 2))], 1.0, (170, 126, 78), 0.7, seed + i)
    c.text((x + w / 2, y + size / 2 - 2), word, HEADING, fsize or (size * 0.46 if len(word) <= 2 else size * 0.36), INK, "mm")
    return (x, y, x + w, y + size)


def key_combo(c, x, y, label, size=50, seed=0, lit=True, fsize=None):
    parts = split_combo(label)
    cur = x
    box = None
    for idx, part in enumerate(parts):
        b = keycap(c, cur, y, part, size=size, seed=seed + idx * 5, lit=lit and idx == len(parts) - 1, fsize=fsize)
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
        cur = b[2] + 8
    return box


def mouse(c, x, y, s=1.0, lit="left", seed=0):
    w, h = 62 * s, 96 * s
    body = [
        (x, y + h * 0.35), (x + w * 0.1, y + h * 0.06), (x + w * 0.5, y), (x + w * 0.9, y + h * 0.06),
        (x + w, y + h * 0.35), (x + w * 0.95, y + h * 0.8), (x + w * 0.5, y + h), (x + w * 0.05, y + h * 0.8),
    ]
    c.blob(body, fill=(236, 226, 204), width=2.4, seed=seed)
    half = [(x + w * 0.5, y + 2), (x + w * 0.5, y + h * 0.42)]
    side = [(x + 3, y + h * 0.40), (x + w * 0.1, y + h * 0.08), (x + w * 0.48, y + 3), (x + w * 0.48, y + h * 0.42)]
    if lit == "right":
        side = [(x + w - px + x, py) for px, py in side]
    c.blob(side, fill=OCHRE if lit else None, width=1.8, seed=seed + 1, amp=0.4)
    c.ink(half, 2.0, INK, 0.5, seed)
    c.ink([(x + 2, y + h * 0.42), (x + w - 2, y + h * 0.42)], 2.0, INK, 0.6, seed + 2)
    tail = smooth([(x + w * 0.5, y), (x + w * 0.4, y - 22 * s), (x + w * 0.7, y - 38 * s), (x + w * 0.55, y - 58 * s)])
    c.line(wobble(tail, 0.8, seed), 2.4, INK)


def terminal(s, x, y, w=200, h=140, seed=1, lines=("> look", "Old East Road", "> n")):
    s.rrect((x, y, x + w, y + h), 12, fill=(206, 196, 170), seed=seed)
    s.rrect((x + 14, y + 12, x + w - 14, y + h - 28), 8, fill=(34, 40, 30), seed=seed + 1)
    for i, ln in enumerate(lines):
        s.text((x + 24, y + 24 + i * 24), ln, MONO, 15, (150, 220, 140))
    s.rrect((x + w * 0.3, y + h, x + w * 0.7, y + h + 16), 4, fill=(176, 164, 136), seed=seed + 2)


def slots(s, bx, by, lit=()):
    s.rrect((bx - 10, by - 8, bx + 12 * 48 + 2, by + 52), 6, fill=(60, 50, 42), seed=5)
    for i in range(12):
        s.rrect((bx + i * 48, by, bx + 42 + i * 48, by + 44), 4, fill=GOLD if i in lit else (36, 30, 26), seed=6 + i)


def mascot(c, cx, fy, s=1.0, pose="wave", seed=0, cloak=(104, 118, 134)):
    def p(x, y):
        return (cx + x * s, fy + y * s)

    def arm(pts):
        q = [p(*pt) for pt in pts]
        c.line(q, 7.5 * s, INK)
        c.line(q, 4.6 * s, cloak)
        c.circle(q[-1][0], q[-1][1], 4.4 * s, fill=SKIN, width=1.5 * s, seed=seed + 9)
        return q[-1]

    w = max(1.6, 2.1 * s)
    leather = (132, 86, 48)
    dark_leather = (86, 54, 30)
    ringpts = [p(36 * math.cos(a), 3 + 9 * math.sin(a)) for a in [i * math.tau / 30 for i in range(31)]]
    c.line(wobble(ringpts, 0.5, seed), 2.2 * s, TEAL)
    staff_pts = [p(-36, -124), p(-36, -60), p(-32, 4)]
    c.line(wobble(smooth(staff_pts), 0.7, seed + 1), 7.0 * s, INK)
    c.line(wobble(smooth(staff_pts), 0.7, seed + 1), 3.8 * s, (148, 106, 62))
    lx, ly = -50, -102
    c.line([p(-36, -120), p(lx, -116), p(lx, ly - 10)], 2.2 * s, INK)
    c.circle(*p(lx, ly + 4), 16 * s, fill=(246, 214, 118, 95), outline=None, seed=seed + 2)
    c.rrect((p(lx - 8, ly - 8)[0], p(lx - 8, ly - 8)[1], p(lx + 8, ly + 14)[0], p(lx + 8, ly + 14)[1]), 3 * s, fill=(248, 216, 112), outline=INK, width=2.0 * s, seed=seed + 3)
    c.blob([p(lx - 10, ly - 8), p(lx, ly - 17), p(lx + 10, ly - 8)], fill=(96, 78, 56), width=1.8 * s, seed=seed + 4)
    for fx in (-11, 11):
        c.blob([p(fx - 7, 0), p(fx - 5, -16), p(fx + 6, -16), p(fx + 10, 2), p(fx - 6, 4)], fill=dark_leather, width=w, seed=seed + 5)
    c.blob([p(-28, -8), p(-34, -46), p(-20, -82), p(0, -88), p(20, -82), p(34, -46), p(28, -8), p(0, -10)], fill=cloak, width=w, seed=seed + 6)
    c.line([p(-16, -40), p(16, -40)], 4.5 * s, leather)
    c.blob([p(14, -46), p(32, -46), p(34, -26), p(14, -24)], fill=leather, width=1.8 * s, seed=seed + 7)
    c.rrect((p(20, -54)[0], p(20, -54)[1], p(28, -42)[0], p(28, -42)[1]), 2 * s, fill=(244, 232, 200), outline=INK, width=1.4 * s, seed=seed + 8)
    c.circle(*p(0, -96), 14 * s, fill=SKIN, width=w, seed=seed + 10)
    c.blob([p(-12, -92), p(-8, -74), p(0, -68), p(8, -74), p(12, -92), p(0, -86)], fill=(214, 212, 206), width=1.6 * s, seed=seed + 11)
    for ex in (-4.5, 4.5):
        c.circle(*p(ex, -98), 1.8 * s, fill=INK, outline=None)
    c.blob([p(-30, -104), p(0, -110), p(30, -104), p(16, -98), p(-16, -98)], fill=(86, 98, 114), width=w, seed=seed + 12)
    c.blob([p(-16, -104), p(-6, -134), p(14, -142), p(12, -120), p(16, -104)], fill=(96, 110, 128), width=w, seed=seed + 13)
    arm([(-20, -72), (-30, -58), (-34, -50)])
    if pose == "wave":
        hand = arm([(20, -72), (34, -82), (38, -104)])
        for rad in (10, 16):
            c.line([(hand[0] + rad * s * math.cos(a), hand[1] + rad * s * math.sin(a)) for a in (-0.9, -0.5, -0.1)], 1.7 * s, INK)
    else:
        arm([(20, -72), (36, -76), (50, -82)])


def put_sheet(c, sheet, xy, angle):
    rot = sheet.im.rotate(angle, expand=True, resample=Image.BICUBIC)
    shadow = Image.new("RGBA", rot.size, (0, 0, 0, 0))
    shadow.putalpha(rot.getchannel("A").point(lambda v: int(v * 0.6)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(9 * K))
    x = int(xy[0] * K - (rot.width - sheet.im.width) / 2)
    y = int(xy[1] * K - (rot.height - sheet.im.height) / 2)
    c.im.alpha_composite(shadow, (x + 6 * K, y + 10 * K))
    c.im.alpha_composite(rot, (x, y))


def export_sheet(sheet, out_dir, name, angle=0.8):
    c = Cv(sheet.w + 40, sheet.h + 44, (*DENSE, 255))
    put_sheet(c, sheet, (20, 14), angle)
    out = c.done().convert("RGB")
    os.makedirs(out_dir, exist_ok=True)
    out.save(os.path.join(out_dir, name + ".png"))
    out.save(os.path.join(out_dir, name + ".webp"), quality=88, method=6)
    return os.path.join(out_dir, name + ".webp")
