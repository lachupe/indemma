# tier: fast
extends "res://tests/test_support.gd"

const COMPILE_S: int = 1200

var failed: bool = false
var skew: Array[int] = [0]


class PlantedClock extends WorkerClock:
	var busy: bool = false

	func readable() -> bool:
		return true

	func restart() -> void:
		pass

	func working() -> bool:
		return busy

	func compiled() -> bool:
		return not busy

	func through() -> bool:
		return not busy


class NeverCompiled extends WorkerClock:
	func readable() -> bool:
		return true

	func restart() -> void:
		pass

	func working() -> bool:
		return false

	func compiled() -> bool:
		return false

	func through() -> bool:
		return false


class Probe extends ShaderWarmup:
	func reveal(piece: Node3D) -> void:
		_showing = [piece]
		stage = Stage.REVEAL


class RoundClock extends PlantedClock:
	var restarts: int = 0
	var held_round: int = 0

	func restart() -> void:
		restarts += 1

	func working() -> bool:
		return true

	func compiled() -> bool:
		return false

	func through() -> bool:
		return restarts != held_round


class HungRoundClock extends RoundClock:
	func working() -> bool:
		return false


class UnreadClock extends WorkerClock:
	func readable() -> bool:
		return false

	func working() -> bool:
		return false


func run() -> void:
	check_stall()
	await check_long_compile()
	await check_full_pool()
	await check_second_round()
	await check_second_round_hang()
	await check_low_marker_each_round()
	check_unread_rounds()
	await check_first_view()
	await check_view_that_never_comes()
	await check_batch_gives_up()
	await check_quit()
	check_flicker()
	check_first_view_join()
	await check_minimised_hold()
	await check_minimised_reveal()
	await check_minimised_wait()
	check_words()
	print("no_early_open_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func stood(stall: CompileStall, from: int, seconds: int, mark: Vector2i, clock: WorkerClock) -> bool:
	for second: int in range(1, seconds + 1):
		if stall.hung(from + second * 1000, mark, clock):
			return true
	return false


func check_stall() -> void:
	var clock := PlantedClock.new()
	var most: int = CompileStall.MOST_MS / 1000
	var stall := CompileStall.new()
	clock.busy = true
	check(not stood(stall, 0, COMPILE_S, Vector2i.ZERO, clock), "a thread that compiles is never a hang, however long it takes")
	clock.busy = false
	check(not stood(stall, COMPILE_S * 1000, most, Vector2i.ZERO, clock), "nothing at work is waited for up to the limit")
	check(stood(stall, (COMPILE_S + most) * 1000, 1, Vector2i.ZERO, clock), "and is a hang past it")
	stall.restart()
	var kept: bool = true
	for step: int in range(8):
		kept = kept and not stood(stall, step * most * 1000, most, Vector2i(step, 0), clock)
	check(kept, "a pipeline asked for starts the count again")
	stall.restart()
	stall.hung(0, Vector2i.ZERO, clock)
	check(not stall.hung(3600 * 1000, Vector2i.ZERO, clock) and stall.still_ms == CompileStall.LOOK_MOST_MS,
		"an hour between two looks (a laptop asleep, one long frame) is no hour of standing still")
	stall.restart()
	check(not stood(stall, 0, most * 2, Vector2i.ZERO, UnreadClock.new()) and CompileStall.UNREAD_MOST_MS > CompileStall.MOST_MS,
		"where the threads' clocks cannot be read the limit is longer")


func check_long_compile() -> void:
	var clock := PlantedClock.new()
	clock.busy = true
	var wait := CompileWait.new(clock)
	wait.begin(0, CompileWait.pipelines_asked(), 0, true, false, CompileWait.Proof.STILL)
	check(await await_until(wait.marker_ran, 10.0, "the wait's marker"), "the marker runs")
	var open: bool = false
	for second: int in range(1, COMPILE_S + 1):
		open = open or wait.through(second * 1000)
	check(not open and not wait.timed_out and wait.begun(), "a batch that compiles for twenty minutes is waited for")
	clock.busy = false
	check(await await_until(func() -> bool: return wait.through(COMPILE_S * 1000 + 1000), 10.0, "the wait's end")
		and not wait.timed_out, "and is through, not timed out, once it is compiled")
	wait.finish()


func check_full_pool() -> void:
	var gate := Semaphore.new()
	var blockers: Array[int] = []
	for index: int in range(OS.get_processor_count() * 2):
		blockers.append(WorkerThreadPool.add_task(gate.wait, true, "no_early_open_smoke blocker"))
	var clock := PlantedClock.new()
	clock.busy = true
	var asked: Array[int] = [0]
	var wait := CompileWait.new(clock)
	wait.asked = func() -> int: return asked[0]
	wait.begin(0, 0, 0, false, false, CompileWait.Proof.STILL)
	var most: int = CompileStall.MOST_MS / 1000
	var open: bool = false
	for second: int in range(1, COMPILE_S + 1):
		open = open or wait.through(second * 1000)
	check(not open, "a marker queued behind compiles is waited for while they run")
	clock.busy = false
	asked[0] = 1
	for second: int in range(1, most + 2):
		open = open or wait.through((COMPILE_S + second) * 1000)
	check(not open, "and up to the limit once nothing runs")
	check(wait.through((COMPILE_S + most + 2) * 1000) and wait.timed_out and not wait.begun(), "past it the wait gives up and says so")
	gate.post(blockers.size())
	for task: int in blockers:
		WorkerThreadPool.wait_for_task_completion(task)
	await await_until(func() -> bool:
		Workers.collect_let_go()
		return wait.markers_out() == 0, 10.0, "the let-go markers")


func rounds_wait(clock: RoundClock, proof: CompileWait.Proof) -> CompileWait:
	var wait := CompileWait.new(clock)
	wait.asked = func() -> int: return 0
	wait.begin(0, 0, 0, false, false, proof)
	return wait


func steps_to(wait: CompileWait, at: Array[int], done: Callable, what: String) -> bool:
	return await await_until(func() -> bool:
		at[0] += 1000
		wait.through(at[0])
		return done.call(), 10.0, what)


func opens_within(wait: CompileWait, at: Array[int], seconds: int) -> bool:
	for second: int in range(seconds):
		at[0] += 1000
		if wait.through(at[0]):
			return true
	return false


func check_second_round() -> void:
	var at: Array[int] = [0]
	var single := RoundClock.new()
	var one: CompileWait = rounds_wait(single, CompileWait.Proof.ONE_ROUND)
	await steps_to(one, at, func() -> bool: return not one.begun(), "a wait of one round")
	check(single.restarts == 1 and one.rounds_done == 1, "a wait of one round ends when every worker broke off once")
	var clock := RoundClock.new()
	clock.held_round = 2
	var wait: CompileWait = rounds_wait(clock, CompileWait.Proof.TWO_ROUNDS)
	at[0] = 0
	await steps_to(wait, at, func() -> bool: return clock.restarts == 2 or not wait.begun(), "the second round")
	check(wait.begun() and wait.rounds_done == 1, "a worker that paused once and runs on is not through after the first round")
	check(not opens_within(wait, at, COMPILE_S) and not wait.timed_out, "it is waited for as long as it runs, and never given up on")
	clock.held_round = 0
	check(opens_within(wait, at, 1) and not wait.timed_out and wait.rounds_done == 2, "and is through once it broke off again")
	check(wait.marker_ms + wait.quiet_ms == at[0], "the times of both rounds add up to the whole wait")


func check_second_round_hang() -> void:
	var at: Array[int] = [0]
	var clock := HungRoundClock.new()
	clock.held_round = 2
	var wait: CompileWait = rounds_wait(clock, CompileWait.Proof.TWO_ROUNDS)
	await steps_to(wait, at, func() -> bool: return clock.restarts == 2 or not wait.begun(), "the second round before a hang")
	check(wait.begun() and wait.rounds_done == 1, "the second round started")
	var most: int = CompileStall.MOST_MS / 1000
	check(not opens_within(wait, at, most) and not wait.timed_out, "the second round has the full stall allowance")
	check(opens_within(wait, at, 2) and wait.timed_out and not wait.begun() and wait.rounds_done == 1,
		"a stalled second round gives up without counting it as complete")


func check_low_marker_each_round() -> void:
	var at: Array[int] = [0]
	var clock := RoundClock.new()
	clock.held_round = 1
	var wait: CompileWait = rounds_wait(clock, CompileWait.Proof.TWO_ROUNDS)
	await steps_to(wait, at, func() -> bool: return clock.restarts == 1, "the first round's markers")
	var gate := Semaphore.new()
	var blockers: Array[int] = []
	for index: int in range(OS.get_processor_count() * 2):
		blockers.append(WorkerThreadPool.add_task(gate.wait, false, "no_early_open_smoke late low job"))
	clock.held_round = 0
	check(not opens_within(wait, at, 1) and wait.rounds_done == 1, "the first round ends")
	await await_until(wait.marker_ran, 10.0, "the second round's urgent marker")
	check(not opens_within(wait, at, COMPILE_S) and clock.restarts == 1 and not wait.timed_out,
		"low priority jobs queued after the first round's markers hold the second round")
	gate.post(blockers.size())
	for task: int in blockers:
		WorkerThreadPool.wait_for_task_completion(task)
	await steps_to(wait, at, func() -> bool: return not wait.begun(), "the second round's end")
	check(clock.restarts == 2 and wait.rounds_done == 2 and not wait.timed_out, "and it ends once they are done")


func check_unread_rounds() -> void:
	var wait := CompileWait.new(UnreadClock.new())
	wait.begin(0, 0, 0, false, false, CompileWait.Proof.TWO_ROUNDS)
	check(wait.proof == CompileWait.Proof.STILL, "where the threads' clocks cannot be read no rounds are claimed")
	wait.finish()


func planted(clock: WorkerClock) -> Probe:
	skew[0] = 0
	var warmup := Probe.new()
	warmup.shipped_path = ""
	warmup.stamp_path = ""
	warmup.shader_paths = Callable()
	warmup.pipeline_cache_folder = test_path("no-early-open-vulkan")
	warmup.threads = clock
	warmup.clock_ms = func() -> int: return Time.get_ticks_msec() + skew[0]
	root.add_child(warmup)
	warmup.begin(true)
	return warmup


func until_loaded(warmup: ShaderWarmup) -> void:
	var frames: int = 0
	while warmup.holding_load() and frames < 2000:
		await process_frame
		frames += 1


func let_pass(warmup: ShaderWarmup, seconds: int) -> void:
	for second: int in range(seconds):
		skew[0] += 1000
		warmup.process_frame_work(0.0)


func let_go(warmup: ShaderWarmup) -> void:
	root.remove_child(warmup)
	warmup.free()
	root.disable_3d = false
	await process_frame


func check_first_view() -> void:
	var clock := PlantedClock.new()
	var warmup: ShaderWarmup = planted(clock)
	await until_loaded(warmup)
	clock.busy = true
	warmup.view_opening(root)
	check(warmup.holding_view(), "a start not proven warm holds its first view")
	warmup.view_built(false, 3)
	let_pass(warmup, COMPILE_S)
	check(warmup.holding_view() and not warmup.capped, "for as long as its rooms are built and their shaders compile")
	warmup.view_built(true, 9)
	let_pass(warmup, COMPILE_S)
	check(warmup.holding_view() and not warmup.capped, "and once they stand, for as long as the compiling lasts")
	check(str(StartupMonitor.waiting_words(warmup.progress())).contains("once its shaders are ready"), "and the start's line says so")
	clock.busy = false
	var frames: int = 0
	while warmup.holding_view() and frames < 2000:
		await process_frame
		frames += 1
	check(not warmup.holding_view() and not warmup.capped, "it opens when all of it is compiled")
	await let_go(warmup)


func check_view_that_never_comes() -> void:
	var clock := PlantedClock.new()
	var warmup: ShaderWarmup = planted(clock)
	await until_loaded(warmup)
	warmup.view_opening(root)
	warmup.view_built(false, 3)
	let_pass(warmup, CompileStall.MOST_MS / 1000 - 1)
	check(warmup.holding_view(), "rooms that stand still are waited for up to the limit")
	check(StartupMonitor.waiting_words(warmup.progress()).contains("no shader has moved on"), "the start's line says that nothing moves")
	warmup.view_built(false, 4)
	let_pass(warmup, CompileStall.MOST_MS / 1000 - 1)
	check(warmup.holding_view(), "one more room starts the count again")
	let_pass(warmup, 5)
	check(not warmup.holding_view() and warmup.capped, "past the limit the player is let in and the pass says it gave up")
	await let_go(warmup)


func check_batch_gives_up() -> void:
	var gate := Semaphore.new()
	var blockers: Array[int] = []
	var clock := PlantedClock.new()
	var warmup: ShaderWarmup = planted(clock)
	for index: int in range(OS.get_processor_count() * 2):
		blockers.append(WorkerThreadPool.add_task(gate.wait, true, "no_early_open_smoke blocker"))
	clock.busy = true
	let_pass(warmup, COMPILE_S)
	check(warmup.holding_load() and not warmup.capped, "the load waits while a batch compiles")
	clock.busy = false
	let_pass(warmup, CompileStall.MOST_MS / 1000 + 5)
	check(not warmup.holding_load() and warmup.capped and bool(warmup.progress()["hung"]), "and is let go once nothing works any more")
	gate.post(blockers.size())
	for task: int in blockers:
		WorkerThreadPool.wait_for_task_completion(task)
	await let_go(warmup)


func check_quit() -> void:
	var folder: String = test_path("no-early-open-cache")
	DirAccess.make_dir_recursive_absolute(folder)
	var cache: String = folder + "/pipelines.test.cache"
	var stamp: String = folder + "/stamp.json"
	var saves: Array[int] = [0]
	var chunk: Variant = ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING)
	var clock := PlantedClock.new()
	clock.busy = true
	var warmup: ShaderWarmup = planted(clock)
	warmup.stamp_path = stamp
	warmup.sentinel_key = "test|device"
	warmup.pipeline_cache_file = cache
	warmup.seal.settle_ms = 0
	var save := func() -> void:
		var data := PackedByteArray()
		data.resize(PipelineCacheSeal.VULKAN_HEADER_BYTES + 16)
		data.encode_u32(0, PipelineCacheSeal.VULKAN_MAGIC)
		data.encode_u32(4, 16)
		FileAccess.open(cache, FileAccess.WRITE).store_buffer(data)
	warmup.seal.trigger = func() -> void:
		saves[0] += 1
		Workers.start(save, null, true, "a fake engine save")
	for frame: int in range(8):
		await process_frame
	check(warmup.holding_load(), "the pass still runs")
	var frames: int = 0
	while warmup.keeps_compiled() and frames < 2000:
		await process_frame
		frames += 1
	check(saves[0] == 1 and frames > 0 and FileAccess.file_exists(cache), "a quit in the pass has the pipeline cache saved once before the game ends")
	check(warmup.holding_load(), "and opens no world meanwhile")
	check(not FileAccess.file_exists(stamp), "no stamp: the next start goes on with the pass")
	check(ProjectSettings.get_setting(PipelineCacheSeal.CHUNK_SETTING) == chunk, "the cache's chunk is put back")
	await let_go(warmup)
	var idle := ShaderWarmup.new()
	check(not idle.keeps_compiled(), "a quit with no pass running waits for nothing")
	idle.free()
	DirAccess.remove_absolute(cache)
	DirAccess.remove_absolute(WarmNote.path_of(stamp))
	DirAccess.remove_absolute(folder)


func check_minimised_hold() -> void:
	var clock := PlantedClock.new()
	var warmup: ShaderWarmup = planted(clock)
	await until_loaded(warmup)
	var drawing: Array[bool] = [false]
	warmup.draws = func() -> bool: return drawing[0]
	warmup.view_opening(root)
	warmup.view_built(false, 3)
	let_pass(warmup, COMPILE_S)
	check(warmup.holding_view() and not warmup.capped, "a window that is not drawn holds the view for twenty minutes and gives up on nothing")
	drawing[0] = true
	let_pass(warmup, CompileStall.MOST_MS / 1000 - 1)
	check(warmup.holding_view() and not warmup.capped, "drawing again counts from there, not from before")
	let_pass(warmup, 5)
	check(not warmup.holding_view() and warmup.capped, "and a true hang while drawing still ends past the limit")
	await let_go(warmup)


func check_minimised_reveal() -> void:
	var clock := PlantedClock.new()
	var warmup: Probe = planted(clock)
	await until_loaded(warmup)
	var drawing: Array[bool] = [false]
	var count: Array[int] = [1]
	warmup.draws = func() -> bool: return drawing[0]
	warmup.draw_count = func() -> int: return count[0]
	warmup.draw_hidden = func() -> bool: return false
	var piece := MeshInstance3D.new()
	piece.set_meta(&"warm_kind", {"m": "no_early_open_kind"})
	piece.visible = false
	root.add_child(piece)
	var shown_before: int = warmup.shown
	let_pass(warmup, 1)
	warmup.reveal(piece)
	let_pass(warmup, COMPILE_S)
	check(warmup.stage == ShaderWarmup.Stage.REVEAL and warmup.shown == shown_before and int(warmup.progress()["left"]) == 1 and not warmup.capped,
		"a kind is not counted as shown while no frame is drawn")
	drawing[0] = true
	count[0] += 1
	let_pass(warmup, 1)
	check(warmup.shown == shown_before + 1 and not warmup.capped, "it is, once a frame was drawn")
	root.remove_child(piece)
	piece.free()
	await let_go(warmup)


func check_flicker() -> void:
	var clock := PlantedClock.new()
	var stall := CompileStall.new()
	var hung_at: int = -1
	for look: int in range(1, 40001):
		if stall.hung(look * 10, Vector2i.ZERO, clock, look % 10 == 0) and hung_at < 0:
			hung_at = look * 10
	var most: int = CompileStall.MOST_MS
	check(hung_at >= most and hung_at <= most + 2000, "a window that draws every tenth look still hangs after about the limit: %d ms" % hung_at)
	var long := CompileStall.new()
	long.hung(0, Vector2i.ZERO, clock)
	for look: int in range(1, 3600):
		long.hung(look * 1000, Vector2i.ZERO, clock, false)
	long.hung(3600 * 1000, Vector2i.ZERO, clock)
	check(long.still_ms == CompileStall.LOOK_MOST_MS, "an hour without drawing adds at most one look's cap")


func check_first_view_join() -> void:
	check(not StartupWatch.first_view_built(true, false), "the rooms standing and the set compiled do not open play while the land is not")
	check(not StartupWatch.first_view_built(false, true), "nor does the land alone")
	check(StartupWatch.first_view_built(true, true), "both do")


func check_minimised_wait() -> void:
	var clock := PlantedClock.new()
	var most: int = CompileStall.MOST_MS / 1000
	var stall := CompileStall.new()
	var hung: bool = false
	for second: int in range(1, COMPILE_S + 1):
		hung = hung or stall.hung(second * 1000, Vector2i.ZERO, clock, false)
	check(not hung and stall.still_ms == 0, "time without drawing never counts towards the limit")
	var from: int = (COMPILE_S + 1) * 1000
	check(not stood(stall, from, most, Vector2i.ZERO, clock), "the limit is counted from the first drawn look")
	check(stood(stall, from + most * 1000, 2, Vector2i.ZERO, clock), "and a hang while drawing ends it")
	var idle := NeverCompiled.new()
	var wait := CompileWait.new(idle)
	wait.begin(0, CompileWait.pipelines_asked(), 0, true, false, CompileWait.Proof.STILL)
	await await_until(wait.marker_ran, 10.0, "the wait's marker")
	var open: bool = false
	for second: int in range(1, COMPILE_S + 1):
		open = open or wait.through(second * 1000, false)
	check(not open and not wait.timed_out, "a compile wait is not given up while nothing is drawn")
	var given_up: bool = false
	for second: int in range(COMPILE_S + 1, COMPILE_S + most + 4):
		given_up = given_up or wait.through(second * 1000)
	check(given_up and wait.timed_out, "and is, drawing, past the limit")
	wait.finish()


func check_words() -> void:
	var said: String = StartupMonitor.waiting_words({"piece": "water_crash", "piece_ms": 90000, "waited": 32})
	check(said == "32 shaders compiling, 90 s so far; the game opens when they are done", "a batch's wait is blamed on no single shader: %s" % said)
	var short: String = StartupMonitor.waiting_words({"piece": "water_crash", "piece_ms": 4200, "waited": 32})
	check(short == "32 shaders compiling, 4.2 s", "nor is a short one: %s" % short)
	var alone: String = StartupMonitor.waiting_words({"piece": "terrain", "piece_ms": 160000, "waited": 1})
	check(alone == "still compiling terrain, 160 s so far; the game opens when it is done", "a shader waited for alone is named: %s" % alone)
	check(StartupMonitor.waiting_words({"piece": "terrain", "piece_ms": 100}).is_empty(), "a short one is not")
	var shot: Dictionary = {"stages": [{"id": "graphics", "name": "Compiling shaders", "done": 144, "total": 287, "elapsed_ms": 200000,
		"waits": said}]}
	check(LoadingPanel.bar_words(shot, "graphics") == "Compiling shaders · 144 / 287 · " + said, "and stands on the loading line")
