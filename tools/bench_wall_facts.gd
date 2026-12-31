extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ROOMS: int = 1536
const REPEAT: int = 3

var catalogue: MapCatalogue
var overlay: MapOverlay
var ids: Array[String] = []
var lock := Mutex.new()
var shared_look: Dictionary = {}

func _initialize() -> void:
	var loaded: BakedMapLoad.Loaded = HeadlessWorld.load(HeadlessWorld.argument("map"), HeadlessWorld.layers())
	if not loaded.error.is_empty():
		push_error(loaded.error)
		quit(1)
		return
	catalogue = loaded.catalogue
	overlay = loaded.overlay
	var all: Array[String] = catalogue.room_table.ids()
	for at: int in range(9000, 9000 + ROOMS):
		ids.append(all[at])
	shared_look = overlay.resolve(catalogue, ids[0])
	print("BENCH rooms=%d processors=%d look_rule=%s looks=%s" % [ids.size(), OS.get_processor_count(), overlay.look_rule.is_valid(), overlay.looks.is_valid()])
	var parts: Dictionary[String, Callable] = {
		"arith": arith, "bare_lock": bare_lock, "copy_look": copy_look, "own_copy": own_copy, "static_call": static_call,
		"row_flag": row_flag, "resolve": resolve, "side_facts": side_facts, "floor_look": floor_look, "own_wear": own_wear,
		"exits": exits, "closure_on": closure_on, "side_pieces": side_pieces, "across": across, "whole": whole}
	for name: String in parts:
		var task: Callable = parts[name]
		for id: String in ids:
			task.call(id)
		var line: String = "BENCH %-12s" % name
		var alone: float = 0.0
		for threads: int in [1, 2, 4, 8, 16, 31]:
			var best: float = INF
			for turn: int in REPEAT:
				var from: int = Time.get_ticks_usec()
				var group: int = WorkerThreadPool.add_group_task(slice.bind(threads, task), threads, threads, true, "bench")
				WorkerThreadPool.wait_for_group_task_completion(group)
				best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
			if threads == 1:
				alone = best
			line += " | %d: %.1f ms x%.1f" % [threads, best, alone / best]
		print(line)
	quit(0)

func slice(index: int, threads: int, task: Callable) -> void:
	for at: int in range(index, ids.size(), threads):
		task.call(ids[at])

func arith(_id: String) -> void:
	var sum: float = 0.0
	for k: int in 3000:
		sum += k * 0.5
	if sum < 0.0:
		print(sum)

func bare_lock(_id: String) -> void:
	for k: int in 200:
		lock.lock()
		lock.unlock()

func copy_look(_id: String) -> void:
	for k: int in 20:
		var _made: Dictionary = shared_look.duplicate(true)

func own_copy(_id: String) -> void:
	var mine: Dictionary = {"a": 1, "b": [1, 2, 3], "c": {"d": 4}}
	for k: int in 40:
		var _made: Dictionary = mine.duplicate(true)

func static_call(_id: String) -> void:
	for k: int in 200:
		var _policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)

func row_flag(id: String) -> void:
	for k: int in 20:
		var _flag: bool = BakedRooms.flag(catalogue, id, "bridge")

func resolve(id: String) -> void:
	for k: int in 4:
		var _look: Dictionary = overlay.resolve(catalogue, id)

func side_facts(id: String) -> void:
	var _known: Array[Dictionary] = KnownWays.side_facts(catalogue, id, DiscoveryPolicy.of(catalogue))

func floor_look(id: String) -> void:
	var _look: Dictionary = RoomMaterials.floor_look(catalogue, overlay, id)

func own_wear(id: String) -> void:
	var _wear: Dictionary = RoomMaterials.own_wear(catalogue, overlay, id, "", false)

func exits(id: String) -> void:
	for k: int in 10:
		var _exits: Dictionary = catalogue.exits_of(id)

func closure_on(id: String) -> void:
	for side: int in range(4):
		var _boundary: Dictionary = KnownExits.closure_on(catalogue, id, side)

func side_pieces(id: String) -> void:
	var known: Array[Dictionary] = KnownWays.side_facts(catalogue, id, DiscoveryPolicy.of(catalogue))
	for side: int in range(4):
		var _pieces: Array[Dictionary] = MapRoomView.side_pieces(catalogue, id, side, known[side]["targets"], true, known[side])

func across(id: String) -> void:
	for side: int in range(4):
		var _worn: Dictionary = RoomMaterials.across_materials(catalogue, overlay, catalogue.layout.beside(id, side))

func whole(id: String) -> void:
	var _walls: RoomWalls = ShellFacts.of(catalogue, overlay, id, null)
