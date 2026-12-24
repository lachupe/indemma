# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ROOMS: int = 40
const HELD_MOST_MS: int = 3000
const STEP_MOST_MS: int = 1500
const RUN_MOST_MS: int = 30000
const SLICE_USEC: int = 6000
const READ_MS: int = 500

var overlay: MapOverlay
var store: TileStore

func _initialize() -> void: call_deferred("run")

func run() -> void:
	overlay = LayoutOrder.empty_overlay()
	switch_env(PerformanceSwitches.PREPARE_WORLD, "0")
	switch_env(PerformanceSwitches.PREPARE_WALL_FACTS, "1")
	switch_env(PerformanceSwitches.PREPARE_PIECES, "0")
	switch_env(PerformanceSwitches.PREPARE_FACES, "0")
	switch_env(PerformanceSwitches.PREPARE_PROPS, "0")
	store = store_of(corridor())
	a_held_up_batch_does_not_hold_the_step()
	a_find_while_a_batch_is_out_leaves_nothing_stale()
	a_find_after_a_batch_is_made_leaves_nothing_stale()
	a_first_visit_with_discovery_off_keeps_the_batch()
	a_first_visit_with_discovery_on_drops_the_batch()
	a_halt_waits_for_the_room_being_made()
	end_test(0)

func corridor(discovery: bool = true, unvisited: String = "") -> MapCatalogue:
	var map := MapCatalogue.new()
	for number: int in range(1, ROOMS + 1):
		var exits: Dictionary = {}
		if number > 1:
			exits["west"] = str(number - 1)
		if number < ROOMS:
			exits["east"] = str(number + 1)
		LayoutOrder.add_room(map, str(number), Vector3i(number, 0, 0), "CAVERN", exits)
	for hidden: Array in [["2", "east"], ["3", "west"]]:
		var entry: Dictionary = map.rooms[hidden[0]]["exits"][hidden[1]]
		entry["flags"] = ["EXIT", "DOOR"]
		entry["door_flags"] = ["HIDDEN"]
		entry["door_name"] = "slab"
	check_eq(BakedFixture.layout(map, overlay), "", "the corridor's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the corridor's edges and ways are baked")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, discovery)
	for id: String in map.rooms:
		if discovery and id != unvisited:
			policy.visit(id)
	return map

func switch_env(key: String, word: String) -> void:
	OS.set_environment(str(PerformanceSwitches.row(key)["env"]), word)

func store_of(map: MapCatalogue) -> TileStore:
	var folder: String = ProjectSettings.globalize_path(test_path("fill_facts_wait"))
	DirAccess.make_dir_recursive_absolute(folder)
	for stale: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(stale))
	var rooms: Array = [RoomEmit.entry(map, overlay, "1", RecordingKnowledge.new(), {}, {})]
	var emit: FileAccess = FileAccess.open(folder.path_join("shard_0_000000.emit"), FileAccess.WRITE)
	emit.store_buffer(var_to_bytes(rooms))
	emit.close()
	var dial: FileAccess = FileAccess.open(folder.path_join("shard_0.dial"), FileAccess.WRITE)
	dial.store_string(RoomTileKeys.dial_digest(map))
	dial.close()
	var output: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/room_tiles_sample.py"), folder], output, true)
	check_eq(code, 0, "the room tiles steps put, pack and export the producer's rooms: %s" % str(output))
	return TileStore.read(folder.path_join("room_tiles.bin"))

func started(map: MapCatalogue) -> RoomFill:
	var fill := RoomFill.new()
	fill.store = store
	fill.start(map, overlay, "1")
	return fill

func hold_pool() -> Dictionary:
	var gate := Semaphore.new()
	var threads: int = Workers.pool_threads()
	var released: Array[bool] = [false]
	var group: int = FanOut.start(func(_k: int) -> void: gate.wait(), threads, "held pool")
	var releaser: Thread = Workers.thread(func() -> void:
		var deadline: int = Time.get_ticks_msec() + HELD_MOST_MS
		while not released[0] and Time.get_ticks_msec() < deadline:
			OS.delay_msec(5)
		for _k: int in threads:
			gate.post())
	return {"released": released, "group": group, "releaser": releaser}

func release_pool(held: Dictionary) -> void:
	(held["released"] as Array)[0] = true
	(held["releaser"] as Thread).wait_to_finish()
	FanOut.wait(held["group"])

func step_once(fill: RoomFill) -> void:
	var began: int = Time.get_ticks_msec()
	fill.step(Time.get_ticks_usec() + SLICE_USEC)
	check(Time.get_ticks_msec() - began < STEP_MOST_MS, "a step does not wait for the worker threads")

func run_out(fill: RoomFill) -> void:
	var deadline: int = Time.get_ticks_msec() + RUN_MOST_MS
	while fill.stage != RoomFill.READY and Time.get_ticks_msec() < deadline:
		fill.step(Time.get_ticks_usec() + SLICE_USEC)
		OS.delay_msec(1)
	check_eq(fill.stage, RoomFill.READY, "the fill ends frame by frame")
	check_eq(fill.progress().x, fill.progress().y, "nothing is left to make")

func flat_facts(walls: RoomWalls) -> String:
	return var_to_str([walls.sides, walls.floor, walls.own, walls.toward, walls.deck_ways])

func prepared_as_on_demand(fill: RoomFill, map: MapCatalogue, when: String, counted: bool = true) -> void:
	var produced: int = fill.closures_produced
	for id: String in map.rooms:
		check_eq(flat_facts(fill.shell_facts(map, overlay, id, null)), flat_facts(ShellFacts.of(map, overlay, id, null)),
			"%s: the walls' facts %s equal the ones made on demand" % [id, when])
	if counted:
		check_eq(fill.closures_produced, produced, "every room %s is answered by what the fill prepared" % when)

func a_held_up_batch_does_not_hold_the_step() -> void:
	var map: MapCatalogue = corridor()
	var fill: RoomFill = started(map)
	var held: Dictionary = hold_pool()
	OS.delay_msec(READ_MS)
	step_once(fill)
	check(fill.stage != RoomFill.READY, "the fill is not ready while a batch is out")
	check_eq(fill.progress().y, ROOMS, "the rooms of a batch that is out are still counted")
	release_pool(held)
	run_out(fill)
	check_eq(fill.closures_made, ROOMS, "every room's facts are made once")
	prepared_as_on_demand(fill, map, "made frame by frame")

func a_find_while_a_batch_is_out_leaves_nothing_stale() -> void:
	var map: MapCatalogue = corridor()
	var before: String = flat_facts(ShellFacts.of(map, overlay, "2", null))
	var fill: RoomFill = started(map)
	var held: Dictionary = hold_pool()
	OS.delay_msec(READ_MS)
	step_once(fill)
	var began: int = Time.get_ticks_msec()
	DiscoveryPolicy.of(map).learn("2", "east")
	check(Time.get_ticks_msec() - began < STEP_MOST_MS, "a secret found does not wait for the worker threads")
	var asked: String = flat_facts(fill.shell_facts(map, overlay, "2", null))
	check(asked != before, "a room asked for while a batch is out is made with what is now known")
	release_pool(held)
	run_out(fill)
	check_eq(flat_facts(fill.shell_facts(map, overlay, "2", null)), asked, "the late batch leaves the newer facts")
	prepared_as_on_demand(fill, map, "after a find with a batch out")

func a_find_after_a_batch_is_made_leaves_nothing_stale() -> void:
	var map: MapCatalogue = corridor()
	var fill: RoomFill = started(map)
	OS.delay_msec(READ_MS)
	step_once(fill)
	OS.delay_msec(READ_MS)
	DiscoveryPolicy.of(map).learn("2", "east")
	run_out(fill)
	prepared_as_on_demand(fill, map, "after a find with a batch made", false)

func made_after_a_first_visit(map: MapCatalogue, id: String) -> int:
	var fill: RoomFill = started(map)
	var held: Dictionary = hold_pool()
	OS.delay_msec(READ_MS)
	step_once(fill)
	DiscoveryPolicy.of(map).visit(id)
	release_pool(held)
	held = hold_pool()
	OS.delay_msec(READ_MS)
	fill.step(-1)
	var made: int = fill.closures_made
	release_pool(held)
	run_out(fill)
	prepared_as_on_demand(fill, map, "after a first visit", false)
	return made

func a_first_visit_with_discovery_off_keeps_the_batch() -> void:
	check_eq(made_after_a_first_visit(corridor(false), "5"), ROOMS, "with Discovery off a first visit keeps the batch that is out")

func a_first_visit_with_discovery_on_drops_the_batch() -> void:
	var last: String = str(ROOMS)
	check_eq(made_after_a_first_visit(corridor(true, last), last), 0, "with Discovery on a first visit drops the batch that is out")

func a_halt_waits_for_the_room_being_made() -> void:
	var entered := Semaphore.new()
	var gate := Semaphore.new()
	var made: Array[int] = [0]
	var rooms: Array[String] = ["1", "2"]
	var batch := RoomFill.FactsBatch.new(rooms, func(_id: String) -> RoomWalls:
		entered.post()
		gate.wait()
		made[0] += 1
		return null)
	var worker: Thread = Workers.thread(batch.make.bind(0))
	entered.wait()
	var releaser: Thread = Workers.thread(func() -> void:
		OS.delay_msec(100)
		gate.post())
	batch.halt()
	check_eq(made[0], 1, "halting waits for the room being made")
	batch.make(1)
	check_eq(made[0], 1, "a halted batch makes no more rooms")
	worker.wait_to_finish()
	releaser.wait_to_finish()
