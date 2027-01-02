# tier: fast
extends "res://tests/test_support.gd"

const Clutter = preload("res://src/runtime/world/cover_clutter.gd")
const StreamTurns = preload("res://src/runtime/core/stream_turns.gd")

class ColdLand extends Node:
	var surface := preload("res://src/shared/map/world_surface.gd").new()

class DeferredTrigger extends Node:
	var once: LayoutOnce = null

	func _process(_delta: float) -> void:
		if once != null:
			var target: LayoutOnce = once
			once = null
			target.request()

class Exhausted extends FrameBudget:
	var waiting: Array[StringName] = []

	func yield_scenery() -> bool:
		return true

	func take(owner: StringName, priority: int = -1, _whole: int = 0) -> int:
		if priority >= 0:
			waiting.append(owner)
		return 0

var failed: bool = false
var folder: String = "user://frame-budget-smoke-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await check_slice()
	check_top_owners()
	check_turns()
	check_whole_turn()
	check_overrun_turn()
	check_ground_cover_turns()
	check_adaptive_play()
	check_quiet_budget()
	check_surroundings_told()
	await check_late_turn()
	check_hold()
	await check_text_turn()
	await check_watched()
	await check_forced()
	await check_step_yields()
	await check_stretch()
	await check_long_frames()
	check_held()
	check_rotation()
	check_history()
	check_paced_threshold()
	await check_attribution()
	await check_pieces()
	await check_gradual_reload()
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("frame_budget_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func fresh() -> FrameBudget:
	var budget := FrameBudget.new()
	budget.log_path = folder.path_join("frames.jsonl")
	return budget

func pace_reason(budget: FrameBudget, readers: SessionReaders, now: int) -> String:
	var facts: ActionFacts = ActionFacts.gather(readers.vitals, readers.char_modes, readers.room_chars, readers.group, null)
	var fight: bool = facts.engaged() or facts.room_fight == ActionFacts.YES or facts.position == "fighting"
	budget.pacing.update(now, true, facts.enemy_here == ActionFacts.YES, fight, readers.surroundings_told(), budget.delays)
	return budget.pacing.reason

func check_surroundings_told() -> void:
	var budget: FrameBudget = fresh()
	var readers: SessionReaders = SessionReaders.build(ReactionRules.shipped())
	var now: int = 10000000
	readers.room_chars.receive(Protocol.ROOM_INFO, {"id": 1.0})
	check_eq(pace_reason(budget, readers, now), "unknown", "before MUME said anything of the player or the room")
	readers.vitals.receive(Protocol.CHAR_VITALS, {"position": "standing", "hp": 100.0, "maxhp": 100.0})
	check_eq(pace_reason(budget, readers, now), "unknown", "the player's state alone does not tell who is in the room")
	readers.room_chars.receive(Protocol.ROOM_CHARS_SET, [])
	check_eq(pace_reason(budget, readers, now), "clear", "an empty room before the first fight is quiet")
	var facts: ActionFacts = ActionFacts.gather(readers.vitals, readers.char_modes, readers.room_chars, readers.group, null)
	check(facts.fighting == ActionFacts.UNSAID and facts.enemy_here == ActionFacts.UNSAID and facts.room_fight == ActionFacts.UNSAID,
		"what nobody said stays unsaid for the action rules")
	readers.room_chars.receive(Protocol.ROOM_INFO, {"id": 2.0})
	check_eq(pace_reason(budget, readers, now), "unknown", "a new room is not known by the people of the old one")
	readers.room_chars.receive(Protocol.ROOM_CHARS_SET, [{"id": 7.0, "name": "a friendly hobbit", "type": "npc"}])
	check_eq(pace_reason(budget, readers, now), "clear", "somebody who does not fight leaves it quiet")
	readers.room_chars.receive(Protocol.ROOM_CHARS_ADD, {"id": 50.0, "name": "*Grishnakh*", "type": "enemy"})
	check_eq(pace_reason(budget, readers, now), "enemy", "an enemy who comes ends the quiet")
	readers.room_chars.receive(Protocol.ROOM_CHARS_SET, [])
	now += 3000000
	check_eq(pace_reason(budget, readers, now), "clear", "and it returns once he is gone")
	readers.vitals.receive(Protocol.CHAR_VITALS, {"position": "fighting"})
	check_eq(pace_reason(budget, readers, now), "combat", "a fight ends it")
	readers.vitals.receive(Protocol.CHAR_VITALS, {"position": "standing"})
	now += 3000000
	readers.room_chars.on_link_state("disconnected")
	check_eq(pace_reason(budget, readers, now), "unknown", "a lost connection makes the room unknown again")
	readers.room_chars.receive(Protocol.ROOM_INFO, {"id": 2.0})
	readers.room_chars.receive(Protocol.ROOM_CHARS_SET, [])
	check_eq(pace_reason(budget, readers, now), "clear", "until its people are listed")
	var away: Dictionary[String, Callable] = {
		"leaving the game": func() -> void: readers.forget(SessionReaders.LEFT_GAME),
		"the void": func() -> void: readers.forget(SessionReaders.IN_VOID),
		"another character": func() -> void: readers.vitals.name_heard("Second"),
	}
	readers.vitals.name_heard("First")
	for how: String in away:
		away[how].call()
		readers.vitals.receive(Protocol.CHAR_VITALS, {"position": "standing", "hp": 100.0, "maxhp": 100.0})
		check_eq(pace_reason(budget, readers, now), "unknown", "after %s the vitals alone do not tell the room" % how)
		readers.room_chars.receive(Protocol.ROOM_INFO, {"id": 2.0})
		check_eq(pace_reason(budget, readers, now), "unknown", "after %s nor does the same room's name" % how)
		readers.room_chars.receive(Protocol.ROOM_CHARS_SET, [])
		check_eq(pace_reason(budget, readers, now), "clear", "after %s its list does" % how)
		readers.vitals.name_heard("First")
		readers.room_chars.receive(Protocol.ROOM_CHARS_SET, [])

func check_history() -> void:
	var environment := Environment.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = not GraphicsSettings.live_shadows()
	environment.ssr_enabled = not bool(GraphicsSettings.live_lighting()["ssr"])
	var scene: Dictionary = RenderSnapshot.scene_settings(environment, sun)
	check(scene["applied"]["shadows"] != scene["shadows"] and scene["applied"]["ssr"] != scene["lighting"]["ssr"],
		"actual scene settings are sampled independently of preferences")
	check(scene["model_textures"] == GraphicsSettings.live_model_textures() and scene["land_mesh"] == GraphicsSettings.live_land_mesh(),
		"history includes texture and terrain tiers in use")
	sun.free()
	var history := RenderHistory.new()
	history.begin("one")
	history.source = func() -> Dictionary: return {}
	var log_file: String = folder.path_join("frames.jsonl")
	var path: String = folder.path_join("frames.history.jsonl")
	history.sample(100, 900000, 850000, 760000, root, log_file, 710000)
	history.sample(250100, 250000, 180000, 45000, root, log_file, 30000)
	history.sample(100 + RenderHistory.PERIOD_US, 16000, -1, -1, root, log_file)
	IoQueue.settle(path)
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(record["frames"] == 1 and record["span_s"] == 10 and record["gpu_worst_ms"] == 45,
		"the initial frame sets the time and draw baseline without entering the interval")
	check(record["run"] == "one" and record["worst_frame_ms"] == 250 and record["frames_ge_100ms"] == 1
		and record["gpu_median_ms"] == 45 and record["unmeasured"] == 1, "interval keeps stalls and unmeasured frames separate")
	check(record["work_median_ms"] == 30 and record["draw_median_ms"] == 220, "draw wall time stays distinct from GPU time")
	check(record.has("window_px") and record.has("vsync_mode") and record.has("draw_calls")
		and record.has("pipelines_total") and record.has("fps_cap"), "history records presentation and workload")
	check_machine_memory(record)
	history.sample(100 + 2 * RenderHistory.PERIOD_US, 8000, 4000, 2000, root, log_file)
	IoQueue.settle(path)
	var rows: PackedStringArray = FileAccess.get_file_as_string(path).strip_edges().split("\n")
	var next: Dictionary = JSON.parse_string(rows[-1])
	check(rows.size() == 2 and next["worst_frame_ms"] == 8 and next["frames_ge_100ms"] == 0,
		"rolling intervals reset without losing the previous sample")
	history.begin("two")
	history.sample(0, 9000, 3000, 2000, root, log_file, 4000)
	history.sample(RenderHistory.PERIOD_US, 12000, 7000, -1, root, log_file)
	IoQueue.settle(path)
	rows = FileAccess.get_file_as_string(path).strip_edges().split("\n")
	var restarted: Dictionary = JSON.parse_string(rows[-1])
	check(rows.size() == 3 and restarted["run"] == "two" and not restarted.has("gpu_median_ms")
		and not restarted.has("draw_median_ms"),
		"restart keeps prior intervals and distinguishes an unavailable GPU timer")

func check_machine_memory(record: Dictionary) -> void:
	var available: int = TypedRead.int_of(record, "machine_available_mb", -2)
	var swapped: int = TypedRead.int_of(record, "machine_swap_used_mb", -2)
	if FileAccess.file_exists("/proc/meminfo"):
		check(available > 0 and available < 1 << 24 and swapped >= 0 and swapped < 1 << 24,
			"a window holds the machine's available memory and swap used in MB: %d, %d" % [available, swapped])
	else:
		check(available > 0 and swapped == -1, "no /proc/meminfo: the engine's free RAM, and the swap is unknown: %d, %d" % [available, swapped])
	var made: Dictionary = MachineMemory.megabytes("MemTotal: 8388608 kB\nMemAvailable: 2097152 kB\nSwapTotal: 4194304 kB\nSwapFree: 1048576 kB\n")
	check(made == {"machine_available_mb": 2048, "machine_swap_used_mb": 3072}, "MemAvailable and swap used from the text: %s" % str(made))
	check(MachineMemory.megabytes("") == {"machine_available_mb": -1, "machine_swap_used_mb": -1}, "-1 where it cannot be read")

func check_top_owners() -> void:
	var budget: FrameBudget = fresh()
	for at: int in 20:
		budget.note(StringName("owner %d" % at), ((at * 7) % 20) * 1000)
	budget.spent(&"spent", 18500)
	var names: Array = budget.top_owners({"draw": 17500, "other": 0}).map(func(row: Array) -> String: return str(row[0]))
	check(names == ["owner 17", "spent", "owner 14", "draw", "owner 11", "owner 8"], "the costliest owners of a frame, costliest first: %s" % [names])
	check(fresh().top_owners({}).is_empty(), "a frame nobody claimed has no owners")

func check_turns() -> void:
	var turns := StreamTurns.new()
	var queues: Array[StringName] = [&"kit.swap", &"distant", &"fill", &"land.ring0", &"fill.warm"]
	var priorities: Array[int] = [1, 3, 0, 1, 4]
	var grants: Dictionary[StringName, int] = {}
	var first: Array[StringName] = []
	for frame: int in 60:
		turns.advance(frame)
		var left: int = 1000
		for i: int in queues.size():
			var owner: StringName = queues[i]
			var got: int = turns.offer(owner, priorities[i], left)
			if got > 0:
				grants[owner] = TypedRead.int_of(grants, owner) + 1
				first.append(owner)
				left -= got
		check(left == 0, "a ready queue uses each available turn without double spending")
	check(first.size() == 60 and first[1] == &"fill", "the body beats distant work on a simultaneous miss")
	for owner: StringName in queues:
		check(TypedRead.int_of(grants, owner) >= 5, "continuous demand gets turns for %s" % owner)
	turns.advance(61)
	turns.measure(&"tile", 20000)
	turns.offer(&"tile", 1, 0)
	turns.advance(62)
	check(turns.offer(&"early", 0, 4000) == 1000, "even an expensive queue reserves at most three milliseconds")
	check(turns.offer(&"tile", 1, 0) == 0, "a reservation cannot bypass a zero play allowance")
	turns.advance(63)
	check(turns.offer(&"tile", 1, 2300) == 2300 and turns.offer(&"late", 2, 1900) == 1900, "unused time returns immediately")
	turns.offer(&"obsolete", 1, 0)
	turns.advance(64)
	turns.advance(65)
	check(turns.offer(&"early", 0, 12000) == 12000, "a vanished queue cannot hold subsequent frames")
	turns.sample(3100, 2000)
	turns.sample(400, 2000)
	var report: Dictionary = turns.take_stats()
	check(report.wait_frames > 0 and report.stream_over_us == 1100, "report wait and peak overrun independently")
	check(turns.take_stats().wait_frames == 0 and turns.take_stats().stream_over_us == 0, "reset scheduling peaks after sampling")

func check_whole_turn() -> void:
	var turns := StreamTurns.new()
	turns.advance(0)
	check(turns.offer(&"far", 2, 20, 0, 700) == 20, "a scrap of time is used")
	turns.advance(1)
	check(turns.due() and turns.offer(&"far", 2, 0, 2000, 700) == 2000, "and a scrap smaller than the slice asked for keeps the turn owed")
	turns.advance(2)
	check(not turns.due(), "a turn taken is no longer owed")
	check(turns.offer(&"far", 2, 700, 0, 700) == 700, "a whole slice is used")
	turns.advance(3)
	check(not turns.due(), "and serves the queue")

func check_overrun_turn() -> void:
	var turns := StreamTurns.new()
	turns.advance(0)
	turns.offer(&"near", 1, 0)
	turns.advance(1)
	check(turns.offer(&"batch", 1, 8000) == 7000, "ordinary turns share the allowance")
	check(turns.offer(&"near", 1, 0) == 0, "an earlier overrun can exhaust the allowance")
	turns.advance(2)
	check(turns.offer(&"batch", 1, 8000) == 0 and turns.offer(&"ahead", -1, 8000) == 0, "a missed turn goes before another batch or speculative work")
	check(turns.offer(&"body", MapWindow.PRIORITY_BODY_ROOM, 8000) == 7000, "body work keeps its normal priority")
	check(turns.offer(&"near", 1, 2200) == 2200 and turns.offer(&"ahead", -1, 1800) == 1800, "the owner sees only real headroom and releases unused time")
	turns.advance(3)
	check(turns.offer(&"batch", 1, 0) == 0, "zero headroom admits no work")
	turns.advance(4)
	check(turns.offer(&"early", 1, 8000) == 0 and turns.offer(&"batch", 1, 0) == 0, "an elapsed deadline still wins on a protected turn")
	turns.advance(5)
	check(turns.offer(&"early", 1, 8000) == 8000, "a repeatedly blocked turn yields its place to another denied queue")
	check(turns.take_stats().wait_frames == 3, "rotating a blocked turn preserves the full wait measurement")

func check_ground_cover_turns() -> void:
	var window := MapWindow.new()
	window.catalogue = MapCatalogue.new()
	var land := ColdLand.new()
	window.add_child(land)
	window.surround.terrain = land
	var denied := Exhausted.new()
	window.take_budget(denied)
	for layer: Node in window.get_children():
		if layer is Clutter:
			(layer as Clutter).process_frame_work()
	check(denied.waiting.is_empty(), "unloaded terrain reserves no ground cover work")
	land.surface.loaded = true
	land.surface.cover_cells.append(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for layer: Node in window.get_children():
		if layer is Clutter:
			(layer as Clutter).process_frame_work()
	check(denied.waiting.size() == 2 and denied.waiting[0] != denied.waiting[1], "grass and cover can each reserve a first turn even when gameplay used the whole allowance")
	denied.waiting.clear()
	window.details_shown = false
	for layer: Node in window.get_children():
		if layer is Clutter:
			(layer as Clutter).process_frame_work()
	check(denied.waiting.is_empty(), "hidden ground cover holds no turn")
	window.free()

func check_slice() -> void:
	var budget: FrameBudget = fresh()
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	var slice: int = budget.take(&"fill", 1)
	check(slice == FrameBudget.SLICE_CAP_USEC, "with no frame measured the slice is the cap (%d)" % slice)
	budget.spent(&"fill", 4000)
	check(budget.take(&"roofs", 2) == slice - 4000, "one sum: the next owner gets what the first left")
	budget.spent(&"roofs", slice)
	check(budget.take(&"distant", 3) == 0, "past the slice the next gets 0, not less")
	var report: Dictionary = budget.report()
	check(report.size() == 2 and int(report[&"fill"]) == 4000 and int(report[&"roofs"]) == slice,
		"report() gives the frame's owners and what each spent (%s)" % str(report))
	await process_frame
	budget.spent(&"body_room", 2500, true)
	budget.begin_frame(FrameBudget.Mode.STEP)
	check(budget.take(&"distant", 3) == budget.cap() - 2500 and int(budget.report()[&"body_room"]) == 2500,
		"work charged before begin_frame() counts in its frame and against its slice")
	var paced: FrameBudget = fresh()
	paced.target_held_usec = 12000
	var slices: Array[int] = []
	for base_ms: int in [0, 4, 8, 11, 30]:
		for frame: int in range(96):
			paced.note_base(base_ms * 1000 + 5000, 5000)
		slices.append(paced.stream_slice())
	var falls: bool = true
	for index: int in range(1, slices.size()):
		falls = falls and slices[index] <= slices[index - 1]
	check(falls and slices[0] == 12000 and absi(slices[2] - 4000) <= 300 and slices[3] == FrameBudget.SLICE_FLOOR_USEC
		and slices[4] == FrameBudget.SLICE_FLOOR_USEC,
		"the slice is the target held time less the base held time, between the floor and the cap, the streaming taken off (%s)" % str(slices))
	paced.target_held_usec = 60000
	check(paced.stream_slice() <= FrameBudget.SLICE_CAP_USEC, "never over the cap")
	var measured: FrameBudget = fresh()
	measured.target_held_usec = 15000
	for frame: int in range(96):
		measured.close_frame(20000, 20000)
	await process_frame
	measured.begin_frame(FrameBudget.Mode.FILLING)
	check(measured.take(&"fill", 1) == FrameBudget.SLICE_FLOOR_USEC and measured.cap() == FrameBudget.SLICE_FLOOR_USEC,
		"frames held 20 ms by other work shrink the next frame's slice to the floor (%d)" % measured.take(&"fill", 1))
	await process_frame
	measured.begin_frame(FrameBudget.Mode.FILLING, true)
	check(measured.cap() == FrameBudget.SLICE_CAP_USEC, "standing still the slice rises to the cap (ADR 0325) (%d)" % measured.cap())
	await process_frame
	measured.begin_frame(FrameBudget.Mode.STEP, false)
	check(measured.cap() == FrameBudget.SLICE_FLOOR_USEC, "walking again the slice is the paced one (%d)" % measured.cap())

func check_quiet_budget() -> void:
	var previous: int = Engine.max_fps
	Engine.max_fps = 30
	var budget := fresh()
	budget.target_held_usec = 12000
	budget.base_held_usec = 5000
	for tick: int in 40:
		budget.pacing.update(100000 * tick, true, false, false, true, budget.delays)
	budget.begin_frame(FrameBudget.Mode.REST, true)
	check(budget.cap() == 15000, "a quiet stationary 30 fps view can use spare time beyond the preset")
	budget.begin_frame(FrameBudget.Mode.STEP, false)
	check(budget.cap() == 8000, "walking caps quiet work at eight milliseconds")
	for fps: int in [30, 60, 0]:
		Engine.max_fps = fps
		budget.begin_frame(FrameBudget.Mode.REST, true, true)
		check(budget.frame_target() == 33333 and budget.cap() == 26333 and Engine.max_fps == fps,
			"while the scene is missing something a frame lasts 33 ms and all it has left goes to the scene, the cap %d untouched (%d)" % [fps, budget.cap()])
	Engine.max_fps = 20
	budget.begin_frame(FrameBudget.Mode.REST, true, true)
	check(budget.frame_target() == 50000, "a lower frame rate the player chose stays")
	Engine.max_fps = 30
	budget.begin_frame(FrameBudget.Mode.STEP, false, true)
	check(budget.cap() == 8000, "walking keeps its eight milliseconds while the scene fills")
	budget.base_held_usec = 26000
	budget.begin_frame(FrameBudget.Mode.REST, true, true)
	check(budget.cap() == 5333, "measured base work and the margin reduce what is left")
	check(budget.pacing.remaining(budget.cap(), budget.frame_target(), 32000, 2400000) == 0, "an expired quiet frame has nothing left")
	Engine.max_fps = 0
	budget.begin_frame(FrameBudget.Mode.REST, true)
	check(budget.frame_target() == 33333, "a frame that misses its own target anyway aims at 30 a second")
	Engine.max_fps = 30
	budget.base_held_usec = 5000
	Engine.max_fps = 60
	budget.begin_frame(FrameBudget.Mode.REST, true)
	check(budget.cap() == 9666, "a 60 fps target leaves less spare time")
	budget.base_held_usec = 14700
	budget.begin_frame(FrameBudget.Mode.REST, true)
	check(budget.frame_target() == 16666, "a frame that meets its target keeps it, however little it has to spare")
	budget.base_held_usec = 5000
	Engine.max_fps = 0
	budget.begin_frame(FrameBudget.Mode.REST, true)
	check(budget.cap() == 5000 and budget.frame_target() == 12000, "with nothing missing uncapped play uses the preset target")
	Engine.max_fps = 30
	budget.pacing.update(4100000, true, true, false, true, budget.delays)
	budget.begin_frame(FrameBudget.Mode.REST, true, true)
	check(not budget.filling and budget.cap() == 1000 and budget.frame_target() == 12000, "danger stops the filling at once")
	Engine.max_fps = previous

func late_turns(budget: FrameBudget, fight: bool) -> int:
	var served: int = 0
	for frame: int in 8:
		await process_frame
		budget.pacing.update(Time.get_ticks_usec(), true, false, fight, true, budget.delays)
		budget.begin_frame(FrameBudget.Mode.REST, true, true)
		OS.delay_msec(45)
		served += int(budget.take(&"side_draw.near", 1) > 0)
	return served

func check_late_turn() -> void:
	var previous: int = Engine.max_fps
	Engine.max_fps = 0
	var budget := fresh()
	budget.target_held_usec = 12000
	for tick: int in range(40, 0, -1):
		budget.pacing.update(Time.get_ticks_usec() - 100000 * tick, true, false, false, true, budget.delays)
	check(await late_turns(budget, false) >= 3, "a queue that asks after the deadline of every frame is still served in quiet play")
	check(await late_turns(budget, true) == 0, "a fight serves nothing after its deadline")
	Engine.max_fps = previous

func check_hold() -> void:
	var budget := fresh()
	budget.target_held_usec = 12000
	budget.base_held_usec = 10000
	budget.begin_frame(FrameBudget.Mode.HOLD)
	check(budget.cap() == FrameBudget.FILL_MOST_USEC - 10000,
		"with the view held the stream may fill the frame up to FILL_MOST_USEC less its base (%d)" % budget.cap())
	budget.base_held_usec = 60000
	budget.begin_frame(FrameBudget.Mode.HOLD)
	check(budget.cap() == FrameBudget.SLICE_FLOOR_USEC, "a held frame already past FILL_MOST_USEC streams at the floor (%d)" % budget.cap())
	budget.base_held_usec = 10000
	for tick: int in 24:
		budget.pacing.update(100000 * tick, true, false, false, true, budget.delays)
	budget.begin_frame(FrameBudget.Mode.HOLD)
	check(budget.cap() == FrameBudget.FILL_MOST_USEC - 10000 and budget.frame_target() >= FrameBudget.FILL_MOST_USEC,
		"online and clear, a held view fills the same (%d, target %d)" % [budget.cap(), budget.frame_target()])
	budget.pacing.update(2500000, true, false, true, true, budget.delays)
	budget.begin_frame(FrameBudget.Mode.HOLD)
	check(budget.cap() == budget.paced_slice() and budget.cap() <= FrameBudget.PlayPacing.FIGHT_USEC,
		"a fight keeps its small allowance while the view is held (%d)" % budget.cap())
	budget.begin_frame(FrameBudget.Mode.REST)
	check(budget.cap() == budget.paced_slice(), "the view shown again, the paced slice is back")
	var previous: int = Engine.max_fps
	Engine.max_fps = 120
	for tick: int in 24:
		budget.pacing.update(5000000 + 100000 * tick, true, false, false, true, budget.delays)
	budget.base_held_usec = 3000
	for walking: FrameBudget.Mode in [FrameBudget.Mode.STEP, FrameBudget.Mode.REST, FrameBudget.Mode.FILLING]:
		budget.begin_frame(walking)
		check(budget.frame_target() == 1000000 / 120,
			"at 120 fps a frame not held keeps the frame's period as its target (%d)" % budget.frame_target())
	budget.begin_frame(FrameBudget.Mode.HOLD)
	check(budget.frame_target() == 3000 + FrameBudget.FILL_MOST_USEC - 3000, "only the hold raises it (%d)" % budget.frame_target())
	Engine.max_fps = previous

func check_adaptive_play() -> void:
	var budget := fresh()
	budget.target_held_usec = 15000
	budget.still = true
	budget.base_held_usec = 5000
	var pace := budget.pacing
	var traffic: DelayMeter = budget.delays
	var now: int = 0
	for tick: int in 15:
		now += 100000
		pace.update(now, true, false, false, true, traffic)
	var previous: int = Engine.max_fps
	Engine.max_fps = 30
	var quiet: int = budget.stream_slice()
	budget.still = false
	check(quiet == 15000 and budget.stream_slice() < quiet, "a quiet stationary frame can spend the measured spare time")
	Engine.max_fps = previous
	budget.still = true
	pace.update(now, true, false, true, true, traffic)
	var fighting: int = budget.stream_slice()
	pace.update(now, true, true, true, true, traffic)
	var enemy: int = budget.stream_slice()
	check(enemy > 0 and enemy < fighting and fighting < quiet, "an enemy and a mob fight both override the still allowance immediately")
	now += 100000
	pace.update(now, true, false, false, true, traffic)
	check(budget.stream_slice() == enemy, "a missing combat update does not lift the restriction")
	now += 2000000
	pace.update(now, true, false, false, true, traffic)
	check(budget.stream_slice() > enemy and budget.stream_slice() < quiet, "recovery ramps up even after a long pause")
	for tick: int in 15:
		now += 100000
		pace.update(now, true, false, false, false, traffic)
	check(budget.stream_slice() <= FrameBudget.SLICE_FLOOR_USEC, "unknown occupants cannot claim a quiet room")
	traffic.input(now, 1)
	pace.update(now, true, false, false, true, traffic)
	check(pace.reason == "traffic" and budget.stream_slice() <= fighting, "typing restricts even an otherwise quiet room")
	now += 1000000
	traffic.received_text(12, now)
	pace.update(now, true, false, false, true, traffic)
	check(pace.reason == "traffic", "incoming text protects the next draw")
	now += 1000000
	traffic.drained(now)
	for packet: int in 16:
		traffic.delivering(true)
		traffic.delivering(false)
	pace.update(now, true, false, false, true, traffic)
	check(pace.reason == "traffic", "a burst without text also reduces scenery time")
	traffic.waits()
	pace.update(now, true, true, true, true, traffic)
	check(budget.stream_slice() == 0, "queued network output takes priority even over combat scenery")
	traffic.drained(now + 16000)
	pace.update(now + 16000, true, true, true, true, traffic)
	check(budget.stream_slice() > 0 and budget.stream_slice() <= enemy, "after draining, resume in combat at the slower pace")
	check(pace.remaining(enemy, 15000, 3000, now + 19000) == 0, "late jobs cannot restart an expired combat allowance")
	check(pace.remaining(4000, 15000, 15000, now + 16000) == 0, "a frame spent on link and text has no time left for streaming")
	pace.update(now + 32000, false, false, false, false, traffic)
	check(budget.stream_slice() == FrameBudget.SLICE_CAP_USEC, "offline scene tools keep their existing allowance")

func check_text_turn() -> void:
	var budget := fresh()
	var console := ConsolePanel.new()
	root.add_child(console)
	await process_frame
	var order: Array[String] = []
	budget.play_turn = func(active: FrameBudget) -> void:
		console.flush_render()
		if console.transcript.get_parsed_text().contains("incoming"):
			order.append("text")
		active.pacing.update(1000, true, false, false, true, active.delays)
	console.write("incoming\n")
	check(budget.take(&"kit.swap") == 0, "model work cannot run ahead of the session turn")
	budget.begin_frame(FrameBudget.Mode.REST, true)
	budget.begin_frame(FrameBudget.Mode.REST, true)
	check(order == ["text"], "the transcript is ready before streaming and the session turn runs only once")
	budget.spent(&"fill", budget.cap())
	check(budget.yield_scenery(), "an exhausted online allowance defers optional jobs")
	console.queue_free()
	await process_frame

func check_forced() -> void:
	var budget: FrameBudget = fresh()
	await process_frame
	budget.begin_frame(FrameBudget.Mode.STEP)
	budget.spent(&"body_room", FrameBudget.SLICE_CAP_USEC + 1000, true)
	check(budget.take(&"fill", 1) == 0, "forced work uses up the slice")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.STEP)
	check(not bool(budget.last_frame["over"]), "a frame over its cap by forced work only is not over")
	check(int(budget.last_frame["owners_usec"]) == FrameBudget.SLICE_CAP_USEC + 1000 and budget.last_frame["mode"] == "step",
		"the frame closed keeps its owners' sum and its mode (%s)" % str(budget.last_frame))
	budget.spent(&"fill", FrameBudget.SLICE_CAP_USEC + 1000)
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	check(bool(budget.last_frame["over"]), "budgeted work past the cap makes the frame over")

func check_step_yields() -> void:
	var offline: FrameBudget = fresh()
	await process_frame
	offline.begin_frame(FrameBudget.Mode.REST)
	check(not offline.yield_scenery(), "offline, a frame without a step leaves scenery its time")
	offline.begin_frame(FrameBudget.Mode.STEP)
	check(offline.yield_scenery(), "a step frame has scenery wait, offline too")
	var budget: FrameBudget = fresh()
	for tick: int in 40:
		budget.pacing.update(100000 * tick, true, false, false, true, budget.delays)
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	budget.spent(&"fill", budget.cap())
	check(budget.take(&"far", 2) == 0, "a full frame queues the owner")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.STEP)
	budget.spent(&"body_room", budget.cap(), true)
	check(budget.yield_scenery() and budget.take(&"far", 2) == 0, "the owner whose turn it is gets no least time in a step frame")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	budget.spent(&"fill", budget.cap())
	check(budget.take(&"far", 2) == FrameBudget.PlayPacing.LEAST_TURN_USEC, "and gets it in the frame after, its place in the queue kept")

func check_stretch() -> void:
	var caps: Array[int] = []
	for named: int in range(3):
		var window := MapWindow.new()
		var budget: FrameBudget = fresh()
		window.budget = budget
		budget.share()
		await process_frame
		budget.begin_frame(FrameBudget.Mode.REST)
		var left: int = budget.take(&"fill", 1)
		var at: int = window.lap()
		if named >= 1:
			FrameBudget.begin(&"dress.lay")
		if named == 2:
			FrameBudget.begin(&"dress.lay.mesh")
		OS.delay_usec(FrameBudget.SLICE_CAP_USEC + 1000)
		if named == 2:
			FrameBudget.end(&"dress.lay.mesh")
		if named >= 1:
			FrameBudget.end(&"dress.lay")
		window.charge_split(&"fill", at, left)
		caps.append(budget.take(&"roofs", 2))
		var report: Dictionary = budget.report()
		if named >= 1:
			var noted: Dictionary = budget.noted()
			var scoped: int = int(noted.get(&"dress.lay", 0)) + int(noted.get(&"dress.lay.mesh", 0))
			check(scoped >= FrameBudget.SLICE_CAP_USEC and int(report.get(&"fill", 0)) < 2000,
				"a scope's time stays its owner's, not the stretch's (noted %s, spent %s)" % [str(noted), str(report)])
		budget.unshare()
		window.free()
		await process_frame
		budget.begin_frame(FrameBudget.Mode.REST)
		check(not bool(budget.last_frame["over"]), "a stretch past what take() gave is forced, not over (%s)" % str(budget.last_frame))
	check(caps == [0, 0, 0], "what the window charged past the slice leaves nothing of it, named or not, nested or not (%s)" % str(caps))

func check_held() -> void:
	check(FrameBudget.held_usec(-1, 0, 5000000) == -1, "a frame whose work was not measured has no held time")
	check(FrameBudget.held_usec(12000, -1, -1) == 12000, "without the thread's clock, the work alone")
	check(FrameBudget.held_usec(12000, 1000000, 7000000) == 18000, "the work and what the thread ran of the drawing")
	check(FrameBudget.held_usec(12000, 7000000, 1000000) == 12000, "a clock that went back adds nothing")
	var values: PackedInt64Array = [5000, 10000, 20000, 40000, 150000]
	var minute: Dictionary = HeldMeter.summary(values, 2, 60000000)
	var over: Dictionary = minute["held_over_ms"]
	check(float(minute["held_median_ms"]) == 20.0 and float(minute["held_worst_ms"]) == 150.0
		and int(over["15"]) == 3 and int(over["33"]) == 2 and int(over["100"]) == 1 and int(minute["frames"]) == 5
		and int(minute["unmeasured"]) == 2, "the minute gives the median, the worst and the frames past 15, 33, 100 ms: %s" % [minute])
	check(not minute.has("gpu_median_ms"), "no GPU figures where no GPU time was measured (headless)")
	var gpu_values: PackedInt64Array = [8000, 9000, 30000]
	var with_gpu: Dictionary = HeldMeter.summary(values, 0, 60000000, gpu_values)
	check(float(with_gpu["gpu_median_ms"]) == 9.0 and float(with_gpu["gpu_worst_ms"]) == 30.0,
		"PERF.53: the minute gives the GPU's median and worst beside the held time: %s" % [with_gpu])
	var meter := HeldMeter.new()
	meter.add(20000, 1000, 7000)
	meter.add(-1, 2000)
	check(not meter.due(1000 + HeldMeter.MINUTE_USEC - 1) and meter.due(1000 + HeldMeter.MINUTE_USEC),
		"a minute is due once a minute has passed since its first frame")
	var taken: Dictionary = meter.take(1000 + HeldMeter.MINUTE_USEC)
	check(int(taken["frames"]) == 1 and int(taken["unmeasured"]) == 1 and float(taken["gpu_worst_ms"]) == 7.0
		and int(meter.take(1000 + HeldMeter.MINUTE_USEC)["frames"]) == 0, "the minute taken (its GPU time too), the next begins empty")
	var drawn: FrameBudget = fresh()
	drawn.log_path = folder.path_join("held.jsonl")
	drawn.close_frame(24000, 14000, PackedInt64Array([12000000, 0]), 0)
	drawn.flush()
	var lines: PackedStringArray = read_lines(drawn.log_path)
	var record: Variant = JSON.parse_string(lines[0]) if lines.size() == 1 else null
	check(record is Dictionary and float((record as Dictionary).get("held_ms", 0.0)) == 26.0,
		"a frame held past 25 ms is written with its held time (%s)" % [lines])
	check(int(drawn.last_frame["held_usec"]) == 26000, "and last_frame keeps it for the tour")
	check(MainThreadWaits.AFTER_USEC <= 15000, "the waits are read from the 15 ms budget on")
	var wchan: String = "/proc/thread-self/wchan"
	if FileAccess.file_exists(wchan):
		var began: int = Time.get_ticks_usec()
		for index: int in range(200):
			var file := FileAccess.open(wchan, FileAccess.READ)
			if file != null:
				file.get_line()
		var each: float = (Time.get_ticks_usec() - began) / 200.0
		print("frame_budget_smoke: one wchan read takes %.1f usec (the watcher thread's, every %d ms of a held frame)" % [each, roundi(MainThreadWaits.PERIOD_USEC / 1000.0)])
		if each > 200.0:
			push_warning("a wchan read took %.1f usec" % each)

func check_long_frames() -> void:
	var budget: FrameBudget = fresh()
	budget.log_path = folder.path_join("long.jsonl")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.FILLING)
	budget.spent(&"fill", 7000)
	budget.spent(&"distant", 3000)
	OS.delay_usec(30000)
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	check(int(budget.last_frame["frame_usec"]) >= 30000, "the frame's time is measured (%d usec)" % int(budget.last_frame["frame_usec"]))
	budget.flush()
	var lines: PackedStringArray = read_lines(budget.log_path)
	check(lines.size() == 1, "one line for the long frame (%d)" % lines.size())
	var short: FrameBudget = fresh()
	short.log_path = folder.path_join("short.jsonl")
	short.close_frame(10000)
	short.close_frame(20000, 12000)
	short.flush()
	check(not FileAccess.file_exists(short.log_path), "a 10 ms frame is not written, nor a 20 ms one of 12 ms work")
	var threaded: FrameBudget = fresh()
	threaded.log_path = folder.path_join("threaded.jsonl")
	threaded.watch(self)
	threaded.close_frame(60000, 50000)
	threaded.close_frame(70000, 60000)
	threaded.finish_writing()
	threaded.flush_in_background()
	check(threaded._lines.is_empty() and threaded._writer != null, "the periodic write leaves the main thread")
	threaded.finish_writing()
	var written: PackedStringArray = read_lines(threaded.log_path)
	check(written.size() == 3, "and its lines reach the file (%d)" % written.size())
	var first: Variant = JSON.parse_string(written[0]) if not written.is_empty() else null
	check(first is Dictionary and bool((first as Dictionary).get("header", false)) and (first as Dictionary).has("p_count"),
		"PERF.152: watching opens the log with a header naming the core kinds (%s)" % [written[0] if not written.is_empty() else ""])
	threaded.unwatch()
	if lines.size() != 1:
		return
	var line: Variant = JSON.parse_string(lines[0])
	check(line is Dictionary, "the line is JSON")
	if not line is Dictionary:
		return
	var record: Dictionary = line
	check(record.get("mode") == "filling" and float(record.get("frame_ms", 0.0)) >= 30.0,
		"the line gives the frame's mode and time (%s)" % lines[0])
	var owners: Dictionary = record.get("owners", {})
	check(int(owners.get("fill", 0)) == 7000 and int(owners.get("distant", 0)) == 3000,
		"the line gives each owner's microseconds")
	check(float(record.get("owners_ms", 0.0)) == 10.0 and float(record.get("cap_ms", 0.0)) == 12.0
		and not bool(record.get("over", true)) and str(record.get("time", "")).length() >= 19,
		"the line gives the owners' sum, the cap, whether it was over and the time")

func check_rotation() -> void:
	var budget: FrameBudget = fresh()
	budget.log_path = folder.path_join("rotate.jsonl")
	budget.log_limit_bytes = 10
	budget.close_frame(40000)
	budget.flush()
	check(FileAccess.file_exists(budget.log_path) and not FileAccess.file_exists(budget.older_path()),
		"the first line starts the log")
	budget.close_frame(40000)
	budget.flush()
	check(FileAccess.file_exists(budget.older_path()) and read_lines(budget.log_path).size() == 1
		and read_lines(budget.older_path()).size() == 1, "past its limit the log becomes %s and a new one begins" % budget.older_path().get_file())

func check_paced_threshold() -> void:
	var budget: FrameBudget = fresh()
	budget.log_path = folder.path_join("paced.jsonl")
	var was: int = Engine.max_fps
	Engine.max_fps = 30
	check(FrameBudget.long_frame_usec() == 1000000 / 30 + 8000, "at 30 fps a frame is long past 41 ms")
	budget.close_frame(33400, 9000)
	budget.close_frame(33400)
	budget.flush()
	check(not FileAccess.file_exists(budget.log_path), "a paced 33 ms frame is not written, its work measured or not")
	budget.close_frame(33400, 30000)
	budget.close_frame(45000, 9000)
	budget.flush()
	var lines: PackedStringArray = read_lines(budget.log_path)
	check(lines.size() == 2, "a 33 ms frame of 30 ms work is written, and a 45 ms one (%d lines)" % lines.size())
	if lines.size() == 2:
		var first: Variant = JSON.parse_string(lines[0])
		check(first is Dictionary and float((first as Dictionary).get("work_ms", 0.0)) == 30.0,
			"the line gives the frame's work (%s)" % lines[0])
	Engine.max_fps = 60
	check(FrameBudget.long_frame_usec() == 25000, "at 60 fps past 25 ms")
	Engine.max_fps = was

func check_attribution() -> void:
	print("Attribution")
	var budget: FrameBudget = fresh()
	budget.log_path = folder.path_join("named.jsonl")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.STEP)
	budget.open(&"step")
	OS.delay_usec(8000)
	budget.open(&"layout.commit")
	OS.delay_usec(40000)
	budget.close(&"layout.commit")
	budget.close(&"step")
	var noted: Dictionary = budget.noted()
	check(int(noted.get(&"layout.commit", 0)) >= 40000 and int(noted.get(&"layout.commit", 0)) < 60000,
		"a scope's time is noted to its owner (%d usec)" % int(noted.get(&"layout.commit", 0)))
	check(int(noted.get(&"step", 0)) >= 8000 and int(noted.get(&"step", 0)) < 25000,
		"the scope round it keeps its own time only, not the inner one's (%d usec)" % int(noted.get(&"step", 0)))
	check(budget.take(&"fill", 1) == FrameBudget.SLICE_CAP_USEC and budget.report().is_empty(), "noted work does not count against the slice")
	var spent_began: int = Time.get_ticks_usec()
	budget.open(&"body_room")
	OS.delay_usec(1000)
	var inner_began: int = Time.get_ticks_usec()
	budget.open(&"step.spaces")
	budget.open(&"step.bounds")
	var stalled: String = budget.stall_words()
	check(stalled.contains("scopes open: body_room ") and stalled.contains(" > 1 more > step.bounds "),
		"another thread is told the outermost and the innermost open scope and how many lie between: %s" % stalled)
	budget.close()
	check(budget.stall_words().contains(" > step.spaces "), "and the scope round it once the innermost closes")
	OS.delay_usec(FrameBudget.SLICE_CAP_USEC)
	budget.close()
	var inner: int = Time.get_ticks_usec() - inner_began
	budget.close_spent(true)
	var whole: int = Time.get_ticks_usec() - spent_began
	var own: int = int(budget.report().get(&"body_room", 0))
	check(own > 0 and own <= whole - inner + 500 and budget.take(&"fill", 1) == 0,
		"a spent scope's own time is its owner's (%d usec of %d, the inner scope %d) and its whole time uses up the cap" % [own, whole, inner])
	budget.open(&"a")
	budget.close(&"b")
	budget.open(&"left_open")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	var last: Dictionary = budget.last_frame
	check(not bool(last["over"]), "forced work in a spent scope does not make the frame over")
	check(int(last.get("unclosed", 0)) == 1 and int(last.get("mismatched", 0)) == 1,
		"a scope left open and a close of the wrong owner are counted (%s, %s)" % [last.get("unclosed"), last.get("mismatched")])
	var top: Array = last.get("top", [])
	check(not top.is_empty() and str(top[0][0]) == "layout.commit" and float(top[0][1]) >= 40.0,
		"the long frame's top owner is the layout's commit, in milliseconds: %s" % [top])
	check(FrameBudget.told(top).begins_with("layout.commit "), "and so it reads: %s" % FrameBudget.told(top))
	check(last.has("nodes") and last.has("memory") and (last.get("phases", {}) as Dictionary).has("other"),
		"the frame closed has the nodes and memory it gained or lost, and what no owner claimed (no marks: \"other\")")
	budget.flush()
	var lines: PackedStringArray = read_lines(budget.log_path)
	check(lines.size() == 1, "one line for the long frame (%d)" % lines.size())
	if lines.size() == 1:
		var record: Dictionary = JSON.parse_string(lines[0])
		check(int((record.get("noted", {}) as Dictionary).get("layout.commit", 0)) >= 40000 and record.has("phases_ms")
			and record.has("nodes") and record.has("mem_mb") and (record.get("top", []) as Array).size() >= 2
			and str(record["top"][0][0]) == "layout.commit",
			"the line has noted, phases_ms, nodes, mem_mb and top, the cause first: %s" % lines[0])
		if FileAccess.file_exists(FrameBudget.SCHEDSTAT):
			check(record.has("ran_ms") and record.has("blocked_ms") and float(record["blocked_ms"]) >= 40.0,
				"and the main thread's clock: it slept through the delay (ran %s ms, blocked %s ms)" % [record.get("ran_ms"), record.get("blocked_ms")])
	var phased: FrameBudget = fresh()
	phased.log_path = ""
	await process_frame
	phased.begin_frame(FrameBudget.Mode.REST)
	OS.delay_usec(3000)
	phased.mark_nodes_begin()
	phased.open(&"window")
	OS.delay_usec(5000)
	phased.close()
	OS.delay_usec(2000)
	phased.mark_nodes_end()
	OS.delay_usec(4000)
	var phases: Dictionary = phased.phases(Time.get_ticks_usec() - phased._frame_started, -1)
	check(int(phases.get("before", 0)) >= 3000 and int(phases.get("nodes", 0)) >= 7000 and int(phases.get("after", 0)) >= 4000,
		"the marks split the frame into before, nodes and after: %s" % [phases])
	check(int(phases.get("nodes.other", 0)) >= 2000 and int(phases.get("nodes.other", 0)) < int(phases.get("nodes", 0)) - 4000,
		"what no scope claimed of the nodes' time is nodes.other (%d of %d usec)" % [int(phases.get("nodes.other", 0)), int(phases.get("nodes", 0))])
	FrameBudget.begin(&"nobody")
	FrameBudget.end()
	check(FrameBudget.shared() == null, "no budget is shared until one says so")
	var shared: FrameBudget = fresh()
	shared.log_path = ""
	shared.share()
	await process_frame
	shared.begin_frame(FrameBudget.Mode.REST)
	FrameBudget.begin(&"save")
	OS.delay_usec(2000)
	FrameBudget.end(&"save")
	check(FrameBudget.shared() == shared and int(shared.noted().get(&"save", 0)) >= 2000, "begin() and end() note to the budget shared")
	var worker := Thread.new()
	worker.start(func() -> void:
		FrameBudget.begin(&"worker")
		FrameBudget.end())
	worker.wait_to_finish()
	check(not shared.noted().has(&"worker") and shared.stall_words().contains("scopes open: none"), "a worker's begin() and end() do nothing")
	var other: FrameBudget = fresh()
	other.share()
	check(FrameBudget.shared() == shared, "a second budget does not take the first one's place")
	other.unshare()
	check(FrameBudget.shared() == shared, "nor does its unshare() take it away")
	shared.unshare()
	check(FrameBudget.shared() == null, "unshare() ends it")
	var marked: FrameBudget = fresh()
	marked.log_path = ""
	marked.watch(self)
	var marks: Array[FrameMarks] = FrameMarks.pair(marked)
	for mark: FrameMarks in marks:
		root.add_child(mark)
	await process_frame
	OS.delay_usec(30000)
	await process_frame
	var marked_phases: Dictionary = marked.last_frame.get("phases", {})
	check(marks[0].process_priority < marks[1].process_priority and int(marked_phases.get("before", 0)) >= 30000
		and marked_phases.has("nodes") and marked_phases.has("after") and int(marked_phases.get("before.other", 0)) >= 30000,
		"FrameMarks' pair marks where the nodes' frame begins and ends: %s" % [marked_phases])
	check(str((marked.last_frame.get("top", [["", 0]]) as Array)[0][0]) == "before.other",
		"and a frame nobody claimed says in which phase its time went: %s" % [marked.last_frame.get("top", [])])
	marked.share()
	var deferred_layout := LayoutOnce.new(func() -> void: OS.delay_usec(30000), "smoke")
	var trigger := DeferredTrigger.new()
	root.add_child(trigger)
	await process_frame
	trigger.once = deferred_layout
	await process_frame
	var deferred_phases: Dictionary = marked.last_frame.get("phases", {})
	var deferred_noted: Dictionary = marked.last_frame.get("noted", {})
	var deferred_top: Array = marked.last_frame.get("top", [])
	check(int(deferred_noted.get(&"hud.layout", 0)) >= 30000
		and int(deferred_phases.get("after", 0)) >= 30000
		and int(deferred_phases.get("after.other", 0)) < int(deferred_phases.get("after", 0)) - 20000,
		"LayoutOnce attributes deferred work and reduces after.other: %s (%s)" % [deferred_phases, deferred_noted])
	check(not deferred_top.is_empty() and str(deferred_top[0][0]) == "hud.layout",
		"the deferred frame names hud.layout as its top owner: %s" % [deferred_top])
	trigger.queue_free()
	marked.unshare()
	if marked.main_waits.watching():
		OS.delay_usec(200000)
		await process_frame
		var waits: Dictionary = marked.last_frame.get("waits", {})
		var longest: Array = MainThreadWaits.longest(waits)
		check(not longest.is_empty() and str(longest[0]).contains("sleep") and int(longest[1]) >= 80000,
			"a long frame names what the main thread waited on: %s (%s)" % [waits, MainThreadWaits.words(str(longest[0])) if not longest.is_empty() else ""])
	for mark: FrameMarks in marks:
		mark.queue_free()
	marked.unwatch()
	check(not marked.main_waits.watching(), "unwatch() ends the waits' thread")

func check_pieces() -> void:
	print("Pieces")
	var plain: FrameBudget = fresh()
	plain.log_path = ""
	check(not plain.detail or OS.get_environment(FrameBudget.DETAIL_ENV) == "1", "the frame's detail is off unless asked")
	plain.detail = false
	await process_frame
	plain.begin_frame(FrameBudget.Mode.REST)
	plain.open(&"kit.load", "res://a.glb")
	OS.delay_usec(30000)
	plain.close(&"kit.load")
	await process_frame
	plain.begin_frame(FrameBudget.Mode.REST)
	check(not plain.last_frame.has("pieces") and not plain.last_frame.has("clocked") and not plain.last_frame.has("disk"),
		"off, a long frame keeps no pieces, clocks or disk: %s" % [plain.last_frame.keys()])
	var budget: FrameBudget = fresh()
	budget.detail = true
	budget.log_path = folder.path_join("pieces.jsonl")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	budget.open(&"kit.load", "res://a.glb")
	OS.delay_usec(30000)
	budget.close(&"kit.load")
	budget.open(&"kit.load", "res://b.glb")
	OS.delay_usec(5000)
	budget.close(&"kit.load")
	budget.open(&"room.ground", "123")
	OS.delay_usec(5000)
	budget.close(&"room.ground")
	budget.open(&"room.sides")
	OS.delay_usec(3000)
	budget.close(&"room.sides")
	budget.open(&"room.sides")
	OS.delay_usec(3000)
	budget.close(&"room.sides")
	await process_frame
	budget.begin_frame(FrameBudget.Mode.REST)
	var last: Dictionary = budget.last_frame
	var kit: Dictionary = (last.get("pieces", {}) as Dictionary).get("kit.load", {})
	check(int(kit.get("n", 0)) == 2 and str(kit.get("what", "")) == "res://a.glb" and int(kit.get("usec", 0)) >= 30000,
		"the owner's pieces are counted and the one that took the most is named: %s" % [kit])
	var ground: Dictionary = (last.get("pieces", {}) as Dictionary).get("room.ground", {})
	check(int(ground.get("n", 0)) == 1 and str(ground.get("what", "")) == "123", "a room's scope names its room: %s" % [ground])
	var clocked: PackedInt64Array = (last.get("clocked", {}) as Dictionary).get("kit.load", PackedInt64Array())
	check(clocked.size() == 4 and clocked[0] >= 35000, "the loads' scopes are clocked, their whole time: %s" % [clocked])
	if OS.get_name() == "Linux" and clocked.size() == 4:
		check(clocked[1] < clocked[0] / 2, "a load that slept ran little of its time (ran %d of %d usec)" % [clocked[1], clocked[0]])
		check(budget.disk_reads()[0] >= 0 and last.has("disk"), "the thread's disk reads are read: %s" % [last.get("disk")])
	check(not (last.get("clocked", {}) as Dictionary).has("room.ground"), "an owner not CLOCKED is not")
	check(not (last.get("pieces", {}) as Dictionary).has("room.sides"), "an owner with no named piece is left out")
	check(not FrameBudget.told([["room.sides", 6.0]], {"room.sides": {"n": 2, "what": "", "ms": 6.0}}).contains("unnamed"),
		"the words name no unnamed piece")
	budget.flush()
	var lines: PackedStringArray = read_lines(budget.log_path)
	check(lines.size() == 1, "one line for the frame of pieces (%d)" % lines.size())
	if lines.size() == 1:
		var record: Dictionary = JSON.parse_string(lines[0])
		var piece: Dictionary = (record.get("pieces", {}) as Dictionary).get("kit.load", {})
		var load_clock: Dictionary = (record.get("clocked", {}) as Dictionary).get("kit.load", {})
		check(str(piece.get("what", "")) == "res://a.glb" and int(piece.get("n", 0)) == 2,
			"the line carries the top owners' pieces: %s" % [record.get("pieces")])
		check(float(load_clock.get("ms", 0.0)) >= 35.0 and load_clock.has("ran_ms") and load_clock.has("blocked_ms")
			and load_clock.has("disk_mb"), "and the loads' clocks: %s" % [load_clock])
		var words: String = FrameBudget.told(record.get("top", []), record.get("pieces", {}))
		check(words.contains("kit.load ") and words.contains("(2, most res://a.glb "), "the printed words name the piece: %s" % words)
	var made: String = FrameBudget.detail_words({"pipelines": {"surface": 3}, "disk_mb": 1.5, "read_mb": 2.0,
		"clocked": {"kit.load": {"ran_ms": 250.0, "blocked_ms": 20.0, "disk_mb": 3.2}}})
	check(made.contains("kit.load ran 250 ms, blocked 20 ms, 3.2 MB from the disk") and made.contains("the disk 1.5 MB (2.0 MB read)")
		and made.contains("pipelines compiled 3 (surface 3)"), "the words for the clocks, the disk and the pipelines: %s" % made)

func check_watched() -> void:
	var budget: FrameBudget = fresh()
	budget.watch(self)
	await process_frame
	budget.spent(&"fill", 1500)
	await process_frame
	check(int(budget.last_frame.get("owners_usec", -1)) == 1500 and int(budget.last_frame.get("work_usec", 0)) == -1,
		"the frame is closed at the next process_frame, its work not measured headless (%s)" % str(budget.last_frame))
	budget.unwatch()
	check(not process_frame.is_connected(budget._on_process_frame), "unwatch() disconnects")

func field_room(x: int, y: int, terrain: String = "FIELD") -> Dictionary:
	var exits: Dictionary = {}
	for step: Array in [["north", 0, 1], ["south", 0, -1], ["east", 1, 0], ["west", -1, 0]]:
		var nx: int = x + int(step[1])
		var ny: int = y + int(step[2])
		if nx >= 0 and nx < 7 and ny >= 0 and ny < 7:
			exits[step[0]] = {"outgoing": ["%d_%d" % [nx, ny]], "door_name": "", "flags": ["EXIT"], "door_flags": [],
				"fields": {}, "attributes": {"dir": step[0]}}
	return {"room_id": "%d_%d" % [x, y], "server_id": "", "name": "Room %d %d" % [x, y], "attributes": {},
		"map_position_enu": [x, y, 0], "fields": {"terrain": [terrain], "description": ["Grass under the sky."],
		"sundeath": ["NO_SUNDEATH" if terrain == "INDOORS" else "SUNDEATH"]}, "exits": exits}

func check_gradual_reload() -> void:
	var map := MapCatalogue.new()
	for x: int in range(7):
		for y: int in range(7):
			map.index_room(field_room(x, y, "INDOORS" if y == 5 and (x == 4 or x == 5) else "FIELD"))
	var window := MapWindow.new()
	window.radius = 3
	root.add_child(window)
	var baked_overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, baked_overlay), "", "the made-up map's layout is baked")
	window.configure(map, baked_overlay, "3_3")
	window.build_all_pending()
	window.update_boundaries()
	var count: int = window.views.size()
	var old_ids: Dictionary[String, int] = {}
	for id: String in window.views:
		old_ids[id] = window.views[id].get_instance_id()
	var lids: int = window.roofing.roofs.size()
	var old_lids: Dictionary[int, bool] = {}
	for roof: MapRoof in window.roofing.roofs.values():
		old_lids[roof.get_instance_id()] = true
	check(count == 49 and lids > 0, "the field's window holds its 49 rooms and a lid (%d, %d)" % [count, lids])
	window.reload_visuals(false, true)
	check(window.views.size() == count, "the reload keeps every room shown (%d)" % window.views.size())
	check(window.views["3_3"].get_instance_id() == old_ids["3_3"] and window.pending[0] == "3_3",
		"the body's room leads the rebuild, its old view shown until the new one's shell is laid")
	check(window.pending.size() == count and window.pending[0] != window.pending[-1],
		"every room waits to be built again (%d)" % window.pending.size())
	var first: Vector3i = map.room_table.coordinate(window.pending[0]) - map.room_table.coordinate("3_3")
	var last: Vector3i = map.room_table.coordinate(window.pending[-1]) - map.room_table.coordinate("3_3")
	check(maxi(absi(first.x), absi(first.y)) <= maxi(absi(last.x), absi(last.y)), "nearest the body first")
	check(window.roofing.roofs.size() == lids, "the lids are kept meanwhile")
	var fewest: int = count
	var lids_fewest: int = lids
	for _frame: int in range(600):
		if window.drawn_whole() and window.stale_count() == 0 and window.roofing.stale_roofs.is_empty():
			break
		await process_frame
		var shown: int = 0
		for view: MapRoomView in window.views.values():
			if is_instance_valid(view) and view.visible:
				shown += 1
		fewest = mini(fewest, shown)
		lids_fewest = mini(lids_fewest, window.roofing.roofs.size())
	check(fewest == count, "no room went missing in any frame (fewest shown %d of %d)" % [fewest, count])
	check(lids_fewest == lids, "no lid went missing in any frame (fewest %d of %d)" % [lids_fewest, lids])
	var renewed: int = 0
	for id: String in window.views:
		if window.views[id].get_instance_id() != old_ids.get(id, 0):
			renewed += 1
	var lids_renewed: int = 0
	for roof: MapRoof in window.roofing.roofs.values():
		if not old_lids.has(roof.get_instance_id()):
			lids_renewed += 1
	check(window.pending.is_empty() and window._stale.is_empty() and window.roofing.stale_roofs.is_empty() and renewed == count
		and lids_renewed == window.roofing.roofs.size() and lids_renewed > 0,
		"in the end every room and lid is built again (%d of %d rooms, %d lids)" % [renewed, count, lids_renewed])
	window.views["0_0"].position += Vector3(3.0, 0.0, 0.0)
	window.reload_visuals(false, true)
	check(not window.views.has("0_0") and window.pending.has("0_0"), "a room drawn elsewhere now is built again, not kept")
	window.reload_visuals()
	check(window.views.is_empty() and window.stale_count() == 0 and window.pending[0] == window.current,
		"the whole reload takes the rooms down at once, the body's room first to be built again (%d)" % window.views.size())
	window.queue_free()
	await process_frame

func read_lines(path: String) -> PackedStringArray:
	var text: String = FileAccess.get_file_as_string(path)
	return text.strip_edges().split("\n", false)
