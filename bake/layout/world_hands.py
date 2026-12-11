"""The world's rooms where the hand puts them (RoomPositions.place_by_hand, apply_world_sizes): a room no space holds moved to the hand's
point, with a stale note where the hand's line was made for a frame or a base cell that moved, then the hand's size, scale and growth to the
north-east, with the world cells it takes."""
from __future__ import annotations

from bake.layout.hand_places import ONE, centre_cell, hand_local, hand_position, hand_scale, hand_shift, hand_size
from bake.layout.map_state import WORLD
from bake.layout.stale_hands import frame_reason, note_stale, stale_entry
from bake.layout.world_index import enter, leave, move_world_room
from bake.room_rules.side_records.geometry import F, is_equal_approx


def place_by_hand(state):
    for rid in sorted(state.hand):
        if rid not in state.rooms or state.frame_of_room(rid) != WORLD:
            continue
        base = state.cell(rid)
        local = hand_local(state, rid)
        if local:
            note_stale(state, rid, local, frame_reason(state, local["frame"]), base, WORLD)
        hand = hand_position(state, rid)
        if not hand or hand["keep"]:
            continue
        if hand["was"] is not None and hand["was"] != base:
            state.base_moved.append(stale_entry(state, rid, hand, "moved_by_map", base, WORLD))
        if all(is_equal_approx(float(hand["exact"][k]), float(base[k])) for k in range(3)):
            continue
        move_world_room(state, rid, hand["at"], {"by": "hand", "rule": "", "evidence": "put here by hand", "from": base, "anchor": ""},
                        (hand["exact"][0], hand["exact"][1]))


def apply_world_sizes(state):
    for rid in state.hand:
        if rid not in state.rooms or state.frame_of_room(rid) != WORLD:
            continue
        size = hand_size(state, rid, WORLD)
        scale = hand_scale(state, rid)
        if scale is not None:
            state.scales[rid] = scale
        shift = hand_shift(state, rid, WORLD)
        if size == ONE and shift == (F(0.0), F(0.0)):
            continue
        before = state.cells_under(rid)
        state.sizes[rid] = size
        if shift != (F(0.0), F(0.0)):
            x, y = state.centre_of(rid)
            centre = (F(x + shift[0]), F(y + shift[1]))
            at = centre_cell(centre, state.cell_of(rid)[2])
            if at != state.cell_of(rid):
                state.local[rid] = at
            state.centres[rid] = centre
        now = state.cells_under(rid)
        leave(state.world_cells, rid, [cell for cell in before if cell not in now])
        enter(state.world_cells, rid, now)
