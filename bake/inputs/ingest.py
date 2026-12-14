"""The ingest (option A, ADR 0256): the bake's text inputs into pieces of the store (bake/shared/store.py), read-on-write, a removal for
what is gone. One map edit becomes the few pieces it really changes; a transformer wakes on those (bake/inputs/transform.py).

Kinds (keys by bake.shared.keys.overlay_keys() only):
    room     the room as the MMapper XML writes it: map_id, server_id, name, x, y, z, its text children (area, terrain, description,
             contents, note ...) and every other child tag and attribute as written. Raw: bake.shared.mapxml.raw_rooms(), no interpretation.
    exit     `<room key>:<dir>:<n>` (n: the ordinal among that room's exits of that dir): {flags, door_flags, door_name, to}, flags in the
             order written, no synthetic EXIT, `unknown` and NO_EXIT rows kept; `to` the target rooms' keys in order (`map:<id>` for one
             not on the map); anything else the exit holds under `more` (FABLE-REVIEW.md section 3).
    cell     `x,y,z` -> the sorted keys of the rooms there.
    room.rr  room_reading.load()'s record of the room (+ `id`): what the people step reads (D7: interpreted, until FIX.927's
             "exits as corrected" step exists and both steps read room + exit).
    room.pm  pandora_survey.load_mmapper()'s record (+ `id`): what the reading facts step reads.
    reading  the room's stored reading (bake.inputs.reading_store.load_readings()).
    entry    `<file under the project>#<section>#<key>` of the layers in LAYERS: a dict section one piece an entry, a list section
             `#%05d` by index, a scalar `=`; sections starting `_` skipped. Read through the reader the step uses (folk._read()).
             The found layer's facts one piece a room: `<found.json>#facts#<family>#<room key>`, the fact for keyed families, True for
             the members of a list family, so a changed fact wakes its room and no other (room_named()).
The raw room, exit and cell pieces have no reader yet but tests/test_ingest.py: they are the seed (exits review, order step 1).
"""
from __future__ import annotations

import collections
import os

from bake.inputs import folk
from bake.shared import found_layer, paths
from bake.shared import overlay_defaults
from bake.shared.common import PROJECT

BY = "ingest"
FOUND = found_layer.REL


LAYERS = tuple(dict.fromkeys(overlay_defaults.DEFAULTS + tuple(folk.INPUTS)))


def room_named(entry_key):
    """The room key a layer entry piece belongs to: `<file>#rooms#<key>`, or the found layer's `#facts#<family>#<key>`; None for any other."""
    parts = entry_key.split("#", 3)
    if len(parts) == 3 and parts[1] == "rooms":
        return parts[2]
    if len(parts) == 4 and parts[0] == FOUND and parts[1] == "facts":
        return parts[3]
    return None


def is_found_fact(entry_key):
    return entry_key.startswith(FOUND + "#facts#")


def space_named(entry_key):
    parts = entry_key.split("#", 2)
    if len(parts) == 3 and parts[1] == "spaces":
        return parts[2]
    return None


def space_rooms(entry):
    if not isinstance(entry, dict):
        return set()
    found = set()
    for field in ("rooms", "add", "remove"):
        values = entry.get(field)
        if isinstance(values, list):
            found.update(str(v) for v in values if v)
    for field in ("entrance", "into"):
        value = entry.get(field)
        if isinstance(value, str) and value:
            found.add(value)
    front = entry.get("front")
    if isinstance(front, str) and front.strip():
        found.add(front.strip().split()[0])
    anchor = entry.get("anchor")
    if isinstance(anchor, dict):
        for end in ("room", "to"):
            value = anchor.get(end)
            if isinstance(value, str) and value:
                found.add(value)
    return found


def space_entry_rooms(tx, entry_key, layouts=None):
    space = space_named(entry_key)
    if space is None or tx is None:
        return None
    entry = tx.get("entry", entry_key)
    if entry is None:
        return None
    named = space_rooms(entry)
    views = tx.all("layout_room") if layouts is None else layouts
    members = {key for key, view in views.items() if isinstance(view, dict) and view.get("space") == space}
    if not members and not named and tx.get("layout_space", space) is None:
        return None
    return members | named


def _facts(rel, facts):
    out = {}
    for family, members in sorted(facts.items()):
        if family not in found_layer.FACT_SPEC:
            raise SystemExit("bake/inputs/ingest.py: %s holds the fact family %r that bake/shared/found_facts.json does not name" % (rel, family))
        base = "%s#facts#%s#" % (rel, family)
        if found_layer.FACT_SPEC[family][0] == "list":
            out.update({base + str(room): True for room in members})
        else:
            out.update({base + str(room): value for room, value in members.items()})
    return out


def _read(rel, project):
    if found_layer.is_found(rel):
        path = os.path.join(project, rel)
        if not os.path.exists(path):
            raise SystemExit("bake/inputs/ingest.py: %s is missing: its entries are not erased from the store; run the found refresh" % rel)
        return found_layer.canonical(found_layer.load(path))
    if rel.endswith(".gz"):
        packed = os.path.join(project, rel)
        return paths.read_json(packed) if os.path.exists(packed) else {}
    return folk._read(rel, project)


def entries(project=PROJECT):
    """{entry key: value} of every layer of LAYERS, read through folk._read() (the people step's reader)."""
    out = {}
    for rel in LAYERS:
        doc = _read(rel, project)
        for section, v in sorted((doc or {}).items()):
            if section.startswith("_"):
                continue
            base = "%s#%s#" % (rel, section)
            if rel == FOUND and section == "facts":
                out.update(_facts(rel, v))
            elif isinstance(v, dict):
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


def ingest(tx, map_path, readings_dir=None, project=PROJECT, say=print, sync=True):
    """Every input into pieces (the module's kinds), in transaction `tx`. Returns an Ingested; its `changed` [(kind, key)] are the
    pieces whose bytes moved. Prints the counts per kind (pieces, changed). `sync` False (a step under the bake's driver, whose one
    ingest at the bake's start put the pieces, FEAT.517 F3): the inputs are read for the step, no piece is put."""
    from bake.inputs import pandora_survey, room_reading
    from bake.shared import keys as keys_mod
    from bake.inputs.reading_store import load_readings
    readings_dir = readings_dir or os.path.join(project, "data", "world", "readings")
    mm_rr = room_reading.load(map_path)
    mm_pm = pandora_survey.load_mmapper(map_path)
    keys = keys_mod.overlay_keys(mm_rr)
    readings = load_readings(mm_pm, readings_dir)
    got = Ingested(mm_rr, mm_pm, keys, readings, project)
    if not sync:
        say("ingest: read only (the bake's ingest ran at its start)")
        return got
    from bake.shared import mapxml
    raw, raw_exits = mapxml.raw_rooms(map_path)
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
