from __future__ import annotations

from bake.room_facts import presentation as p
from bake.room_facts.catalogue import DIRECTIONS, SIDES

VERTICAL = ("up", "down")


def room_order(catalogue):
    return sorted(catalogue.rooms, key=int)


def exit_doors(step):
    out = {}
    for rid in room_order(step.catalogue):
        own = step.catalogue.exits_of(rid)
        for direction in DIRECTIONS:
            if direction not in own:
                continue
            entry = own[direction]
            label = p.door_label(p.named_door(step, rid, direction, entry))
            facts = {"secret": p.secret_door(entry), "seamless": p.seamless_door(entry), "delayed": p.delayed_door(entry), "label": label}
            if facts["secret"] or facts["seamless"] or facts["delayed"] or label:
                out["%s:%s" % (rid, direction)] = facts
    return out


def unplaced(step):
    out = []
    for rid in room_order(step.catalogue):
        exits = step.catalogue.exits_of(rid)
        for direction in sorted(exits):
            if direction in SIDES or direction in VERTICAL or not p.visible_exit(exits[direction]):
                continue
            out.append({"room": rid, "dir": direction, "to": [str(target) for target in exits[direction].get("outgoing", ())]})
    return out
