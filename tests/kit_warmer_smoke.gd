# tier: fast own
extends "res://tests/test_support.gd"

const History := preload("res://src/runtime/render/model_history.gd")
const LayoutOrder := preload("res://tests/layout_order_smoke.gd")

const PATHS_LEAST: int = KitWarmer.IN_FLIGHT_MOST + 4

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

var gem_drafts: Dictionary = {}

func run() -> void:
	history_limits()
	predicted_rooms()
	var paths: Array[String] = kit_paths()
	if paths.size() < PATHS_LEAST:
		skip("only %d of the %d NatureKit files it needs are installed" % [paths.size(), PATHS_LEAST])
		end_test(0)
		return
	var reader := OrderReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var read: Array[String] = paths.filter(func(path: String) -> bool: return KitLoad.requested(path))
	check(read.is_empty(), "no model the warmer is to ask for is read before it asks: %s" % [read])
	await draft_gems(reader)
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
	reader.done = false
	reader.asked.clear()
	await outside_off_the_main_thread(reader)
	reader.done = true
	KitLoad.settle(false)
	reader.done = false
	reader.asked.clear()
	stops_when_reader_closed(paths, reader)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	end_test(0)

func draft_gems(reader: OrderReader) -> void:
	reader.done = true
	var ready: bool = await await_frames_until(func() -> bool:
		KitLoad.poll()
		return HouseKitCrown.warm_gems(gem_drafts, HouseKitCrown.gem_ids(), Time.get_ticks_usec()).is_empty())
	check(ready, "the gem drafts, which the warmer steps beside its queues, are whole")
	var warmer := KitWarmer.new()
	warmer.enabled = true
	warmer.follow(map_with_gems(), MapOverlay.new())
	check(warmer.gems_left.is_empty(), "a map whose gem drafts are whole leaves none to do")
	warmer.gems_left = HouseKitCrown.gem_ids()
	warmer.poll(-1, 0)
	check(not HouseKitCrown.gem_ids().is_empty() and warmer.gems_left.is_empty(), "and one still listed is asked for no more once it is whole")
	KitLoad.settle(false)
	reader.done = false
	reader.asked.clear()

func map_with_gems() -> MapCatalogue:
	var map := MapCatalogue.new()
	map.gem_drafts = gem_drafts
	return map

func stops_when_reader_closed(paths: Array[String], reader: OrderReader) -> void:
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	warmer.follow(map_with_gems(), MapOverlay.new())
	var target: String = paths[paths.size() - 1]
	warmer.files = PackedStringArray([target])
	KitLoad.close()
	warmer.arrive(["1"])
	warmer.poll(-1, KitWarmer.BACKGROUND, ["1"])
	check(reader.asked.is_empty(), "a closed model reader stops KitWarmer from asking for models")
	KitLoad.open()
	warmer.poll(-1, KitWarmer.BACKGROUND, ["1"])
	check(not reader.asked.is_empty(), "once reopened, KitWarmer asks the reader for the queued model")
	reader.done = true
	KitLoad.settle(false)

func kit_paths() -> Array[String]:
	var found: Array[String] = []
	for piece: String in NatureKit.PIECES:
		var path: String = NatureKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path) and not path in found:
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
	var map: MapCatalogue = map_with_gems()
	map.layout = MapLayout.new(map)
	warmer.follow(map, MapOverlay.new())
	var house_file: String = paths[KitWarmer.IN_FLIGHT_MOST + 1]
	var room_file: String = paths[KitWarmer.IN_FLIGHT_MOST + 2]
	map.layout.frames.spaces[&"house"] = {"display": "miniature", "model": house_file}
	map.layout.frames.spaces[&"rooms"] = {"display": "miniature"}
	map.layout.frames.spaces[&"built"] = {"display": "miniature", "model": EntranceModels.BUILT}
	check(warmer.files_of(&"house") == PackedStringArray([house_file]), "the miniature needs its exterior mesh")
	check(warmer.files_of(&"rooms").is_empty() and warmer.files_of(&"built").is_empty(), "rooms with no exterior mesh require no read")
	var window := MapWindow.new()
	check(not window.ladder_waiting(), "an empty window asks for no turn")
	window.local_spaces.spaces_waiting.append(&"house")
	check(window.ladder_waiting(), "a house waiting on its own still gets a turn")
	window.free()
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

func outside_row() -> String:
	var rows: Dictionary = TypedRead.dict_of(JsonFile.fixed(CampOutside.PATH))
	var found: String = ""
	var fewest: int = 0
	for id: String in rows:
		var row: Dictionary = TypedRead.dict(rows, id)
		var count: int = TypedRead.arr(row, "pieces").size()
		var there: bool = TypedRead.arr(row, "pieces").all(func(entry: Variant) -> bool:
			return ResourceLoader.exists(NatureMeshes.model_path(TypedRead.text(TypedRead.dict_of(entry), "piece"))))
		if there and count > 0 and not TypedRead.arr(row, "houses").is_empty() and (found.is_empty() or count < fewest):
			found = id
			fewest = count
	return found

func outside_off_the_main_thread(reader: OrderReader) -> void:
	var id: String = outside_row()
	if id.is_empty():
		print("no small outside with its files installed")
		return
	MiniatureMeshes.kept().erase(id)
	var row: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(CampOutside.PATH)), id)
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	var map: MapCatalogue = map_with_gems()
	map.layout = MapLayout.new(map)
	warmer.follow(map, MapOverlay.new())
	map.layout.frames.spaces[StringName(id)] = {"id": id, "display": "portal", "icon": TypedRead.text(row, "icon")}
	var draft := OutsideDraft.new(id, row)
	draft.threaded = true
	warmer.outside_drafts[StringName(id)] = draft
	check(not warmer.shell_ready(StringName(id)), "a portal with a small outside waits when it is first asked for")
	check(not MiniatureMeshes.has(id), "and the call that asks makes none of its meshes")
	reader.done = true
	var jobs: int = 0
	var ready: bool = false
	for turn: int in range(3000):
		if draft.task < 0:
			KitLoad.poll()
		var before: int = draft.task
		ready = warmer.shell_ready(StringName(id))
		if ready:
			break
		if draft.task >= 0 and draft.task != before:
			jobs += 1
			check(not MiniatureMeshes.has(id), "while a job is out the outside is not said to be ready")
		await process_frame
	check(ready, "the small outside is ready once its files and jobs are in")
	check(jobs >= 2, "its meshes are shaped and laid by jobs (%d)" % jobs)
	if not ready:
		return
	same_as_at_once(id, row, draft)
	warmer.drop_shells()
	check(warmer.outside_drafts.is_empty(), "leaving the map drops the drafts")
	warmer.shell_ready(StringName(id))
	check(warmer.outside_drafts.has(StringName(id)), "asking for the portal again drafts its small outside")
	warmer.drop_shells()
	var ended: bool = await await_frames_until(func() -> bool:
		Workers.collect_let_go()
		return Workers.let_go_out() == 0)
	check(ended, "the jobs of a dropped draft end")

func same_as_at_once(id: String, row: Dictionary, draft: OutsideDraft) -> void:
	var laid: Array = CampOutside.outside_meshes(id, row)
	var direct: Array[Mesh] = MiniatureMeshes.merged(CampOutside.parts_in(row))
	check_eq(laid.size(), direct.size(), "the jobs make as many meshes as the direct way")
	for at: int in range(mini(laid.size(), direct.size())):
		var ours: Mesh = laid[at]
		var theirs: Mesh = ModelMeshes.leveled(direct[at])
		check(GpuReadback.arrays(ours, 0) == GpuReadback.arrays(theirs, 0), "mesh %d has the same arrays either way" % at)
		check(GpuReadback.held_levels(ours as ArrayMesh, 0) == GpuReadback.held_levels(theirs as ArrayMesh, 0), "mesh %d has the same levels either way" % at)
		check(ours.surface_get_material(0) == theirs.surface_get_material(0), "mesh %d has the same material either way" % at)
	for house: OutsideHouse in draft.houses:
		check(OutsideHouse.laid_for(house, house.fitted, house.anchor, house.unseen) == house, "a house poured ahead is the one the portal stands")
		var poured: OutsideHouse = OutsideHouse.laid_for(null, house.fitted, house.anchor, house.unseen)
		check_eq(house.pour.kinds.keys(), poured.pour.kinds.keys(), "a house poured ahead has the same surfaces")
		for kind: String in poured.pour.kinds:
			var ahead: ArrayMesh = house.pour.mesh_of(kind)
			var at_once: ArrayMesh = poured.pour.mesh_of(kind)
			check_eq(ahead.get_surface_count(), at_once.get_surface_count(), "%s is poured the same either way" % kind)
			for surface: int in range(mini(ahead.get_surface_count(), at_once.get_surface_count())):
				check(GpuReadback.arrays(ahead, surface) == GpuReadback.arrays(at_once, surface), "%s has the same arrays either way" % kind)
		check_eq(house.panes.poses, poured.panes.poses, "a house poured ahead has the same panes")

func queued_across_scans(paths: Array[String], reader: OrderReader) -> void:
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	warmer.follow(map_with_gems(), MapOverlay.new())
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
	history.used(test_path("outside.glb"))
	check(history.ranked().size() == History.MODELS and history.ranked().front() == "res://model39", "bounded hot list ranks repeated use first")
	var data: Dictionary = history.snapshot()
	history.restore("pack", data)
	check(history.ranked().front() == "res://model39", "a matching pack restores the hot list")
	history.visit("Elsewhere")
	check(history.ranked().is_empty(), "different areas have separate preferences")
	history.visit("Bree")
	history.restore("changed", data)
	check(history.ranked().is_empty(), "a changed pack discards the old scores")
	history.restore("pack", {"stamp": "pack", "areas": {"Bree".sha256_text(): {"res://bad": [], "other": 1}}})
	check(history.ranked().is_empty(), "malformed history is ignored")
	for i: int in range(20):
		history.visit(str(i))
		history.used("res://model")
	check(history.snapshot().areas.size() == History.AREAS, "old areas are evicted")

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
	preload_rooms.note_memory({"rooms": 1}, {"low": true, "rooms": 1})
	check(preload_rooms.model_route(2).is_empty(), "memory pressure stops prediction")
	window.free()

func priority(paths: Array[String], reader: OrderReader) -> void:
	var history := KitLoad.history()
	history.restore("pack", null)
	history.visit("Bree")
	history.used(paths[5])
	history.used(paths[4])
	var warmer := RoomWarmer.new()
	warmer.enabled = true
	warmer.follow(map_with_gems(), MapOverlay.new())
	warmer.files = PackedStringArray([paths[2], paths[3]])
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
	history.restore("", null)
