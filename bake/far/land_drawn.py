from __future__ import annotations

import struct
from compression import zstd
from dataclasses import dataclass

import numpy as np

from bake.shared import cover_codecs as cc

STEP = "land_drawn"
MINI = "land_drawn.mini"
MINI_BOX = "land_drawn.mini_box"
KINDS = ("land_drawn.code", "land_drawn.ctx", "land_drawn.room", "land_drawn.tile", "land_drawn.tile_in",
         "land_drawn.mini.code", "land_drawn.mini_ctx", "land_drawn.mini_room", MINI, MINI_BOX, "land_drawn.mini_tile_in")
UNIT = 1.0
NEAR_TEXEL = 0.0625
COARSE_TEXEL = 0.25
TONE_UNIT = 0.5
MARK_UNIT = 2.0
MARK_TEXEL = 2
NEAR_PASS_TEXELS = {"N2": 0.0625, "N3": 0.0625, "N4": 0.0625}
MAGIC = b"LDRW\x02"
HEAD = struct.Struct("<5sBBBHH")
LEVEL = 9
WORD_NONE = 127
WORD_STEPS = 127.0
WORD_FLOOR = 128
WORD_PICTURES = 16
WORD_COVERED = -2
UNUSED = -1
MATERIAL_ROWS = 33
ROW_WAYS = 4
CROP_FIRST_ID = 28
TURNED_FIRST = 52
STRIPED = tuple(name for name in cc.CROP_KINDS if any(row["name"] == name and row["ridge"] > 0 for row in cc.CROP_ROW_ROWS))
CROP_IDS = tuple(tuple(CROP_FIRST_ID + crop if way == 0 or name not in STRIPED else TURNED_FIRST + (way - 1) * len(STRIPED) + STRIPED.index(name)
                       for way in range(ROW_WAYS)) for crop, name in enumerate(cc.CROP_KINDS))
MATERIALS = frozenset(range(MATERIAL_ROWS)) | frozenset(k for ids in CROP_IDS for k in ids)
SPOT_STEPS = 32
SPOT_KINDS = 24
SPOT_PICTURES = 6
OWNERS = 10
CLIFF_SPREAD = 6
CLIFF_FEW = 0.05
CLIFF_LEAST = 1e-3
CROWNS_LOW = 0.2
CROWNS_HIGH = 0.8
COLOUR, MEAN, OWNER, WORDS, CLIFF, SPOTS, RATIO = range(7)
PASS = {"tone": 0, "owner": 1, "word": 2, "facts": 3, "crag": 4, "told_a": 5, "told_b": 6, "kinds": 7, "shares": 8, "state": 9}
BARE = {"accents_off": 1.0, "crowns": "mean", "hollow": "mean"}
MAX_DRAWS = 18


@dataclass
class LandDrawn:
    ids: list
    shares: np.ndarray
    facts: np.ndarray
    near: np.ndarray
    far: np.ndarray
    cliff: np.ndarray
    near_bare: np.ndarray | None
    far_bare: np.ndarray | None
    owner: np.ndarray | None
    spots: dict
    told: np.ndarray
    marks_a: np.ndarray
    marks_b: np.ndarray
    stony: np.ndarray
    sheer: np.ndarray | None = None


def _to_linear():
    v = np.arange(256) / 255.0
    return np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)


LINEAR = _to_linear()


def to_srgb(v):
    return np.where(v <= 0.0031308, v * 12.92, 1.055 * np.power(np.maximum(v, 0.0), 1.0 / 2.4) - 0.055)


def to_byte(v):
    return np.clip(np.floor(v * 255.0 + 0.5), 0, 255).astype(np.uint8)


def boxed(values, size):
    h, w = values.shape[0] // size, values.shape[1] // size
    return values.reshape((h, size, w, size) + values.shape[2:]).mean(axis=(1, 3))


def draw_of(name, kind, texel, rooms=True, pixel=0.0, accents_off=0.0, accents_probe=0.0, crowns=0.0, hollow=-1.0):
    return {"name": name, "pass": PASS[kind], "texel": texel, "rooms": rooms, "pixel": pixel, "accents_off": accents_off,
            "accents_probe": accents_probe, "crowns": crowns, "hollow": hollow}


def draws(rooms):
    near, coarse = NEAR_TEXEL, COARSE_TEXEL
    out = [draw_of("N0", "owner" if rooms else "tone", near, **BARE)]
    if rooms:
        out.append(draw_of("N1", "tone", near, rooms=False, **BARE))
    out += [draw_of(name, kind, NEAR_PASS_TEXELS[name]) for name, kind in (("N2", "word"), ("N3", "facts"), ("N4", "crag"))]
    out.append(draw_of("C0", "tone", coarse, **BARE))
    if rooms:
        out.append(draw_of("C1", "tone", coarse, rooms=False, **BARE))
    out += [draw_of(name, kind, coarse, pixel=near) for name, kind in (("C2", "told_a"), ("C3", "told_b"), ("C4", "kinds"), ("C5", "shares"), ("C6", "state"))]
    out += [draw_of("C7", "tone", coarse, pixel=near, accents_off=1.0, crowns=CROWNS_LOW, hollow="mean"),
            draw_of("C8", "tone", coarse, pixel=near, accents_off=1.0, crowns=CROWNS_HIGH, hollow="mean"),
            draw_of("C9", "tone", coarse, pixel=near, accents_off=1.0, crowns="mean", hollow=0.0),
            draw_of("C10", "tone", coarse, pixel=near, accents_off=1.0, crowns="mean", hollow=1.0),
            draw_of("C11", "tone", coarse, pixel=near, accents_probe=1.0, crowns="mean", hollow="mean"),
            draw_of("C12", "tone", coarse, accents_probe=1.0, crowns="mean", hollow="mean")]
    return out


def reduce_of(name, mode, source, size, texels, units, **more):
    block = size / texels[source]
    if abs(block - round(block)) > 1e-9 or round(block) < 1:
        raise ValueError("land drawn: %s of %g units cannot be made of %s at %g units a texel" % (name, size, source, texels[source]))
    shape = (int(round(units[1] / size)), int(round(units[0] / size)))
    row = {"name": name, "mode": mode, "source": source, "block": int(round(block)), "shape": list(shape), "source_b": source, "reference": source,
           "state": source, "reference_block": 1, "ids": [UNUSED] * 4, "gains": [0.0] * 4, "use_state": False}
    row.update(more)
    return row


def reduces(units, rooms):
    texels = {row["name"]: row["texel"] for row in draws(rooms)}
    make = lambda name, mode, source, size, **more: reduce_of(name, mode, source, size, texels, units, **more)
    out = [make("near", COLOUR, "N0", TONE_UNIT)]
    if rooms:
        out += [make("owner", OWNER, "N0", UNIT), make("near_bare", COLOUR, "N1", TONE_UNIT)]
    out += [make("words%d" % k, WORDS, "N2", UNIT, ids=[4 * k + c for c in range(4)]) for k in range(WORD_PICTURES)]
    out += [make("covered", WORDS, "N2", UNIT, ids=[WORD_COVERED, UNUSED, UNUSED, UNUSED]), make("facts", MEAN, "N3", UNIT), make("cliff", CLIFF, "N4", UNIT),
            make("far", COLOUR, "C0", UNIT)]
    if rooms:
        out.append(make("far_bare", COLOUR, "C1", UNIT))
    out += [make("told_a", MEAN, "C2", MARK_UNIT), make("told_b", MEAN, "C3", MARK_UNIT), make("state", MEAN, "C6", MARK_UNIT)]
    out += [make("spots%d" % k, SPOTS, "C4", MARK_UNIT, source_b="C5", ids=[1 + 4 * k + c for c in range(4)]) for k in range(SPOT_PICTURES)]
    near_ref = dict(reference="N0", reference_block=int(round(COARSE_TEXEL / NEAR_TEXEL)))
    out += [make("crown", RATIO, "C8", MARK_UNIT, source_b="C7", gains=[1.0, -1.0, 0.0, 0.0], **near_ref),
            make("dip", RATIO, "C9", MARK_UNIT, source_b="C10", gains=[1.0, -1.0, 0.0, 0.0], **near_ref),
            make("reach_near", RATIO, "C11", MARK_UNIT, gains=[-2.0, 0.0, 2.0, 0.0], use_state=True, state="C6", **near_ref),
            make("reach_far", RATIO, "C12", MARK_UNIT, reference="C0", gains=[-2.0, 0.0, 2.0, 0.0], use_state=True, state="C6")]
    return out


def bytes_of(plan):
    return sum(4 * row["shape"][0] * row["shape"][1] for row in plan)


def split(raw, plan):
    held = np.frombuffer(raw, np.uint8)
    if held.size != bytes_of(plan):
        raise ValueError("land drawn: %d bytes are not the %d the reduced pictures make" % (held.size, bytes_of(plan)))
    out, at = {}, 0
    for row in plan:
        h, w = row["shape"]
        out[row["name"]] = held[at:at + 4 * h * w].reshape(h, w, 4)
        at += 4 * h * w
    return out


def word_shares(texels, ids, block):
    t = texels.astype(np.int64)
    first, second = t[..., 0] - WORD_FLOOR, t[..., 1] - WORD_FLOOR
    ratio = np.clip((t[..., 2] - WORD_FLOOR) / WORD_STEPS, 0.0, 1.0)
    own = np.where(second == WORD_NONE, 1.0, ratio)
    out = []
    for one in ids:
        if one == WORD_COVERED:
            share = (first != WORD_NONE).astype(np.float64)
        elif one < 0:
            share = np.zeros(first.shape)
        else:
            share = np.where(first == one, own, 0.0) + np.where((second == one) & (second != WORD_NONE), 1.0 - ratio, 0.0)
        out.append(boxed(share, block))
    return np.stack(out, -1)


def reduce_one(row, passes):
    source = passes[row["source"]]
    block, mode = row["block"], row["mode"]
    one = np.full(tuple(row["shape"]) + (4,), 255, np.uint8)
    if mode == COLOUR:
        one[..., :3] = to_byte(to_srgb(boxed(LINEAR[source[..., :3]], block)))
    elif mode == MEAN:
        one[...] = to_byte(boxed(source / 255.0, block))
    elif mode == OWNER:
        h, w = source.shape[0] // block, source.shape[1] // block
        cells = source[..., 3].reshape(h, block, w, block).transpose(0, 2, 1, 3).reshape(h, w, -1).astype(np.int64)
        counts = np.stack([(cells == k).sum(-1) for k in range(OWNERS)], -1)
        one[..., 0], one[..., 1], one[..., 2] = np.argmax(counts, -1), 0, 0
    elif mode == WORDS:
        one[...] = to_byte(word_shares(source, row["ids"], block))
    elif mode == CLIFF:
        weight = source[..., 3] / 255.0
        total = boxed(weight, block)
        wall = boxed(LINEAR[source[..., :3]] * weight[..., None], block)
        one[..., :3] = to_byte(to_srgb(wall / np.maximum(total, 1e-6)[..., None]))
        one[..., 3] = to_byte(total)
    elif mode == SPOTS:
        kinds = np.floor(source.astype(np.float64) / 255.0 * SPOT_STEPS + 0.5).astype(np.int64)
        told = passes[row["source_b"]] / 255.0
        shares = [boxed(np.where(kinds == one_id, told, 0.0).sum(-1), block) if one_id >= 0 else np.zeros(tuple(row["shape"])) for one_id in row["ids"]]
        one[...] = to_byte(np.stack(shares, -1))
    elif mode == RATIO:
        a, b = source[..., :3] / 255.0, passes[row["source_b"]][..., :3] / 255.0
        ref = passes[row["reference"]][..., :3] / 255.0
        n = row["reference_block"]
        ref = boxed(ref, n) if n > 1 else ref
        g = row["gains"]
        value = np.clip(((g[0] * a + g[1] * b + g[2] * ref) / np.maximum(ref, 1e-3)).mean(-1), 0.0, 1.0)
        if row["use_state"]:
            value = value * passes[row["state"]][..., 0] / 255.0
        one[..., 0], one[..., 1], one[..., 2] = to_byte(boxed(value, block)), 0, 0
    return one


def reduce_passes(passes, plan):
    return {row["name"]: reduce_one(row, passes) for row in plan}


def whole_sum(values, total):
    out = values.astype(np.int64)
    for _ in range(len(values)):
        left = total.astype(np.int64) - out.sum(0)
        if not left.any():
            break
        top = np.argmax(out, 0)[None]
        pick = np.take_along_axis(out, top, 0)
        np.put_along_axis(out, top, np.maximum(pick + left[None], 0), 0)
    return np.clip(out, 0, 255).astype(np.uint8)


def cliff_of(colour, weight, fallback):
    w = weight / 255.0
    wall = LINEAR[colour] * w[..., None]

    def spread(a):
        pad = np.pad(a, [(1, 1), (1, 1)] + [(0, 0)] * (a.ndim - 2))
        return sum(pad[i:i + a.shape[0], j:j + a.shape[1]] for i in range(3) for j in range(3))
    for _ in range(CLIFF_SPREAD):
        few = w < CLIFF_FEW
        wall, w = np.where(few[..., None], spread(wall), wall), np.where(few, spread(w), w)
    held = w > CLIFF_LEAST
    shown = to_byte(to_srgb(wall / np.maximum(w, CLIFF_LEAST)[..., None]))
    return np.where(held[..., None], shown, fallback)


def drawn_of(pictures, rooms):
    p = pictures
    held = np.stack([p["words%d" % k][..., c] for k in range(WORD_PICTURES) for c in range(4)])
    present = [k for k in range(held.shape[0]) if held[k].any()]
    if any(k not in MATERIALS for k in present):
        raise ValueError("land drawn: the ground ids %s are no material row (%s)" % ([k for k in present if k not in MATERIALS], sorted(MATERIALS)))
    shares = whole_sum(held[present], p["covered"][..., 0]) if present else np.zeros((0,) + held.shape[1:], np.uint8)
    spots = {}
    for k in range(SPOT_KINDS):
        share = p["spots%d" % (k // 4)][..., k % 4]
        if share.any():
            spots[k + 1] = share
    near = p["near"][..., :3]
    fallback = to_byte(to_srgb(boxed(LINEAR[near], 2)))
    cliff = cliff_of(p["cliff"][..., :3], p["cliff"][..., 3], fallback)
    told = np.stack([p["reach_near"][..., 0], p["reach_far"][..., 0], p["state"][..., 1], p["told_a"][..., 3]], -1)
    marks_a = np.stack([p["told_a"][..., 0], p["told_a"][..., 1], p["dip"][..., 0], p["crown"][..., 0]], -1)
    marks_b = np.stack([p["told_b"][..., 0], p["told_b"][..., 1], p["told_a"][..., 2], p["told_b"][..., 2]], -1)
    return LandDrawn([int(k) for k in present], shares, p["facts"], near, p["far"][..., :3], cliff,
                     p["near_bare"][..., :3] if rooms else None, p["far_bare"][..., :3] if rooms else None, p["owner"][..., 0] if rooms else None,
                     spots, told, marks_a, marks_b, p["told_b"][..., 3], p["cliff"][..., 3])


def reduce(raw, units, rooms):
    plan = reduces(units, rooms)
    return drawn_of(split(raw, plan), rooms)


def shapes_of(count, spots, height, width, bare):
    half, mark = height // MARK_TEXEL, width // MARK_TEXEL
    return [("shares", (count, height, width)), ("facts", (height, width, 4)), ("near", (2 * height, 2 * width, 3)), ("far", (height, width, 3)),
            ("cliff", (height, width, 3)), ("told", (half, mark, 4)), ("marks_a", (half, mark, 4)), ("marks_b", (half, mark, 4)), ("stony", (half, mark))] + [
        ("spot", (half, mark))] * spots + ([("near_bare", (2 * height, 2 * width, 3)), ("far_bare", (height, width, 3)), ("owner", (height, width))] if bare else [])


def pack(drawn):
    height, width = drawn.facts.shape[:2]
    bare = drawn.owner is not None
    kinds = sorted(drawn.spots)
    sheer = drawn.sheer is not None
    head = HEAD.pack(MAGIC, bare + 2 * sheer, len(drawn.ids), len(kinds), width, height)
    parts = [head, bytes(drawn.ids), bytes(kinds)]
    spot_of = iter(kinds)
    for name, _shape in shapes_of(len(drawn.ids), len(kinds), height, width, bare):
        part = drawn.spots[next(spot_of)] if name == "spot" else getattr(drawn, name)
        parts.append(np.ascontiguousarray(part).tobytes())
    if sheer:
        parts.append(np.ascontiguousarray(drawn.sheer).tobytes())
    return zstd.compress(b"".join(parts), level=LEVEL)


def unpack(data):
    raw = zstd.decompress(data)
    magic, flags, count, spots, width, height = HEAD.unpack_from(raw)
    if magic != MAGIC:
        raise ValueError("land drawn: a piece of %r, not %r" % (magic, MAGIC))
    at = HEAD.size
    ids = list(raw[at:at + count])
    kinds = list(raw[at + count:at + count + spots])
    at += count + spots
    held = {}
    spot_at = iter(kinds)
    spot_shares = {}
    for name, shape in shapes_of(count, spots, height, width, bool(flags & 1)):
        size = int(np.prod(shape))
        part = np.frombuffer(raw, np.uint8, size, at).reshape(shape)
        if name == "spot":
            spot_shares[next(spot_at)] = part
        else:
            held[name] = part
        at += size
    sheer = None
    if flags & 2:
        sheer = np.frombuffer(raw, np.uint8, height * width, at).reshape(height, width)
        at += height * width
    if at != len(raw):
        raise ValueError("land drawn: %d bytes left over" % (len(raw) - at))
    return LandDrawn(ids, held["shares"], held["facts"], held["near"], held["far"], held["cliff"], held.get("near_bare"), held.get("far_bare"),
                     held.get("owner"), spot_shares, held["told"], held["marks_a"], held["marks_b"], held["stony"], sheer)
