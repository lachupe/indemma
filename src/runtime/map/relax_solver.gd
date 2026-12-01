class_name RelaxSolver
extends RefCounted

# The relax solver (docs/current/map-layout.md, "Groups, macros and the relax solver"): rooms laid out again as
# rectangles inside a box so that every way across joins two rooms that touch, near MMapper's picture of them and
# near one size. Pure: it knows rooms as rectangles and exits as pairs of indices -- no catalogue, layout or
# overlay (GeometryOps.relax_rooms() gathers the problem; tests/relax_smoke.gd drives it on made-up ones).
# Deterministic: no randomness, and no dictionary's order reaches a result -- the rooms come sorted by map id and
# every loop runs over arrays.
#
# The picture is where the rooms stand now (GeometryOps.rect_now()), fitted into the box about its middle by the
# largest factor up to 1 that fits it; the rooms start there, at their sizes times that factor, which is free of
# overlaps where the picture is. Each iteration moves every free room by the weighted mean of what its costs want
# (an exit's gap closed half from each side, the overlap across it made long enough, the picture's place, MMapper's
# order kept) and its size toward S, then pushes overlapping rooms apart along the axis they overlap least on --
# shrinking a room pushed against the box rather than pushing it out -- and clamps them into the box. Then every
# EDGE is snapped to a grid (edges, so that flush edges stay flush), gaps of up to FLUSH_REACH along a way across
# are closed by moving the room of the higher id, what still overlaps is shrunk or moved to a free spot, a way still
# apart is closed by growing a room toward the other, and the outcome is checked with the renderer's own predicates,
# RectIndex.stands_across() and RectIndex.rects_overlap(). The rooms of one storey are solved together whatever
# their storey band; two of different bands may share area only where they do in the picture (a loft over its hall).
# The answer is never worse than the start finished the same way, nor than the rooms as they stand where those lie
# in the box and overlap nothing (a tie keeps them there): scored by overlaps, then ways apart, then rooms squeezed.

## An exit both ways, and one way: how hard it pulls its two rooms together.
const EXIT_WEIGHT: float = 10.0
const ONE_WAY_WEIGHT: float = 5.0
## How hard a room is held to its place in the picture fitted into the box.
const PICTURE_WEIGHT: float = 0.3
## How much of a room's way to its target size S it goes each iteration (the size cost, weight 1).
const SIZE_RATE: float = 0.2
## How much of the weighted mean of its costs a room moves each iteration: under 1, so that chains settle rather
## than swing.
const STEP_RATE: float = 0.6
## The farthest a room moves in one iteration, in cells: a room far from where its exits want it goes there over
## several, so that the pushing apart keeps up and the rooms it passes make way rather than being jumped.
const STEP_MOST: float = 0.1
## A room's sides while relaxed, in cells (docs/current/map-layout.md, "Groups, macros and the relax solver": free within [0.25, 1]).
const SIZE_LEAST: float = 0.25
const SIZE_MOST: float = 1.0
## Rooms with a side below this are reported as squeezed.
const SQUEEZED_BELOW: float = 0.5
## How many of its nearest rooms in the picture a room keeps its order with, beside those it shares an exit with.
const NEAREST: int = 8
## The iterations stop early once no room moved more than SETTLED_MOVE for SETTLED_FOR iterations running.
const SETTLED_MOVE: float = 0.001
const SETTLED_FOR: int = 5
## How much more than the renderer's least overlap across a way (MapLayout.BESIDE_OVERLAP, or half the shorter side)
## the solver aims for, so that snapping cannot take it below.
const ACROSS_MARGIN: float = 0.05
## The widest gap along a way across that the snap closes by moving a room, in cells.
const FLUSH_REACH: float = 0.1
## How many passes of pushing apart an iteration makes at most.
const PROJECTION_PASSES: int = 12
## What two rectangles may share along an axis and still count as only touching, inside the solver (float32 edges).
const TOUCH: float = 0.0001
## The most rooms one solve takes (the design: "not a map-wide tool").
const MOST_ROOMS: int = 300

## The rooms, sorted by map id: {"id", "rect": the Rect2 where it stands now (the picture), "pinned": bool, "band":
## its raising off the storey, for the caller}.
var rooms: Array[Dictionary] = []
## The ways across: [a, b, side, weight], `a` an index of `rooms`, `b` an index of `rooms` or, from rooms.size() on,
## of `fixed`; `side` the side of `a` the way leaves by (Grid.SIDES: west, north, east, south).
var exits: Array = []
## What the rooms may not overlap and never move: rooms outside the set, footprints' cells, in cells of the frame.
var fixed: Array[Rect2] = []
## A name for each of `fixed` in the report, where the caller gives one; "fixed N" otherwise.
var fixed_ids: Array = []
## The storey band of each of `fixed` (its raising off the storey, as a room's "band"), or NAN (or none given) for
## a rectangle every band keeps out of: a footprint's cell.
var fixed_bands: Array = []
## The box every free room ends inside, in cells of the frame.
var box: Rect2 = Rect2()
## The size the rooms are drawn near, in cells; 0 for the median side of the picture fitted into the box.
var scale: float = 0.0
## How hard MMapper's order is kept (--keep-order): the weight of a pair's order reversed on an axis.
var keep_order: float = 1.0
var iterations: int = 200
## The grid the edges are snapped to, in cells; 0 for none.
var grid: float = 0.05

var _centre := PackedVector2Array()
var _size := PackedVector2Array()
var _target := PackedVector2Array()
var _picture := PackedVector2Array()
var _pinned := PackedByteArray()
## The size the free rooms are drawn near, per axis: S either way where given, else the median width and depth of the
## picture fitted into the box (a deviation from the design's one S: a picture of rooms 0.7 by 0.75 tiles its box, 0.725
## by 0.725 does not).
var _goal := Vector2.ONE
## [i, j, sign on x, sign on y]: the pairs whose order is kept, i < j, each sign where j stood east (north) of i in
## the picture (1), west (south) of it (-1), or level with it (0).
var _pairs: Array[Vector4i] = []
## What each room's costs want of it this iteration, and how much they weigh on each axis (_step()).
var _pull := PackedVector2Array()
var _weight := PackedVector2Array()
## The indices of every held rectangle, pinned rooms and fixed ones (_start()): what _room_ahead() looks at.
var _held_list := PackedInt32Array()
## The pairs that may share area, by lower index * _total + higher: two of different storey bands
## (RectIndex.same_band()) that share area in the picture already -- a loft over its hall. Every other pair of a
## storey keeps apart, bands or not: rooms a scarp raises apart stand side by side (_start()).
var _may: Dictionary[int, bool] = {}
var _total: int = 0

## Solves the problem the fields hold. {"rects": {id: Rect2, every room, a pinned one where it stood}, "scale": S,
## "iterations": how many ran, "not_touching": [[id a, id b or the fixed one's name, side, gap along the side]],
## "squeezed": [ids of the rooms with a side under SQUEEZED_BELOW], "overlapping": [[id, id or name]], "reached": the
## median side of the free rooms at the end}. The rectangles are as a room's lines would give them: centre and
## size to a thousandth (GeometryOps.place_rects()).
func solve() -> Dictionary:
	var count: int = rooms.size()
	var result: Dictionary = {"rects": {}, "scale": 0.0, "iterations": 0, "not_touching": [], "squeezed": [], "overlapping": [], "reached": 0.0,
		"kept_start": false}
	if count == 0:
		return result
	_start()
	_legalise()
	result["scale"] = maxf(_goal.x, _goal.y)
	result["scale_xy"] = _goal
	var start_centres: PackedVector2Array = _centre.duplicate()
	var start_sizes: PackedVector2Array = _size.duplicate()
	var calm: int = 0
	var ran: int = 0
	for iteration: int in range(maxi(0, iterations)):
		var centres: PackedVector2Array = _centre.duplicate()
		var sizes: PackedVector2Array = _size.duplicate()
		_step()
		_project()
		ran += 1
		var most: float = 0.0
		for index: int in range(count):
			most = maxf(most, maxf((_centre[index] - centres[index]).length(), (_size[index] - sizes[index]).length()))
		calm = calm + 1 if most < SETTLED_MOVE else 0
		if calm >= SETTLED_FOR:
			break
	result["iterations"] = ran
	_finish()
	# Never worse than the start by the solver's own measure: the picture fitted into the box, finished the same way,
	# where it leaves fewer ways across apart (then fewer overlaps, then fewer rooms squeezed).
	var best_score: Vector3i = _score()
	var best_centres: PackedVector2Array = _centre.duplicate()
	var best_sizes: PackedVector2Array = _size.duplicate()
	var kept: String = "relaxed"
	_centre = start_centres
	_size = start_sizes
	_finish()
	var start_score: Vector3i = _score()
	if start_score < best_score:
		best_score = start_score
		best_centres = _centre.duplicate()
		best_sizes = _size.duplicate()
		kept = "start"
	# And never worse than the rooms as they stand, where they stand inside the box and overlap nothing: a tie keeps
	# them there, since a move that gains nothing is only churn.
	var inside: bool = true
	for index: int in range(count):
		var room_rect: Rect2 = rooms[index]["rect"]
		_centre[index] = room_rect.get_center()
		_size[index] = room_rect.size
		if _pinned[index] == 0 and not box.grow(MapLayout.RECT_EPSILON).encloses(room_rect):
			inside = false
	var picture_score: Vector3i = _score()
	if inside and picture_score.x == 0 and not best_score < picture_score:
		kept = "picture"
	else:
		_centre = best_centres
		_size = best_sizes
	result["kept"] = kept
	result["kept_start"] = kept == "start"
	var rects: Array[Rect2] = []
	for index: int in range(count):
		rects.append(written_rect(index))
	var free_sides: Array[float] = []
	for index: int in range(count):
		result["rects"][rooms[index]["id"]] = rects[index]
		if _pinned[index] == 0:
			free_sides.append(minf(rects[index].size.x, rects[index].size.y))
			if minf(rects[index].size.x, rects[index].size.y) < SQUEEZED_BELOW - 0.0001:
				TypedRead.arr(result, "squeezed").append(rooms[index]["id"])
	result["reached"] = median(free_sides)
	for exit: Array in exits:
		var a: int = TypedRead.int_val(exit[0])
		var b: int = TypedRead.int_val(exit[1])
		var side: int = TypedRead.int_val(exit[2])
		var ra: Rect2 = rects[a]
		var rb: Rect2 = rects[b] if b < count else fixed[b - count]
		if not RectIndex.stands_across(ra, rb, side):
			TypedRead.arr(result, "not_touching").append([rooms[a]["id"], name_of(b), side, snappedf(gap_along(ra, rb, side), 0.001)])
	for a: int in range(count):
		for b: int in range(a + 1, count + fixed.size()):
			var rb: Rect2 = rects[b] if b < count else fixed[b - count]
			if RectIndex.rects_overlap(rects[a], rb) and not (_pinned[a] != 0 and (b >= count or _pinned[b] != 0)) and not _allowed(a, b):
				TypedRead.arr(result, "overlapping").append([rooms[a]["id"], name_of(b)])
	return result

## The snap and what follows it: edges on the grid, gaps along the ways across closed, overlaps shrunk, rooms still
## overlapping moved to a free spot, and once more.
func _finish() -> void:
	_snap()
	_flush()
	_unoverlap()
	_legalise()
	_flush()
	_fill()
	_unoverlap()

## How the rooms stand, lower better: (overlaps, ways across not touching, rooms squeezed), as the report counts them.
func _score() -> Vector3i:
	var count: int = rooms.size()
	var rects: Array[Rect2] = []
	for index: int in range(count):
		rects.append(written_rect(index))
	var apart: int = 0
	for exit: Array in exits:
		var b: int = TypedRead.int_val(exit[1])
		if not RectIndex.stands_across(rects[TypedRead.int_val(exit[0])], rects[b] if b < count else fixed[b - count], TypedRead.int_val(exit[2])):
			apart += 1
	var overlapping: int = 0
	for a: int in range(count):
		for b: int in range(a + 1, count + fixed.size()):
			if RectIndex.rects_overlap(rects[a], rects[b] if b < count else fixed[b - count]) and not (_pinned[a] != 0 and (b >= count or _pinned[b] != 0)) \
					and not _allowed(a, b):
				overlapping += 1
	var squeezed: int = 0
	for index: int in range(count):
		if _pinned[index] == 0 and minf(rects[index].size.x, rects[index].size.y) < SQUEEZED_BELOW - 0.0001:
			squeezed += 1
	return Vector3i(overlapping, apart, squeezed)

## The rectangle a room's lines would give it: centre and size each to a thousandth.
func written_rect(index: int) -> Rect2:
	if _pinned[index] != 0:
		return rooms[index]["rect"]
	var size := Vector2(snappedf(_size[index].x, 0.001), snappedf(_size[index].y, 0.001))
	var centre := Vector2(snappedf(_centre[index].x, 0.001), snappedf(_centre[index].y, 0.001))
	return Rect2(centre - size * 0.5, size)

## A room's id, or a fixed rectangle's name, by its index in the problem.
func name_of(index: int) -> Variant:
	if index < rooms.size():
		return rooms[index]["id"]
	var at: int = index - rooms.size()
	return fixed_ids[at] if at < fixed_ids.size() else "fixed %d" % at

## The gap between `rect`'s side `side` and the near edge of `other`, in cells: negative where they overlap on
## that axis.
static func gap_along(rect: Rect2, other: Rect2, side: int) -> float:
	match side:
		0:
			return rect.position.x - other.end.x
		1:
			return other.position.y - rect.end.y
		2:
			return other.position.x - rect.end.x
	return rect.position.y - other.end.y

## `values` sorted, each within a ten-thousandth of the one before left out.
static func distinct(values: Array[float]) -> Array[float]:
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var kept: Array[float] = []
	for value: float in sorted:
		if kept.is_empty() or value - kept[kept.size() - 1] > 0.0001:
			kept.append(value)
	return kept

static func median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var middle: int = sorted.size() / 2
	return sorted[middle] if sorted.size() % 2 == 1 else (sorted[middle - 1] + sorted[middle]) * 0.5

# --- The iterations ---------------------------------------------------------------------------------------------

## The picture fitted into the box, the rooms standing there at their sizes times the fit, S, and the pairs whose
## order is kept.
func _start() -> void:
	var count: int = rooms.size()
	_centre.resize(count)
	_size.resize(count)
	_target.resize(count)
	_picture.resize(count)
	_pinned.resize(count)
	var picture: Rect2 = rooms[0]["rect"]
	for room: Dictionary in rooms:
		var room_rect: Rect2 = room["rect"]
		picture = picture.merge(room_rect)
	var fit: float = 1.0
	if picture.size.x > 0.0:
		fit = minf(fit, box.size.x / picture.size.x)
	if picture.size.y > 0.0:
		fit = minf(fit, box.size.y / picture.size.y)
	var widths: Array[float] = []
	var depths: Array[float] = []
	for index: int in range(count):
		var rect: Rect2 = rooms[index]["rect"]
		_picture[index] = rect.get_center()
		_pinned[index] = 1 if TypedRead.flag(rooms[index], "pinned") else 0
		if _pinned[index] != 0:
			_centre[index] = rect.get_center()
			_size[index] = rect.size
			_target[index] = rect.get_center()
			continue
		var centre: Vector2 = box.get_center() + (rect.get_center() - picture.get_center()) * fit
		var size: Vector2 = (rect.size * fit).clamp(Vector2.ONE * SIZE_LEAST, Vector2.ONE * SIZE_MOST).min(box.size)
		_centre[index] = centre
		_size[index] = size
		_target[index] = centre
		widths.append(size.x)
		depths.append(size.y)
	if scale > 0.0:
		_goal = Vector2.ONE * clampf(scale, SIZE_LEAST, SIZE_MOST)
	else:
		_goal = Vector2(clampf(median(widths), SIZE_LEAST, SIZE_MOST), clampf(median(depths), SIZE_LEAST, SIZE_MOST))
	_clamp_all()
	_pairs = _order_pairs()
	_total = count + fixed.size()
	_may.clear()
	for i: int in range(count):
		var band: float = TypedRead.num(rooms[i], "band")
		var mine: Rect2 = rooms[i]["rect"]
		for k: int in range(i + 1, _total):
			var other_band: float = TypedRead.num(rooms[k], "band") if k < count else (TypedRead.num_of(fixed_bands[k - count]) if k - count < fixed_bands.size() else NAN)
			var theirs: Rect2 = rooms[k]["rect"] if k < count else fixed[k - count]
			if not is_nan(other_band) and not RectIndex.same_band(band, other_band) and RectIndex.rects_overlap(mine, theirs):
				_may[i * _total + k] = true
	_held_list = PackedInt32Array()
	for k: int in range(count + fixed.size()):
		if _held(k):
			_held_list.append(k)

## The pairs whose order is kept: those an exit joins and each free room with its NEAREST nearest in the picture.
func _order_pairs() -> Array[Vector4i]:
	var count: int = rooms.size()
	var chosen: Dictionary[int, bool] = {}
	for exit: Array in exits:
		var a: int = TypedRead.int_val(exit[0])
		var b: int = TypedRead.int_val(exit[1])
		if b < count and a != b:
			chosen[mini(a, b) * count + maxi(a, b)] = true
	for index: int in range(count):
		if _pinned[index] != 0:
			continue
		var others: Array[Vector2] = []
		for other: int in range(count):
			if other != index:
				others.append(Vector2(_picture[index].distance_squared_to(_picture[other]), other))
		others.sort()
		for rank: int in range(mini(NEAREST, others.size())):
			var other: int = int(others[rank].y)
			chosen[mini(index, other) * count + maxi(index, other)] = true
	var keys: Array[int] = []
	keys.assign(chosen.keys())
	keys.sort()
	var pairs: Array[Vector4i] = []
	for key: int in keys:
		var i: int = key / count
		var j: int = key % count
		var difference: Vector2 = _picture[j] - _picture[i]
		pairs.append(Vector4i(i, j, 0 if absf(difference.x) < 0.01 else int(signf(difference.x)), 0 if absf(difference.y) < 0.01 else int(signf(difference.y))))
	return pairs

## Whether indices `a` and `b` (rooms, or from rooms.size() on fixed rectangles) may share area (_may).
func _allowed(a: int, b: int) -> bool:
	return not _may.is_empty() and _may.has(mini(a, b) * _total + maxi(a, b))

## Whether index `k` (a room, or from rooms.size() on a fixed rectangle) never moves.
func _held(k: int) -> bool:
	return k >= rooms.size() or _pinned[k] != 0

## The rectangle at index `k`, a room's where it stands now or a fixed one.
func _rect(k: int) -> Rect2:
	if k >= rooms.size():
		return fixed[k - rooms.size()]
	return Rect2(_centre[k] - _size[k] * 0.5, _size[k])

## One move of every free room by the weighted mean of what its costs want, and its size toward S.
func _step() -> void:
	var count: int = rooms.size()
	_pull.resize(count)
	_weight.resize(count)
	_pull.fill(Vector2.ZERO)
	_weight.fill(Vector2.ZERO)
	for index: int in range(count):
		if _pinned[index] == 0:
			_pull[index] = (_target[index] - _centre[index]) * PICTURE_WEIGHT
			_weight[index] = Vector2.ONE * PICTURE_WEIGHT
	for exit: Array in exits:
		var a: int = TypedRead.int_val(exit[0])
		var b: int = TypedRead.int_val(exit[1])
		var side: int = TypedRead.int_val(exit[2])
		var strength: float = TypedRead.num_of(exit[3])
		if _held(a) and _held(b):
			continue
		var share_a: float = 0.0 if _held(a) else (1.0 if _held(b) else 0.5)
		var share_b: float = 0.0 if _held(b) else 1.0 - share_a
		var ra: Rect2 = _rect(a)
		var rb: Rect2 = _rect(b)
		var axis: int = 0 if side % 2 == 0 else 1
		var normal: float = float(Grid.OFFSETS[side].x) if axis == 0 else float(Grid.OFFSETS[side].y)
		# Along the side: A's side and B's near edge brought together, from both ends.
		var gap: float = gap_along(ra, rb, side)
		var along := Vector2.ZERO
		along[axis] = normal * gap
		_add(a, along * share_a, axis, strength)
		_add(b, -along * share_b, axis, strength)
		# Across it: their centres near enough that they share the renderer's least overlap and a margin.
		var other: int = 1 - axis
		var shorter: float = minf(ra.size[other], rb.size[other])
		var needed: float = minf(minf(MapLayout.BESIDE_OVERLAP, shorter * 0.5) + ACROSS_MARGIN, shorter)
		var slack: float = (ra.size[other] + rb.size[other]) * 0.5 - needed
		var offset: float = rb.get_center()[other] - ra.get_center()[other]
		if absf(offset) > slack:
			var across := Vector2.ZERO
			across[other] = (absf(offset) - slack) * signf(offset)
			_add(a, across * share_a, other, strength)
			_add(b, -across * share_b, other, strength)
	if keep_order > 0.0:
		for pair: Vector4i in _pairs:
			var i: int = pair.x
			var j: int = pair.y
			if _held(i) and _held(j):
				continue
			var share_i: float = 0.0 if _held(i) else (1.0 if _held(j) else 0.5)
			var share_j: float = 0.0 if _held(j) else 1.0 - share_i
			for axis: int in range(2):
				var sign: int = pair.z if axis == 0 else pair.w
				if sign == 0:
					continue
				var reversed: float = -float(sign) * (_centre[j][axis] - _centre[i][axis])
				if reversed <= 0.0:
					continue
				var push := Vector2.ZERO
				push[axis] = float(sign) * reversed
				_add(i, -push * share_i, axis, keep_order)
				_add(j, push * share_j, axis, keep_order)
	for index: int in range(count):
		if _pinned[index] != 0:
			continue
		var mean := Vector2.ZERO
		for axis: int in range(2):
			if _weight[index][axis] > 0.0:
				mean[axis] = _pull[index][axis] / _weight[index][axis]
		_centre[index] += (mean * STEP_RATE).limit_length(STEP_MOST)
		var size: Vector2 = _size[index] + (_goal - _size[index]) * SIZE_RATE
		_size[index] = size.clamp(Vector2.ONE * SIZE_LEAST, Vector2.ONE * SIZE_MOST).min(box.size)

## Adds a cost's wish for room `k` (none for a held one): `move` times `strength` to its pull, `strength` to its
## weight on `axis`.
func _add(k: int, move: Vector2, axis: int, strength: float) -> void:
	if _held(k):
		return
	_pull[k] = _pull[k] + move * strength
	var total: Vector2 = _weight[k]
	total[axis] += strength
	_weight[k] = total

## Every overlap pushed apart, pass after pass until none is left or PROJECTION_PASSES ran, then the rooms clamped
## into the box.
func _project() -> void:
	for pass_index: int in range(PROJECTION_PASSES):
		var pairs: Array[Vector2i] = _overlaps(TOUCH)
		if pairs.is_empty():
			break
		for pair: Vector2i in pairs:
			_separate(pair.x, pair.y)
	_clamp_all()

## The overlapping pairs, rooms among themselves and with the fixed rectangles, as (lower index, higher), in that
## order: a sweep over the rectangles sorted by their west edge. Sharing more than `least` on both axes overlaps.
func _overlaps(least: float) -> Array[Vector2i]:
	var total: int = rooms.size() + fixed.size()
	var order: Array[Vector2] = []
	for k: int in range(total):
		order.append(Vector2(_rect(k).position.x, k))
	order.sort()
	var pairs: Array[Vector2i] = []
	for at: int in range(order.size()):
		var a: int = int(order[at].y)
		var ra: Rect2 = _rect(a)
		for next: int in range(at + 1, order.size()):
			var b: int = int(order[next].y)
			var rb: Rect2 = _rect(b)
			if rb.position.x >= ra.end.x - least:
				break
			if (_held(a) and _held(b)) or _allowed(a, b):
				continue
			if minf(ra.end.y, rb.end.y) - maxf(ra.position.y, rb.position.y) > least and minf(ra.end.x, rb.end.x) - maxf(ra.position.x, rb.position.x) > least:
				pairs.append(Vector2i(mini(a, b), maxi(a, b)))
	pairs.sort()
	return pairs

## Two overlapping rectangles pushed apart along the axis they overlap least on, half each, or all by the free one
## against a held one -- which takes the other axis where it cannot get out along that one but can along the other;
## a room pushed against the box or a held rectangle shrinks by what it cannot move.
func _separate(a: int, b: int) -> void:
	var ra: Rect2 = _rect(a)
	var rb: Rect2 = _rect(b)
	var overlap_x: float = minf(ra.end.x, rb.end.x) - maxf(ra.position.x, rb.position.x)
	var overlap_y: float = minf(ra.end.y, rb.end.y) - maxf(ra.position.y, rb.position.y)
	if overlap_x <= TOUCH or overlap_y <= TOUCH or (_held(a) and _held(b)):
		return
	var axis: int = 0 if overlap_x <= overlap_y else 1
	if _held(a) or _held(b):
		var free: int = b if _held(a) else a
		var other_rect: Rect2 = ra if free == b else rb
		var own: Rect2 = _rect(free)
		var fits: Array[bool] = []
		for each: int in range(2):
			var direction: float = -1.0 if own.get_center()[each] < other_rect.get_center()[each] else 1.0
			fits.append(_room_ahead(free, each, direction) >= (overlap_x if each == 0 else overlap_y) - TOUCH)
		if not fits[axis] and fits[1 - axis]:
			axis = 1 - axis
	var depth: float = overlap_x if axis == 0 else overlap_y
	var a_low: bool = ra.get_center()[axis] < rb.get_center()[axis] or (is_equal_approx(ra.get_center()[axis], rb.get_center()[axis]) and a < b)
	var toward_a: float = -1.0 if a_low else 1.0
	var share_a: float = 0.0 if _held(a) else (1.0 if _held(b) else 0.5)
	var left: float = depth * share_a
	if not _held(a):
		left = _push(a, axis, toward_a, depth * share_a)
	if not _held(b):
		var still: float = _push(b, axis, -toward_a, depth - depth * share_a + left)
		if still > 0.0 and not _held(a):
			_push(a, axis, toward_a, still)

## How far room `index` may move along `axis` in `direction` before it meets the box or a held rectangle ahead of it
## that it shares some of the other axis with.
func _room_ahead(index: int, axis: int, direction: float) -> float:
	var own: Rect2 = _rect(index)
	var across: int = 1 - axis
	var room: float = (own.position[axis] - box.position[axis]) if direction < 0.0 else (box.end[axis] - own.end[axis])
	for k: int in _held_list:
		if k == index:
			continue
		var theirs: Rect2 = _rect(k)
		if minf(own.end[across], theirs.end[across]) - maxf(own.position[across], theirs.position[across]) <= TOUCH:
			continue
		var distance: float = (own.position[axis] - theirs.end[axis]) if direction < 0.0 else (theirs.position[axis] - own.end[axis])
		if distance >= -TOUCH:
			room = minf(room, maxf(distance, 0.0))
	return maxf(room, 0.0)

## Moves room `index` by `amount` along `axis` in `direction` (1 or -1) as far as the box and the held rectangles
## ahead let it (_room_ahead()), and shrinks it by the rest from the side away from `direction`, its far edge kept,
## down to SIZE_LEAST. What it could not take.
func _push(index: int, axis: int, direction: float, amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var centre: Vector2 = _centre[index]
	var size: Vector2 = _size[index]
	var room: float = _room_ahead(index, axis, direction)
	var moved: float = clampf(room, 0.0, amount)
	centre[axis] += direction * moved
	var rest: float = amount - moved
	var shrink: float = clampf(size[axis] - SIZE_LEAST, 0.0, rest)
	size[axis] -= shrink
	centre[axis] += direction * shrink * 0.5
	_centre[index] = centre
	_size[index] = size
	return rest - shrink

## Every free room that overlaps something moved to the nearest spot where it overlaps nothing, at its size or, where
## there is none within LEGAL_REACH cells, smaller, down to SIZE_LEAST: what the pushing apart cannot undo -- a room
## that starts deep inside a held rectangle, one caught between two. Rooms in index order, the higher of each pair.
func _legalise() -> void:
	for round_index: int in range(3):
		var pairs: Array[Vector2i] = _overlaps(MapLayout.RECT_EPSILON)
		if pairs.is_empty():
			return
		var movers: Array[int] = []
		for pair: Vector2i in pairs:
			var mover: int = pair.y if not _held(pair.y) else pair.x
			if not _held(mover) and not mover in movers:
				movers.append(mover)
		movers.sort()
		for index: int in movers:
			if not _overlapping(index, _rect(index)):
				continue
			var spot: Rect2 = _free_spot(index)
			if spot.has_area():
				_put(index, spot.position, spot.end)

## How far _legalise() looks for a free spot, in cells either way of where a room stands.
const LEGAL_REACH: float = 3.0

## Whether room `index` standing on `rect` would overlap another room or a fixed rectangle.
func _overlapping(index: int, rect: Rect2) -> bool:
	for k: int in range(rooms.size() + fixed.size()):
		if k != index and not _allowed(index, k) and RectIndex.rects_overlap(rect, _rect(k)):
			return true
	return false

## The nearest rectangle to where room `index` stands that overlaps nothing and lies in the box: its corners on the
## box's edges or the edges of the rectangles within LEGAL_REACH, at its size, else at sizes two grid steps smaller at a
## time down to SIZE_LEAST. Rect2() where there is none.
func _free_spot(index: int) -> Rect2:
	var own: Rect2 = _rect(index)
	var centre: Vector2 = own.get_center()
	var window: Rect2 = own.grow(LEGAL_REACH)
	var near: Array[Rect2] = []
	for k: int in range(rooms.size() + fixed.size()):
		if k != index and not _allowed(index, k) and _rect(k).intersects(window):
			near.append(_rect(k))
	var step: float = (grid if grid > 0.0 else 0.05) * 2.0
	var size: Vector2 = own.size
	for attempt: int in range(20):
		var xs: Array[float] = [box.position.x, box.end.x - size.x, own.position.x]
		var ys: Array[float] = [box.position.y, box.end.y - size.y, own.position.y]
		for rect: Rect2 in near:
			xs.append(rect.end.x)
			xs.append(rect.position.x - size.x)
			ys.append(rect.end.y)
			ys.append(rect.position.y - size.y)
		# Rooms on one grid share their edges: each corner once.
		xs = distinct(xs)
		ys = distinct(ys)
		var spots: Array[Vector3] = []
		for x: float in xs:
			if x < maxf(box.position.x, window.position.x) - TOUCH or x + size.x > minf(box.end.x, window.end.x) + TOUCH:
				continue
			for y: float in ys:
				if y < maxf(box.position.y, window.position.y) - TOUCH or y + size.y > minf(box.end.y, window.end.y) + TOUCH:
					continue
				spots.append(Vector3((Vector2(x, y) + size * 0.5).distance_squared_to(centre), x, y))
		spots.sort()
		for spot: Vector3 in spots:
			var rect := Rect2(Vector2(spot.y, spot.z), size)
			var clear: bool = true
			for other: Rect2 in near:
				if RectIndex.rects_overlap(rect, other):
					clear = false
					break
			if clear:
				return rect
		if size.x <= SIZE_LEAST + 0.0001 and size.y <= SIZE_LEAST + 0.0001:
			break
		size = Vector2(maxf(SIZE_LEAST, size.x - step), maxf(SIZE_LEAST, size.y - step))
	return Rect2()

## Every free room inside the box: no larger than it, its centre moved in.
func _clamp_all() -> void:
	for index: int in range(rooms.size()):
		if _pinned[index] != 0:
			continue
		var size: Vector2 = _size[index].min(box.size)
		var centre: Vector2 = _centre[index]
		centre.x = clampf(centre.x, box.position.x + size.x * 0.5, box.end.x - size.x * 0.5)
		centre.y = clampf(centre.y, box.position.y + size.y * 0.5, box.end.y - size.y * 0.5)
		_size[index] = size
		_centre[index] = centre

# --- The snap ---------------------------------------------------------------------------------------------------

## Stands room `index` on the rectangle from `low` to `high`.
func _put(index: int, low: Vector2, high: Vector2) -> void:
	_centre[index] = (low + high) * 0.5
	_size[index] = high - low

## Every free room's edges on the grid, each side at least SIZE_LEAST and inside the box.
func _snap() -> void:
	if grid <= 0.0:
		return
	for index: int in range(rooms.size()):
		if _pinned[index] != 0:
			continue
		var low: Vector2 = _centre[index] - _size[index] * 0.5
		var high: Vector2 = _centre[index] + _size[index] * 0.5
		for axis: int in range(2):
			low[axis] = maxf(snappedf(low[axis], grid), box.position[axis])
			high[axis] = minf(snappedf(high[axis], grid), box.end[axis])
			if high[axis] - low[axis] < SIZE_LEAST - 0.0001:
				high[axis] = minf(low[axis] + SIZE_LEAST, box.end[axis])
				low[axis] = high[axis] - SIZE_LEAST
		_put(index, low, high)

## Gaps of up to FLUSH_REACH along a way across closed, and an overlap across it too short for the renderer
## lengthened by as much, by moving the room of the higher index of the two free ones (a held one never moves), or
## else the other, where that stands it on nothing and inside the box. A few rounds, since one move may open another
## gap.
func _flush() -> void:
	for round_index: int in range(4):
		var changed: bool = false
		for exit: Array in exits:
			var a: int = TypedRead.int_val(exit[0])
			var b: int = TypedRead.int_val(exit[1])
			var side: int = TypedRead.int_val(exit[2])
			var movers: Array[int] = []
			for candidate: int in ([b, a] if b > a else [a, b]):
				if not _held(candidate):
					movers.append(candidate)
			for mover: int in movers:
				var still: int = a if mover == b else b
				var ra: Rect2 = _rect(a)
				var rb: Rect2 = _rect(b)
				var axis: int = 0 if side % 2 == 0 else 1
				var normal: float = float(Grid.OFFSETS[side].x) if axis == 0 else float(Grid.OFFSETS[side].y)
				var shift := Vector2.ZERO
				var gap: float = gap_along(ra, rb, side)
				if gap > TOUCH and gap <= FLUSH_REACH + TOUCH:
					# b toward a is against the normal; a toward b along it.
					shift[axis] = -normal * gap if mover == b else normal * gap
				var other: int = 1 - axis
				var shorter: float = minf(ra.size[other], rb.size[other])
				var needed: float = minf(MapLayout.BESIDE_OVERLAP, shorter * 0.5)
				var shared: float = minf(ra.end[other], rb.end[other]) - maxf(ra.position[other], rb.position[other])
				if gap <= FLUSH_REACH + TOUCH and gap > -TOUCH and shared < needed + 0.001 and needed + 0.001 - shared <= FLUSH_REACH + TOUCH:
					var toward: float = signf(_rect(still).get_center()[other] - _rect(mover).get_center()[other])
					shift[other] = toward * _grid_up(needed + 0.001 - shared)
				if shift == Vector2.ZERO:
					break
				var moved: Rect2 = Rect2(_rect(mover).position + shift, _rect(mover).size)
				if _fits(mover, moved):
					_put(mover, moved.position, moved.end)
					changed = true
					break
		if not changed:
			break

## Ways across still apart after the flush closed by growing a room toward the other -- the free room of the higher
## index, or else the other -- its far edges kept: the gap along the side taken up, and the overlap across it
## lengthened to the renderer's least, up to SIZE_MOST either way, where it then touches, overlaps nothing and stays in
## the box. A room a neighbour holds in place cannot move to meet a room across a corner; it can reach it.
func _fill() -> void:
	for round_index: int in range(2):
		var changed: bool = false
		for exit: Array in exits:
			var a: int = TypedRead.int_val(exit[0])
			var b: int = TypedRead.int_val(exit[1])
			var side: int = TypedRead.int_val(exit[2])
			if RectIndex.stands_across(_rect(a), _rect(b), side):
				continue
			var axis: int = 0 if side % 2 == 0 else 1
			var across: int = 1 - axis
			var normal: float = float(Grid.OFFSETS[side].x) if axis == 0 else float(Grid.OFFSETS[side].y)
			for mover: int in ([b, a] if b > a else [a, b]):
				if _held(mover):
					continue
				var other: Rect2 = _rect(a if mover == b else b)
				var own: Rect2 = _rect(mover)
				var low: Vector2 = own.position
				var high: Vector2 = own.end
				var gap: float = gap_along(_rect(a), _rect(b), side)
				if gap > TOUCH:
					# A grows toward the side it leaves by, B away from it.
					if (normal > 0.0) == (mover == a):
						high[axis] += gap
					else:
						low[axis] -= gap
				var shorter: float = minf(high[across] - low[across], other.size[across])
				var needed: float = minf(MapLayout.BESIDE_OVERLAP, shorter * 0.5) + 0.001
				var shared: float = minf(high[across], other.end[across]) - maxf(low[across], other.position[across])
				if shared < needed:
					var deficit: float = _grid_up(needed - shared)
					if other.get_center()[across] > own.get_center()[across]:
						high[across] += deficit
					else:
						low[across] -= deficit
				var grown := Rect2(low, high - low)
				if grown.size.x > SIZE_MOST + 0.0001 or grown.size.y > SIZE_MOST + 0.0001 or not _fits(mover, grown):
					continue
				var ra: Rect2 = grown if mover == a else _rect(a)
				var rb: Rect2 = grown if mover == b else _rect(b)
				if RectIndex.stands_across(ra, rb, side):
					_put(mover, grown.position, grown.end)
					changed = true
					break
		if not changed:
			break

## `amount` rounded up to the grid (the amount itself where there is none).
func _grid_up(amount: float) -> float:
	return ceilf(amount / grid - 0.01) * grid if grid > 0.0 else amount

## Whether room `index` may stand on `rect`: inside the box and overlapping no other room or fixed rectangle.
func _fits(index: int, rect: Rect2) -> bool:
	if rect.position.x < box.position.x - TOUCH or rect.position.y < box.position.y - TOUCH or rect.end.x > box.end.x + TOUCH or rect.end.y > box.end.y + TOUCH:
		return false
	for k: int in range(rooms.size() + fixed.size()):
		if k != index and not _allowed(index, k) and RectIndex.rects_overlap(rect, _rect(k)):
			return false
	return true

## What still overlaps after the snap, shrunk: of each pair, the free room of the higher index (the free one against
## a held one), on the axis it overlaps least on, by the overlap rounded up to the grid, from the side facing the
## other. Pairs that cannot be undone so are left for the report.
func _unoverlap() -> void:
	for round_index: int in range(rooms.size() * 4 + 8):
		var pairs: Array[Vector2i] = _overlaps(MapLayout.RECT_EPSILON)
		if pairs.is_empty():
			return
		var shrunk: bool = false
		for pair: Vector2i in pairs:
			var a: int = pair.x
			var b: int = pair.y
			var ra: Rect2 = _rect(a)
			var rb: Rect2 = _rect(b)
			if not RectIndex.rects_overlap(ra, rb):
				continue
			# The higher free one first, the other where the first is as small as a room may be.
			for mover: int in [b, a]:
				if _held(mover):
					continue
				var other_rect: Rect2 = rb if mover == a else ra
				var own: Rect2 = _rect(mover)
				var overlap_x: float = minf(own.end.x, other_rect.end.x) - maxf(own.position.x, other_rect.position.x)
				var overlap_y: float = minf(own.end.y, other_rect.end.y) - maxf(own.position.y, other_rect.position.y)
				var axis: int = 0 if overlap_x <= overlap_y else 1
				var cut: float = _grid_up((overlap_x if axis == 0 else overlap_y) - MapLayout.RECT_EPSILON * 0.5)
				var low: Vector2 = own.position
				var high: Vector2 = own.end
				if own.get_center()[axis] <= other_rect.get_center()[axis]:
					high[axis] -= cut
				else:
					low[axis] += cut
				if high[axis] - low[axis] < SIZE_LEAST - 0.0001:
					continue
				_put(mover, low, high)
				shrunk = true
				break
		if not shrunk:
			return
