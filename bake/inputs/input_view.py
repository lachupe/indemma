"""The map views a transformer requests and the mapping from changed entries to room keys."""
from __future__ import annotations

import json
import os
from functools import cached_property

from bake.shared import found_layer, hand_layer_files
from bake.shared.overlay_defaults import EDGE_ONLY_FIELDS

FOUND = found_layer.REL
LAYOUT_ROOM = "data/overlays/" + os.path.basename(hand_layer_files.path_of("layout")) + "#rooms#"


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


def reads_non_fact(kind, key):
    return not (kind == "entry" and is_found_fact(key))


def reads_way(tx, kind, key, since):
    if not reads_non_fact(kind, key):
        return False
    if kind != "entry" or not key.startswith(LAYOUT_ROOM):
        return True
    changed = tx.changed_fields(kind, key, since)
    return changed is None or not changed <= set(EDGE_ONLY_FIELDS)


def spaces_of(view):
    return (view["space"],) if isinstance(view, dict) and view.get("space") else ()


def space_entry_rooms(tx, entry_key):
    space = space_named(entry_key)
    if space is None or tx is None:
        return None
    if tx.get("entry", entry_key) is None:
        return None
    from bake.inputs import layout_members
    tx.refresh_index("layout_room", layout_members.tokens)
    members = tx.readers("layout_room", (space,))
    if not members and tx.get("layout_space", space) is None:
        return None
    return members


def entry_targets(tx, key, catalogue):
    if is_found_fact(key):
        return set(), None
    named = room_named(key)
    if named is not None:
        return {catalogue.keys.get(catalogue.room_of_key(named), named)}, None
    space = space_named(key)
    if space is not None:
        members = space_entry_rooms(tx, key)
        if members is None:
            return None, None
        return {catalogue.keys.get(catalogue.room_of_key(m), m) for m in members}, space
    return None, None


class Ingested:
    """What one ingest read, for the steps of the same transaction: the two loaders' maps, the keys, the readings, the layer documents;
    `notes` {step: what its compute leaves for its export}."""

    def __init__(self, map_path, readings_dir, project):
        self.map_path, self.readings_dir, self.project = map_path, readings_dir, project
        self.changed, self.counts, self.notes = [], {}, {}

    @cached_property
    def mm_rr(self):
        from bake.inputs import room_reading
        return room_reading.load(self.map_path)

    @cached_property
    def mm_pm(self):
        from bake.inputs import pandora_survey
        return pandora_survey.load_mmapper(self.map_path)

    @cached_property
    def keys(self):
        from bake.shared import keys, map_seed
        if map_seed.is_seed(self.map_path):
            return {r.id: r.key for r in map_seed.read_cached(self.map_path).rooms}
        return keys.overlay_keys(self.mm_rr)

    @cached_property
    def readings(self):
        from bake.inputs.reading_store import load_readings
        return load_readings(self.mm_pm, self.readings_dir)

    @cached_property
    def by_key(self):
        return {key: i for i, key in self.keys.items()}


def current(tx, map_path, readings_dir, project):
    got = Ingested(map_path, readings_dir or os.path.join(project, "data", "world", "readings"), project)
    row = tx.db.execute("SELECT value FROM meta WHERE name='input_sources'").fetchone()
    got.receipt = json.loads(row[0]) if row else {}
    got.room_count = got.receipt.get("rooms")
    return got
