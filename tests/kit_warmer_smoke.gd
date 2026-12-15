# tier: fast
extends "res://tests/test_support.gd"

const History := preload("res://src/runtime/render/model_history.gd")
const LayoutOrder := preload("res://tests/layout_order_smoke.gd")

class RoomWarmer:
	extends KitWarmer

	var files := PackedStringArray()

	func room_files(_id: String) -> PackedStringArray:
		return files

class OrderReader:
	extends KitLoad.Reader

	var asked: Array[String] = []
	var done: bool = false

	func ask(resolved: String) -> bool:
		asked.append(resolved)
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)

func run() -> void:
	history_limits()
	predicted_rooms()
	var paths: Array[String] = kit_paths()
	if paths.size() < KitWarmer.IN_FLIGHT_MOST + 4:
		skip("too few NatureKit files installed")
		end_test(0)
		return
	var reader := OrderReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	priority(paths, reader)
	reader.done = true
	KitLoad.settle(false)
	reader.done = false
	reader.asked.clear()
	queued_across_scans(paths, reader)
	KitLoad.settle(false)
	reader.done = false
	reader.asked.clear()
	rooms_before_the_kit(paths, reader)
	reader.done = true
	KitLoad.settle(false)
	reader.done = false
	reader.asked.clear()
	houses_before_rooms(paths, reader)
	reader.done = true
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	end_test(0)

func kit_paths() -> Array[String]:
	var found: Array[String] = []
	for piece: String in NatureKit.PIECES:
		var path: String = NatureKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path) and not path in found and not NatureMeshes.cached(piece):
			found.append(path)
	return found

func rooms_before_the_kit(paths: Array[String], reader: OrderReader) -> void:
	var warmer := KitWarmer.new()
	warmer.enabled = true
	var room_file: String = paths[paths.size() - 1]
	var swept: Array[String] = paths.slice(0, KitWarmer.IN_FLIGHT_MOST + 1)
	for path: String in swept:
		warmer.want(path)
	warmer.want(room_file, true)
	warmer.want(swept[KitWarmer.IN_FLIGHT_MOST], true)
	warmer.poll()
	var asked: Array[String] = []
	for resolved: String in reader.asked:
		asked.append(resolved)
	check(asked.size() == KitWarmer.IN_FLIGHT_MOST, "the warmer keeps at most %d reads in flight (%d)" % [KitWarmer.IN_FLIGHT_MOST, asked.size()])
	check(asked.size() >= 2 and asked[0] == ModelTextures.resolve(room_file) and asked[1] == ModelTextures.resolve(swept[KitWarmer.IN_FLIGHT_MOST]),
		"a room's files are read before the whole kit's sweep, a swept file a room wants moved up with them (%s)" % str(asked.slice(0, 2)))
	check(str(asked.slice(2)) == str(swept.slice(0, KitWarmer.IN_FLIGHT_MOST - 2).map(func(path: String) -> String: return ModelTextures.resolve(path))),
		"then the kit's sweep in its order")
	check(warmer.busy() == KitWarmer.IN_FLIGHT_MOST + 2, "what is left waits its turn (%d)" % warmer.busy())

func houses_before_rooms(paths: Array[String], reader: OrderReader) -> void:
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	warmer.follow(MapCatalogue.new(), MapOverlay.new())
	var house_file: String = paths[KitWarmer.IN_FLIGHT_MOST + 1]
	var room_file: String = paths[KitWarmer.IN_FLIGHT_MOST + 2]
	warmer.space_files[&"house"] = PackedStringArray([house_file])
	warmer.want(paths[0])
	warmer.files = PackedStringArray([room_file])
	warmer.want(room_file, true)
	warmer.scan([&"house"], ["here"], -1)
	check(not warmer.space_read(&"house"), "a house whose model is not read yet waits")
	warmer.poll()
	check(reader.asked.size() >= 2 and reader.asked[0] == ModelTextures.resolve(house_file) and reader.asked[1] == ModelTextures.resolve(room_file),
		"a house's model is read before the rooms' files and the kit's sweep (%s)" % str(reader.asked.slice(0, 2)))
	reader.done = true
	KitLoad.poll()
	check(warmer.space_read(&"house"), "once its model is in, the house may be placed")

func queued_across_scans(paths: Array[String], reader: OrderReader) -> void:
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	warmer.follow(MapCatalogue.new(), MapOverlay.new())
	var count: int = KitWarmer.IN_FLIGHT_MOST + 3
	var files := PackedStringArray(paths.slice(0, count))
	warmer.files = files
	warmer.arrive(["here"])
	warmer.scan([], ["here"], -1)
	warmer.scan([&"unseen"], ["here"], Time.get_ticks_usec())
	check(warmer.busy() == count, "a repeated or expired scan preserves outstanding arrival reads")
	reader.done = true
	KitLoad.poll()
	warmer.poll()
	check(reader.asked.size() == count, "the files beyond the first batch start when slots open")
	KitLoad.poll()
	warmer.scan([], ["here"], -1)
	check(warmer.busy() == 0, "a completed request stays out of the queue")

func history_limits() -> void:
	var history := History.new()
	history.restore("pack", null)
	history.visit("Bree")
	for i: int in range(40):
		history.used("res://model%d" % i)
	history.used("res://model39")
	history.used("user://outside")
	check(history.ranked().size() == History.MODELS and history.ranked().front() == "res://model39", "bounded hot list ranks repeated use first")
	var data := {"stamp": "pack", "areas": history._areas.duplicate(true)}
	history.restore("pack", data)
	check(history.ranked().front() == "res://model39", "a matching pack restores the hot list")
	history.visit("Elsewhere")
	check(history.ranked().is_empty(), "different areas have separate preferences")
	history.visit("Bree")
	history.restore("changed", data)
	check(history.ranked().is_empty(), "a changed pack discards the old scores")
	history.restore("pack", {"stamp": "pack", "areas": {history._area: {"res://bad": [], "other": 1}}})
	check(history.ranked().is_empty(), "malformed history is ignored")
	for i: int in range(20):
		history.visit(str(i))
		history.used("res://model")
	check(history._areas.size() == History.AREAS, "old areas are evicted")

func predicted_rooms() -> void:
	var window := MapWindow.new()
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "one", Vector3i.ZERO, "FIELD", {"east": "two", "west": "three"})
	LayoutOrder.add_room(map, "two", Vector3i.RIGHT)
	LayoutOrder.add_room(map, "three", Vector3i.LEFT)
	window.catalogue = map
	window.current = "one"
	var preload_rooms: ReachPreload = window.reach_preload
	preload_rooms.reach_enabled = true
	preload_rooms.hint_moves(["two", "three"])
	check_eq(preload_rooms.model_route(1), ["two"], "queued moves lead within the prediction limit")
	preload_rooms.hint_moves(["three"])
	check_eq(preload_rooms.model_route(2), ["three"], "turning discards the previous route")
	preload_rooms._reach_low = true
	check(preload_rooms.model_route(2).is_empty(), "memory pressure stops prediction")
	window.free()

func priority(paths: Array[String], reader: OrderReader) -> void:
	var previous := KitLoad.history
	KitLoad.history = History.new()
	KitLoad.history.restore("pack", null)
	KitLoad.history.visit("Bree")
	KitLoad.history.used(paths[5])
	KitLoad.history.used(paths[4])
	var warmer := KitWarmer.new()
	warmer.enabled = true
	warmer.follow(MapCatalogue.new(), MapOverlay.new())
	warmer._room_paths["next"] = PackedStringArray([paths[2], paths[3]])
	warmer.want(paths[0])
	warmer.want(paths[4])
	warmer.poll(-1, 0)
	check(reader.asked.is_empty(), "no general reads under pressure")
	warmer.want(paths[1], true)
	warmer.poll(-1, KitWarmer.BACKGROUND, ["next"])
	check_eq(reader.asked, [ModelTextures.resolve(paths[1]), ModelTextures.resolve(paths[2])], "immediate room then route, with capacity reserved")
	reader.done = true
	KitLoad.poll()
	reader.done = false
	reader.asked.clear()
	warmer.poll(-1, KitWarmer.BACKGROUND, [])
	check_eq(reader.asked, [ModelTextures.resolve(paths[4]), ModelTextures.resolve(paths[0])], "after turning, only queued hot models then the sweep")
	check(warmer.hot_reads == 1 and warmer.route_reads == 1, "read priority counters count starts once")
	KitLoad.history = previous
