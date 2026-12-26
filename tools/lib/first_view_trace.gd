extends RefCounted

const LINE: String = "FIRST_VIEW"
const TOTAL_LINE: String = "FIRST_VIEW_TRACE"
const LEAD_FRAMES: int = 2
const FRAMES_AFTER: int = 8
const FILL_SCOPE: String = "fill.room_tiles"


class Row extends RefCounted:
	var frame: int = -1
	var started_usec: int = -1
	var drawing_usec: int = -1
	var drawn_usec: int = -1
	var world_drawn: bool = false
	var post_state: String = "missing"
	var at_start := PackedInt64Array()
	var at_drawing := PackedInt64Array()
	var at_drawn := PackedInt64Array()
	var budget: Dictionary = {}

	func _init(of_frame: int) -> void:
		frame = of_frame


var rows: Dictionary[int, Row] = {}
var first_drawn: int = -1
var closed: bool = false
var world_drawn: Callable = func() -> bool: return false
var ended: Callable = func() -> void: pass
var _tree: SceneTree = null
var _awaiting: Array[int] = []
var _post_lost: bool = false


func begin(tree: SceneTree) -> void:
	_tree = tree
	tree.process_frame.connect(_on_process_frame)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_post_draw)


func end() -> void:
	if _tree == null:
		return
	_tree.process_frame.disconnect(_on_process_frame)
	RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	_tree = null


func watching() -> bool:
	return _tree != null


func _on_process_frame() -> void:
	note_start(Engine.get_process_frames(), Time.get_ticks_usec(), FrameBudget.pipelines())


func _on_pre_draw() -> void:
	var budget: FrameBudget = FrameBudget.shared()
	if budget != null:
		note_budget(budget.last_frame)
	var seen: bool = world_drawn.call()
	note_drawing(Engine.get_process_frames(), Time.get_ticks_usec(), FrameBudget.pipelines(), seen)
	if closed:
		end()
		ended.call_deferred()


func _on_post_draw() -> void:
	note_drawn(Engine.get_process_frames(), Time.get_ticks_usec(), FrameBudget.pipelines())


func note_start(frame: int, usec: int, requests: PackedInt64Array) -> void:
	if closed:
		return
	var row := Row.new(frame)
	row.started_usec = usec
	row.at_start = requests
	rows[frame] = row
	if first_drawn < 0:
		for old: int in rows.keys():
			if old < frame - LEAD_FRAMES:
				rows.erase(old)


func note_drawing(frame: int, usec: int, requests: PackedInt64Array, seen: bool) -> void:
	if closed:
		return
	if first_drawn >= 0 and frame > last_wanted():
		closed = true
		return
	if not rows.has(frame):
		rows[frame] = Row.new(frame)
	var row: Row = rows[frame]
	row.drawing_usec = usec
	row.at_drawing = requests
	row.world_drawn = seen
	row.drawn_usec = -1
	row.at_drawn = PackedInt64Array()
	row.post_state = "missing"
	if seen and first_drawn < 0:
		first_drawn = frame
	_awaiting.append(frame)


func note_drawn(frame: int, usec: int, requests: PackedInt64Array) -> void:
	if closed or _awaiting.is_empty():
		return
	if _awaiting.size() > 1:
		_post_lost = true
	if _post_lost:
		for waiting: int in _awaiting:
			if rows.has(waiting):
				rows[waiting].post_state = "ambiguous"
		_awaiting.clear()
		return
	var owner: int = _awaiting[0]
	_awaiting.clear()
	if not rows.has(owner):
		return
	var row: Row = rows[owner]
	if owner != frame:
		row.post_state = "late"
		return
	row.post_state = "matched"
	row.drawn_usec = usec
	row.at_drawn = requests


func note_budget(closed_frame: Dictionary) -> void:
	var frame: int = TypedRead.int_of(closed_frame, "frame", -1)
	if rows.has(frame):
		rows[frame].budget = closed_frame


func last_wanted() -> int:
	return first_drawn + FRAMES_AFTER


func report() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if first_drawn < 0:
		return found
	for frame: int in range(first_drawn - LEAD_FRAMES, last_wanted() + 1):
		if rows.has(frame):
			var following: Row = rows.get(frame + 1)
			found.append(told(rows[frame], following))
	return found


func told(row: Row, following: Row) -> Dictionary:
	var next_start: int = following.started_usec if following != null else -1
	var at_next: PackedInt64Array = following.at_start if following != null else PackedInt64Array()
	var budget: Dictionary = row.budget
	var joined: bool = not budget.is_empty()
	var wall: int = TypedRead.int_of(budget, "frame_usec", -1)
	var work: int = TypedRead.int_of(budget, "work_usec", -1)
	var attributed: int = TypedRead.int_of(budget, "attributed_usec", -1)
	var blocked: int = TypedRead.int_of(budget, "blocked_usec", -1)
	var work_blocked: int = TypedRead.int_of(budget, "work_blocked_usec", -1)
	var scopes: Dictionary[String, float] = scopes_ms(budget)
	return {"frame": row.frame, "world_drawn": row.world_drawn, "first": row.frame == first_drawn,
		"budget": "joined" if joined else "missing", "post_draw": row.post_state,
		"wall_ms": ms(wall), "wall_by_signals_ms": span_ms(row.started_usec, next_start),
		"work_ms": ms(work), "draw_and_after_ms": ms(wall - work) if wall >= work and work >= 0 else null,
		"draw_call_ms": span_ms(row.drawing_usec, row.drawn_usec), "after_draw_ms": span_ms(row.drawn_usec, next_start),
		"fill_ms": scopes.get(FILL_SCOPE, 0.0) if joined else null,
		"own_scopes_ms": scopes if joined else null,
		"unscoped_work_ms": ms(work - attributed) if work >= attributed and attributed >= 0 else null,
		"ran_ms": ms(TypedRead.int_of(budget, "ran_usec", -1)), "queued_ms": ms(TypedRead.int_of(budget, "queued_usec", -1)),
		"blocked_ms": ms(blocked), "work_blocked_ms": ms(work_blocked),
		"draw_blocked_ms": ms(blocked - work_blocked) if blocked >= work_blocked and work_blocked >= 0 else null,
		"sampled_waits_ms_overlapping": waits_ms(budget),
		"requests_work": rise(row.at_start, row.at_drawing), "requests_draw": rise(row.at_drawing, row.at_drawn),
		"requests_after": rise(row.at_drawn, at_next), "requests_frame": rise(row.at_start, at_next)}


static func ms(usec: int) -> Variant:
	return snappedf(usec / 1000.0, 0.01) if usec >= 0 else null


static func span_ms(from_usec: int, to_usec: int) -> Variant:
	return ms(to_usec - from_usec) if from_usec >= 0 and to_usec >= from_usec else null


static func rise(before: PackedInt64Array, after: PackedInt64Array) -> Variant:
	if before.size() != FrameBudget.PIPELINE_NAMES.size() or after.size() != before.size():
		return null
	var rose: Dictionary[String, int] = {}
	for index: int in range(before.size()):
		if after[index] < before[index]:
			return null
		rose[FrameBudget.PIPELINE_NAMES[index]] = after[index] - before[index]
	return rose


static func scopes_ms(budget: Dictionary) -> Dictionary[String, float]:
	var usec: Dictionary[String, int] = {}
	for part: String in ["owners", "noted"]:
		var spent: Dictionary = TypedRead.dict(budget, part)
		for scope: Variant in spent:
			var name: String = str(scope)
			var so_far: int = usec.get(name, 0)
			usec[name] = so_far + TypedRead.int_val(spent[scope])
	var names: Array[String] = usec.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return usec[a] > usec[b])
	var found: Dictionary[String, float] = {}
	for name: String in names:
		if usec[name] >= 1000:
			found[name] = snappedf(usec[name] / 1000.0, 0.01)
	return found


static func waits_ms(budget: Dictionary) -> Variant:
	if not budget.has("waits"):
		return null
	var waits: Dictionary = TypedRead.dict(budget, "waits")
	var found: Dictionary[String, float] = {}
	for wait: Variant in waits:
		var name: String = "running" if str(wait) == "0" else MainThreadWaits.words(str(wait))
		var so_far: float = found.get(name, 0.0)
		found[name] = so_far + snappedf(TypedRead.int_val(waits[wait]) / 1000.0, 0.01)
	return found


func lines(label: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var frames: Array[Dictionary] = report()
	var unjoined: int = 0
	var unmatched: int = 0
	for frame: Dictionary in frames:
		unjoined += 0 if str(frame["budget"]) == "joined" else 1
		unmatched += 0 if str(frame["post_draw"]) == "matched" else 1
		found.append("%s %s %s" % [LINE, label, JSON.stringify(frame)])
	var state: String = "complete" if closed else ("cut_short" if first_drawn >= 0 else "world_never_drawn")
	found.append("%s %s state=%s first=%d frames=%d without_budget=%d without_post_draw=%d" % [TOTAL_LINE, label, state,
		first_drawn, frames.size(), unjoined, unmatched])
	return found
