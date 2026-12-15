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
import json
import os

from bake.inputs import folk, input_view, reading_store
from bake.shared import found_layer, paths
from bake.shared import overlay_defaults
from bake.shared.common import PROJECT

BY = "ingest"
FOUND = found_layer.REL


LAYERS = tuple(dict.fromkeys(overlay_defaults.DEFAULTS + tuple(folk.INPUTS)))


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


def entries(project=PROJECT, layers=LAYERS):
    """{entry key: value} of every layer of LAYERS, read through folk._read() (the people step's reader)."""
    out = {}
    for rel in layers:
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


def track_fields(kind, key):
    return kind in ("reading", "room.pm") or kind == "entry" and key.startswith(input_view.LAYOUT_ROOM)


def _sync(tx, kind, values, got, layers=None, selected=None):
    previous = selected if selected is not None else tx.keys(kind) if layers is None else (key for rel in layers for key in tx.layer_keys(rel))
    n = 0
    for key, value in values.items():
        if tx.put(kind, key, value, BY, fields=track_fields(kind, key)):
            got.changed.append((kind, key))
            n += 1
    for key in previous:
        if key not in values:
            if tx.remove(kind, key, BY, fields=track_fields(kind, key)):
                got.changed.append((kind, key))
                n += 1
    got.counts[kind] = (len(values), n)
    if kind == "room.pm":
        return values.keys() ^ set(previous)


def _map(tx, got):
    keys, map_path = got.keys, got.map_path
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
    _sync(tx, "room.rr", {keys[i]: dict(r, id=i) for i, r in got.mm_rr.items()}, got)
    return _sync(tx, "room.pm", {keys[i]: dict(r, id=i) for i, r in got.mm_pm.items()}, got)

MAP_KINDS = ("room", "exit", "cell", "room.rr", "room.pm")
INPUT_KINDS = MAP_KINDS + ("reading", "reading.order", reading_store.FILES, "entry")


def _sources(got):
    from bake.inputs import hand_layers, pandora_survey, room_reading
    from bake.shared import code_ran, exit_rule, hand_layer_files, keys, manifest, map_seed, mapxml, vocab

    def code(*modules):
        return [manifest.code_sha(module.__file__) for module in modules]

    reader = [manifest.code_sha(__file__), manifest.code_sha(input_view.__file__)]
    mapping = code(pandora_survey, room_reading, exit_rule, keys, map_seed, mapxml, vocab)
    mapping.append(manifest.file_sha(os.path.join(vocab.DIR, "directions.json")))
    overlays = code(folk, found_layer, hand_layers, hand_layer_files, overlay_defaults, paths)
    layers = {}
    for rel in LAYERS:
        path = os.path.join(got.project, rel)
        layers[rel] = manifest.file_sha(path) if os.path.isfile(path) else None
    readings = {os.path.basename(path): list(code_ran.source_stamp(path)) for path in room_reading.reading_files([got.readings_dir])}
    return {"reader": reader, "map_reader": mapping, "layer_reader": overlays, "reading_reader": code(reading_store, room_reading),
            "map": map_seed.file_digest(got.map_path), "readings": readings, "layers": layers}


def membership_updates(tx, directory, keys):
    from bake.inputs import room_reading
    added = {key for key in keys if tx.get("room.pm", key) is not None}
    names = tx.readers(reading_store.FILES, added)
    rows = room_reading.stored_readings([os.path.join(directory, name) for name in sorted(names)]) if names else {}
    return {key: rows[key] for key in added & rows.keys()}


def ingest(tx, map_path, readings_dir=None, project=PROJECT, say=print, sync=True):
    """Synchronise the changed source files once. The source receipt commits with their pieces and tombstones."""
    got = input_view.current(tx, map_path, readings_dir, project)
    old = got.receipt
    if not sync:
        return got
    now = _sources(got)
    full = now["reader"] != old.get("reader") or old.get("written") != tx.seqs(INPUT_KINDS)
    moved = full or now["map_reader"] != old.get("map_reader") or now["map"] != old["map"]
    members = set()
    if moved:
        members = _map(tx, got)
        got.room_count = len(got.keys)
    rebuild = full or now["reading_reader"] != old.get("reading_reader")
    if rebuild or members or now["readings"] != old["readings"]:
        readings, changed = reading_store.updates(tx, got.readings_dir, old.get("readings", {}), now["readings"], BY, rebuild)
        if members and not rebuild:
            readings.update(membership_updates(tx, got.readings_dir, members - changed))
            changed.update(members)
        _sync(tx, "reading", readings, got, selected=changed)
        orders = {key: list(row["verdicts"]) for key, row in readings.items() if row.get("verdicts")}
        _sync(tx, "reading.order", orders, got, selected=changed)
    if full or now["layer_reader"] != old.get("layer_reader"):
        _sync(tx, "entry", entries(project), got)
    else:
        layers = now["layers"]
        changed = sorted((layers.keys() ^ old["layers"].keys()) | {rel for rel in layers if layers[rel] != old["layers"].get(rel)})
        if changed:
            _sync(tx, "entry", entries(project, [rel for rel in changed if rel in layers]), got, layers=changed)
    if got.counts:
        now.update(rooms=got.room_count, written=tx.seqs(INPUT_KINDS))
        tx.db.execute("INSERT OR REPLACE INTO meta VALUES ('input_sources', ?)", (json.dumps(now, sort_keys=True),))
    say("ingest: " + (", ".join("%s %d (%d changed)" % (kind, n, c) for kind, (n, c) in got.counts.items()) or "no source changes"))
    return got
