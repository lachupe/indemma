# tier: nightly
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await check_synthetic()
	await check_panel()
	check_prune()
	check_memory()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = MapSource.require()
	if not map_path.is_empty():
		await check_real_load(map_path)
	print("startup_monitor_smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func log_lines(path: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return lines
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var parsed: Variant = JSON.parse_string(line)
		if parsed is Dictionary:
			lines.append(parsed)
	return lines

func check_synthetic() -> void:
	var path: String = "user://startup-test-%d.jsonl" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var monitor := StartupMonitor.new(func() -> Dictionary: return {"label": "Forward+", "note": "discrete GPU"})
	monitor.log_path = path
	var emitted: Array[bool] = []
	monitor.changed.connect(func() -> void: emitted.append(OS.get_thread_caller_id() == OS.get_main_thread_id()))
	monitor.start_run("/tmp/example.xml")
	check(monitor.is_active() and not monitor.settling() and not monitor.is_settled(), "a started run is active, not settling")
	var loader := Thread.new()
	loader.start(func() -> void:
		monitor.begin("map")
		monitor.count("map", 500)
		monitor.count("map", 1000)
		monitor.end("map", {"done": 1234})
		monitor.begin("overlay")
		monitor.end("overlay")
		monitor.skip("land", "kept from the map loaded before in this run")
		for id: String in ["layout", "ground", "edges"]:
			monitor.begin(id)
			monitor.end(id, {"done": 51} if id == "layout" else {}))
	loader.wait_to_finish()
	check(emitted.is_empty(), "the loader thread's steps emit nothing by themselves")
	monitor.poll()
	check(emitted == [true], "poll() emits changed once, on the main thread: %s" % str(emitted))
	monitor.poll()
	check(emitted.size() == 1, "and not again while nothing changed")
	var shot: Dictionary = monitor.snapshot()
	var rows: Dictionary = {}
	for row: Dictionary in shot["stages"]:
		rows[row["id"]] = row
	check((shot["stages"] as Array).size() == StartupMonitor.STAGES.size(), "a row per step")
	check(rows["map"]["state"] == "done" and int(rows["map"]["done"]) == 1234 and rows["map"]["thread"] == "loader",
		"the map's step is done, counted, on the loader thread: %s" % str(rows["map"]))
	check(StartupMonitor.describe(rows["map"]).ends_with("· 1,234 rooms"), "a done step says its count: " + StartupMonitor.describe(rows["map"]))
	check(rows["land"]["state"] == "skipped" and StartupMonitor.describe(rows["land"]) == "skipped", "a skipped step says so")
	check(StartupMonitor.explanation(rows["land"]).ends_with("Skipped: kept from the map loaded before in this run."),
		"and its line says why: " + StartupMonitor.explanation(rows["land"]))
	check(StartupMonitor.describe(rows["layout"]).ends_with("· 51 spaces"), "the layout reports its space count")
	check(StartupMonitor.explanation({"source": "cache"}).ends_with("This time: from the cache."),
		"a cached step explains its source")
	check(StartupMonitor.describe({"state": "running", "done": 12, "total": 40, "elapsed_ms": 900}) == "12 / 40",
		"a running step with a total says done / total")
	check(StartupMonitor.describe({"state": "running", "done": 1200, "total": 21000, "unit": "rooms"}) == "1,200 / 21,000 rooms",
		"in its unit where it has one")
	check(StartupMonitor.describe({"state": "running", "elapsed_ms": 2500}) == "2.5 s",
		"a running step without a count says its seconds")
	check(StartupMonitor.describe({"state": "running", "done": 2500, "elapsed_ms": 1200}) == "2,500 so far · 1.2 s",
		"a counted step without a total says how many so far")
	check(StartupMonitor.describe({"state": "waiting"}) == "waiting", "a waiting step says so")
	var order: Array[String] = []
	for stage: Dictionary in StartupMonitor.STAGES:
		order.append(str(stage["id"]))
	var edges_at: int = order.find("edges")
	var models_at: int = order.find("models")
	var graphics_at: int = order.find("graphics")
	var view_at: int = order.find("view")
	check(edges_at >= 0 and models_at > edges_at and graphics_at > models_at and graphics_at < view_at
		and order.slice(view_at + 1, order.size() - 1) == ["minimap", "rooms", "tiles", "distant", "mask", "horizon"]
		and order.back() == StartupMonitor.RENDERER,
		"STAGES follows startup order: %s" % str(order))
	for stage: Dictionary in StartupMonitor.STAGES:
		check(not str(stage["explain"]).is_empty() and not str(stage["name"]).is_empty(), "%s is named and explained" % stage["id"])
	check(not monitor.settling(), "not settling before the view is open")
	monitor.begin("view")
	monitor.end("view")
	check(not monitor.settling() and monitor.state_of("view") == "running", "the view waits for its frame to be drawn")
	monitor.note_frame(16.0)
	check(monitor.settling(), "settling once the view is open and drawn")
	monitor.note_frame(250.0)
	monitor.note_frame(120.0)
	for id: String in ["rooms", "tiles", "models", "distant", "mask", "graphics"]:
		monitor.begin(id)
		monitor.end(id)
	check(not monitor.settle_if_done(), "not settled while a step is waiting")
	check(monitor.running_besides(StartupMonitor.GRAPHICS), "the world is still prepared beside the shaders: the horizon waits")
	monitor.skip("horizon", "no landmarks to draw")
	monitor.begin("minimap")
	check(monitor.running_besides(StartupMonitor.GRAPHICS) and not monitor.settle_if_done(), "play waits for the minimap alone")
	monitor.end("minimap")
	check(monitor.settle_if_done() and monitor.is_settled() and not monitor.settling() and not monitor.is_active(),
		"settled once every step is done or skipped")
	monitor.note_frame(5000.0)
	var lines: Array[Dictionary] = log_lines(path)
	check(lines.size() == StartupMonitor.STAGES.size() + 1, "a line per step and the settled line: %d" % lines.size())
	var run: String = str(shot["run"])
	for line: Dictionary in lines:
		check(str(line.get("run")) == run, "every line names the run")
		for key: String in ["stage", "t0_ms", "ms"]:
			check(line.has(key), "a line has %s: %s" % [key, str(line)])
	check(lines[0]["stage"] == "boot" and lines[0]["state"] == "done" and int(lines[0]["t0_ms"]) == 0
		and lines[0]["thread"] == "main", "the process's first run begins with the time before it: %s" % str(lines[0]))
	var map_line: Dictionary = lines[1]
	check(map_line["stage"] == "map" and int(map_line["done"]) == 1234 and map_line["thread"] == "loader"
		and map_line.has("source") and map_line.has("extra") and map_line.has("total"), "the map's line: %s" % str(map_line))
	var settled: Dictionary = lines.back()
	check(settled["stage"] == "settled" and int(settled["frames_over_100ms"]) == 2 and is_equal_approx(float(settled["worst_frame_ms"]), 250.0)
		and settled["map"] == "example.xml", "the settled line counts the frames over 100 ms and the worst, not after: %s" % str(settled))
	check(StartupMonitor.run_of(JSON.stringify({"run": "abc", "x": 1}, "", false)) == "abc", "a line's run is read without parsing it")
	monitor.start_run("/tmp/example.xml")
	monitor.begin("map")
	monitor.fail("map", "Cannot open map")
	check(monitor.is_settled() and monitor.state_of("map") == "failed" and monitor.state_of("horizon") == "skipped",
		"a failed step ends the run and skips the rest")
	check(str(log_lines(path).back().get("error")) == "Cannot open map", "and the settled line says why")
	check(monitor.state_of("boot") == "skipped", "a second run of the process skips the time before it")
	DirAccess.remove_absolute(path)
	check_sums()
	check_view_wait()
	check_typical()
	check_graphics()
	check_pipelines()
	await process_frame

func shot_of(states: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var stages: Array[Dictionary] = []
	for stage: Dictionary in StartupMonitor.STAGES:
		var row: Dictionary = stage.duplicate()
		row.merge({"state": "waiting", "done": 0, "total": 0, "elapsed_ms": 0, "ms": 0, "live": "",
			"typical_ms": StartupMonitor.DEFAULT_MS[stage["id"]]}, true)
		row.merge(states.get(stage["id"], {}), true)
		stages.append(row)
	var shot: Dictionary = {"settled": false, "loaded": false, "stages": stages}
	shot.merge(extra, true)
	return shot

func check_memory() -> void:
	var path: String = "user://startup-memory-%d.jsonl" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var monitor := StartupMonitor.new(func() -> Dictionary: return {"label": "Forward+", "note": "discrete GPU"})
	monitor.log_path = path
	monitor.physical_mb = 16000
	monitor.memory_reader = func() -> Dictionary: return {"rss_mb": 7000, "swap_mb": 2000, "peak_mb": 9000}
	monitor.start_run("example.xml")
	for stage: Dictionary in StartupMonitor.STAGES:
		monitor.skip(str(stage["id"]), "test")
	monitor.settle_if_done()
	var lines: Array[Dictionary] = log_lines(path)
	check(not lines.is_empty() and lines.back()["stage"] == "settled", "the memory run settles")
	for line: Dictionary in lines:
		for key: String in ["rss_mb", "swap_mb", "static_mb", "video_mb"]:
			check(line.has(key), "the %s line has %s: %s" % [line.get("stage"), key, str(line)])
	var settled: Dictionary = lines.back()
	check(int(settled["rss_mb"]) == 7000 and int(settled["swap_mb"]) == 2000, "the figures are the reader's: %s" % str(settled))
	check(settled["state"] == "done" and "FIX.821" in str(settled.get("memory_warning", "")),
		"over half the RAM: a warning, and still done: %s" % str(settled))
	check(monitor.memory_said.begins_with("memory: 6.8 GB (Godot's own") and "in swap 2.0 GB" in monitor.memory_said,
		"the settle line's words: " + monitor.memory_said)
	check(StartupMonitor.memory_warning({"rss_mb": 7000, "swap_mb": 0}, 16000).is_empty(), "under the share: no warning")
	check(StartupMonitor.memory_warning({"rss_mb": -1, "swap_mb": -1}, 16000).is_empty(), "unknown (no /proc): no warning")
	var parsed: Dictionary = ProcessMemory.parse("Name:\tgodot\nVmHWM:\t 2097152 kB\nVmRSS:\t 1048576 kB\nVmSwap:\t 0 kB\n")
	check(parsed == {"rss_mb": 1024, "swap_mb": 0, "peak_mb": 2048}, "ProcessMemory reads the status file: %s" % str(parsed))
	check(ProcessMemory.parse("") == {"rss_mb": -1, "swap_mb": -1, "peak_mb": -1}, "and -1 each without one")
	if OS.get_name() == "Linux":
		check(int(ProcessMemory.read()["rss_mb"]) > 0, "on Linux this process's own figure is read: %s" % str(ProcessMemory.read()))
	DirAccess.remove_absolute(path)

func check_sums() -> void:
	var nothing: float = StartupMonitor.progress_of(shot_of({}))
	check(is_zero_approx(nothing), "nothing done is 0: %f" % nothing)
	check(StartupMonitor.progress_of(shot_of({}, {"settled": true})) == 1.0, "settled is 1")
	var booted: float = StartupMonitor.progress_of(shot_of({"boot": {"state": "done"}}))
	var total: float = 0.0
	for id: String in StartupMonitor.DEFAULT_MS:
		total += StartupMonitor.DEFAULT_MS[id]
	check(is_equal_approx(booted, StartupMonitor.DEFAULT_MS["boot"] / total), "a step done weighs its typical time: %f" % booted)
	var skipped: float = StartupMonitor.progress_of(shot_of({"boot": {"state": "done"}, "graphics": {"state": "skipped"}}))
	check(skipped > booted, "a skipped step weighs nothing, so the rest weigh more: %f > %f" % [skipped, booted])
	var counted: float = StartupMonitor.progress_of(shot_of({"map": {"state": "running", "done": 700, "total": 1400}}))
	check(is_equal_approx(counted, 0.5 * StartupMonitor.DEFAULT_MS["map"] / total), "a counted step by its count: %f" % counted)
	var long: float = StartupMonitor.progress_of(shot_of({"view": {"state": "running", "elapsed_ms": 600000}}))
	check(long <= StartupMonitor.MOST_GUESSED * StartupMonitor.DEFAULT_MS["view"] / total + 0.0001 and long > 0.0,
		"a step without a count never claims to be done by its time alone: %f" % long)
	var loading: Dictionary = StartupMonitor.headline(shot_of({"map": {"state": "running", "done": 1200, "elapsed_ms": 300},
		"graphics": {"state": "running", "done": 3, "total": 65, "elapsed_ms": 300}}))
	check(loading["id"] == "map" and str(loading["text"]).begins_with("Reading the map · 1,200 rooms so far")
		and "shaders 3 / 65" in str(loading["text"]) and str(loading["why"]).is_empty(),
		"the loader's step leads, the warm-up beside it, no why while quick: %s" % str(loading))
	var slow: Dictionary = StartupMonitor.headline(shot_of({"map": {"state": "running", "elapsed_ms": 1600},
		"graphics": {"state": "running", "done": 3, "total": 65, "elapsed_ms": 120000, "live": "last: terrain 40.0 s"}}))
	check(slow["id"] == "graphics" and "3 / 65 shaders · last: terrain" in str(slow["text"])
		and str(slow["why"]).begins_with("Compiling shaders for your graphics card"),
		"a slow warm-up running longer leads, with the shader in hand and why: %s" % str(slow))
	var layout: Dictionary = StartupMonitor.headline(shot_of({"layout": {"state": "running", "elapsed_ms": 4000}}))
	check(layout["id"] == "layout" and "Reading the layout" in str(layout["text"]), "the headline follows the layout step")
	var view: Dictionary = StartupMonitor.headline(shot_of({"view": {"state": "running", "elapsed_ms": 10}}))
	check("stand still" in str(view["why"]), "the view says at once that the screen will stand still: %s" % str(view))
	var settling: Dictionary = StartupMonitor.headline(shot_of({"view": {"state": "done"}, "rooms": {"state": "running",
		"elapsed_ms": 200}, "distant": {"state": "running", "elapsed_ms": 900, "done": 10, "total": 90}}, {"loaded": true}))
	check(settling["id"] == "distant", "settling, the step running longest leads: %s" % str(settling))
	check(StartupMonitor.headline(shot_of({}))["id"] == "", "nothing running, no line")

func check_view_wait() -> void:
	var monitor := StartupMonitor.new(func() -> Dictionary: return {"label": "Forward+", "note": "discrete GPU"})
	monitor.log_path = ""
	check(monitor.may_open_view(), "no run, the view opens at once")
	monitor.start_run("x.xml")
	check(not monitor.may_open_view() and monitor.state_of("view") == "running", "the first ask begins the view and waits")
	for stage: Dictionary in monitor.snapshot()["stages"]:
		if stage["part"] == StartupMonitor.LOADING and stage["id"] not in ["boot", "view"]:
			check(stage["state"] == "skipped" and not str(stage["note"]).is_empty(),
				"opening the view explains each skipped loading step: %s" % stage["id"])
	check(monitor.may_open_view(), "the next opens it")
	monitor.tell("view", "compiling")
	var row: Dictionary = row_of(monitor.snapshot(), "view")
	check(row["id"] == "view" and StartupMonitor.describe(row).ends_with("· compiling"), "a live word shows: %s"
		% StartupMonitor.describe(row))
	monitor.end("view")
	monitor.note_frame()
	check(str(row_of(monitor.snapshot(), "view")["live"]).is_empty(), "and goes with the step's end")

func row_of(shot: Dictionary, id: String) -> Dictionary:
	for row: Dictionary in shot["stages"]:
		if row["id"] == id:
			return row
	return {}

class EngineErrors extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			count += 1

func check_typical() -> void:
	var path: String = "user://startup-typical-%d.jsonl" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	for run: int in range(5):
		file.store_line(JSON.stringify({"run": "r%d" % run, "stage": "map", "state": "done", "ms": [100, 300, 200, 900, 250][run]}, "", false))
		file.store_line(JSON.stringify({"run": "r%d" % run, "stage": "settled", "state": "done" if run != 3 else "failed"}, "", false))
	file.store_line(JSON.stringify({"run": "r9", "stage": "map", "state": "done", "ms": 99999}, "", false))
	file.store_line("{\"run\": \"r8\", \"stage\": \"ma")
	file.store_line("{\"run\": \"r7\", \"stage\": \"map\", \"state\": \"done\", \"ms\": 1}{\"run\": \"r7\"}")
	file.close()
	var errors := EngineErrors.new()
	OS.add_logger(errors)
	var typical: Dictionary = StartupMonitor.typical_ms(path)
	OS.remove_logger(errors)
	check(errors.count == 0, "a line that does not parse is skipped with no engine error (%d)" % errors.count)
	check(int(typical["map"]) == 250, "the median of the settled runs, the failed one and the unsettled left out: %s" % typical["map"])
	check(int(typical["view"]) == StartupMonitor.DEFAULT_MS["view"], "a step the log has not got keeps its default")
	check(StartupMonitor.typical_ms("")["map"] == StartupMonitor.DEFAULT_MS["map"], "no log, the defaults")
	DirAccess.remove_absolute(path)

func check_graphics() -> void:
	var monitor := StartupMonitor.new(func() -> Dictionary: return {"label": "Forward+", "note": "discrete GPU"})
	monitor.log_path = ""
	monitor.start_run("x.xml")
	monitor.follow_graphics({"active": true, "left": 65, "warmed": true, "wanted": true}, 16.0, true)
	check(monitor.state_of("graphics") == "running", "the warm-up's step begins with it")
	monitor.follow_graphics({"active": true, "left": 62, "warmed": true, "wanted": true, "piece": "terrain",
		"piece_ms": 4200}, 4200.0, true)
	var row: Dictionary = row_of(monitor.snapshot(), "graphics")
	check(row["id"] == "graphics" and int(row["done"]) == 3 and int(row["total"]) == 65
		and StartupMonitor.describe(row) == "3 / 65 shaders · last: terrain 4.2 s", "counted, with the shader in hand: %s"
		% StartupMonitor.describe(row))
	monitor.follow_graphics({"active": false, "left": 0, "warmed": true, "wanted": true, "capped": true}, 16.0, true)
	row = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "done" and row["source"] == "capped" and int(row["done"]) == 3
		and "stopped after its time" in StartupMonitor.explanation(row), "ended by its cap: %s" % str(row))

func counted(pipelines: int) -> Dictionary:
	return {"active": false, "left": 0, "warmed": false, "wanted": false, "counted": true, "pipelines": pipelines}

func feed(monitor: StartupMonitor, pipelines: int, frames: int, frame_ms: float, loading: bool, before: float) -> float:
	for index: int in range(frames):
		monitor.follow_graphics(counted(pipelines), frame_ms, loading)
		var now: float = StartupMonitor.progress_of(monitor.snapshot())
		check(now >= before, "the bar's sum does not go back while the pipelines are counted: %f then %f" % [before, now])
		before = now
	return before

func check_pipelines() -> void:
	var path: String = "user://startup-pipelines-%d.jsonl" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var monitor := StartupMonitor.new(func() -> Dictionary: return {"label": "Forward+", "note": "discrete GPU"})
	monitor.log_path = path
	monitor.start_run("x.xml")
	monitor.begin("map")
	monitor.end("map")
	var sum: float = feed(monitor, 100, 1, 16.0, true, 0.0)
	sum = feed(monitor, 110, 1, 16.0, true, sum)
	sum = feed(monitor, 110, 200, 16.0, true, sum)
	check(monitor.state_of("graphics") == "waiting", "counted, the step waits while the map loads, however quiet: %s"
		% monitor.state_of("graphics"))
	sum = feed(monitor, 300, 1, 3000.0, false, sum)
	var row: Dictionary = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "running" and int(row["done"]) == 200 and int(row["total"]) == 0,
		"it begins once the map is loaded, with those compiled since the run's first look and no total: %s" % str(row))
	check(StartupMonitor.describe(row).begins_with("200 shaders so far · "), "a count without a total: %s"
		% StartupMonitor.describe(row))
	var lead: Dictionary = StartupMonitor.headline(monitor.snapshot())
	check(lead["id"] == "graphics" and str(lead["text"]).begins_with("Compiling shaders · 200 shaders so far"),
		"and the panel's line names it: %s" % str(lead))
	sum = feed(monitor, 300, 80, 16.0, false, sum)
	check(monitor.state_of("graphics") == "running", "still running 1.3 s after the last one")
	sum = feed(monitor, 412, 1, 9000.0, false, sum)
	sum = feed(monitor, 412, 93, 16.0, false, sum)
	row = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "running" and int(row["done"]) == 312, "one more starts the quiet time again: %s" % str(row))
	sum = feed(monitor, 412, 1, 16.0, false, sum)
	row = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "done" and int(row["done"]) == 312 and int(row["total"]) == 0 and row["source"] == "cold"
		and row["extra"].get("cold_frames") == true and row["extra"].get("counted") == StartupMonitor.PIPELINE_COUNTERS,
		"ended %d ms after the last one, cold by 80 ms a pipeline, naming the counters: %s" % [StartupMonitor.QUIET_MS, str(row)])
	check("compiled from nothing" in StartupMonitor.explanation(row), "and says so: " + StartupMonitor.explanation(row))
	var line: Dictionary = log_lines(path).back()
	var extra: Dictionary = line["extra"]
	check(line["stage"] == "graphics" and line["source"] == "cold" and int(line["done"]) == 312 and extra.size() == 3
		and extra.get("cold_frames") == true and extra.get("counted") == "pipeline-counters"
		and int(extra.get("busy_ms", 0)) == 9000, "its log line: %s" % str(line))
	monitor.follow_graphics(counted(500), 16.0, false)
	check(int(row_of(monitor.snapshot(), "graphics")["done"]) == 312, "and what comes after its end is not its own")
	monitor.settle()
	line = log_lines(path).back()
	check(line["stage"] == "settled" and int(line["pipelines"]) == 400, "but is the run's, in the settled line: %s" % str(line))
	DirAccess.remove_absolute(path)
	for slow: bool in [false, true]:
		monitor = StartupMonitor.new()
		monitor.log_path = ""
		monitor.start_run("x.xml")
		feed(monitor, 0, 3, 16.0, true, 0.0)
		feed(monitor, 40, 1, 2000.0, false, 0.0)
		feed(monitor, 60, 1, 230.0 if slow else 16.0, false, 0.0)
		feed(monitor, 60, 94, 16.0, false, 0.0)
		row = row_of(monitor.snapshot(), "graphics")
		check(row["state"] == "done" and row["source"] == "warm" and row["extra"].get("cold_frames") == slow
			and int(row["done"]) == 60, "under %d ms a pipeline, warm: %s" % [StartupMonitor.COLD_MS_EACH, str(row)])
	monitor = StartupMonitor.new()
	monitor.log_path = ""
	monitor.start_run("x.xml")
	monitor.begin("map")
	monitor.end("map")
	sum = feed(monitor, 900, 50, 16.0, true, 0.0)
	var shown: bool = false
	for index: int in range(95):
		check(monitor.state_of("graphics") == "waiting", "none compiled, the step waits out its %d ms" % StartupMonitor.QUIET_MS)
		sum = feed(monitor, 900, 1, 16.0 if index > 0 else 4000.0, false, sum)
		shown = shown or monitor.state_of("graphics") == "running"
	row = row_of(monitor.snapshot(), "graphics")
	check(not shown and row["state"] == "skipped" and str(row["note"]) == "the shaders were already compiled"
		and int(row["ms"]) < 1000, "then is skipped, never having run: %s" % str(row))
	check(StartupMonitor.explanation(row).ends_with("Skipped: the shaders were already compiled."),
		"saying why: " + StartupMonitor.explanation(row))
	monitor = StartupMonitor.new()
	monitor.log_path = ""
	monitor.start_run("x.xml")
	feed(monitor, 0, 1, 16.0, false, 0.0)
	var frames: int = int(StartupMonitor.COUNT_CAP_MS / 1000.0)
	for index: int in range(frames + 1):
		check(monitor.state_of("graphics") == ("waiting" if index == 0 else "running"), "running under its cap")
		feed(monitor, index + 1, 1, 1000.0, false, 0.0)
	row = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "done" and row["source"] == "capped" and int(row["done"]) == frames + 1,
		"ended by its cap: %s" % str(row))
	lead = StartupMonitor.headline(shot_of({"rooms": {"state": "running", "done": 4, "total": 9, "elapsed_ms": 900},
		"graphics": {"state": "running", "done": 412, "elapsed_ms": 300}}, {"loaded": true}))
	check(lead["id"] == "rooms" and str(lead["text"]).ends_with("; shaders 412"), "beside another step: %s" % str(lead))
	path = "user://startup-pipelines-%d.jsonl" % OS.get_process_id()
	monitor = StartupMonitor.new()
	monitor.log_path = path
	monitor.start_run("x.xml")
	var warming: Dictionary = {"active": true, "left": 65, "warmed": true, "wanted": true, "counted": false, "pipelines": 7}
	monitor.follow_graphics(warming, 16.0, true)
	warming.merge({"left": 62, "pipelines": 19, "piece": "terrain", "piece_ms": 4200}, true)
	monitor.follow_graphics(warming, 4200.0, true)
	row = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "running" and StartupMonitor.describe(row) == "3 / 65 shaders · 12 pipelines · last: terrain 4.2 s",
		"a warm-up with the pipelines beside its pieces: %s" % StartupMonitor.describe(row))
	warming.merge({"left": 0, "pipelines": 30, "piece": "the first view", "piece_ms": 12300, "holding": true}, true)
	monitor.follow_graphics(warming, 16.0, false)
	row = row_of(monitor.snapshot(), "graphics")
	check(StartupMonitor.describe(row) == "65 / 65 shaders · 23 pipelines · the world appears once its shaders are ready · 12.3 s",
		"the held view is said in the panel's line: %s" % StartupMonitor.describe(row))
	warming.merge({"left": 62, "pipelines": 30, "piece": "terrain", "piece_ms": 4200, "holding": false}, true)
	monitor.follow_graphics(warming, 16.0, true)
	monitor.follow_graphics({"active": false, "left": 0, "warmed": true, "wanted": true, "counted": false, "pipelines": 30},
		16.0, false)
	row = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "done" and int(row["done"]) == 3 and int(row["total"]) == 65 and row["source"] == "stopped"
		and int(row["extra"].get("pipelines", -1)) == 23, "ended with the pipelines so far: %s" % str(row))
	monitor.follow_graphics({"active": false, "left": 0, "warmed": true, "wanted": true, "counted": false, "pipelines": 98},
		16.0, false)
	monitor.settle()
	line = log_lines(path).back()
	check(line["stage"] == "settled" and int(line["pipelines"]) == 91, "and the settled line with the run's: %s" % str(line))
	DirAccess.remove_absolute(path)
	monitor = StartupMonitor.new()
	monitor.log_path = path
	monitor.start_run("x.xml")
	monitor.follow_graphics({"active": true, "left": 2, "warmed": true, "wanted": true, "counted": false, "pipelines": -1}, 16.0, true)
	monitor.follow_graphics({"active": true, "left": 0, "warmed": true, "wanted": true, "counted": false, "pipelines": -1}, 16.0, true)
	monitor.follow_graphics({"active": false, "left": 0, "warmed": true, "wanted": true, "counted": false, "pipelines": -1}, 16.0, true)
	row = row_of(monitor.snapshot(), "graphics")
	check(row["state"] == "done" and row["source"] == "warm" and row["extra"].size() == 1 and row["extra"].get("cold_frames") == false
		and StartupMonitor.describe(row).ends_with("· 2 / 2 shaders"), "no pipelines where none are counted: %s" % str(row))
	monitor.settle()
	check(int(log_lines(path).back()["pipelines"]) == -1, "nor in the settled line")
	DirAccess.remove_absolute(path)

func check_panel() -> void:
	var monitor := StartupMonitor.new(func() -> Dictionary: return {"label": "Forward+", "note": "discrete GPU"})
	monitor.log_path = ""
	var panel := LoadingPanel.new()
	panel.linger = 0.3
	root.add_child(panel)
	panel.bind(monitor)
	check(not panel.visible, "the panel is hidden before any run")
	check(panel.rows.size() == StartupMonitor.STAGES.size() - 1 and not panel.rows.has(StartupMonitor.RENDERER),
		"a row per step except renderer, which sits in the footer")
	monitor.start_run("x.xml")
	monitor.begin("map")
	monitor.poll()
	await process_frame
	var screen: Vector2 = root.get_visible_rect().size
	check(panel.visible and panel.title.text.contains("%") and panel.line.text.begins_with("Reading the map"),
		"shown once a run starts, its title and the step on the line: %s / %s" % [panel.title.text, panel.line.text])
	check(panel.clock.text.contains(" s") and not panel.clock.text.contains("left")
		and not panel.clock.text.contains("~") and not panel.details.visible,
		"the clock shows elapsed seconds only, and the details start closed: %s" % panel.clock.text)
	check(panel.size.y <= LoadingPanel.LINE + 1.0 and absf(panel.size.x - (screen.x - 2.0 * LoadingPanel.MARGIN)) <= 1.0,
		"one line across the bottom, full width less its margins: %s in %s" % [str(panel.size), str(screen)])
	check(absf(panel.get_rect().end.y - (screen.y - LoadingPanel.MARGIN)) <= 1.0
		and absf(WindowPlace.bottom_band() - (panel.size.y + LoadingPanel.MARGIN)) <= 1.0,
		"at the bottom edge, reporting its band to the windows: %s, band %s" % [str(panel.get_rect()), WindowPlace.bottom_band()])
	var clock: String = panel.clock.text
	var deadline: int = Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < deadline:
		await process_frame
	check(panel.clock.text != clock, "the clock ticks: %s then %s" % [clock, panel.clock.text])
	panel.toggle_details()
	await process_frame
	check(panel.details.visible and (panel.rows["map"]["row"] as Control).is_visible_in_tree()
		and not (panel.rows["map"]["explain"] as Label).visible and not (panel.rows["rooms"]["explain"] as Label).visible
		and (panel.rows["map"]["frame"] as Control).tooltip_text.contains("MMapper"),
		"compact rows hide inline prose and keep full explanation in tooltips")
	var map_frame: PanelContainer = panel.rows["map"]["frame"]
	var rooms_frame: PanelContainer = panel.rows["rooms"]["frame"]
	check(map_frame.get_theme_stylebox("panel") is StyleBoxFlat and rooms_frame.get_theme_stylebox("panel") is StyleBoxEmpty,
		"the running step is highlighted while upcoming steps are not")
	check((panel.rows["boot"]["mark"] as Label).text == "–" and (panel.rows["map"]["mark"] as Label).text == "▶"
		and (panel.rows["rooms"]["mark"] as Label).text == "○",
		"status marks show skipped, running and waiting")
	check(not panel.rows["map"].has("short") and (panel.rows["rooms"]["state"] as Label).text == "",
		"no inline short clutter; waiting row shows no estimate: %s" % (panel.rows["rooms"]["state"] as Label).text)
	check(panel.renderer_footer.visible and panel.renderer_footer.text == "Renderer: Forward+"
		and panel.renderer_footer.mouse_filter == Control.MOUSE_FILTER_PASS
		and not panel.renderer_footer.tooltip_text.is_empty(),
		"renderer sits in a hoverable footer: %s" % panel.renderer_footer.text)
	check(panel.summary.text.contains("elapsed") and not panel.summary.text.contains("left")
		and not panel.summary.text.contains("~") and not panel.summary.text.contains("estimating")
		and panel.summary.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART,
		"summary shows elapsed only with wrapping: %s" % panel.summary.text)
	var steps_box := panel.details.find_child("Steps", true, false) as VBoxContainer
	var expected_order: Array[String] = []
	for stage: Dictionary in StartupMonitor.STAGES:
		if str(stage["id"]) != StartupMonitor.RENDERER:
			expected_order.append(str(stage["id"]))
	var shown_order: Array[String] = []
	var has_step_headings: bool = false
	if steps_box != null:
		for child: Node in steps_box.get_children():
			for step_id: String in panel.rows:
				if panel.rows[step_id]["frame"] == child:
					shown_order.append(step_id)
					break
	for node: Node in panel.details.find_children("*", "Label", true, false):
		var label_text: String = (node as Label).text.to_lower()
		if label_text.contains("you cannot move") or label_text.contains("you can move"):
			has_step_headings = true
	check(steps_box != null and steps_box.get_child_count() == expected_order.size() and shown_order == expected_order
		and not has_step_headings,
		"details shows one unified Steps list of 16 rows in STAGES order without section headings: %s" % str(shown_order))
	check(LoadingPanel.status_mark("done") == "✓" and LoadingPanel.status_mark("skipped") == "–" and LoadingPanel.status_mark("failed") == "!"
		and LoadingPanel.row_state_text({"state": "running", "done": 144, "total": 405, "elapsed_ms": 10000}) == "144 / 405"
		and LoadingPanel.row_state_text({"id": "tiles", "state": "running", "done": 144, "total": 405, "elapsed_ms": 10000, "live": "props"}) == "144 / 405 · props"
		and LoadingPanel.row_state_text({"state": "running", "done": 12, "total": 0, "elapsed_ms": 1500}) == "12 · 1.5 s",
		"done/skipped/failed marks and running progress format without time-left estimates")
	check(LoadingPanel.bar_words(shot_of({"tiles": {"state": "running", "done": 10, "total": 20, "live": "props"}}), "tiles") == "Preparing world · 10 / 20 · props",
		"tiles bar shows live sub-stage")
	var fill := RoomFill.new()
	check(fill.phase_label().is_empty(), "idle RoomFill has no phase label")
	fill.stage = RoomFill.READING
	check(fill.phase_label() == "reading tiles", "reading RoomFill reports reading tiles")
	var opened: Rect2 = panel.details.get_global_rect()
	check(opened.end.y <= screen.y - WindowPlace.bottom_band() and opened.position.y >= 0.0 and panel.size.y <= LoadingPanel.LINE + 1.0,
		"as a window of their own above the line, the line still one line: %s" % str(opened))
	(panel.rows["map"]["explain"] as Label).visible = true
	panel.place()
	var grown: Rect2 = panel.details.get_global_rect()
	(panel.rows["map"]["explain"] as Label).visible = false
	panel.place()
	check(panel.details.get_global_rect() == grown, "a step's words going leave the open details where and as large as they were: %s to %s"
		% [grown, panel.details.get_global_rect()])
	opened = grown
	var window := PanelContainer.new()
	HudStyle.window_ground(window, 8.0)
	root.add_child(window)
	var free: float = opened.size.x + 2.0 * LoadingPanel.MARGIN
	window.size = Vector2(maxf(40.0, screen.x - 2.0 * free - 2.0), opened.size.y)
	window.position = ((screen - window.size) * 0.5).round()
	panel.place()
	var beside: Rect2 = panel.details.get_global_rect()
	var fits: bool = screen.x - window.get_global_rect().end.x >= free
	check(panel.details.z_index > window.z_index and panel.details.z_index > panel.z_index, "the details draw above the windows and the line")
	check(not fits or (not beside.intersects(window.get_global_rect()) and beside.position.x >= window.get_global_rect().end.x
		and beside.end.x <= screen.x), "with a window in the middle they stand to its right, clear of it: %s beside %s" % [beside, window.get_global_rect()])
	window.free()
	panel.place()
	check(panel.details.get_global_rect() == opened, "and return to the middle once it is gone")
	panel.details_button.pressed.emit()
	check(not panel.details.visible and panel.details_button.text == "Details", "the button closes them (no key: the F keys are for play)")
	var before: float = panel.bar.share()
	for stage: Dictionary in StartupMonitor.STAGES:
		if stage["part"] == StartupMonitor.LOADING:
			monitor.begin(stage["id"])
			monitor.end(stage["id"])
	monitor.poll()
	check(panel.title.text.begins_with("Loading") and panel.line.text.begins_with("Opening the view")
		and panel.why.visible and "stand still" in panel.why.text and not panel.details.visible
		and (panel.rows["map"]["mark"] as Label).text == "✓",
		"the view's frame names it on the line; why the screen stands still is in Details only: %s / %s"
		% [panel.line.text, panel.why.text])
	monitor.note_frame()
	monitor.poll()
	check(panel.bar.share() > before and panel.title.text.begins_with("Settling"), "loaded, further on and settling: %f, %s"
		% [panel.bar.share(), panel.title.text])
	var loaded_at: float = panel.bar.share()
	monitor.skip("rooms", "test")
	monitor.poll()
	check(panel.bar.share() >= loaded_at and (panel.rows["rooms"]["mark"] as Label).text == "–"
		and not (panel.rows["rooms"]["explain"] as Label).visible, "the bar never goes back and skipped hides inline prose")
	for stage: Dictionary in StartupMonitor.STAGES:
		monitor.skip(stage["id"], "test")
	monitor.settle_if_done()
	monitor.poll()
	check(panel.visible and panel.title.text == "Ready" and panel.line.text.begins_with("Ready in")
		and panel.summary.text == panel.line.text and panel.bar.share() == 1.0,
		"settled, it says so: " + panel.line.text)
	var hide_deadline: int = Time.get_ticks_msec() + 3000
	while panel.visible and Time.get_ticks_msec() < hide_deadline:
		await process_frame
	check(not panel.visible and WindowPlace.bottom_band() == 0.0, "and hides a moment later, its band given back")
	await process_frame
	check(not panel.is_processing(), "and stops ticking once hidden")
	monitor.start_run("y.xml")
	monitor.begin("map")
	monitor.poll()
	check(panel.visible and panel.is_processing() and not panel.title.text.begins_with("Ready"),
		"a new run shows it and wakes it: %s" % panel.title.text)
	var ticked: String = panel.clock.text
	var tick_deadline: int = Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < tick_deadline:
		await process_frame
	check(panel.clock.text != ticked, "and its clock ticks again: %s then %s" % [ticked, panel.clock.text])
	check_linger(panel, monitor)
	panel.queue_free()

func check_linger(panel: LoadingPanel, monitor: StartupMonitor) -> void:
	monitor.fail("map", "Cannot open map")
	monitor.poll()
	panel.process_frame_work(LoadingPanel.LINGER_FAILED - 0.5)
	check(panel.visible and panel.line.text == "Cannot open map", "the error outlasts the normal Ready line")
	panel.toggle_details()
	panel.process_frame_work(1.0)
	check(panel.visible, "open details keep the error visible beyond its deadline")
	panel.toggle_details()
	panel.process_frame_work(LoadingPanel.LINGER_FAILED - 0.5)
	check(panel.visible, "closing details restarts the full error delay")
	panel.process_frame_work(0.5)
	check(not panel.visible, "the error hides at the failure deadline")
	monitor.start_run()
	monitor.poll()
	check(not monitor.has_error() and panel.visible, "a new run clears the error")
	monitor.settle()
	monitor.poll()
	panel.process_frame_work(panel.linger)
	check(not panel.visible, "Ready hides at the configured delay after a previous failure")

func check_prune() -> void:
	var path: String = "user://startup-prune-%d.jsonl" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	for run: int in range(StartupMonitor.KEEP_RUNS + 5):
		for stage: String in ["map", "settled"]:
			file.store_line(JSON.stringify({"run": "old-%d" % run, "stage": stage}, "", false))
	file.close()
	var monitor := StartupMonitor.new(func() -> Dictionary: return {"label": "Forward+", "note": "discrete GPU"})
	monitor.log_path = path
	monitor.start_run()
	monitor.settle()
	var runs: Dictionary = {}
	for line: Dictionary in log_lines(path):
		runs[line["run"]] = true
	check(runs.size() == StartupMonitor.KEEP_RUNS and not runs.has("old-0") and not runs.has("old-5") and runs.has("old-6"),
		"the log keeps its last %d runs: %d" % [StartupMonitor.KEEP_RUNS, runs.size()])
	DirAccess.remove_absolute(path)

func check_real_load(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	var panel: LoadingPanel = app.loading_panel
	panel.linger = 0.5
	check(panel.get_parent() == app.hud.popup_layer, "the panel stands on the HUD's popup layer")
	var own_log: String = "user://logs/startup-real-%d.jsonl" % OS.get_process_id()
	app.startup.log_path = own_log
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	var shown_loading: bool = false
	var saw_settling: bool = false
	var deadline: int = Time.get_ticks_msec() + 180000
	while app.loading and Time.get_ticks_msec() < deadline:
		await process_frame
		shown_loading = shown_loading or panel.visible
		if app.loading:
			check(not app.startup_watch.settling(), "not settling while loading")
	check(not app.loading and app.catalogue != null, "the map loaded: " + app.contexts.ui.notice())
	if app.catalogue == null:
		return
	check(shown_loading, "the panel was shown during the load")
	var run: String = str(app.startup.snapshot()["run"])
	while not app.startup.is_settled() and Time.get_ticks_msec() < deadline:
		saw_settling = saw_settling or app.startup_watch.settling()
		await process_frame
	check(app.startup.is_settled(), "the run settled")
	check(saw_settling, "settling() held between the view and the settled run")
	check(not app.startup_watch.settling(), "and not once settled")
	var shot: Dictionary = app.startup.snapshot()
	var last_end: int = -1
	for row: Dictionary in shot["stages"]:
		var state: String = str(row["state"])
		print("  %-32s %-8s t0 %6d ms  %6d ms  %s  %s" % [row["name"], state, int(row["t0_ms"]), int(row["ms"]),
			StartupMonitor.describe(row), StartupMonitor.explanation(row)])
		if row["id"] == "boot":
			check(state in ["done", "skipped"], "the time before the load is counted or skipped: %s" % state)
		elif row["part"] == StartupMonitor.LOADING:
			check(state == "done", "%s began and ended: %s" % [row["id"], state])
			check(int(row["t0_ms"]) >= last_end, "%s began after the step before it ended" % row["id"])
			last_end = int(row["t0_ms"]) + int(row["ms"])
			check(str(row["thread"]) == ("main" if row["id"] == "view" else "loader"), "%s on its thread: %s" % [row["id"], row["thread"]])
		else:
			check(state in ["done", "skipped"], "%s ended or was skipped: %s" % [row["id"], state])
			if state == "skipped":
				check(not str(row["note"]).is_empty(), "%s says why it was skipped" % row["id"])
	var by_id: Dictionary = {}
	for row: Dictionary in shot["stages"]:
		by_id[row["id"]] = row
	check(int(by_id["map"]["done"]) == app.catalogue.room_table.size(), "the map's step counted the rooms")
	check(int(by_id["layout"]["done"]) == app.layout.frames.spaces.size(), "the layout step counted the spaces read")
	var graphics: Dictionary = by_id["graphics"]
	check(graphics["id"] == "graphics" and graphics["state"] == "skipped" and "headless" in str(graphics["note"]),
		"graphics are skipped headless, saying so")
	var lines: Array[Dictionary] = []
	for line: Dictionary in log_lines(own_log):
		if str(line.get("run")) == run:
			lines.append(line)
	check(lines.size() == StartupMonitor.STAGES.size() + 1, "the log has the run's %d steps and its settled line: %d"
		% [StartupMonitor.STAGES.size(), lines.size()])
	var settled: Dictionary = lines.back() if not lines.is_empty() else {}
	check(settled.get("stage") == "settled" and settled.has("frames_over_100ms") and settled.has("worst_frame_ms")
		and int(settled.get("ms", 0)) > 0, "the settled line: %s" % str(settled))
	print("  settled: %s" % str(settled))
	var view_ms: float = float(by_id["view"]["ms"])
	check(float(settled.get("worst_frame_ms", 0.0)) >= view_ms * 0.9,
		"the worst frame is at least the view's frame, %d ms: %s" % [view_ms, str(settled.get("worst_frame_ms"))])
	var hide_deadline: int = Time.get_ticks_msec() + 5000
	while panel.visible and Time.get_ticks_msec() < hide_deadline:
		await process_frame
	check(not panel.visible, "the panel hides after the run settled")
	DirAccess.remove_absolute(own_log)
