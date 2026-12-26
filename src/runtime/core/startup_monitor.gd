class_name StartupMonitor
extends RefCounted


signal changed

const LOADING: String = "loading"
const SETTLING: String = "settling"
const GRAPHICS: String = "graphics"
const HEADINGS: Dictionary[String, String] = {
	LOADING: "Loading (you cannot move yet)",
	SETTLING: "Settling (you can move; frames may hitch until done)",
}
const STAGES: Array[Dictionary] = [
	{"id": "boot", "name": "Starting the program", "part": LOADING,
		"short": "Engine and screens · before first frame",
		"explain": "The engine, the window, and the game's scripts and screens made, before the first frame: the"
			+ " splash screen stands meanwhile."},
	{"id": "map", "name": "Reading the map", "part": LOADING, "unit": "rooms",
		"short": "Index rooms and exits · scales with world size",
		"why": "Every room of MMapper's export is read and indexed; a bigger world takes longer.",
		"explain": "Every room, exit and mark of MMapper's XML export, indexed. Takes longer the bigger the world."},
	{"id": "overlay", "name": "Reading the overlay", "part": LOADING, "unit": "layers",
		"short": "Apply map layers and your edits",
		"explain": "The shipped layers and your own edits laid over the map and checked against it."},
	{"id": "land", "name": "Reading the land", "part": LOADING,
		"short": "World terrain heights · kept for next map",
		"explain": "The heights of the whole world's land and sea: read once per run, kept for the next map."},
	{"id": "layout", "name": "Reading the layout", "part": LOADING, "unit": "spaces",
		"short": "Baked room positions",
		"explain": "Where every room and space stands, as the bake laid them out."},
	{"id": "ground", "name": "Road crossings", "part": LOADING, "unit": "roads",
		"short": "Ground road crossings · once per load",
		"explain": "Where each road of the world's ground floor crosses into the room beside it, for the land to draw:"
			+ " worked out here once, not on the first step out."},
	{"id": "edges", "name": "Walls & doors", "part": LOADING,
		"short": "Baked wall and door table",
		"explain": "The bake's table of every room's sides (walls, doors, openings), read here so that the first room"
			+ " built does not stop the screen to read it."},
	{"id": "view", "name": "Opening the view", "part": LOADING, "unit": "rooms",
		"short": "Open 3D view · pauses one frame",
		"explain": "One frame on the main thread: the window of rooms, the minimap, the land. The screen stands still.",
		"why": "One long frame; the screen and this clock stand still. On the first start after an update or a shader"
			+ " change it compiles the shaders for your graphics card, which can take a minute; later starts reuse them.",
		"why_at_once": true},
	{"id": "minimap", "name": "Preparing the minimap", "part": SETTLING, "unit": "rooms",
		"short": "Room colours, roads and exits",
		"explain": "Prepare the rooms this character can see and draw the starting area before play."},
	{"id": "rooms", "name": "Nearby rooms", "part": SETTLING, "unit": "rooms",
		"short": "Detailed nearby rooms · you can move",
		"explain": "The rooms near the body built in detail, a few a frame, so that the frames keep coming."},
	{"id": "tiles", "name": "Room floors", "part": SETTLING, "unit": "floors",
		"short": "Room floor meshes · background threads",
		"explain": "Every room tile of the bake read into memory on worker threads, nearest you first, and every room's"
			+ " floor made from it once and kept, so that no step or relocation reads or builds them while you play."},
	{"id": "models", "name": "Loading models", "part": SETTLING, "unit": "models",
		"short": "Props, walls and bodies · kept for session",
		"explain": "Every model the world can use (walls, kits, props, bodies, animation libraries, room pictures), read"
			+ " beside the shaders and kept for the whole session. Play waits for it; shaders may finish later (ADR 0404).",
		"why": "Reading every model once before play; they are kept, so nothing is read from disk once you play."},
	{"id": "distant", "name": "Drawing the distant map", "part": SETTLING, "unit": "rooms",
		"short": "Flat level overview · built in slices",
		"explain": "The flat map of the whole level, out to the edge: thousands of rooms, made a slice a frame."},
	{"id": "mask", "name": "Land cutouts", "part": SETTLING, "unit": "roads",
		"short": "Land-to-room cutouts · background",
		"explain": "Where the land gives way to the rooms, worked out ahead so the first step out finds it ready."},
	{"id": "graphics", "name": "Compiling shaders", "part": SETTLING, "unit": "shaders",
		"short": "GPU shaders · slow on first start only",
		"explain": "Every kind of surface the game draws is made once off screen, so that the graphics card's programs for"
			+ " it are compiled now, a few a frame, rather than in the frame that first shows it (the Mobile and"
			+ " Compatibility renderers; with --warm-up=on, Forward+ too); the view opens when they are ready. Without"
			+ " it Forward+ compiles as the view first shows things, and these are counted until no more come. Slow on"
			+ " the first run and after a driver or shader change; later it comes from the cache.",
		"why": "Compiling shaders for your graphics card: the first start after an update or a shader change, which can"
			+ " take several minutes on an integrated one; later starts reuse them. Where they are compiled ahead, the"
			+ " view opens when they are ready, however long that takes. If you quit meanwhile, the finished ones are"
			+ " kept and the next start goes on from there."},
	{"id": "horizon", "name": "Drawing the horizon", "part": SETTLING,
		"short": "Far mountains and landmarks · background",
		"explain": "The mountains and landmarks the eyes see far off, built once per map on a worker thread."},
	{"id": "renderer", "name": "Renderer", "part": SETTLING,
		"short": "Graphics backend · Settings › Graphics",
		"explain": "What draws the world: Forward+ on a discrete GPU, Mobile on an integrated one, or what"
			+ " Settings › Graphics fixed. Decided before the load; a change applies on the next start."},
]
const RENDERER: String = "renderer"
const SOURCES: Dictionary[String, String] = {
	"cache": "from the cache",
	"memory": "kept from the last load",
	"run": "worked out from the rules (the map or the rules changed)",
	"read": "read from disk",
	"cold": "compiled from nothing",
	"warm": "from the shader cache",
	"stopped": "stopped with the load; the rest compile when first seen",
	"capped": "stopped after its time; the rest compile when first seen",
	"hung": "given up, because nothing was compiling any more; the rest compile when first seen",
}
const DEFAULT_MS: Dictionary[String, int] = {"boot": 2000, "map": 1400, "overlay": 50, "land": 100, "layout": 1000,
	"ground": 150, "edges": 3000, "view": 1500, "minimap": 3000, "rooms": 3000, "tiles": 8000, "models": 30000, "distant": 3000,
	"mask": 600, "graphics": 1000, "horizon": 1500, "renderer": 0}
const TYPICAL_RUNS: int = 20
const SLOW_MS: int = 1500
const MOST_GUESSED: float = 0.95
const FRAME_SLOW_MS: float = 100.0
const LONG_PIECE_MS: int = 10000
const QUIET_MS: float = 1500.0
const COUNT_CAP_MS: float = 300000.0
const COLD_MS_EACH: float = 40.0
const PIPELINE_COUNTERS: String = "pipeline-counters"
const WARN_SHARE: float = 0.5
const KEEP_RUNS: int = 200
const LOG_PATH: String = "user://logs/startup.jsonl"
const MODELS_LATE: String = "models_late"

var log_path: String = LOG_PATH
var renderer_row: Callable = Callable()
var memory_reader: Callable = ProcessMemory.read
var physical_mb: int = 0
var memory_said: String = ""
var memory_warned: String = ""

func _init(row: Callable = Callable()) -> void:
	renderer_row = row

var _lock := Mutex.new()
var _stages: Dictionary[String, Dictionary] = {}
var _run: String = ""
var _started_ms: int = 0
var _active: bool = false
var _settled: bool = false
var _settled_ms: int = 0
var _loaded: bool = false
var _loaded_ms: int = 0
var _error: String = ""
var _map_path: String = ""
var _slow_frames: int = 0
var _worst_ms: float = 0.0
var _last_frame_usec: int = 0
var _dirty: bool = false
static var _loads: int = 0
var _view_end: Variant = null
var _first_frame_ms: int = -1
var _typical: Dictionary[String, int] = {}
var _live: Dictionary[String, String] = {}
var _warm_total: int = 0
var _warm_left: int = 0
var _warm_cold: bool = false
var _pipe_last: int = -1
var _pipe_count: int = 0
var _pipe_step: bool = false
var _pipe_open: bool = false
var _pipe_quiet_ms: float = 0.0
var _pipe_ms: float = 0.0
var _pipe_busy_ms: float = 0.0
var _pipe_busy: int = 0
var _models_late: int = 0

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
	_models_late = 0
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

func tell(id: String, text: String) -> void:
	_lock.lock()
	if _stages.has(id) and str(_live.get(id, "")) != text:
		_live[id] = text
		_dirty = true
	_lock.unlock()

var view_held: bool = false
var world_held: bool = false

var graphics_extra: Dictionary = {}

func may_open_view() -> bool:
	if view_held and is_active():
		return false
	if not is_active() or state_of("view") != "waiting":
		return true
	begin("view")
	return false

func begin(id: String) -> void:
	Prof.message("startup: %s begins" % id)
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

func count(id: String, done: int, total: int = 0) -> void:
	_lock.lock()
	if _stages.has(id) and _stages[id]["state"] == "running":
		_stages[id]["done"] = done
		_stages[id]["total"] = total
		_dirty = true
	_lock.unlock()

func end(id: String, extra: Dictionary = {}) -> void:
	if id == "view" and Threads.main():
		_lock.lock()
		if _stages.has(id) and _stages[id]["state"] == "running":
			_view_end = extra.duplicate()
			_lock.unlock()
			return
		_lock.unlock()
	_finish(id, "done", extra)

func skip(id: String, why: String) -> void:
	_finish(id, "skipped", {"note": why})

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

func note_late_read(path: String) -> void:
	var memory: Dictionary = memory_now()
	_lock.lock()
	_models_late += 1
	var line: Dictionary = {"run": _run, "stage": MODELS_LATE, "state": "failed",
		"t0_ms": Time.get_ticks_msec() - _started_ms, "ms": 0, "done": _models_late, "total": 0,
		"thread": "main" if Threads.main() else "loader", "source": "read",
		"note": "%s read after Play opened: the Loading step's list misses it (ADR 0404)" % path, "extra": {}}
	line.merge(memory)
	_append(line)
	_lock.unlock()

func models_late() -> int:
	_lock.lock()
	var count: int = _models_late
	_lock.unlock()
	return count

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

func settle_if_done(at_end: Callable = Callable()) -> bool:
	_lock.lock()
	var open: bool = not _active or _settled
	if not open:
		for id: String in _stages:
			if _stages[id]["state"] in ["waiting", "running"]:
				open = true
				break
	_lock.unlock()
	if not open:
		var found: Dictionary = at_end.call() if at_end.is_valid() else {}
		settle(found)
	return is_settled()

func note_after(stage: String, found: Dictionary) -> void:
	if found.is_empty():
		return
	var row: Dictionary = {"run": _run, "stage": stage, "state": "done", "t0_ms": 0, "ms": 0}
	row.merge(memory_now())
	row.merge(found)
	_append(row)

func settle(found: Dictionary = {}) -> void:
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
		"pipelines": _pipe_count if _pipe_last >= 0 else -1, MODELS_LATE: _models_late}
	settled.merge(memory)
	settled.merge(found)
	memory_said = memory_words(memory)
	memory_warned = memory_warning(memory, physical_mb if physical_mb > 0 else physical_now())
	if not memory_warned.is_empty():
		settled["memory_warning"] = memory_warned
	_append(settled)
	_prune()
	_lock.unlock()
	print("Start-up %s; %d models read after Play opened" % [memory_said, _models_late])
	if not memory_warned.is_empty():
		push_warning(memory_warned)

func run_key() -> String:
	_lock.lock()
	var current: String = _run
	_lock.unlock()
	return current

func memory_now() -> Dictionary:
	var own: Dictionary = memory_reader.call() if memory_reader.is_valid() else {}
	return {"peak_mb": TypedRead.int_of(own, "peak_mb", -1), "rss_mb": TypedRead.int_of(own, "rss_mb", -1), "swap_mb": TypedRead.int_of(own, "swap_mb", -1),
		"static_mb": roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"video_mb": roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0) if Threads.main() else -1}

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

static func memory_warning(memory: Dictionary, physical: int) -> String:
	var rss: int = TypedRead.int_of(memory, "rss_mb", -1)
	if rss < 0 or physical <= 0:
		return ""
	var total: int = rss + maxi(0, TypedRead.int_of(memory, "swap_mb", 0))
	if total <= WARN_SHARE * physical:
		return ""
	return "Start-up memory %.1f GB is over %d %% of this machine's %.1f GB (FIX.821)" % [total / 1024.0,
		roundi(WARN_SHARE * 100.0), physical / 1024.0]

static func physical_now() -> int:
	return roundi(TypedRead.num(OS.get_memory_info(), "physical", 0.0) / 1048576.0)

func poll() -> void:
	_lock.lock()
	var was: bool = _dirty
	_dirty = false
	_lock.unlock()
	if was:
		changed.emit()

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

func state_of(id: String) -> String:
	_lock.lock()
	var answer: String = str(_stages[id]["state"]) if _stages.has(id) else ""
	_lock.unlock()
	return answer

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

func settling() -> bool:
	_lock.lock()
	var answer: bool = _active and not _settled and _loaded and _error.is_empty()
	_lock.unlock()
	return answer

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
		if stage["id"] == "graphics" and row["state"] == "running":
			row["cold_frames"] = _warm_cold
		stages.append(row)
	var shot: Dictionary = {"run": _run, "active": _active, "elapsed_ms": now if not _settled else _settled_ms,
		"loaded": _loaded, "loaded_ms": _loaded_ms, "settled": _settled, "settled_ms": _settled_ms, "error": _error,
		"world_held": world_held, "slow_frames": _slow_frames, "worst_ms": _worst_ms, "first_frame_ms": _first_frame_ms, "stages": stages}
	_lock.unlock()
	return shot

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

static func grouped(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out

static func remaining_ms(shot: Dictionary) -> int:
	if TypedRead.flag(shot, "settled", false):
		return 0
	var total_left: int = 0
	for row: Dictionary in shot.get("stages", []):
		var id: String = str(row.get("id", ""))
		if id == RENDERER:
			continue
		var state: String = str(row.get("state", "waiting"))
		if state in ["done", "skipped", "failed"]:
			continue
		var typical: int = maxi(0, TypedRead.int_of(row, "typical_ms", TypedRead.int_of(DEFAULT_MS, id, 0)))
		if state == "running":
			var done: int = TypedRead.int_of(row, "done", 0)
			var total: int = TypedRead.int_of(row, "total", 0)
			var elapsed: int = TypedRead.int_of(row, "elapsed_ms", 0)
			if id == "graphics" and done == 0 and (total > 0 or TypedRead.flag(row, "cold_frames", false) or elapsed >= SLOW_MS):
				return -1
			if total > 0 and done >= total:
				continue
			if done > 0 and total > done and elapsed >= 500:
				total_left += int(round(float(elapsed) * float(total - done) / float(done)))
			elif typical > 0:
				total_left += maxi(0, typical - elapsed)
		else:
			total_left += typical
	return total_left

static func format_remaining(ms: int) -> String:
	if ms < 0:
		return "estimating…"
	if ms < 1000:
		return "< 1 s left"
	var seconds: int = int(ceil(float(ms) / 1000.0))
	if seconds < 60:
		return "~%d s left" % seconds
	return "~%dm %ds left" % [seconds / 60, seconds % 60]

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
		text += "; shaders %s" % grouped(TypedRead.int_of(graphics, "done", 0))
		if TypedRead.int_of(graphics, "total", 0) > 0:
			text += " / %s" % grouped(TypedRead.int_of(graphics, "total"))
	var why: String = ""
	if TypedRead.flag(lead, "why_at_once", false) or TypedRead.int_of(lead, "elapsed_ms", 0) >= SLOW_MS:
		why = str(lead.get("why", ""))
	return {"id": str(lead["id"]), "text": text, "why": why}

static func typical_ms(path: String) -> Dictionary[String, int]:
	var typical: Dictionary[String, int] = DEFAULT_MS.duplicate()
	if path.is_empty():
		return typical
	IoQueue.settle(path)
	if not FileAccess.file_exists(path):
		return typical
	var by_run: Dictionary[String, Array] = {}
	var good: Array[String] = []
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

func follow_graphics(warm: Dictionary, frame_ms: float, loading: bool) -> void:
	var pipelines: int = TypedRead.int_of(warm, "pipelines", -1)
	var rose: int = 0
	if pipelines >= 0:
		rose = maxi(0, pipelines - _pipe_last) if _pipe_last >= 0 else 0
		_pipe_last = pipelines
		_pipe_count += rose
	var state: String = state_of("graphics")
	var active: bool = TypedRead.flag(warm, "active", false)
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
				var waits: String = waiting_words(warm)
				if not waits.is_empty():
					said.append(waits)
				tell("graphics", " · ".join(said))
				_note_waiting("graphics", waits if piece_ms >= LONG_PIECE_MS else "")
			else:
				var stopped: bool = _warm_left > 0
				var source: String = "cold" if _warm_cold else "warm"
				if stopped:
					source = "capped" if TypedRead.flag(warm, "capped", false) else "stopped"
					if TypedRead.flag(warm, "hung", false):
						source = "hung"
				var extra: Dictionary = {"done": _warm_total - _warm_left, "total": _warm_total, "source": source,
					"cold_frames": _warm_cold}
				if pipelines >= 0:
					extra["pipelines"] = _pipe_count
				end("graphics", extra)

static func waiting_words(warm: Dictionary) -> String:
	var piece: String = TypedRead.text(warm, "piece")
	var piece_ms: int = TypedRead.int_of(warm, "piece_ms", 0)
	var still: int = TypedRead.int_of(warm, "still_ms", 0)
	if still >= LONG_PIECE_MS:
		return "no shader has moved on for %d s; if none does for %d s, the game opens without the rest" % [
			still / 1000, TypedRead.int_of(warm, "still_most_ms", 0) / 1000]
	if TypedRead.flag(warm, "building", false):
		return "the world appears once its rooms are built and their shaders are ready · %.1f s" % (piece_ms / 1000.0)
	if TypedRead.flag(warm, "holding", false):
		return "the world appears once its shaders are ready · %.1f s" % (piece_ms / 1000.0)
	var waited: int = TypedRead.int_of(warm, "waited", 1)
	if piece_ms < 500 or waited == 0 or (waited == 1 and piece.is_empty()):
		return ""
	if waited > 1:
		if piece_ms < LONG_PIECE_MS:
			return "%d shaders compiling, %.1f s" % [waited, piece_ms / 1000.0]
		return "%d shaders compiling, %d s so far; the game opens when they are done" % [waited, piece_ms / 1000]
	if piece_ms < LONG_PIECE_MS:
		return "last: %s %.1f s" % [piece, piece_ms / 1000.0]
	return "still compiling %s, %d s so far; the game opens when it is done" % [piece, piece_ms / 1000]

func _note_waiting(id: String, words: String) -> void:
	_lock.lock()
	if _stages.has(id) and str(_stages[id].get("waits", "")) != words:
		_stages[id]["waits"] = words
		_dirty = true
	_lock.unlock()

func _follow_pipelines(state: String, rose: int, frame_ms: float, loading: bool) -> void:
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

func _append(line: Dictionary) -> void:
	if log_path.is_empty():
		return
	IoQueue.append(log_path, JSON.stringify(line, "", false) + "\n")

func _prune() -> void:
	if log_path.is_empty():
		return
	IoQueue.in_order(prune_file.bind(log_path, KEEP_RUNS), log_path)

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

static func run_of(line: String) -> String:
	const HEAD: String = "{\"run\":\""
	if not line.begins_with(HEAD):
		return ""
	var end_at: int = line.find("\"", HEAD.length())
	return line.substr(HEAD.length(), end_at - HEAD.length()) if end_at > 0 else ""
