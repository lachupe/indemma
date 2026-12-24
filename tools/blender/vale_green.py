import argparse
import math
import os
import random
import sys
import tempfile

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, ROOT)
from tools.blender.bree_line import barked, bent, bled, emitting, facing, save, shot, stage  # noqa: E402
from tools.house_lab.vale_parts import CELLS, MAT_HIGH, MAT_LONG, NORMAL, PICTURE, SHEET  # noqa: E402

THORN_LEAF = ((0.0, 0.02), (0.14, 0.2), (0.24, 0.18), (0.38, 0.29), (0.48, 0.24), (0.62, 0.24), (0.72, 0.15), (0.88, 0.09), (1.0, 0.0))
IVY_LEAF = ((0.0, 0.02), (0.03, 0.27), (0.16, 0.42), (0.3, 0.27), (0.44, 0.37), (0.56, 0.23), (0.78, 0.12), (1.0, 0.0))
PETAL = ((0.0, 0.05), (0.35, 0.24), (0.7, 0.36), (0.92, 0.24), (1.0, 0.0))
BLADE = ((0.0, 0.03), (0.3, 0.035), (0.6, 0.028), (0.85, 0.014), (1.0, 0.0))
TONES = {
    "thorn-0": (0.31, 0.39, 0.16), "thorn-1": (0.25, 0.34, 0.14), "thorn-2": (0.39, 0.44, 0.19), "thorn-3": (0.2, 0.29, 0.13), "thorn-dry": (0.47, 0.35, 0.19),
    "ivy-0": (0.31, 0.43, 0.17), "ivy-1": (0.36, 0.48, 0.19), "ivy-2": (0.26, 0.37, 0.15), "ivy-3": (0.44, 0.51, 0.22), "ivy-4": (0.22, 0.32, 0.14),
    "moss-0": (0.37, 0.44, 0.13), "moss-1": (0.3, 0.38, 0.11), "moss-2": (0.45, 0.5, 0.18),
    "cane": (0.42, 0.29, 0.21), "cane-old": (0.36, 0.3, 0.24), "spike": (0.82, 0.7, 0.52), "vine": (0.4, 0.34, 0.2), "stalk": (0.33, 0.42, 0.18),
    "white": (0.93, 0.91, 0.86), "yellow": (0.92, 0.75, 0.2), "violet": (0.5, 0.4, 0.72), "pink": (0.82, 0.42, 0.5), "eye": (0.86, 0.68, 0.2),
    "deep": (0.12, 0.125, 0.075),
}
ORDER = list(TONES)
THORNS, IVIES, MOSSES = ORDER[0:4], ORDER[5:10], ORDER[10:13]


class Growth:
    def __init__(self, name, wrap=0.0):
        self.rng, self.wrap = random.Random("vale-" + name), wrap
        self.verts, self.faces, self.looks = [], [], []

    def patch(self, rows, tone):
        shifts = (0.0,) if not self.wrap or tone == "deep" else tuple(s for s in (-self.wrap, 0.0, self.wrap) if any(abs(p[0] + s) < self.wrap / 2 + 0.05 for row in rows for p in row))
        for shift in shifts:
            start, wide = len(self.verts), len(rows[0])
            self.verts += [(float(p[0]) + shift, float(p[1]), float(p[2])) for row in rows for p in row]
            for i in range(len(rows) - 1):
                for k in range(wide - 1):
                    a = start + i * wide + k
                    self.faces.append((a, a + 1, a + wide + 1, a + wide))
                    self.looks.append(ORDER.index(tone))

    def leaf(self, at, turn, size, tone, shape, tilt=None, roll=None, cup=0.3):
        rng = self.rng
        tilt = rng.uniform(-0.1, 0.55) if tilt is None else tilt
        roll = rng.uniform(-0.5, 0.5) if roll is None else roll
        along = np.array((math.sin(turn) * math.cos(tilt), math.cos(turn) * math.cos(tilt), math.sin(tilt)))
        side = np.cross(along, (0.0, 0.0, 1.0))
        side /= np.linalg.norm(side)
        up = np.cross(side, along)
        side, up = side * math.cos(roll) + up * math.sin(roll), up * math.cos(roll) - side * math.sin(roll)
        base = np.asarray(at, float)
        rows = []
        for share, wide in shape:
            spine = base + along * size * share + up * size * 0.14 * math.sin(math.pi * share)
            lift = up * size * wide * cup
            rows.append((spine - side * size * wide + lift, spine, spine + side * size * wide + lift))
        self.patch(rows, tone)

    def tube(self, path, radii, tone, sides=6):
        rows = []
        path = [np.asarray(p, float) for p in path]
        for i, (at, reach) in enumerate(zip(path, radii, strict=True)):
            ahead = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            ahead = ahead / max(np.linalg.norm(ahead), 1e-9)
            east = np.cross(ahead, (0.0, 0.0, 1.0))
            east = east / max(np.linalg.norm(east), 1e-9)
            north = np.cross(east, ahead)
            rows.append([at + (east * math.cos(math.tau * k / sides) + north * math.sin(math.tau * k / sides)) * reach for k in range(sides + 1)])
        self.patch(rows, tone)

    def run(self, start, turn, long, steps, wander, rise=0.0):
        path, at = [np.asarray(start, float)], np.asarray(start, float)
        for i in range(steps):
            turn += self.rng.gauss(0.0, wander)
            at = at + np.array((math.sin(turn), math.cos(turn), rise * math.cos(i / steps * math.pi))) * long / steps
            path.append(at)
        return path

    def cane(self, start, turn, long, reach, spikes, spike, wander=0.14, tone="cane", rise=0.04):
        rng = self.rng
        path = self.run(start, turn, long, 12, wander, rise)
        self.tube(path, [reach * (1.0 - 0.6 * i / 12) for i in range(13)], tone)
        for _ in range(spikes):
            i = rng.randrange(1, 12)
            at = path[i] + (path[i + 1] - path[i]) * rng.random()
            ahead = (path[i + 1] - path[i]) / np.linalg.norm(path[i + 1] - path[i])
            across = np.cross(ahead, (0.0, 0.0, 1.0)) * rng.choice((-1, 1)) + np.array((0.0, 0.0, rng.uniform(-0.1, 0.7)))
            aim = across / np.linalg.norm(across) + ahead * rng.uniform(-0.1, 0.45)
            tip = at + aim * spike * rng.uniform(0.7, 1.25)
            self.tube([at, at + (tip - at) * 0.35, tip], (reach * 0.75, reach * 0.4, 0.0004), "spike", 5)
        return path

    def flower(self, at, size, kind, turn=None, tilt=0.12):
        turn = self.rng.uniform(0, math.tau) if turn is None else turn
        for k in range(5):
            self.leaf(at, turn + math.tau * k / 5, size, kind, PETAL, tilt, 0.0, 0.25)
        eye = np.asarray(at, float) + np.array((0.0, 0.0, size * 0.12))
        ring = [[eye + np.array((math.cos(a), math.sin(a), 0.0)) * size * reach + np.array((0.0, 0.0, lift * size)) for a in np.linspace(0.0, math.tau, 8)] for reach, lift in ((0.24, 0.0), (0.17, 0.12), (0.001, 0.16))]
        self.patch(ring, "eye")

    def grow(self):
        mesh = bpy.data.meshes.new("growth")
        mesh.from_pydata(self.verts, [], self.faces)
        for tone in ORDER:
            mesh.materials.append(emitting(tone, TONES[tone]))
        mesh.polygons.foreach_set("material_index", self.looks)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new("growth", mesh))


def drawn(folder, name, made, wide, high, across, clear):
    stage(wide, high, across, clear)
    made.grow()
    return shot(folder, name), facing(folder, name)


def ground(made):
    made.patch([[(-9.0, -3.0, -0.3), (9.0, -3.0, -0.3)], [(-9.0, 3.0, -0.3), (9.0, 3.0, -0.3)]], "deep")


def somewhere(rng):
    return rng.uniform(-MAT_LONG / 2, MAT_LONG / 2), rng.uniform(-MAT_HIGH / 2 - 0.08, MAT_HIGH / 2 + 0.08)


def thorn_mat():
    made = Growth("thorn-mat", MAT_LONG)
    rng = made.rng
    ground(made)
    for layer in range(5):
        deep = -0.24 + 0.055 * layer
        for _ in range(800):
            made.leaf((*somewhere(rng), deep + rng.uniform(-0.02, 0.02)), rng.uniform(0, math.tau), rng.uniform(0.055, 0.095), "thorn-dry" if rng.random() < 0.035 else rng.choices(THORNS, (4, 5, 2, 5))[0], THORN_LEAF)
        for _ in range(15):
            made.cane((*somewhere(rng), deep + 0.02), rng.uniform(0, math.tau), rng.uniform(0.9, 1.9), rng.uniform(0.007, 0.014), 13, 0.05, tone=rng.choice(("cane", "cane", "cane-old")))
    return made


def vine_mat():
    made = Growth("vine-mat", MAT_LONG)
    rng = made.rng
    ground(made)
    beds = [(*somewhere(rng), rng.uniform(0.1, 0.24)) for _ in range(17)]
    for layer in range(5):
        deep = -0.24 + 0.055 * layer
        for _ in range(9):
            path = made.run((*somewhere(rng), deep), rng.uniform(0, math.tau), rng.uniform(0.9, 2.0), 14, 0.22)
            made.tube(path, [rng.uniform(0.006, 0.012)] * 15, "vine")
        for _ in range(340):
            x, y = somewhere(rng)
            if layer > 1 and any(math.hypot(x - a, y - b) < r * 0.9 for a, b, r in beds):
                continue
            made.leaf((x, y, deep + rng.uniform(-0.02, 0.02)), math.pi + rng.gauss(0.0, 0.8), rng.uniform(0.085, 0.145), rng.choices(IVIES, (5, 4, 5, 2, 3))[0], IVY_LEAF)
    for a, b, r in beds:
        for _ in range(int(9000 * r * r)):
            way, reach = rng.uniform(0, math.tau), r * math.sqrt(rng.random()) * rng.uniform(0.75, 1.1)
            made.leaf((a + reach * math.cos(way), b + reach * math.sin(way) * 0.7, -0.12 + 0.08 * (1.0 - (reach / r) ** 2) + rng.uniform(-0.01, 0.01)), rng.uniform(0, math.tau), rng.uniform(0.018, 0.03), rng.choice(MOSSES), BLADE[:1] + PETAL[1:], rng.uniform(0.2, 1.0))
    for _ in range(46):
        made.flower((*somewhere(rng), 0.03), rng.uniform(0.022, 0.034), rng.choices(("white", "yellow", "violet", "pink"), (6, 3, 2, 2))[0])
    return made


def thorn_spray(number):
    made = Growth("thorn-spray-%d" % number)
    rng = made.rng
    for branch in range(8):
        lean = (branch - 3.5) * 0.23 + rng.uniform(-0.1, 0.1)
        path = made.cane((lean * 0.12, -0.49, 0.01 * branch), lean, rng.uniform(0.72, 0.95), 0.012, 13, 0.085, 0.09, "cane" if branch % 3 else "cane-old", 0.0)
        for i in range(2, 13):
            for hand in (-1, 1):
                if rng.random() < 0.8:
                    way = math.atan2(path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1])
                    made.leaf(path[i] + np.array((0.0, 0.0, 0.01)), way + hand * rng.uniform(0.5, 1.4), rng.uniform(0.075, 0.115), "thorn-dry" if rng.random() < 0.05 else rng.choices(THORNS, (5, 4, 3, 3))[0], THORN_LEAF)
    return made


def vine_spray(number):
    made = Growth("vine-spray-%d" % number)
    rng = made.rng
    for branch in range(7):
        lean = (branch - 3) * 0.24 + rng.uniform(-0.1, 0.1)
        path = made.run((lean * 0.12, -0.49, 0.01 * branch), lean, rng.uniform(0.7, 0.88), 9, 0.1)
        made.tube(path, [0.008 * (1.0 - 0.05 * i) for i in range(10)], "vine")
        for i in range(1, 10):
            way = math.atan2(path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1])
            for hand in (-1, 1):
                if rng.random() < 0.88:
                    made.leaf(path[i] + np.array((0.0, 0.0, 0.008 * i)), way + hand * rng.uniform(0.5, 1.2), rng.uniform(0.1, 0.16), rng.choices(IVIES, (5, 5, 3, 3, 2))[0], IVY_LEAF)
    return made


def blossom(kind):
    made = Growth("blossom-" + kind)
    rng = made.rng
    for branch in range(4):
        lean = (branch - 1.5) * 0.34 + rng.uniform(-0.08, 0.08)
        path = made.run((lean * 0.1, -0.49, 0.0), lean, rng.uniform(0.6, 0.86), 8, 0.1)
        made.tube(path, [0.008] * 9, "stalk")
        for i in range(1, 8):
            for hand in (-1, 1):
                made.leaf(path[i], lean + hand * rng.uniform(0.6, 1.2), rng.uniform(0.1, 0.15), rng.choices(IVIES, (5, 4, 4, 2, 2))[0], IVY_LEAF if kind != "violet" else THORN_LEAF)
        for i in (4, 6, 8):
            made.flower(path[i] + np.array((rng.uniform(-0.05, 0.05), rng.uniform(-0.03, 0.03), 0.09)), rng.uniform(0.062, 0.082) * (0.75 if kind in ("violet", "yellow") else 1.0), kind)
    return made


def moss_pad():
    made = Growth("moss-pad")
    rng = made.rng
    for _ in range(5200):
        way, reach = rng.uniform(0, math.tau), math.sqrt(rng.random())
        edge = 0.38 + 0.06 * math.sin(3 * way + 1.0) + 0.04 * math.sin(7 * way)
        made.leaf((edge * reach * math.cos(way), edge * reach * math.sin(way), 0.12 * (1.0 - reach * reach)), way + rng.gauss(0.0, 0.7), rng.uniform(0.035, 0.06), rng.choice(MOSSES), PETAL, rng.uniform(0.1, 1.0))
    return made


def tuft():
    made = Growth("tuft")
    rng = made.rng
    for _ in range(95):
        lean = rng.gauss(0.0, 0.42)
        made.leaf((lean * 0.32 + rng.uniform(-0.05, 0.05), -0.5, rng.uniform(-0.05, 0.05)), lean, rng.uniform(0.45, 0.95), rng.choice((*MOSSES, "ivy-1", "ivy-3", "thorn-2")), BLADE, rng.uniform(-0.1, 0.4), rng.uniform(-0.4, 0.4))
    return made


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description="Draws the thorns, vines, blossoms and moss of Ingrove's living wall, a colour and a normal picture (docs/current/house-parts.md); tools/house_lab/vale_parts.py models it")
    parser.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    sheet, ways = np.ones((SHEET, SHEET, 4)), np.ones((SHEET, SHEET, 4))
    ways[..., :3] = (0.5, 0.5, 1.0)
    sprays = {"thorn_a": lambda: thorn_spray(0), "thorn_b": lambda: thorn_spray(1), "vine_a": lambda: vine_spray(0), "vine_b": lambda: vine_spray(1), "moss": moss_pad, "tuft": tuft}
    sprays |= {kind: lambda kind=kind: blossom(kind) for kind in ("white", "yellow", "violet", "pink")}

    def put(name, look, way):
        x, y, wide, high = CELLS[name]
        rows = slice(SHEET - y - high, SHEET - y)
        sheet[rows, x:x + wide, :look.shape[2]] = look
        ways[rows, x:x + wide, :3] = way

    with tempfile.TemporaryDirectory() as folder:
        for name, make in (("thorn_mat", thorn_mat), ("vine_mat", vine_mat)):
            look, way = drawn(folder, name, make(), CELLS[name][2], CELLS[name][3], MAT_LONG, False)
            put(name, look[..., :3], way[..., :3])
        for name, make in sprays.items():
            look, way = drawn(folder, name, make(), CELLS[name][2], CELLS[name][3], 1.04, True)
            put(name, bled(look), np.where(look[..., 3:] > 0.5, way[..., :3], (0.5, 0.5, 1.0)))
    _, _, wide, high = CELLS["bark"]
    bark = np.clip(barked(np.random.default_rng(752))[:high, :wide] * 1.75, 0.0, 1.0)
    bark = np.repeat(np.repeat(bark, -(-high // bark.shape[0]), 0), -(-wide // bark.shape[1]), 1)[:high, :wide]
    put("bark", bark, bent(bark.mean(2), 5.0))
    save(sheet, os.path.join(args.out, PICTURE))
    save(ways, os.path.join(args.out, NORMAL), True)


if __name__ == "__main__":
    main()
