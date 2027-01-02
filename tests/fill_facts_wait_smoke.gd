# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ROOMS: int = 40
const HELD_MOST_MS: int = 3000
const STEP_MOST_MS: int = 1500
const RUN_MOST_MS: int = 30000
const SLICE_USEC: int = 6000
const READ_MS: int = 500
const PIECES_WAITING: int = 400

class HeldRead:
	extends TileStore
	var gate := Semaphore.new()
	var read_done := Semaphore.new()

	func section(_row: Array) -> PackedByteArray:
		gate.wait()
		read_done.post()
		return PackedByteArray()

var overlay: MapOverlay
var store: TileStore
var land_by_cell: Dictionary = {Vector2i(21, 0): 30.0, Vector2i(21, -1): 30.0}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	overlay = LayoutOrder.empty_overlay()
	switch_env(PerformanceSwitches.PREPARE_WORLD, "0")
	switch_env(PerformanceSwitches.PREPARE_PIECES, "0")
	switch_env(PerformanceSwitches.PREPARE_FACES, "0")
	switch_env(PerformanceSwitches.PREPARE_PROPS, "0")
	var sample: MapCatalogue = corridor()
	store = store_of(sample)
	worker_keeps_main_build_clock(sample)
	concurrent_kit_presence()
	closing_joins_tile_and_shell_reads()
	halting_then_resuming_makes_each_shell_once()
	a_held_up_batch_does_not_hold_the_step()
	the_facts_are_made_while_pieces_are_still_to_make()
	a_new_setting_in_mid_fill_makes_the_facts_again()
	no_batch_starts_while_rooms_are_waiting()
	a_find_while_a_batch_is_out_leaves_nothing_stale()
	a_find_after_a_batch_is_made_leaves_nothing_stale()
	a_first_visit_with_discovery_off_keeps_the_batch()
	a_first_visit_with_discovery_on_drops_the_batch()
	a_halt_waits_for_the_room_being_made()
	a_full_batch_takes_few_threads_and_stores_every_room()
	a_room_without_made_walls_leaves_no_row()
	a_fill_of_several_shares_answers_as_on_demand()
	a_find_while_the_faces_task_is_out_makes_the_faces_again()
	a_find_after_the_faces_are_made_leaves_no_stale_face()
	a_resized_room_is_not_given_its_old_face()
	closing_while_the_faces_task_is_out_waits_for_it()
	end_test(0)

func corridor(discovery: bool = true, unvisited: String = "", rooms: int = ROOMS) -> MapCatalogue:
	var map := MapCatalogue.new()
	for number: int in range(1, rooms + 1):
		var exits: Dictionary = {}
		if number > 1:
			exits["west"] = str(number - 1)
		if number < rooms:
			exits["east"] = str(number + 1)
		LayoutOrder.add_room(map, str(number), Vector3i(number, 0, 0), "CAVERN", exits)
	for hidden: Array in [["2", "east"], ["3", "west"]]:
		map.room_table.change_exit(hidden[0], hidden[1], {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab"})
	check_eq(BakedFixture.layout(map, overlay), "", "the corridor's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the corridor's edges and ways are baked")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, discovery)
	for id: String in map.room_table.ids():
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
	var group: int = Workers.start_fan_out(func(_k: int) -> void: gate.wait(), threads, "held pool")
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
	for id: String in map.room_table.ids():
		check_eq(flat_facts(fill.shell_facts(map, overlay, id)), flat_facts(ShellFacts.of(map, overlay, id)),
			"%s: the walls' facts %s equal the ones made on demand" % [id, when])
	if counted:
		check_eq(fill.closures_produced, produced, "every room %s is answered by what the fill prepared" % when)

func worker_keeps_main_build_clock(map: MapCatalogue) -> void:
	var reading: MapOverlay = overlay.snapshot()
	var was_on: bool = BuildClock.on
	BuildClock.clear()
	BuildClock.on = true
	var outer: int = BuildClock.enter()
	map.exits_of("1")
	var before: Dictionary[StringName, int] = BuildClock.calls.duplicate()
	var worker: Thread = Workers.thread(func() -> void:
		var at: int = BuildClock.now()
		ShellFacts.of(map, reading, "2")
		BuildClock.lap(&"worker", at))
	worker.wait_to_finish()
	check(before.has(&"catalogue.exits_of") and BuildClock.calls == before, "worker facts leave the main thread's nested build counts alone")
	BuildClock.leave(&"outer", outer)
	check_eq(BuildClock.calls.get(&"outer"), 1, "the main thread still closes its build")
	BuildClock.on = was_on
	BuildClock.clear()

func concurrent_kit_presence() -> void:
	var pieces: Array[String] = NatureKit.BANK_ROCKS.duplicate()
	pieces.append_array(NatureKit.FOOT_STONES)
	var answers: Array[Array] = []
	answers.resize(8)
	var group: int = Workers.start_fan_out(func(i: int) -> void: answers[i] = NatureKit.present(pieces), answers.size(), "kit presence")
	var main: Array[String] = NatureKit.present(pieces)
	FanOut.wait(group)
	check(main.is_read_only(), "the shared piece list cannot be modified")
	for answer: Array in answers:
		check(is_same(main, answer), "workers and the main thread keep one piece list on simultaneous misses")

func closing_joins_tile_and_shell_reads() -> void:
	stopping_during_reads(true)

func halting_then_resuming_makes_each_shell_once() -> void:
	stopping_during_reads(false)

func stopping_during_reads(closing: bool) -> void:
	if not FanOut.may_fan_out():
		return
	var map: MapCatalogue = corridor()
	var tiles := HeldRead.new()
	tiles.tile_rows.resize(TileStore.TILE_ROW)
	var caves := HeldRead.new()
	caves.frames = {"test": {"storeys": {"0": {"0,0": [0, 0, 0]}}}}
	map.set_meta(RoomTiles.META, tiles)
	var fill := RoomFill.of(map)
	var stop := Semaphore.new()
	var releaser: Thread = Workers.thread(func() -> void:
		var deadline: int = Time.get_ticks_msec() + HELD_MOST_MS
		while not stop.try_wait() and Time.get_ticks_msec() < deadline:
			OS.delay_msec(5)
		OS.delay_msec(100)
		var first: HeldRead = tiles if closing else caves
		var last: HeldRead = caves if closing else tiles
		first.gate.post()
		OS.delay_msec(100)
		last.gate.post())
	fill.start(map, overlay, "1")
	fill.start_shells(caves)
	DiscoveryPolicy.of(map).learn("2", "east")
	check(not tiles.read_done.try_wait() and not caves.read_done.try_wait(), "starting and discovering leave independent reads in flight")
	stop.post()
	if closing:
		RoomFill.end_on(map)
	else:
		RoomFill.halt_on(map)
	check(tiles.read_done.try_wait(), "the tile read ends before the fill stops")
	check(caves.read_done.try_wait(), "the shell read ends before the fill stops")
	releaser.wait_to_finish()
	if closing:
		map.set_meta(RoomTiles.META, store)
		check(RoomFill.of(map) != fill, "the old fill can be ended again when its store is replaced")
	else:
		RoomFill.halt_on(map)
		fill.start(map, overlay, "1")
		fill.fill_now()
		check(fill.ready() and fill.shells_made == 1 and not fill.shell_meshes("test|0|0,0").is_empty(), "a resumed fill makes the joined shell once")
		prepared_as_on_demand(fill, map, "after resuming")

func a_held_up_batch_does_not_hold_the_step() -> void:
	var map: MapCatalogue = corridor()
	var fill: RoomFill = started(map)
	fill.halt_batches()
	var held: Dictionary = hold_pool()
	OS.delay_msec(READ_MS)
	step_once(fill)
	check(fill.stage != RoomFill.READY, "the fill is not ready while a batch is out")
	check_eq(fill.progress().y, ROOMS, "the rooms of a batch that is out are still counted")
	var baked: Callable = overlay.looks
	var late := Semaphore.new()
	overlay.looks = func(_id: String) -> Dictionary:
		late.post()
		return {}
	release_pool(held)
	run_out(fill)
	overlay.looks = baked
	check(not late.try_wait(), "queued facts keep the baked look callback that the first room read")
	check_eq(fill.closures_made, ROOMS, "every room's facts are made once")
	check_eq(fill.facts_batches, 1, "the one batch is counted for the startup log")
	check(fill.facts_ms >= 0 and fill.facts_ms <= fill.took_ms, "the startup log gets the time from the first batch to the last")
	prepared_as_on_demand(fill, map, "made frame by frame")

func waiting_pieces() -> Array[Callable]:
	var pieces: Array[Callable] = []
	pieces.resize(PIECES_WAITING)
	pieces.fill(func() -> void: pass)
	return pieces

func with_pieces_waiting(map: MapCatalogue) -> RoomFill:
	var fill: RoomFill = started(map)
	fill.queue_pieces(waiting_pieces())
	var deadline: int = Time.get_ticks_msec() + RUN_MOST_MS
	while fill.stage == RoomFill.READING and Time.get_ticks_msec() < deadline:
		fill.step(Time.get_ticks_usec())
		OS.delay_msec(1)
	return fill

func until_made(fill: RoomFill, made: int) -> void:
	var deadline: int = Time.get_ticks_msec() + RUN_MOST_MS
	while (fill.closures_made < made or fill.facts_ms < 0) and fill.stage != RoomFill.READY and Time.get_ticks_msec() < deadline:
		fill.step(Time.get_ticks_usec())
		OS.delay_msec(1)

func the_facts_are_made_while_pieces_are_still_to_make() -> void:
	var map: MapCatalogue = corridor()
	var fill: RoomFill = with_pieces_waiting(map)
	check(fill.pieces_made < PIECES_WAITING, "pieces are still to make")
	check_eq(fill.facts_batches, 1, "a batch of facts is out beside the pieces")
	until_made(fill, ROOMS)
	check_eq(fill.closures_made, ROOMS, "every room's facts are made")
	check(fill.pieces_made < PIECES_WAITING, "the facts are made before the pieces end")
	check(fill.facts_ms >= 0, "the facts' time ends with the facts, not with the other stages")
	run_out(fill)
	check_eq(fill.closures_made, ROOMS, "every room's facts are made once")
	prepared_as_on_demand(fill, map, "made beside the pieces")

func no_batch_starts_while_rooms_are_waiting() -> void:
	var map: MapCatalogue = corridor()
	var fill: RoomFill = started(map)
	fill.rooms_waiting = true
	fill.queue_pieces(waiting_pieces())
	var deadline: int = Time.get_ticks_msec() + RUN_MOST_MS
	while (fill.stage == RoomFill.READING or fill.pieces_made < PIECES_WAITING) and Time.get_ticks_msec() < deadline:
		fill.step(Time.get_ticks_usec())
		OS.delay_msec(1)
	for _k: int in ROOMS:
		fill.step(Time.get_ticks_usec() + SLICE_USEC)
	check_eq(fill.pieces_made, PIECES_WAITING, "the pieces are made while rooms are waiting")
	check_eq(fill.facts_batches, 0, "no batch of facts starts while rooms are waiting")
	check(fill.stage != RoomFill.READY, "the fill is not ready before its facts are made")
	fill.rooms_waiting = false
	run_out(fill)
	check_eq(fill.closures_made, ROOMS, "every room's facts are made once the rooms are there")
	prepared_as_on_demand(fill, map, "made after the rooms")

func a_new_setting_in_mid_fill_makes_the_facts_again() -> void:
	var map: MapCatalogue = corridor()
	var fill: RoomFill = with_pieces_waiting(map)
	until_made(fill, ROOMS)
	DiscoveryPolicy.of(map).configure(map, {}, false)
	run_out(fill)
	check_eq(fill.closures_made, ROOMS * 2, "a new setting makes every room's facts again before the fill ends")
	prepared_as_on_demand(fill, map, "after a new setting in mid fill")

func a_find_while_a_batch_is_out_leaves_nothing_stale() -> void:
	var map: MapCatalogue = corridor()
	var before: String = flat_facts(ShellFacts.of(map, overlay, "2"))
	var fill: RoomFill = started(map)
	var held: Dictionary = hold_pool()
	OS.delay_msec(READ_MS)
	step_once(fill)
	var began: int = Time.get_ticks_msec()
	DiscoveryPolicy.of(map).learn("2", "east")
	check(Time.get_ticks_msec() - began < STEP_MOST_MS, "a secret found does not wait for the worker threads")
	var asked: String = flat_facts(fill.shell_facts(map, overlay, "2"))
	check(asked != before, "a room asked for while a batch is out is made with what is now known")
	release_pool(held)
	run_out(fill)
	check_eq(flat_facts(fill.shell_facts(map, overlay, "2")), asked, "the late batch leaves the newer facts")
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
	var batch := RoomFill.Batch.new(rooms, func(_id: String) -> RoomWalls:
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

func a_full_batch_takes_few_threads_and_stores_every_room() -> void:
	var rooms: Array[String] = []
	for number: int in range(1, RoomFill.CLOSE_THREADS * RoomFill.CLOSE_SHARE + 1):
		rooms.append(str(number))
	var walls_for: Callable = func(id: String) -> RoomWalls:
		var walls := RoomWalls.new()
		for side: int in 4:
			walls.sides.append({"side": side, "kind": id.to_int() % 5})
			walls.toward.append(Vector3(side, 0.0, id.to_int()))
			walls.deck_ways[side] = Vector3(side, id.to_int(), 1.0)
		walls.floor = {"floor": id.to_int() % 3}
		walls.own = {"own": id.to_int() % 7}
		return walls
	var batch := RoomFill.WallBatch.new(rooms, walls_for)
	check_eq(batch.folded.size(), RoomFill.CLOSE_THREADS, "a full batch has one share for each thread it may take")
	batch.make(0)
	FanOut.wait(Workers.start_fan_out(func(share: int) -> void: batch.make_share(share), batch.folded.size(), "full batch"))
	var columns := WallColumns.new()
	columns.lay_out(rooms)
	var wrong: PackedStringArray = []
	for k: int in rooms.size():
		batch.store(columns, k)
		var walls: RoomWalls = walls_for.call(rooms[k])
		if flat_facts(columns.walls(rooms[k])) != flat_facts(walls):
			wrong.append(rooms[k])
	check(wrong.is_empty(), "every room of a full batch is stored with its own facts: wrong %s" % [wrong])
	var halted := RoomFill.WallBatch.new(rooms, walls_for)
	for k: int in 5:
		halted.make(k)
	halted.halt()
	halted.make_share(0)
	check(halted.folded[0] == null, "a share halted part-way is not folded")

func a_room_without_made_walls_leaves_no_row() -> void:
	var rooms: Array[String] = ["1", "2", "3", "4"]
	var batch := RoomFill.WallBatch.new(rooms, func(id: String) -> RoomWalls:
		if id.to_int() % 2 == 1:
			return null
		var walls := RoomWalls.new()
		for side: int in 4:
			walls.sides.append({"side": side, "room": id})
		walls.toward.resize(4)
		walls.floor = {"floor": id}
		return walls)
	batch.make(0)
	batch.make_share(0)
	check(batch.folded[0] != null, "a share with rooms that need no walls made is folded all the same")
	var columns := WallColumns.new()
	columns.lay_out(rooms)
	for k: int in rooms.size():
		var made: bool = rooms[k].to_int() % 2 == 0
		check_eq(batch.store(columns, k), made, "room %s is stored only where its walls were made" % rooms[k])
		check_eq(columns.has(rooms[k]), made, "room %s has a row only where its walls were made" % rooms[k])
	check_eq(columns.walls("4").floor, {"floor": "4"}, "a room behind an empty one keeps its own facts")

func a_fill_of_several_shares_answers_as_on_demand() -> void:
	var map: MapCatalogue = corridor(true, "", RoomFill.CLOSE_SHARE + ROOMS)
	var fill: RoomFill = started(map)
	run_out(fill)
	check_eq(fill.facts_batches, 1, "the rooms of two shares go out as one batch")
	prepared_as_on_demand(fill, map, "after a fill of two shares")

func land_at(x: int, y: int) -> float:
	return float(land_by_cell.get(Vector2i(x, y), 0.0))

func cliff() -> MapCatalogue:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(20, 0, 1), "FIELD", {"south": "3"})
	LayoutOrder.add_room(map, "2", Vector3i(21, 0, 1), "FIELD", {"south": "4"})
	LayoutOrder.add_room(map, "3", Vector3i(20, -1, 1), "FIELD", {"north": "1"})
	LayoutOrder.add_room(map, "4", Vector3i(21, -1, 1), "FIELD", {"north": "2"})
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	BakedFixture.land(map.layout, land_at)
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	check_eq(BakedFixture.layout(map, overlay), "", "the cliff's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the cliff's edges and ways are baked")
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("1")
	policy.visit("3")
	return map

func find_on_the_cliff(map: MapCatalogue) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.visit("2")
	policy.visit("4")

func signature_of(made: Dictionary) -> String:
	var keys: Array = made.keys()
	keys.sort()
	var parts: Array = []
	for key: Variant in keys:
		var rows: FaceRows = made[key]
		parts.append([key, rows.nothing, rows.cliff, rows.lip, rows.looked, rows.arrays, rows.metas])
	return var_to_str(parts).sha256_text()

func faces_now(map: MapCatalogue) -> Dictionary:
	var now: Dictionary = {}
	for id: String in map.room_table.ids():
		now[id] = RoomFill.faces_of(map, overlay, id, null)
	return now

func count_of(faces: Dictionary) -> int:
	var total: int = 0
	for id: String in faces:
		total += (faces[id] as Dictionary).size()
	return total

func faces_out(map: MapCatalogue) -> Array:
	switch_env(PerformanceSwitches.PREPARE_WORLD, "1")
	switch_env(PerformanceSwitches.PREPARE_FACES, "1")
	var fill: RoomFill = started(map)
	var deadline: int = Time.get_ticks_msec() + RUN_MOST_MS
	while fill.stage != RoomFill.MAKING and Time.get_ticks_msec() < deadline:
		fill.step(Time.get_ticks_usec() + SLICE_USEC)
		OS.delay_msec(1)
	var held: Dictionary = hold_pool()
	OS.delay_msec(READ_MS)
	while not fill.faces_begun and Time.get_ticks_msec() < deadline:
		fill.step(Time.get_ticks_usec() + SLICE_USEC)
	check(fill.face_batch != null, "the faces task is out while the pool is held")
	if fill.face_batch == null:
		release_pool(held)
		end_test(1)
	return [fill, held]

func faces_done(fill: RoomFill) -> void:
	run_out(fill)
	switch_env(PerformanceSwitches.PREPARE_WORLD, "0")
	switch_env(PerformanceSwitches.PREPARE_FACES, "0")

func the_faces_are_the_fresh_ones(fill: RoomFill, map: MapCatalogue, when: String) -> void:
	var fresh: Dictionary = faces_now(map)
	check(fill.faces_made > 0, "%s: faces are made" % when)
	check_eq(fill.faces_made, count_of(fresh), "%s: as many faces as made with what is known now" % when)
	for id: String in fresh:
		check_eq(signature_of(fill.kept_faces.get(id, {})), signature_of(fresh[id]), "%s: room %s has the faces made with what is known now" % [when, id])

func the_cliff_makes_faces(before: Dictionary, after: Dictionary) -> void:
	var differing: Array[String] = []
	for id: String in before:
		if signature_of(before[id]) != signature_of(after[id]):
			differing.append(id)
	check(count_of(before) > 0, "the cliff makes faces before the find: %d" % count_of(before))
	print("faces before the find %d, after %d, rooms whose faces differ: %s" % [count_of(before), count_of(after), differing])

func a_find_while_the_faces_task_is_out_makes_the_faces_again() -> void:
	var map: MapCatalogue = cliff()
	var before: Dictionary = faces_now(map)
	var out: Array = faces_out(map)
	var fill: RoomFill = out[0]
	var held: Dictionary = out[1]
	var began: int = Time.get_ticks_msec()
	find_on_the_cliff(map)
	check(Time.get_ticks_msec() - began < STEP_MOST_MS, "a secret found does not wait for the faces task")
	check(fill.face_batch == null and not fill.faces_begun, "a secret found drops the faces task")
	release_pool(held)
	faces_done(fill)
	check(fill.face_batch == null and fill.faces_begun, "the faces are made again after the find")
	the_faces_are_the_fresh_ones(fill, map, "a find with the task out")
	the_cliff_makes_faces(before, faces_now(map))

func a_find_after_the_faces_are_made_leaves_no_stale_face() -> void:
	var map: MapCatalogue = cliff()
	var before: Dictionary = faces_now(map)
	var original: MapOverlay = overlay
	overlay = original.snapshot()
	var first := Semaphore.new()
	var changed := Semaphore.new()
	overlay.look_rule = func(visual: MapOverlay, _map: MapCatalogue, id: String) -> Dictionary:
		if not Threads.main():
			if visual.room_entry("1").has("street_floor"):
				changed.post()
			else:
				first.post()
		return TypedRead.dict_of(visual.looks.call(id)).duplicate(true)
	var out: Array = faces_out(map)
	var fill: RoomFill = out[0]
	overlay.set_room_entry("1", {"street_floor": "cobbles"})
	release_pool(out[1])
	var deadline: int = Time.get_ticks_msec() + RUN_MOST_MS
	while fill.face_batch != null and not FanOut.finished(fill.face_batch.group) and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
	var taken: Array = fill.face_batch.made.duplicate() if fill.face_batch != null else []
	var old: Dictionary = {}
	for made: Dictionary in taken:
		for rows: FaceRows in made.values():
			old[rows.get_instance_id()] = true
	check(not old.is_empty(), "the faces are made and not yet taken: %d" % old.size())
	check(first.try_wait() and not changed.try_wait(), "the first faces use the rule and room data held when queued")
	find_on_the_cliff(map)
	check(fill.face_batch == null and not fill.faces_begun, "a secret found drops the faces already made and not taken")
	faces_done(fill)
	check(changed.try_wait(), "restarted faces read the updated room entry")
	overlay = original
	var stale: int = 0
	for id: String in fill.kept_faces:
		for rows: FaceRows in (fill.kept_faces[id] as Dictionary).values():
			stale += 1 if old.has(rows.get_instance_id()) else 0
	check_eq(stale, 0, "no face made before the find is kept")
	the_faces_are_the_fresh_ones(fill, map, "a find after the faces are made")
	the_cliff_makes_faces(before, faces_now(map))

func kept_answers(fill: RoomFill, id: String, steps: Array) -> int:
	var answered: int = 0
	for side: int in range(4):
		if bool((steps[side] as Dictionary).get("face", false)):
			answered += 1 if fill.face_rows(id, side, Transform3D.IDENTITY, {}, steps[side]) != null else 0
	return answered

func a_resized_room_is_not_given_its_old_face() -> void:
	var map: MapCatalogue = cliff()
	var out: Array = faces_out(map)
	var fill: RoomFill = out[0]
	release_pool(out[1])
	faces_done(fill)
	var id: String = "1"
	var steps: Array = MapRoomView.steps_of(map, overlay, id, map.layout.realised(id), false)[0]
	var before: int = kept_answers(fill, id, steps)
	check(before > 0, "the room's faces are kept: %d" % before)
	var size: Vector2 = map.layout.dims_of(id)
	map.layout.rects.sizes[id] = size * Vector2(0.75, 1.5)
	check_eq(kept_answers(fill, id, steps), 0, "a resized room is not given a face of its old size")
	map.layout.rects.sizes[id] = size
	check_eq(kept_answers(fill, id, steps), before, "the room's own size finds its faces again")

func closing_while_the_faces_task_is_out_waits_for_it() -> void:
	var out: Array = faces_out(cliff())
	var fill: RoomFill = out[0]
	var held: Dictionary = out[1]
	var releaser: Thread = Workers.thread(func() -> void:
		OS.delay_msec(100)
		release_pool(held))
	fill.end_batches()
	check(fill.face_batch == null and fill.dropped_groups.is_empty(), "closing keeps no faces task")
	releaser.wait_to_finish()
	switch_env(PerformanceSwitches.PREPARE_WORLD, "0")
	switch_env(PerformanceSwitches.PREPARE_FACES, "0")
