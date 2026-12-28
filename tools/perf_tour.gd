extends "res://tools/long_frames_probe.gd"


const SurfaceRises = preload("res://tools/lib/surface_rises.gd")
const QUIET_RUN: int = 3
const STATE_FRAMES: int = 180
const LEG_SLACK_S: float = 60.0
const LAND_KEYS: Array[String] = ["pushed_total", "pushed_usec"]

var tour: Dictionary = {}
var _leg: Dictionary = {}
var _total: Dictionary = {}
var _step_at: int = -1
var _quiet_run: int = 0
var _leg_name: String = SurfaceRises.BETWEEN
var _quiet_reached: bool = true
var _limit: float = 1200.0
var _console: CaptureConsole = null
var _rises: SurfaceRises = null
var _leg_ended: bool = false
var _leg_failure: String = ""

func run() -> void:
	label = HeadlessWorld.argument("label", "run")
	_limit = float(HeadlessWorld.argument("limit", "1200"))
	var every_place: bool = HeadlessWorld.flag("every-place")
	var timed_after_start: bool = HeadlessWorld.flag("rises") or every_place
	if not timed_after_start:
		arm_limit()
	var text: String = FileAccess.get_file_as_string(HeadlessWorld.argument("tour", "res://tools/perf_tour.json"))
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary or not (parsed as Dictionary).has("legs"):
		push_error("perf_tour: no tour in --tour")
		quit(1)
		return
	tour = parsed
	var legs: Array = tour["legs"]
	var only: PackedStringArray = HeadlessWorld.list("legs")
	if every_place and not only.is_empty():
		push_error("perf_tour: --legs cannot be combined with --every-place: the proof is all of its legs or nothing")
		quit(1)
		return
	legs = legs.filter(func(leg: Dictionary) -> bool:
		if every_place:
			return bool(leg.get("proof", false))
		return str(leg["name"]) in only if not only.is_empty() else not bool(leg.get("extra", false)))
	var names: PackedStringArray = []
	for leg: Dictionary in legs:
		var leg_name: String = str(leg["name"])
		if leg_name in names or leg_name in ["", "total"]:
			fail_tour("invalid or duplicate leg " + leg_name)
			return
		names.append(leg_name)
	for requested: String in only:
		if requested not in names:
			fail_tour("unknown leg " + requested)
			return
	if legs.is_empty():
		fail_tour("no legs selected")
		return
	tour["legs"] = legs
	print("TOUR_PLAN ", JSON.stringify(tour))
	if not HeadlessWorld.apply_preset(get_root(), HeadlessWorld.argument("preset", ""), TOUR_CASCADES):
		quit(1)
		return
	RenderingServer.viewport_set_measure_render_time(get_root().get_viewport_rid(), true)
	stamp("start")
	if not await load_world(route_reference(str(legs[0]["start"]))):
		return
	Engine.max_fps = 0
	if OS.get_environment("INDEMMA_TOUR_FULLSCREEN") == "1":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		for frame: int in 30:
			await process_frame
	print("WINDOW %s size=%s mode=%d viewport=%s" % [label, DisplayServer.window_get_size(), DisplayServer.window_get_mode(),
		get_root().get_visible_rect().size])
	var warmup: ShaderWarmup = app.startup_watch.warmup
	var rises: SurfaceRises = null
	warmup.place = place_of
	if timed_after_start:
		rises = SurfaceRises.new()
		if not await start_ended(warmup, rises):
			return
		arm_limit()
		rises.place = place_of
		rises.begin(root, warmup, label)
		_rises = rises
	_total = new_stats()
	for index: int in range(legs.size()):
		var failed: String = await run_bounded(legs[index], index == 0)
		if failed.is_empty():
			continue
		if not every_place:
			fail_tour("leg %s: %s" % [legs[index]["name"], failed])
			return
		print("PROOF_FAIL %s leg=%s reason=%s" % [label, legs[index]["name"], failed.replace(" ", "_")])
	print_leg("total", "-", _total)
	var by_cause: String = ""
	if rises != null:
		by_cause = " " + rises.words()
		if every_place:
			by_cause += " " + rises.proof_words()
			say_unreached(rises)
		rises.end()
	print("TOUR_WARM %s %s unheld=%d%s" % [label, warmup.play.words(), warmup.unheld, by_cause])
	var late: int = int(KitLoad.counts()["after_ready"])
	print("MODELS_LATE %s read_after_play=%d ready=%s" % [label, late, not KitLoad.models_awaited()])
	stamp("end")
	if late > 0 and not every_place:
		push_error("perf_tour: %d model files were read after Play opened; the Loading step's list misses them (ADR 0404)" % late)
		quit(1)
		return
	if HeadlessWorld.flag("save-warmup"):
		while warmup.keeps_compiled():
			await process_frame
		print("TOUR_CACHE %s closed" % label)
	quit(0)

func fail_tour(reason: String) -> void:
	print("TOUR_FAIL %s %s" % [label, reason])
	quit(1)


static func route_reference(value: String) -> String:
	return local_reference(value) if RoomKey.kind_of(value) == RoomKey.Kind.MAP_ID else value


func server_key(id: String) -> String:
	var server: String = app.catalogue.room_table.server_of(id)
	return RoomKey.server(server) if not server.is_empty() else "-"


func leg_cap(leg: Dictionary) -> float:
	var states: int = (leg.get("states", []) as Array).size() + (tour.get("reset", []) as Array).size() + 1
	var steps: float = float(leg.get("rooms", 20)) * leg_seconds(leg, "step_s", 1.0)
	return leg_seconds(leg, "arrive_s", 30.0) * 2.0 + states * (leg_seconds(leg, "settle_s", 15.0) + 10.0) + steps \
		+ leg_seconds(leg, "settle_s", 15.0) + leg_seconds(leg, "stay_s", 10.0) + LEG_SLACK_S


func drive_leg(leg: Dictionary, first: bool) -> void:
	_leg_failure = await run_leg(leg, first)
	_leg_ended = true


func run_bounded(leg: Dictionary, first: bool) -> String:
	if not bool(leg.get("proof", false)):
		return await run_leg(leg, first)
	var cap: float = leg_cap(leg)
	_leg_ended = false
	_leg_failure = ""
	drive_leg(leg, first)
	var began: int = Time.get_ticks_usec()
	while not _leg_ended and Time.get_ticks_usec() - began < int(cap * 1000000.0):
		await process_frame
	if _leg_ended:
		return _leg_failure
	return "the leg gave no answer in %.0f s: a script error ended it or it hangs" % cap


func arm_limit() -> void:
	create_timer(_limit).timeout.connect(func() -> void:
		push_error("perf_tour: out of time after %.0f s" % _limit)
		quit(2))


func place_of() -> String:
	return "%s:%s" % [_leg_name, app.body_view.body_room if app.body_view != null else "-"]


func say_unreached(rises: SurfaceRises) -> void:
	for id: String in rises.unreached():
		print("PROOF_UNREACHED %s shader=%s kind=%s" % [label, SurfaceRises.shader_of(id), id.replace(" ", "_")])


func leg_seconds(leg: Dictionary, key: String, fallback: float) -> float:
	var seconds: float = TypedRead.num(tour, key, fallback)
	if TypedRead.flag(leg, "proof"):
		seconds = TypedRead.num(TypedRead.dict(tour, "proof"), key, seconds)
	return TypedRead.num(leg, key, seconds)


func apply_states(leg: Dictionary, lines: Array, credit: bool = true) -> String:
	if lines.is_empty():
		return ""
	if _console == null:
		_console = CaptureConsole.new(app, self, "")
	var leg_name: String = str(leg["name"])
	var failure: String = ""
	for variant: Variant in lines:
		var commands: Array = variant if variant is Array else [variant]
		for command: Variant in commands:
			var text: String = str(command)
			_leg_name = "%s/%s" % [leg_name, text.replace(" ", "_")]
			var reply: Dictionary = await _console.run(text)
			await until_quiet(leg_seconds(leg, "settle_s", 15.0), "")
			note_not_quiet(leg_name, "after_" + text.replace(" ", "_"))
			var unmet: String = ""
			if not bool(reply.get("ok", true)):
				unmet = "refused"
				print("TOUR_STATE %s leg=%s refused %s: %s" % [label, leg_name, text.replace(" ", "_"), str(reply.get("error", "")).replace(" ", "_")])
			else:
				unmet = _console.unmet(text)
				var frames: int = 0
				while not unmet.is_empty() and frames < STATE_FRAMES:
					await sample("")
					frames += 1
					unmet = _console.unmet(text)
				if not unmet.is_empty():
					print("TOUR_STATE %s leg=%s did_not_take %s: %s" % [label, leg_name, text.replace(" ", "_"), unmet.replace(" ", "_")])
			if failure.is_empty() and not unmet.is_empty():
				failure = "state %s %s" % [text, unmet]
			if credit and _rises != null:
				_rises.reach_standing()
	_leg_name = leg_name
	return failure


func note_not_quiet(leg_name: String, where: String) -> void:
	if not _quiet_reached:
		print("TOUR_NOTE %s leg=%s not_quiet=%s" % [label, leg_name, where])


func restore(leg: Dictionary) -> String:
	if (leg.get("states", []) as Array).is_empty():
		return ""
	return await apply_states(leg, [tour.get("reset", [])], false)


func until_there(room: String, most: float) -> bool:
	var began: int = Time.get_ticks_usec()
	while app.body_view.body_room != room and Time.get_ticks_usec() - began < int(most * 1000000.0):
		await sample("")
	return app.body_view.body_room == room


func start_ended(warmup: ShaderWarmup, rises: SurfaceRises) -> bool:
	var began: int = Time.get_ticks_msec()
	var reason: String = SurfaceRises.waiting_for(warmup, app.startup.is_active())
	var hung: bool = false
	while not reason.is_empty() and not hung:
		await process_frame
		reason = SurfaceRises.waiting_for(warmup, app.startup.is_active())
		hung = rises.hung(warmup, app.startup.is_active(), Time.get_ticks_msec())
	print("RISES_START %s ended=%d waited_ms=%d %s" % [label, int(reason.is_empty()), Time.get_ticks_msec() - began,
		SurfaceRises.start_words(warmup, int(app.startup.snapshot()["settled_ms"]))])
	if not reason.is_empty():
		push_error("perf_tour: --rises walks only once the start is over; still waiting for %s, nothing moved for %d s" % [reason, rises.stall.still_ms / 1000])
		quit(1)
	return reason.is_empty()

const TOUR_CASCADES: int = 2

func new_stats() -> Dictionary:
	return {"walk": [], "settle": [], "stay": [], "stay_filling": 0, "held": [], "send": [], "show": [], "send_late": 0, "heartbeat_gap_worst": 0.0,
		"gpu": [], "scale": [], "changes0": scale_changes(), "stay_changes": 0, "stay_scale": -1.0, "draws": [], "prims": [], "lat": [], "late": 0,
		"steps": 0, "over50": 0, "over250": 0, "owners": {},
		"kit_usec": 0, "kit_worst": 0, "walk_s": 0.0, "stay_s": 0.0, "arrive_s": 0.0, "settle_s": 0.0, "rooms": 0,
		"pipelines0": ProbeRoute.pipelines(), "proc0": proc_numbers(), "io0": io_total_usec(), "land0": land_numbers()}

func land_numbers() -> Dictionary:
	var made: Dictionary = {}
	var place: LandPlace = app.world_terrain.place if app != null and app.world_terrain != null else null
	for key: String in LAND_KEYS:
		made[key] = int(place.tiles.get(key)) if place != null else -1
	return made

func land_words(before: Dictionary) -> String:
	var now: Dictionary = land_numbers()
	var words: PackedStringArray = []
	for key: String in LAND_KEYS:
		var known: bool = int(now[key]) >= 0 and int(before[key]) >= 0
		words.append("%s=%d" % [key, int(now[key]) - int(before[key]) if known else -1])
	return " ".join(words)

func run_leg(leg: Dictionary, first: bool) -> String:
	var requested: String = str(leg["start"])
	var start: String = app.navigator.resolve_reference(route_reference(requested))
	var proof: bool = TypedRead.flag(leg, "proof")
	if start.is_empty() or not app.catalogue.room_table.has(start):
		return "no room %s (body in %s)" % [requested, app.body_view.body_room]
	_leg = new_stats()
	_leg_name = str(leg["name"])
	var reached_before: int = _rises.reached.size() if _rises != null else 0
	app.window.budget.delays.clear()
	var arrive_most: float = leg_seconds(leg, "arrive_s", 30.0)
	if first and app.body_view.body_room != start:
		return "spawn mismatch: requested %s resolved %s actual %s" % [requested, start, app.body_view.body_room]
	if not first:
		if not go(start, true):
			return "relocation refused: %s" % start
		if not await until_there(start, arrive_most):
			return "never arrived: requested %s resolved %s actual %s" % [requested, start, app.body_view.body_room]
	_leg["arrive_s"] = await until_quiet(arrive_most, "")
	var actual: String = app.body_view.body_room
	if actual != start:
		return "start mismatch: requested %s resolved %s actual %s" % [requested, start, actual]
	_leg["requested"] = requested
	_leg["server"] = server_key(actual)
	if proof and not _quiet_reached:
		return "not built in time: the window was not quiet in %.0f s" % arrive_most
	var failure: String = await apply_states(leg, leg.get("states", []) as Array)
	var visits: Dictionary[String, int] = {start: 1}
	var step_s: float = leg_seconds(leg, "step_s", 1.0)
	var way: PackedStringArray = []
	if leg.has("to"):
		way = shortest_way(start, str(leg["to"]))
		if way.is_empty():
			print("TOUR %s leg=%s: no way from %s to %s" % [label, leg["name"], start, leg["to"]])
			await restore(leg)
			return "no way from %s to %s" % [start, leg["to"]]
	var steps: int = way.size() if leg.has("to") else int(leg.get("rooms", 20))
	var spans: Array[PackedInt64Array] = []
	var budget: FrameBudget = app.window.budget
	var began: int = Time.get_ticks_usec()
	for index: int in range(steps):
		var previous: String = app.body_view.body_room
		var selecting: int = Time.get_ticks_usec()
		budget.open(&"tour.route")
		var next: String = way[index] if leg.has("to") else next_room(previous, visits)
		var route_own: int = budget.close(&"tour.route")
		var selected: int = Time.get_ticks_usec() - selecting
		if next.is_empty() or next == previous:
			close_step(false)
			await restore(leg)
			return "no move from %s at step %d of %d" % [previous, index + 1, steps]
		close_step(true)
		var moving: int = Time.get_ticks_usec()
		budget.open(&"tour.move")
		var accepted: bool = go(next)
		var move_own: int = budget.close(&"tour.move")
		var moved: int = Time.get_ticks_usec() - moving
		if not accepted or app.body_view.body_room != next:
			var reason: String = "step %d from %s to %s accepted=%s actual=%s" % [index + 1, previous, next, accepted, app.body_view.body_room]
			await restore(leg)
			return reason
		visits[next] = int(visits.get(next, 0)) + 1
		var sending: int = Time.get_ticks_usec()
		budget.open(&"tour.output")
		var line: Array = ProtocolFrames.terminal_output("\n", "simulated-output")
		app.link.receive_package(str(line[0]), JSON.stringify(line[1]))
		var output_own: int = budget.close(&"tour.output")
		var sent: int = Time.get_ticks_usec() - sending
		_leg["steps"] = int(_leg["steps"]) + 1
		_step_at = Time.get_ticks_usec()
		_quiet_run = 0
		spans.append(PackedInt64Array([Engine.get_process_frames(), selected, moved, sent, route_own, move_own, output_own]))
		var due: int = began + int((index + 1) * step_s * 1000000.0)
		if index == steps - 1:
			await sample("walk")
		while Time.get_ticks_usec() < due:
			await sample("walk")
	if not spans.is_empty():
		_leg["walk_s"] = (Time.get_ticks_usec() - began) / 1000000.0
	_leg["rooms"] = visits.size()
	_leg["end"] = app.body_view.body_room
	_leg["end_server"] = server_key(app.body_view.body_room)
	_leg["settle_s"] = await until_quiet(leg_seconds(leg, "settle_s", 15.0), "settle")
	note_not_quiet(str(leg["name"]), "after_walk")
	if proof and steps > 0 and visits.size() < 2 and failure.is_empty():
		failure = "the walk never left the start room (%d steps asked)" % steps
	close_step(false)
	began = Time.get_ticks_usec()
	var stay_usec: int = ceili(leg_seconds(leg, "stay_s", 10.0) * 1000000.0)
	while Time.get_ticks_usec() - began < stay_usec:
		await sample("stay")
	_leg["stay_s"] = (Time.get_ticks_usec() - began) / 1000000.0
	if _rises != null and proof and failure.is_empty():
		_rises.reach_standing()
		print("PROOF_LEG %s leg=%s start=%s steps=%d rooms=%d kinds=%s reached_new=%d reached=%d/%d" % [label, leg["name"], start, steps, visits.size(),
			",".join(PackedStringArray(leg.get("kinds", []) as Array)).replace(" ", "_"), _rises.reached.size() - reached_before,
			_rises.reached.size(), _rises.held.size()])
	var restored: String = await restore(leg)
	if failure.is_empty():
		failure = restored
	var delays: DelayMeter = app.window.budget.delays
	for path: String in DelayMeter.PATHS:
		_leg[path] = delays.ms_of(path)
	_leg["send_late"] = delays.late
	_leg["heartbeat_gap_worst"] = delays.gap_worst_usec / 1000.0
	for index: int in range(spans.size()):
		var span: PackedInt64Array = spans[index]
		print("TOUR_STEP %s leg=%s step=%d frame=%d route_usec=%d move_usec=%d output_usec=%d route_own_usec=%d move_own_usec=%d output_own_usec=%d" % [
			label, _leg_name, index + 1, span[0], span[1], span[2], span[3], span[4], span[5], span[6]])
	print_leg(str(leg["name"]), actual, _leg)
	merge_total(_leg)
	return failure


func until_quiet(most: float, part: String) -> float:
	var began: int = Time.get_ticks_usec()
	var quiet: int = 0
	while quiet < QUIET_FRAMES and Time.get_ticks_usec() - began < int(most * 1000000.0):
		await sample(part)
		quiet = 0 if HeadlessWorld.busy(app) else quiet + 1
	_quiet_reached = quiet >= QUIET_FRAMES
	return (Time.get_ticks_usec() - began) / 1000000.0

func close_step(by_next: bool) -> void:
	if _step_at < 0:
		return
	if by_next:
		_leg["late"] = int(_leg["late"]) + 1
	(_leg["lat"] as Array).append((Time.get_ticks_usec() - _step_at) / 1000.0)
	_step_at = -1

func shortest_way(from: String, to: String) -> PackedStringArray:
	to = app.navigator.resolve_reference(route_reference(to))
	if to.is_empty():
		return PackedStringArray()
	var came: Dictionary[String, String] = {from: ""}
	var queue: Array[String] = [from]
	var head: int = 0
	while head < queue.size() and not came.has(to):
		var here: String = queue[head]
		head += 1
		for direction: String in DIRECTIONS:
			for target: String in app.catalogue.room_table.leads(here, direction):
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
		for target: String in app.catalogue.room_table.leads(here, direction):
			if target == here or MapPresentation.is_deathtrap(app.catalogue, target) or not here in way_targets(target):
				continue
			var count: int = int(visits.get(target, 0))
			if count < least:
				least = count
				best = target
	return best

func sample(part: String) -> void:
	await process_frame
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
		if last.get("mode", "") == "filling":
			_leg["stay_filling"] = int(_leg["stay_filling"]) + 1
		if float(_leg["stay_scale"]) > 0.0 and not is_equal_approx(float(_leg["stay_scale"]), get_root().scaling_3d_scale):
			_leg["stay_changes"] = int(_leg["stay_changes"]) + 1
		_leg["stay_scale"] = get_root().scaling_3d_scale
		(_leg["gpu"] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(get_root().get_viewport_rid()))
		(_leg["draws"] as Array).append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		(_leg["prims"] as Array).append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func merge_total(leg: Dictionary) -> void:
	for key: String in ["walk", "settle", "stay", "held", "send", "show", "gpu", "scale", "draws", "prims", "lat"]:
		(_total[key] as Array).append_array(leg[key])
	for key: String in ["late", "steps", "stay_filling", "over50", "over250", "kit_usec", "rooms", "stay_changes", "send_late"]:
		_total[key] = int(_total[key]) + int(leg[key])
	_total["kit_worst"] = maxi(int(_total["kit_worst"]), int(leg["kit_worst"]))
	_total["heartbeat_gap_worst"] = maxf(float(_total["heartbeat_gap_worst"]), float(leg["heartbeat_gap_worst"]))
	for key: String in ["walk_s", "stay_s", "arrive_s", "settle_s"]:
		_total[key] = float(_total[key]) + float(leg[key])
	var owners: Dictionary = _total["owners"]
	for owner: String in leg["owners"]:
		owners[owner] = float(owners.get(owner, 0.0)) + float(leg["owners"][owner])

func print_leg(name: String, start: String, s: Dictionary) -> void:
	if app.texture_stream.attached:
		print("GRAPHICS_BYTES %s leg=%s %s" % [label, name, JSON.stringify(app.texture_stream.memory.snapshot())])
	print("STANDINS %s leg=%s %s" % [label, name, " ".join(PackedStringArray(KitLoad.stood_in(15)))])
	var shared: FrameBudget = FrameBudget.shared()
	if shared != null:
		var owners_all: Array = shared.ran.keys()
		owners_all.sort_custom(func(a: StringName, b: StringName) -> bool: return shared.ran[a] > shared.ran[b])
		print("RAN %s leg=%s %s" % [label, name, " ".join(PackedStringArray(owners_all.slice(0, 30).map(
			func(owner: StringName) -> String: return "%s:%.0f" % [owner, shared.ran[owner] / 1000.0])))])
	var copied: Dictionary = GpuReadback.count()
	print("COPIES %s leg=%s copies=%d copy_reads=%d toned=%d canopies=%d meshes=%d appends=%d append_ms=%.0f triangles=%d triangles_ms=%.0f" % [
		label, name, int(copied["copies"]), int(copied["copy_reads"]), TerrainDressing._toned.size(), TerrainDressing._canopies.size(),
		int(copied["meshes"]), int(copied["appends"]), int(copied["append_usec"]) / 1000.0, int(copied["triangles"]),
		int(copied["triangles_usec"]) / 1000.0])
	var frames: Array = (s["walk"] as Array).duplicate()
	frames.append_array(s["settle"])
	frames.append_array(s["stay"])
	var proc: Dictionary = proc_numbers()
	var proc0: Dictionary = s["proc0"]
	var owners: Dictionary = s["owners"]
	var names: Array = owners.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return float(owners[a]) > float(owners[b]))
	var owner_words: PackedStringArray = []
	for owner: Variant in names.slice(0, 4):
		owner_words.append("%s:%.0f" % [owner, float(owners[owner])])
	var place: LandPlace = app.world_terrain.place
	var format: String = "TOUR %s leg=%s start=%s rooms=%d arrive_s=%.1f settle_s=%.1f steps=%d late_steps=%d step_median=%.0f step_worst=%.0f " \
		+ "walking_fps=%.1f stay_fps=%.1f median=%.1f p90=%.1f p99=%.1f worst=%.1f over50=%d over250=%d stay_median=%.1f gpu_ms=%.2f draws=%.0f prims=%.0f " \
		+ "kit_ms=%.0f kit_worst=%.0f pipelines=%d rss_mb=%.0f swap_mb=%.0f majflt=%d io_wait_s=%.1f main_cpu_s=%.1f worker_cpu_s=%.1f land_settled=%d " \
		+ "%s scale_median=%.2f scale_changes=%d stay_changes=%d %s owners=%s requested=%s local=%s server=%s walk_s=%.6f walk_frames=%d settle_frames=%d stay_s=%.6f stay_frames=%d stay_filling=%d end=%s end_server=%s"
	print(format % [
		label, name, start, int(s["rooms"]), float(s["arrive_s"]), float(s["settle_s"]), int(s["steps"]), int(s["late"]),
		pct(s["lat"], 0.5), pct(s["lat"], 1.0), fps(s["walk"], float(s["walk_s"])), fps(s["stay"], float(s["stay_s"])),
		pct(frames, 0.5), pct(frames, 0.9), pct(frames, 0.99), pct(frames, 1.0), int(s["over50"]), int(s["over250"]),
		pct(s["stay"], 0.5), pct(s["gpu"], 0.5), pct(s["draws"], 0.5), pct(s["prims"], 0.5), int(s["kit_usec"]) / 1000.0,
		int(s["kit_worst"]) / 1000.0, ProbeRoute.pipelines() - int(s["pipelines0"]), rss_mb(), swap_mb(),
		int(proc["majflt"]) - int(proc0["majflt"]), (io_total_usec() - int(s["io0"])) / 1000000.0,
		float(proc["main"]) - float(proc0["main"]), float(proc["workers"]) - float(proc0["workers"]),
		int(place.settled()) if place != null else -1, held_words(s["held"]), pct(s["scale"], 0.5),
		scale_changes() - int(s["changes0"]), int(s["stay_changes"]), delay_words(s),
		",".join(owner_words) if not owner_words.is_empty() else "-", s.get("requested", "-"), local_reference(start) if start != "-" else "-", s.get("server", "-"),
		s["walk_s"], (s["walk"] as Array).size(), (s["settle"] as Array).size(), s["stay_s"], (s["stay"] as Array).size(), s["stay_filling"],
		s.get("end", "-"), s.get("end_server", "-")])
	var detail: String = GraphicsSettings.live_land_detail() if place != null else "off"
	print("TOUR_LAND %s leg=%s detail=%s %s" % [label, name, detail, land_words(s["land0"])])
	var slow: String = delay_warning(s)
	if not slow.is_empty():
		print("TOUR_DELAY %s leg=%s %s" % [label, name, slow])

static func delay_words(s: Dictionary) -> String:
	var said: PackedStringArray = []
	for path: String in DelayMeter.PATHS:
		var values: Array = s[path]
		said.append("%s_n=%d %s_median=%.1f %s_p95=%.1f %s_worst=%.1f" % [path, values.size(), path, pct(values, 0.5), path,
			pct(values, 0.95), path, pct(values, 1.0)])
	return "%s send_late=%d heartbeat_gap_worst=%.1f" % [" ".join(said), int(s["send_late"]),
		float(s["heartbeat_gap_worst"])]

static func delay_warning(s: Dictionary) -> String:
	var over: PackedStringArray = []
	for path: String in DelayMeter.PATHS:
		if pct(s[path], 0.95) * 1000.0 > DelayMeter.LIMIT_USEC:
			over.append("%s p95 %.1f ms" % [DelayMeter.SAID[path], pct(s[path], 0.95)])
	if int(s["send_late"]) > 0:
		over.append("%d sends left a frame after their input" % int(s["send_late"]))
	return "" if over.is_empty() else "WARNING delay over 33 ms: " + "; ".join(over)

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

static func stat_fields(path: String) -> PackedStringArray:
	var text: String = read_text(path)
	var close: int = text.rfind(")")
	return text.substr(close + 2).split(" ", false) if close >= 0 else PackedStringArray()

func swap_mb() -> float:
	return float(TypedRead.int_of(ProcessMemory.read(), "swap_mb", -1))

static func io_total_usec() -> int:
	var text: String = read_text("/proc/pressure/io")
	var at: int = text.find("total=")
	return int(text.substr(at + 6).get_slice("\n", 0)) if at >= 0 else 0

static func read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var lines: PackedStringArray = []
	while not file.eof_reached():
		lines.append(file.get_line())
	return "\n".join(lines)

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
