"""Where a storey of a space stands against the storeys already laid (Storeys.storey_misfit, storey_level, misdirected, storey_bounds,
free_offset): whether an offset puts its rooms on another's cell or its ways out of line, the level its ways vote for, the levels its ways
allow and the nearest free level."""
from __future__ import annotations

ONE_LEVEL_NEAR = 3
UNBOUNDED = 1 << 20


def _plus(cell, offset):
    return (cell[0] + offset[0], cell[1] + offset[1], cell[2] + offset[2])


def _lift(cell, level):
    return (cell[0], cell[1], cell[2] + level)


def storey_misfit(state, storey, offset, taken, cells, joins):
    own = set(storey)
    for room in storey:
        cell = _plus(state.cell(room), offset)
        if cell in taken:
            return "%s would stand in the cell of %s" % (state.room_name(room), state.room_name(taken[cell]))
    for start, end, rise in joins:
        if start in own and end in cells:
            from_cell, to_cell = _plus(state.cell(start), offset), cells[end]
        elif end in own and start in cells:
            from_cell, to_cell = cells[start], _plus(state.cell(end), offset)
        else:
            continue
        if to_cell != _lift(from_cell, rise):
            return "the way %s from %s does not come out %s it" % ("up" if rise > 0 else "down", state.room_name(start),
                                                                 "over" if rise > 0 else "under")
    return ""


def _outward(own, cells, joins):
    for start, end, rise in joins:
        if start in own and end not in own and end in cells:
            yield start, cells[end], rise, True
        elif end in own and start not in own and start in cells:
            yield end, cells[start], rise, False


def storey_level(state, storey, cells, joins, first):
    own = set(storey)
    votes = {first: 0}
    for inside, outside, rise, leaves in _outward(own, cells, joins):
        level = outside[2] - rise - state.cell(inside)[2] if leaves else outside[2] + rise - state.cell(inside)[2]
        votes[level] = votes.get(level, 0) + 1
    best = first
    for level, count in votes.items():
        if count > votes[best]:
            best = level
    low, high = storey_bounds(state, storey, cells, joins)
    if low <= high:
        return min(max(best, low), high)
    chosen, least = best, float("inf")
    for level in range(high, low + 1):
        cost = misdirected(state, own, cells, joins, level)
        if cost < least - 0.001 or (abs(cost - least) <= 0.001 and abs(level - best) < abs(chosen - best)):
            least, chosen = cost, level
    return chosen


def misdirected(state, own, cells, joins, level):
    cost = 0.0
    for inside, outside, rise, leaves in _outward(own, cells, joins):
        here = _lift(state.cell(inside), level)
        from_cell, to_cell = (here, outside) if leaves else (outside, here)
        climb = (to_cell[2] - from_cell[2]) * rise
        if climb > 0:
            continue
        if climb == 0 and max(abs(to_cell[0] - from_cell[0]), abs(to_cell[1] - from_cell[1])) <= ONE_LEVEL_NEAR:
            cost += 0.75
        else:
            cost += 2.0
    return cost


def storey_bounds(state, storey, cells, joins):
    own = set(storey)
    low, high = -UNBOUNDED, UNBOUNDED
    for inside, outside, rise, leaves in _outward(own, cells, joins):
        level = outside[2] - state.cell(inside)[2]
        if (rise > 0) == leaves:
            high = min(high, level - 1)
        else:
            low = max(low, level + 1)
    return low, high


def free_offset(state, storey, taken, level=0, bounds=(-UNBOUNDED, UNBOUNDED)):
    levels = int(state.settings["storey_levels"])
    low, high = bounds
    if low > high:
        low, high = high, low
    bounded = low > -UNBOUNDED or high < UNBOUNDED
    start = min(max(level, low), high) if bounded else level
    reach = levels * 2 + 1 if not bounded else levels * 2 + 1 + len(taken) * 2
    for k in range(reach):
        step = 0 if k == 0 else (k + 1) // 2 * (1 if k % 2 == 1 else -1)
        at = start + step
        if bounded and (at < low or at > high):
            continue
        if not any(_lift(state.cell(room), at) in taken for room in storey):
            return (0, 0, at)
    return (0, 0, level + levels + 1)
