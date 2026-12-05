"""The bake's one solver primitive (BAKE.11): weighted Gauss-Seidel over the room graph, and the clamp of steps. The first solve, the
listen of the silent rooms, an area's relax, the room readings' pass and the story's solve each express their inputs to it and own no
sweep loop of their own. The arithmetic is the loops' own, in the same order, so each stage's numbers are what they were (the
release trial's compare.py holds it).

Three entry points over the same node update (a node's value is the weighted mean of what its springs want and its anchor):

- `gauss_seidel()`: sweeps over a fixed order, an optional tie of nodes that move as one unit, until the sweeps are used or the
  largest change is under the tolerance (the first solve, `listen`, an area's relax);
- `active_set()`: sweeps over the nodes that were touched last sweep, with a clamp to a range, frozen nodes and inequality springs
  that weigh only while broken (the room readings' pass and the story's solve; the story's C kernel, `SweepsKernel`, runs the same
  sweeps and is used where it built);
- `clamp_steps()`: each edge brought within its limit by moving its ends, a held end not moving (or, `rising`, only where its upper
  end stands too far over its lower: the river's falls);
- `settle()`: each node brought into a window its callback reads from the nodes round it, swept until none moves (the silent
  rooms' step limits, the story's dips).

The heights' grid and the stop of their spread (ADR 0260, FEAT.518; the user: "We likely need a way to stop spread when changes drip
below certain threshold"): a height leaves its solve on a grid of 1/GRID unit (`on_grid()`, the one owner); a part of the graph is
solved by itself with its own stop (`parts()`, `gauss_seidel(per_part=True)`); an edit can be solved locally from the stored heights in a
window grown until its rim moves less than the threshold (`local_solve()`); two heights pieces are the same when no value moved by the
threshold (`same_heights()`); an incremental result is the cold one's when no value differs by more than the deviation margin
(`same_holding()`, `drift()`; the user: "same holding given threshold and deviations margin").
"""
from __future__ import annotations

import collections
import heapq
import math
import time

import numpy as np

GRID = 1024                     # a height leaves its solve on a grid of 1/GRID unit (0.98 mm): exact in binary floats, no decimal ties
THRESHOLD = 1.0 / GRID          # the threshold: a change under it does not spread (local_solve()'s rim) and is no change (same_heights())
SLOPE_GRID = 8192               # a room plane's two slopes (units a unit) on 1/SLOPE_GRID
DEVIATION_MARGIN = 3.0 / GRID   # the largest |incremental - cold| of one height that still holds as the same (same_holding()), measured
                                # on the first solve (FEAT.518 probe): 15 one-room edits at most 3 steps, ten edits in a row at most 2
SLOPE_MARGIN = 8.0 / SLOPE_GRID  # the same for a room plane's slope (same_planes_holding()): B2's one-room edit, incremental against cold, moved
                                # two slopes by 7 steps of 1/8192 (under 2 mm over a room's half width), the heights by at most 2/1024
STEP_BAND = DEVIATION_MARGIN    # the dead band round a step limit where a yes/no test picks which steps a later solve holds (story_enforce()'s
                                # kept steps): a step within it of its limit is on the limit (kept), the same in every run; the first solve's
                                # clamps leave many steps exactly at their limit, where the grid's step would flip the test (the user: "go
                                # with bands"). Never round a continuous move (the clamps, the rivers' profile): a band there would add a jump
STORY_WAKE = 1e-6               # the story's sweeps wake a room that moved more than this (story_solve()); at 1e-4 the sweeps stalled where the
                                # wake stopped, and an edit's one grid step moved a statement's rooms by 0.5 (FEAT.518 probe, the bank edit)
STEP_TIE = 1e-6                 # a release's (cold) kept-steps test: within its limit to float noise (BAKE.21), as before ADR 0260's bands
STORY_TOLERANCE_COLD = 1e-4     # a release's story sweeps wake a room that moved more than this, as before
TRIAL = False                   # the stored-state trial mode (world_bake --solve-states): the bands and STORY_WAKE protect only it; a
                                # release always starts clean (the user: "we always start clean, from clean inputs. Changes only manifest
                                # themself from the first and further steps, when they arise"), so its cold result keeps the old tests
STOP = THRESHOLD / 16           # a local window's or a part's sweeps stop when no node moved by this much: the rest of the error is about
                                # the last move times rate/(1 - rate), 4 here, so the stop is under a quarter of the grid step


def gauss_seidel(order, value, around, anchors, *, ties=None, sweeps=1, tolerance=None, mean=False, divide_by=None):
    """Weighted Gauss-Seidel sweeps over `order`, in place in `value`.

    `around[i]`: [(j, target, weight)], the springs of node i: it wants to stand `target` over j (value[j] - target), pulled with `weight`.
    `anchors[i]`: (weight, target): the node's pull to a value of its own (the prior). `ties`: {node: unit}, each unit [(node, offset)]
    that moves as one (base + offset; a unit's springs to its own members are left out); a node with no tie stands alone.
    `mean` (without ties; `anchors` unused): a node is the weighted mean of its springs alone, each sum Python's (compensated)
    sum() -- the story's silent rooms, which move with the rooms round them -- or, with `divide_by[i]`, its springs' sum divided by
    that number in place of their weights' (a leaky mean: the river's spread, whose rooms take less than the mean round them).
    Stops after `sweeps` sweeps, or at the first whose largest change is under `tolerance` (None: all of them are made).
    Returns (the sweeps made, the last sweep's largest change)."""
    made, most = 0, 0.0
    for made in range(1, sweeps + 1):
        most = 0.0
        if mean:
            for i in order:
                springs = around[i]
                total = sum(weight * (value[j] - aim) for j, aim, weight in springs)
                new = total / (sum(weight for _, _, weight in springs) if divide_by is None else divide_by[i])
                most = max(most, abs(new - value[i]))
                value[i] = new
        elif ties is None:
            for i in order:
                weight_sum, target = anchors[i]
                total = weight_sum * target
                for j, aim, weight in around[i]:
                    total += weight * (value[j] - aim)
                    weight_sum += weight
                new = total / weight_sum
                most = max(most, abs(new - value[i]))
                value[i] = new
        else:
            done = set()
            for i in order:
                if i in done:
                    continue
                unit = ties.get(i) or [(i, 0.0)]
                total = weight_sum = 0.0
                mine = {room for room, _ in unit} if len(unit) > 1 else None
                for room, offset in unit:
                    pull, target = anchors[room]
                    total += pull * (target - offset)
                    weight_sum += pull
                    for j, aim, weight in around[room]:
                        if mine is not None and j in mine:
                            continue
                        total += weight * (value[j] - aim - offset)
                        weight_sum += weight
                base = total / weight_sum
                for room, offset in unit:
                    most = max(most, abs(base + offset - value[room]))
                    value[room] = base + offset
                    done.add(room)
        if tolerance is not None and most < tolerance:
            break
    return made, most


def active_set(dirty, value, around, pull, weight, low, high, *, passes, tolerance, key, frozen=(), bound=None, push=0.0, slack=0.0, wake=None,
               start=None, wanted=None):
    """Gauss-Seidel sweeps over the nodes touched by the sweep before, in place in `value` (a node missing from it stands at 0.0).

    `dirty`: the nodes of the first sweep, in order. A node's new value: (pull[i] + sum of w * (value[m] + c) over around[i]
    = [(m, w, c)], and over bound[i] = [(m, need, side, factor)] the aim `need` past a step, taken only where the step is short (side
    > 0: i over m; < 0: m over i), with weight `push * factor`; `slack`: how far past the step it aims) divided by the weights, clamped to [low[i], high[i]] (numbers or
    mappings). `frozen` nodes are not moved. A node that moved by more than `tolerance` touches itself, its springs' and its bounds'
    nodes (or `wake[i]`, when given); the next sweep takes the touched ones sorted by `key`. `start` and `wanted`: where a node was
    clamped, `wanted[i]` is what it would have moved by (start[i] taken off), dropped again when it is not.
    Stops when none is touched or after `passes` sweeps. Returns (the sweeps made, the nodes still dirty)."""
    bound = bound if bound is not None else {}
    lows = low if hasattr(low, "__getitem__") else collections.defaultdict(lambda: low)
    highs = high if hasattr(high, "__getitem__") else collections.defaultdict(lambda: high)
    sweeps = 0
    while dirty and sweeps < passes:
        sweeps += 1
        touched = set()
        for n in dirty:
            if n in frozen:
                continue
            total, weights = pull.get(n, 0.0), weight[n]
            for m, wt, c in around.get(n, ()):
                total += wt * (value.get(m, 0.0) + c)
                weights += wt
            for m, need, side, factor in bound.get(n, ()):
                aim = need + slack
                if side > 0 and value[n] - value[m] < aim:
                    total += push * factor * (value[m] + aim)
                    weights += push * factor
                elif side < 0 and value[m] - value[n] < aim:
                    total += push * factor * (value[m] - aim)
                    weights += push * factor
            aim_n = total / weights
            new = max(lows[n], min(highs[n], aim_n))
            if wanted is not None:
                if new != aim_n:
                    wanted[n] = aim_n - start[n]
                else:
                    wanted.pop(n, None)
            if abs(new - value.get(n, 0.0)) > tolerance:
                if wake is not None:
                    touched.update(wake[n])
                else:
                    touched.add(n)
                    touched.update(m for m, _, _ in around.get(n, ()))
                    touched.update(m for m, _, _, _ in bound.get(n, ()))
            value[n] = new
        dirty = sorted(touched, key=key)
    return sweeps, dirty


def clamp_steps(height, steps, *, slack=0.0, passes=400, rising=False):
    """Each step brought within its limit: for (a, b, limit, held_a, held_b) in `steps`, where b stands more than `limit` (+ `slack`)
    over or under a, the excess is taken off by moving the ends half each, or the free end the whole of it where the other is held
    (both held: left). `rising`: only where b stands over a, the excess (b - a - limit) taken off where it is over `slack` (a river's
    fall: b the room above, a the room below). Swept in order, in place in `height`, until a sweep moves nothing or `passes` sweeps
    were made. Returns (the sweeps made, the largest excess the last sweep took off: 0.0 when it moved nothing).

    Each sweep visits only the steps an end of which moved since the step was last looked at (R2-C): a step whose two heights are
    as they were when it was last looked at does nothing again, so the visited steps, in the same order, do exactly what the full
    sweep does (the same bits, the same sweeps made)."""
    at = collections.defaultdict(list)          # node -> the indices of its steps, rising
    for k, step in enumerate(steps):
        at[step[0]].append(k)
        if step[1] != step[0]:
            at[step[1]].append(k)
    made, worst = 0, 0.0
    current = list(range(len(steps)))           # sorted: a valid heap
    for made in range(1, passes + 1):
        moved, worst = False, 0.0
        queued, later = set(current), set()
        heap = current
        while heap:
            k = heapq.heappop(heap)
            a, b, limit, held_a, held_b = steps[k]
            d = height[b] - height[a]
            if rising:
                excess = d - limit
                if not excess > slack or (held_a and held_b):
                    continue
            elif abs(d) > limit + slack:
                if held_a and held_b:
                    continue
                excess = (abs(d) - limit) * (1 if d > 0 else -1)
            else:
                continue
            if held_a:
                height[b] -= excess
                ends = (b,)
            elif held_b:
                height[a] += excess
                ends = (a,)
            else:
                height[a] += excess / 2
                height[b] -= excess / 2
                ends = (a, b)
            worst = max(worst, abs(excess))
            moved = True
            for node in ends:
                for j in at[node]:
                    if j > k:
                        if j not in queued:
                            queued.add(j)
                            heapq.heappush(heap, j)
                    else:
                        later.add(j)
        if not moved:
            break
        current = sorted(later)
    return made, worst


def settle(order, value, window, *, passes, tolerance=0.0):
    """Each node of `order` brought into its window, in place in `value`: `window(i)` gives (low, high) from the nodes round it as they
    now stand; the node is clamped into it, or stands half way between the two where low is over high (the rooms round it further
    apart than its steps allow). It moves only where that is more than `tolerance` away. Swept in order until a sweep moves nothing or
    `passes` sweeps were made. Returns the sweeps made."""
    made = 0
    for made in range(1, passes + 1):
        moved = False
        for i in order:
            low, high = window(i)
            new = (low + high) / 2 if low > high else min(max(value[i], low), high)
            if abs(new - value[i]) > tolerance:
                value[i] = new
                moved = True
        if not moved:
            break
    return made


class SweepsKernel:
    """story_solve()'s sweeps in C (bake/story_sweeps.c through bake/native.py, FEAT.107): the solve's dicts as arrays over the nodes in
    the order sorted(key=str), run() sweeps them as the Python loop does and writes `x` and `wanted` back (the dict's order too). make()
    is None without a compiler or where its build failed (the report's `kernel` and `kernel_why` say so; MUME_BAKE_NATIVE=off runs the Python
    loop; tests.test_bake_speedups StorySweeps holds the two equal)."""

    @classmethod
    def make(cls, members, x, anchor_pull, anchor_sum, start, cap, frozen, adjacent, bound, slack, wanted):
        from bake import native
        fn = native.story_sweeps()
        return None if fn is None else cls(fn, members, x, anchor_pull, anchor_sum, start, cap, frozen, adjacent, bound, slack, wanted)

    def __init__(self, fn, members, x, anchor_pull, anchor_sum, start, cap, frozen, adjacent, bound, slack, wanted):
        self.fn, self.x, self.wanted = fn, x, wanted
        self.order = sorted(members, key=str)
        index = {n: k for k, n in enumerate(self.order)}
        self.index = index
        count = len(self.order)
        f64 = lambda values: np.ascontiguousarray(np.array(values, np.float64))
        self.xs = f64([x[n] for n in self.order])
        self.pull = f64([anchor_pull[n] for n in self.order])
        self.sums = f64([anchor_sum[n] for n in self.order])
        self.low = f64([start[n] - cap[n] for n in self.order])
        self.high = f64([start[n] + cap[n] for n in self.order])
        self.start = f64([start[n] for n in self.order])
        self.frozen = np.array([n in frozen for n in self.order], np.uint8)

        def csr(rows, width):
            pointer, columns = [0], [[] for _ in range(width)]
            for n in self.order:
                for row in rows.get(n, ()):
                    for k in range(width):
                        columns[k].append(row[k])
                pointer.append(len(columns[0]))
            return np.array(pointer, np.int64), columns
        self.sp_ptr, (m, wt, c) = csr(adjacent, 3)
        self.sp_m, self.sp_w, self.sp_c = np.array([index[v] for v in m], np.int64), f64(wt), f64(c)
        self.bd_ptr, (m, need, side, factor) = csr(bound, 4)
        self.bd_m, self.bd_side, self.bd_factor = np.array([index[v] for v in m], np.int64), np.array(side, np.int8), f64(factor)
        self.bd_aim = f64([value + slack for value in need])         # aim = need + slack, as the loop adds it
        near = {n: [n] + [r[0] for r in adjacent.get(n, ())] + [r[0] for r in bound.get(n, ())] for n in self.order}
        self.nr_ptr, (m,) = csr({n: [(v,) for v in near[n]] for n in self.order}, 1)
        self.nr_m = np.array([index[v] for v in m], np.int64)
        self.dirty = np.zeros(count, np.int64)
        self.flag = np.array([n in wanted for n in self.order], np.uint8)
        self.value = f64([wanted.get(n, 0.0) for n in self.order])
        self.seq = np.zeros(count, np.int64)
        for k, n in enumerate(wanted):
            self.seq[index[n]] = k
        self.counter = np.array([len(wanted)], np.int64)

    def run(self, dirty, w, tolerance, passes):
        """The sweeps from `dirty` (nodes sorted as the loop sorts them) until none is dirty or `passes`; returns their count."""
        ptr = lambda a: a.ctypes.data
        self.dirty[:len(dirty)] = [self.index[n] for n in dirty]
        sweeps = self.fn(len(self.order), ptr(self.xs), ptr(self.pull), ptr(self.sums), ptr(self.low), ptr(self.high), ptr(self.start),
                         ptr(self.frozen), ptr(self.sp_ptr), ptr(self.sp_m), ptr(self.sp_w), ptr(self.sp_c), ptr(self.bd_ptr), ptr(self.bd_m),
                         ptr(self.bd_aim), ptr(self.bd_side), ptr(self.bd_factor), ptr(self.nr_ptr), ptr(self.nr_m), ptr(self.dirty),
                         len(dirty), float(w), float(tolerance), int(passes), ptr(self.flag), ptr(self.value), ptr(self.seq), ptr(self.counter))
        if sweeps < 0:
            raise MemoryError("story_sweeps")
        for k, n in enumerate(self.order):
            self.x[n] = float(self.xs[k])
        self.wanted.clear()
        for k in sorted(np.nonzero(self.flag)[0].tolist(), key=lambda k: int(self.seq[k])):
            self.wanted[self.order[k]] = float(self.value[k])
        return int(sweeps)


def grid_value(value, grid=GRID):
    """One number on the grid of 1/`grid`: round half up, the same in Python and numpy."""
    return math.floor(value * grid + 0.5) / grid


def on_grid(values, grid=GRID):
    """Heights as they leave a solve, on the grid of 1/`grid` unit, in place: a dict's values or a float array; returns `values`.
    The one owner of rounding a height (tests/test_height_grid.py forbids another): idempotent, and a float16 floor (the game's) of one
    unit or more is on it already, float16's step being 1/1024 or coarser there."""
    if isinstance(values, np.ndarray):
        np.floor(values * grid + 0.5, out=values)
        values /= grid
        values += 0.0                       # (a -0 becomes 0: the same height is the same bytes, a land block read back is the blended one)
        return values
    for key, value in values.items():
        values[key] = math.floor(value * grid + 0.5) / grid
    return values


def same_heights(old, new, threshold=THRESHOLD):
    """Option 4, the tolerance compare of a heights piece (heights, planes, reach levels; never another kind): the same rooms, and no
    value moved by `threshold` or more. Values are numbers or a plane's (h, gx, gy): its h against
    the threshold, its slopes against the threshold scaled to their grid (1/SLOPE_GRID at the default)."""
    if old.keys() != new.keys():
        return False
    for key, a in old.items():
        b = new[key]
        if isinstance(a, (tuple, list)):
            slope = threshold * GRID / SLOPE_GRID
            if abs(a[0] - b[0]) >= threshold or any(abs(x - y) >= slope for x, y in zip(a[1:], b[1:])):
                return False
        elif abs(a - b) >= threshold:
            return False
    return True


def drift(incremental, cold, margin=DEVIATION_MARGIN, threshold=THRESHOLD, edited=None):
    """The drift report of an incremental result against the cold one, {room: height} each: the rooms of one only, the largest
    difference, how many differ at all, by the threshold or more and by more than the margin, and the worst rooms. `edited` (the rooms
    the edit changed in the cold result, when known): how many over the margin lie outside them ("over_margin_outside")."""
    keys = incremental.keys() & cold.keys()
    d = sorted(((abs(incremental[k] - cold[k]), k) for k in keys if incremental[k] != cold[k]), reverse=True)
    report = {"rooms": len(keys), "one_side_only": len(incremental.keys() ^ cold.keys()), "max": d[0][0] if d else 0.0,
              "differ": len(d), "at_threshold": sum(1 for v, _ in d if v >= threshold), "over_margin": sum(1 for v, _ in d if v > margin),
              "worst": [(k, v) for v, k in d[:8]], "threshold": threshold, "margin": margin}
    if edited is not None:
        report["over_margin_outside"] = sum(1 for v, k in d if v > margin and k not in edited)
    return report


def same_holding(incremental, cold, margin=DEVIATION_MARGIN, threshold=THRESHOLD):
    """The safety net (the user: "same holding given threshold and deviations margin"): an incremental result is the cold one when both
    hold the same rooms and no height differs by more than `margin`. Returns (holds, drift())."""
    report = drift(incremental, cold, margin, threshold)
    return report["one_side_only"] == 0 and report["over_margin"] == 0, report


def same_planes_holding(incremental, cold, margin=DEVIATION_MARGIN, slope_margin=SLOPE_MARGIN):
    """same_holding() for room planes {room: (h, gx, gy)}: h within `margin`, each slope within `slope_margin`. Returns (holds,
    {"h": drift(), "gx": drift(), "gy": drift()})."""
    reports = {}
    for k, part in enumerate(("h", "gx", "gy")):
        reports[part] = drift({i: v[k] for i, v in incremental.items()}, {i: v[k] for i, v in cold.items()},
                              margin if k == 0 else slope_margin, THRESHOLD if k == 0 else 1.0 / SLOPE_GRID)
    return all(r["one_side_only"] == 0 and r["over_margin"] == 0 for r in reports.values()), reports


def near_tie(excess, band=STEP_BAND):
    """A yes/no test against a limit within the dead band: |excess| (the value less its limit) no more than `band`."""
    return abs(excess) <= band


def step_band():
    """The band of a step-limit or story-bound test: STEP_BAND in the trial mode, else none (STEP_TIE for the kept steps' float noise)."""
    return STEP_BAND if TRIAL else STEP_TIE


def story_wake():
    """The story sweeps' wake tolerance: STORY_WAKE in the trial mode, else the release's STORY_TOLERANCE_COLD."""
    return STORY_WAKE if TRIAL else STORY_TOLERANCE_COLD


def stands(gap, need, band=None):
    """A yes/no test whether a story bound stands (a face, a canyon wall, a hand drop: `gap` at least `need`), with the dead band: a gap
    within `band` under `need` stands, the same in every run (ADR 0260; the bank-exit probe's face 6238-6283 at 4.5495 vs 4.5503
    against 4.55 put one more row in the story's solve and moved its rooms 0.2). Outside the trial mode no band: gap >= need."""
    return gap >= need - (band if band is not None else (STEP_BAND if TRIAL else 0.0))


def parts(order, around):
    """The connected parts of `order` through the springs `around[i]` = [(j, ...)] between nodes of `order` (a spring to a node outside
    it joins nothing): lists in `order`'s order, the parts by their first node."""
    member = set(order)
    seen, out = {}, []
    for start in order:
        if start in seen:
            continue
        part, stack = len(out), [start]
        seen[start] = part
        while stack:
            i = stack.pop()
            for spring in around.get(i, ()) if hasattr(around, "get") else around[i]:
                j = spring[0]
                if j in member and j not in seen:
                    seen[j] = part
                    stack.append(j)
        out.append([])
    for i in order:
        out[seen[i]].append(i)
    return out


def gauss_seidel_parts(order, value, around, anchors, *, tolerance, sweeps, **options):
    """Option 2: gauss_seidel() over each connected part of `order` by itself, each with its own stop under `tolerance`, so the
    sweeps one part needs do not depend on another (a stop on the whole map's largest change would carry an edit to every part).
    Returns (the most sweeps a part made, the largest last change)."""
    made = most = 0.0
    for part in parts(order, around):
        m, w = gauss_seidel(part, value, around, anchors, sweeps=sweeps, tolerance=tolerance, **options)
        made, most = max(made, m), max(most, w)
    return int(made), most


def _grow(window, around, frontier, rings):
    for _ in range(rings):
        further = []
        for i in frontier:
            for spring in around[i]:
                j = spring[0]
                if j not in window:
                    window.add(j)
                    further.append(j)
        frontier = further
    return window


def local_solve(order, value, around, anchors, stored, *, changed=(), threshold=THRESHOLD, stop=STOP, rings=2, sweeps=5000, rounds=64):
    """Option 1, the incremental solve: `value` (in place) starts from `stored` (the last bake's heights, on the grid) and only a window
    round the changed nodes is relaxed (gauss_seidel(), the nodes outside it held at their stored values), grown by `rings` round each
    node of its rim (a node with a spring out of the window) that moved by `threshold` or more, until none does. The changed nodes: `changed`,
    the nodes with no stored value (they start at their anchor's target) and the nodes whose own update from the stored values is
    `threshold` or more (an exit or a prior that moved; the grid's own residue is under it). Sweeps stop at `stop` (option 2, the window's
    own). Returns the report: seeds, window, rounds, sweeps, seconds."""
    began = time.monotonic()
    rank = {i: k for k, i in enumerate(order)}
    for i in order:
        value[i] = stored[i] if i in stored else anchors[i][1]
    seeds = {i for i in changed if i in rank} | {i for i in order if i not in stored}
    for i in order:
        if i in seeds:
            continue
        weight_sum, target = anchors[i]
        total = weight_sum * target
        for j, aim, weight in around[i]:
            total += weight * (value[j] - aim)
            weight_sum += weight
        if abs(total / weight_sum - value[i]) >= threshold:
            seeds.add(i)
    window = _grow(set(seeds), around, list(seeds), rings)
    made = rounds_made = 0
    while seeds and rounds_made < rounds:
        rounds_made += 1
        inside = sorted(window, key=rank.__getitem__)
        m, _ = gauss_seidel(inside, value, around, anchors, sweeps=sweeps, tolerance=stop)
        made += m
        loose = [i for i in inside if abs(value[i] - stored.get(i, math.inf)) >= threshold
                 and any(spring[0] not in window for spring in around[i])]
        if not loose:
            break
        _grow(window, around, loose, rings)
    return {"seeds": len(seeds), "window": len(window) if seeds else 0, "rounds": rounds_made, "sweeps": made,
            "seconds": round(time.monotonic() - began, 3)}
