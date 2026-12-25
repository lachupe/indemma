#!/usr/bin/env python3
import argparse
import dataclasses
import os
import re
import shutil
import subprocess
import sys
import time
from contextlib import closing

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake.far import far_levels, land_drawn  # noqa: E402
from bake.shared import world_io  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from land_drawn_probe import counts_of, far_key_near  # noqa: E402

BASE = (13, 4)
CHEAP = {"N3": 0.125, "N4": 0.125}


def say(text):
    print(text, flush=True)


def sharing():
    for command in (["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total", "--format=csv,noheader"],
                    ["nvidia-smi", "--query-compute-apps=pid,used_memory", "--format=csv,noheader"],
                    ["uptime"], ["bash", "-c", "ps -C Godot_v4.7.2-st -o pid=,etime= | wc -l"]):
        try:
            say("card: %s -> %s" % (command[0], subprocess.run(command, capture_output=True, text=True, timeout=20).stdout.strip().replace("\n", " | ")))
        except Exception as error:
            say("card: %s failed %r" % (command[0], error))


def choose(near):
    counts = {key: counts_of(near, key) for key in near.tiles}
    wild = min((k for k in counts if not any(counts[k].values())), key=lambda k: k, default=None)
    if wild is None:
        wild = min(counts, key=lambda k: sum(min(v, 1) for v in counts[k].values()) * 10**6 + counts[k]["road"] + counts[k]["water"] + counts[k]["cliff"])
    dry = [k for k in counts if not counts[k]["rooms"]]
    water = max(dry or list(counts), key=lambda k: counts[k]["water"])
    full = max((k for k in counts if k != BASE), key=lambda k: counts[k]["rooms"] * 10**6 + counts[k]["road"])
    for label, key in (("base", BASE), ("wild", wild), ("water", water), ("full", full)):
        say("tile %s %s %s" % (label, key, counts[key]))
    return {"base": BASE, "wild": wild, "water": water, "full": full}


def layers_of(data):
    drawn = land_drawn.unpack(data)
    return {"facts": drawn.facts.astype(int), "cliff": drawn.cliff.astype(int), "sheer": (np.zeros(drawn.facts.shape[:2], int) if drawn.sheer is None else drawn.sheer.astype(int)),
            "near": drawn.near.astype(int)}


def compare(held, pairs, out):
    from PIL import Image
    worst = (-1.0, None)
    for label, (cheap, fine) in pairs.items():
        a, b = layers_of(held[cheap]), layers_of(held[fine])
        for layer in ("facts", "cliff", "sheer", "near"):
            diff = np.abs(a[layer] - b[layer])
            diff = diff if diff.ndim == 2 else diff.max(-1)
            over1, over4 = float((diff > 1).mean()), float((diff > 4).mean())
            say("compare %s %s: share over 1 step %.5f, over 4 steps %.5f, max %d" % (label, layer, over1, over4, int(diff.max())))
            if layer in ("facts", "cliff", "sheer") and over4 > worst[0]:
                worst = (over4, (label, layer, cheap, fine))
    if worst[1] is None:
        return
    label, layer, cheap, fine = worst[1]
    a, b = layers_of(held[cheap]), layers_of(held[fine])
    diff = np.abs(a[layer] - b[layer])
    diff = diff if diff.ndim == 2 else diff.max(-1)
    size = 24
    h, w = (diff.shape[0] // size) * size, (diff.shape[1] // size) * size
    boxes = diff[:h, :w].reshape(h // size, size, w // size, size).mean(axis=(1, 3))
    by, bx = np.unravel_index(int(np.argmax(boxes)), boxes.shape)
    y0, x0 = int(min(max(by * size - 12, 0), diff.shape[0] - 48)), int(min(max(bx * size - 12, 0), diff.shape[1] - 48))
    say("sheet: tile %s layer %s crop at y %d x %d (48 x 48 units)" % (label, layer, y0, x0))

    def picture(array):
        array = array[..., :3] if array.ndim == 3 else np.repeat(array[..., None], 3, -1)
        return np.clip(array, 0, 255).astype(np.uint8)

    def tile_of(array, scale):
        crop = picture(array[y0:y0 + 48, x0:x0 + 48])
        return np.repeat(np.repeat(crop, scale, 0), scale, 1)

    rows = []
    for name in ("cliff", "facts", "sheer"):
        left, right = tile_of(a[name], 8), tile_of(b[name], 8)
        gap = np.clip(np.abs(left.astype(int) - right.astype(int)) * 8, 0, 255).astype(np.uint8)
        rows.append(np.concatenate([left, np.full((384, 8, 3), 255, np.uint8), right, np.full((384, 8, 3), 255, np.uint8), gap], 1))
    near = np.repeat(np.repeat(picture(b["near"][2 * y0:2 * y0 + 96, 2 * x0:2 * x0 + 96]), 4, 0), 4, 1)
    rows.append(np.concatenate([near, np.zeros((384, 3 * 384 + 16 - 384, 3), np.uint8)], 1))
    sheet = np.concatenate(rows, 0)
    os.makedirs(out, exist_ok=True)
    Image.fromarray(sheet).save(os.path.join(out, "sheet_cheap.jpg"), quality=92)
    say("sheet saved: columns 0.125 | 0.0625 | difference x8; rows cliff, facts (rgb), sheer, near tone")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="input_dir", required=True)
    parser.add_argument("--store", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--work", required=True)
    args = parser.parse_args()
    os.makedirs(args.work, exist_ok=True)
    copy = os.path.join(args.work, "pieces.sqlite")
    shutil.copyfile(args.store, copy)
    os.environ["MUME_BAKE_STORE"] = copy
    handed = far_levels.Handed(world_io.WorldFolder(args.input_dir))
    pieces = far_levels.Pieces(args.input_dir, None)
    reads = far_levels.reads_of(handed, pieces, far_levels.picture_sums())
    with closing(Store(copy, create=False)) as source:
        near = far_levels.near_of(handed, reads, source, say)
    picked = choose(near)
    far_key = far_key_near(far_levels.tiles_of(reads.land), far_levels.tile_place(BASE)[0])
    near.tiles = [BASE]
    near.minis = []
    held = {}
    usual = dict(land_drawn.NEAR_PASS_TEXELS)
    cheaper = dict(usual, **CHEAP)
    original_rows = far_levels.PlaceTiles.rows
    original_keep = far_levels.PlaceTiles.keep

    def synthetic(self, label, key, plan):
        corner, units = far_levels.tile_place(key)
        rooms = self.near.rooms(corner, units)
        land_drawn.NEAR_PASS_TEXELS = plan
        try:
            spec = dict(far_levels.place_spec("place", "place_" + label, corner, units, rooms), x=key[0], s=key[1], time_passes=True)
            size = far_levels.drawn_size(units, rooms)
            inner = far_levels.reduced(units, rooms)
        finally:
            land_drawn.NEAR_PASS_TEXELS = usual

        def laid(raw):
            land_drawn.NEAR_PASS_TEXELS = plan
            try:
                return inner(raw)
            finally:
                land_drawn.NEAR_PASS_TEXELS = usual

        return far_levels.Row(label, spec["name"], spec, size, lambda: self.near.given(corner, units), laid, lambda data: held.__setitem__(label, data))

    def rows(self):
        if type(self) is not far_levels.PlaceTiles:
            return original_rows(self)
        out = []
        land_drawn.NEAR_PASS_TEXELS = cheaper
        try:
            first = original_rows(self)
        finally:
            land_drawn.NEAR_PASS_TEXELS = usual
        for made in first:
            made.spec["time_passes"] = True
            plan_inner = made.made

            def laid(raw, inner=plan_inner):
                land_drawn.NEAR_PASS_TEXELS = cheaper
                try:
                    return inner(raw)
                finally:
                    land_drawn.NEAR_PASS_TEXELS = usual

            out.append(dataclasses.replace(made, made=laid))
        out.append(synthetic(self, "base_again_c", BASE, cheaper))
        for name in ("wild", "water", "full"):
            out.append(synthetic(self, name + "_c", picked[name], cheaper))
        for name in ("base", "wild", "water", "full"):
            out.append(synthetic(self, name + "_f", picked[name], usual))
        return out

    def keep(self, tile, data):
        held["base_c"] = data
        original_keep(self, tile, data)

    far_levels.PlaceTiles.rows = rows
    far_levels.PlaceTiles.keep = keep
    say("rows: base_c(first, builds shaders), base_again_c, wild_c, water_c, full_c, base_f, wild_f, water_f, full_f")
    sharing()
    started = time.monotonic()
    far_levels.draw_step(reads, [far_key], far_levels.GodotDraw(args.input_dir, pieces.files, say), os.path.join(args.work, "draw"), None, say, near=near)
    say("draw_step wall time %.1f s" % (time.monotonic() - started))
    sharing()
    for root, _, names in os.walk(os.path.join(args.work, "draw")):
        for item in names:
            if item == "godot.log":
                os.makedirs(args.out, exist_ok=True)
                shutil.copyfile(os.path.join(root, item), os.path.join(args.out, "godot.log"))
                for line in open(os.path.join(root, item), errors="replace"):
                    if re.search(r"far_tiles|SCRIPT ERROR|shader", line, re.I):
                        say(line.rstrip())
    for label, data in held.items():
        say("finished file %s: %d bytes" % (label, len(data)))
    pairs = {"base": ("base_c", "base_f"), "wild": ("wild_c", "wild_f"), "water": ("water_c", "water_f"), "full": ("full_c", "full_f")}
    try:
        compare(held, {k: v for k, v in pairs.items() if v[0] in held and v[1] in held}, args.out)
    except Exception as error:
        say("compare failed: %r" % (error,))


if __name__ == "__main__":
    try:
        main()
    finally:
        for left in sys.argv:
            if left.startswith("--work="):
                shutil.rmtree(left.split("=", 1)[1], ignore_errors=True)
