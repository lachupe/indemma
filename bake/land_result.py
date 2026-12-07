from __future__ import annotations

import dataclasses
import hashlib
import io
import json
import pickle
import zlib
from typing import Any

import numpy as np

from bake import land_digest, story_cache
from bake.relief_land import AREA_PIECE
from bake.store import canon
from bake.surface_pieces import unwrap

VERSION = "land-result-1"
RESULT = "result"
INPUTS = "inputs"
NAME = "land"
SUM = hashlib.sha256().digest_size
SET = ("surface", "rooms_height", "ground_mume", "masks", "classes", "far_blue", "hand_courses", "hand_summits", "per_room")


@dataclasses.dataclass(frozen=True)
class LandResult:
    surface: Any
    rooms_height: Any
    ground_mume: Any
    masks: Any
    classes: Any
    far_blue: Any
    hand_courses: Any
    hand_summits: Any
    per_room: Any
    areas: Any
    height_rows: Any
    on_the_land: Any
    coast_carved: Any


class Damaged(ValueError):
    pass


def _floats(surface):
    if type(surface) is not list or any(type(value) is not float for value in surface):
        return None
    wide = np.array(surface, np.float64)
    with np.errstate(over="ignore"):
        narrow = wide.astype(np.float16)
    return narrow if narrow.astype(np.float64).tobytes() == wide.tobytes() else wide


def pack(result):
    fields = {field.name: getattr(result, field.name) for field in dataclasses.fields(LandResult)}
    floats = _floats(fields["surface"])
    if floats is not None:
        fields["surface"] = None
    plain = io.BytesIO()
    pickler = pickle.Pickler(plain, protocol=5)
    pickler.fast = True
    pickler.dump({"version": VERSION, "fields": fields, "surface": floats})
    body = zlib.compress(plain.getvalue(), 1)
    return hashlib.sha256(body).digest() + body


def unpack(data):
    try:
        if hashlib.sha256(data[SUM:]).digest() != data[:SUM]:
            raise Damaged("its bytes are not the ones kept")
        payload = pickle.loads(zlib.decompress(data[SUM:]))
        if payload["version"] != VERSION:
            raise Damaged("kept as %r, read as %r" % (payload["version"], VERSION))
        fields = dict(payload["fields"])
        if payload["surface"] is not None:
            fields["surface"] = payload["surface"].astype(np.float64).tolist()
        return LandResult(**fields)
    except Damaged:
        raise
    except Exception as error:
        raise Damaged("%s: %s" % (type(error).__name__, error)) from error


def apply(result, ctx):
    areas, height_report, fit_report = ctx.solve["areas"], ctx.height_report, ctx.fit_report
    rivers = height_report["rivers"]
    area_reports = dict(areas)
    for name, added in result.areas.items():
        area_reports.setdefault(name, {}).update(added)
    height_report.update(result.height_rows)
    rivers["on_the_land"] = result.on_the_land
    if result.coast_carved is not None:
        fit_report.setdefault("coast", {})["carved"] = result.coast_carved
    ctx.area_reports = area_reports
    for name in SET:
        setattr(ctx, name, getattr(result, name))


def _noted(pieces):
    data = pieces.kept(pieces.kind(INPUTS)).get(NAME)
    pieces.live_key(pieces.kind(INPUTS), NAME)
    try:
        note = json.loads(data)
        key, parts, relief = note["key"], note["parts"], note["relief"]
        sums = list(parts.values()) + list(relief.values())
    except (TypeError, ValueError, KeyError, AttributeError):
        return None
    return note if isinstance(key, str) and all(isinstance(value, str) for value in sums) else None


def kept(pieces, key, parts, say):
    note = _noted(pieces)
    kind = pieces.kind(RESULT)
    pieces.live_key(kind, NAME)
    packed = unwrap(pieces.kept(kind).get(NAME), key)
    result, why = None, None
    if note is None:
        why = "nothing kept before"
    elif note["key"] != key:
        why = "changed since %s: %s" % (note["key"][:12], ", ".join(land_digest.moved(note["parts"], parts)) or "nothing its parts name")
    elif packed is None:
        why = "the result kept beside these inputs is another's"
    else:
        area = pieces.kind(AREA_PIECE)
        gone = sorted(name for name, digest in note["relief"].items() if unwrap(pieces.kept(area).get(name), digest) is None)
        if gone:
            why = "the relief pieces it stands on are not in the store: %s" % ", ".join(gone)
        else:
            try:
                result = unpack(packed)
            except Damaged as error:
                why = "the kept result is damaged (%s)" % error
    pieces.counts["made" if result is None else "read"] += 1
    if result is None:
        say("  the land: no result read back under %s; %s" % (key[:12], why))
        return None
    for name in note["relief"]:
        pieces.live_key(area, name)
    say("  the land read back from the store under %s: nothing computed" % key[:12])
    return result


def keep(pieces, key, parts, packed, say):
    area = pieces.kind(AREA_PIECE)
    relief = {name: digest for (kind, name), digest in pieces.asked.items() if kind == area}
    pieces.put_result(pieces.kind(RESULT), NAME, key, packed)
    pieces.put(pieces.kind(INPUTS), NAME, canon({"key": key, "parts": parts, "relief": relief}))
    say("  the land kept in the store under %s (%.1f MB)" % (key[:12], len(packed) / 1e6))


def staged(pieces, key, parts, compute, say):
    result = kept(pieces, key, parts, say) if pieces is not None else None
    if result is None:
        packed = pack(compute())
        if pieces is not None:
            keep(pieces, key, parts, packed, say)
        result = unpack(packed)
    else:
        story_cache.unseen("read the land back")
    if pieces is not None:
        pieces.done(say)
    return result
