class_name ChunkLevels
extends RefCounted

const CELL: float = 32.0
const STAND_STEP: float = 0.125
const PLAN: int = 2
const GROUPS: int = 3
const FAR: int = 0
const STAND: int = 1
const SHARE: int = 2
const BATCHES: int = 3

var _cells: Dictionary[int, Array] = {}
var _plans: Dictionary[int, Rect2] = {}
var _flat: Dictionary[int, float] = {}
var _fresh: Dictionary[int, bool] = {}
var _dial: Dictionary = {}
var _focus := Vector3(INF, INF, INF)
var _zoom: float = 0.0
var _on: bool = false
var _origin := Vector3i.ZERO
var _stood := Vector3.ZERO

func take(chunk: Node3D) -> void:
	var by_cell: Dictionary[Vector2i, Array] = {}
	var whole := Rect2()
	for child: Node in chunk.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or not batch.has_meta(DialLevels.FAR):
			continue
		var plan: Rect2 = DialLevels.plan_of(batch.transform * (batch.get_meta(DialRanks.FEET, AABB()) as AABB))
		var middle: Vector2 = plan.get_center() / CELL
		var stand: float = ceilf(float(batch.get_meta(DialLevels.STAND, 1.0)) / STAND_STEP) * STAND_STEP
		var far: float = batch.get_meta(DialLevels.FAR)
		var key := Vector2i(floori(middle.x), floori(middle.y))
		whole = plan if by_cell.is_empty() else whole.merge(plan)
		if not by_cell.has(key):
			by_cell[key] = DialLevels.fresh() + [plan, {}]
		var cell: Array = by_cell[key]
		cell[PLAN] = (cell[PLAN] as Rect2).merge(plan)
		var groups: Dictionary = cell[GROUPS]
		var group: Array = groups.get_or_add([far, stand], [far, stand, 1.0, []])
		(group[BATCHES] as Array).append(batch)
	if by_cell.is_empty():
		return
	var id: int = chunk.get_instance_id()
	_cells[id] = by_cell.values()
	_plans[id] = whole
	_flat[id] = -1.0
	_fresh[id] = true

func drop(chunk: Node3D) -> void:
	var id: int = chunk.get_instance_id()
	_cells.erase(id)
	_plans.erase(id)
	_flat.erase(id)
	_fresh.erase(id)

func follow(window: MapWindow, dial: Dictionary) -> void:
	var focus: Vector3 = window.get_meta(DialFollow.FOCUS_META, Vector3(INF, INF, INF))
	if not focus.is_finite():
		return
	var on: bool = window.get_meta(DialFollow.LEVELS_META, false)
	var zoom: float = DialLevels.least_zoom(float(window.get_meta(DialFollow.ZOOM_META, 0.0)))
	var origin: Vector3i = window.origin
	var stood: Vector3 = window.global_position
	if on != _on or zoom != _zoom or origin != _origin or stood != _stood or not is_same(dial, _dial) \
			or Vector2(focus.x - _focus.x, focus.z - _focus.z).length() >= DialLevels.SLACK * 0.5:
		_dial = dial
		_on = on
		_zoom = zoom
		_origin = origin
		_stood = stood
		_focus = focus
		for id: int in _cells:
			size_chunk(dial, id)
	else:
		for id: int in _fresh:
			size_chunk(dial, id)
	_fresh.clear()

func size_chunk(dial: Dictionary, id: int) -> void:
	var chunk := instance_from_id(id) as Node3D
	if chunk == null:
		return
	var at := Vector2(chunk.global_position.x, chunk.global_position.z)
	var plan := Rect2(_plans[id].position + at, _plans[id].size)
	var flat: float = 0.0
	if _on:
		flat = DialLevels.least_t(dial, DialLevels.nearest(plan, _focus), _zoom)
		if DialLevels.least_t(dial, DialLevels.farthest(plan, _focus), _zoom) != flat:
			flat = -1.0
	if flat >= 0.0 and _flat[id] == flat:
		return
	_flat[id] = flat
	for cell: Array in _cells[id]:
		var t: float = flat
		if t < 0.0:
			var part: Rect2 = cell[PLAN]
			t = DialLevels.least_t(dial, DialLevels.nearest(Rect2(part.position + at, part.size), _focus), _zoom)
		if not DialLevels.moves(dial, cell, t):
			continue
		for group: Array in (cell[GROUPS] as Dictionary).values():
			var share: float = DialLevels.largest(group[FAR], cell[DialLevels.NOW], group[STAND])
			if share == float(group[SHARE]):
				continue
			group[SHARE] = share
			for batch: Variant in group[BATCHES]:
				if is_instance_valid(batch):
					DrawReach.set_share(batch as GeometryInstance3D, DrawReach.META_DIAL_SHARE, share)
