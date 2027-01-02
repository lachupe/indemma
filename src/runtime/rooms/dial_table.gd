class_name DialTable
extends RefCounted

var rows: Array[DialRoom] = []
var marked: Array[DialRoom] = []
var focus := Vector3(INF, INF, INF)
var zoom: float = 0.0
var levels: bool = false
var passes: int = 0
var _numbers: Dictionary = {}
var _near: float = 16.0
var _span: float = 80.0
var _border: float = 0.0
var _saving: bool = true
var _at := Vector3(INF, INF, INF)
var _band: int = -1
var _most: float = 0.0
var _least: float = 0.0
var _under := Transform3D.IDENTITY

func add(row: DialRoom) -> void:
	if row.slot < 0:
		row.slot = rows.size()
		rows.append(row)
	row.placed = false
	if (row.landmark != null or not row.thinned.is_empty()) and not row in marked:
		marked.append(row)
	if _band >= 0:
		count(row)

func remove(row: DialRoom) -> void:
	if row == null or row.slot < 0:
		return
	marked.erase(row)
	var last: DialRoom = rows.pop_back()
	if last != row:
		rows[row.slot] = last
		last.slot = row.slot
	row.slot = -1

func clear() -> void:
	for row: DialRoom in rows:
		row.slot = -1
	rows.clear()
	marked.clear()

func follow(numbers: Dictionary, at: Vector3, band: int, on: bool, under: Transform3D) -> void:
	if under != _under:
		_under = under
		for row: DialRoom in rows:
			row.placed = false
	elif is_same(numbers, _numbers) and band == _band and on == levels \
			and Vector2(at.x - _at.x, at.z - _at.z).length() < DialLevels.SLACK * 0.5:
		return
	count_all(numbers, at, band, on)

func count_all(numbers: Dictionary, at: Vector3, band: int, on: bool) -> void:
	use(numbers)
	_at = at
	_band = band
	_most = float(band) / DialLevels.BANDS
	_least = maxf(float(band - 1), 0.0) / DialLevels.BANDS
	levels = on
	passes += 1
	for row: DialRoom in rows:
		count(row)

func use(numbers: Dictionary) -> void:
	if is_same(numbers, _numbers):
		return
	_numbers = numbers
	var ends: Vector2 = DistanceDial.reach(numbers)
	_near = ends.x
	_span = maxf(ends.y - ends.x, 0.001)
	_border = DialLevels.border(numbers)
	_saving = DistanceDial.saving(numbers)

func t_of(away: float) -> float:
	return clampf((away - _near) / _span, 0.0, 1.0)

func count(row: DialRoom) -> void:
	if not row.placed:
		if not is_instance_valid(row.room) or not row.room.is_inside_tree():
			return
		row.place()
	for batch: DialRoom.Batch in row.batches:
		if batch.starts.is_empty():
			continue
		var shown: int = -1
		if _saving:
			shown = batch.base + batch.starts.bsearch(maxf(t_of(DialLevels.farthest(batch.plan, _at) + DialLevels.SLACK), _most), true)
		if shown != batch.shown and is_instance_valid(batch.node):
			batch.shown = shown
			batch.node.multimesh.visible_instance_count = shown
	if not row.sized:
		return
	var t: float = maxf(t_of(maxf(DialLevels.nearest(row.plan, _at) - DialLevels.SLACK, 0.0)), _least) if levels else 0.0
	if not row.moves(t, _border):
		return
	for batch: DialRoom.Batch in row.batches:
		var share: float = DialLevels.largest(batch.far, row.now)
		if batch.far < 1.0 and share != batch.share and is_instance_valid(batch.node):
			batch.share = share
			DrawReach.set_share(batch.node, DrawReach.META_DIAL_SHARE, share)
