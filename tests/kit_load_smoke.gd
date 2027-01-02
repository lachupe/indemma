# tier: fast
extends "res://tests/test_support.gd"

class ThreadNote:
	extends ResourceFormatLoader

	var threads: Dictionary[String, int] = {}
	var lock := Mutex.new()

	func _get_recognized_extensions() -> PackedStringArray:
		return ["threadnote"]

	func _handles_type(_type: StringName) -> bool:
		return true

	func _get_resource_type(path: String) -> String:
		return "Resource" if path.get_extension() == "threadnote" else ""

	func _exists(_path: String) -> bool:
		return true

	func _load(path: String, _original: String, _sub_threads: bool, _cache_mode: int) -> Variant:
		lock.lock()
		threads[path] = OS.get_thread_caller_id()
		lock.unlock()
		return Resource.new()

class HeldReader:
	extends KitLoad.Reader

	var asked: Dictionary[String, bool] = {}
	var done: bool = false
	var ready: String = ""
	var waited: int = 0

	func ask(resolved: String) -> bool:
		asked[resolved] = true
		return true

	func status(resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done or resolved == ready else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		if not done and resolved != ready:
			waited += 1
		return ResourceLoader.load(resolved)

class RefusingReader:
	extends KitLoad.Reader

	func ask(_resolved: String) -> bool:
		return false

	func ask_after(_resolved: String) -> bool:
		return false

class FailingReader:
	extends KitLoad.Reader

	var asked: Dictionary[String, int] = {}

	func ask(resolved: String) -> bool:
		asked[resolved] = int(asked.get(resolved, 0)) + 1
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_FAILED

	func take(_resolved: String) -> Resource:
		return null

class KeptReader:
	extends KitLoad.Reader

	var later: Dictionary[String, bool] = {}
	var hurried: Dictionary[String, bool] = {}

	func ask(_resolved: String) -> bool:
		return true

	func ask_after(resolved: String) -> bool:
		later[resolved] = true
		return true

	func hurry(resolved: String) -> void:
		hurried[resolved] = true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)

class CountingReader:
	extends KitLoad.Reader

	var asked: Array[String] = []

	func ask(resolved: String) -> bool:
		asked.append(resolved)
		return true

	func ask_after(resolved: String) -> bool:
		asked.append(resolved)
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)

const MISSING: String = "res://assets/no-such-kit/none.glb"
const ANIMATED: String = "res://assets/creatures/tripo/Snake_Tripo.glb"
const FRAMES_MOST_S: float = 60.0
const BODY_SOURCES: Array[String] = ["res://data/mobs/made_for.json", "res://data/mobs/notables.json",
	"res://data/mobs/mobs.json", "res://data/mobs/zone_models.json", "res://data/races.json"]
const POLLS_MOST: int = 10000

var failed: bool = false

func rooms_registered_after_their_files(reader: HeldReader) -> void:
	reader.done = false
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var path: String = unread_model()
	if path.is_empty():
		skip("every model with a stand-in is in already")
		return
	var window: MapWindow = built_window(room_map())
	var view := MapRoomView.new()
	view.id = "ahead"
	view.rung = RoomRung.PROPS
	var piece := MeshInstance3D.new()
	piece.mesh = KitLoad.stand_in_mesh(path)
	view.add_child(piece)
	KitLoad.ask(path)
	reader.done = true
	var polls: int = 0
	while KitLoad.in_flight() > 0 and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	window.add_child(view)
	window.stand_in_renew.step(-1)
	check(not view.id in window.pending, "a room built ahead is not rebuilt while the window does not stand for it")
	check(window.stand_in_renew.waiting() > 0, "a room built ahead whose stand-ins' files are in stays waiting until the window stands for it (%s)" % path)
	window.views[view.id] = view
	window.stand_in_renew.step(-1)
	check(view.id in window.pending, "a room built ahead is built again once the window stands for it, its files already in")
	check(window.stand_in_renew.waiting() == 0, "a renewed room waits no more")
	window.views.erase(view.id)
	window.free()

func run() -> void:
	mobile_shadow_meshes()
	await models_listed_and_loaded()
	await animated_read_never_waited()
	check(not KitLoad.threaded(), "no reads on the loader's threads under the headless display (INDEMMA_KIT_WARM unset)")
	check(KitLoad.mode == KitLoad.Mode.OFFLINE, "headless tools and tests read at once")
	check(KitLoad.scene(MISSING) == null, "a missing file gives null")
	var pieces: Array[String] = nature_pieces()
	if pieces.is_empty():
		skip("no NatureKit piece installed")
		end_test(0)
		return
	props_ready_independently()
	offline_reads(pieces[0])
	var early: Dictionary[String, AABB] = made_offline(pieces)
	var reader := HeldReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	never_waits(pieces, reader)
	var learnt: Dictionary = {}
	var held: Dictionary = facts_from_stand_in(learnt)
	var side_kits := SideKitDraw.new()
	var side_walls: Dictionary[String, Dictionary] = side_kit_walls()
	side_kit_materials(side_kits, side_walls, true)
	var mirrored: Dictionary = mirrored_from_stand_ins()
	late_equals_early(pieces, reader, early)
	mirrored_renewed_by_models(mirrored)
	facts_dropped_when_model_arrives(held, learnt)
	side_kit_materials(side_kits, side_walls, false)
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	rooms_late_equal_early(reader)
	whole_rooms_watched(reader)
	KitLoad.settle(false)
	rooms_registered_after_their_files(reader)
	KitLoad.settle(false)
	failed_read_retried_once()
	KitLoad.settle(false)
	models_for_closed_windows_dropped()
	KitLoad.settle(false)
	kept_models_never_released()
	KitLoad.settle(false)
	idle_polls_repeat_no_work()
	reads_after_ready_counted()
	saved_figures_kept()
	KitLoad.close()
	land_bound_before_its_pictures()
	KitLoad.close()
	a_replaced_window_keeps_the_reads()
	KitLoad.close()
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	await reads_beside_a_busy_pool()
	await reader_reopened_for_a_session()
	refused_reads_told()
	await forgotten_reads_dropped()
	missing_picture_left_empty()
	late_reads_watched()
	await rig_pool_reads_through_kit_load()
	pool_reads_load_where_they_may()
	end_test(1 if failed else 0)

func pool_reads_load_where_they_may() -> void:
	var in_group := test_path("in_group.threadnote")
	var in_task := test_path("in_task.threadnote")
	var note := ThreadNote.new()
	ResourceLoader.add_resource_format_loader(note)
	var ran: Dictionary[String, int] = {}
	var read := func(path: String) -> void:
		ran[path] = OS.get_thread_caller_id()
		KitLoad.loaded(path)
	var group: int = WorkerThreadPool.add_group_task(func(_index: int) -> void: read.call(in_group), 1)
	WorkerThreadPool.wait_for_group_task_completion(group)
	var task: int = WorkerThreadPool.add_task(read.bind(in_task))
	WorkerThreadPool.wait_for_task_completion(task)
	ResourceLoader.remove_resource_format_loader(note)
	check_eq(note.threads.size(), 2, "both pool reads reach the loader")
	check_eq(note.threads.get(in_group, -1), ran.get(in_group, -2),
		"a group task reads on its own pool thread: a thread of its own per read hangs a windowed game whose whole pool waits")
	check(note.threads.get(in_task, -1) != ran.get(in_task, -2),
		"a single pool task reads on a thread of its own, which leaves no object behind")

func land_bound_before_its_pictures() -> void:
	var pictures: PackedStringArray = LandMaterials.pictures()
	for path: String in pictures:
		if not ResourceLoader.exists(path) or ResourceLoader.has_cached(ModelTextures.resolve(path)):
			skip("a land picture is missing or already in memory")
			return
	var reader := HeldReader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	for path: String in pictures:
		KitLoad.keep(path)
	var material := ShaderMaterial.new()
	var ring: Array[ShaderMaterial] = [material]
	LandMaterials.bind(ring)
	reader.done = true
	var polls: int = 0
	while KitLoad.in_flight() > 0 and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	check(material.get_shader_parameter(&"land_look") is Texture2DArray, "land bound while its pictures are still queued gets the look array once it arrives")
	if LandMaterials.pictures().size() > 1:
		check(material.get_shader_parameter(&"land_slope") is Texture2DArray, "and the slope array")

func a_replaced_window_keeps_the_reads() -> void:
	var path: String = uncached("res://assets/")
	if path.is_empty():
		skip("every model file is in memory already")
		return
	var reader := HeldReader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var window := MapWindow.new()
	root.add_child(window)
	var called: Array[Resource] = []
	KitLoad.late(path, func(real: Resource) -> void: called.append(real))
	window.free()
	reader.done = true
	var polls: int = 0
	while KitLoad.in_flight() > 0 and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	check(called.size() == 1 and called[0] != null, "a window replaced while a file is being read: who waited for it still gets it")

func uncached(prefix: String) -> String:
	for path: String in ModelPreload.model_files():
		if path.begins_with(prefix) and not ResourceLoader.has_cached(path) and not ResourceLoader.has_cached(ModelTextures.resolve(path)):
			return path
	return ""

func reader_reopened_for_a_session() -> void:
	var path: String = uncached("res://assets/")
	if path.is_empty():
		skip("every model file is in memory already")
		return
	var was: KitLoad.Reader = KitLoad.reader
	var reader := KitLoad.Reader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	KitLoad.close()
	var failed_before: float = KitLoad.counts()["failed"]
	check(not KitLoad.ask(path), "a closed reader takes no ask")
	check_eq(KitLoad.counts()["failed"] - failed_before, 1.0, "the refused ask is counted as a failure")
	check(not KitLoad.keep(path), "a refused resource stays failed when added to the preload list")
	check_eq(KitLoad.kept_in(), Vector2i.ONE, "a prior failure completes its kept path")
	KitLoad.open()
	check_eq(KitLoad.kept_in(), Vector2i(0, 1), "reopening the reader removes the failure from progress")
	check(not KitLoad.failed(path), "a new session forgets the last session's failures")
	check(KitLoad.ask(path), "a new session's open() lets the reader read again (re-review N3)")
	check(await await_frames_until(func() -> bool:
		KitLoad.poll()
		return KitLoad.has(path), FRAMES_MOST_S), "the file asked in the new session arrives (%s)" % path)
	check(not KitLoad.failed(path), "and is no failure")
	check_eq(KitLoad.kept_in(), Vector2i.ONE, "a successful retry completes the same entry")
	KitLoad.close()
	check(await await_frames_until(func() -> bool: return not KitLoad.reading(), FRAMES_MOST_S), "the reader ends")
	check(reader.join(), "the idle reader is joined")
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was

func refused_reads_told() -> void:
	var paths: Array[String] = []
	for file: String in ModelPreload.model_files():
		if file.begins_with("res://assets/") and not ResourceLoader.has_cached(file) and not ResourceLoader.has_cached(ModelTextures.resolve(file)):
			paths.append(file)
		if paths.size() == 2:
			break
	if paths.size() < 2:
		skip("fewer than two files not in memory yet")
		return
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.close()
	KitLoad.open()
	KitLoad.reader = RefusingReader.new()
	KitLoad.mode = KitLoad.Mode.PLAY
	var heard: Array[Resource] = []
	KitLoad.late(paths[0], func(got: Resource) -> void: heard.append(got))
	check_eq(heard, [null], "a caller waiting on a read the reader refuses hears it once")
	check_eq(KitLoad.pending(), 0, "and nothing stays pending")
	var told: Array[String] = []
	KitLoad.when_in(PackedStringArray([paths[1]]), func() -> void: told.append("in"), func() -> void: told.append("failed"))
	check_eq(told, ["failed"], "a caller waiting for all of its files hears the refusal once")
	check_eq(KitLoad.pending(), 0, "and leaves nothing pending")
	KitLoad.open()
	KitLoad.close()
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was

func forgotten_reads_dropped() -> void:
	var path: String = uncached("res://assets/")
	if path.is_empty():
		skip("every model file is in memory already")
		return
	var resolved: String = ModelTextures.resolve(path)
	var reader := KitLoad.Reader.new()
	check(reader.ask(resolved), "the reader takes the read")
	check(await await_frames_until(func() -> bool:
		return reader.status(resolved) != ResourceLoader.THREAD_LOAD_IN_PROGRESS, FRAMES_MOST_S), "the read ends")
	reader.forget()
	check_eq(reader.status(resolved), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "a finished read nobody keeps is forgotten with the others")
	check(await await_frames_until(func() -> bool: return reader.idle(), FRAMES_MOST_S), "the reader ends")
	check(reader.stop(), "and is joined")

func missing_picture_left_empty() -> void:
	var was: KitLoad.Mode = KitLoad.mode
	KitLoad.mode = KitLoad.Mode.PLAY
	var material := StandardMaterial3D.new()
	KitLoad.into(material, &"albedo_texture", "res://assets/no-such-kit/none.webp")
	check(material.albedo_texture == null, "a picture that is not installed leaves the slot empty, as offline")
	KitLoad.mode = was

func late_reads_watched() -> void:
	var path: String = uncached("res://assets/")
	if path.is_empty():
		skip("every model file is in memory already")
		return
	KitLoad.close()
	KitLoad.open()
	var monitor := StartupMonitor.new()
	monitor.log_path = ""
	monitor.start_run("")
	var before: float = KitLoad.counts()["after_ready"]
	KitLoad.models_ready(PackedStringArray([path]), monitor.note_late_read)
	KitLoad.watch_reads()
	check_eq(KitLoad.counts()["after_ready"], before, "nothing read after the step: nothing counted")
	var got: Resource = ResourceLoader.load(path)
	KitLoad.watch_reads()
	check(got != null, "the file is read past KitLoad (%s)" % path)
	check_eq(KitLoad.counts()["after_ready"], before + 1.0, "a model file read by anyone after the step is counted")
	check_eq(monitor.models_late(), 1, "and goes to the startup monitor's line")
	KitLoad.watch_reads()
	check_eq(KitLoad.counts()["after_ready"], before + 1.0, "a file read after the step is counted once")
	got = null
	KitLoad.close()

func rig_pool_reads_through_kit_load() -> void:
	var body: String = uncached("res://assets/creatures/")
	if body.is_empty():
		skip("every body is in memory already")
		return
	var was: KitLoad.Reader = KitLoad.reader
	var reader := KitLoad.Reader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	KitLoad.open()
	var holder := Node3D.new()
	root.add_child(holder)
	var pool := RigPool.new()
	pool.holder = holder
	pool.spread = true
	check(pool.first_use(body), "a body not in memory is a first use (%s)" % body)
	pool.want(body)
	pool.step(false)
	check(KitLoad.requested(body), "the pool asks KitLoad's reader for the body (FIX.1198)")
	var frame: int = Engine.get_process_frames()
	pool.close()
	check_eq(Engine.get_process_frames(), frame, "the pool closes without a main-loop turn while its body is read")
	var missing := RigPool.new()
	missing.holder = holder
	missing.spread = true
	missing.want(MISSING)
	missing.step(false)
	check(not missing.busy(), "a body file that does not exist is given up at once, no hang")
	check(not missing.first_use(MISSING), "and its figures are built without the pool")
	missing.close()
	KitLoad.close()
	check(await await_frames_until(func() -> bool: return not KitLoad.reading(), FRAMES_MOST_S), "the reader ends")
	check(reader.join(), "the idle reader is joined")
	var held := HeldReader.new()
	KitLoad.reader = held
	KitLoad.open()
	var slow := RigPool.new()
	slow.holder = holder
	slow.spread = true
	slow.want(body)
	var steps: int = 0
	while slow.busy() and steps <= BodyMaking.LOAD_FRAMES + 2:
		slow.step(false)
		steps += 1
	check(not slow.busy() and steps > BodyMaking.LOAD_FRAMES, "a body that never arrives is given up after LOAD_FRAMES (%d steps)" % steps)
	slow.close()
	KitLoad.close()
	holder.free()
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was

func nature_pieces() -> Array[String]:
	var found: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for piece: String in NatureKit.PIECES:
		var path: String = NatureKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path) and not seen.has(path):
			seen[path] = true
			found.append(piece)
	return found

func offline_reads(piece: String) -> void:
	var path: String = NatureKit.path_of(piece)
	var before: Dictionary = KitLoad.counts()
	var scene: PackedScene = KitLoad.scene(path)
	check(scene != null and not KitLoad.is_stand_in(scene), "%s: OFFLINE gives the real scene at once" % piece)
	check_eq(int(KitLoad.counts()["read"]) - int(before["read"]), 1, "%s: read at once, counted" % piece)
	var called: Array[Resource] = []
	KitLoad.late(path, func(real: Resource) -> void: called.append(real))
	check(called.size() == 1 and called[0] == scene, "%s: late() calls at once where the file is in" % piece)

func made_offline(pieces: Array[String]) -> Dictionary[String, AABB]:
	NatureMeshes.forget_made()
	var found: Dictionary[String, AABB] = {}
	for piece: String in pieces:
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh != null:
			found[piece] = mesh.get_aabb()
	NatureMeshes.forget_made()
	return found

func never_waits(pieces: Array[String], reader: HeldReader) -> void:
	var before: Dictionary = KitLoad.counts()
	for piece: String in pieces:
		var mesh: Mesh = NatureMeshes.mesh(piece)
		check(mesh != null, "%s: a mesh while its file is being read" % piece)
		check(not ResourceLoader.has_cached(ModelTextures.resolve(NatureKit.path_of(piece))) or not ModelMeshes.is_stand_in(mesh),
			"%s: a stand-in only for a file not in" % piece)
	for family: String in WallKits.packs():
		for piece: String in CaveKit.PIECES:
			var path: String = CaveKit.path_of(piece, family)
			if not path.is_empty() and ResourceLoader.exists(path):
				check(CaveKit.mesh(piece, family) != null, "cave %s/%s: a mesh while its file is being read" % [family, piece])
	if ResourceLoader.exists(WallKits.plain_leaf().path):
		check(CaveKit.door_leaf() != null, "the door leaf: a mesh while its file is being read")
	if TownKit.available():
		for piece: String in TownKit.PIECES:
			var path: String = TownKit.path_of(piece)
			if not path.is_empty() and ResourceLoader.exists(path):
				check(TownKit.mesh(piece) != null, "town %s: a mesh while its file is being read" % piece)
	for look: String in WallPieces.MODELS:
		for piece: String in WallPieces.PIECES:
			check(WallPieces.mesh(piece, look) != null, "wall piece %s/%s: a mesh while its file is being read" % [look, piece])
	var holder := Node3D.new()
	var misses: int = KitLoad.play_stats()["model_misses"]
	var placed: Node = KitLoad.instance(NatureKit.path_of(pieces[0]), holder)
	check(placed != null and KitLoad.is_stand_in(KitLoad.scene(NatureKit.path_of(pieces[0]))), "instance(): the stand-in placed at once")
	check_eq(KitLoad.play_stats()["model_misses"], misses + 2, "repeat misses count even with one shared stand-in")
	var after: Dictionary = KitLoad.counts()
	check_eq(reader.waited, 0, "the reader was never waited on")
	check_eq(int(after["read"]) - int(before["read"]), 0, "no file read on the main thread in play")
	check(int(after["stand_ins"]) > int(before["stand_ins"]), "stand-ins were handed")
	check(KitLoad.pending() > 0 and ModelMeshes.waiting() > 0, "the replacements wait for their files")
	check(not reader.asked.is_empty(), "every file handed as a stand-in was asked for")
	check(KitLoad.scene(MISSING) == null, "a missing file gives null in play too")
	holder.set_meta(&"placed", placed)
	set_meta(&"holder", holder)

func facts_from_stand_in(learnt: Dictionary) -> Dictionary:
	var path: String = unread_model()
	var held: Dictionary = {"path": path, "cache": {}}
	if path.is_empty():
		check(false, "no model is unread to learn a fact from a stand-in")
		return held
	var cache: Dictionary = held["cache"]
	var key: String = "fact|" + path
	var make: Callable = func() -> Mesh:
		KitLoad.scene(path)
		return KitLoad.stand_in_mesh(path)
	var mesh: Mesh = ModelMeshes.keep(cache, key, make, func(gone: String) -> void: learnt.erase(gone))
	check(ModelMeshes.is_stand_in(mesh), "a mesh made while its file is read is a stand-in")
	learnt[key] = {"palette": false}
	return held

func mirrored_from_stand_ins() -> Dictionary:
	var held: Dictionary = {}
	var flights: Array[String] = NatureKit.way_pieces("stairs", "stone")
	flights.append_array(NatureKit.way_pieces("stairs", "wood"))
	for piece: String in flights:
		if ModelMeshes.is_stand_in(NatureMeshes.mesh(piece)):
			var node: MeshInstance3D = RoomWaysBuilder.way_model(piece, false, Grid.LEVEL_HEIGHT, WayShape.size("stairs"))
			check(ModelMeshes.is_stand_in(node.mesh), "%s: the mirrored flight made while its file is read is a stand-in" % piece)
			held["flight"] = [piece, node.mesh]
			node.free()
			break
	var corner: String = BridgeModel.CORNER_PIECES[0]
	if ModelMeshes.is_stand_in(NatureMeshes.mesh(corner)):
		var deck: Node3D = BridgeModel.make_corner(corner, -1)
		var drawn: MeshInstance3D = deck.get_child(0) as MeshInstance3D
		check(ModelMeshes.is_stand_in(drawn.mesh), "the mirrored corner made while its file is read is a stand-in")
		held["corner"] = [corner, drawn.mesh]
		deck.free()
	return held

func mirrored_renewed_by_models(held: Dictionary) -> void:
	if held.has("flight"):
		var piece: String = (held["flight"] as Array)[0]
		var node: MeshInstance3D = RoomWaysBuilder.way_model(piece, false, Grid.LEVEL_HEIGHT, WayShape.size("stairs"))
		check(node.mesh != (held["flight"] as Array)[1] and not ModelMeshes.is_stand_in(node.mesh), "%s: the mirrored flight is the real model once its file came" % piece)
		node.free()
	if held.has("corner"):
		var deck: Node3D = BridgeModel.make_corner((held["corner"] as Array)[0], -1)
		var drawn: MeshInstance3D = deck.get_child(0) as MeshInstance3D
		check(drawn.mesh != (held["corner"] as Array)[1] and not ModelMeshes.is_stand_in(drawn.mesh), "the mirrored corner is the real model once its file came")
		deck.free()

func facts_dropped_when_model_arrives(held: Dictionary, learnt: Dictionary) -> void:
	if str(held["path"]).is_empty():
		return
	var key: String = "fact|" + str(held["path"])
	check(not learnt.has(key) and not (held["cache"] as Dictionary).has(key),
		"a fact learnt from a stand-in is dropped with it when the model arrives, so the next one reads the real mesh")

func late_equals_early(pieces: Array[String], reader: HeldReader, early: Dictionary[String, AABB]) -> void:
	reader.done = true
	var polls: int = 0
	while (KitLoad.pending() > 0 or KitLoad.in_flight() > 0) and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	check_eq(KitLoad.pending(), 0, "every replacement delivered")
	check_eq(ModelMeshes.waiting(), 0, "the memo keeps no mesh made of a stand-in")
	for piece: String in pieces:
		var mesh: Mesh = NatureMeshes.mesh(piece)
		check(mesh != null and not ModelMeshes.is_stand_in(mesh), "%s: the real mesh after its file came" % piece)
		if mesh != null and early.has(piece):
			check(mesh.get_aabb().is_equal_approx(early[piece]), "%s: late equals early (%s, %s)" % [piece, mesh.get_aabb(), early[piece]])
	var holder: Node3D = get_meta(&"holder")
	check_eq(holder.get_child_count(), 1, "instance(): one node after the swap")
	var swapped: Node = holder.get_child(0) if holder.get_child_count() > 0 else null
	check(swapped != null and swapped != holder.get_meta(&"placed"), "instance(): the stand-in node replaced by the real one")
	holder.free()

func side_kit_walls() -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for family: String in WallKits.packs():
		var path: String = CaveKit.path_of("wall", family)
		if not path.is_empty() and ResourceLoader.exists(path):
			found["kit:%s/wall" % family] = {"path": path}
	return found

func side_kit_materials(kits: SideKitDraw, walls: Dictionary[String, Dictionary], early: bool) -> void:
	for mesh_name: String in walls:
		var shape: Mesh = kits.mesh_of(mesh_name, walls[mesh_name])
		var drawn: ShaderMaterial = kits.material_of(shape, mesh_name, [], 1, walls[mesh_name]) if shape != null else null
		if early:
			check(drawn != null, "side kit %s: a material while its file is being read" % mesh_name)
			continue
		check(shape != null and not ModelMeshes.is_stand_in(shape), "side kit %s: the real mesh after its file came" % mesh_name)
		if shape == null or drawn == null:
			continue
		var rock := shape.surface_get_material(0) as StandardMaterial3D
		for surface: int in range(shape.get_surface_count()):
			var candidate := shape.surface_get_material(surface) as StandardMaterial3D
			if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
				rock = candidate
				break
		var own: Texture2D = rock.albedo_texture if rock != null else null
		check(drawn.get_shader_parameter("source_texture") == own,
			"side kit %s: drawn in its file's own stone once the file is in (%s), not the stand-in's" % [mesh_name, own.resource_path if own != null else "none"])

const TERRAINS: Array[String] = ["FOREST", "FIELD", "HILLS", "MOUNTAINS", "BRUSH", "CITY", "INDOORS", "CAVERN", "TUNNEL", "SHALLOW", "ROAD"]
const RENEW_ROUNDS: int = 6

func room_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	for i: int in range(TERRAINS.size()):
		var exits: Dictionary = {}
		if i > 0:
			exits["west"] = {"flags": ["EXIT"], "outgoing": [str(i - 1)], "door_name": "", "door_flags": [], "fields": {}}
		if i < TERRAINS.size() - 1:
			exits["east"] = {"flags": ["EXIT"], "outgoing": [str(i + 1)], "door_name": "", "door_flags": [], "fields": {}}
		map.index_room({"room_id": str(i), "server_id": "", "name": "Room %d" % i, "attributes": {},
			"map_position_enu": [i, 0, 0], "fields": {"terrain": [TERRAINS[i]], "description": ["Trees and rocks and a house."]},
			"exits": exits})
	return map

func built_window(map: MapCatalogue) -> MapWindow:
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, MapOverlay.new(), "0")
	window.settle_now()
	return window

func signature(window: MapWindow) -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	for id: String in window.views:
		var rows: Array[String] = []
		for node: Node in (window.views[id] as Node).find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = null
			var count: int = 1
			if node is MeshInstance3D:
				mesh = (node as MeshInstance3D).mesh
			elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
				mesh = (node as MultiMeshInstance3D).multimesh.mesh
				count = (node as MultiMeshInstance3D).multimesh.instance_count
			if mesh == null:
				continue
			var at: Vector3 = (node as Node3D).global_transform.origin.snappedf(0.01)
			var box: AABB = mesh.get_aabb()
			rows.append("%s %s %s %s %d %d %s" % [node.get_class(), at, box.position.snappedf(0.01), box.size.snappedf(0.01), mesh.get_surface_count(), count,
				drawn_in((node as GeometryInstance3D).material_override)])
		rows.sort()
		found[id] = rows
	return found

func drawn_in(material: Material) -> String:
	var shaded := material as ShaderMaterial
	if shaded != null:
		var picture: Variant = shaded.get_shader_parameter("source_texture")
		return "%s:%s" % [shaded.shader.resource_path.get_file() if shaded.shader != null else "-",
			(picture as Texture2D).resource_path.get_file() if picture is Texture2D else "-"]
	var plain := material as BaseMaterial3D
	if plain != null:
		return "plain:%s" % (plain.albedo_texture.resource_path.get_file() if plain.albedo_texture != null else "-")
	return "own"

func rooms_late_equal_early(reader: HeldReader) -> void:
	var map: MapCatalogue = room_map()
	ModelMeshes.forget("")
	var early_window: MapWindow = built_window(map)
	var early: Dictionary[String, Array] = signature(early_window)
	early_window.free()
	ModelMeshes.forget("")
	reader.done = false
	reader.waited = 0
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var before: Dictionary = KitLoad.counts()
	var window: MapWindow = built_window(map)
	check_eq(reader.waited, 0, "rooms: the reader was never waited on while the window was built")
	check(not ModelMeshes.under(window).is_empty() or int(KitLoad.counts()["stand_ins"]) == int(before["stand_ins"]),
		"rooms: a room built while its files are read holds stand-ins")
	reader.done = true
	for _round: int in range(RENEW_ROUNDS):
		KitLoad.settle()
		window.settle_now()
		if ModelMeshes.under(window).is_empty() and KitLoad.pending() == 0:
			break
	check_eq(KitLoad.pending(), 0, "rooms: every replacement delivered")
	check_eq(Array(ModelMeshes.under(window)), [], "rooms: nothing in the window is a stand-in once its files are in")
	var late: Dictionary[String, Array] = signature(window)
	var late_rooms: Array = late.keys()
	var early_rooms: Array = early.keys()
	late_rooms.sort()
	early_rooms.sort()
	check_eq(late_rooms, early_rooms, "rooms: the same rooms late as early (a room built again stands last in the window)")
	for id: String in early:
		if late.has(id):
			var only_early: Array = (early[id] as Array).filter(func(row: String) -> bool: return not row in late[id])
			var only_late: Array = (late[id] as Array).filter(func(row: String) -> bool: return not row in early[id])
			check(late[id] == early[id], "room %s (%s): late equals early, every piece real with the same bounds and drawn in the same materials (%d pieces early, %d late; early only %s; late only %s)" % [
				id, TERRAINS[int(id)], (early[id] as Array).size(), (late[id] as Array).size(), only_early.slice(0, 3), only_late.slice(0, 3)])
	window.free()

func unread_model() -> String:
	var read: Variant = JsonFile.read(KitLoad.RECORD)
	var models: Dictionary = (read as Dictionary).get("models", {}) if read is Dictionary else {}
	for path: Variant in models:
		if ResourceLoader.exists(str(path)) and not KitLoad.has(str(path)):
			return str(path)
	return ""

func whole_rooms_watched(reader: HeldReader) -> void:
	reader.done = false
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var path: String = unread_model()
	if path.is_empty():
		skip("every model with a stand-in is in already")
		return
	var window: MapWindow = built_window(room_map())
	var view := MapRoomView.new()
	view.id = "whole"
	view.rung = RoomRung.NONE
	window.add_child(view)
	window.stand_in_renew.step(-1)
	KitLoad.ask(path)
	var piece := MeshInstance3D.new()
	piece.mesh = KitLoad.stand_in_mesh(path)
	view.add_child(piece)
	view.rung = RoomRung.PROPS
	var before: int = KitLoad.pending()
	window.stand_in_renew.step(-1)
	check(KitLoad.pending() > before, "a room built in steps: the stand-ins its finish laid are waited on once it is whole (%s)" % path)
	window.views[view.id] = view
	reader.done = true
	KitLoad.settle()
	check(view.id in window.pending, "a room built in steps is built again once the files of its stand-ins are in")
	window.views.erase(view.id)
	window.free()

func failed_read_retried_once() -> void:
	var path: String = unread_model()
	if path.is_empty():
		skip("every model with a stand-in is in already")
		return
	var reader := FailingReader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var before: Dictionary = KitLoad.counts()
	var shape: Mesh = KitLoad.stand_in_mesh(path)
	var standing: PackedScene = KitLoad.scene(path)
	var called: Array[Resource] = []
	KitLoad.late(path, func(real: Resource) -> void: called.append(real))
	var polls: int = 0
	while KitLoad.in_flight() > 0 and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	var resolved: String = ModelTextures.resolve(path)
	var after: Dictionary = KitLoad.counts()
	check_eq(int(reader.asked.get(resolved, 0)), 2, "a file that fails to read is asked again once, then no more (%s)" % path)
	check_eq(int(after["failed"]) - int(before["failed"]), 1, "a read failed twice is one failure")
	check_eq(int(after["retried"]) - int(before["retried"]), 1, "it was retried once")
	check(standing != null and KitLoad.is_stand_in(standing), "its stand-in stands while it is read")
	check(KitLoad.is_stand_in(KitLoad.scene(path)), "after the failure its stand-in stays")
	check(shape != null and KitLoad.stand_in_mesh(path) != null and KitLoad.stand_in_mesh(path).get_aabb() == shape.get_aabb(), "the stand-in keeps its record's shape")
	KitLoad.ask(path)
	check_eq(int(reader.asked.get(resolved, 0)), 2, "a failed file is not asked again")

func models_for_closed_windows_dropped() -> void:
	var path: String = unread_model()
	if path.is_empty():
		skip("every model with a stand-in is in already")
		return
	var reader := HeldReader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var closed := Node3D.new()
	var open := Node3D.new()
	var gone: Node = KitLoad.instance(path, closed)
	var kept: Node = KitLoad.instance(path, open)
	check(gone != null and kept != null and KitLoad.is_stand_in(KitLoad.scene(path)), "both stand-ins stand while %s is read" % path)
	var told: Array[Object] = []
	var tell := func(held: Object, _real: Resource) -> void: told.append(held)
	KitLoad.late_for(closed, path, tell)
	KitLoad.late_for(open, path, tell)
	closed.free()
	reader.done = true
	var polls: int = 0
	while KitLoad.pending() > 0 and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	check(told.size() == 1 and told[0] == open, "a model that arrives after its window closed is given to nobody, the open one gets it")
	check(not is_instance_valid(kept) or kept.is_queued_for_deletion(), "the open window's stand-in is replaced")
	check_eq(open.get_child_count(), 1, "by one model")
	open.free()

func kept_models_never_released() -> void:
	var paths: Array[String] = []
	var read: Variant = JsonFile.read(KitLoad.RECORD)
	for path: Variant in ((read as Dictionary).get("models", {}) if read is Dictionary else {}):
		if ResourceLoader.exists(str(path)) and not KitLoad.has(str(path)):
			paths.append(str(path))
		if paths.size() == 2:
			break
	if paths.size() < 2:
		skip("fewer than two models not in memory yet")
		return
	var reader := KeptReader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var kept: String = paths[0]
	var other: String = paths[1]
	check(KitLoad.keep(kept), "a placed model is asked for at start")
	check(KitLoad.keep(kept), "another request for the same queued model is accepted")
	check_eq(KitLoad.kept_in(), Vector2i(0, 1), "a queued model has one unfinished entry")
	check(reader.later.has(ModelTextures.resolve(kept)), "a kept model is read after what the rooms ask for")
	KitLoad.ask(kept)
	check(reader.hurried.has(ModelTextures.resolve(kept)), "a room asking for a kept model still queued moves it to the front")
	KitLoad.ask(other)
	var polls: int = 0
	while KitLoad.in_flight() > 0 and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	check_eq(KitLoad.kept_in(), Vector2i(1, 1), "the kept model counts as in once it arrived")
	check(KitLoad.keep(kept), "a held model can be requested again")
	check_eq(KitLoad.kept_in(), Vector2i.ONE, "repeated completion cannot advance the count")
	var released: float = KitLoad.counts()["released"]
	var held: float = KitLoad.counts()["held"]
	KitLoad.sweep(Time.get_ticks_msec() + KitLoad.HOLD_MSEC + 1)
	KitLoad.release(kept)
	check(KitLoad.has(kept), "a kept model is never released, by the sweep or by hand")
	check_eq(KitLoad.counts()["held"], held - 1.0, "a model not kept is released once unused for HOLD_MSEC")
	check_eq(KitLoad.counts()["released"] - released, 1.0, "the released count names only the model not kept")
	check_eq(KitLoad.counts()["kept"], 1.0, "one model kept")
	KitLoad.settle(false)
	check_eq(KitLoad.kept_in(), Vector2i(1, 1), "a window replaced keeps the kept models: the models cache is the session's")
	check(KitLoad.has(kept), "a kept model is still in after the window's settle")
	KitLoad.close()
	check_eq(KitLoad.kept_in(), Vector2i.ZERO, "the game's exit lets every kept model go")

func idle_polls_repeat_no_work() -> void:
	var paths: Array[String] = []
	var read: Variant = JsonFile.read(KitLoad.RECORD)
	for path: Variant in ((read as Dictionary).get("models", {}) if read is Dictionary else {}):
		if ResourceLoader.exists(str(path)) and not ResourceLoader.has_cached(str(path)) and not ResourceLoader.has_cached(ModelTextures.resolve(str(path))):
			paths.append(str(path))
	if paths.size() < 6:
		skip("fewer than six models not in memory")
		return
	KitLoad.close()
	KitLoad.reader = KeptReader.new()
	KitLoad.mode = KitLoad.Mode.PLAY
	KitLoad.keep(paths[0])
	KitLoad.poll()
	var swept: float = KitLoad.counts().get("swept", -1.0)
	poll_after(KitLoad.SWEEP_MSEC + 20)
	check(KitLoad.counts().has("swept") and KitLoad.counts()["swept"] == swept, "with only kept models held a poll walks none of them")
	KitLoad.ask(paths[1])
	KitLoad.poll()
	swept = KitLoad.counts().get("swept", 0.0)
	poll_after(KitLoad.SWEEP_MSEC + 20)
	check_eq(KitLoad.counts().get("swept", 0.0) - swept, 1.0, "a sweep walks only the model that can be released")
	KitLoad.keep(paths[1])
	check_eq(KitLoad.kept_in(), Vector2i(2, 2), "keeping a resource after delivery counts it immediately")
	swept = KitLoad.counts().get("swept", 0.0)
	poll_after(KitLoad.SWEEP_MSEC + 20)
	check(KitLoad.counts().has("swept") and KitLoad.counts()["swept"] == swept, "a model kept after it was read leaves the sweep")
	var watched: PackedStringArray = []
	for i: int in 600:
		watched.append("res://not_a_model_%d.glb" % i)
	KitLoad.models_ready(watched)
	var looked: float = KitLoad.counts().get("watched", 0.0)
	poll_after(20)
	var at_once: float = KitLoad.counts().get("watched", 0.0) - looked
	check(at_once > 0.0 and at_once < KitLoad.WATCH_SLICE, "one short frame looks at a part of the slice (%d)" % int(at_once))
	for _i: int in 6:
		poll_after(KitLoad.SWEEP_MSEC >> 1)
	check(KitLoad.counts().get("watched", 0.0) - looked >= watched.size(), "the whole list is looked at in the time it took a slice per sweep")
	KitLoad.models_ready(PackedStringArray([paths[-1]]))
	var before: float = KitLoad.counts()["after_ready"]
	var elsewhere: Resource = ResourceLoader.load(paths[-1])
	poll_after(KitLoad.SWEEP_MSEC + 20)
	check(elsewhere != null and KitLoad.counts()["after_ready"] == before + 1.0, "an idle poll still notices a model file read after the step")
	KitLoad.close()

func poll_after(msec: int) -> void:
	OS.delay_msec(msec)
	KitLoad.poll()

func reads_beside_a_busy_pool() -> void:
	var path: String = ""
	var read: Variant = JsonFile.read(KitLoad.RECORD)
	for model: Variant in ((read as Dictionary).get("models", {}) if read is Dictionary else {}):
		if ResourceLoader.exists(str(model)) and not ResourceLoader.has_cached(ModelTextures.resolve(str(model))):
			path = str(model)
			break
	if path.is_empty():
		skip("every model with a stand-in is in memory already")
		return
	var gate := Semaphore.new()
	var blockers: Array[int] = []
	for i: int in range(OS.get_processor_count()):
		blockers.append(Workers.start(func() -> void: gate.wait(), null, false, "busy low-priority lane"))
	var reader := KitLoad.Reader.new()
	var resolved: String = ModelTextures.resolve(path)
	check(reader.ask(resolved), "the reader takes the file")
	await await_frames_until(func() -> bool: return reader.status(resolved) != ResourceLoader.THREAD_LOAD_IN_PROGRESS, FRAMES_MOST_S)
	var arrived: bool = reader.status(resolved) == ResourceLoader.THREAD_LOAD_LOADED and reader.take(resolved) is PackedScene
	for blocker: int in blockers:
		gate.post()
	for blocker: int in blockers:
		WorkerThreadPool.wait_for_task_completion(blocker)
	await await_frames_until(reader.idle, FRAMES_MOST_S)
	check(reader.stop(), "the reader, idle, is joined")
	check(arrived, "a model read finishes while every low-priority lane of the worker pool is busy (FIX.1196): %s" % path)

func animated_read_never_waited() -> void:
	if not ResourceLoader.exists(ANIMATED) or ResourceLoader.has_cached(ModelTextures.resolve(ANIMATED)):
		skip("no animated model left to read (%s)" % ANIMATED)
		return
	var was: KitLoad.Reader = KitLoad.reader
	var reader := KitLoad.Reader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	check(KitLoad.ask(ANIMATED), "the animated model is asked for")
	var polls: int = 0
	while reader.status(ModelTextures.resolve(ANIMATED)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS and polls < POLLS_MOST / 10:
		OS.delay_msec(1)
		polls += 1
	print("  %s: %s after %d ms with no main-loop turn" % [ANIMATED, "still read" if reader.status(ModelTextures.resolve(ANIMATED)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS else "read", polls])
	KitLoad.settle(false)
	check_eq(KitLoad.counts()["in_flight"], 0.0, "a window replaced drops a read under way without waiting for it (FIX.1196 review: a file whose read needs a main-loop turn)")
	var joined_at_once: bool = KitLoad.close()
	check(joined_at_once or KitLoad.reading(), "the reader's stop returns at once, joined or left to end")
	check(await await_frames_until(func() -> bool: return not KitLoad.reading(), FRAMES_MOST_S),
		"the reader ends once the main loop turns")
	check(reader.join(), "the idle reader is joined")
	check_eq(reader.status(ModelTextures.resolve(ANIMATED)), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
		"an abandoned read leaves no result behind")
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was

func models_listed_and_loaded() -> void:
	var first: String = ModelPreload.ASSETS + "first.PNG"
	var second: String = ModelPreload.ASSETS + "second.webp"
	var third: String = ModelPreload.ASSETS + "third.jpg"
	var gathered: Array[String] = [second]
	ModelPreload.gather({first: [second, third, third, "res://outside.png", ModelPreload.ASSETS + "body.glb"]}, gathered, ModelPreload.PICTURES)
	check_eq(gathered, [second, first, third], "picture discovery keeps the first occurrence across keys, nested values and earlier sources")
	var shipped: PackedStringArray = ModelPreload.model_files()
	var listed: PackedStringArray = ModelPreload.listed(shipped, StartupWatch.played_files())
	var unique: Dictionary[String, bool] = {}
	for path: String in listed:
		unique[path] = true
	check_eq(listed.size(), unique.size(), "each resource appears once across all preload sources")
	var missed_floors: Array = Array(CultureFloors.pictures()).filter(func(path: String) -> bool: return ResourceLoader.exists(path) and not path in listed)
	check(missed_floors.is_empty(), "every culture floor texture is preloaded before play (%d missed)" % missed_floors.size())
	var rock_pictures: PackedStringArray = CaveShellDraw.pictures() + RockSkin.pictures() + CaveWallArt.pictures()
	check(CaveShellDraw.pictures().size() == 2 and RockSkin.pictures().size() >= 2 and CaveWallArt.pictures().size() > 2, "caves, rocks and murals on rock name their pictures")
	var missed_rock: Array = Array(rock_pictures).filter(func(path: String) -> bool: return ResourceLoader.exists(path) and not path in listed)
	check(missed_rock.is_empty(), "every cave, rock and mural picture is preloaded before play (%d missed, first %s)" % [missed_rock.size(), missed_rock.slice(0, 3)])
	var land_pictures: Array = Array(LandMaterials.pictures()).filter(func(path: String) -> bool: return ResourceLoader.exists(path) and not path in listed)
	check(not LandMaterials.pictures().is_empty() and land_pictures.is_empty(), "the land's material arrays are preloaded before play (%d missed)" % land_pictures.size())
	var house_pictures: Array = Array(HouseScans.pictures()).filter(func(path: String) -> bool: return not path in listed)
	check(HouseScans.pictures().size() == 2 and house_pictures.is_empty(), "the scans every house wears are loaded before play (%d missed)" % house_pictures.size())
	var walls: Dictionary = TypedRead.dict_of(JsonFile.read(WallSurfaces.TABLE))
	var pack: Dictionary = TypedRead.dict(walls, "pack")
	var wall_folder: String = "res://%s/" % TypedRead.text(pack, "folder")
	var wall_pictures: Array[String] = [wall_folder + TypedRead.text(pack, "albedo"), wall_folder + TypedRead.text(pack, "normals")]
	for name: String in TypedRead.dict(walls, "maps"):
		wall_pictures.append(wall_folder + name + ".webp")
	var missed_walls: Array = wall_pictures.filter(func(path: String) -> bool: return ResourceLoader.exists(path) and not path in listed)
	check(wall_pictures.size() > 2 and missed_walls.is_empty(), "every wall surface picture is loaded before play (%d missed, first %s)" % [missed_walls.size(), missed_walls.slice(0, 3)])
	var far_pictures: Array[String] = []
	for row: Dictionary in TypedRead.dict(MallornFrames.table(), "frames").values():
		var forest: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.read(TypedRead.text(row, MallornFrames.CITY))), "forest")
		var picture: String = TypedRead.text(forest, "picture")
		if not picture.is_empty():
			far_pictures.append_array(["res://assets/%s.png" % picture, "res://assets/%s-normal.png" % picture])
	var missed_far: Array = far_pictures.filter(func(path: String) -> bool: return ResourceLoader.exists(path) and not path in listed)
	check(not far_pictures.is_empty() and missed_far.is_empty(), "every far tree picture of a city is loaded before play (%d missed)" % missed_far.size())
	var missed_ground: Array = LandTable.GROUND_MAPS.values().filter(func(path: String) -> bool: return ResourceLoader.exists(path) and not path in listed)
	check(missed_ground.is_empty(), "every ground map is loaded before play (%d missed)" % missed_ground.size())
	var crown_files: PackedStringArray = NatureMeshes.TreeFoliage.files()
	var missed_crowns: Array = Array(crown_files).filter(func(path: String) -> bool: return not path in listed)
	check(not crown_files.is_empty() and missed_crowns.is_empty(), "every leaf-crown resource is loaded before play (%d missed, first %s)" % [missed_crowns.size(), missed_crowns.slice(0, 3)])
	var placed: PackedStringArray = ModelPreload.listed_placed()
	check(not listed.is_empty(), "the Loading step has models to load")
	check(placed.is_empty() or listed.slice(0, 1) == placed.slice(0, 1), "the placed models come first")
	var record: Dictionary = TypedRead.dict_of(TypedRead.dict_of(JsonFile.read(KitLoad.RECORD)).get("models", {}))
	var missed: Array = record.keys().filter(func(path: Variant) -> bool: return ResourceLoader.exists(str(path)) and not str(path) in listed)
	check(missed.is_empty(), "every model with a stand-in row is loaded before play (%d missed, first %s)" % [missed.size(), missed.slice(0, 3)])
	var variants: Dictionary[String, bool] = ModelPreload.variant_files()
	check(not shipped.is_empty(), "model files are shipped")
	var assets: Array[String] = []
	for path: String in shipped:
		if path.begins_with(ModelPreload.ASSETS):
			assets.append(path)
	var sorted: Array[String] = assets.duplicate()
	sorted.sort()
	check(assets == sorted, "shipped assets retain global path order across subfolders")
	for path: String in OverlaySchema.house_designs():
		check(path in shipped and path in listed, "registered house must be loaded before play " + path)
	var unshipped: Array = Array(shipped).filter(func(path: String) -> bool: return not variants.has(path) and not path in listed)
	check(unshipped.is_empty(), "every shipped model file but a texture variant is loaded before play (%d missed, first %s)" % [unshipped.size(), unshipped.slice(0, 3)])
	var named: Array[String] = []
	for source: String in BODY_SOURCES:
		ModelPreload.gather(JsonFile.read(source), named)
	var unnamed: Array = named.filter(func(path: String) -> bool:
		return ResourceLoader.exists(path) and not variants.has(path) and not path in listed)
	check(unnamed.is_empty(), "every body the mob and race data can name is loaded before play (%d missed, first %s)" % [unnamed.size(), unnamed.slice(0, 3)])
	var rows: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.read(SoundCatalogue.PATH)), "sounds")
	var sounds: Array[String] = []
	var zones := ZoneBook.load_from()
	for id: Variant in rows:
		var row: Dictionary = TypedRead.dict_of(rows[id])
		for file: String in TypedRead.strings(row, "files"):
			sounds.append(SoundCatalogue.FILES.path_join(file))
		if TypedRead.text(row, "dynamic") == "zone":
			for key: Variant in zones.zones:
				sounds.append(zones.music_path(str(key)))
	check(not sounds.is_empty(), "the shipped sound rows name files")
	var unheard: Array = sounds.filter(func(path: String) -> bool:
		return not path.is_empty() and ResourceLoader.exists(path) and not path in listed)
	check(unheard.is_empty(), "every sound file a shipped sound row can play, beds, points and the zones' music among them,"
		+ " is loaded before play (%d missed, first %s)" % [unheard.size(), unheard.slice(0, 3)])
	var pages: Array[String] = []
	ModelPreload.gather(JsonFile.read(ModelPreload.GUIDE), pages, ModelPreload.PICTURES)
	var unseen: Array = pages.filter(func(path: String) -> bool: return ResourceLoader.exists(path) and not path in listed)
	check(unseen.is_empty(), "every guide picture is loaded before play (%d missed, first %s)" % [unseen.size(), unseen.slice(0, 3)])
	if not ResourceLoader.exists(ANIMATED) or ResourceLoader.has_cached(ModelTextures.resolve(ANIMATED)):
		skip("no animated model left to read (%s)" % ANIMATED)
		return
	var other: String = ""
	for path: Variant in record:
		if ResourceLoader.exists(str(path)) and str(path) != ANIMATED and not ResourceLoader.has_cached(ModelTextures.resolve(str(path))):
			other = str(path)
			break
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = KitLoad.Reader.new()
	KitLoad.mode = KitLoad.Mode.PLAY
	var monitor := StartupMonitor.new()
	monitor.log_path = "user://startup-kit-load-%d.jsonl" % OS.get_process_id()
	monitor.start_run("")
	var ahead := ModelPreload.new()
	var models := PackedStringArray([ANIMATED] + ([other] if not other.is_empty() else []))
	ahead.begin(monitor, models)
	var ended: bool = await await_frames_until(func() -> bool:
		KitLoad.poll()
		ahead.follow(monitor, true)
		return monitor.state_of(ModelPreload.STEP) == "done", FRAMES_MOST_S)
	check(ended, "the Loading step ends with an animated model in its list (%s): its read needs the main loop's turns, which the step gives" % ANIMATED)
	check_eq(KitLoad.kept_in(), Vector2i(models.size(), models.size()), "every listed model is in and kept")
	check(not KitLoad.models_awaited(), "the models are ready once the step ends")
	KitLoad.close()
	check(await await_frames_until(func() -> bool: return not KitLoad.reading(), FRAMES_MOST_S), "the reader ends")
	DirAccess.remove_absolute(monitor.log_path)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was

func reads_after_ready_counted() -> void:
	var paths: Array[String] = []
	var read: Variant = JsonFile.read(KitLoad.RECORD)
	for path: Variant in ((read as Dictionary).get("models", {}) if read is Dictionary else {}):
		if ResourceLoader.exists(str(path)) and not ResourceLoader.has_cached(ModelTextures.resolve(str(path))):
			paths.append(str(path))
		if paths.size() == 3:
			break
	if paths.size() < 3:
		skip("fewer than three models not in memory")
		return
	KitLoad.close()
	var reader := CountingReader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	KitLoad.keep(paths[0])
	var before: float = KitLoad.counts()["after_ready"]
	KitLoad.ask(paths[1])
	check_eq(KitLoad.counts()["after_ready"], before, "a read before the Loading step ends is not counted")
	KitLoad.poll()
	KitLoad.models_ready()
	KitLoad.ask(paths[0])
	check_eq(KitLoad.counts()["after_ready"], before, "a kept model asked after the step is no read")
	KitLoad.ask(paths[2])
	check_eq(KitLoad.counts()["after_ready"], before + 1.0, "a read after the step is counted (a model the list misses)")
	KitLoad.ask(paths[2])
	check_eq(KitLoad.counts()["after_ready"], before + 1.0, "a read under way is counted once")
	KitLoad.close()
	check(KitLoad.models_awaited(), "the exit ends the ready state")

func saved_figures_kept() -> void:
	var store := ProfileStore.new("user://kit-load-figures", false)
	store.create({"name": "Figure", "sex": "male", "side": "free", "race": "man", "class": "cleric"})
	var ports := Contexts.new()
	ports.session.host_profiles = func() -> ProfileStore: return store
	var controller := ProfilesController.new(ports)
	var bodies: PackedStringArray = controller.avatars.figure_bodies(store)
	check_eq(bodies.size(), 1, "a saved character has one body for the doll")
	if bodies.is_empty():
		return
	var drawn: String = ModelTextures.resolve(bodies[0], true)
	if drawn == ModelTextures.resolve(bodies[0]) or ResourceLoader.has_cached(drawn):
		skip("no High copy of %s left to read" % bodies[0])
		return
	KitLoad.close()
	KitLoad.reader = CountingReader.new()
	KitLoad.mode = KitLoad.Mode.PLAY
	controller.keep_figures()
	KitLoad.poll()
	KitLoad.models_ready()
	var before: float = KitLoad.counts()["after_ready"]
	KitLoad.loaded(bodies[0], true)
	check_eq(KitLoad.counts()["after_ready"], before, "the doll's body of a saved character is no read after the Loading step")
	KitLoad.close()
	controller.release()

func props_ready_independently() -> void:
	ModelMeshes.forget("")
	var reader := HeldReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var window := MapWindow.new()
	root.add_child(window)
	var view := MapRoomView.new()
	view.id = "here"
	view.rung = RoomRung.PROPS
	window.current = view.id
	window.views[view.id] = view
	window.add_child(view)
	var group := Node3D.new()
	view.add_child(group)
	var slot := {"position": Vector3.ZERO, "yaw": 0.0}
	var lamp := {"pieces": [{"piece": "single_lantern_post", "height": 2.9}]}
	var other := {"pieces": [{"piece": "rustic_lamp_post", "height": 2.9}]}
	var first := MapProps.place(group, lamp, "", slot, view)
	var second := MapProps.place(group, other, "", slot, view)
	var removed := MapProps.place(group, lamp, "", slot, view)
	removed.free()
	check(not ModelMeshes.under(first).is_empty() and not ModelMeshes.under(second).is_empty(), "both props start as stand-ins")
	window.stand_in_renew.step(-1)
	reader.ready = ModelTextures.resolve(NatureKit.path_of("single_lantern_post"))
	KitLoad.poll()
	window.ladder.step(Time.get_ticks_usec())
	check(not ModelMeshes.under(first).is_empty(), "an exhausted slice runs no replacement")
	window.ladder.step(-1)
	check(ModelMeshes.under(first).is_empty() and not ModelMeshes.under(second).is_empty(), "a ready prop replaces itself while another model in the room waits")
	var direct := MapProps.place(group, lamp, "", slot, view)
	check(MapProps.extent_of(first).is_equal_approx(MapProps.extent_of(direct)), "late and early props have equal bounds")
	var lights: Array[Node] = first.find_children("*", "OmniLight3D", true, false)
	check(lights.size() == 1 and lights[0].get("position") == direct.get_node("PropLamp").get("position"), "one light at the real model's height")
	reader.done = true
	KitLoad.settle()
	check(window.pending.is_empty(), "arriving props never schedule the room for rebuilding")
	window.ladder.step(-1)
	check(ModelMeshes.under(view).is_empty() and window.views[view.id] == view and window.created_count == 0, "the original view has real props without a shell rebuild")
	window.free()
	KitLoad.settle(false)
	ModelMeshes.forget("")
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was

func shadow_box() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var shadow := ArrayMesh.new()
	var arrays := BoxMesh.new().get_mesh_arrays()
	GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	GpuReadback.add_surface(shadow, Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.shadow_mesh = shadow
	return mesh

func mobile_shadow_meshes() -> void:
	var setting: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.SHADOWS_KEY]
	var saved: Variant = ProjectSettings.get_setting(setting, null)
	var reader: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = CountingReader.new()
	KitLoad.mode = KitLoad.Mode.PLAY
	ProjectSettings.set_setting(setting, false)
	for method: String in ["forward_plus", "gl_compatibility", "mobile"]:
		KitLoad.open()
		KitLoad.shadow_meshes().configure(method, false)
		var mesh: ArrayMesh = shadow_box()
		var drawn := MeshInstance3D.new()
		drawn.mesh = mesh
		var packed := PackedScene.new()
		check_eq(packed.pack(drawn), OK, "the shadow fixture packs")
		drawn.free()
		var path: String = test_path("shadow-%s.scn" % method)
		packed.take_over_path(path)
		check(KitLoad.keep(path) and KitLoad.kept_ready(path) == packed, "the cached scene enters the preload")
		check((mesh.shadow_mesh == null) == (method == "mobile"), "%s only drops dedicated meshes on Mobile with shadows off" % method)
		check_eq(mesh.get_surface_count(), 1, "the ordinary surface remains")
		var stray: ArrayMesh = shadow_box()
		stray.take_over_path(test_path("stray-%s.res" % method))
		check(KitLoad.loaded(stray.resource_path) == stray, "a mesh another holder keeps in memory is handed out")
		check((stray.shadow_mesh == null) == (method == "mobile"), "%s treats a mesh it never held like a held one" % method)
		KitLoad.close()
	ProjectSettings.set_setting(setting, true)
	KitLoad.open()
	KitLoad.shadow_meshes().configure("mobile", true)
	var source: ArrayMesh = shadow_box()
	var reference: WeakRef = weakref(source.shadow_mesh)
	var model: String = test_path("shadow-enabled.res")
	source.take_over_path(model)
	check(KitLoad.keep(model), "the direct mesh enters the preload")
	var copy := GpuReadback.copy(source) as ArrayMesh
	check(source.shadow_mesh != null and copy.shadow_mesh == source.shadow_mesh, "Mobile keeps dedicated shadow meshes while enabled")
	KitLoad.models_ready()
	var before: float = KitLoad.counts()["after_ready"]
	var lighting := MapLighting.new()
	lighting.set_sun_shadows(false)
	var during := GpuReadback.copy(source) as ArrayMesh
	check(during.shadow_mesh == null, "copies made while detaching never retain the shadow")
	var again := GpuReadback.copy(copy) as ArrayMesh
	check(copy.shadow_mesh != null and again.shadow_mesh == null, "a copy of a copy follows the same rule while detaching")
	KitLoad.poll()
	KitLoad.poll()
	check(source.shadow_mesh == null and copy.shadow_mesh == null and reference.get_ref() == null, "switching off releases both the original and copied shadow references")
	lighting.set_sun_shadows(true)
	check(lighting.sun.shadow_enabled and KitLoad.loaded(model) == source and source.get_surface_count() == 1, "shadow drawing resumes with the same ordinary mesh")
	check_eq(KitLoad.counts()["after_ready"], before, "switching shadows requires no model reads")
	lighting.free()
	KitLoad.close()
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = reader
	ProjectSettings.set_setting(setting, saved)
