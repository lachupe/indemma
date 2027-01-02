"""FIX.1773: the back of a closed side's bank. A dry room's stand box keeps its land from the bank pass (water_bake.closed_side_banks()),
and began one point behind the bank's crest: the crest stood there as a row of straight-edged shards. Behind each bank the land now comes down
by no more than the bank's own fall, into the box as far as it has to; the room's middle and the lines of its exits keep their
height, and where that leaves too little room the back is steeper, or the drop is shared over the crest and the back (FIX.1788)."""
from __future__ import annotations

import numpy as np

from bake.shared import exit_rule, land_mask, land_samples
from bake.shared.common import f16_down, f16_up
from bake.shared.land_codecs import CUT_EAST, CUT_SOUTH
from bake.water import bank_ways, water_ends

AWAY = {"north": (-1, 0), "south": (1, 0), "west": (0, -1), "east": (0, 1)}
STAND_RIM = 1
TOUCH = 0.0625


def fall_step():
    """The most a bank comes down from one point to the next away from the water: CLOSED_BANK over CLOSED_FALL."""
    from bake.water import water_bake as W
    return W.water_verdict.CLOSED_BANK * W.UNIT / W.CLOSED_FALL


def _crests(shape, box, plates, doc, levels):
    """(room, side, level, J, I, share) of each listed closed side: the points just across the water room's plate, without those on an open way
    (bank_ways.share() 0)."""
    from bake.water import water_verdict as V
    open_at = {}
    for rid, side, perp in doc.get("open_corners") or []:
        open_at.setdefault((str(rid), side), set()).add(perp)
    rows, columns = shape
    for rid, side in V.listed_sides(doc):
        plate, reach = plates.get(rid), (doc.get("rooms") or {}).get(rid)
        if plate is None or reach is None or not (0 < int(reach) < len(levels)):
            continue
        strip = water_ends.strip_across(shape, box, plate, side, open_at.get((rid, side), ()))
        if strip is None:
            continue
        share = bank_ways.share(strip[1], strip[0], doc.get("open_ways"), box)
        yield rid, side, float(levels[int(reach)]), strip[0][share > 0], strip[1][share > 0], share[share > 0]


def _middles(box, plates, doc, exits):
    """{cell (x, y): (the middle in points, [the lines from it to the sides with an exit])} of the dry rooms."""
    from bake.water import water_bake as W
    out = {}
    for rid, plate in plates.items():
        c = plate.get("c")
        if not c or rid in (doc.get("rooms") or {}):
            continue
        ci, cj = (c[0] - box["west"] + 0.5) * W.FINE - 0.5, (box["north"] + 0.5 - c[1]) * W.FINE - 0.5
        lines = [(ci, cj, ci + di * W.FINE / 2.0, cj + dj * W.FINE / 2.0) for side, (dj, di) in AWAY.items() if side in (exits or {}).get(rid, ())]
        out.setdefault((int(round(c[0])), int(round(c[1]))), ((ci, cj), lines))
    return out


def _kept_middle(i, j, box, middles, ways=()):
    """Whether the back stops at (i, j): a dry room's middle, or the line of one of its exits. Beside an open way into the water (ways:
    bank_ways.open_ways()) that line keeps only the way's own width: the land from there to the full bank is the bank's end and gets its back."""
    from bake.water import water_bake as W
    cell = (int(round((i + 0.5) / W.FINE - 0.5 + box["west"])), int(round(box["north"] + 0.5 - (j + 0.5) / W.FINE)))
    if cell not in middles:
        return False
    (ci, cj), lines = middles[cell]
    if np.hypot(i - ci, j - cj) * W.UNIT <= W.CLOSED_HOLD_DISC:
        return True
    if not lines or not W._near_segments(np.float64(i), np.float64(j), lines, W.water_verdict.CHANNEL_HALF / W.UNIT):
        return False
    return not 0.0 < float(bank_ways.share(i, j, ways, box)) < 1.0


def cut_points(cuts):
    """Both ends of every cut edge of `cuts` (cuts.bin): the points of its cliff faces."""
    bits = np.asarray(cuts)
    east, south = (bits & CUT_EAST) > 0, (bits & CUT_SOUTH) > 0
    out = east | south
    out[:, 1:] |= east[:, :-1]
    out[1:] |= south[:-1]
    return out


def land_cuts(world):
    """cuts.bin of a world folder, None where the bake wrote none."""
    return land_samples.load_cuts(world)


def owed(land, box, plates, doc, levels, cores, exits=None, wet=None, keep=None, cuts=None, tight=None):
    """The backs `land` still owes: ({(j, i): height}, [(room, side, points of the side whose bank ends abruptly)], {(room, side): the
    steepest step a point} of the backs that had to be steeper than the bank's fall to leave a middle or an exit's line its height).
    `cores` are the dry rooms' (i0, i1, j0, j1), `exits` {room: the sides with an exit}. `cuts` (cuts.bin): no back moves a cut face.
    `tight` (a list) takes (the line's points, the middle's height, the lowest its top may lie) of each line steeper than CLOSED_BANK a point."""
    return _owed(land, box, doc, wet, _around(land.shape, box, plates, doc, levels, cores, exits, keep, cuts), tight)


def _around(shape, box, plates, doc, levels, cores, exits, keep, cuts):
    """What no back changes: (the dry rooms' stand boxes as a mask, _middles(), the points no back moves, the listed _crests())."""
    stand = np.zeros(shape, bool)
    for i0, i1, j0, j1 in cores:
        stand[max(j0 - STAND_RIM, 0):max(j1 + STAND_RIM + 1, 0), max(i0 - STAND_RIM, 0):max(i1 + STAND_RIM + 1, 0)] = True
    if cuts is not None:
        keep = cut_points(cuts) if keep is None else keep | cut_points(cuts)
    return stand, _middles(box, plates, doc, exits), keep, list(_crests(shape, box, plates, doc, levels))


def _owed(land, box, doc, wet, around, tight=None):
    """owed() of `land` with _around()'s parts."""
    from bake.water import water_bake as W
    from bake.water import water_verdict as V
    rows, columns = land.shape
    stand, middles, keep, crests = around
    fall = fall_step()
    need, bare, stopped = {}, [], {}
    for rid, side, level, J, I, share in crests:
        whole = level + V.CLOSED_BANK - V.step_of(level + V.CLOSED_BANK)
        high = level + V.CLOSED_BANK * (1.0 + W.CLOSED_CREST) + W.water_verdict.step_of(level + V.CLOSED_BANK)
        dj, di = AWAY[side]
        lacking = 0
        for j0, i0, part in zip(J.tolist(), I.tolist(), share.tolist(), strict=True):
            top, low = float(land[j0, i0]), whole if part >= 1.0 else level
            if not low <= top <= high:
                continue
            raised = False
            d, crest = 1, [(j0, i0)]
            while d < 2 * W.FINE:
                j, i = j0 + dj * d, i0 + di * d
                if not (0 <= j < rows and 0 <= i < columns):
                    break
                under = float(land[j, i])
                if under >= top - fall - TOUCH:
                    if not low <= under <= high:
                        break
                    top, d = under, d + 1
                    crest.append((j, i))
                    continue
                path, middle = [], None
                for e in range(d, 2 * W.FINE):
                    j, i = j0 + dj * e, i0 + di * e
                    if not (0 <= j < rows and 0 <= i < columns):
                        break
                    under = float(land[j, i])
                    if under >= top - fall * (len(path) + 1) - TOUCH or under <= level - V.DROP_MOST:
                        break
                    if not stand[j, i] or (wet is not None and wet[j, i]) or (keep is not None and keep[j, i]):
                        break
                    if _kept_middle(i, j, box, middles, doc.get("open_ways")):
                        middle = under
                        break
                    path.append((j, i))
                step = fall
                if middle is not None:
                    step = max(fall, (top - middle) / (len(path) + 1))
                    if step > fall + TOUCH:
                        stopped[(rid, side)] = max(stopped.get((rid, side), 0.0), step)
                    if tight is not None and step > V.CLOSED_BANK:
                        tight.append((crest + path, middle, low))
                    step = min(step, V.CLOSED_BANK)
                for k, (j, i) in enumerate(path, 1):
                    floor, under = top - step * k, float(land[j, i])
                    if under < floor - TOUCH:
                        need[(j, i)] = max(need.get((j, i), under), float(f16_up(floor)))
                        raised = True
                break
            lacking += raised
        if lacking:
            bare.append((rid, side, int(lacking)))
    return need, bare, stopped


def _ease(raised, crests, tight, wet, keep):
    """Lowers `raised` (in place) along owed()'s `tight` lines so that none falls more than CLOSED_BANK a point; a bank's own crest stays.
    Returns the points lowered."""
    from bake.water import water_verdict as V
    floors = {}
    for _, _, level, J, I, share in crests:
        whole = level + V.CLOSED_BANK - V.step_of(level + V.CLOSED_BANK)
        for j, i, part in zip(J.tolist(), I.tolist(), share.tolist(), strict=True):
            if part >= 1.0 and float(raised[j, i]) >= whole - TOUCH:
                floors[(j, i)] = max(floors.get((j, i), whole), whole)
    eased = set()
    for line, middle, low in tight:
        top = max(low, min(float(raised[line[0]]), middle + V.CLOSED_BANK * len(line)))
        step, below = (top - middle) / len(line), middle
        for k, point in reversed(list(enumerate(line))):
            height = max(min(float(f16_up(top - step * k)), float(f16_down(below + V.CLOSED_BANK))), floors.get(point, -np.inf))
            if not ((wet is not None and wet[point]) or (keep is not None and keep[point])) and float(raised[point]) > height:
                raised[point] = f16_up(height)
                eased.add(point)
            below = float(raised[point])
    return eased


def raise_backs(land, box, plates, doc, levels, cores, exits=None, wet=None, keep=None, cuts=None):
    """owed() laid on `land` (in place) until nothing is owed (the walks of two sides cross): {"points", "largest", "sides": the sides that
    lacked one, "steeper": [room, side, step] of the backs a middle or an exit's line made steeper than the bank's fall, "eased":
    how many points of the lines over CLOSED_BANK a point _ease() lowered}."""
    around = _around(land.shape, box, plates, doc, levels, cores, exits, keep, cuts)
    raised = land.copy()
    need, bare, stopped = _owed(raised, box, doc, wet, around)
    sides, before = len(bare), {}
    while need:
        for (j, i), height in need.items():
            before.setdefault((j, i), float(raised[j, i]))
            raised[j, i] = height
        need = _owed(raised, box, doc, wet, around)[0]
    largest = max((float(raised[j, i]) - under for (j, i), under in before.items()), default=0.0)
    tight = []
    _owed(raised, box, doc, wet, around, tight)
    eased = _ease(raised, around[3], tight, wet, around[2])
    stopped = _owed(raised, box, doc, wet, around)[2]
    changed = np.argwhere(raised != land)
    if len(changed):
        (j0, i0), (j1, i1) = changed.min(axis=0), changed.max(axis=0) + 1
        win = slice(j0, j1), slice(i0, i1)
        land_mask.write(land, raised[win], raised[win] != land[win], (j0, j1, i0, i1), np.ones((j1 - j0, i1 - i0), bool))
    return {"points": len(before), "largest": round(largest, 3), "sides": sides, "eased": len(eased),
            "steeper": [[r, w, round(v, 2)] for (r, w), v in sorted(stopped.items(), key=lambda kv: (int(kv[0][0]), kv[0][1]))]}


def exit_sides(rooms):
    """{room: the sides with a way out that leads somewhere} of the surface inputs' map."""
    return {rid: {d for d, targets, flags in r.get("exits") or () if targets and exit_rule.is_exit(flags)} for rid, r in (rooms or {}).items()}


def map_exits():
    """exit_sides() of the default map: for the check of a baked world, which reads no surface inputs."""
    from bake.shared import mapxml
    return exit_sides({str(r.id): {"exits": [(e.dir, e.to, e.flags) for e in r.exits]} for r in mapxml.rooms_of(mapxml.default_map())})
