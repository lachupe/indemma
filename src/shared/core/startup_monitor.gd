class_name StartupMonitor
extends RefCounted

# What a map load is doing, step by step, for the loading panel (LoadingPanel) and for a log that
# says afterwards where the time went (the user: "a start up progress monitor, with loading map,
# loading shader etc. All steps explained"; docs/current/world-streaming.md, "Loading a map").
#
# A load has two parts. While it is Loading the loader thread (MapExplorer.begin_load()) works
# through the map, the overlay, the land, the local spaces and the rest, and the body cannot move;
# the last step, opening the view, is one frame on the main thread (finish_load()). Then it is
# Settling: the body can move, but the rooms round it, the distant map, the land's mask, the
# graphics and the horizon are still being made over frames, and a frame may hitch until they are
# done. The loader thread calls begin() and end() between its steps; the settling steps have no
# thread of their own and are polled from the main thread (MapExplorer.watch_startup()).
#
# Every method may be called from any thread: the state is behind one Mutex. `changed` is emitted
# only by poll(), which the main thread calls once a frame, so the loader thread never emits into
# the scene. Each step that ends or is skipped appends one JSON line to `log_path`; the run ends
# with a `settled` line: the whole time, the frames over FRAME_SLOW_MS and the worst of them, and the
# pipelines the renderer compiled meanwhile (-1 where it counts none). Only the last KEEP_RUNS runs are
# kept in the file.
#
# The panel is compact (the user, 2026-09-30: "What we lack is a proper progress monitor, esp. on the cold
# start"): one bar for the whole start, each step weighted by its typical time (typical_ms(): the medians of the
# log's last runs, DEFAULT_MS before there are any; progress_of()), and one line naming the step that is being
# waited on (headline()) with, once it is slow, why. The first load of the process also counts the time before it
# (the `boot` step: the engine, the window, the game's scripts), so that its clock starts with the program.

## Something in snapshot() changed since the last poll(). Main thread only.
signal changed

## The two parts of a load, as the panel heads them.
const LOADING: String = "loading"
const SETTLING: String = "settling"
## The shader warm-up's step (STAGES "graphics").
const GRAPHICS: String = "graphics"
const HEADINGS: Dictionary[String, String] = {
	LOADING: "Loading (you cannot move yet)",
	SETTLING: "Settling (you can move; frames may hitch until done)",
}
## The steps, in the order they run: an id, the name the panel shows, the part it belongs to, and what
## it is and why it can take a while.
## `why`, where a step has one, is the short reason the panel's line gives once the step is slow (SLOW_MS), or at
## once where `why_at_once` is set. `unrun`, where a Loading step has one, is why it is skipped when the view begins
## without the loader having run it (begin()).
const STAGES: Array[Dictionary] = [
	{"id": "boot", "name": "Starting the program", "part": LOADING,
		"explain": "The engine, the window, and the game's scripts and screens made, before the first frame: the"
			+ " splash screen stands meanwhile."},
	{"id": "map", "name": "Reading the map", "part": LOADING, "unit": "rooms",
		"why": "Every room of MMapper's export is read and indexed; a bigger world takes longer.",
		"explain": "Every room, exit and mark of MMapper's XML export, indexed. Takes longer the bigger the world."},
	{"id": "overlay", "name": "Reading the overlay", "part": LOADING, "unit": "layers",
		"explain": "The shipped layers and your own edits laid over the map and checked against it."},
	{"id": "land", "name": "Reading the land", "part": LOADING,
		"explain": "The heights of the whole world's land and sea: read once per run, kept for the next map."},
	{"id": "place", "name": "Placing the rooms on the land", "part": LOADING,
		"explain": "Bridges set on their banks, every room given the height of the land under it."},
	{"id": "spaces", "name": "Working out the local spaces", "part": LOADING, "unit": "spaces",
		"explain": "Villages, buildings and caves drawn at their own scale. Quick from the cache; worked out from"
			+ " the rules, the slowest step, only after the map or the rules changed.",
		"why": "Villages and caves are worked out from the rules after the map or the rules changed; later starts"
			+ " read them from the cache."},
	{"id": "elevation", "name": "Raising the ways up and down", "part": LOADING,
		"explain": "The rooms a way up or down leads to, lifted off their level inside their space."},
	{"id": "water", "name": "Setting the water's flow", "part": LOADING,
		"explain": "Which way the water runs in every river and lake room, for the ground to draw."},
	{"id": "edits", "name": "Checking the hand's changes", "part": LOADING,
		"explain": "Whether each hand edit still names the room it was made for: reads the words of those rooms."},
	{"id": "ground", "name": "Working out the roads of the ground", "part": LOADING, "unit": "roads",
		"explain": "Where each road of the world's ground floor crosses into the room beside it, for the land to draw:"
			+ " worked out here once, not on the first step out."},
	{"id": "seat", "name": "Seating the ways up and down", "part": LOADING, "unit": "spaces",
		"explain": "Where the two ways of each space entered from above or below meet, worked out here so that the"
			+ " view's frame need not.",
		"unrun": "in Discovery mode the ways are found as the view opens"},
	{"id": "edges", "name": "Reading the sides of the rooms", "part": LOADING,
		"explain": "The bake's table of every room's sides (walls, doors, openings), read here so that the first room"
			+ " built does not stop the screen to read it."},
	{"id": "view", "name": "Opening the view", "part": LOADING, "unit": "rooms",
		"explain": "One frame on the main thread: the window of rooms, the minimap, the land. The screen stands still.",
		"why": "One long frame; the screen and this clock stand still. On the first start after an update or a shader"
			+ " change it compiles the shaders for your graphics card, which can take a minute; later starts reuse them.",
		"why_at_once": true},
	{"id": "rooms", "name": "Building the rooms around you", "part": SETTLING, "unit": "rooms",
		"explain": "The rooms near the body built in detail, a few a frame, so that the frames keep coming."},
	{"id": "distant", "name": "Drawing the distant map", "part": SETTLING, "unit": "rooms",
		"explain": "The flat map of the whole level, out to the edge: thousands of rooms, made a slice a frame."},
	{"id": "mask", "name": "Preparing the land's mask", "part": SETTLING, "unit": "roads",
		"explain": "Where the land gives way to the rooms, worked out ahead so the first step out finds it ready."},
	{"id": "graphics", "name": "Compiling shaders", "part": SETTLING, "unit": "shaders",
		"explain": "Every kind of surface the game draws is made once off screen, so that the graphics card's programs for"
			+ " it are compiled now, a few a frame, rather than in the frame that first shows it (the Mobile and"
			+ " Compatibility renderers; with --warm-up=on, Forward+ too); the view opens when they are ready. Without"
			+ " it Forward+ compiles as the view first shows things, and these are counted until no more come. Slow on"
			+ " the first run and after a driver or shader change; later it comes from the cache.",
		"why": "Compiling shaders for your graphics card: the first start after an update or a shader change, which can"
			+ " take a few minutes on an integrated one; later starts reuse them. Where they are compiled ahead, the"
			+ " view opens when they are ready."},
	{"id": "horizon", "name": "Drawing the horizon", "part": SETTLING,
		"explain": "The mountains and landmarks the eyes see far off, built once per map on a worker thread."},
	{"id": "renderer", "name": "Renderer", "part": SETTLING,
		"explain": "What draws the world: Forward+ on a discrete GPU, Mobile on an integrated one, or what"
			+ " Settings › Graphics fixed. Decided before the load; a change applies on the next start."},
]
## The step that is not one: the renderer row, filled in by start_run() (renderer_row) and logged
## just before the `settled` line.
const RENDERER: String = "renderer"
## What a step's `source` means, in the panel's words.
const SOURCES: Dictionary[String, String] = {
	"cache": "from the cache",
	"memory": "kept from the last load",
	"run": "worked out from the rules (the map or the rules changed)",
	"read": "read from disk",
	"cold": "compiled from nothing",
	"warm": "from the shader cache",
	"stopped": "stopped with the load; the rest compile when first seen",
	"capped": "stopped after its time; the rest compile when first seen",
}
## What each step typically takes, in ms, before the log has runs to tell (typical_ms()): a warm start of adra.xml
## (27,000 rooms) on the NVIDIA machine, 2026-09-30.
const DEFAULT_MS: Dictionary[String, int] = {"boot": 2000, "map": 1400, "overlay": 50, "land": 100, "place": 400,
	"spaces": 1100, "elevation": 500, "water": 200, "edits": 50, "ground": 150, "seat": 850, "edges": 3000, "view": 1500, "rooms": 3000, "distant": 3000,
	"mask": 600, "graphics": 1000, "horizon": 1500, "renderer": 0}
## How many of the log's last runs typical_ms() takes its medians from.
const TYPICAL_RUNS: int = 20
## A running step this long gets its `why` on the panel's line.
const SLOW_MS: int = 1500
## A running step without a count is taken as this far along at most, however long it runs (progress_of()).
const MOST_GUESSED: float = 0.95
## A frame at least this long counts as a hitch in the `settled` line.
const FRAME_SLOW_MS: float = 100.0
## With no pipeline compiled for this long once the map is loaded, the renderer's compiling is taken as over
## (follow_graphics(), the counted way).
const QUIET_MS: float = 1500.0
## How long the counted graphics step may go on: a body that keeps walking into new sights keeps a pipeline coming
## now and then, and the run has to settle.
const COUNT_CAP_MS: float = 300000.0
## The counted graphics step is "cold" where the frames that brought pipelines took this long (ms) a pipeline or
## more: between the 10 of a warm and the 107 of a cold start on the NVIDIA card (_follow_pipelines()); not measured
## on an integrated GPU.
const COLD_MS_EACH: float = 40.0
## What the counted graphics step's log line names as its count's origin (`counted`).
const PIPELINE_COUNTERS: String = "pipeline-counters"
## A start whose resident plus swapped memory passes this share of the machine's RAM gets a warning line (FIX.821):
## a warning, never a failure; the run settles as it would.
const WARN_SHARE: float = 0.5
## How many runs the log keeps.
const KEEP_RUNS: int = 200
const LOG_PATH: String = "user://logs/startup.jsonl"

## Where the lines go; "" writes none (the synthetic tests).
var log_path: String = LOG_PATH
## What fills the renderer row at start_run(): a Callable returning {label, note}, given by whoever makes the monitor
## (the explorer gives RendererChoice.summary, which lives in a layer above this one). Not given (the synthetic
## tests), the row is done with no words.
var renderer_row: Callable = Callable()
## What gives the game's own footprint for every line (memory_now()): ProcessMemory.read where not given; the tests give
## their own figures.
var memory_reader: Callable = ProcessMemory.read
## The machine's RAM in MB as the warning reads it (memory_warning()); 0 takes the system's.
var physical_mb: int = 0
## The settle line's memory words and warning, as last written (the tests read them): "" before a run settled.
var memory_said: String = ""
var memory_warned: String = ""

func _init(row: Callable = Callable()) -> void:
	renderer_row = row

var _lock := Mutex.new()
## By id: {state: "waiting" | "running" | "done" | "skipped" | "failed", done, total, t0_ms, ms, thread,
## source, note, extra}. t0_ms counts from the run's start.
var _stages: Dictionary[String, Dictionary] = {}
var _run: String = ""
var _started_ms: int = 0
var _active: bool = false
var _settled: bool = false
var _settled_ms: int = 0
## Whether the Loading part is over (opening the view has ended), and when, from the run's start.
var _loaded: bool = false
var _loaded_ms: int = 0
var _error: String = ""
var _map_path: String = ""
var _slow_frames: int = 0
var _worst_ms: float = 0.0
## When the last frame was noted (note_frame()), by Time.get_ticks_usec().
var _last_frame_usec: int = 0
var _dirty: bool = false
## Loads made by this process, so that a second map loaded in one run is a run of its own.
static var _loads: int = 0
## How "view" ends once its frame has been drawn (end(), note_frame()), or null while it has not ended.
var _view_end: Variant = null
## When the first frame of the run went by (note_frame()), from the run's start, or -1 before it.
var _first_frame_ms: int = -1
## What each step typically takes (typical_ms()), read as the run starts.
var _typical: Dictionary[String, int] = {}
## By step id, a running step's word for the panel that is not logged: the shader in hand and for how long.
var _live: Dictionary[String, String] = {}
## The warm-up as follow_graphics() follows it: its pieces at the start, the last count left, and whether a frame
## over FRAME_SLOW_MS came while it drew.
var _warm_total: int = 0
var _warm_left: int = 0
var _warm_cold: bool = false
## The pipelines the RenderingDevice renderers compile, as follow_graphics() follows them: the engine's count when
## last looked at (-1 before the run's first look, and where none are counted), and how many have come since that
## first look. Then, where they are the graphics step (no warm-up): whether the step was begun for them, whether the
## map was already loaded at the last look, for how long none has come since (ms, by the frames' lengths as given),
## for how long the step has run (the same), and the frames that brought some while it ran: their time and how
## many they brought.
var _pipe_last: int = -1
var _pipe_count: int = 0
var _pipe_step: bool = false
var _pipe_open: bool = false
var _pipe_quiet_ms: float = 0.0
var _pipe_ms: float = 0.0
var _pipe_busy_ms: float = 0.0
var _pipe_busy: int = 0

## Starts a run: every step waiting, the clock at 0. `map_path` goes in the log's `settled` line. Main thread.
## The process's first load, started within its first frames (the game's _ready()), starts its clock with the
## program instead and ends the `boot` step at once with the time before it, the window's and the scripts' (by
## Engine.get_process_frames(), so that a map loaded later from the menu does not count the minutes before it).
func start_run(map_path: String = "") -> void:
	var typical: Dictionary[String, int] = typical_ms(log_path)
	_lock.lock()
	var booting: bool = _loads == 0 and Engine.get_process_frames() <= 2
	_loads += 1
	_run = "%s-%d-%d" % [Time.get_datetime_string_from_system(true).replace(":", ""), OS.get_process_id(), _loads]
	_started_ms = 0 if booting else Time.get_ticks_msec()
	_typical = typical
	_live.clear()
	_view_end = null
	_first_frame_ms = -1
	_warm_total = 0
	_warm_left = 0
	_warm_cold = false
	_pipe_last = -1
	_pipe_count = 0
	_pipe_step = false
	_pipe_open = false
	_pipe_quiet_ms = 0.0
	_pipe_ms = 0.0
	_pipe_busy_ms = 0.0
	_pipe_busy = 0
	_active = true
	_settled = false
	_settled_ms = 0
	_loaded = false
	_loaded_ms = 0
	_error = ""
	_map_path = map_path
	_slow_frames = 0
	_worst_ms = 0.0
	_last_frame_usec = Time.get_ticks_usec()
	_stages.clear()
	for stage: Dictionary in STAGES:
		_stages[stage["id"]] = {"state": "waiting", "done": 0, "total": 0, "t0_ms": 0, "ms": 0, "thread": "",
			"source": "", "note": "", "extra": {}}
	var renderer: Dictionary = renderer_row.call() if renderer_row.is_valid() else {"label": "", "note": ""}
	_stages[RENDERER].merge({"state": "done", "thread": "main", "label": str(renderer["label"]),
		"note": str(renderer["note"])}, true)
	_dirty = true
	_lock.unlock()
	if booting:
		_stages["boot"]["t0_ms"] = 0
		_stages["boot"]["state"] = "running"
		end("boot")
	else:
		skip("boot", "the program was already running")

## A running step's word for the panel, not logged: what it has in hand now ("" takes it away).
func tell(id: String, text: String) -> void:
	_lock.lock()
	if _stages.has(id) and str(_live.get(id, "")) != text:
		_live[id] = text
		_dirty = true
	_lock.unlock()

## Set while the shader warm-up still compiles its set (StartupWatch.watch_startup(), ShaderWarmup.holding_load()):
## the view is not opened meanwhile, and "view" does not begin, so that the panel's line is the graphics step's
## count. Main thread.
var view_held: bool = false

## What the graphics step's log line says beyond its own `extra` (StartupWatch.begin_warmup(), from
## ShaderWarmup.graphics_extra()): the warm-up's modes where they are not the default's, and what its sentinel found of
## the last start. Empty on a start like any other, whose line is then as it always was. Main thread.
var graphics_extra: Dictionary = {}

## Whether the view may be opened now that the loader thread is done (MapExplorer._process()): false the first
## time it is asked, which begins "view", so that the frame drawn before the long one already names it and says
## why the screen will stand still; true after that, and where no run is going.
func may_open_view() -> bool:
	if view_held and is_active():
		return false
	if not is_active() or state_of("view") != "waiting":
		return true
	begin("view")
	return false

## A step starts. "view" starting means the loader is done: a Loading step it neither ran nor skipped -- "seat",
## which LayoutPipeline.load() runs only where asked (not in Discovery mode) -- is skipped then, saying why, so
## that the run can settle.
func begin(id: String) -> void:
	Prof.message("startup: %s begins" % id)   # on Tracy's timeline when profiling (src/shared/core/prof.gd)
	if id == "view":
		for stage: Dictionary in STAGES:
			var stage_id: String = stage["id"]
			if stage["part"] == LOADING and stage_id != "view" and state_of(stage_id) == "waiting":
				skip(stage_id, str(stage.get("unrun", "not run this time")))
	_lock.lock()
	if _stages.has(id) and _stages[id]["state"] == "waiting":
		var stage: Dictionary = _stages[id]
		stage["state"] = "running"
		stage["t0_ms"] = Time.get_ticks_msec() - _started_ms
		stage["thread"] = "main" if Threads.main() else "loader"
		_dirty = true
	_lock.unlock()

## How far a running step has got: `done` of `total`, or `done` alone where the total is not known (0).
func count(id: String, done: int, total: int = 0) -> void:
	_lock.lock()
	if _stages.has(id) and _stages[id]["state"] == "running":
		_stages[id]["done"] = done
		_stages[id]["total"] = total
		_dirty = true
	_lock.unlock()

## A step ends. `extra` goes into its log line; its "source" (a key of SOURCES), "done", "total" and "note"
## (a word for the panel) are taken out of it for the step itself.
## "view", ended on the main thread, ends with the next frame (note_frame()) instead: the frame that opened the view is
## drawn after it, and that drawing is where the renderer compiles the first sight's shaders (3.1 s on a cold start,
## xvfb on the NVIDIA card), so that the panel shows the view, and why the screen stands still, until it is done.
func end(id: String, extra: Dictionary = {}) -> void:
	if id == "view" and Threads.main():
		_lock.lock()
		if _stages.has(id) and _stages[id]["state"] == "running":
			_view_end = extra.duplicate()
			_lock.unlock()
			return
		_lock.unlock()
	_finish(id, "done", extra)

## A step that is not needed this time, and why, in words the panel shows.
func skip(id: String, why: String) -> void:
	_finish(id, "skipped", {"note": why})

## The load failed in step `id`: it and every step after it stop, and the run is over.
func fail(id: String, why: String) -> void:
	_finish(id, "failed", {"note": why})
	_lock.lock()
	_error = why
	for key: String in _stages:
		if _stages[key]["state"] in ["waiting", "running"]:
			_stages[key]["state"] = "skipped"
			_stages[key]["note"] = "the load failed"
	_lock.unlock()
	settle()

func _finish(id: String, state: String, extra: Dictionary) -> void:
	Prof.message("startup: %s %s" % [id, state])
	var memory: Dictionary = memory_now()
	_lock.lock()
	if not _active or not _stages.has(id) or _stages[id]["state"] in ["done", "skipped", "failed"]:
		_lock.unlock()
		return
	var stage: Dictionary = _stages[id]
	var now: int = Time.get_ticks_msec() - _started_ms
	if stage["state"] == "waiting":
		stage["t0_ms"] = now
		stage["thread"] = "main" if Threads.main() else "loader"
	if stage["state"] == "running" and stage["thread"] == "":
		stage["thread"] = "main" if Threads.main() else "loader"
	stage["state"] = state
	stage["ms"] = now - TypedRead.int_of(stage, "t0_ms")
	_live.erase(id)
	var rest: Dictionary = extra.duplicate()
	for key: String in ["done", "total"]:
		if rest.has(key):
			stage[key] = TypedRead.int_of(rest, key)
			rest.erase(key)
	# A step that ended counted has done all it had, where it says nothing else: its last count may have been taken a
	# frame before its end.
	if state == "done" and not extra.has("done") and TypedRead.int_of(stage, "total") > 0:
		stage["done"] = stage["total"]
	for key: String in ["source", "note"]:
		if rest.has(key):
			stage[key] = str(rest[key])
			rest.erase(key)
	if id == "graphics":
		rest.merge(graphics_extra)
	stage["extra"] = rest
	if state == "done" and id == "view":
		_loaded = true
		_loaded_ms = now
	_dirty = true
	var line: Dictionary = {"run": _run, "stage": id, "state": state, "t0_ms": stage["t0_ms"], "ms": stage["ms"],
		"done": stage["done"], "total": stage["total"], "thread": stage["thread"], "source": stage["source"],
		"note": stage["note"], "extra": rest}
	line.merge(memory)
	_append(line)
	_lock.unlock()

## A frame of the start went by: counted towards the `settled` line while the run lasts. Its length is `ms` where
## given (the tests), otherwise the time since the last call (or since start_run()) by the clock, not the engine's
## delta, which came out at 129 ms for a frame of 960 ms headless. Returns the length taken. Main thread, once a frame.
func note_frame(ms: float = -1.0) -> float:
	_lock.lock()
	var now: int = Time.get_ticks_usec()
	if ms < 0.0:
		ms = (now - _last_frame_usec) / 1000.0
	_last_frame_usec = now
	if _active and not _settled:
		if _first_frame_ms < 0:
			_first_frame_ms = Time.get_ticks_msec() - _started_ms
		if ms > FRAME_SLOW_MS:
			_slow_frames += 1
		_worst_ms = maxf(_worst_ms, ms)
	var view_end: Variant = _view_end
	_view_end = null
	_lock.unlock()
	if view_end != null:
		var extra: Dictionary = view_end
		_finish("view", "done", extra)
	return ms

## Ends the run once every step is done or skipped (the loading ones, and the settling ones the main
## thread polls): the `settled` line is written and the log cut to its last KEEP_RUNS runs. Whether it
## is settled now.
func settle_if_done() -> bool:
	_lock.lock()
	var open: bool = not _active or _settled
	if not open:
		for id: String in _stages:
			if _stages[id]["state"] in ["waiting", "running"]:
				open = true
				break
	_lock.unlock()
	if not open:
		settle()
	return is_settled()

## Ends the run as it stands: the `settled` line, and the log cut.
func settle() -> void:
	var memory: Dictionary = memory_now()
	_lock.lock()
	if not _active or _settled:
		_lock.unlock()
		return
	_settled = true
	_settled_ms = Time.get_ticks_msec() - _started_ms
	_dirty = true
	var renderer: Dictionary = _stages.get(RENDERER, {})
	if not renderer.is_empty():
		var row: Dictionary = {"run": _run, "stage": RENDERER, "state": renderer["state"], "t0_ms": 0, "ms": 0, "done": 0,
			"total": 0, "thread": renderer["thread"], "source": "", "note": renderer["note"],
			"extra": {"method": renderer.get("label", "")}}
		row.merge(memory)
		_append(row)
	var settled: Dictionary = {"run": _run, "stage": "settled", "state": "failed" if not _error.is_empty() else "done",
		"t0_ms": 0, "ms": _settled_ms, "loading_ms": _loaded_ms, "first_frame_ms": _first_frame_ms,
		"renderer": RenderingServer.get_current_rendering_method(), "frames_over_100ms": _slow_frames,
		"worst_frame_ms": snappedf(_worst_ms, 0.1), "map": _map_path.get_file(), "error": _error,
		"pipelines": _pipe_count if _pipe_last >= 0 else -1}
	settled.merge(memory)
	memory_said = memory_words(memory)
	memory_warned = memory_warning(memory, physical_mb if physical_mb > 0 else physical_now())
	if not memory_warned.is_empty():
		settled["memory_warning"] = memory_warned
	_append(settled)
	_prune()
	_lock.unlock()
	print("Start-up " + memory_said)
	if not memory_warned.is_empty():
		push_warning(memory_warned)

## The game's footprint now, for a log line: {rss_mb, swap_mb, static_mb, video_mb} in MB, -1 where not known (no
## /proc; the video figure off the main thread, where the renderer's counters are not read).
func memory_now() -> Dictionary:
	var own: Dictionary = memory_reader.call() if memory_reader.is_valid() else {}
	return {"rss_mb": TypedRead.int_of(own, "rss_mb", -1), "swap_mb": TypedRead.int_of(own, "swap_mb", -1),
		"static_mb": roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"video_mb": roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0) if Threads.main() else -1}

## The settle line's words: "memory: X GB (Godot's own Y, outside it Z, video V)", from memory_now()'s fields.
static func memory_words(memory: Dictionary) -> String:
	var rss: int = TypedRead.int_of(memory, "rss_mb", -1)
	var own: int = TypedRead.int_of(memory, "static_mb", -1)
	var video: int = TypedRead.int_of(memory, "video_mb", -1)
	var swap: int = TypedRead.int_of(memory, "swap_mb", -1)
	var gb := func(mb: int) -> String: return "%.1f GB" % (mb / 1024.0) if mb >= 0 else "?"
	var words: String = "memory: %s (Godot's own %s, outside it %s, video %s" % [gb.call(rss), gb.call(own),
		gb.call(rss - own) if rss >= 0 and own >= 0 else "?", gb.call(video)]
	if swap > 0:
		words += ", in swap %s" % gb.call(swap)
	return words + ")"

## The warning for a footprint (resident + swapped) over WARN_SHARE of `physical` MB, or "" (also where unknown).
static func memory_warning(memory: Dictionary, physical: int) -> String:
	var rss: int = TypedRead.int_of(memory, "rss_mb", -1)
	if rss < 0 or physical <= 0:
		return ""
	var total: int = rss + maxi(0, TypedRead.int_of(memory, "swap_mb", 0))
	if total <= WARN_SHARE * physical:
		return ""
	return "Start-up memory %.1f GB is over %d %% of this machine's %.1f GB (FIX.821)" % [total / 1024.0,
		roundi(WARN_SHARE * 100.0), physical / 1024.0]

## The machine's RAM in MB, 0 where the system does not say.
static func physical_now() -> int:
	return roundi(TypedRead.num(OS.get_memory_info(), "physical", 0.0) / 1048576.0)

## Emits `changed` if anything changed since the last call. Main thread, once a frame.
func poll() -> void:
	_lock.lock()
	var was: bool = _dirty
	_dirty = false
	_lock.unlock()
	if was:
		changed.emit()

## Whether a run has started and has not settled.
func is_active() -> bool:
	_lock.lock()
	var answer: bool = _active and not _settled
	_lock.unlock()
	return answer

func is_settled() -> bool:
	_lock.lock()
	var answer: bool = _active and _settled
	_lock.unlock()
	return answer

## The state of a step, "" for an id that is none.
func state_of(id: String) -> String:
	_lock.lock()
	var answer: String = str(_stages[id]["state"]) if _stages.has(id) else ""
	_lock.unlock()
	return answer

## Whether a step other than `id` still waits or runs in a run not settled: the world still being prepared beside it (online Play,
## ADR 0242 item 9: on a warm start the shader step GRAPHICS runs on after the rest).
func running_besides(id: String) -> bool:
	_lock.lock()
	var answer: bool = false
	if _active and not _settled:
		for stage: String in _stages:
			if stage != id and _stages[stage]["state"] in ["waiting", "running"]:
				answer = true
				break
	_lock.unlock()
	return answer

## Whether the Loading part is over (its last step, opening the view, has ended) and the run has not settled.
func settling() -> bool:
	_lock.lock()
	var answer: bool = _active and not _settled and _loaded and _error.is_empty()
	_lock.unlock()
	return answer

## A copy of everything, safe to read on any thread: {run, active, elapsed_ms, loaded, loaded_ms, settled, settled_ms, error,
## slow_frames, worst_ms, first_frame_ms, stages: [{id, name, part, explain, why, state, done, total, t0_ms, ms,
## elapsed_ms, thread, source, note, live, typical_ms, extra}, ...] in the order of STAGES}.
func snapshot() -> Dictionary:
	_lock.lock()
	var now: int = Time.get_ticks_msec() - _started_ms
	var stages: Array[Dictionary] = []
	for stage: Dictionary in STAGES:
		var row: Dictionary = stage.duplicate()
		var state: Dictionary = _stages.get(stage["id"], {"state": "waiting"})
		for key: String in state:
			row[key] = state[key]
		row["elapsed_ms"] = now - TypedRead.int_of(row, "t0_ms", 0) if row["state"] == "running" else TypedRead.int_of(row, "ms", 0)
		row["live"] = str(_live.get(stage["id"], ""))
		row["typical_ms"] = TypedRead.int_of(_typical, stage["id"], TypedRead.int_of(DEFAULT_MS, stage["id"], 1000))
		stages.append(row)
	var shot: Dictionary = {"run": _run, "active": _active, "elapsed_ms": now if not _settled else _settled_ms,
		"loaded": _loaded, "loaded_ms": _loaded_ms, "settled": _settled, "settled_ms": _settled_ms, "error": _error,
		"slow_frames": _slow_frames, "worst_ms": _worst_ms, "first_frame_ms": _first_frame_ms, "stages": stages}
	_lock.unlock()
	return shot

## What the panel shows beside a step's name: how far it has got, in its `unit` where it has one, or how long it
## took.
static func describe(row: Dictionary) -> String:
	var state: String = str(row.get("state", "waiting"))
	var done: int = TypedRead.int_of(row, "done", 0)
	var total: int = TypedRead.int_of(row, "total", 0)
	var unit: String = str(row.get("unit", ""))
	var seconds: String = "%.1f s" % (TypedRead.num(row, "elapsed_ms", TypedRead.num(row, "ms")) / 1000.0)
	var counted: String = ""
	if total > 0:
		counted = "%s / %s" % [grouped(done), grouped(total)]
	elif done > 0:
		counted = grouped(done)
	if not counted.is_empty() and not unit.is_empty():
		counted += " " + unit
	if state == "done" and not str(row.get("label", "")).is_empty():
		return str(row["label"])
	match state:
		"waiting":
			return "waiting"
		"running":
			var live: String = str(row.get("live", ""))
			var said: String = seconds
			if total > 0:
				said = counted
			elif done > 0:
				said = "%s so far · %s" % [counted, seconds]
			return said if live.is_empty() else "%s · %s" % [said, live]
		"skipped":
			return "skipped"
		"failed":
			return "failed"
	return seconds if counted.is_empty() else "%s · %s" % [seconds, counted]

## The muted line under a step: what it is and why it can be slow, then how this run went where that needs
## saying: where it came from, or why it was skipped.
static func explanation(row: Dictionary) -> String:
	var text: String = str(row.get("explain", ""))
	var source: String = str(row.get("source", ""))
	var note: String = str(row.get("note", ""))
	var said: PackedStringArray = []
	if not source.is_empty():
		said.append(str(SOURCES.get(source, source)))
	if not note.is_empty():
		said.append(note)
	if said.is_empty():
		return text
	var how: String = "; ".join(said)
	match str(row.get("state", "")):
		"skipped":
			return "%s Skipped: %s." % [text, how]
		"failed":
			return "%s Failed: %s." % [text, how]
	return "%s This time: %s." % [text, how]

## A whole number with its thousands marked, as the panel writes counts.
static func grouped(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

## How far the whole start has got, 0 to 1, from a snapshot(): each step weighted by its typical time, a step done
## as whole, a counted one by its count, one without a count by its time against its typical time (never past
## MOST_GUESSED, so that it keeps moving and never claims to be done); a skipped step weighs nothing. The panel keeps
## the largest value it has shown, since a step that ends skipped leaves the rest a larger share.
static func progress_of(shot: Dictionary) -> float:
	if TypedRead.flag(shot, "settled", false):
		return 1.0
	var weight: float = 0.0
	var done: float = 0.0
	for row: Dictionary in shot.get("stages", []):
		var state: String = str(row.get("state", "waiting"))
		if state == "skipped":
			continue
		var typical: float = maxf(1.0, TypedRead.num(row, "typical_ms", 1000))
		weight += typical
		match state:
			"done", "failed":
				done += typical
			"running":
				var total: int = TypedRead.int_of(row, "total", 0)
				var share: float = 0.0
				if total > 0:
					share = clampf(TypedRead.num(row, "done", 0) / total, 0.0, 1.0)
				else:
					share = minf(MOST_GUESSED, 1.0 - exp(-TypedRead.num(row, "elapsed_ms", 0) / typical))
				done += typical * share
	return clampf(done / weight, 0.0, 1.0) if weight > 0.0 else 0.0

## The step the start is waiting on, for the panel's one line: {id, text, why} from a snapshot(), or an empty id
## where none runs. While loading, the loader's step (the body cannot move until it is done); after, the settling
## step that has run longest; the warm-up, which runs beside them, where nothing else runs or where it has run
## longer and is slow, else named after the step. `why` is the step's reason once it has run SLOW_MS (or at once
## where the step says so), "" before.
static func headline(shot: Dictionary) -> Dictionary:
	var main: Dictionary = {}
	var graphics: Dictionary = {}
	var loaded: bool = TypedRead.flag(shot, "loaded", false)
	for row: Dictionary in shot.get("stages", []):
		if str(row.get("state", "")) != "running":
			continue
		if row["id"] == "graphics":
			graphics = row
		elif not loaded and row["part"] == LOADING:
			main = row
		elif loaded and (main.is_empty() or TypedRead.int_of(row, "elapsed_ms", 0) > TypedRead.int_of(main, "elapsed_ms", 0)):
			main = row
	var slow_graphics: bool = not graphics.is_empty() and TypedRead.int_of(graphics, "elapsed_ms", 0) >= SLOW_MS
	var lead: Dictionary = main
	if main.is_empty() or (slow_graphics and TypedRead.int_of(graphics, "elapsed_ms") > TypedRead.int_of(main, "elapsed_ms", 0)):
		lead = graphics
	if lead.is_empty():
		return {"id": "", "text": "", "why": ""}
	var text: String = "%s · %s" % [lead["name"], describe(lead)]
	if str(lead["id"]) != "graphics" and not graphics.is_empty():
		# Counted without a total where the renderer's own compilations are followed (follow_graphics()).
		text += "; shaders %s" % grouped(TypedRead.int_of(graphics, "done", 0))
		if TypedRead.int_of(graphics, "total", 0) > 0:
			text += " / %s" % grouped(TypedRead.int_of(graphics, "total"))
	var why: String = ""
	if TypedRead.flag(lead, "why_at_once", false) or TypedRead.int_of(lead, "elapsed_ms", 0) >= SLOW_MS:
		why = str(lead.get("why", ""))
	return {"id": str(lead["id"]), "text": text, "why": why}

## What each step typically takes, in ms: the median of its time in the last TYPICAL_RUNS runs of the log at `path`
## that settled without an error (a step done in them), DEFAULT_MS for a step they have not got.
static func typical_ms(path: String) -> Dictionary[String, int]:
	var typical: Dictionary[String, int] = DEFAULT_MS.duplicate()
	IoQueue.settle()
	if path.is_empty() or not FileAccess.file_exists(path):
		return typical
	var by_run: Dictionary[String, Array] = {}
	var good: Array[String] = []
	# One JSON instance, its error code read: JSON.parse_string() logs an engine ERROR for a line that does not parse,
	# and another Godot sharing this user:// (tests run in parallel) may be appending one half-written (FIX.181).
	var json: JSON = JSON.new()
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		if json.parse(line) != OK:
			continue
		var parsed: Variant = json.data
		if not parsed is Dictionary:
			continue
		var entry: Dictionary = parsed
		var run: String = str(entry.get("run", ""))
		if entry.get("stage") == "settled":
			if entry.get("state") == "done":
				good.append(run)
		elif entry.get("state") == "done":
			if not by_run.has(run):
				by_run[run] = []
			by_run[run].append(entry)
	var times: Dictionary[String, Array] = {}
	for run: String in good.slice(maxi(0, good.size() - TYPICAL_RUNS)):
		for entry: Dictionary in by_run.get(run, []):
			var id: String = str(entry.get("stage", ""))
			if not times.has(id):
				times[id] = []
			times[id].append(TypedRead.int_of(entry, "ms", 0))
	for id: String in times:
		if DEFAULT_MS.has(id):
			var sorted: Array = times[id]
			sorted.sort()
			var median: int = sorted[sorted.size() >> 1]
			typical[id] = maxi(1, median)
	return typical

## Follows the shader warm-up (MapLighting.warm_up(), warm_progress()) once a frame, as the graphics step: begun
## with its pieces as it starts, counted, told the shader in hand and how long it has had it, ended with where its
## programs came from -- "cold" where a frame over FRAME_SLOW_MS came while it drew, "warm" where none did, or
## stopped, by the load or by its time cap, with pieces left -- or skipped, saying why. `frame_ms` is the frame's
## length (note_frame()), `loading` whether the map is still loading. Main thread.
## `pipelines`, where `warm` has it (Forward+ and Mobile; -1 or missing elsewhere), is how many pipelines the
## renderer has compiled by itself: those that came since the run's first look are kept for the `settled` line,
## and a warm-up asked for there (`--warm-up=on`) shows them beside its pieces and ends with how many there were by
## then, so that a run with it can be read against one without. Where no warm-up runs there (`counted`), they are
## the step (_follow_pipelines()).
func follow_graphics(warm: Dictionary, frame_ms: float, loading: bool) -> void:
	var pipelines: int = TypedRead.int_of(warm, "pipelines", -1)
	var rose: int = 0
	if pipelines >= 0:
		# A count that went down is not expected of the engine; the run's own never does.
		rose = maxi(0, pipelines - _pipe_last) if _pipe_last >= 0 else 0
		_pipe_last = pipelines
		_pipe_count += rose
	var state: String = state_of("graphics")
	var active: bool = TypedRead.flag(warm, "active", false)
	# The warm-up's own word on whether its pipelines were compiled or came from the caches (ShaderWarmup.progress():
	# by its stamp and the shader cache's growth, ADR 0242), where it gives one, in place of the frames' lengths.
	if warm.has("cold") and state == "running":
		_warm_cold = TypedRead.flag(warm, "cold")
	if pipelines >= 0 and TypedRead.flag(warm, "counted", false) and not active \
			and (state == "waiting" or (state == "running" and _pipe_step)):
		_follow_pipelines(state, rose, frame_ms, loading)
		return
	match state:
		"waiting":
			if active:
				_warm_total = TypedRead.int_of(warm, "left")
				_warm_left = _warm_total
				_warm_cold = false
				begin("graphics")
				count("graphics", 0, _warm_total)
			elif DisplayServer.get_name() == "headless":
				skip("graphics", "nothing is drawn in a headless run")
			elif not TypedRead.flag(warm, "wanted", true):
				skip("graphics", "not used on this renderer, which compiles the shaders as the view opens")
			elif TypedRead.flag(warm, "warmed", false):
				skip("graphics", "done once per run, for the first map loaded")
			elif not loading:
				skip("graphics", "the warm-up did not start")
		"running":
			if frame_ms > FRAME_SLOW_MS and not warm.has("cold"):
				_warm_cold = true
			if active:
				_warm_left = TypedRead.int_of(warm, "left")
				count("graphics", _warm_total - _warm_left, _warm_total)
				var piece_ms: int = TypedRead.int_of(warm, "piece_ms", 0)
				var said: PackedStringArray = []
				if pipelines >= 0:
					said.append("%s pipelines" % grouped(_pipe_count))
				if TypedRead.flag(warm, "holding", false):
					# The first view is held after a cold pass (ShaderWarmup.holding_view()): the body can move and the
					# world is not drawn yet, which the count, standing at its total, does not say.
					said.append("the world appears once its shaders are ready · %.1f s" % (piece_ms / 1000.0))
				elif not str(warm.get("piece", "")).is_empty() and piece_ms >= 500:
					said.append("last: %s %.1f s" % [warm["piece"], piece_ms / 1000.0])
				tell("graphics", " · ".join(said))
			else:
				# Gone with pieces left: the load ended it, or its time cap (MapLighting.warm_step()).
				var stopped: bool = _warm_left > 0
				var source: String = "cold" if _warm_cold else "warm"
				if stopped:
					source = "capped" if TypedRead.flag(warm, "capped", false) else "stopped"
				var extra: Dictionary = {"done": _warm_total - _warm_left, "total": _warm_total, "source": source,
					"cold_frames": _warm_cold}
				if pipelines >= 0:
					extra["pipelines"] = _pipe_count
				end("graphics", extra)

# The graphics step on Forward+ and Mobile, which compile a pipeline when a mesh, a material or a light first asks
# for it and leave nothing to draw ahead (MapLighting.warm_wanted()): on a cold cache the frames after the view
# opens hitched for up to 110 s on an integrated GPU with nothing on the panel ("Shaders compile with no progress
# bar", the user, 2026-10-01). The engine counts the pipelines it has compiled and knows no total, so the step is
# counted without one and the bar takes it by its time (progress_of()). Those that came since the run's first look
# (`rose` of them in this frame) are its count, so that the view's long frame, where many of a start's are made,
# is in it. The step begins once the map is loaded, if any came, and ends once none has come for QUIET_MS, or
# "capped" after COUNT_CAP_MS. Where none came by QUIET_MS after the load the shaders were there already (a second
# map in one run) and the step is skipped, never shown.
# The engine counts a pipeline whether the driver compiled it or had it in its cache: the same 98 came on a cold and
# on a warm start (xvfb, Forward+ on the NVIDIA card, 2026-10-01), in frames of 107 ms a pipeline cold and 10 ms
# warm. So the step is "cold" where the frames that brought pipelines while it ran took COLD_MS_EACH a pipeline or
# more, else "warm"; `busy_ms` in its line is those frames' time, and `cold_frames` whether one of them was over
# FRAME_SLOW_MS, which on a warm start one or two were. The times are the frames' lengths as given, not the
# clock's, so that a test can feed them.
func _follow_pipelines(state: String, rose: int, frame_ms: float, loading: bool) -> void:
	# The quiet time counts from the first look after the load: the frame that opened the view is long by itself.
	if rose > 0 or loading or not _pipe_open:
		_pipe_quiet_ms = 0.0
	else:
		_pipe_quiet_ms += frame_ms
	_pipe_open = not loading
	if loading:
		return
	if state == "waiting":
		if _pipe_count > 0:
			_warm_cold = false
			_pipe_step = true
			_pipe_ms = 0.0
			_pipe_busy_ms = 0.0
			_pipe_busy = 0
			begin("graphics")
			count("graphics", _pipe_count)
		elif _pipe_quiet_ms >= QUIET_MS:
			skip("graphics", "the shaders were already compiled")
		return
	_pipe_ms += frame_ms
	if rose > 0:
		_pipe_busy_ms += frame_ms
		_pipe_busy += rose
		if frame_ms > FRAME_SLOW_MS:
			_warm_cold = true
		count("graphics", _pipe_count)
	var over: bool = _pipe_quiet_ms >= QUIET_MS
	if over or _pipe_ms >= COUNT_CAP_MS:
		var source: String = "capped"
		if over:
			source = "cold" if _pipe_busy > 0 and _pipe_busy_ms >= COLD_MS_EACH * _pipe_busy else "warm"
		end("graphics", {"done": _pipe_count, "total": 0, "source": source, "cold_frames": _warm_cold,
			"counted": PIPELINE_COUNTERS, "busy_ms": roundi(_pipe_busy_ms)})

# One line of the log, under the lock. The run first and the keys unsorted, so that _prune() can find the
# run without parsing the line.
func _append(line: Dictionary) -> void:
	if log_path.is_empty():
		return
	# Appended by the writer (IoQueue), off the main thread, in order with the cut (_prune()) before it.
	IoQueue.append(log_path, JSON.stringify(line, "", false) + "\n")

## Cuts the log to the lines of its last KEEP_RUNS runs, under the lock: on the writer (IoQueue), after the lines
## given before it.
func _prune() -> void:
	if log_path.is_empty():
		return
	IoQueue.in_order(prune_file.bind(log_path, KEEP_RUNS))

## Cuts `log_file` to the lines of its last `keep` runs. Any thread: it touches nothing of the monitor's.
static func prune_file(log_file: String, keep: int) -> void:
	if not FileAccess.file_exists(log_file):
		return
	var lines: PackedStringArray = FileAccess.get_file_as_string(log_file).split("\n", false)
	var runs: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	var of_line: PackedStringArray = []
	for line: String in lines:
		var run: String = run_of(line)
		of_line.append(run)
		if not seen.has(run):
			seen[run] = true
			runs.append(run)
	if runs.size() <= keep:
		return
	var kept_runs: Dictionary[String, bool] = {}
	for run: String in runs.slice(runs.size() - keep):
		kept_runs[run] = true
	var kept: PackedStringArray = []
	for index: int in range(lines.size()):
		if kept_runs.has(of_line[index]):
			kept.append(lines[index])
	AtomicFile.write_text(log_file, "\n".join(kept) + "\n")

## The run a log line belongs to: the value of its first key, "run".
static func run_of(line: String) -> String:
	const HEAD: String = "{\"run\":\""
	if not line.begins_with(HEAD):
		return ""
	var end_at: int = line.find("\"", HEAD.length())
	return line.substr(HEAD.length(), end_at - HEAD.length()) if end_at > 0 else ""
