# tier: fast
extends "res://tests/test_support.gd"

class HeldReader:
	extends KitLoad.Reader

	var asked: Dictionary[String, bool] = {}
	var done: bool = false
	var waited: int = 0

	func ask(resolved: String) -> bool:
		asked[resolved] = true
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		if not done:
			waited += 1
		return ResourceLoader.load(resolved)

const MISSING: String = "res://assets/no-such-kit/none.glb"
const POLLS_MOST: int = 10000

var failed: bool = false

func run() -> void:
	check(not KitLoad.threaded(), "no reads on the loader's threads under the headless display (INDEMMA_KIT_WARM unset)")
	check(KitLoad.mode == KitLoad.Mode.OFFLINE, "headless tools and tests read at once")
	check(KitLoad.scene(MISSING) == null, "a missing file gives null")
	var pieces: Array[String] = nature_pieces()
	if pieces.is_empty():
		skip("no NatureKit piece installed")
		end_test(0)
		return
	offline_reads(pieces[0])
	var early: Dictionary[String, AABB] = made_offline(pieces)
	var reader := HeldReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	never_waits(pieces, reader)
	late_equals_early(pieces, reader, early)
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	rooms_late_equal_early(reader)
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	end_test(1 if failed else 0)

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
	NatureKit.forget_made()
	var found: Dictionary[String, AABB] = {}
	for piece: String in pieces:
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh != null:
			found[piece] = mesh.get_aabb()
	NatureKit.forget_made()
	return found

func never_waits(pieces: Array[String], reader: HeldReader) -> void:
	var before: Dictionary = KitLoad.counts()
	for piece: String in pieces:
		var mesh: Mesh = NatureKit.mesh(piece)
		check(mesh != null, "%s: a mesh while its file is being read" % piece)
		check(not ResourceLoader.has_cached(ModelTextures.resolve(NatureKit.path_of(piece))) or not ModelMeshes.is_stand_in(mesh),
			"%s: a stand-in only for a file not in" % piece)
	for family: String in WallKits.packs():
		for piece: String in CaveKit.PIECES:
			var path: String = CaveKit.path_of(piece, family)
			if not path.is_empty() and ResourceLoader.exists(path):
				check(CaveKit.mesh(piece, family) != null, "cave %s/%s: a mesh while its file is being read" % [family, piece])
	if ResourceLoader.exists(CaveKit.LEAF_FILE):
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
	var placed: Node = KitLoad.instance(NatureKit.path_of(pieces[0]), holder)
	check(placed != null and KitLoad.is_stand_in(KitLoad.scene(NatureKit.path_of(pieces[0]))), "instance(): the stand-in placed at once")
	var after: Dictionary = KitLoad.counts()
	check_eq(reader.waited, 0, "the reader was never waited on")
	check_eq(int(after["read"]) - int(before["read"]), 0, "no file read on the main thread in play")
	check(int(after["stand_ins"]) > int(before["stand_ins"]), "stand-ins were handed")
	check(KitLoad.pending() > 0 and ModelMeshes.waiting() > 0, "the replacements wait for their files")
	check(not reader.asked.is_empty(), "every file handed as a stand-in was asked for")
	check(KitLoad.scene(MISSING) == null, "a missing file gives null in play too")
	holder.set_meta(&"placed", placed)
	set_meta(&"holder", holder)

func late_equals_early(pieces: Array[String], reader: HeldReader, early: Dictionary[String, AABB]) -> void:
	reader.done = true
	var polls: int = 0
	while (KitLoad.pending() > 0 or KitLoad.in_flight() > 0) and polls < POLLS_MOST:
		KitLoad.poll()
		polls += 1
	check_eq(KitLoad.pending(), 0, "every replacement delivered")
	check_eq(ModelMeshes.waiting(), 0, "the memo keeps no mesh made of a stand-in")
	for piece: String in pieces:
		var mesh: Mesh = NatureKit.mesh(piece)
		check(mesh != null and not ModelMeshes.is_stand_in(mesh), "%s: the real mesh after its file came" % piece)
		if mesh != null and early.has(piece):
			check(mesh.get_aabb().is_equal_approx(early[piece]), "%s: late equals early (%s, %s)" % [piece, mesh.get_aabb(), early[piece]])
	var holder: Node3D = get_meta(&"holder")
	check_eq(holder.get_child_count(), 1, "instance(): one node after the swap")
	var swapped: Node = holder.get_child(0) if holder.get_child_count() > 0 else null
	check(swapped != null and swapped != holder.get_meta(&"placed"), "instance(): the stand-in node replaced by the real one")
	holder.free()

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
			rows.append("%s %s %s %s %d %d" % [node.get_class(), at, box.position.snappedf(0.01), box.size.snappedf(0.01), mesh.get_surface_count(), count])
		rows.sort()
		found[id] = rows
	return found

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
		var polls: int = 0
		while (KitLoad.pending() > 0 or KitLoad.in_flight() > 0) and polls < POLLS_MOST:
			KitLoad.poll()
			polls += 1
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
			check(late[id] == early[id], "room %s (%s): late equals early, every piece real with the same bounds (%d pieces early, %d late)" % [
				id, TERRAINS[int(id)], (early[id] as Array).size(), (late[id] as Array).size()])
	window.free()
