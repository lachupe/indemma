"""A space's rooms laid in its frame (LayoutPlacement.lay_out, counted_rooms, base_storey, lay_out_perch): the rooms joined level by
level are one storey each, the storey nearest the frame's base first, the others stacked on it along the ways up and down inside (or on
the nearest free level when a way cannot), then the hand's places in the frame, the cells each room takes and the frame's box."""
from __future__ import annotations

from bake.layout.frame_numbers import perch
from bake.layout.hand_places import hand_local, hand_position, take_hand_rect
from bake.layout.map_state import HORIZONTAL, WORLD
from bake.layout.shared_cells import warn_shared_cells
from bake.layout.stale_hands import frame_reason, note_stale, stale_entry
from bake.layout.storey_fit import free_offset, storey_bounds, storey_level, storey_misfit
from bake.room_rules.side_records.geometry import is_equal_approx

LAYOUT_NAMED = "named"
FAR = 1 << 30


def _plus(cell, offset):
    return (cell[0] + offset[0], cell[1] + offset[1], cell[2] + offset[2])


def _minus(cell, offset):
    return (cell[0] - offset[0], cell[1] - offset[1], cell[2] - offset[2])


def nested_in(state, inner, outer):
    seen = set()
    up = inner
    while up != WORLD and up not in seen and up in state.spaces:
        seen.add(up)
        up = str(state.spaces[up].get("parent", WORLD))
        if up == outer:
            return True
    return False


def counted_rooms(state, record):
    entry = record["entry"]
    if str(entry.get("layout", "")) != LAYOUT_NAMED:
        return list(record["members"])
    takers = {str(sid) for sid in entry.get("taken_by", [])}
    held = set(record["members"])
    away = {room: WORLD for room in record["claimed"] if room not in held}
    if away:
        for sid, other in state.spaces.items():
            if sid == record["id"]:
                continue
            for room in other.get("members", []):
                if room in away:
                    away[room] = sid
    return [room for room in record["claimed"]
            if room in held or away[room] in takers or not nested_in(state, away[room], record["id"])]


def base_storey(state, storeys, base):
    best, best_rank = -1, None
    for index, storey in enumerate(storeys):
        nearest = float("inf")
        low = None
        for room in storey:
            cell = state.cell(room)
            if cell[2] == base[2]:
                nearest = min(nearest, ((cell[0] - base[0]) ** 2 + (cell[1] - base[1]) ** 2) ** 0.5)
            if low is None or cell < low:
                low = cell
        if nearest == float("inf"):
            continue
        rank = (nearest, -len(storey), low)
        if best < 0 or rank < best_rank:
            best, best_rank = index, rank
    return best


def _links(state, counted):
    own = set(counted)
    level_links, ways = {}, []
    for room in counted:
        for direction, entry in state.exits(room).items():
            if "EXIT" not in entry["flags"]:
                continue
            for target in entry["outgoing"]:
                if target not in own or target == room:
                    continue
                if direction in HORIZONTAL:
                    level_links.setdefault(room, []).append(target)
                    level_links.setdefault(target, []).append(room)
                elif direction in ("up", "down"):
                    ways.append((room, target, 1 if direction == "up" else -1))
    return level_links, ways


def _storeys(counted, level_links):
    storey_of, storeys = {}, []
    for room in counted:
        if room in storey_of:
            continue
        index = len(storeys)
        group = [room]
        storey_of[room] = index
        head = 0
        while head < len(group):
            for other in level_links.get(group[head], ()):
                if other not in storey_of:
                    storey_of[other] = index
                    group.append(other)
            head += 1
        storeys.append(group)
    return storey_of, storeys


class _Stack:
    def __init__(self, state, storeys, storey_of, joins):
        self.state, self.storeys, self.storey_of, self.joins = state, storeys, storey_of, joins
        self.cells, self.taken, self.placed, self.fallbacks = {}, {}, set(), []

    def put(self, index, offset):
        self.placed.add(index)
        for room in self.storeys[index]:
            cell = _plus(self.state.cell(room), offset)
            self.cells[room] = cell
            self.taken.setdefault(cell, room)

    def stack_from(self, start):
        state, cells = self.state, self.cells
        queue, head = [start], 0
        while head < len(queue):
            here = queue[head]
            head += 1
            for start_room, end_room, rise in self.joins.get(here, ()):
                leaves = self.storey_of[start_room] == here
                after = self.storey_of[end_room] if leaves else self.storey_of[start_room]
                if after in self.placed:
                    continue
                if leaves:
                    offset = _minus(_plus(cells[start_room], (0, 0, rise)), state.cell(end_room))
                else:
                    offset = _minus(_minus(cells[end_room], (0, 0, rise)), state.cell(start_room))
                storey, joins = self.storeys[after], self.joins.get(after, [])
                reason = storey_misfit(state, storey, offset, self.taken, cells, joins)
                if not reason:
                    self.put(after, offset)
                else:
                    fallback = free_offset(state, storey, self.taken, storey_level(state, storey, cells, joins, offset[2]),
                                           storey_bounds(state, storey, cells, joins))
                    self.put(after, fallback)
                    self.fallbacks.append({"rooms": list(storey), "reason": reason, "level": fallback[2]})
                queue.append(after)


def _hand_places(state, record, members, cells):
    exacts = {}
    sid = record["id"]
    for room in members:
        hand = hand_position(state, room)
        local = hand_local(state, room)
        if local:
            if local["frame"] == sid:
                hand = local
            else:
                note_stale(state, room, local, frame_reason(state, local["frame"]), cells[room], sid)
        if not hand or hand["keep"]:
            continue
        if hand["frame"] != sid:
            note_stale(state, room, hand, frame_reason(state, hand["frame"]), cells[room], sid)
            continue
        if hand["was"] is not None and hand["was"] != cells[room]:
            state.base_moved.append(stale_entry(state, room, hand, "moved_by_map", cells[room], sid))
        if all(is_equal_approx(float(hand["exact"][k]), float(cells[room][k])) for k in range(3)):
            continue
        state.stacked[room] = cells[room]
        state.moved[room] = {"by": "hand", "rule": "", "evidence": "put here by hand", "from": cells[room], "anchor": ""}
        exacts[room] = hand["exact"]
        cells[room] = hand["at"]
    return exacts


def _grow(box, cell):
    low, high = box
    return (tuple(min(a, b) for a, b in zip(low, cell)), tuple(max(a, b) for a, b in zip(high, cell)))


def lay_out(state, record):
    members = list(record["members"])
    counted = counted_rooms(state, record)
    record["open"] = perch(record)
    if record["open"]:
        lay_out_perch(state, record, members)
        return
    level_links, ways = _links(state, counted)
    storey_of, storeys = _storeys(counted, level_links)
    first = base_storey(state, storeys, record["frame"]["base"])
    if first > 0:
        storeys.insert(0, storeys.pop(first))
        for index, storey in enumerate(storeys):
            for room in storey:
                storey_of[room] = index
    joins = {}
    for way in ways:
        low, high = storey_of[way[0]], storey_of[way[1]]
        if low == high:
            continue
        for index in (low, high):
            joins.setdefault(index, []).append(way)
    stack = _Stack(state, storeys, storey_of, joins)
    if first >= 0:
        stack.put(0, (0, 0, 0))
        stack.stack_from(0)
    for index in range(len(storeys)):
        if index in stack.placed:
            continue
        stack.put(index, free_offset(state, storeys[index], stack.taken))
        stack.fallbacks.append({"rooms": list(storeys[index]), "reason": "no way inside the space joins it to the entrance's storey"})
        stack.stack_from(index)
    cells, fallbacks = stack.cells, stack.fallbacks
    exacts = _hand_places(state, record, members, cells)
    frame_cells = {}
    box = ((FAR, FAR, FAR), (-FAR, -FAR, -FAR))
    for room in members:
        cell = take_hand_rect(state, room, record["id"], cells[room], exacts.get(room))
        cells[room] = cell
        state.local[room] = cell
        for part in state.cells_under(room):
            frame_cells.setdefault(part, []).append(room)
            box = _grow(box, part)
    if len(counted) != len(members):
        held = set(members)
        for room in counted:
            if room not in held:
                box = _grow(box, cells[room])
        fallbacks = [row for row in fallbacks if any(room in held for room in row["rooms"])]
    warn_shared_cells(state, record["id"], frame_cells)
    state.frame_cells[record["id"]] = frame_cells
    record["fallbacks"] = fallbacks
    record["box"] = {"low": box[0], "high": box[1]}
    front_to = str(state.front_ways.get(record["id"], {}).get("to", ""))
    record["front_level"] = cells[front_to][2] if front_to in cells and front_to in members else record["frame"]["base"][2]
    record["storeys"] = len(storeys)


def lay_out_perch(state, record, members):
    frame = record["frame"]
    base = tuple(frame["base"])
    toward = tuple(frame.get("toward", (1, 0, 0)))
    foot = next((room for room in members if state.cell(room) == base), "")
    others = [room for room in members if room != foot]
    cells = {foot: base} if foot else {}
    for index, room in enumerate(others):
        cells[room] = tuple(b + t * (index + 1) for b, t in zip(base, toward))
    frame_cells = {}
    box = ((FAR, FAR, FAR), (-FAR, -FAR, -FAR))
    for room in members:
        cell = cells[room]
        state.local[room] = cell
        frame_cells[cell] = [room]
        box = _grow(box, cell)
    state.frame_cells[record["id"]] = frame_cells
    record["fallbacks"] = []
    record["box"] = {"low": box[0], "high": box[1]}
    record["front_level"] = base[2]
    record["storeys"] = 1


def lay_out_spaces(state):
    for sid, record in state.spaces.items():
        lay_out(state, record)
        for room in record["members"]:
            state.frame_of[room] = sid
