"""The world frame's cell index while the layout places rooms in it (MapLayout.index_world_without, own_world_cells, rooms_at(WORLD);
RectIndex.enter/leave; RoomPositions.move_world_room): which rooms stand on each world cell, the rooms a space holds left out, and a
world room moved with the cells it takes."""
from __future__ import annotations

from bake.room_rules.side_records.geometry import is_equal_approx


def index_world_without(state, held):
    world = {cell: list(there) for cell, there in state.cells.items()}
    for cell in {state.cell(rid) for rid in held}:
        left = [rid for rid in world.get(cell, ()) if rid not in held]
        if left:
            world[cell] = left
        else:
            world.pop(cell, None)
    state.world_cells = world


def world_at(state, cell):
    if state.world_cells is None:
        return state.rooms_at(cell)
    return state.world_cells.get(cell, ())


def enter(cells, rid, under):
    for cell in under:
        there = cells.get(cell, [])
        if rid not in there:
            cells[cell] = there + [rid]


def leave(cells, rid, under):
    for cell in under:
        there = cells.get(cell)
        if there is None or rid not in there:
            continue
        left = [other for other in there if other != rid]
        if left:
            cells[cell] = left
        else:
            del cells[cell]


def move_world_room(state, rid, to, why, centre=None):
    cells = state.world_cells
    leave(cells, rid, state.cells_under(rid))
    state.local[rid] = to
    if centre is None or (is_equal_approx(float(centre[0]), float(to[0])) and is_equal_approx(float(centre[1]), float(to[1]))):
        state.centres.pop(rid, None)
    else:
        state.centres[rid] = centre
    enter(cells, rid, state.cells_under(rid))
    state.moved[rid] = why
