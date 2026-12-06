extends "res://tools/long_frames_probe.gd"

# PERF.1, the load test tour: the yardstick every PERF ticket runs before and after. Places of Arda (the route in
# tools/perf_tour.json; a leg with "to" walks the shortest way from its start there), each a leg of three parts: arrive (relocated there, until the window is quiet), walk (one step a
# second by the clock, whatever the frames), settle (until quiet again) and stay (still, the steady picture). One TOUR
# line a leg and one TOUR leg=total for the run; tools/perf_tour.py makes rows of docs/perf/tour-results.md of them.
# Run it through tools/perf_tour.sh (its own user://, the preset, the slot, off screen), not by hand:
#
#   tools/perf_tour.sh --mode=headless|gpu [--preset=laptop|balanced|full] [--cold] [--label=PERF.7-before]
#
# Arguments (after --): --map=PATH --tour=res://tools/perf_tour.json [--preset=NAME] [--label=L] [--legs=a,b] [--limit=S]
# --preset writes the preset's rows into user://renderer.cfg first, and only where user:// is the tour's own
# (INDEMMA_TOUR_DATA, set by perf_tour.sh): never the user's settings. The frame cap stays off.
#
# TOUR <label> leg=<name> start=<room> rooms=<walked> arrive_s settle_s steps late_steps step_median step_worst
#   walk_fps stay_fps median p90 worst over50 over250 stay_median gpu_ms draws prims kit_ms kit_worst pipelines
#   rss_mb swap_mb majflt io_wait_s main_cpu_s worker_cpu_s land_stage held_median held_p99 held_worst held_over15
#   held_over33 held_over100 owners=<frames over 50 ms summed by top owner>. held_*: how long each frame held the main
#   thread (PERF.50, FrameBudget.held_usec()), in the walk and the stay.
# A step's latency: from the step until the window is quiet again (HeadlessWorld.busy() false for 3 frames), or the
# next step; a late step is one the next step came before. Headless: gpu_ms, draws and prims are 0 (nothing is drawn).
# STAMP lines at the start and end: CPU temperature and clock, AC power, load average (a throttled run is thrown away).

const QUIET_RUN: int = 3

var tour: Dictionary = {}
var _leg: Dictionary = {}
var _total: Dictionary = {}
var _step_at: int = -1
var _quiet_run: int = 0
var _counted: PackedInt64Array = []
var _entered: Array[PackedInt64Array] = []
var _held_ids: Dictionary[String, bool] = {}
var _loads: Array[Array] = []
const RISE_FRAMES: int = 3
const RISE_NAMED: int = 12

func run() -> void:
	label = HeadlessWorld.argument("label", "run")
	var limit: float = float(HeadlessWorld.argument("limit", "1200"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("perf_tour: out of time after %.0f s" % limit)
		quit(2))
	var text: String = FileAccess.get_file_as_string(HeadlessWorld.argument("tour", "res://tools/perf_tour.json"))
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary or not (parsed as Dictionary).has("legs"):
		push_error("perf_tour: no tour in --tour")
		quit(1)
		return
	tour = parsed
	var legs: Array = tour["legs"]
	var only: PackedStringArray = HeadlessWorld.list("legs")
	legs = legs.filter(func(leg: Dictionary) -> bool:
		return str(leg["name"]) in only if not only.is_empty() else not bool(leg.get("extra", false)))
	if not apply_preset(HeadlessWorld.argument("preset", "")):
		quit(1)
		return
	RenderingServer.viewport_set_measure_render_time(get_root().get_viewport_rid(), true)
	stamp("start")
	if not await load_world(str(legs[0]["start"])):
		return
	Engine.max_fps = 0
	if OS.get_environment("INDEMMA_TOUR_FULLSCREEN") == "1":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		for frame: int in 30:
			await process_frame
	print("WINDOW %s size=%s mode=%d viewport=%s" % [label, DisplayServer.window_get_size(), DisplayServer.window_get_mode(),
		get_root().get_visible_rect().size])
	_total = new_stats()
	watch_rises()
	for index: int in range(legs.size()):
		await run_leg(legs[index], index == 0)
	print_leg("total", "-", _total)
	stamp("end")
	quit(0)

## Writes the preset into the tour's own user:// (never the user's) and sets what the start already read (the scale).
## The sun's shadow cascades every tour runs with (GraphicsSettings.CASCADES_KEY), whatever the preset says.
const TOUR_CASCADES: int = 2

func apply_preset(name: String) -> bool:
	if name.is_empty():
		return true
	var own: String = OS.get_environment("INDEMMA_TOUR_DATA")
	if own.is_empty() or not OS.get_user_data_dir().begins_with(own):
		push_error("perf_tour: --preset only in the tour's own user:// (run tools/perf_tour.sh)")
		return false
	if not GraphicsSettings.store_preset(name):
		push_error("perf_tour: no preset " + name)
		return false
	# Every tour runs the sun's shadow in TOUR_CASCADES, whatever the preset (PERF.40; the user, 2026-12-05, "For tests - sure").
	if not GraphicsSettings.write_cascades(TOUR_CASCADES):
		push_error("perf_tour: shadow cascades not written")
		return false
	RenderScale.choose(get_root(), float(GraphicsSettings.PRESETS[name]["scale"]))
	print("PRESET %s %s cascades=%d" % [name, JSON.stringify(GraphicsSettings.PRESETS[name]), GraphicsSettings.live_cascades()])
	return true

func new_stats() -> Dictionary:
	return {"walk": [], "stay": [], "held": [], "gpu": [], "scale": [], "changes0": scale_changes(), "stay_changes": 0, "stay_scale": -1.0, "draws": [], "prims": [], "lat": [], "late": 0, "steps": 0, "over50": 0, "over250": 0, "owners": {},
		"kit_usec": 0, "kit_worst": 0, "walk_s": 0.0, "stay_s": 0.0, "arrive_s": 0.0, "settle_s": 0.0, "rooms": 0,
		"pipelines0": pipelines(), "proc0": proc_numbers(), "io0": io_total_usec(), "unheld0": unheld(), "split0": FrameBudget.pipelines()}

static func split_words(before: PackedInt64Array) -> String:
	var now: PackedInt64Array = FrameBudget.pipelines()
	var rose: PackedInt64Array = []
	for index: int in range(now.size()):
		rose.append(now[index] - (before[index] if index < before.size() else 0))
	return "pipelines_blocking=%d pipelines_specialised=%d pipelines_canvas=%d" % [rose[1] + rose[2] + rose[3], rose[4], rose[0]]

func unheld() -> int:
	return app.startup_watch.warmup.unheld if app != null and app.startup_watch != null else 0

func run_leg(leg: Dictionary, first: bool) -> void:
	var start: String = str(leg["start"])
	if not app.catalogue.rooms.has(start):
		start = app.navigator.resolve_reference(start)
	if not app.catalogue.rooms.has(start):
		print("TOUR %s leg=%s: no room %s" % [label, leg["name"], leg["start"]])
		return
	_leg = new_stats()
	_leg["name"] = str(leg["name"])
	if not first:
		go(start, true)
	_leg["arrive_s"] = await until_quiet(float(tour.get("arrive_s", 30.0)), "")
	var visits: Dictionary[String, int] = {start: 1}
	var step_s: float = float(tour.get("step_s", 1.0))
	var way: PackedStringArray = []
	if leg.has("to"):
		way = shortest_way(start, str(leg["to"]))
		if way.is_empty():
			print("TOUR %s leg=%s: no way from %s to %s" % [label, leg["name"], start, leg["to"]])
			return
	var steps: int = way.size() if leg.has("to") else int(leg.get("rooms", 20))
	var began: int = Time.get_ticks_usec()
	for index: int in range(steps):
		var next: String = way[index] if leg.has("to") else next_room(app.body_view.body_room, visits)
		if next.is_empty():
			break
		visits[next] = int(visits.get(next, 0)) + 1
		close_step(true)
		go(next)
		_leg["steps"] = int(_leg["steps"]) + 1
		_step_at = Time.get_ticks_usec()
		_quiet_run = 0
		var due: int = began + int((index + 1) * step_s * 1000000.0)
		while Time.get_ticks_usec() < due:
			await sample("walk")
	_leg["walk_s"] = (Time.get_ticks_usec() - began) / 1000000.0
	_leg["rooms"] = visits.size()
	_leg["settle_s"] = await until_quiet(float(tour.get("settle_s", 15.0)), "walk")
	close_step(false)
	began = Time.get_ticks_usec()
	var stay_usec: int = int(float(tour.get("stay_s", 10.0)) * 1000000.0)
	while Time.get_ticks_usec() - began < stay_usec:
		await sample("stay")
	_leg["stay_s"] = (Time.get_ticks_usec() - began) / 1000000.0
	print_leg(str(leg["name"]), start, _leg)
	merge_total(_leg)

## Frames until the window is quiet (busy() false QUIET_FRAMES running) or `most` seconds; the seconds taken.
func until_quiet(most: float, part: String) -> float:
	var began: int = Time.get_ticks_usec()
	var quiet: int = 0
	while quiet < QUIET_FRAMES and Time.get_ticks_usec() - began < int(most * 1000000.0):
		await sample(part)
		quiet = 0 if HeadlessWorld.busy(app) else quiet + 1
	return (Time.get_ticks_usec() - began) / 1000000.0

## The step under way ends: its latency where it came to quiet, else it is late (`by_next`: the next step came first).
func close_step(by_next: bool) -> void:
	if _step_at < 0:
		return
	if by_next:
		_leg["late"] = int(_leg["late"]) + 1
	(_leg["lat"] as Array).append((Time.get_ticks_usec() - _step_at) / 1000.0)
	_step_at = -1

## The rooms after `from` on the shortest walkable way to `to` (the same ways next_room takes); empty if none.
func shortest_way(from: String, to: String) -> PackedStringArray:
	if not app.catalogue.rooms.has(to):
		to = app.navigator.resolve_reference(to)
	var came: Dictionary[String, String] = {from: ""}
	var queue: Array[String] = [from]
	var head: int = 0
	while head < queue.size() and not came.has(to):
		var here: String = queue[head]
		head += 1
		for direction: String in DIRECTIONS:
			for target: String in ExitRule.of_room(app.catalogue.rooms, here, direction):
				if came.has(target) or MapPresentation.is_deathtrap(app.catalogue, target) or not here in way_targets(target):
					continue
				came[target] = here
				queue.append(target)
	var way: PackedStringArray = []
	if not came.has(to):
		return way
	var at: String = to
	while at != from:
		way.append(at)
		at = came[at]
	way.reverse()
	return way

func next_room(here: String, visits: Dictionary[String, int]) -> String:
	var best: String = ""
	var least: int = 1 << 30
	for direction: String in DIRECTIONS:
		for target: String in ExitRule.of_room(app.catalogue.rooms, here, direction):
			if MapPresentation.is_deathtrap(app.catalogue, target) or not here in way_targets(target):
				continue
			var count: int = int(visits.get(target, 0))
			if count < least:
				least = count
				best = target
	return best

## One frame: its time into `part` ("" arriving, "walk", "stay"); long frames by owner; kit.load; the GPU in the stay.
func watch_rises() -> void:
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		_held_ids[ShaderWarmup.kind_id(kind)] = true
	_counted = FrameBudget.pipelines()
	node_added.connect(func(node: Node) -> void:
		if node is GeometryInstance3D:
			_entered.append(PackedInt64Array([Engine.get_process_frames(), node.get_instance_id()])))

func note_rise(part: String) -> void:
	var now: PackedInt64Array = FrameBudget.pipelines()
	var frame: int = Engine.get_process_frames()
	var keep_from: int = 0
	while keep_from < _entered.size() and _entered[keep_from][0] < frame - RISE_FRAMES - 1:
		keep_from += 1
	if keep_from > 0:
		_entered = _entered.slice(keep_from)
	if _counted.is_empty() or now.size() < 4:
		_counted = now
		return
	var mesh: int = now[1] - _counted[1]
	var surface: int = now[2] - _counted[2]
	var draw: int = now[3] - _counted[3]
	_counted = now
	if mesh + surface + draw <= 0:
		return
	var by_script: Dictionary[String, int] = {}
	var unheld_words: PackedStringArray = []
	var held_words: PackedStringArray = []
	var warm: ShaderWarmup = app.startup_watch.warmup if app.startup_watch != null else null
	for entry: PackedInt64Array in _entered:
		var piece := instance_from_id(entry[1]) as GeometryInstance3D
		if piece == null or not piece.is_inside_tree():
			continue
		var script: Script = piece.get_script() as Script
		var owner_node: Node = piece.owner if piece.owner != null else piece.get_parent()
		var who: String = "%s/%s" % [owner_node.name if owner_node != null else "-", script.resource_path.get_file() if script != null else piece.get_class()]
		by_script[who] = by_script.get(who, 0) + 1
		if warm == null:
			continue
		for kind: Dictionary in warm.kinds_of(piece):
			var id: String = ShaderWarmup.kind_id(kind)
			var words: String = id.get_file() if id.begins_with("res://") else id.left(60)
			if not _held_ids.has(id):
				if unheld_words.size() < RISE_NAMED and not unheld_words.has(words):
					unheld_words.append(words)
			elif held_words.size() < RISE_NAMED and not held_words.has(words):
				held_words.append(words)
	print("RISE %s leg=%s part=%s frame=%d mesh=%d surface=%d draw=%d entered=%d loads=[%s] by=%s unheld=[%s] held=[%s]" % [label,
		_leg.get("name", "-"), part, frame, mesh, surface, draw, _entered.size(), "; ".join(PackedStringArray(_loads.map(func(entry: Array) -> String: return str(entry[1])))), JSON.stringify(by_script),
		"; ".join(unheld_words), "; ".join(held_words)])

func note_loads() -> void:
	var pieces: Dictionary = app.window.budget.last_frame.get("pieces", {})
	var now: Array[String] = []
	for owner_name: Variant in pieces:
		if str(owner_name).begins_with("kit.") or str(owner_name).ends_with(".load"):
			var piece: Dictionary = pieces[owner_name]
			now.append("%s:%s n=%d" % [owner_name, str(piece.get("what", "")).get_file(), int(piece.get("n", 0))])
	var frame: int = Engine.get_process_frames()
	for text: String in now:
		_loads.append([frame, text])
	_loads.assign(_loads.filter(func(entry: Array) -> bool: return int(entry[0]) >= frame - RISE_FRAMES - 1))

func sample(part: String) -> void:
	await process_frame
	note_rise(part)
	note_loads()
	var last: Dictionary = app.window.budget.last_frame
	var ms: float = int(last.get("frame_usec", 0)) / 1000.0
	if not part.is_empty():
		(_leg[part] as Array).append(ms)
		var held: int = int(last.get("held_usec", -1))
		if held >= 0:
			(_leg["held"] as Array).append(held / 1000.0)
	if _step_at >= 0:
		_quiet_run = 0 if HeadlessWorld.busy(app) else _quiet_run + 1
		if _quiet_run >= QUIET_RUN:
			close_step(false)
	var kit: int = int((last.get("noted", {}) as Dictionary).get(&"kit.load", 0))
	_leg["kit_usec"] = int(_leg["kit_usec"]) + kit
	_leg["kit_worst"] = maxi(int(_leg["kit_worst"]), kit)
	if ms > 50.0:
		_leg["over50"] = int(_leg["over50"]) + 1
		var top: Array = last.get("top", [])
		var owner: String = str((top[0] as Array)[0]) if not top.is_empty() else "unclaimed"
		var owners: Dictionary = _leg["owners"]
		owners[owner] = float(owners.get(owner, 0.0)) + ms
	if ms > 250.0:
		_leg["over250"] = int(_leg["over250"]) + 1
	if not part.is_empty():
		(_leg["scale"] as Array).append(get_root().scaling_3d_scale)
	if part == "stay":
		if float(_leg["stay_scale"]) > 0.0 and not is_equal_approx(float(_leg["stay_scale"]), get_root().scaling_3d_scale):
			_leg["stay_changes"] = int(_leg["stay_changes"]) + 1
		_leg["stay_scale"] = get_root().scaling_3d_scale
		(_leg["gpu"] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(get_root().get_viewport_rid()))
		(_leg["draws"] as Array).append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		(_leg["prims"] as Array).append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func merge_total(leg: Dictionary) -> void:
	for key: String in ["walk", "stay", "held", "gpu", "scale", "draws", "prims", "lat"]:
		(_total[key] as Array).append_array(leg[key])
	for key: String in ["late", "steps", "over50", "over250", "kit_usec", "rooms", "stay_changes"]:
		_total[key] = int(_total[key]) + int(leg[key])
	_total["kit_worst"] = maxi(int(_total["kit_worst"]), int(leg["kit_worst"]))
	for key: String in ["walk_s", "stay_s", "arrive_s", "settle_s"]:
		_total[key] = float(_total[key]) + float(leg[key])
	var owners: Dictionary = _total["owners"]
	for owner: String in leg["owners"]:
		owners[owner] = float(owners.get(owner, 0.0)) + float(leg["owners"][owner])

func print_leg(name: String, start: String, s: Dictionary) -> void:
	var frames: Array = (s["walk"] as Array).duplicate()
	frames.append_array(s["stay"])
	var proc: Dictionary = proc_numbers()
	var proc0: Dictionary = s["proc0"]
	var owners: Dictionary = s["owners"]
	var names: Array = owners.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return float(owners[a]) > float(owners[b]))
	var owner_words: PackedStringArray = []
	for owner: Variant in names.slice(0, 4):
		owner_words.append("%s:%.0f" % [owner, float(owners[owner])])
	var bake: Node = app.world_terrain.land_bake
	print("TOUR %s leg=%s start=%s rooms=%d arrive_s=%.1f settle_s=%.1f steps=%d late_steps=%d step_median=%.0f step_worst=%.0f walk_fps=%.1f stay_fps=%.1f median=%.1f p90=%.1f p99=%.1f worst=%.1f over50=%d over250=%d stay_median=%.1f gpu_ms=%.2f draws=%.0f prims=%.0f kit_ms=%.0f kit_worst=%.0f pipelines=%d rss_mb=%.0f swap_mb=%.0f majflt=%d io_wait_s=%.1f main_cpu_s=%.1f worker_cpu_s=%.1f land_stage=%d unheld=%d %s %s scale_median=%.2f scale_changes=%d stay_changes=%d owners=%s" % [
		label, name, start, int(s["rooms"]), float(s["arrive_s"]), float(s["settle_s"]), int(s["steps"]), int(s["late"]),
		pct(s["lat"], 0.5), pct(s["lat"], 1.0), fps(s["walk"], float(s["walk_s"])), fps(s["stay"], float(s["stay_s"])),
		pct(frames, 0.5), pct(frames, 0.9), pct(frames, 0.99), pct(frames, 1.0), int(s["over50"]), int(s["over250"]),
		pct(s["stay"], 0.5), pct(s["gpu"], 0.5), pct(s["draws"], 0.5), pct(s["prims"], 0.5), int(s["kit_usec"]) / 1000.0,
		int(s["kit_worst"]) / 1000.0, pipelines() - int(s["pipelines0"]), rss_mb(), swap_mb(),
		int(proc["majflt"]) - int(proc0["majflt"]), (io_total_usec() - int(s["io0"])) / 1000000.0,
		float(proc["main"]) - float(proc0["main"]), float(proc["workers"]) - float(proc0["workers"]),
		int(bake.warm_stage) if bake != null else -1, unheld() - int(s["unheld0"]), split_words(s["split0"]), held_words(s["held"]),
		pct(s["scale"], 0.5), scale_changes() - int(s["changes0"]), int(s["stay_changes"]),
		",".join(owner_words) if not owner_words.is_empty() else "-"])

## The held times' fields of a TOUR line (PERF.50): median, p99, worst, and how many past 15, 33 and 100 ms.
static func held_words(held: Array) -> String:
	var counts: PackedStringArray = []
	for mark: int in HeldMeter.OVER_MS:
		counts.append("held_over%d=%d" % [mark, held.filter(func(value: Variant) -> bool: return float(value) > mark).size()])
	return "held_median=%.1f held_p99=%.1f held_worst=%.1f %s" % [pct(held, 0.5), pct(held, 0.99), pct(held, 1.0), " ".join(counts)]

static func scale_changes() -> int:
	var owner: RenderScale = RenderScale.owner_of((Engine.get_main_loop() as SceneTree).root)
	return owner.changes if owner != null else 0

static func pct(values: Array, share: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: PackedFloat64Array = PackedFloat64Array(values)
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(sorted.size() * share))]

static func fps(values: Array, seconds: float) -> float:
	return values.size() / seconds if seconds > 0.0 else 0.0

## The process's major faults and CPU seconds: the main thread's and all others' (/proc/self/task, 100 ticks a second).
func proc_numbers() -> Dictionary:
	var pid: int = OS.get_process_id()
	var found: Dictionary = {"majflt": 0, "main": 0.0, "workers": 0.0}
	var own: PackedStringArray = stat_fields("/proc/self/stat")
	if own.size() > 12:
		found["majflt"] = int(own[9])
	for tid: String in DirAccess.get_directories_at("/proc/self/task"):
		var fields: PackedStringArray = stat_fields("/proc/self/task/%s/stat" % tid)
		if fields.size() <= 12:
			continue
		var seconds: float = (int(fields[11]) + int(fields[12])) / 100.0
		found["main" if int(tid) == pid else "workers"] = float(found["main" if int(tid) == pid else "workers"]) + seconds
	return found

## The fields of a /proc stat line after the command's ")" (the state first).
static func stat_fields(path: String) -> PackedStringArray:
	var text: String = read_text(path)
	var close: int = text.rfind(")")
	return text.substr(close + 2).split(" ", false) if close >= 0 else PackedStringArray()

func swap_mb() -> float:
	return float(TypedRead.int_of(ProcessMemory.read(), "swap_mb", -1))

## /proc/pressure/io "some" total (usec): the time some task of the machine waited on the disk.
static func io_total_usec() -> int:
	var text: String = read_text("/proc/pressure/io")
	var at: int = text.find("total=")
	return int(text.substr(at + 6).get_slice("\n", 0)) if at >= 0 else 0

## A /proc or /sys file's text: they say their size is 0, so FileAccess.get_file_as_string() reads nothing.
static func read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var lines: PackedStringArray = []
	while not file.eof_reached():
		lines.append(file.get_line())
	return "\n".join(lines)

## STAMP: what says whether the machine ran as it should (Fable, 2026-11-21): the hottest temperature sensor (thermal
## zones and hwmon, by number: their /sys entries are links a directory listing skips), the mean CPU clock, AC power,
## the load average.
func stamp(when: String) -> void:
	var hottest: float = -1.0
	for index: int in range(32):
		for path: String in ["/sys/class/thermal/thermal_zone%d/temp" % index, "/sys/class/hwmon/hwmon%d/temp1_input" % index]:
			var text: String = read_text(path).strip_edges()
			if text.is_valid_int():
				hottest = maxf(hottest, int(text) / 1000.0)
	var khz: Array[int] = []
	for cpu: String in DirAccess.get_directories_at("/sys/devices/system/cpu"):
		var path: String = "/sys/devices/system/cpu/%s/cpufreq/scaling_cur_freq" % cpu
		if FileAccess.file_exists(path):
			khz.append(int(read_text(path).strip_edges()))
	var mhz: float = khz.reduce(func(sum: int, each: int) -> int: return sum + each, 0) / 1000.0 / maxi(khz.size(), 1)
	var ac: String = "-"
	for supply: String in ["AC", "AC0", "ACAD", "ADP0", "ADP1"]:
		var online: String = read_text("/sys/class/power_supply/%s/online" % supply).strip_edges()
		if not online.is_empty():
			ac = "on" if online == "1" else "off"
	print("STAMP %s %s temp_c=%.0f cpu_mhz=%.0f ac=%s load=%s" % [label, when, hottest, mhz, ac, HeadlessWorld.load_average()])
