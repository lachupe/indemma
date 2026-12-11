"""A rules' cave, house or enclosed space that stands in the world as it is (LayoutPlacement.stands_in_world): entered from the world
by a side, its rooms one storey of single cells laid as their exits say, its box holding no room but its own, not under rock."""
from __future__ import annotations

from bake.layout.map_state import HORIZONTAL, OFFSETS, WORLD
from bake.layout.space_said import footprint_stated, says_display

IN_WORLD_RULES = ("cave", "house", "enclosed")


def tried_in_world(record):
    entry = record["entry"]
    return str(record.get("origin", "")) == "rule" and str(record.get("rule", "")) in IN_WORLD_RULES \
        and not says_display(entry) and "scale" not in entry and not footprint_stated(entry)


def delving(record):
    skies = record.get("found", {}).get("skies", {})
    rock = int(skies.get("underground", 0))
    total = rock + int(skies.get("open", 0)) + int(skies.get("roofed", 0))
    if total > 0:
        return rock * 2 > total
    return str(record.get("kind", "")) in ("cave", "mine")


def cave(record):
    return delving(record) or str(record.get("rule", "")) == "cave"


def _plus(cell, side):
    return (cell[0] + OFFSETS[side][0], cell[1] + OFFSETS[side][1], cell[2] + OFFSETS[side][2])


def _laid_as_said(state, mine, storey):
    taken = set()
    for room in mine:
        cell = state.cell(room)
        if room in state.hand or cell[2] != storey or cell in taken or len(state.rooms_at(cell)) != 1:
            return False
        taken.add(cell)
        for side in range(4):
            for target in state.targets(room, HORIZONTAL[side]):
                if target in mine and state.cell(target) != _plus(cell, side):
                    return False
    return True


def _ground(state, mine, entrance):
    ground, reach = {entrance}, [entrance]
    while reach:
        at = reach.pop()
        for direction in HORIZONTAL:
            for target in state.targets(at, direction):
                if target in mine and target not in ground:
                    ground.add(target)
                    reach.append(target)
    return ground


def stands_in_world(state, record, holder):
    if not tried_in_world(record) or record.get("parent", WORLD) != WORLD:
        return False
    members = record["members"]
    if not members or len(members) != len(record["claimed"]):
        return False
    front = record["front"]
    front_room = str(front.get("room", ""))
    if not front_room or front_room in holder or str(front.get("dir", "")) not in HORIZONTAL:
        return False
    storey = state.cell(front_room)[2]
    entrance = str(front.get("to", ""))
    if entrance not in members or state.cell(entrance) != _plus(state.cell(front_room), HORIZONTAL.index(str(front["dir"]))):
        return False
    mine = {str(room) for room in members}
    if not _laid_as_said(state, mine, storey):
        return False
    cells = [state.cell(room) for room in _ground(state, mine, entrance)]
    low = (min(c[0] for c in cells), min(c[1] for c in cells))
    high = (max(c[0] for c in cells), max(c[1] for c in cells))
    reach = int(state.settings["model_cells"])
    if str(record.get("rule", "")) == "enclosed" and (high[0] - low[0] >= reach or high[1] - low[1] >= reach):
        return False
    for x in range(low[0], high[0] + 1):
        for y in range(low[1], high[1] + 1):
            if any(other not in mine for other in state.rooms_at((x, y, storey))):
                return False
    return not cave(record)
