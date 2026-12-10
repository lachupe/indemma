class_name FrameBudget
extends RefCounted

# One budget a frame for the streaming work (docs/current/architecture.md, "Core services"): 6 ms a frame at
# rest, 12 ms while the window fills after a load or a frame switch, 3 ms in a step's own frame. Each piece of
# streaming work asks it how much of the frame is left for it (take()), says what it spent (spent()), and stops
# starting new work once the answer is less than what one more piece costs. Before it, MapWindow kept a constant
# each (rooms 12 or 3 ms, lids 2, the distant map 4 or 8, the ground floor made ahead 4), and a frame that met them
# all ran 30-50 ms.
#
# Main thread only, no Nodes, no static state. Who owns one: for now MapWindow creates and holds its own; the land
# (WorldTerrain's PREPARE_BUDGET_USEC) and the start-up watchers join later, when the typed contexts hand one shared
# budget round (AppContext.budget). Until then the land keeps its own budget beside this one.
#
# Frames. A frame is Engine.get_process_frames(). Watched (watch(), as MapWindow does), a frame starts with the tree's
# process_frame signal, before any node's _process; otherwise with the first begin_frame(), take() or spent() of a new
# frame. Either way the frame before is closed (and logged, see below) then, so work charged before the window's own
# _process in the same frame -- the room stepped into, built in MapWindow.refresh() -- counts in that frame, and
# begin_frame(mode) only says which cap the frame has. A client asking before begin_frame() in a frame gets the last
# frame's mode.
#
# Priority (lower numbers first): the body's room 0 > the window's fill 1 > the lids 2 > the distant map 3 > the
# level made ahead 4. With one client, MapWindow, the order is the order it asks in: each owner gets what those before
# it left. take()'s `priority` (the plan's interface) is not used yet: nothing is held back for an owner of a
# higher priority that has not asked yet. That waits for a second client (the land), whose place in a frame is not
# known: an owner's floor per mode is the likely form. (A reserve guessed from who took the frame before, as first
# written, never applied with one client and held time back a frame after an owner had finished.)
#
# Indivisible work: a room, a lid or a space is built whole once started, so a frame can end over its cap by one
# piece. Work that goes on whatever the budget says -- the body's room, one room a frame while rooms wait -- is
# spent() with `forced` for what it ran past what take() gave it; it counts against the cap (what comes after it gets
# less), but a frame over its cap only by forced work is not "over" (see the log). Clients keep their own estimate of
# what a piece costs and start one only when take() is at least that.
#
# The long-frame log. A long frame is written as one JSON line to `log_path` (user://logs/frames.jsonl; a test's own
# user:// under run.sh): {"time", "frame", "mode", "work_ms", "frame_ms", "cap_ms", "owners_ms", "over",
# "owners": {owner: usec}, "forced": {owner: usec}}. Long is either of:
#   - work over LONG_FRAME_USEC: the frame's process step, from process_frame to RenderingServer's frame_pre_draw
#     (every node's _process, the window's streaming in it); measured only where the frame is drawn and watched, so
#     -1 in "work_ms" headless;
#   - the whole frame (process_frame to the next one: input, physics, work, drawing and any pacing sleep) over
#     long_frame_usec(): LONG_FRAME_USEC, or the frame paced to Engine.max_fps plus LONG_FRAME_SLACK_USEC where that
#     is more. A frame paced to a frame-rate cap (30 a second on the iGPUs, renderer_choice.gd) lasts 33 ms, mostly
#     asleep, and is not a hitch: at 30 fps a frame is long past 41 ms, or past 25 ms of work.
# Frames the budget did not see (a gap of more than one frame) are not measured. Lines are kept in memory and written
# at most every FLUSH_USEC, on a thread of its own (flush_in_background(): the disk can hold a write for seconds), and
# at flush(), which the owner calls as it leaves the tree (a RefCounted's script cannot
# run in its own PREDELETE), never more than LINES_PER_SECOND a second (the rest counted in the next line's
# "dropped"); the file is renamed to frames.1.jsonl once it passes LOG_LIMIT_BYTES, so it and its one predecessor are
# all that is kept. The perf probe, run as a tool, writes the game's user://.
#
# Attribution (2026-10-02; the ThinkPad's frames of 12-40 s with 0.3 s of owners, archive: tasks/igpu-rerun/TASK.md (git tag docs-archive-2026-10-21)). The
# budget's owners are the window's streaming alone, so a long frame whose time went elsewhere on the main thread named
# nothing. Three more things are now kept for the frame and written with a long one:
#   - scopes: open(owner) ... close() round a piece of main-thread work that is not the window's budgeted streaming
#     (the session's messages, a step, Discovery's refresh, a layout taken up, the surround, the land, the crowd, a
#     save, the cache's evictions ...). A scope's time is its own: what a scope opened inside it, or a spent() inside
#     it, took is taken off, so the owners of a frame add up to at most the frame. It is "noted", not budgeted: it
#     does not count against the cap. close_spent() closes a scope as budgeted work instead (the body's room).
#     Whoever has no budget at hand uses the static begin()/end(), which go to the budget shared (share(): the
#     window's, kept as Engine's meta while it is in the tree); nothing where none is. A scope never spans a frame:
#     what is left open when the frame rolls is closed there and counted ("unclosed" in the line).
#   - phases: FrameMarks' two nodes, the first and the last to process in the tree, mark where the nodes' _process
#     begins and ends, so the frame's work splits into "before" (process_frame's handlers, the calls deferred since
#     the last frame), "nodes" (every node's _process) and "after" (the calls deferred in this frame, timers, tweens,
#     and the nodes freed: queue_free() is paid there). What no scope claimed of each is "<phase>.other".
#   - counts: the nodes and the static memory the frame gained or lost ("nodes", "mem_mb"), from Performance: a frame
#     that freed thousands of rooms, or gave gigabytes back, says so.
#   - the main thread's own clock (Linux: /proc/thread-self/schedstat, read once a frame): how much of the frame it
#     ran ("ran_ms"), how much it stood ready with no processor to run on ("queued_ms": the machine was busy), and
#     the rest ("blocked_ms"): asleep, waiting for something -- a lock another thread holds, the graphics driver
#     making a shader's programs, a file, the display. A frame of seconds that ran for milliseconds was not the
#     scripts' work, whatever owner it stood in: the frames of 2026-10-01 were of that kind (TASK.md). The whole
#     frame's blocked time holds the wait for the display and a frame-rate cap's sleep, so the clock is read again
#     as the work ends: "work_ran_ms" and "work_blocked_ms" are the process step's own.
#   - waits (2026-10-11; frames of 2-11 s in before.other that ran 10-30 ms, nothing built, the window at rest): what
#     the main thread was blocked on, by the kernel's name for the wait, read from a thread of its own while a frame
#     runs past 15 ms (MainThreadWaits.AFTER_USEC): "waits_ms" in the line, and the longest one in words in the
#     printed line ("waiting longest on drm_syncobj_array_wait_timeout (the GPU), 11500 ms"). Linux only, watched.
#   - held (PERF.50): how long the frame held the main thread (held_usec(): the process step whole and the drawing's
#     own CPU), in every frame: "held_ms" in a long frame's line; a frame is long when it held past LONG_FRAME_USEC
#     too; and once a minute a line of HeldMeter's ({"minute": true, ...}: the median, p99, worst, and the frames
#     held past 15, 33 and 100 ms).
#   The three below are the frame's detail, gathered only with INDEMMA_FRAME_DETAIL=1 (`detail`; a perf run's switch,
#   off in play, where they would cost /proc reads and strings in every frame):
#   - pieces (2026-10-23; long frames of kit.load, room.ground, fill with no word of which room or model): a scope may
#     name what it works on (begin(owner, what): a room's id, a model's path), and the line keeps each owner's count
#     of pieces and the named one that took the most of it, its own time summed ("pieces": {owner: {"n", "what",
#     "ms"}}); an owner none of whose pieces is named is left out.
#   - loads' clocks: the scopes of CLOCKED owners (a file loaded on the main thread) read the thread's clock and its
#     disk reads (/proc/thread-self/io: read_bytes, what the disk itself gave, not the page cache) as they open and
#     close, so the line tells a load's work from its wait ("clocked": {owner: {"ms", "ran_ms", "blocked_ms",
#     "disk_mb"}}): a load that ran most of its time was the engine decoding, not the disk.
#   - the frame's disk and pipelines: the main thread's disk reads in the frame ("disk_mb", and "read_mb" with the
#     page cache's), and the pipelines the renderer compiled in it, by kind ("pipelines": PIPELINE_MONITORS; 0 on
#     Compatibility and headless): a frame whose drawing waited on the GPU while pipelines were made was a shader's.
#     With detail on, "gpu" too: the root viewport's measured GPU and CPU render time (a frame or two behind) and the
#     frame's draw calls and primitives.
# The line's "top" is the frame's largest owners in milliseconds, the phases' remainders and the time after the work
# ("draw": the renderer, the wait for the display, the next frame's input and physics) among them. A frame over
# TOLD_USEC is also printed, once a second at most, so the game's own log names it.

enum Mode { REST, FILLING, STEP }

## The cap of a frame by mode (REST, FILLING, STEP), in microseconds.
const CAP_USEC: PackedInt32Array = [6000, 12000, 3000]
const LONG_FRAME_USEC: int = 25000
const LONG_FRAME_SLACK_USEC: int = 8000
const FLUSH_USEC: int = 2000000
const LINES_PER_SECOND: int = 8
const LOG_LIMIT_BYTES: int = 1 << 20
const MODE_NAMES: PackedStringArray = ["rest", "filling", "step"]
## The name of Engine's meta the budget shared is kept under (share()).
const SHARED: StringName = &"MumeFrameBudget"
## How many owners a long frame's "top" names, and the frame printed besides being written.
const TOP_OWNERS: int = 6
const TOLD_USEC: int = 250000
## The switch of the frame's detail (the header): "1" gathers the pieces, the loads' clocks, the disk and pipelines.
const DETAIL_ENV: String = "INDEMMA_FRAME_DETAIL"
## The owners whose scopes are clocked (the header's "loads' clocks"): a file loaded on the main thread.
const CLOCKED: Array[StringName] = [&"kit.load"]
## The main thread's reads, by the kernel (Linux): "rchar" every byte read, "read_bytes" those the disk gave.
const IO_PATH: String = "/proc/thread-self/io"
## The engine's monitors of the pipelines a RenderingDevice renderer compiled, by what asked for them (as
## MapLighting.PIPELINE_MONITORS), and their names in the line.
const PIPELINE_MONITORS: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_CANVAS,
	Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
const PIPELINE_NAMES: PackedStringArray = ["canvas", "mesh", "surface", "draw", "specialization"]

## Whether the frame's detail is gathered (DETAIL_ENV, read once as the budget is made; a test may set it before
## the first scope). Off, a scope keeps no name and no frame reads /proc or the pipelines.
var detail: bool = OS.get_environment(DETAIL_ENV) == "1"
## Where long frames are written; "" writes none.
var log_path: String = "user://logs/frames.jsonl"
var log_limit_bytes: int = LOG_LIMIT_BYTES

var mode: Mode = Mode.REST
var _frame: int = -1
var _frame_started: int = 0
var _spent: Dictionary[StringName, int] = {}
var ran: Dictionary[StringName, int] = {}
var _forced: Dictionary[StringName, int] = {}
var _total: int = 0
## The tree watched (watch()), and when the frame `_drawn_frame` reached its drawing (frame_pre_draw).
var _tree: SceneTree = null
var _drawn_at: int = 0
var _drawn_frame: int = -1
var _lines: PackedStringArray = []
## The thread writing lines to the log (flush_in_background()), or null.
var _writer: Thread = null
var _flushed_at: int = 0
var _second: int = 0
var _second_lines: int = 0
var _dropped: int = 0
## The last frame closed, with its measured times: for tests and the probe.
var last_frame: Dictionary = {}
## How long the frames held the main thread, a minute at a time (HeldMeter; PERF.50 (c)): every frame closed is added,
## and the minute's line goes to the log among the long frames.
var meter: HeldMeter = HeldMeter.new()
var delays: DelayMeter = DelayMeter.new()
## Whether the root viewport's GPU time is measured (watch(): not headless).
var _gpu_measured: bool = false
## Noted work (scopes), by owner, in microseconds: attributed, not budgeted.
var _noted: Dictionary[StringName, int] = {}
## The scopes open, innermost last: each one's owner, when it was opened and what was attributed inside it since.
var _scopes: Array[StringName] = []
var _scope_started: PackedInt64Array = []
var _scope_inside: PackedInt64Array = []
## What counted against the cap inside each scope open (spent(), a scope closed as spent).
var _scope_capped: PackedInt64Array = []
## What each scope open names (open()'s `what`), and, for a CLOCKED owner's, the thread's clock and disk reads as it
## opened ([ran ns, queued ns, read_bytes]; empty for the others).
var _scope_what: PackedStringArray = []
var _scope_clock: Array[PackedInt64Array] = []
## This frame's pieces by owner: {what: own usec} and the count (the header's "pieces").
var _pieces: Dictionary[StringName, Dictionary] = {}
var _piece_counts: Dictionary[StringName, int] = {}
## This frame's CLOCKED scopes by owner: [usec, ran usec, queued usec, disk bytes], each scope's whole time.
var _clocked: Dictionary[StringName, PackedInt64Array] = {}
## Where the thread's reads are read ("" once it failed), and its reads [read_bytes, rchar] and the pipelines compiled
## (by PIPELINE_MONITORS) when the frame began.
var _io_path: String = IO_PATH
var _disk_at_start: PackedInt64Array = [-1, -1]
var _pipelines_at_start: PackedInt64Array = []
## What counts against the frame's cap, and how much of it was forced: spent(), and the whole time of a scope
## closed as spent (close_spent()), the scopes noted inside it included -- the body's room took the step's frame
## whatever its parts are called.
var _cap_used: int = 0
var _cap_forced: int = 0
## close() calls that named another owner than the scope they closed.
var _mismatched: int = 0
## Everything attributed in this frame so far, spent or noted, each piece's own time: read by a caller that times a
## stretch itself (MapWindow.charge_split()) to leave out what scopes inside the stretch already took.
var attributed: int = 0
var charged: int = 0
## Scopes the frame's roll found open (a close() missing): counted, closed there.
var _unclosed: int = 0
## When the nodes' _process began and ended in this frame (FrameMarks), 0 where not marked.
var _nodes_began: int = 0
var _nodes_ended: int = 0
## What was attributed before the nodes began and by the time they ended, for the phases' remainders.
var _attributed_before: int = 0
var _attributed_nodes: int = 0
## The node count and the static memory when the frame began.
var _nodes_at_start: int = 0
var _memory_at_start: int = 0
var _told_second: int = -1
## The main thread's clock: where it is read (SCHEDSTAT, "" where there is none), and its run and queued times in
## nanoseconds when the frame began.
const SCHEDSTAT: String = "/proc/thread-self/schedstat"
var _clock_path: String = SCHEDSTAT
var _ran_at_start: int = -1
var _queued_at_start: int = 0
var _ran_at_draw: int = -1
var _queued_at_draw: int = 0
## What the main thread waited on in the frame under way, by the kernel's name for the wait (MainThreadWaits; watched on
## Linux only), and the waits of the frame being closed.
var main_waits: MainThreadWaits = MainThreadWaits.new()
var _frame_waits: Dictionary = {}
## Long frames written since the start, and the longest: for the tests and the probes.
var long_frames: int = 0
var longest_usec: int = 0

func watch(tree: SceneTree) -> void:
	unwatch()
	_tree = tree
	if tree != null:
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
	if not RenderingServer.render_loop_enabled:
		delays.unseen()

func _on_window_input(event: InputEvent) -> void:
	if (event is InputEventKey and not event.is_echo()) or event is InputEventMouseButton:
		delays.input(Time.get_ticks_usec(), Engine.get_process_frames())

func _on_post_draw() -> void:
	delays.drawn(Time.get_ticks_usec())

func _on_pre_draw() -> void:
	_drawn_at = Time.get_ticks_usec()
	_drawn_frame = Engine.get_process_frames()
	# The thread's clock at the end of the work, so that a long frame tells its work's share of it apart from the
	# drawing's and the wait for the display.
	var clock: PackedInt64Array = thread_clock()
	_ran_at_draw = clock[0]
	_queued_at_draw = clock[1]

## Registers this budget as the one begin()/end() go to, where none is (the first window in the tree). Kept as Engine's
## meta, which holds a reference: no static state, and a RefCounted may not be an Engine singleton.
func share() -> void:
	if not Engine.has_meta(SHARED):
		Engine.set_meta(SHARED, self)

func unshare() -> void:
	if Engine.has_meta(SHARED) and Engine.get_meta(SHARED) == self:
		Engine.remove_meta(SHARED)

## The budget shared, or null.
static func shared() -> FrameBudget:
	if not Engine.has_meta(SHARED):
		return null
	var budget: FrameBudget = Engine.get_meta(SHARED)
	return budget

## Opens a scope on the budget shared; nothing where there is none. Every begin() has its end().
## The main thread only: the scopes are its own (a worker's call does nothing).
static func begin(owner: StringName, what: String = "") -> void:
	Prof.begin(owner, what)   # a Tracy zone per scope when profiling (src/shared/core/prof.gd); else one check
	if Threads.main() and Engine.has_meta(SHARED):
		var budget: FrameBudget = Engine.get_meta(SHARED)
		budget.open(owner, what)

static func end(owner: StringName = &"") -> void:
	Prof.end(owner)
	if Threads.main() and Engine.has_meta(SHARED):
		var budget: FrameBudget = Engine.get_meta(SHARED)
		budget.close(owner)

## Opens a scope: main-thread work of `owner` from here to close() (the header), on `what` where it names it.
func open(owner: StringName, what: String = "") -> void:
	roll()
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

## Closes the innermost scope and notes its own time to its owner. Returns that time. `owner`, where given, is the
## scope meant: another one open in its place is counted ("mismatched" in the line) and closed all the same.
func close(owner: StringName = &"") -> int:
	if owner != &"" and not _scopes.is_empty() and _scopes[_scopes.size() - 1] != owner:
		_mismatched += 1
	var own: int = _close(false)
	if own < 0:
		return 0
	var closed: StringName = _closed_owner
	var noted_so_far: int = _noted.get(closed, 0)
	_noted[closed] = noted_so_far + own
	var ran_so_far: int = ran.get(closed, 0)
	ran[closed] = ran_so_far + own
	attributed += own
	if detail:
		count_piece(closed, _closed_what, own)
	return own

## Closes the innermost scope as budgeted work of its owner (spent()), `forced` as there. Returns its own time. Its
## whole time counts against the frame's cap, the scopes noted inside it too.
func close_spent(forced: bool = false) -> int:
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
	_cap_used += _closed_uncapped
	charged += _closed_uncapped
	if forced:
		_cap_forced += _closed_uncapped
	return own

var _closed_owner: StringName = &""
var _closed_what: String = ""
## Of the scope last closed, the time that had not counted against the cap yet.
var _closed_uncapped: int = 0

## Pops the innermost scope: its own time (what was attributed inside it taken off), -1 where none is open; the
## scope round it is told of the whole of it, and of what of it counts against the cap (all of it where `capped`).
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
		_scope_what.remove_at(at)
		_scope_clock.remove_at(at)
	_scopes.remove_at(at)
	_scope_started.remove_at(at)
	_scope_inside.remove_at(at)
	_scope_capped.remove_at(at)
	if at > 0:
		_scope_inside[at - 1] += elapsed
		_scope_capped[at - 1] += maxi(elapsed, counted) if capped else counted
	return own

## Counts a piece of `owner`'s work on `what`, `usec` of its own (the header's "pieces").
func count_piece(owner: StringName, what: String, usec: int) -> void:
	var pieces_so_far: int = _piece_counts.get(owner, 0)
	_piece_counts[owner] = pieces_so_far + 1
	if not _pieces.has(owner):
		_pieces[owner] = {}
	if what.is_empty():
		return
	var by_what: Dictionary = _pieces[owner]
	by_what[what] = TypedRead.int_val(by_what.get(what, 0)) + usec

## Adds a CLOCKED scope's whole time, `elapsed`, to its owner's, with what the thread ran and was queued and the disk
## gave since `at_open` ([ran ns, queued ns, read_bytes]).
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

## Notes `usec` of main-thread work to `owner` without a scope (a time the caller measured itself).
func note(owner: StringName, usec: int) -> void:
	roll()
	usec = maxi(0, usec)
	var noted_so_far: int = _noted.get(owner, 0)
	_noted[owner] = noted_so_far + usec
	attributed += usec
	if detail:
		count_piece(owner, "", usec)
	if not _scopes.is_empty():
		_scope_inside[_scopes.size() - 1] += usec

## The nodes' _process begins (FrameMarks' first node) and ends (its last).
func mark_nodes_begin() -> void:
	roll()
	_nodes_began = Time.get_ticks_usec()
	_attributed_before = attributed

func mark_nodes_end() -> void:
	_nodes_ended = Time.get_ticks_usec()
	_attributed_nodes = attributed

## This frame's noted work so far: owner -> microseconds.
func noted() -> Dictionary:
	return _noted.duplicate()

## Starts (or goes on with) this frame, with the cap of `frame_mode`.
func begin_frame(frame_mode: Mode) -> void:
	roll()
	mode = frame_mode

## How many microseconds an owner may spend now: what is left of the frame's cap. 0 means none.
func take(_owner: StringName, _priority: int) -> int:
	roll()
	return maxi(0, CAP_USEC[mode] - _cap_used)

## Charges `usec` to `owner` in this frame; `forced` for work that ran past what take() gave (see the header).
func spent(owner: StringName, usec: int, forced: bool = false) -> void:
	roll()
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
	_cap_used += usec
	charged += usec
	if forced:
		_cap_forced += usec
	if not _scopes.is_empty():
		_scope_inside[_scopes.size() - 1] += usec
		_scope_capped[_scopes.size() - 1] += usec

func stretch(owner: StringName, own: int, capped: int, left: int) -> void:
	roll()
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
	_cap_used += capped
	charged += capped
	_cap_forced += over
	if not _scopes.is_empty():
		_scope_inside[_scopes.size() - 1] += own
		_scope_capped[_scopes.size() - 1] += capped

## This frame so far: owner -> microseconds spent.
func report() -> Dictionary:
	return _spent.duplicate()

## The frame's cap, by its mode.
func cap() -> int:
	return CAP_USEC[mode]

## Closes the frame before where Engine has gone on to another.
func roll() -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _frame:
		return
	var now: int = Time.get_ticks_usec()
	# A scope left open (a close() missing) ends with its frame: counted, and told in the line.
	_unclosed = _scopes.size()
	while not _scopes.is_empty():
		close()
	_frame_waits = main_waits.take(now) if main_waits.watching() else {}
	# The thread's clock as this frame ends is the next one's start: one read for both.
	var clock: PackedInt64Array = thread_clock()
	if _frame >= 0 and frame == _frame + 1:
		var work: int = _drawn_at - _frame_started if _drawn_frame == _frame and _drawn_at >= _frame_started else -1
		close_frame(now - _frame_started, work, clock)
	_frame = frame
	_frame_started = now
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
	_attributed_before = 0
	_attributed_nodes = 0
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

## The calling thread's run time and its time ready but not running, in nanoseconds since it began: [-1, 0] where the
## system does not tell (not Linux), after which it is not asked again.
func thread_clock() -> PackedInt64Array:
	if not _clock_path.is_empty():
		var file := FileAccess.open(_clock_path, FileAccess.READ)
		if file != null:
			var parts: PackedStringArray = file.get_line().split(" ", false)
			if parts.size() >= 2:
				return [parts[0].to_int(), parts[1].to_int()]
		_clock_path = ""
	return [-1, 0]

## The calling thread's reads since it began: [read_bytes (what the disk gave), rchar (every byte, the page cache's
## too)], [-1, -1] where the system does not tell (not Linux), after which it is not asked again.
func disk_reads() -> PackedInt64Array:
	if not _io_path.is_empty():
		var file := FileAccess.open(_io_path, FileAccess.READ)
		if file != null:
			var found: PackedInt64Array = [-1, -1]
			# Line by line: a /proc file's length is 0, so get_as_text() reads nothing.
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

## The pipelines the renderer has compiled since the program began, by PIPELINE_MONITORS (they only grow).
static func pipelines() -> PackedInt64Array:
	var counts := PackedInt64Array()
	for monitor: Performance.Monitor in PIPELINE_MONITORS:
		counts.append(int(Performance.get_monitor(monitor)))
	return counts

## Closes the frame being counted as having lasted `frame_usec`, `work_usec` of it its process step (-1: not
## measured), the thread's clock read as it ended `end_clock` (thread_clock(); [] where not read), and logs it where it
## was long. roll() calls it; a test may, to close a frame of known lengths, with the clock as the drawing began
## (`ran_at_draw`, ns; by default what frame_pre_draw read in this frame).
func close_frame(frame_usec: int, work_usec: int = -1, end_clock: PackedInt64Array = [], ran_at_draw: int = -2) -> void:
	var cap_usec: int = CAP_USEC[mode]
	var over: bool = _cap_used - _cap_forced > cap_usec
	last_frame = {"frame": _frame, "mode": MODE_NAMES[mode], "frame_usec": frame_usec, "work_usec": work_usec,
		"cap_usec": cap_usec, "owners_usec": _total, "over": over, "owners": _spent.duplicate(),
		"forced": _forced.duplicate(), "noted": _noted.duplicate(), "attributed_usec": attributed,
		"unclosed": _unclosed, "mismatched": _mismatched,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - _nodes_at_start,
		"memory": int(Performance.get_monitor(Performance.MEMORY_STATIC)) - _memory_at_start}
	var draw_clock: int = _ran_at_draw if ran_at_draw == -2 else ran_at_draw
	var held: int = held_usec(work_usec, draw_clock if work_usec >= 0 else -1, end_clock[0] if end_clock.size() > 0 else -1)
	last_frame["held_usec"] = held
	var gpu: int = gpu_usec()
	last_frame["gpu_usec"] = gpu
	var closed_at: int = Time.get_ticks_usec()
	meter.add(held, closed_at, gpu)
	if meter.due(closed_at) and not log_path.is_empty():
		var minute: Dictionary = meter.take(closed_at)
		minute["time"] = Time.get_datetime_string_from_system(true)
		minute.merge(delays.summary())
		_lines.append(JSON.stringify(minute))
		var slow: String = delays.warning()
		if not slow.is_empty():
			print(slow)
	# The thread's own clock is read as the next frame rolls (roll() calls this first): this frame's share of it.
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
			# The work's own share, where it was measured: what the main thread ran of the process step, and what it
			# slept through there -- the drawing, the wait for the display and a frame-rate cap's sleep left out.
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
	if not _lines.is_empty() and Time.get_ticks_usec() - _flushed_at >= FLUSH_USEC:
		flush_in_background()

## The root viewport's GPU time of the last frame it drew (a frame or two behind), usec; -1 where it is not measured.
func gpu_usec() -> int:
	if not _gpu_measured or _tree == null or not is_instance_valid(_tree) or _tree.root == null:
		return -1
	return int(RenderingServer.viewport_get_measured_render_time_gpu(_tree.root.get_viewport_rid()) * 1000.0)

## How long a frame held the main thread (PERF.50, HeldMeter): its process step `work_usec` whole, and what the thread
## ran between the drawing's start and the frame's end (its clock in ns at `ran_at_draw` and `ran_at_end`): the
## renderer's CPU and a shader compiled there, not its waits for the GPU or the display. -1 where the work was not
## measured (headless, the drawing not seen); the work alone where the clock is not told.
static func held_usec(work_usec: int, ran_at_draw: int, ran_at_end: int) -> int:
	if work_usec < 0:
		return -1
	if ran_at_draw < 0 or ran_at_end < ran_at_draw:
		return work_usec
	@warning_ignore("integer_division")
	return work_usec + (ran_at_end - ran_at_draw) / 1000

## Adds to last_frame what a long frame tells besides its owners (the header): "pieces", "clocked", "disk" ([read_bytes,
## rchar] in the frame) and "pipelines" (compiled in it, by kind, where any were).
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
	# What the renderer last drew: the root viewport's GPU time (a frame or two behind) and the frame's draws and
	# primitives, so a long frame's drawing can be told GPU-bound or not.
	if _tree != null and is_instance_valid(_tree) and _tree.root != null:
		var root_rid: RID = _tree.root.get_viewport_rid()
		last_frame["gpu"] = {"gpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_gpu(root_rid), 0.01),
			"cpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_cpu(root_rid), 0.01),
			"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"prims": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}

## The frame's phases in microseconds (the header): {"before", "nodes", "after"} where FrameMarks marked the frame,
## each with what no owner claimed of it ("before.other", "nodes.other", "after.other"); {"other"} for the work no
## owner claimed where it did not; and "draw", the frame past its work, where the work was measured. Headless the
## work's end is not known: "after" then runs to the frame's end.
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
		result["nodes.other"] = maxi(0, nodes - (_attributed_nodes - _attributed_before))
		result["after.other"] = maxi(0, after - (attributed - _attributed_nodes))
	else:
		result["other"] = maxi(0, work - attributed)
	if work_usec >= 0:
		result["draw"] = maxi(0, frame_usec - work_usec)
	return result

## The frame's largest owners, [[name, milliseconds], ...], at most TOP_OWNERS: the budgeted and the noted owners, what
## no owner claimed of each phase, and the time after the work.
func top_owners(frame_phases: Dictionary) -> Array:
	var all: Array = []
	for owner: StringName in _spent:
		all.append([String(owner), _spent[owner]])
	for owner: StringName in _noted:
		all.append([String(owner), _noted[owner]])
	for part: String in ["before.other", "nodes.other", "after.other", "other", "draw"]:
		if TypedRead.int_val(frame_phases.get(part, 0)) > 0:
			all.append([part, TypedRead.int_val(frame_phases[part])])
	all.sort_custom(func(a: Array, b: Array) -> bool: return TypedRead.int_val(a[1]) > TypedRead.int_val(b[1]))
	var top: Array = []
	for entry: Array in all.slice(0, TOP_OWNERS):
		top.append([entry[0], snappedf(TypedRead.int_val(entry[1]) / 1000.0, 0.01)])
	return top

## The threshold of a long frame by its whole time: LONG_FRAME_USEC, or the frame paced to Engine.max_fps plus the
## slack where that is more.
func long_frame_usec() -> int:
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
	var line: Dictionary = {"time": Time.get_datetime_string_from_system(true), "frame": _frame, "mode": MODE_NAMES[mode],
		"work_ms": snappedf(work_usec / 1000.0, 0.01) if work_usec >= 0 else -1,
		"frame_ms": snappedf(frame_usec / 1000.0, 0.01), "cap_ms": cap_usec / 1000.0,
		"owners_ms": snappedf(_total / 1000.0, 0.01), "over": over, "owners": owners, "forced": forced,
		"noted": noted_owners, "phases_ms": phases_ms, "top": top,
		"nodes": TypedRead.int_val(last_frame.get("nodes", 0)), "mem_mb": snappedf(TypedRead.int_val(last_frame.get("memory", 0)) / 1048576.0, 0.1)}
	if TypedRead.int_of(last_frame, "held_usec", -1) >= 0:
		line["held_ms"] = snappedf(TypedRead.int_val(last_frame["held_usec"]) / 1000.0, 0.01)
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
	# The game's own log names a frame the player felt, once a second at most.
	# By its work where that was measured; headless by its whole time; a window not drawn (a frame a second) not at all.
	var felt: int = work_usec if work_usec >= 0 else (frame_usec if DisplayServer.get_name() == "headless" else 0)
	if felt >= TOLD_USEC and second != _told_second:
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

## A frame's top owners as words: "step 11912 ms, nodes.other 204 ms", with the piece that took the most of an owner of
## more than one, or of one that names it (`pieces`, the line's): "kit.load 284 ms (3, most res://a.glb 210 ms)".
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

## The printed words for a long line's loads' clocks, disk and pipelines: "; kit.load ran 250 ms, blocked 20 ms, 3.2 MB
## from the disk; the disk 3.4 MB (5.0 MB read); pipelines compiled 12 (surface 10, draw 2)", "" where there is none.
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

## Writes the lines kept to the log now, on the calling thread, after the write under way on the writer's thread: for
## the owner leaving the tree and the tests.
func flush() -> void:
	_flushed_at = Time.get_ticks_usec()
	finish_writing()
	if not _lines.is_empty() and not log_path.is_empty():
		write_lines(log_path, older_path(), log_limit_bytes, _lines)
	_lines.clear()

## Writes the lines kept on a thread of its own, so that the frame does not wait for the disk: an append to a file on
## ext4 waits for the journal's commit when one is under way, and with the disk busy (the game's own saves of some
## megabytes, other programs' builds and tests) that held the main thread 0.6-11.5 s, in "before.other", since
## roll() writes here at a frame's start (2026-10-11). One write at a time: while one is under way the lines wait.
## Only a budget watched writes so, since its owner flushes (and so ends the thread) as it leaves the tree; one not
## watched (a window never in the tree, a tool) writes at once, as before.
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

## Waits for the write under way on the writer's thread, if there is one.
func finish_writing() -> void:
	if _writer != null:
		_writer.wait_to_finish()
		_writer = null

## Appends `lines` to the log at `path`, renaming it to `older` first where it has grown past `limit` bytes. Touches
## nothing of a budget's own, so that it can run on a thread of its own.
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

## The log's one predecessor: frames.jsonl -> frames.1.jsonl.
func older_path() -> String:
	return log_path.get_basename() + ".1." + log_path.get_extension()
