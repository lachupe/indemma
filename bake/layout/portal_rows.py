"""Repack only the placement, frame and ground rows of a verified portal move."""
from __future__ import annotations

import array
import contextlib
import json
import sys
from pathlib import Path

from bake.layout import baked_layout as baked, layout_rows, portal_export, room_rows, transform_layout
from bake.shared import game_file, godot_bytes, paths


class FullExport(Exception):
    pass


class Rows:
    def __init__(self, doc):
        self.doc = doc
        self.replacements = {}

    def row(self, table, key):
        held = self.doc["tables"][table]
        if held["packed"] or key not in held["index"]:
            raise FullExport
        index = held["index"][key]
        pending = self.replacements.setdefault(table, {})
        if index not in pending:
            start, end = held["starts"][index:index + 2]
            data = held["bytes"][start:end]
            record = game_file.decode(data)
            if game_file.encode(record, native=True) != data:
                raise FullExport
            pending[index] = record
        return pending[index]

    def field(self, path):
        parts = path.split("/")
        value = self.row(layout_rows.FIELDS, "/".join(parts[:2]))[layout_rows.VALUE]
        if layout_rows.REFERENCE in value:
            value = self.row(layout_rows.OBJECTS, str(value[layout_rows.REFERENCE]))
        for name in parts[2:]:
            value = value[name]
        return value

    def replace(self, path, key, piece, objects):
        table = self.field(path)
        if path not in piece:
            table.pop(key, None)
            return
        insert = key not in table
        table[key] = layout_rows.native(piece[path], objects)
        if insert:
            ordered = sorted(table.items())
            table.clear()
            table.update(ordered)

    def packed(self):
        for name, changes in self.replacements.items():
            table = self.doc["tables"][name]
            starts = table["starts"]
            offsets = array.array("q", [0])
            pieces, end, shifts = [], 0, {}
            for index, row in sorted(changes.items()):
                a, b = starts[index:index + 2]
                fresh = game_file.encode(row, native=True)
                pieces.extend((table["bytes"][end:a], fresh))
                shifts[index] = len(fresh) - (b - a)
                end = b
            shift = 0
            for i in range(1, len(starts)):
                shift += shifts.get(i - 1, 0)
                offsets.append(starts[i] + shift)
            table["starts"] = offsets
            table["bytes"] = b"".join([*pieces, table["bytes"][end:]])
        return godot_bytes.stored(game_file.encode(self.doc, native=True))


def updated(doc, tx, move):
    rows = Rows(doc)
    room, frame = move["room"], move["frame"]
    objects = {}
    own = tx.get(baked.ROOM, room)
    for path in baked.PATHS:
        if path.startswith(portal_export.PLACES) and (path in own or path.split("/")[-1] in rows.field("layout/places")):
            rows.replace(path, room, own, objects)
    space = tx.get(baked.SPACE, frame)
    for path in portal_export.POSE | {portal_export.FIT}:
        if path in space:
            rows.replace(path, frame, space, objects)
    for rid in tx.moved(baked.GROUND, move["before"][baked.GROUND], move["after"][baked.GROUND]):
        value = tx.get(baked.GROUND, rid)
        if value is None:
            raise FullExport
        row = rows.row(layout_rows.GROUNDS, rid)
        row.clear()
        row.update(layout_rows.native(value, objects, single=True))
    if objects:
        raise FullExport
    return rows.packed()


def export(store, base, change):
    prior = base / "tmp" / "previous"
    out = base / "out"
    with store.tx() as tx:
        doc = game_file.read_file(str(prior / transform_layout.OUT))
        try:
            data = updated(doc, tx, change)
        except (FullExport, KeyError, game_file.NotDecoded):
            return 76
        rows = (prior / room_rows.OUT).read_bytes()
        game_file.write_file(str(out / transform_layout.OUT), data)
        game_file.write_file(str(out / room_rows.OUT), rows)
        transform_layout.record_files(tx, data, rows)
    print("layout: exported the changed portal and ground rows, kept room_rows.bin")
    return 0


if __name__ == "__main__":
    from bake.shared.store import Store
    with contextlib.closing(Store(paths.bake_store())) as opened:
        sys.exit(export(opened, Path(sys.argv[1]), json.loads(sys.argv[2])))
