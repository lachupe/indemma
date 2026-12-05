"""The ingest (option A, ADR 0256): the bake's text inputs into pieces of the store (bake/store.py), read-on-write, a removal for
what is gone. One map edit becomes the few pieces it really changes; a transformer wakes on those (bake/transform.py).

Kinds (keys by bake.keys.overlay_keys() only):
    room     the room as the MMapper XML writes it: map_id, server_id, name, x, y, z, its text children (area, terrain, description,
             contents, note ...) and every other child tag and attribute as written. Raw: bake.mapxml.raw_rooms(), no interpretation.
    exit     `<room key>:<dir>:<n>` (n: the ordinal among that room's exits of that dir): {flags, door_flags, door_name, to}, flags in the
             order written, no synthetic EXIT, `unknown` and NO_EXIT rows kept; `to` the target rooms' keys in order (`map:<id>` for one
             not on the map); anything else the exit holds under `more` (FABLE-REVIEW.md section 3).
    cell     `x,y,z` -> the sorted keys of the rooms there.
    room.rr  room_reading.load()'s record of the room (+ `id`): what the people step reads (D7: interpreted, until FIX.927's
             "exits as corrected" step exists and both steps read room + exit).
    room.pm  pandora_match.load_mmapper()'s record (+ `id`): what the reading facts step reads.
    reading  the room's stored reading (bake.readings.load_readings()).
    entry    `<file under the project>#<section>#<key>` of the layers in LAYERS: a dict section one piece an entry, a list section
             `#%05d` by index, a scalar `=`; sections starting `_` skipped. Read through the reader the step uses (folk._read()).
The raw room, exit and cell pieces have no reader yet but tests/test_ingest.py: they are the seed (exits review, order step 1).
"""
from __future__ import annotations

import collections
import os

from bake import folk
from bake.common import PROJECT

BY = "ingest"
FOUND = "data/overlays/found.json"


## {file under the project: sections read (None: every section)}: the people step's inputs (folk.INPUTS) and found.json's `spaces`
## (hand_space_rooms()). D6: the steps read their documents through today's readers; these pieces are their change queue.
LAYERS = dict({rel: None for rel in folk.INPUTS}, **{FOUND: ("spaces",)})


def entries(project=PROJECT):
    """{entry key: value} of every layer of LAYERS, read through folk._read() (the people step's reader)."""
    out = {}
    for rel, sections in LAYERS.items():
        doc = folk._read(rel, project)
        for section, v in sorted((doc or {}).items()):
            if section.startswith("_") or (sections is not None and section not in sections):
                continue
            base = "%s#%s#" % (rel, section)
            if isinstance(v, dict):
                for k, val in v.items():
                    out[base + str(k)] = val
            elif isinstance(v, list):
                for n, val in enumerate(v):
                    out[base + "#%05d" % n] = val
            else:
                out[base + "="] = v
    return out


class Ingested:
    """What one ingest read, for the steps of the same transaction: the two loaders' maps, the keys, the readings, the layer documents;
    `notes` {step: what its compute leaves for its export}."""

    def __init__(self, mm_rr, mm_pm, keys, readings, project):
        self.mm_rr, self.mm_pm, self.keys, self.readings, self.project = mm_rr, mm_pm, keys, readings, project
        self.by_key = {k: i for i, k in keys.items()}
        self.changed, self.counts, self.notes = [], {}, {}
        self.prepared = None        # what the step's prepare() made before the transaction (bake/transform.py)


def _sync(tx, kind, values, got, by=BY):
    """Put every value of `kind`, remove the pieces of `kind` not among them; the changed keys go into got.changed."""
    n = 0
    for key, value in values.items():
        if tx.put(kind, key, value, by):
            got.changed.append((kind, key))
            n += 1
    for key in tx.keys(kind):
        if key not in values:
            if tx.remove(kind, key, by):
                got.changed.append((kind, key))
                n += 1
    got.counts[kind] = (len(values), n)


def ingest(tx, map_path, readings_dir=None, project=PROJECT, say=print):
    """Every input into pieces (the module's kinds), in transaction `tx`. Returns an Ingested; its `changed` [(kind, key)] are the
    pieces whose bytes moved. Prints the counts per kind (pieces, changed)."""
    from bake import keys as keys_mod, pandora_match as pm, room_reading
    from bake.readings import load_readings
    readings_dir = readings_dir or os.path.join(project, "data", "world", "readings")
    mm_rr = room_reading.load(map_path)
    mm_pm = pm.load_mmapper(map_path)
    keys = keys_mod.overlay_keys(mm_rr)
    readings = load_readings(mm_pm, readings_dir)
    got = Ingested(mm_rr, mm_pm, keys, readings, project)
    from bake import mapxml
    raw, raw_exits = mapxml.raw_rooms(map_path)
    # FIX.927: the map's exits as the corrections table has them (the one step, mapxml.corrected_exits()): a dropped exit or a transfer
    # is no exit piece; a face kept as a door says so. raw_rooms() itself stays raw.
    _exits, _transfers, kept_doors, _reports = mapxml.corrected_exits(map_path)
    for i in list(raw_exits):
        rid = str(i)
        if rid in _exits and len(_exits[rid]) != len(raw_exits[i]):
            left = {row[0] for row in _exits[rid]}
            raw_exits[i] = [e for e in raw_exits[i] if e["dir"] in left]
        for e in raw_exits[i]:
            if (rid, e["dir"]) in kept_doors:
                e["door_kept"] = True
    rooms, exits, cells = {}, {}, collections.defaultdict(list)
    for i, row in raw.items():
        key = keys[i]
        rooms[key] = row
        if "x" in row:
            cells["%d,%d,%d" % (row["x"], row["y"], row["z"])].append(key)
        seen = collections.Counter()
        for e in raw_exits[i]:
            d = e.pop("dir")
            n = seen[d]
            seen[d] += 1
            e["to"] = [keys[int(t)] if t.strip().isdigit() and int(t) in keys else "map:" + t for t in e["to"]]
            exits["%s:%s:%d" % (key, d, n)] = e
    _sync(tx, "room", rooms, got)
    _sync(tx, "exit", exits, got)
    _sync(tx, "cell", {c: sorted(v) for c, v in cells.items()}, got)
    _sync(tx, "room.rr", {keys[i]: dict(r, id=i) for i, r in mm_rr.items()}, got)
    _sync(tx, "room.pm", {keys[i]: dict(r, id=i) for i, r in mm_pm.items()}, got)
    _sync(tx, "reading", {keys[i]: r for i, r in readings.items()}, got)
    _sync(tx, "entry", entries(project), got)
    say("ingest: " + ", ".join("%s %d (%d changed)" % (kind, n, c) for kind, (n, c) in got.counts.items()))
    return got
