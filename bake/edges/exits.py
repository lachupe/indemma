from __future__ import annotations

from bake.room_rules.room_facts import presentation as p
from bake.room_rules.room_facts.catalogue import DIRECTIONS, SIDES

VERTICAL = ("up", "down")


def room_order(catalogue):
    return sorted(catalogue.rooms, key=int)


def exit_doors_of(step, rid):
    out = {}
    own = step.catalogue.exits_of(rid)
    for direction in DIRECTIONS:
        if direction not in own:
            continue
        entry = own[direction]
        named = p.named_door(step, rid, direction, entry)
        label = p.door_label(named)
        facts = {"secret": p.secret_door(entry), "seamless": p.seamless_door(entry), "delayed": p.delayed_door(entry), "label": label}
        if named.get("name_from"):
            facts["name_from"] = named["name_from"]
        if facts["secret"] or facts["seamless"] or facts["delayed"] or label:
            out["%s:%s" % (rid, direction)] = facts
    return out


def exit_doors(step):
    out = {}
    for rid in room_order(step.catalogue):
        out.update(exit_doors_of(step, rid))
    return out


def unplaced_of(step, rid):
    exits = step.catalogue.exits_of(rid)
    return [{"room": rid, "dir": direction, "to": [str(target) for target in exits[direction].get("outgoing", ())]}
            for direction in sorted(exits) if direction not in SIDES and direction not in VERTICAL and p.visible_exit(exits[direction])]


def unplaced_joined(rows):
    return [row for rid in sorted(rows, key=int) for row in rows[rid]]


def unplaced(step):
    return unplaced_joined({rid: unplaced_of(step, rid) for rid in step.catalogue.rooms})
