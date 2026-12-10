"""A room's ways through its four sides, found and hidden (RoomFacts.side_records): the targets, the partner room across and where
along the side the way crosses; `hidden` is the side as a player who has not found its secret doors sees it."""
from __future__ import annotations

from bake.room_rules.room_facts import presentation as p
from bake.room_rules.side_records import geometry

SIDES = p.SIDES


def way_partner(w, rid, side, targets, lists):
    following = lists[side]
    for target in targets:
        if target in following:
            return target
    back = SIDES[(side + 2) % 4]
    for other in following:
        if rid in w.catalogue.exits_of(other).get(back, {}).get("outgoing", ()):
            return other
    return ""


def side_records(w, rid):
    c = w.catalogue
    exits = c.exits_of(rid)
    lists = [w.layout.beside(rid, side) for side in range(4)]
    found, hidden, secrets = [], [], []
    for side in range(4):
        entry = exits.get(SIDES[side], {})
        targets = list(entry.get("outgoing", ()))
        own_secret = bool(entry) and p.secret_door(entry)
        back = SIDES[(side + 2) % 4]
        depends = [[rid, SIDES[side]]] if own_secret else []
        open_back = []
        for other in lists[side]:
            theirs = c.exits_of(other).get(back, {})
            if rid not in theirs.get("outgoing", ()):
                continue
            if p.secret_door(theirs):
                depends.append([other, back])
            else:
                open_back.append(other)
        partner = way_partner(w, rid, side, targets, lists)
        every = {"targets": targets, "partner": partner, "along": geometry.way_along(w, rid, side, targets, partner, lists)}
        found.append(every)
        secrets.append(depends)
        if not depends:
            hidden.append(every)
            continue
        shown = [] if own_secret else targets
        shut = next((t for t in shown if t in lists[side]), "")
        if not shut and open_back:
            shut = open_back[0]
        hidden.append({"targets": shown, "partner": shut, "along": geometry.way_along(w, rid, side, shown, shut, lists)})
    return {"found": found, "hidden": hidden, "secrets": secrets}
