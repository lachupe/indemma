"""Rooms where the game draws them (FIX.544): room_reading.load(), each room of the world stood at its drawn cell.

A stage that measures a room's sides, neighbours or the land round it reads the map here, never with room_reading.load(): a room
the hand layer moved (layout_hand.json) was measured at its MMapper cell, so its sides took the kinds of a place it is not drawn in.
tests/test_side_stages_drawn.py holds the side stages to it.
"""
from bake.inputs import room_reading


def load_drawn(path, found_path=None):
    """load(), each room of the world stood at the cell the game draws it in (bake.inputs.spaces.client_spaces() and
    placed_cell(), the positions every land stage stands its rooms at), MMapper's cell kept as `mmapper` (FIX.544). A stage
    that measures a room's sides, neighbours or the land round it reads it here, never load(): a room the hand layer
    moved (layout_hand.json) was measured at its MMapper cell, so its sides took the kinds of a place it is not drawn in
    (Edge of the Valley 2736, moved seven cells, got a bank strip from its old neighbour along its new cliff).
    A room in a local space keeps its MMapper cell, as the land stages keep it."""
    from bake.inputs import spaces
    from bake.shared import mapxml
    rooms = room_reading.load(path)
    _spaces, positions, _rects = spaces.client_spaces(path, None, mapxml.read_map(path), found_path or spaces.FOUND_PATH,
                                                       True, {})
    for rid, cell in positions.items():
        room = rooms.get(int(rid))
        if room is not None:
            room['mmapper'] = list(room['at'])
            room['at'] = [int(cell[0]), int(cell[1]), int(cell[2])]
    return rooms
