from __future__ import annotations

import json
from compression import zstd
from typing import NamedTuple

import numpy as np

from bake.shared import exit_rule, room_ids

FACE_KIND = "side_row"
DOOR_KIND = "exit_door"
KIND = "paint.secret"
LEVEL = 9
WAY = [0, 1, 2, 4, 5, 6, 7]
WET = 3
DISTANCE = 1
FARTHEST = 255


def pair_of(a, b):
    return tuple(sorted((str(a), str(b)), key=int))


def secret_answers(faces, doors):
    said = {}
    for (room, direction), secret in doors.items():
        said[(room, direction)] = bool(secret)
    for (room, direction), secret in faces.items():
        said[(room, direction)] = bool(secret)
    return said


def answers_of(reader):
    missing = [kind for kind in (FACE_KIND, DOOR_KIND) if not reader.keys(kind)]
    if missing:
        raise RuntimeError("secret walks: no %s piece in the store, so nothing says which ways are secret: step 3 runs before the paint" % " and no ".join(missing))
    ids = room_ids.ids_of(reader)
    faces = {(str(face.get("room", "")), str(face.get("dir", ""))): face.get("secret")
             for row in reader.all(FACE_KIND).values() for face in row["faces"].values()}
    doors = {}
    for key, door in reader.all(DOOR_KIND).items():
        room, _, direction = key.rpartition(":")
        doors[(ids[room], direction)] = door.get("secret")
    return secret_answers(faces, doors)


def secret_pairs(answers, rooms):
    exits = {}
    for room, record in rooms.items():
        for direction, targets, flags in record.get("exits", ()):
            if not exit_rule.is_exit(flags):
                continue
            for target in targets:
                if target in rooms and target != room:
                    exits.setdefault(pair_of(room, target), set()).add((room, direction, bool(answers.get((room, direction), False))))
    return {pair: sorted(held, key=lambda e: (int(e[0]), e[1])) for pair, held in exits.items() if any(secret for _r, _d, secret in held)}


class Patch(NamedTuple):
    pair: tuple
    window: tuple
    points: np.ndarray
    rank: np.ndarray


def ranked(base, lone, whole):
    held = lone.copy()
    way = (lone[..., WAY] != base[..., WAY]).any(-1)
    touched = way | (lone[..., WET] != base[..., WET])
    same = way & (lone[..., WAY] == whole[..., WAY]).all(-1)
    order = np.arange(1, len(lone) + 1).reshape(-1, 1, 1)
    strength = np.where(touched, order + np.where(way, len(lone), 0), 0)
    apart = (way.any(0) | (whole[..., WAY] != base[..., WAY]).any(-1)) & ~same.any(0)
    top = np.where(same.any(0), same.argmax(0), way.argmax(0))
    rows, columns = np.nonzero(apart)
    if len(rows):
        seen = np.concatenate([lone, base[None], whole[None]])[:, rows, columns, DISTANCE]
        if (seen != FARTHEST).any():
            raise ValueError("%d points" % int((seen != FARTHEST).any(0).sum()))
        for channel in WAY:
            held[top[rows, columns], rows, columns, channel] = whole[rows, columns, channel]
    led = same.any(0) | apart
    rows, columns = np.nonzero(led)
    strength[top[rows, columns], rows, columns] = 2 * len(lone) + 1
    level = np.argsort(np.argsort(strength, axis=0, kind="stable"), axis=0, kind="stable") + 1 - (strength == 0).sum(0)
    rank = np.where(strength > 0, level, 0)
    alone = (rank > 0).sum(0) == 1
    rank[alone & (held == base).all(-1)] = 0
    return held, rank.astype(np.uint8)


def patches(window, base, pairs, lone, whole):
    if not pairs:
        return []
    try:
        held, rank = ranked(base, np.stack(lone), whole)
    except ValueError as fault:
        raise ValueError("secret walks: in the paint tile %s the pairs %s lay no path that is all walks in at %s where a path shows" % (
            window, ", ".join(name_of(pair) for pair in pairs), fault)) from None
    out = []
    for k, pair in enumerate(pairs):
        rows, columns = np.nonzero(rank[k])
        if len(rows):
            r0, r1, c0, c1 = int(rows.min()), int(rows.max()) + 1, int(columns.min()), int(columns.max()) + 1
            out.append(Patch(pair, (window[0] + r0, window[0] + r1, window[2] + c0, window[2] + c1), held[k, r0:r1, c0:c1], rank[k, r0:r1, c0:c1]))
    return out


def name_of(pair):
    return "%s/%s" % pair


def planes(patch):
    return b"".join(np.ascontiguousarray(part).tobytes() for part in (patch.points[..., :4], patch.points[..., 4:], patch.rank))


def patch_of(pair, window, raw):
    high, wide = window[1] - window[0], window[3] - window[2]
    size = high * wide
    held = np.frombuffer(raw, np.uint8, 9 * size)
    points = np.concatenate([held[:4 * size].reshape(high, wide, 4), held[4 * size:8 * size].reshape(high, wide, 4)], -1)
    return Patch(tuple(pair), tuple(window), points, held[8 * size:].reshape(high, wide))


def joined(parts, base_of):
    by_pair = {}
    for part in parts:
        by_pair.setdefault(part.pair, []).append(part)
    out = {}
    for pair, held in sorted(by_pair.items(), key=lambda kv: (int(kv[0][0]), int(kv[0][1]))):
        windows = np.array([part.window for part in held])
        window = (int(windows[:, 0].min()), int(windows[:, 1].max()), int(windows[:, 2].min()), int(windows[:, 3].max()))
        points = base_of(window).copy()
        rank = np.zeros(points.shape[:2], np.uint8)
        for part in held:
            at = (slice(part.window[0] - window[0], part.window[1] - window[0]), slice(part.window[2] - window[2], part.window[3] - window[2]))
            points[at], rank[at] = part.points, part.rank
        out[pair] = Patch(pair, window, points, rank)
    return out


def pack(patch, exits):
    head = {"exits": [[room, direction, int(secret)] for room, direction, secret in exits], "window": list(patch.window)}
    return zstd.compress(json.dumps(head, sort_keys=True, separators=(",", ":")).encode() + b"\n" + planes(patch), level=LEVEL)


def unpack(name, data):
    head, _, raw = zstd.decompress(data).partition(b"\n")
    said = json.loads(head)
    return patch_of(name.split("/"), said["window"], raw), said["exits"]


def put(store, pieces, by):
    with store.tx() as tx:
        for pair, data in pieces.items():
            tx.put_bytes(KIND, name_of(pair), data, by)
        for name in sorted(set(tx.keys(KIND)) - {name_of(pair) for pair in pieces}):
            tx.remove(KIND, name, by)
        return dict(tx.puts)


def read(reader):
    held = reader.all_bytes(KIND)
    if not held:
        raise RuntimeError("secret walks: no %s piece in the store, so nothing says that the paint hides the secret ways: step 7p runs first" % KIND)
    return {tuple(name.split("/")): unpack(name, data) for name, data in sorted(held.items())}
