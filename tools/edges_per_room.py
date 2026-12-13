#!/usr/bin/env python3
from __future__ import annotations

import argparse
import copy
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT]
from bake.edges import step as edges
from bake.props import released as props_released  # noqa: E402
from bake.edges import edge_pieces  # noqa: E402
from bake.edges import per_room, records  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod  # noqa: E402
from bake.room_rules.room_facts.catalogue import SIDES, Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.room_facts.reads import cell_token, room_token  # noqa: E402

WORDS = " A low wall of grey stone runs along the northern side, broken by an archway to the north."
HAND_FAMILIES = ("natural", "stone")
EDITS = ("words", "door", "layer", "look", "size")
GROWTH_NAME = "hedge"


class Inputs:
    def __init__(self, rooms, overlay, found, people, layout, spaces, paths_drawn=True, has_elevation=False):
        self.rooms, self.overlay, self.found, self.people, self.layout, self.spaces = rooms, overlay, found, people, layout, spaces
        self.paths_drawn, self.has_elevation = paths_drawn, has_elevation

    def edited(self, **parts):
        held = dict(rooms=self.rooms, overlay=self.overlay, found=self.found, people=self.people, layout=self.layout, spaces=self.spaces,
                    paths_drawn=self.paths_drawn, has_elevation=self.has_elevation)
        held.update(parts)
        return Inputs(**held)


def read(map_folder, layout, people_path):
    catalogue = Catalogue.read(map_folder)
    overlay = overlay_mod.Overlay.load(catalogue, props=props_released.rooms())
    people = People.read(catalogue, people_path)
    return Inputs(dict(catalogue.rooms), {group: dict(held) for group, held in overlay.data.items()}, overlay.found, dict(people.rooms),
                  layout["rooms"], layout.get("spaces") or {}, bool(layout.get("paths_drawn", True)), bool(layout.get("has_elevation", False)))


def step_of(inputs):
    step = edges.Step(Catalogue(inputs.rooms), overlay_mod.Overlay({group: dict(held) for group, held in inputs.overlay.items()}, inputs.found),
                      People(inputs.people), Layout(inputs.layout, inputs.paths_drawn, inputs.has_elevation, inputs.spaces))
    step.prepare()
    return step


def cells_of(rooms):
    found = {}
    for rid, room in rooms.items():
        found.setdefault(tuple(room["coord"]), []).append(rid)
    return found


def changed(old, new):
    if old.paths_drawn != new.paths_drawn or old.has_elevation != new.has_elevation or old.found != new.found:
        return per_room.ALL
    if any(old.overlay[group] != new.overlay[group] for group in overlay_mod.GROUPS if group != "rooms"):
        return per_room.ALL
    tokens = set()
    for rid in set(old.rooms) | set(new.rooms):
        parts = ((old.rooms, new.rooms), (old.overlay["rooms"], new.overlay["rooms"]), (old.people, new.people), (old.layout, new.layout))
        if any(before.get(rid) != after.get(rid) for before, after in parts):
            tokens.add((new.rooms.get(rid) or old.rooms[rid])["key"])
    before, after = cells_of(old.rooms), cells_of(new.rooms)
    tokens.update(cell_token(cell) for cell in set(before) | set(after) if before.get(cell) != after.get(cell))
    tokens.update(room_token("space", space) for space in set(old.spaces) | set(new.spaces) if old.spaces.get(space) != new.spaces.get(space))
    return tokens


def with_room(inputs, rid, change):
    room = copy.deepcopy(inputs.rooms[rid])
    change(room)
    return inputs.edited(rooms=dict(inputs.rooms, **{rid: room}))


def words(inputs, rid, text=WORDS):
    def change(room):
        room["fields"]["description"] = [room["fields"].get("description", [""])[0] + text]
    return with_room(inputs, rid, change)


def door_flag(inputs, rid, direction):
    def change(room):
        way = room["exits"][direction]
        if "DOOR" in way["flags"]:
            way["door_flags"] = [flag for flag in way["door_flags"] if flag != "HIDDEN"] if "HIDDEN" in way["door_flags"] else way["door_flags"] + ["HIDDEN"]
        else:
            way["flags"] = way["flags"] + ["DOOR"]
            way["door_name"] = "door"
    return with_room(inputs, rid, change)


def layer(inputs, rid, entry):
    rooms = dict(inputs.overlay["rooms"])
    held = copy.deepcopy(rooms.get(rid) or {})
    held.update(entry)
    rooms[rid] = held
    return inputs.edited(overlay=dict(inputs.overlay, rooms=rooms))


def only_and_whole(base, before, after, said=None):
    only = per_room.run(step_of(after), base.pieces, changed(before, after) if said is None else said)
    step = step_of(after)
    whole = per_room.run(step)
    return only, whole, step


def same(step, only, whole):
    return only.pieces == whole.pieces and edge_pieces.text(per_room.table_of(step, only.pieces)) == edge_pieces.text(per_room.table_of(step, whole.pieces))


def differing(only, whole):
    return sorted("%s %s" % piece for piece in set(only.pieces) | set(whole.pieces) if only.pieces.get(piece) != whole.pieces.get(piece))


def door_name(inputs, rid, direction, name=GROWTH_NAME):
    def change(room):
        room["exits"][direction]["door_name"] = name
    return with_room(inputs, rid, change)


def own_size(inputs, rid):
    layout = copy.deepcopy(inputs.layout)
    layout[rid]["own_size"] = not layout[rid].get("own_size", False)
    return inputs.edited(layout=layout)


def door_side(inputs, rid):
    for direction in SIDES:
        way = inputs.rooms[rid]["exits"].get(direction)
        if way and "DOOR" in way["flags"] and way.get("door_name", "") != GROWTH_NAME:
            return direction
    return ""


def stretched(inputs, rid):
    piece = inputs.layout.get(rid) or {}
    return any(len(piece.get("edge_rooms", [[]] * 4)[side]) > 1 and "DOOR" in (inputs.rooms[rid]["exits"].get(direction) or {}).get("flags", ())
               for side, direction in enumerate(SIDES))


def side_way(inputs, rid):
    for direction in SIDES:
        way = inputs.rooms[rid]["exits"].get(direction)
        if way and "EXIT" in way["flags"] and any(target in inputs.rooms for target in way["outgoing"]):
            return direction
    return ""


def picked(inputs, share, wanted=lambda rid: True):
    order = sorted(inputs.rooms, key=int)
    start = int(len(order) * share)
    for rid in order[start:] + order[:start]:
        if wanted(rid):
            return rid
    return ""


def edits_of(inputs):
    found = []
    rid = picked(inputs, 0.5)
    found.append(("words", rid, words(inputs, rid)))
    rid = picked(inputs, 0.25, lambda room: bool(side_way(inputs, room)))
    if rid:
        found.append(("door", rid, door_flag(inputs, rid, side_way(inputs, rid))))
    rid = picked(inputs, 0.75)
    stated = str((inputs.overlay["rooms"].get(rid) or {}).get("masonry", ""))
    found.append(("layer", rid, layer(inputs, rid, {"masonry": HAND_FAMILIES[1] if stated == HAND_FAMILIES[0] else HAND_FAMILIES[0]})))
    rid = picked(inputs, 0.4, lambda room: bool(door_side(inputs, room)))
    if rid:
        found.append(("look", rid, door_name(inputs, rid, door_side(inputs, rid))))
    rid = picked(inputs, 0.6, lambda room: stretched(inputs, room))
    if rid:
        found.append(("size", rid, own_size(inputs, rid)))
    return found


def seconds(fn):
    started = time.time()
    found = fn()
    return found, time.time() - started


def measure(map_folder, layout, people, say=print):
    inputs = read(map_folder, layout, people)
    base, whole = seconds(lambda: per_room.run(step_of(inputs)))
    step, made = seconds(lambda: step_of(inputs))
    _order, paired = seconds(lambda: records.Records(step).paired())
    counts = base.counts()
    say("whole: %d rooms, %d records, %d frames, %d facts, %.1f s (of every run: the step's own indexes %.1f s, the pairing %.1f s)" % (
        counts["rooms"], counts["records_held"], counts["frames"], counts["facts_held"], whole, made, paired))
    equal = True
    for name, rid, after in edits_of(inputs):
        started = time.time()
        only = per_room.run(step_of(after), base.pieces, changed(inputs, after))
        took = time.time() - started
        step = step_of(after)
        whole = per_room.run(step)
        ok = same(step, only, whole)
        equal = equal and ok
        made = only.counts()
        moved = len({key for kind, key in set(base.pieces) | set(whole.pieces) if kind in per_room.BY_EDGE and base.pieces.get((kind, key)) != whole.pieces.get((kind, key))})
        say("%-5s room %s: %s  decided %d records of %d (%.2f%%; %d moved; %d made with those looked up), %d rooms, %d frames of %d, %d facts of %d, %.1f s" % (
            name, rid, "only == whole" if ok else "DIFFERS", made["records"], counts["records_held"],
            100.0 * made["records"] / max(counts["records_held"], 1), moved, made["emitted"], made["rooms"], made["frames"], counts["frames"],
            made["facts"], counts["facts_held"], took))
        if not ok:
            for line in differing(only, whole)[:12]:
                say("    " + line)
    return equal


def main(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("map")
    parser.add_argument("--layout", required=True)
    parser.add_argument("--people", required=True)
    a = parser.parse_args(argv)
    with open(a.layout, encoding="utf-8") as handle:
        layout = json.load(handle)
    return 0 if measure(a.map, layout, a.people) else 1


if __name__ == "__main__":
    sys.exit(main())
