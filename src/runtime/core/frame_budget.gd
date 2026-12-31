class_name FrameBudget
extends RefCounted

enum Mode { REST, FILLING, STEP, HOLD }

const RunReport = preload("res://src/runtime/core/run_report.gd")
const PlayPacing = preload("res://src/runtime/core/play_pacing.gd")

const SLICE_FLOOR_USEC: int = 4000
const SLICE_CAP_USEC: int = 12000
const BASE_WEIGHT: int = 8
const LONG_FRAME_USEC: int = 25000
const LONG_FRAME_SLACK_USEC: int = 8000
const FILL_MOST_USEC: int = 50000
const FLUSH_USEC: int = 2000000
const LINES_PER_SECOND: int = 8
const LOG_LIMIT_BYTES: int = 1 << 20
const MODE_NAMES: PackedStringArray = ["rest", "filling", "step", "hold"]
const SHARED: StringName = &"MumeFrameBudget"
const TOP_OWNERS: int = 6
const TOLD_USEC: int = 250000
const DETAIL_ENV: String = "INDEMMA_FRAME_DETAIL"
const CLOCKED: Array[StringName] = [&"kit.load"]
const IO_PATH: String = "/proc/thread-self/io"
const PIPELINE_MONITORS: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_CANVAS,
	Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
const PIPELINE_NAMES: PackedStringArray = ["canvas", "mesh", "surface", "draw", "specialization"]

var detail: bool = OS.get_environment(DETAIL_ENV) == "1"
var log_path: String = "user://logs/frames.jsonl"
var log_limit_bytes: int = LOG_LIMIT_BYTES

var mode: Mode = Mode.REST
var still: bool = false
var tells_long: bool = true
var target_held_usec: int = SLICE_CAP_USEC
var base_held_usec: int = 0
var filling: bool = false
var draws_early: bool = false
var early_usec: int = -1
var _slice: int = SLICE_CAP_USEC
var _frame: int = -1
var _frame_started: int = 0
var _spent: Dictionary[StringName, int] = {}
var ran: Dictionary[StringName, int] = {}
var _forced: Dictionary[StringName, int] = {}
var _total: int = 0
var _tree: SceneTree = null
var _drawn_at: int = 0
var _drawn_frame: int = -1
var _lines: PackedStringArray = []
var _writer: Thread = null
var _flushed_at: int = 0
var _second: int = 0
var _second_lines: int = 0
var _dropped: int = 0
var last_frame: Dictionary = {}
var meter: HeldMeter = HeldMeter.new()
var delays: DelayMeter = DelayMeter.new()
var cores: CoreMeter = CoreMeter.new()
var history := RenderHistory.new()
var play_source: Callable
var play_turn: Callable
var pacing := PlayPacing.new()
var turns := preload("res://src/runtime/core/stream_turns.gd").new()
var _turn_pending: bool = false
var recent_play: Dictionary = {}
var _play_start: int = -1
var _play_held: int = -1
var _play_stream: int = 0
var _play_cap: int = 0
var _gpu_measured: bool = false
var _noted: Dictionary[StringName, int] = {}
var _scopes: Array[StringName] = []
var _scope_started: PackedInt64Array = []
var _scope_inside: PackedInt64Array = []
var _scope_capped: PackedInt64Array = []
var _scope_what: PackedStringArray = []
var _scope_clock: Array[PackedInt64Array] = []
var _pieces: Dictionary[StringName, Dictionary] = {}
var _piece_counts: Dictionary[StringName, int] = {}
var _clocked: Dictionary[StringName, PackedInt64Array] = {}
var _io_path: String = IO_PATH
var _disk_at_start: PackedInt64Array = [-1, -1]
var _pipelines_at_start: PackedInt64Array = []
var _cap_used: int = 0
var _cap_forced: int = 0
var _mismatched: int = 0
var attributed: int = 0
var charged: int = 0
var _unclosed: int = 0
var _nodes_began: int = 0
var _nodes_ended: int = 0
var _attributed_before: int = 0
var _flush_began: int = 0
var _attributed_flush: int = 0
var tallies: Dictionary[StringName, int] = {}
var _attributed_nodes: int = 0
var _nodes_at_start: int = 0
var _memory_at_start: int = 0
var _told_second: int = -1
const SCHEDSTAT: String = "/proc/thread-self/schedstat"
var _clock_path: String = SCHEDSTAT
var _ran_at_start: int = -1
var _queued_at_start: int = 0
var _ran_at_draw: int = -1
var _queued_at_draw: int = 0
var main_waits: MainThreadWaits = MainThreadWaits.new()
var _frame_waits: Dictionary = {}
var _now_lock: Mutex = Mutex.new()
var run_report := RunReport.new()
var long_frames: int = 0
var longest_usec: int = 0

func watch(tree: SceneTree) -> void:
	unwatch()
	_tree = tree
	if tree != null:
		cores.start()
		if not log_path.is_empty():
			var header: Dictionary = {"header": true, "time": Time.get_datetime_string_from_system(true)}
			header.merge(cores.header())
			_lines.append(JSON.stringify(header))
		tree.process_frame.connect(_on_process_frame)
		RenderingServer.frame_pre_draw.connect(_on_pre_draw)
		RenderingServer.frame_post_draw.connect(_on_post_draw)
		main_waits.start()
		if tree.root != null:
			tree.root.window_input.connect(_on_window_input)
		if tree.root != null and DisplayServer.get_name() != "headless":
			RenderingServer.viewport_set_measure_render_time(tree.root.get_viewport_rid(), true)
			_gpu_measured = true

func unwatch() -> void:
	if _tree != null and is_instance_valid(_tree) and _tree.process_frame.is_connected(_on_process_frame):
		_tree.process_frame.disconnect(_on_process_frame)
	if _tree != null and is_instance_valid(_tree) and _tree.root != null and _tree.root.window_input.is_connected(_on_window_input):
		_tree.root.window_input.disconnect(_on_window_input)
	if RenderingServer.frame_pre_draw.is_connected(_on_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_on_pre_draw)
	if RenderingServer.frame_post_draw.is_connected(_on_post_draw):
		RenderingServer.frame_post_draw.disconnect(_on_post_draw)
	main_waits.stop()
	_tree = null

func _on_process_frame() -> void:
	roll()
	delays.looked(Time.get_ticks_usec(), Engine.get_process_frames())
	mark_flush_begin.call_deferred()
	if not RenderingServer.render_loop_enabled:
		delays.unseen()

func _on_window_input(event: InputEvent) -> void:
	if (event is InputEventKey and not event.is_echo()) or event is InputEventMouseButton:
		delays.input(Time.get_ticks_usec(), Engine.get_process_frames())

func _on_post_draw() -> void:
	if draws_early:
		early_usec = Time.get_ticks_usec() - _frame_started
	delays.drawn(Time.get_ticks_usec())

func _on_pre_draw() -> void:
	if draws_early:
		return
	_now_lock.lock()
	_drawn_at = Time.get_ticks_usec()
	_drawn_frame = Engine.get_process_frames()
	_now_lock.unlock()
	var clock: PackedInt64Array = thread_clock()
	_ran_at_draw = clock[0]
	_queued_at_draw = clock[1]

func share() -> void:
	if not Engine.has_meta(SHARED):
		Engine.set_meta(SHARED, self)

func unshare() -> void:
	if Engine.has_meta(SHARED) and Engine.get_meta(SHARED) == self:
		Engine.remove_meta(SHARED)

static func tally(name: StringName, count: int) -> void:
	var budget: FrameBudget = shared()
	if budget != null:
		budget.tallies[name] = count

static func shared() -> FrameBudget:
	if not Engine.has_meta(SHARED):
		return null
	var budget: FrameBudget = Engine.get_meta(SHARED)
	return budget

static func telling() -> bool:
	if not Engine.has_meta(SHARED):
		return false
	var budget: FrameBudget = Engine.get_meta(SHARED)
	return budget.detail

static func begin(owner: StringName, what: String = "") -> void:
	Prof.begin(owner, what)
	if Threads.main() and Engine.has_meta(SHARED):
		var budget: FrameBudget = Engine.get_meta(SHARED)
		budget.open(owner, what)

static func end(owner: StringName = &"") -> void:
	Prof.end(owner)
	if Threads.main() and Engine.has_meta(SHARED):
		var budget: FrameBudget = Engine.get_meta(SHARED)
		budget.close(owner)

func open(owner: StringName, what: String = "") -> void:
	if Engine.get_process_frames() != _frame:
		roll()
	_now_lock.lock()
	_scopes.append(owner)
	if detail:
		_scope_what.append(what)
		var clock := PackedInt64Array()
		if owner in CLOCKED:
			var thread: PackedInt64Array = thread_clock()
			clock = [thread[0], thread[1], disk_reads()[0]]
		_scope_clock.append(clock)
	_scope_started.append(Time.get_ticks_usec())
	_scope_inside.append(0)
	_scope_capped.append(0)
	_now_lock.unlock()

func close(owner: StringName = &"") -> int:
	_now_lock.lock()
	var at: int = _scopes.size() - 1
	if at < 0:
		_now_lock.unlock()
		return 0
	var closed: StringName = _scopes[at]
	if closed != owner and owner != &"":
		_mismatched += 1
	var own: int = _close(false)
	var noted_so_far: int = _noted.get(closed, 0)
	_noted[closed] = noted_so_far + own
	var ran_so_far: int = ran.get(closed, 0)
	ran[closed] = ran_so_far + own
	attributed += own
	if detail:
		count_piece(closed, _closed_what, own)
	_now_lock.unlock()
	return own

func close_spent(forced: bool = false) -> int:
	_now_lock.lock()
	var own: int = _close_spent(forced)
	_now_lock.unlock()
	return own

func _close_spent(forced: bool) -> int:
	var own: int = _close(true)
	if own < 0:
		return 0
	var closed: StringName = _closed_owner
	var spent_so_far: int = _spent.get(closed, 0)
	_spent[closed] = spent_so_far + own
	var ran_so_far: int = ran.get(closed, 0)
	ran[closed] = ran_so_far + own
	if forced:
		var forced_so_far: int = _forced.get(closed, 0)
		_forced[closed] = forced_so_far + own
	_total += own
	attributed += own
	if detail:
		count_piece(closed, _closed_what, own)
	turns.measure(closed, _closed_uncapped)
	_cap_used += _closed_uncapped
	charged += _closed_uncapped
	if forced:
		_cap_forced += _closed_uncapped
	return own

var _closed_owner: StringName = &""
var _closed_what: String = ""
var _closed_uncapped: int = 0

func _close(capped: bool) -> int:
	var at: int = _scopes.size() - 1
	if at < 0:
		return -1
	var elapsed: int = Time.get_ticks_usec() - _scope_started[at]
	var own: int = maxi(0, elapsed - _scope_inside[at])
	var counted: int = _scope_capped[at]
	_closed_owner = _scopes[at]
	_closed_uncapped = maxi(0, elapsed - counted)
	if detail:
		_closed_what = _scope_what[at]
		if not _scope_clock[at].is_empty():
			clock_scope(_closed_owner, _scope_clock[at], elapsed)
		_scope_what.resize(at)
		_scope_clock.resize(at)
	_scopes.resize(at)
	_scope_started.resize(at)
	_scope_inside.resize(at)
	_scope_capped.resize(at)
	if at > 0:
		_scope_inside[at - 1] += elapsed
		_scope_capped[at - 1] += maxi(elapsed, counted) if capped else counted
	return own

func count_piece(owner: StringName, what: String, usec: int) -> void:
	var pieces_so_far: int = _piece_counts.get(owner, 0)
	_piece_counts[owner] = pieces_so_far + 1
	if not _pieces.has(owner):
		_pieces[owner] = {}
	if what.is_empty():
		return
	var by_what: Dictionary = _pieces[owner]
	by_what[what] = TypedRead.int_val(by_what.get(what, 0)) + usec

func clock_scope(owner: StringName, at_open: PackedInt64Array, elapsed: int) -> void:
	var sums: PackedInt64Array = _clocked.get(owner, PackedInt64Array([0, 0, 0, 0]))
	sums[0] += elapsed
	if at_open[0] >= 0:
		var thread: PackedInt64Array = thread_clock()
		@warning_ignore("integer_division")
		sums[1] += maxi(0, thread[0] - at_open[0]) / 1000
		@warning_ignore("integer_division")
		sums[2] += maxi(0, thread[1] - at_open[1]) / 1000
	if at_open[2] >= 0:
		sums[3] += maxi(0, disk_reads()[0] - at_open[2])
	_clocked[owner] = sums

func note(owner: StringName, usec: int) -> void:
	roll()
	_now_lock.lock()
	usec = maxi(0, usec)
	var noted_so_far: int = _noted.get(owner, 0)
	_noted[owner] = noted_so_far + usec
	attributed += usec
	if detail:
		count_piece(owner, "", usec)
	if not _scopes.is_empty():
		_scope_inside[_scopes.size() - 1] += usec
	_now_lock.unlock()

func mark_flush_begin() -> void:
	roll()
	_now_lock.lock()
	_flush_began = Time.get_ticks_usec()
	_attributed_flush = attributed
	_now_lock.unlock()

func mark_nodes_begin() -> void:
	roll()
	_now_lock.lock()
	_nodes_began = Time.get_ticks_usec()
	_attributed_before = attributed
	_now_lock.unlock()

func mark_nodes_end() -> void:
	_now_lock.lock()
	_nodes_ended = Time.get_ticks_usec()
	_attributed_nodes = attributed
	_now_lock.unlock()

func noted() -> Dictionary:
	return _noted.duplicate()

func begin_frame(frame_mode: Mode, standing_still: bool = false, scene_waiting: bool = false) -> void:
	roll()
	mode = frame_mode
	still = standing_still
	if _turn_pending:
		play_turn.call(self)
		_turn_pending = false
	filling = scene_waiting and pacing.quiet()
	_slice = stream_slice()

func frame_target() -> int:
	if not pacing.quiet():
		return target_held_usec
	if mode == Mode.HOLD:
		return maxi(target_held_usec, base_held_usec + held_slice())
	@warning_ignore("integer_division")
	var period: int = 1000000 / Engine.max_fps if Engine.max_fps > 0 else target_held_usec
	return pacing.frame_usec(period, base_held_usec, filling)

func take(owner: StringName, priority: int = -1) -> int:
	return turns.offer(owner, priority, remaining(), 0 if _turn_pending else pacing.least_turn())

func remaining() -> int:
	roll()
	if _turn_pending:
		return 0
	var left: int = maxi(0, _slice - _cap_used)
	if not pacing.online or left == 0:
		return left
	var now: int = Time.get_ticks_usec()
	return pacing.remaining(left, frame_target(), now - _frame_started, now)

func turn_due() -> bool:
	return not _turn_pending and pacing.least_turn() > 0 and turns.due()

func yield_scenery() -> bool:
	return _turn_pending or (pacing.online and remaining() == 0)

func stream_slice() -> int:
	var paced: int = paced_slice()
	if pacing.online and pacing.reason != "clear":
		return paced
	return maxi(paced, held_slice()) if mode == Mode.HOLD else paced

func paced_slice() -> int:
	if pacing.online:
		return pacing.allowance(frame_target(), base_held_usec, still, SLICE_FLOOR_USEC, filling)
	if still:
		return SLICE_CAP_USEC
	return clampi(target_held_usec - base_held_usec, SLICE_FLOOR_USEC, SLICE_CAP_USEC)

func held_slice() -> int:
	return clampi(FILL_MOST_USEC - base_held_usec, SLICE_FLOOR_USEC, FILL_MOST_USEC)

func note_base(held: int, streamed: int) -> void:
	if held < 0:
		return
	@warning_ignore("integer_division")
	base_held_usec += (maxi(0, held - streamed) - base_held_usec) / BASE_WEIGHT

static func left_now(owner: StringName) -> int:
	var budget: FrameBudget = shared()
	return budget.take(owner) if budget != null else SLICE_CAP_USEC

static func warn_piece(room: String, rung: int, usec: int) -> void:
	var budget: FrameBudget = shared()
	if budget != null:
		budget.count_piece(&"ladder.over", "%s:%d" % [room, rung], usec)

static func charge(owner: StringName, usec: int) -> void:
	var budget: FrameBudget = shared()
	if budget != null:
		budget.spent(owner, usec)

func spent(owner: StringName, usec: int, forced: bool = false) -> void:
	roll()
	_now_lock.lock()
	usec = maxi(0, usec)
	var spent_so_far: int = _spent.get(owner, 0)
	_spent[owner] = spent_so_far + usec
	if forced:
		var forced_so_far: int = _forced.get(owner, 0)
		_forced[owner] = forced_so_far + usec
	_total += usec
	attributed += usec
	if detail:
		count_piece(owner, "", usec)
	turns.measure(owner, usec)
	_cap_used += usec
	charged += usec
	if forced:
		_cap_forced += usec
	if not _scopes.is_empty():
		_scope_inside[_scopes.size() - 1] += usec
		_scope_capped[_scopes.size() - 1] += usec
	_now_lock.unlock()

func stretch(owner: StringName, own: int, capped: int, left: int) -> void:
	roll()
	_now_lock.lock()
	own = maxi(0, own)
	capped = maxi(0, capped)
	var over: int = maxi(0, capped - maxi(left, 0))
	var spent_so_far: int = _spent.get(owner, 0)
	_spent[owner] = spent_so_far + own
	var ran_so_far: int = ran.get(owner, 0)
	ran[owner] = ran_so_far + own
	var forced_own: int = mini(own, over)
	if forced_own > 0:
		var forced_so_far: int = _forced.get(owner, 0)
		_forced[owner] = forced_so_far + forced_own
	_total += own
	attributed += own
	if detail:
		count_piece(owner, "", own)
	turns.measure(owner, capped)
	_cap_used += capped
	charged += capped
	_cap_forced += over
	if not _scopes.is_empty():
		_scope_inside[_scopes.size() - 1] += own
		_scope_capped[_scopes.size() - 1] += capped
	_now_lock.unlock()

func report() -> Dictionary:
	return _spent.duplicate()

func cap() -> int:
	return _slice

func roll() -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _frame:
		return
	var now: int = Time.get_ticks_usec()
	_unclosed = _scopes.size()
	while not _scopes.is_empty():
		close()
	_frame_waits = main_waits.take(now) if main_waits.watching() else {}
	var clock: PackedInt64Array = thread_clock()
	if _frame >= 0 and frame == _frame + 1:
		var work: int = _drawn_at - _frame_started if _drawn_frame == _frame and _drawn_at >= _frame_started else -1
		close_frame(now - _frame_started, work, clock)
	_now_lock.lock()
	_frame = frame
	turns.advance(frame)
	_frame_started = now
	_turn_pending = play_turn.is_valid()
	_slice = stream_slice()
	_spent = {}
	_forced = {}
	_total = 0
	_cap_used = 0
	_cap_forced = 0
	_noted = {}
	attributed = 0
	_unclosed = 0
	_mismatched = 0
	_nodes_began = 0
	_nodes_ended = 0
	_flush_began = 0
	_attributed_flush = 0
	_attributed_before = 0
	_attributed_nodes = 0
	_now_lock.unlock()
	if detail:
		_pieces = {}
		_piece_counts = {}
		_clocked = {}
		_disk_at_start = disk_reads()
		_pipelines_at_start = pipelines()
	_nodes_at_start = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_memory_at_start = int(Performance.get_monitor(Performance.MEMORY_STATIC))
	_ran_at_start = clock[0]
	_queued_at_start = clock[1]

func stall_words(wait_ms: int = 500) -> String:
	var until: int = Time.get_ticks_msec() + wait_ms
	while not _now_lock.try_lock():
		if Time.get_ticks_msec() >= until or not WorkerPause.usec(10000):
			return "the frame budget is held by the main thread"
	var now: int = Time.get_ticks_usec()
	var phase: String = "before the nodes (process_frame's handlers, the calls deferred from the frame before)"
	if _drawn_frame == _frame:
		phase = "drawing (the renderer, the GPU, the display)"
	elif _nodes_ended >= _frame_started and _nodes_ended > 0:
		phase = "after the nodes (the calls deferred in this frame, timers, tweens, frees)"
	elif _nodes_began >= _frame_started and _nodes_began > 0:
		phase = "the nodes' _process"
	var scopes: PackedStringArray = []
	for index: int in range(_scopes.size()):
		var what: String = _scope_what[index] if detail and index < _scope_what.size() else ""
		scopes.append("%s %.1f s%s" % [_scopes[index], (now - _scope_started[index]) / 1000000.0,
			" (%s)" % what if not what.is_empty() else ""])
	var owners: Array = []
	for owner: StringName in _spent:
		owners.append([String(owner), _spent[owner]])
	for owner: StringName in _noted:
		owners.append([String(owner), _noted[owner]])
	var frame: int = _frame
	var age: float = (now - _frame_started) / 1000000.0
	_now_lock.unlock()
	owners.sort_custom(func(a: Array, b: Array) -> bool: return TypedRead.int_val(a[1]) > TypedRead.int_val(b[1]))
	var top: Array = []
	for entry: Array in owners.slice(0, TOP_OWNERS):
		top.append([entry[0], TypedRead.int_val(entry[1]) / 1000.0])
	var words: String = "frame %d, %.1f s long, in %s; scopes open: %s; owners so far: %s" % [frame, age, phase,
		" > ".join(scopes) if not scopes.is_empty() else "none", told(top)]
	var waited: Array = MainThreadWaits.longest(main_waits.so_far())
	if not waited.is_empty():
		words += "; waiting longest on %s, %.0f ms" % [MainThreadWaits.words(str(waited[0])),
			TypedRead.int_val(waited[1]) / 1000.0]
	return words

func thread_clock() -> PackedInt64Array:
	if not _clock_path.is_empty():
		var file := FileAccess.open(_clock_path, FileAccess.READ)
		if file != null:
			var parts: PackedStringArray = file.get_line().split(" ", false)
			if parts.size() >= 2:
				return [parts[0].to_int(), parts[1].to_int()]
		_clock_path = ""
	return [-1, 0]

func disk_reads() -> PackedInt64Array:
	if not _io_path.is_empty():
		var file := FileAccess.open(_io_path, FileAccess.READ)
		if file != null:
			var found: PackedInt64Array = [-1, -1]
			while not file.eof_reached():
				var line: String = file.get_line()
				if line.is_empty():
					break
				if line.begins_with("read_bytes:"):
					found[0] = line.get_slice(":", 1).strip_edges().to_int()
				elif line.begins_with("rchar:"):
					found[1] = line.get_slice(":", 1).strip_edges().to_int()
			if found[0] >= 0:
				return found
		_io_path = ""
	return [-1, -1]

static func pipelines() -> PackedInt64Array:
	var counts := PackedInt64Array()
	for monitor: Performance.Monitor in PIPELINE_MONITORS:
		counts.append(int(Performance.get_monitor(monitor)))
	return counts

func close_frame(frame_usec: int, work_usec: int = -1, end_clock: PackedInt64Array = [], ran_at_draw: int = -2) -> void:
	var cap_usec: int = _slice
	var over: bool = _cap_used - _cap_forced > cap_usec
	last_frame = {"frame": _frame, "mode": MODE_NAMES[mode], "frame_usec": frame_usec, "work_usec": work_usec,
		"cap_usec": cap_usec, "owners_usec": _total, "over": over, "owners": _spent.duplicate(),
		"forced": _forced.duplicate(), "noted": _noted.duplicate(), "attributed_usec": attributed,
		"unclosed": _unclosed, "mismatched": _mismatched,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - _nodes_at_start,
		"memory": int(Performance.get_monitor(Performance.MEMORY_STATIC)) - _memory_at_start}
	if early_usec >= 0:
		last_frame["early_usec"] = early_usec
	early_usec = -1
	var draw_clock: int = _ran_at_draw if ran_at_draw == -2 else ran_at_draw
	var held: int = held_usec(work_usec, draw_clock if work_usec >= 0 else -1, end_clock[0] if end_clock.size() > 0 else -1)
	last_frame["held_usec"] = held
	note_base(held, _cap_used)
	var gpu: int = gpu_usec()
	last_frame["gpu_usec"] = gpu
	var closed_at: int = Time.get_ticks_usec()
	meter.add(held, closed_at, gpu)
	if _tree != null and history.source.is_valid():
		history.sample(closed_at, frame_usec, held, gpu, _tree.root, log_path, work_usec)
	cores.sample(closed_at)
	sample_play(closed_at, held, _cap_used, cap_usec)
	if meter.due(closed_at) and not log_path.is_empty():
		var minute: Dictionary = meter.take(closed_at)
		minute["run"] = history.run
		minute["time"] = Time.get_datetime_string_from_system(true)
		minute.merge(delays.summary())
		minute.merge(cores.take())
		minute["stream_slice_ms"] = _slice / 1000.0
		minute["base_held_ms"] = base_held_usec / 1000.0
		_lines.append(JSON.stringify(minute))
		var slow: String = delays.warning()
		if not slow.is_empty():
			print(slow)
	if _ran_at_start >= 0 and (work_usec > LONG_FRAME_USEC or frame_usec > long_frame_usec()):
		var clock: PackedInt64Array = end_clock if end_clock.size() >= 2 else thread_clock()
		if clock[0] >= 0:
			@warning_ignore("integer_division")
			var ran: int = (clock[0] - _ran_at_start) / 1000
			@warning_ignore("integer_division")
			var queued: int = (clock[1] - _queued_at_start) / 1000
			last_frame["ran_usec"] = ran
			last_frame["queued_usec"] = queued
			last_frame["blocked_usec"] = maxi(0, frame_usec - ran - queued)
			if work_usec >= 0 and _ran_at_draw >= _ran_at_start:
				@warning_ignore("integer_division")
				var work_ran: int = (_ran_at_draw - _ran_at_start) / 1000
				@warning_ignore("integer_division")
				var work_queued: int = (_queued_at_draw - _queued_at_start) / 1000
				last_frame["work_ran_usec"] = work_ran
				last_frame["work_blocked_usec"] = maxi(0, work_usec - work_ran - work_queued)
	if not _frame_waits.is_empty():
		last_frame["waits"] = _frame_waits
	if work_usec > LONG_FRAME_USEC or frame_usec > long_frame_usec() or held > LONG_FRAME_USEC:
		if detail:
			frame_details()
		var frame_phases_now: Dictionary = phases(frame_usec, work_usec)
		last_frame["phases"] = frame_phases_now
		last_frame["top"] = top_owners(frame_phases_now)
		note_long(frame_usec, work_usec, cap_usec, over)
	run_report.observe(last_frame)
	if not _lines.is_empty() and Time.get_ticks_usec() - _flushed_at >= FLUSH_USEC:
		flush_in_background()

func sample_play(now: int, held: int, stream: int, allowance: int) -> void:
	turns.sample(stream, allowance)
	if _play_start < 0:
		_play_start = now
	_play_held = maxi(_play_held, held)
	if stream >= _play_stream:
		_play_stream = stream
		_play_cap = allowance
	if now - _play_start < 1000000:
		return
	recent_play = delays.take_recent()
	recent_play.merge(turns.take_stats())
	recent_play.merge({"play": true, "at_us": now, "span_us": now - _play_start,
		"held_us": _play_held, "stream_us": _play_stream, "budget_us": _play_cap, "still": still,
		"pacing": pacing.reason, "allowance_us": _slice, "target_us": frame_target(), "filling": filling})
	_play_start = now
	_play_held = -1
	_play_stream = 0
	if play_source.is_valid():
		var context: Dictionary = play_source.call()
		recent_play.merge(context)
		if not log_path.is_empty() and (TypedRead.flag(context, "online") or TypedRead.int_of(recent_play, "packages") > 0):
			recent_play["time"] = Time.get_datetime_string_from_system(true)
			_lines.append(JSON.stringify(recent_play))

func gpu_usec() -> int:
	if not _gpu_measured or _tree == null or not is_instance_valid(_tree) or _tree.root == null:
		return -1
	return int(RenderingServer.viewport_get_measured_render_time_gpu(_tree.root.get_viewport_rid()) * 1000.0)

static func held_usec(work_usec: int, ran_at_draw: int, ran_at_end: int) -> int:
	if work_usec < 0:
		return -1
	if ran_at_draw < 0 or ran_at_end < ran_at_draw:
		return work_usec
	@warning_ignore("integer_division")
	return work_usec + (ran_at_end - ran_at_draw) / 1000

func frame_details() -> void:
	var pieces: Dictionary = {}
	for owner: StringName in _pieces:
		var most: String = ""
		var most_usec: int = -1
		var by_what: Dictionary = _pieces[owner]
		for what: String in by_what:
			var what_usec: int = TypedRead.int_val(by_what[what])
			if what_usec > most_usec:
				most = what
				most_usec = what_usec
		if not most.is_empty():
			pieces[String(owner)] = {"n": TypedRead.int_val(_piece_counts.get(owner, 0)), "what": most, "usec": most_usec}
	last_frame["pieces"] = pieces
	var clocked: Dictionary = {}
	for owner: StringName in _clocked:
		clocked[String(owner)] = _clocked[owner]
	last_frame["clocked"] = clocked
	var disk: PackedInt64Array = disk_reads()
	if disk[0] >= 0 and _disk_at_start[0] >= 0:
		last_frame["disk"] = [disk[0] - _disk_at_start[0], disk[1] - _disk_at_start[1]]
	var now: PackedInt64Array = pipelines()
	var compiled: Dictionary = {}
	if _pipelines_at_start.size() == now.size():
		for k: int in range(now.size()):
			if now[k] > _pipelines_at_start[k]:
				compiled[PIPELINE_NAMES[k]] = now[k] - _pipelines_at_start[k]
	last_frame["pipelines"] = compiled
	if _tree != null and is_instance_valid(_tree) and _tree.root != null:
		var root_rid: RID = _tree.root.get_viewport_rid()
		last_frame["gpu"] = {"gpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_gpu(root_rid), 0.01),
			"cpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_cpu(root_rid), 0.01),
			"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"prims": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}

func phases(frame_usec: int, work_usec: int) -> Dictionary:
	var result: Dictionary = {}
	var work: int = work_usec if work_usec >= 0 else frame_usec
	if _nodes_began >= _frame_started and _nodes_ended >= _nodes_began and _nodes_began > 0:
		var before: int = _nodes_began - _frame_started
		var nodes: int = _nodes_ended - _nodes_began
		var after: int = maxi(0, work - before - nodes)
		result["before"] = before
		result["nodes"] = nodes
		result["after"] = after
		result["before.other"] = maxi(0, before - _attributed_before)
		if _flush_began >= _frame_started and _flush_began <= _nodes_began:
			result["before.flush"] = maxi(0, _nodes_began - _flush_began - (_attributed_before - _attributed_flush))
		result["nodes.other"] = maxi(0, nodes - (_attributed_nodes - _attributed_before))
		result["after.other"] = maxi(0, after - (attributed - _attributed_nodes))
	else:
		result["other"] = maxi(0, work - attributed)
	if work_usec >= 0:
		result["draw"] = maxi(0, frame_usec - work_usec)
	return result

func top_owners(frame_phases: Dictionary) -> Array:
	var names: Array[String] = []
	var costs: Array[int] = []
	for owner: StringName in _spent:
		rank_owner(names, costs, owner, _spent[owner])
	for owner: StringName in _noted:
		rank_owner(names, costs, owner, _noted[owner])
	for part: String in ["before.other", "nodes.other", "after.other", "other", "draw"]:
		var usec: int = TypedRead.int_val(frame_phases.get(part, 0))
		if usec > 0:
			rank_owner(names, costs, part, usec)
	var top: Array = []
	for at: int in names.size():
		top.append([names[at], snappedf(costs[at] / 1000.0, 0.01)])
	return top

static func rank_owner(names: Array[String], costs: Array[int], owner: String, usec: int) -> void:
	var at: int = costs.size()
	if at == TOP_OWNERS and usec <= costs[at - 1]:
		return
	while at > 0 and costs[at - 1] < usec:
		at -= 1
	names.insert(at, owner)
	costs.insert(at, usec)
	if costs.size() > TOP_OWNERS:
		names.resize(TOP_OWNERS)
		costs.resize(TOP_OWNERS)

static func long_frame_usec() -> int:
	if Engine.max_fps <= 0:
		return LONG_FRAME_USEC
	return maxi(LONG_FRAME_USEC, 1000000 / Engine.max_fps + LONG_FRAME_SLACK_USEC)

func note_long(frame_usec: int, work_usec: int, cap_usec: int, over: bool) -> void:
	if log_path.is_empty():
		return
	var second: int = Time.get_ticks_msec() / 1000
	if second != _second:
		_second = second
		_second_lines = 0
	if _second_lines >= LINES_PER_SECOND:
		_dropped += 1
		return
	_second_lines += 1
	var owners: Dictionary = {}
	for owner: StringName in _spent:
		owners[String(owner)] = _spent[owner]
	var forced: Dictionary = {}
	for owner: StringName in _forced:
		forced[String(owner)] = _forced[owner]
	var noted_owners: Dictionary = {}
	for owner: StringName in _noted:
		noted_owners[String(owner)] = _noted[owner]
	var frame_phases: Dictionary = last_frame.get("phases", {})
	var phases_ms: Dictionary = {}
	for part: String in frame_phases:
		phases_ms[part] = snappedf(TypedRead.int_val(frame_phases[part]) / 1000.0, 0.01)
	var top: Array = last_frame.get("top", [])
	var line: Dictionary = {"run": history.run, "time": Time.get_datetime_string_from_system(true), "frame": _frame, "mode": MODE_NAMES[mode],
		"work_ms": snappedf(work_usec / 1000.0, 0.01) if work_usec >= 0 else -1,
		"frame_ms": snappedf(frame_usec / 1000.0, 0.01), "cap_ms": cap_usec / 1000.0,
		"owners_ms": snappedf(_total / 1000.0, 0.01), "over": over, "owners": owners, "forced": forced,
		"noted": noted_owners, "phases_ms": phases_ms, "top": top,
		"nodes": TypedRead.int_val(last_frame.get("nodes", 0)), "mem_mb": snappedf(TypedRead.int_val(last_frame.get("memory", 0)) / 1048576.0, 0.1)}
	if play_source.is_valid():
		line["at_us"] = Time.get_ticks_usec()
		line["play_state"] = play_source.call()
		line["pacing"] = pacing.reason
	if TypedRead.int_of(last_frame, "held_usec", -1) >= 0:
		line["held_ms"] = snappedf(TypedRead.int_val(last_frame["held_usec"]) / 1000.0, 0.01)
	if last_frame.has("early_usec"):
		line["early_ms"] = snappedf(TypedRead.int_val(last_frame["early_usec"]) / 1000.0, 0.01)
	if cores.core >= 0:
		line["core"] = cores.core
		line["core_kind"] = cores.kind_of(cores.core)
	if TypedRead.int_of(last_frame, "gpu_usec", -1) >= 0:
		line["gpu_ms"] = snappedf(TypedRead.int_val(last_frame["gpu_usec"]) / 1000.0, 0.01)
	if _tree != null and is_instance_valid(_tree) and _tree.root != null:
		line["scale"] = snappedf(_tree.root.scaling_3d_scale, 0.01)
	if last_frame.has("ran_usec"):
		line["ran_ms"] = snappedf(TypedRead.int_val(last_frame["ran_usec"]) / 1000.0, 0.01)
		line["queued_ms"] = snappedf(TypedRead.int_val(last_frame["queued_usec"]) / 1000.0, 0.01)
		line["blocked_ms"] = snappedf(TypedRead.int_val(last_frame["blocked_usec"]) / 1000.0, 0.01)
	if last_frame.has("work_blocked_usec"):
		line["work_ran_ms"] = snappedf(TypedRead.int_val(last_frame["work_ran_usec"]) / 1000.0, 0.01)
		line["work_blocked_ms"] = snappedf(TypedRead.int_val(last_frame["work_blocked_usec"]) / 1000.0, 0.01)
	if last_frame.has("waits"):
		var waits_ms: Dictionary = {}
		for wait: String in last_frame["waits"]:
			waits_ms[wait] = snappedf(TypedRead.int_val(last_frame["waits"][wait]) / 1000.0, 0.01)
		line["waits_ms"] = waits_ms
	var pieces_ms: Dictionary = {}
	for entry: Array in top:
		var piece: Dictionary = TypedRead.dict_of(last_frame.get("pieces", {})).get(str(entry[0]), {})
		if not piece.is_empty():
			pieces_ms[str(entry[0])] = {"n": piece["n"], "what": piece["what"], "ms": snappedf(TypedRead.int_val(piece["usec"]) / 1000.0, 0.01)}
	if not pieces_ms.is_empty():
		line["pieces"] = pieces_ms
	if not tallies.is_empty():
		var counts: Dictionary = {}
		for name: StringName in tallies:
			counts[String(name)] = tallies[name]
		line["tallies"] = counts
	var clocked_ms: Dictionary = {}
	for owner: String in last_frame.get("clocked", {}):
		var sums: PackedInt64Array = last_frame["clocked"][owner]
		clocked_ms[owner] = {"ms": snappedf(sums[0] / 1000.0, 0.01), "ran_ms": snappedf(sums[1] / 1000.0, 0.01),
			"blocked_ms": snappedf(maxi(0, sums[0] - sums[1] - sums[2]) / 1000.0, 0.01),
			"disk_mb": snappedf(sums[3] / 1048576.0, 0.01)}
	if not clocked_ms.is_empty():
		line["clocked"] = clocked_ms
	if last_frame.has("disk"):
		line["disk_mb"] = snappedf(TypedRead.int_val(last_frame["disk"][0]) / 1048576.0, 0.01)
		line["read_mb"] = snappedf(TypedRead.int_val(last_frame["disk"][1]) / 1048576.0, 0.01)
	if not TypedRead.dict_of(last_frame.get("pipelines", {})).is_empty():
		line["pipelines"] = last_frame["pipelines"]
	if last_frame.has("gpu"):
		line["gpu"] = last_frame["gpu"]
	if TypedRead.int_val(last_frame.get("mismatched", 0)) > 0:
		line["mismatched"] = TypedRead.int_val(last_frame["mismatched"])
	if TypedRead.int_val(last_frame.get("unclosed", 0)) > 0:
		line["unclosed"] = TypedRead.int_val(last_frame["unclosed"])
	if _dropped > 0:
		line["dropped"] = _dropped
		_dropped = 0
	long_frames += 1
	longest_usec = maxi(longest_usec, frame_usec)
	var felt: int = work_usec if work_usec >= 0 else (frame_usec if DisplayServer.get_name() == "headless" else 0)
	if tells_long and felt >= TOLD_USEC and second != _told_second:
		_told_second = second
		var clock_words: String = ""
		if last_frame.has("ran_usec"):
			clock_words = "; the main thread ran %.0f ms, was queued %.0f ms, blocked %.0f ms" % [TypedRead.int_val(last_frame["ran_usec"]) / 1000.0,
				TypedRead.int_val(last_frame["queued_usec"]) / 1000.0, TypedRead.int_val(last_frame["blocked_usec"]) / 1000.0]
			if last_frame.has("work_blocked_usec"):
				clock_words += " (%.0f ms of it in the work)" % (TypedRead.int_val(last_frame["work_blocked_usec"]) / 1000.0)
			var waited: Array = MainThreadWaits.longest(TypedRead.dict_of(last_frame.get("waits", {})))
			if not waited.is_empty():
				clock_words += ", waiting longest on %s, %.0f ms" % [MainThreadWaits.words(str(waited[0])), TypedRead.int_val(waited[1]) / 1000.0]
		print("Long frame %d: %.0f ms (work %s): %s; nodes %+d, memory %+.0f MB%s%s" % [_frame, frame_usec / 1000.0,
			("%.0f ms" % (work_usec / 1000.0)) if work_usec >= 0 else "not measured", told(top, pieces_ms), TypedRead.int_val(last_frame.get("nodes", 0)),
			TypedRead.int_val(last_frame.get("memory", 0)) / 1048576.0, clock_words, detail_words(line)])
	_lines.append(JSON.stringify(line))

static func told(top: Array, pieces: Dictionary = {}) -> String:
	var parts: PackedStringArray = []
	for entry: Array in top:
		var words: String = "%s %.0f ms" % [entry[0], TypedRead.num_of(entry[1])]
		var piece: Dictionary = pieces.get(str(entry[0]), {})
		if not piece.is_empty() and str(piece["what"]) != "":
			var what: String = str(piece["what"])
			words += " (%d: %s)" % [TypedRead.int_val(piece["n"]), what] if TypedRead.int_val(piece["n"]) == 1 \
				else " (%d, most %s %.0f ms)" % [TypedRead.int_val(piece["n"]), what, TypedRead.num_of(piece["ms"])]
		parts.append(words)
	return ", ".join(parts) if not parts.is_empty() else "no owner"

static func detail_words(line: Dictionary) -> String:
	var words: String = ""
	var clocked: Dictionary = line.get("clocked", {})
	for owner: String in clocked:
		var sums: Dictionary = clocked[owner]
		words += "; %s ran %.0f ms, blocked %.0f ms, %.1f MB from the disk" % [owner, TypedRead.num_of(sums["ran_ms"]),
			TypedRead.num_of(sums["blocked_ms"]), TypedRead.num_of(sums["disk_mb"])]
	if TypedRead.num_of(line.get("disk_mb", 0.0)) > 0.0:
		words += "; the disk %.1f MB (%.1f MB read)" % [TypedRead.num_of(line["disk_mb"]), TypedRead.num_of(line.get("read_mb", 0.0))]
	var compiled: Dictionary = line.get("pipelines", {})
	if not compiled.is_empty():
		var total: int = 0
		var kinds: PackedStringArray = []
		for kind: String in compiled:
			total += TypedRead.int_val(compiled[kind])
			kinds.append("%s %d" % [kind, TypedRead.int_val(compiled[kind])])
		words += "; pipelines compiled %d (%s)" % [total, ", ".join(kinds)]
	return words

func flush() -> void:
	_flushed_at = Time.get_ticks_usec()
	finish_writing()
	if not _lines.is_empty() and not log_path.is_empty():
		write_lines(log_path, older_path(), log_limit_bytes, _lines)
	_lines.clear()

func flush_in_background() -> void:
	if _tree == null:
		flush()
		return
	_flushed_at = Time.get_ticks_usec()
	if _writer != null:
		if _writer.is_alive():
			return
		finish_writing()
	if _lines.is_empty() or log_path.is_empty():
		_lines.clear()
		return
	_writer = Thread.new()
	_writer.start(write_lines.bind(log_path, older_path(), log_limit_bytes, _lines.duplicate()))
	_lines.clear()

func finish_writing() -> void:
	if _writer != null:
		_writer.wait_to_finish()
		_writer = null

static func write_lines(path: String, older: String, limit: int, lines: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if FileAccess.file_exists(path):
		var size: int = 0
		var reading := FileAccess.open(path, FileAccess.READ)
		if reading != null:
			size = reading.get_length()
			reading.close()
		if size >= limit:
			DirAccess.rename_absolute(path, older)
	var file := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) \
		else FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	for line: String in lines:
		file.store_line(line)
	file.close()

func older_path() -> String:
	return log_path.get_basename() + ".1." + log_path.get_extension()

static var probe_at: int = 0
static var probe_line: PackedStringArray = []

static func probe_mark(part: String) -> void:
	var now: int = Time.get_ticks_usec()
	if not part.is_empty() and now - probe_at > 2000:
		probe_line.append("%s=%.1f" % [part, (now - probe_at) / 1000.0])
	probe_at = Time.get_ticks_usec()

static func probe_end(title: String) -> void:
	if not probe_line.is_empty():
		print("MARKS %s %s" % [title, " ".join(probe_line)])
	probe_line.clear()
