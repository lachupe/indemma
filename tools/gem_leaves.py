#!/usr/bin/env python3
"""Cuts a gem model's shut doors into movable leaves, from its row (FEAT.324, the sockets design note 3.4): the one command for a new model.

    python3 tools/gem_leaves.py ROW_ID [--dry] [--no-import]

For every exit with a leaf (`leaf` not "none") of every land row that uses the model, the named row first, it finds the model's measured door
on the wall that exit arrives at (the piece's gem block `doors`, at the turn the bake solves; socket_bed.door_for(), the bake's own rule),
cuts each such door once with tools/blender/door_leaves.py and names its node after the first exit that passes it (`leaf_<dir>_<room>`,
gem_spec.leaf_name(); a double leaf is `..._l` and `..._r`). The cut model is written beside the installed piece
(`<Stem>_Leaves.glb`), the uncut file stays the source (`gem.leaves.source`), the piece's `path` moves to the cut file and its gem block
records `leaves` {source, openings: {door name: {"kind", "nodes": [{node, hinge, turn | slide}]}}}, the only thing the bake and the game read:
the bake ties each row's exits to these doors.
Run again after a change: it always cuts from the source.

A door's `sill` (its threshold over the model's floor) is where the opening's bottom and the leaf's hinge stand; `height` counts from it.
A door block's `cut` {sill, spring, recess, thickness, grow, back, reveal, swing, slide, aside, leaf, height, width} overrides how that door is cut.
The row's `leaf` picks the kind: double = the wall's own faces split at the middle, single = a plank leaf on the wall face, stone = the wall's
own faces pushed out and slid aside (shut and hidden it is plain wall).
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, ROOT)
sys.path.insert(0, HERE)

from bake.sockets import socket_bed
from bake.inputs import hand_layers
from bake.shared import paths  # noqa: E402
import gem_spec  # noqa: E402

PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")
BLENDER = paths.machine("BLENDER_BIN")   # machine.conf BLENDER_BIN (tools/machine.sh)
CUTTER = os.path.join(HERE, "blender", "door_leaves.py")
SUFFIX = "_Leaves.glb"
WALL_OF_BEARING = {90.0: "S", 180.0: "E", 270.0: "N", 0.0: "W"}     # the gem's own bearing -> door_leaves.py's wall (Blender: glTF +Z is south)
KIND = {"double": "from_wall_double", "single": "planks", "planks": "planks", "stone": "from_wall"}
LOOK = {"from_wall_double": {"thickness": 0.1, "recess": 0.15}, "planks": {"thickness": 0.08, "recess": -0.06, "grow": 0.08, "back": True, "reveal": 0.7},
        "from_wall": {"thickness": 0.3, "recess": 0.0, "slide": 0.45}}


def spec_at(bearing, at):
    """A door's offset in the gem's frame (gem_spec: east on the front and back walls, north on the left and right) as door_leaves.py's `at`."""
    return round(-float(at) if bearing in (90.0, 180.0) else float(at), 3)


def opening(entry, door):
    cut = dict(door.get("cut") or {})
    kind = cut.pop("leaf", KIND.get(entry.get("leaf"), "from_wall_double"))
    bearing = round(float(door["bearing"]) / 90.0) * 90.0 % 360.0
    out = {"name": gem_spec.leaf_name(entry["key"]), "wall": WALL_OF_BEARING[bearing], "at": spec_at(bearing, door["at"]), "leaf": kind,
           "width": float(door["width"]), "height": float(door.get("height", 2.2)), "sill": float(door.get("sill", 0.0))}
    out.update(LOOK[kind])
    if kind == "from_wall":
        out["aside"] = out["width"]
    out.update(cut)
    return out


def plan(row, entry_block):
    doors = entry_block.get("doors") or []
    block = {"doors": socket_bed.open_doors(doors, socket_bed.plug_openings(doors, row.get("plug"))), "exits": row.get("exits") or []}
    turn = float(row["turn"]) if isinstance(row.get("turn"), (int, float)) else float(socket_bed.solve_turn(block))
    todo, missing = [], []
    for entry in row.get("exits") or ():
        if entry.get("leaf", "none") == "none" or entry.get("side") not in gem_spec.WORLD:
            continue
        door = socket_bed.door_for(entry, turn, block["doors"])
        if door is None:
            missing.append("%s: no measured door on the %s side at turn %g" % (entry["key"], entry["side"], turn))
        elif not door.get("name"):
            missing.append("%s: its door at bearing %g has no name" % (entry["key"], float(door["bearing"])))
        else:
            todo.append((door["name"], entry, opening(entry, door)))
    return todo, turn, missing


def cuts(rows, entry_block):
    found, missing = {}, []
    for row in rows:
        todo, _turn, lost = plan(row, entry_block)
        missing += lost
        for name, entry, o in todo:
            found.setdefault(name, (entry, o))
    return found, missing


def _closes(block):
    """Whether these lines of a piece hold its `gem` value whole: the text after the key parses as JSON (a trailing comma aside)."""
    try:
        json.loads("\n".join(block).split(":", 1)[1].strip().rstrip(","))
    except ValueError:
        return False
    return True


def _write_checked(text, name, path, gem):
    """Writes the registry only if `text` parses and differs from the file in this piece's `path` and `gem` alone; otherwise raises, file untouched."""
    with open(PIECES, encoding="utf-8") as handle:
        before = json.load(handle)
    after = json.loads(text)
    before["pieces"][name] = dict(before["pieces"][name], path=path, gem=gem)
    if after != before:
        raise ValueError("gem_leaves: the rewrite of %s would change more than its path and gem block: nothing written" % name)
    with open(PIECES, "w", encoding="utf-8") as handle:
        handle.write(text)


def write_piece(name, path, gem):
    """Rewrites only this piece's `path` and one-line `gem` in the registry, so the rest of the file (hand-kept one-line blocks) stays as it is."""
    with open(PIECES, encoding="utf-8") as handle:
        lines = handle.read().split("\n")
    key = '\t\t"%s": {' % name
    start = next(i for i, line in enumerate(lines) if line.startswith(key))
    if lines[start] != key:                 # a piece kept on one line
        tail = "," if lines[start].endswith(",") else ""
        entry = json.loads(lines[start][len('\t\t"%s": ' % name):].rstrip(","))
        entry.update(path=path, gem=gem)
        lines[start] = '\t\t"%s": %s%s' % (name, json.dumps(entry, ensure_ascii=False), tail)
        _write_checked("\n".join(lines), name, path, gem)
        return
    end = next(i for i in range(start + 1, len(lines)) if lines[i] in ("\t\t}", "\t\t},"))
    for i in range(start + 1, end):
        if lines[i].startswith('\t\t\t"path": '):
            lines[i] = '\t\t\t"path": %s,' % json.dumps(path)
    at = next((i for i in range(start + 1, end) if lines[i].startswith('\t\t\t"gem": ')), None)
    if at is not None:                      # the whole value, which a hand may have kept on several lines, becomes one line
        last = at
        while not _closes(lines[at:last + 1]):
            last += 1
        lines[at:last + 1] = ['\t\t\t"gem": %s%s' % (json.dumps(gem, ensure_ascii=False), "," if lines[last].endswith(",") else "")]
    _write_checked("\n".join(lines), name, path, gem)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("row")
    ap.add_argument("--dry", action="store_true", help="print the cut's spec, change nothing")
    ap.add_argument("--no-import", action="store_true", help="skip Godot's import of the cut file")
    a = ap.parse_args(argv)
    row = next((x for x in hand_layers.gems() if x["id"] in (a.row, "gem." + a.row)), None)
    if row is None or not row.get("piece"):
        print("gem_leaves: no row with a model: %s" % a.row, file=sys.stderr)
        return 2
    with open(PIECES, encoding="utf-8") as handle:
        registry = json.load(handle)
    piece = registry["pieces"][row["piece"]]
    gem = piece.get("gem") or {}
    others = [x for x in hand_layers.gems() if x.get("socket") == "land" and x.get("piece") == row["piece"] and x["id"] != row["id"]]
    todo, missing = cuts([row] + others, gem)
    for line in missing:
        print("gem_leaves: %s" % line, file=sys.stderr)
    if missing or not todo:
        print("gem_leaves: nothing cut: measure the door into the piece's gem block `doors` first" if missing else "gem_leaves: no exit with a leaf",
              file=sys.stderr)
        return 1
    print("%s:" % row["piece"])
    for name, (entry, o) in todo.items():
        print("  %s (%s): %s wall at %+.2f, %.2f x %.2f, %s" % (name, entry["key"], o["wall"], o["at"], o["width"], o["height"], o["leaf"]))
    if a.dry:
        return 0
    source = (gem.get("leaves") or {}).get("source") or piece["path"]
    src = os.path.join(ROOT, source.replace("res://", ""))
    out = src[:-len(".glb")] + SUFFIX
    with tempfile.TemporaryDirectory(dir=os.environ.get("SCRATCH") or None) as tmp:
        spec = os.path.join(tmp, "spec.json")
        with open(spec, "w", encoding="utf-8") as handle:
            json.dump({"openings": [o for _e, o in todo.values()]}, handle)
        stem = os.path.join(tmp, "cut")
        done = subprocess.run([BLENDER, "-b", "--factory-startup", "-P", CUTTER, "--", "--input", src, "--spec", spec, "--output", stem],
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False)
        if not os.path.exists(stem + "_openings.json"):
            print(done.stdout[-3000:], file=sys.stderr)
            return 1
        with open(stem + "_openings.json", encoding="utf-8") as handle:
            cut = json.load(handle)
        for o in cut.get("openings") or ():
            if o.get("crown_in_air"):
                print("gem_leaves: WARNING %s: its %.2f m height stands above the wall, the lining will hang in the air as a dark frame: set the door's "
                      "`cut: {height: ...}` to the real leaf" % (o["name"], o["height"]), file=sys.stderr)
        if os.path.exists(out):
            os.unlink(out)                  # (never written through: a store file may be hard-linked)
        shutil.copyfile(stem + "_closed.glb", out)
    openings = {}
    for name, (_entry, o) in todo.items():
        openings[name] = {"kind": o["leaf"], "nodes": [n for n in cut["nodes"] if n["opening"] == o["name"]]}
    gem["leaves"] = {"source": source, "openings": openings}
    write_piece(row["piece"], source[:-len(".glb")] + SUFFIX, gem)
    print("wrote %s (%d leaf nodes); %s now draws it" % (os.path.relpath(out, ROOT), len(cut["nodes"]), row["piece"]))
    if not a.no_import:
        subprocess.run([os.path.join(ROOT, "run.sh"), "--headless", "--import"], cwd=ROOT, check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return 0


if __name__ == "__main__":
    sys.exit(main())
